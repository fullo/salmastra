extends LivelloBase
## Livello 2 dell'ecosistema del mare prosciugato: il porto arenato.
## Tre zone dalle saline alla banchina, poi il bacino di carenaggio con il boss intermedio:
##   1. Le saline a terrazze  (x -14..140)  vasche dalla crosta che cede, sfiati di salamoia,
##                                           terrazze da risalire col getto (a sfera si va più in alto)
##   2. I canali asciutti     (x 140..300)  carrello delle saline sul ponte di legno sopra la gola,
##                                           travi basse da passare a sfera, il cunicolo sotto l'argine
##   3. Il porto arenato      (x 300..400)  carico della gru sopra il fondo asciutto, scafo da sfondare,
##                                           lanterna del molo da accendere con la Torcia per il ponte levatoio
## Poi il bacino di carenaggio (x 402..428) con la Scolopendra di Quarzo, a una sola fase.
## Coordinate in unità (U = 29 px), Y verso l'alto.

const Scolopendra := preload("res://scripts/scolopendra.gd")
const CreaturaPorto := preload("res://scripts/creatura_porto.gd")

## Con la Rosa sotto il III la Scolopendra è fuori portata del giocatore medio (Francesco, 2026-12-24: «che sia almeno
## al terzo livello»). Prima di lei tre segreti la potenziano sempre: parete_di_partenza nel livello 1, cumulo_di_sale
## e stiva_dello_scafo qui. A chi li salta quello che manca lo dà la lanterna del bacino.
const ROSA_PER_IL_BOSS := 3
const LANTERNA_BACINO := 394.0
const ARENA_X0 := 402.0
const ARENA_X1 := 428.0
const ARENA_Y := -6.0

const ZONE := [
	[-100.0, "Le saline a terrazze"],
	[140.0, "I canali asciutti"],
	[300.0, "Il porto arenato"],
]

var nome_livello := "Il porto arenato"
var titolo_vittoria := "IL BACINO È LIBERO"
var _zona := -1
var boss: Node2D
var combattimento := false
var vinto := false
var carrello: PortoOggetti.Carrello
var ponte: PortoOggetti.Ponte
var lanterna_molo: PortoOggetti.LanternaMolo
var fermo: PortoOggetti.Fermo
var _cancello: StaticBody2D
var _riarmo := 0.0
var _dono: Premio  # vedi _rosa_per_il_boss


func _costruisci() -> void:
	partenza = Vector2(-7, 0)
	tratto_cartelli = 20.0
	limiti = Rect2(-14 * U, -100000, 200000, 200000)
	_zona1()
	_zona2()
	_zona3()
	_arena()
	_lanterne()
	_segreti_della_ripartenza()


## Ciò che si apre solo ricominciando con le armi trovate più avanti (docs/gameplay/ripartenza.md).
func _segreti_della_ripartenza() -> void:
	_per_chi_riparte(_vaso(Vector2(102.5, 1), "r_vaso_delle_terrazze", "valanga"))
	_argano("cassa", Vector2(313.1, 0), Vector2(317.3, 6.5), Vector2(317.3, 0), Vector2(317.3, 10.5), "r_gru_ferma", null, [Vector2(315.5, 10.5)])
	_grata(Vector2(383, 0), "r_grata_del_molo", "pietra")


## Lanterne segrete (docs/gameplay/lanterne-segrete.md): le accende solo la Torcia e sono tutte facoltative.
func _lanterne() -> void:
	_lanterna(Vector2(273, -0.6), "lanterna_canale", "rosa")
	_lanterna_nel_blocco(Vector2(263.75, -0.3), "lanterna_argine", "dischi", "fragile")
	_lanterna(Vector2(369.5, 6.2), "lanterna_banchina", "energia")  # in alto, fuori portata
	_lanterna_mostri(Vector2(103, 5.6), [[_mostro, "falena", Vector2(100, 5.5), {}], [_mostro, "falena", Vector2(107, 6), {}]], "lampo")


func _crea_sfondo() -> Node:
	return SfondoPorto.new()


func _dopo_nives() -> void:
	_vesti_tutto()
	nives.limite_caduta = 30.0 * U
	Partita.vita_persa.connect(_azzera_arena)
	Partita.fine_partita.connect(_azzera_arena)
	Partita.vita_persa.connect(_rimetti_carrello)


func inizio() -> void:
	_zona = -1


# --- L'aspetto dei blocchi: le tavole di Francesco -------------------------------------------
# I blocchi nascono col materiale disegnato da shader di LivelloBase; qui, a livello costruito,
# prendono i terreni ritagliati da tools/ritaglia_porto.py (assets/a_2_porto/scena): riempimento
# ripetuto in due varianti, cima irregolare che sporge e cola, bordi laterali sbriciolati dove
# il blocco è scoperto, piccoli oggetti sparsi sopra. Le collisioni non cambiano.

const SCENA := "res://assets/a_2_porto/scena/"
const MATERIALI := {"sale": "sale", "sabbia": "sale", "fragile": "fragile", "pietra": "pietra"}
const DECORI_SALE := [0, 1, 2, 3, 4, 10, 10, 3, 9]
const DECORI_PIETRA := [5, 6, 7, 8, 11, 4, 0]
var _blocchi: Array = []  # [corpo, misura in unità, tipo]


func _blocco(centro: Vector2, misura: Vector2, tipo := "sabbia", angolo := 0.0) -> StaticBody2D:
	var corpo := super._blocco(centro, misura, tipo, angolo)
	_blocchi.append([corpo, misura, tipo])
	return corpo


## I blocchi del porto hanno i loro bordi e i loro decori (vedi _vesti): niente massi né margini dello shader.
func _rifinisci_blocchi() -> void:
	pass


func _fondo(x0: float, y0: float, x1: float, y1: float, tipo := "miniera", scuro := 0.42) -> Polygon2D:
	var poli := super._fondo(x0, y0, x1, y1, tipo, scuro)
	poli.material = null
	poli.texture = _tex(_riempimento(tipo, poli.position.x))
	poli.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	poli.texture_offset = poli.position
	var k := clampf(scuro * 1.25, 0.0, 1.0)
	poli.color = Color(k, k * 0.9, k * 1.05)
	return poli


## Il cuneo sotto la rampa prende lo stesso sale dei blocchi, senza giunture coi vicini.
func _rampa(da: Vector2, a: Vector2, spessore := 12.0, tipo := "sabbia") -> void:
	super._rampa(da, a, spessore, tipo)
	var sotto: Polygon2D = get_child(-1)
	sotto.material = null
	sotto.texture = _tex(_riempimento(tipo, u(da.x, da.y).x))
	sotto.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


static func _tex(nome: String) -> Texture2D:
	return load(SCENA + nome + ".png")


func _riempimento(tipo: String, x: float) -> String:
	if tipo == "relitto":
		return "ponte_nave"
	var m: String = MATERIALI.get(tipo, "sale")
	if m == "sale":
		return "sale_a"  # sempre lo stesso: tra due terrazze vicine il disegno continua senza giunture
	return m + ("_a" if posmod(int(x / (7.0 * U)), 2) == 0 else "_b")


## Una striscia che ripete la sua immagine (in orizzontale o in verticale).
static func striscia(padre: Node, tex: Texture2D, pos: Vector2, misura: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_TILE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = pos
	r.size = misura
	padre.add_child(r)
	return r


func _vesti_tutto() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for b in _blocchi:
		if is_instance_valid(b[0]):
			_vesti(b[0], b[1], b[2], rng)


## Quanto del lato del blocco resta scoperto in alto (pixel): i blocchi vicini lo coprono.
func _scoperto(corpo: StaticBody2D, misura: Vector2, verso: float) -> float:
	var bordo := corpo.position.x + verso * misura.x * U * 0.5
	var cima := corpo.position.y - misura.y * U * 0.5
	var fondo := corpo.position.y + misura.y * U * 0.5
	var coperto := fondo  # fin dove scende il lato scoperto
	for b in _blocchi:
		var c: StaticBody2D = b[0]
		if c == corpo or not is_instance_valid(c) or b[1].y < 0.6:
			continue
		var m: Vector2 = b[1] * U * 0.5
		if c.rotation != 0.0:  # una rampa che parte da qui copre tutto il lato
			var q := (Vector2(bordo + verso * 6.0, cima + 0.5 * U) - c.position).rotated(-c.rotation)
			if absf(q.x) <= m.x and absf(q.y) <= m.y:
				return 0.0
			continue
		if bordo < c.position.x - m.x - 2.0 or bordo > c.position.x + m.x + 2.0:
			continue
		if (c.position.x + verso * m.x - bordo) * verso < 2.0:
			continue  # sopra o sotto, a filo: non copre questo lato
		var ccima := c.position.y - m.y
		if ccima > fondo or c.position.y + m.y < cima:
			continue
		coperto = minf(coperto, maxf(ccima, cima))
	return coperto - cima


func _vesti(corpo: StaticBody2D, misura: Vector2, tipo: String, rng: RandomNumberGenerator) -> void:
	var poli: Polygon2D = corpo.get_child(1)
	var forma: CollisionShape2D = corpo.get_child(0)
	var w := misura.x * U
	var h := misura.y * U
	var mezzo := Vector2(w, h) * 0.5
	poli.material = null
	# passerelle e ponti di nave
	if h <= 0.6 * U + 0.1 and (tipo == "relitto" or forma.one_way_collision or tipo == "fragile"):
		poli.color = Color(1, 1, 1, 0)
		var nome := "pontile" if forma.one_way_collision else "ponte_nave"
		var t := _tex(nome)
		var r := striscia(poli, t, Vector2(-mezzo.x - 2.0, -mezzo.y - 3.0), Vector2(w + 4.0, t.get_height()))
		if tipo == "fragile":
			r.modulate = Color(1.0, 0.86, 0.8)
		return
	poli.texture = _tex(_riempimento(tipo, corpo.position.x))
	poli.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	poli.texture_offset = corpo.position
	if tipo == "relitto":
		poli.color = Color(0.85, 0.8, 0.8)
		return
	var m: String = MATERIALI.get(tipo, "sale")
	# lati scoperti: il bordo diritto si stringe e un pezzo sbriciolato lo copre
	var sx := 0.0
	var dx := 0.0
	var lato_sx: Texture2D = _tex(m + "_sx")
	var lato_dx: Texture2D = _tex(m + "_dx")
	if corpo.rotation == 0.0 and h > 0.6 * U:
		sx = _scoperto(corpo, misura, -1.0)
		dx = _scoperto(corpo, misura, 1.0)
	var dentro := 14.0
	var p := PackedVector2Array()
	var colori := PackedColorArray()
	var scuro := Color(0.62, 0.56, 0.6)
	# il sale non scurisce verso il basso: due terrazze di altezza diversa mostrerebbero uno stacco netto
	var a_fondo := Color(1, 1, 1) if m == "sale" else (scuro if h > 6.0 * U else Color(1, 1, 1).lerp(scuro, h / (6.0 * U)))
	# dove il lato è scoperto il blocco si stringe; sotto, dove comincia il vicino, torna largo
	var rientro_sx := dentro if sx > 6.0 else 0.0
	var rientro_dx := dentro if dx > 6.0 else 0.0
	p.append(Vector2(-mezzo.x + rientro_sx, -mezzo.y))
	p.append(Vector2(mezzo.x - rientro_dx, -mezzo.y))
	if rientro_dx > 0.0 and dx < h - 1.0:
		p.append(Vector2(mezzo.x - dentro, -mezzo.y + dx))
		p.append(Vector2(mezzo.x, -mezzo.y + dx))
		rientro_dx = 0.0
	p.append(Vector2(mezzo.x - rientro_dx, mezzo.y))
	if rientro_sx > 0.0 and sx < h - 1.0:
		p.append(Vector2(-mezzo.x, mezzo.y))
		p.append(Vector2(-mezzo.x, -mezzo.y + sx))
		p.append(Vector2(-mezzo.x + dentro, -mezzo.y + sx))
	else:
		p.append(Vector2(-mezzo.x + rientro_sx, mezzo.y))
	for v in p:
		colori.append(Color(1, 1, 1).lerp(a_fondo, clampf((v.y + mezzo.y) / maxf(h, 1.0), 0.0, 1.0)))
	poli.polygon = p
	poli.vertex_colors = colori
	# i lati sbriciolati, ripetuti fin dove il lato è scoperto; la cima li copre
	if sx > 6.0:
		striscia(poli, lato_sx, Vector2(-mezzo.x - 5.0, -mezzo.y), Vector2(lato_sx.get_width(), sx))
	if dx > 6.0:
		striscia(poli, lato_dx, Vector2(mezzo.x + 5.0 - lato_dx.get_width(), -mezzo.y), Vector2(lato_dx.get_width(), dx))
	# cima: crosta irregolare che sporge di qualche pixel e cola sul davanti
	var cima: Texture2D = _tex(m + ("_cima_a" if rng.randf() < 0.5 else "_cima_b"))
	var su := 4.0 if m == "pietra" else 7.0
	if h < float(cima.get_height()) - su:
		poli.color = Color(1, 1, 1, 0) if m == "fragile" else Color(1, 1, 1)
	var c := striscia(poli, cima, Vector2(-mezzo.x - 3.0, -mezzo.y - su), Vector2(w + 6.0, cima.get_height()))
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# qualche oggetto sopra, dietro a Nives e ai nemici
	if corpo.rotation == 0.0 and w >= 3.0 * U and m != "fragile" and not corpo.is_in_group("crosta"):
		var elenco: Array = DECORI_PIETRA if m == "pietra" else DECORI_SALE
		var n := int(w / (6.0 * U)) + (1 if rng.randf() < 0.5 else 0)
		for i in n:
			var d := Sprite2D.new()
			d.texture = _tex("decoro_%02d" % elenco[rng.randi() % elenco.size()])
			d.centered = false
			d.flip_h = rng.randf() < 0.5
			var x := rng.randf_range(-mezzo.x + 10.0, mezzo.x - 10.0 - d.texture.get_width())
			d.position = Vector2(x, -mezzo.y - d.texture.get_height() + 3.0)
			d.z_index = -1
			poli.add_child(d)


# --- Costruttori del porto ------------------------------------------------------

## Vasca di evaporazione: una conca bassa coperta da una crosta di sale che cede sotto i piedi.
func _vasca(x0: float, x1: float, y: float, fondo := 2.0) -> void:
	_suolo(x0, x1, y - fondo, "sale")
	var b := _rett(x0, y - 0.4, x1, y, "sale")
	var c := PortoOggetti.Crosta.new()
	b.add_child(c)


func _sfiato(x: float, y: float, scarto := 0.0) -> PortoOggetti.Sfiato:
	var s := PortoOggetti.Sfiato.new()
	s.position = u(x, y)
	s.scarto = scarto
	add_child(s)
	return s


func _creatura(specie: String, pos: Vector2, opzioni := {}) -> Node2D:
	var c := CreaturaPorto.new()
	c.specie = specie
	for k in opzioni:
		c.set(k, opzioni[k])
	c.position = u(pos.x, pos.y)
	add_child(c)
	return c


## Telaio di legno delle saline da cui pende un tessitore.
func _telaio(x0: float, x1: float, y0: float, y1: float) -> void:
	for x in [x0, x1]:
		_palo(x, y0, y1)
	var t := PortoOggetti.tex("trave_bassa")
	var r := PortoOggetti.tre_pezzi(self, t, u(x0 - 0.4, y1) - Vector2(0, t.get_height() * 0.5), Vector2((x1 - x0 + 0.8) * U, t.get_height()), 12)
	r.z_index = -1


func _palo(x: float, y0: float, y1: float) -> void:
	var t := PortoOggetti.tex("palo")
	var alto := (y1 - y0) * U + 6.0
	var r := PortoOggetti.tre_pezzi(self, t, u(x, y1) - Vector2(t.get_width() * 0.5, 6.0), Vector2(t.get_width(), maxf(alto, 30.0)), 14, true)
	r.z_index = -1


# --- Zona 1: le saline a terrazze --------------------------------------------------

func _zona1() -> void:
	_rett(-20, -12, -12, 24, "sale")
	_suolo(-14, 14, 0)
	_salvataggio(Vector2(-3, 0))
	_officina(Vector2(5, 0), true)
	_cartello(-6, "Le saline del porto. Le vasche sono secche: la crosta di sale regge un attimo e poi cede.")
	_vasca(14, 22, 0)
	_creatura("geode", Vector2(18, -2))
	_suolo(22, 30, 0)
	_mostro("scarabeo", Vector2(26, 0))
	_cassa(Vector2(27, 3.2), "rosa")
	# terrazze che salgono
	_suolo(30, 38, 2, "sale")
	_suolo(38, 46, 4, "sale")
	_telaio(40, 45, 4, 9)
	_creatura("tessitore", Vector2(42.5, 8.7), {"filo_max": 4.0})
	_vasca(46, 58, 4)
	_mostro("scarabeo", Vector2(52, 2))
	_suolo(58, 66, 4, "sale")
	_mostro("falena", Vector2(62, 8))
	# il muro della terrazza alta: si risale col getto dello sfiato
	_sfiato(64.8, 4)
	_cartello(56, "Gli sfiati di salamoia sputano un getto a tempo: ti lanciano in alto. Raccolta a sfera vai ancora più su.")
	_suolo(66, 84, 9, "sale")
	_salvataggio(Vector2(69, 9))
	_creatura("geode", Vector2(75, 9))
	# segreto: con la sfera nel getto del secondo sfiato si arriva al cornicione
	_sfiato(80.5, 9, 1.5)
	_piattaforma(78, 83, 14.5, "relitto")
	_palo(78.5, 9, 14.5)
	_premio(Vector2(79.5, 15.4), "lente")
	_segreto(Vector2(81.5, 14.5), "cornicione_dello_sfiato", "dischi")
	# discesa rotolando verso le vasche basse
	_rampa(Vector2(84, 9), Vector2(100, 1))
	_suolo(100, 106, 1)
	_vasca(106, 118, 1)
	_mostro("scarabeo", Vector2(110, -1))
	_mostro("scarabeo", Vector2(114, -1))
	_premio(Vector2(116.5, -0.4), "lente")
	_suolo(118, 146, 1)
	_cassa(Vector2(123, 4.2), "energia")
	# segreto: un cumulo di sale con il fronte incrinato, si apre con una mina o col colpo a terra
	_rett(126, 3.2, 131, 4.2, "sale")
	_rett(130, 1, 131, 3.2, "sale")
	_rett(126, 1, 127, 3.2, "fragile")
	_fondo(127, 1, 130, 3.2, "sale", 0.35)
	_segreto(Vector2(128.5, 1), "cumulo_di_sale", "rosa").sempre_premio = true  # vedi ROSA_PER_IL_BOSS
	_stormo(124, 1, 8)
	_mostro("falena", Vector2(132, 6))
	_creatura("geode", Vector2(136, 1))
	_cristalli_luce(Vector2(102, 1), 0.8)


# --- Zona 2: i canali asciutti ------------------------------------------------------

const ROTAIA := [Vector2(148.5, -5), Vector2(172, -5), Vector2(180, -8), Vector2(204, -8), Vector2(212, -5), Vector2(236.5, -5)]

func _zona2() -> void:
	_salvataggio(Vector2(141, 1))
	_cartello(141, "Il carrello delle saline corre sul ponte di legno sopra il canale. Sotto le travi basse passa solo la sfera.")
	# argine sinistro e scalino giù fino al carrello
	_suolo(146, 148, -5)
	_rett(144, -5, 146, 1, "sale")
	_piattaforma(143.5, 146, -2, "relitto")
	# la gola del canale asciutto: cadere vuol dire tornare all'ultima lanterna
	_baratro(148, 237, -18)
	_rett(146, -30, 148, -5, "sale")
	_rett(237, -30, 239, -5, "sale")
	_fondo(148, -24, 237, -12, "sale", 0.26)
	_ponte_di_legno()
	carrello = PortoOggetti.Carrello.new()
	var punti := PackedVector2Array()
	for p in ROTAIA:
		punti.append(u(p.x, p.y))
	carrello.rotaia = punti
	add_child(carrello)
	_trave(166, -2.3)
	_trave(192, -5.3)
	_trave(226, -2.3)
	_mostro("falena", Vector2(160, 0))
	_mostro("falena", Vector2(185, -2))
	_stormo(200, -4, 8)
	_rett(196, -1, 202, 1, "sale")
	_mostro("cannoniere", Vector2(199, 1))
	_mostro("falena", Vector2(218, -1))
	_creatura("tessitore", Vector2(209, 1.2), {"filo_max": 6.0})
	# il respingente in fondo e l'argine destro
	_suolo(237, 250, -5)
	_salvataggio(Vector2(244, -5))
	# segreto: in fondo all'argine, contro la parete della gola, l'imboccatura di un vecchio scolo
	_passaggio(Vector2(239.6, -5), Vector2(604, 1))
	_magazzino_nascosto()
	# il cunicolo sotto l'argine: si passa solo a sfera
	_rett(250, -3.7, 263, 4, "sale")
	_suolo(250, 263, -5)
	_cartello(246, "Il cunicolo sotto l'argine è basso: raccogliti a sfera e rotola.")
	_premio(Vector2(254, -4.4), "punti")
	_premio(Vector2(257, -4.4), "punti")
	_premio(Vector2(260, -4.4), "punti")
	_suolo(263, 280, -5)
	# una Corazza sola nello spiazzo tra il cunicolo e la risalita: c'è posto per girarle attorno
	_mostro("corazza", Vector2(275, -5), {"premio": "energia"})
	# risalita verso il porto
	_suolo(280, 286, -3, "sale")
	_suolo(286, 292, -1, "sale")
	_suolo(292, 300, 0)
	_cassa(Vector2(289, 2), "dischi")


## Il magazzino nascosto, fuori dalla mappa: ci si arriva dallo scolo in fondo all'argine.
func _magazzino_nascosto() -> void:
	_rett(596, -6, 620, 1, "sale")
	_rett(596, 1, 598, 7, "sale")
	_rett(618, 1, 620, 7, "sale")
	_rett(596, 5.5, 620, 7, "sale")
	_fondo(598, 1, 618, 5.5, "sale", 0.4)
	_cartello(600, "Un vecchio magazzino delle saline, murato da secoli. Sugli scaffali, attrezzi dei cercatori.")
	_segreto(Vector2(608, 1), "magazzino_murato", "fascio")
	_premio(Vector2(611, 1.9), "punti")
	_premio(Vector2(613, 1.9), "punti")
	_passaggio(Vector2(616, 1), Vector2(246, -5))
	var lume := Node2D.new()
	lume.position = u(608, 4)
	lume.add_to_group("luce")
	lume.set_meta("raggio", 90.0)
	add_child(lume)


## Il ponte di legno sopra la gola: solo disegno, i binari su cui corre il carrello.
func _ponte_di_legno() -> void:
	# i binari: la striscia dei binari, inclinata lungo ogni tratto
	var t := PortoOggetti.tex("rotaia")
	for i in ROTAIA.size() - 1:
		var a := u(ROTAIA[i].x, ROTAIA[i].y)
		var b := u(ROTAIA[i + 1].x, ROTAIA[i + 1].y)
		var tratto := Node2D.new()
		tratto.position = a
		tratto.rotation = (b - a).angle()
		tratto.z_index = -1
		add_child(tratto)
		striscia(tratto, t, Vector2(-2, -7), Vector2(a.distance_to(b) + 4.0, t.get_height()))
	# cavalletti di legno che scendono nella gola
	var x := 150.0
	while x < 236.0:
		var y := _quota_rotaia(x)
		for d in [[5.0, Color(0.3, 0.2, 0.15)], [2.0, Color(0.46, 0.33, 0.24)]]:
			var l := Line2D.new()
			l.points = PackedVector2Array([u(x - 1.2, -22), u(x, y - 0.2), u(x + 1.2, -22)])
			l.width = d[0]
			l.default_color = d[1]
			l.z_index = -2
			add_child(l)
		x += 6.0


func _quota_rotaia(x: float) -> float:
	for i in ROTAIA.size() - 1:
		if x >= ROTAIA[i].x and x <= ROTAIA[i + 1].x:
			return lerpf(ROTAIA[i].y, ROTAIA[i + 1].y, (x - ROTAIA[i].x) / (ROTAIA[i + 1].x - ROTAIA[i].x))
	return ROTAIA[-1].y


func _trave(x: float, y: float) -> void:
	var t := PortoOggetti.Trave.new()
	t.larga = 1.2
	t.position = u(x, y)
	add_child(t)
	# le catene che la tengono appesa al ponte di servizio
	for d in [-0.4, 0.4]:
		var l := Line2D.new()
		l.points = PackedVector2Array([u(x + d, y), u(x + d, 3)])
		l.width = 2.0
		l.default_color = Color(0.3, 0.26, 0.26)
		l.z_index = -1
		add_child(l)
	var tp := PortoOggetti.tex("pontile")
	var r := striscia(self, tp, u(x - 3, 3) - Vector2(0, 6), Vector2(6 * U, tp.get_height()))
	r.z_index = -1


## Dopo una vita persa il carrello torna all'inizio delle rotaie.
func _rimetti_carrello() -> void:
	if is_instance_valid(carrello):
		carrello.rimetti.call_deferred()


# --- Zona 3: il porto arenato ---------------------------------------------------------

func _zona3() -> void:
	_suolo(300, 318, 0, "pietra")
	_salvataggio(Vector2(304, 0))
	_cartello(304, "Il porto arenato. Il fondo è asciutto e profondo: sali sul carico della gru.")
	# il casotto del dazio: la porta è una parete falsa, dentro c'è un frammento
	_rett(307, 2.6, 312, 4, "pietra")
	_rett(311, 0, 312, 2.6, "pietra")
	_falsa(307, 0, 308, 2.6, "pietra")
	_fondo(308, 0, 311, 2.6, "pietra", 0.35)
	_premio(Vector2(308.8, 0.9), "lente")
	_segreto(Vector2(310.2, 0), "casotto_del_dazio", "dischi")
	_baratro(318, 338, -16)
	_rett(318, -30, 319, 0, "pietra")
	_rett(337, -30, 338, 0, "pietra")
	# due gru, una per banchina, coi bracci uniti da una trave: il carico scorre sotto
	var gru := PortoOggetti.Gru.new()
	gru.base = u(315.5, 0)
	gru.a_destra = true
	add_child(gru)
	var gru2 := PortoOggetti.Gru.new()
	gru2.base = u(340.2, 0)
	add_child(gru2)
	var trave := PortoOggetti.tex("trave_ferro")
	var tr := striscia(self, trave, Vector2(u(322.5, 0).x, gru.braccio() - 6.0), Vector2(9.5 * U, trave.get_height()))
	tr.z_index = -1
	var carico := PortoOggetti.Carico.new()
	carico.da = u(321, 0)
	carico.a = u(335, 0)
	carico.periodo = 7.0
	carico.quota_braccio = gru.braccio() + 8.0
	add_child(carico)
	_creatura("tessitore", Vector2(328, 11.6), {"filo_max": 9.5})
	_mostro("falena", Vector2(326, 5))
	# banchina B con lo scafo arenato
	_suolo(338, 360, 0, "pietra")
	_piattaforma(338.5, 341.5, 2.2, "relitto")
	_rett(342, 0, 343, 4, "relitto")
	_rett(343, 3.5, 347, 4, "relitto")
	_rett(347, 3.5, 350, 4, "fragile")
	_rett(350, 3.5, 353, 4, "relitto")
	_rett(353, 0, 354, 4, "relitto")
	_fondo(343, 0, 353, 3.5, "relitto", 0.35)
	_mostro("cannoniere", Vector2(345, 4))
	# l'albero spezzato dello scafo: in cima, un frammento
	_palo(351.5, 4, 8.2)
	_piattaforma(350, 353, 8.2, "relitto")
	_premio(Vector2(350.8, 9.1), "lente")
	_segreto(Vector2(352.2, 8.2), "coffa_dello_scafo", "vita")
	_premio(Vector2(345, 0.9), "lente")
	_premio(Vector2(347, 0.9), "punti")
	_segreto(Vector2(349, 0), "stiva_dello_scafo", "rosa").sempre_premio = true
	_passaggio(Vector2(351.5, 0), Vector2(356, 0))
	_cartello(340, "Ponte marcio: colpo a terra per entrare nello scafo, poi esci a sfera dal portello.")
	# la lanterna del molo abbassa il ponte levatoio
	lanterna_molo = PortoOggetti.LanternaMolo.new()
	lanterna_molo.position = u(358, 0)
	add_child(lanterna_molo)
	ponte = PortoOggetti.Ponte.new()
	ponte.lungo = 7.2
	ponte.position = u(360, 0)
	add_child(ponte)
	lanterna_molo.accesa.connect(ponte.abbassa)
	# senza Torcia: si spezza a colpi il fermo della catena che tiene alzato il ponte
	fermo = PortoOggetti.Fermo.new()
	fermo.position = u(359.6, 6.4)  # davanti al ponte alzato, così una diagonale da terra lo prende
	fermo.aggancio = u(366.5, 0.3)
	add_child(fermo)
	fermo.spezzato.connect(ponte.abbassa)
	_palo(366.5, 0, 1.2)
	_cartello(354, "Il ponte levatoio è alzato. Accendi la lanterna del molo con la Torcia, oppure spezza a colpi il fermo della catena.")
	_baratro(360, 367, -16)
	_rett(366.9, -30, 367.5, 0, "pietra")
	# banchina C: la Corazza fa da guardia al bacino
	_suolo(367, 400, 0, "pietra")
	_mostro("falena", Vector2(372, 4))
	_cassa(Vector2(375, 3.2), "energia")
	_mostro("corazza", Vector2(386, 0), {"premio": "energia"})
	_salvataggio(Vector2(LANTERNA_BACINO, 0))
	_cartello(390, "Il bacino di carenaggio. Sotto la crosta qualcosa scava.")
	cartelli[-1][2] = (ARENA_X0 + 1.0) * U


## Il potenziamento vola dalla lanterna a Nives, quindi non si può saltare.
func _rosa_per_il_boss() -> void:
	if Partita.livelli_armi["rosa"] >= ROSA_PER_IL_BOSS or not Partita.in_gioco() or is_instance_valid(_dono):
		return
	_dono = Premio.new()
	_dono.tipo = "rosa"
	_dono.certo = true
	_dono.almeno = ROSA_PER_IL_BOSS
	_dono.segue = nives
	_dono.position = u(LANTERNA_BACINO, 2.5)
	add_child(_dono)
	hud.avviso("La lanterna del bacino rafforza la Rosa di schegge", 3.0)


# --- Il bacino di carenaggio e il boss -------------------------------------------------------

func _arena() -> void:
	_velo(ARENA_X0, 0, -ARENA_Y)  # si tira dalla banchina, prima dei gradoni
	# gradoni del bacino per scendere
	_suolo(398, ARENA_X1, ARENA_Y, "pietra", 8.0)
	_rett(398, -3, 400, 0, "pietra")
	_piattaforma(400, 402, -3, "pietra")
	_rett(ARENA_X1, ARENA_Y, ARENA_X1 + 12, 20, "pietra")


func _inizia_boss() -> void:
	combattimento = true
	_cancello = _rett(ARENA_X0 - 1.0, ARENA_Y, ARENA_X0, ARENA_Y + 10, "pietra")
	var grata: Polygon2D = _cancello.get_child(1)
	grata.material = null
	grata.color = Color(1, 1, 1, 0)
	var t := PortoOggetti.tex("cancello")
	PortoOggetti.tre_pezzi(grata, t, Vector2(-t.get_width() * 0.5, -5.0 * U), Vector2(t.get_width(), 10.0 * U), 14, true)
	var quota := _cancello.position.y
	_cancello.position.y -= 12 * U
	create_tween().tween_property(_cancello, "position:y", quota, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Suoni.suona("schianto", -4.0)
	camera.limit_left = int((ARENA_X0 - 1.0) * U)
	camera.limit_right = int(ARENA_X1 * U)
	camera.limit_bottom = int(-(ARENA_Y - 2.4) * U)
	camera.limit_top = camera.limit_bottom - 360
	boss = Scolopendra.new()
	boss.livello = self
	boss.x_sinistra = ARENA_X0 * U
	boss.x_destra = ARENA_X1 * U
	boss.suolo = u(0, ARENA_Y).y
	add_child(boss)
	boss.sconfitto.connect(_su_boss_sconfitto)
	hud.boss = boss
	hud.avviso(boss.nome_boss, 2.5)
	Suoni.musica("porto_boss")


func _azzera_arena() -> void:
	if not combattimento or vinto:
		return
	combattimento = false
	_riarmo = 1.0
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	hud.boss = null
	for n in get_tree().get_nodes_in_group("proiettile_nemico"):
		n.queue_free()
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	camera.limit_top = int(limiti.position.y)
	camera.limit_bottom = int(limiti.end.y)
	Suoni.musica("")


func _su_boss_sconfitto() -> void:
	vinto = true
	hud.boss = null
	hud.avviso("Il bacino di carenaggio è libero", 4.0)
	await get_tree().create_timer(1.5).timeout
	Partita.vinci()


# --- Andamento: zone, musica ---------------------------------------------------------

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var x := nives.global_position.x / U
	var z := 0
	for i in ZONE.size():
		if x >= ZONE[i][0]:
			z = i
	if z != _zona:
		_zona = z
		hud.zona(z + 1, ZONE[z][1])
	# anche dopo una vita persa col boss: il tema riprende da qui
	if Partita.in_gioco() and not combattimento and not vinto:
		Suoni.musica("porto")
	if x >= LANTERNA_BACINO:
		_rosa_per_il_boss()
	# scendendo nel bacino di carenaggio compare il suo quadro
	sfondo.interno(_sfuma_fondale(delta, x > ARENA_X0 - ANTICIPO_ARENA))
	_riarmo -= delta
	var nel_bacino := nives.global_position.y > -(ARENA_Y + 0.5) * U
	if _riarmo <= 0.0 and not combattimento and not vinto and nel_bacino and x > ARENA_X0 + 1.5 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_boss()


## Sfondo del porto, dai fondali di Francesco (assets/a_2_porto/fondali, preparati da
## tools/ritaglia_porto.py): sul cielo e sulle mese della Salina, le saline a terrazze al posto
## degli scheletri di navi, il porto con le gru al posto dei relitti e la banchina in primo piano.
## Il bacino di carenaggio è il quadro fisso dell'arena (al posto dell'interno del faro).
class SfondoPorto extends Sfondo:
	func _ready() -> void:
		super._ready()
		_sostituisci(1, "saline", 0.16, 0.08, 10.0)
		_sostituisci(2, "porto_gru", 0.4, 0.2, 90.0)
		_sostituisci(3, "banchina", 1.05, 0.0, 205.0)
		var sf := SpriteFrames.new()
		sf.add_frame("default", load("res://assets/a_2_porto/fondali/bacino.png"))
		_interno.get_child(0).sprite_frames = sf
		_interno.get_child(0).play("default")


	func _sostituisci(i: int, nome: String, fx: float, fy: float, quota: float) -> void:
		var nodo: Node2D = _piani[i][0]
		var sp: Sprite2D = nodo.get_child(0)
		var tex: Texture2D = load("res://assets/a_2_porto/fondali/%s.png" % nome)
		sp.texture = tex
		sp.region_rect = Rect2(0, 0, tex.get_width() * 3, tex.get_height())
		_fondo_piano(nodo, tex)
		_piani[i] = [nodo, fx, fy, float(tex.get_width()), quota]
