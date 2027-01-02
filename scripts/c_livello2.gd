extends LivelloBase
## Bioma C (la grotta), livello 2: «Il Bosco Pallido», una caverna di funghi giganti.
##   1. Il sottobosco          (x -14..118)  i cappelli che fanno rimbalzare, le prime vesce, le nubi
##                                            di spore da disperdere, la larva dei fili
##   2. I cappelli giganti     (x 118..222)  di cappello in cappello sopra il vuoto, le mensole che
##                                            cedono, il pozzo da risalire a rimbalzi
##   3. Le radici              (x 222..326)  la galleria buia, il passaggio basso, gli sfiatatoi
## Poi la radura (x 330..352) con l'Agarico Vecchio, a una sola fase.
## Un solo passo è obbligato per ogni mossa nuova, e viene sempre mostrato prima in un punto sicuro.
## Sei segreti: nessun passaggio obbligato né il boss chiede un'arma da assemblare.
## Oggetti in scripts/grotta2/bosco.gd, creature in creatura_bosco.gd, boss in agarico.gd.
## Prove: tests/prova_c_livello2.gd, tests/prova_c_boss2.gd.

const CreaturaBosco := preload("res://scripts/grotta2/creatura_bosco.gd")
const Agarico := preload("res://scripts/grotta2/agarico.gd")
const Buio := preload("res://scripts/buio.gd")

const ARENA_X0 := 330.0
const ARENA_X1 := 352.0
const ARENA_Y := 16.0
const FONDO := -16.0  # quota di morte dei baratri

const ZONE := [
	[-100.0, "Il sottobosco"],
	[118.0, "I cappelli giganti"],
	[222.0, "Le radici"],
]

var nome_livello := "Il Bosco Pallido"
var titolo_vittoria := "IL BOSCO PALLIDO RESPIRA"
var boss: Node2D
var combattimento := false
var vinto := false
var buio: CanvasLayer
var _zona := -1
var _cancello: StaticBody2D
var _riarmo := 0.0
var _blocchi: Array = []  # [corpo, misura in unità, tipo]


func _costruisci() -> void:
	partenza = Vector2(-7, 0)
	armi_da_trovare = ["eco"]
	tratto_cartelli = 18.0
	limiti = Rect2(-14 * U, -100000, 200000, 200000)
	_zona1()
	_zona2()
	_zona3()
	_arena()
	_lanterne()


## Lanterne segrete (docs/gameplay/lanterne-segrete.md): le accende solo la Torcia e sono tutte facoltative.
func _lanterne() -> void:
	_lanterna(Vector2(69.5, 6.4), "lanterna_conca", "rosa")
	_lanterna_nel_blocco(Vector2(61.25, 12.2), "lanterna_murata", "dischi", "fragile_roccia")
	_lanterna(Vector2(175, 27.6), "lanterna_cima", "energia")  # in alto, fuori portata
	_lanterna_mostri(Vector2(220, 18.6), [[_cavernicolo, "grillo", Vector2(223, 14), {}],
		[_creatura, "vescia", Vector2(216.5, 14), {"x_min": 213.0 * U, "x_max": 223.0 * U}]], "lampo")


func _crea_sfondo() -> Node:
	return SfondoBosco.new()


func _dopo_nives() -> void:
	nives.limite_caduta = 40.0 * U
	Partita.vita_persa.connect(_azzera_arena)
	Partita.fine_partita.connect(_azzera_arena)
	buio = Buio.new()
	buio.nives = nives
	buio.zone = [Rect2(u(233.0, 14.0), Vector2(28.0, 8.0) * U)] as Array[Rect2]
	add_child(buio)


func inizio() -> void:
	_zona = -1


# --- Zona 1: il sottobosco -------------------------------------------------------------------

func _zona1() -> void:
	_rett(-22, -14, -14, 26, "roccia")
	_suolo(-14, 15, 0, "roccia", 30.0)
	_salvataggio(Vector2(-3, 0))
	# segreto: il tronco cavo alle spalle della partenza porta alla tana delle radici
	_tronco_cavo(-10.6, 0, 1.0, Vector2(421, 0))
	_tana_delle_radici()
	_vescia(3.5, 0, 1.0, 6.0)
	_cartello(-1, "Le vesce, colpite, si gonfiano e scoppiano: allontanati prima dello scoppio.")
	_cartello(8, "I cappelli elastici fanno rimbalzare. Tieni premuto Salto per andare più in alto.")
	_cappello(12, 0)
	_suolo(15, 34, 5.5, "roccia", 36.0)
	_scena("funghetti_b", 17.5, 5.5)
	_vescia(22, 5.5, 18.5, 25.0)
	_cassa(Vector2(20, 8.1), "energia")
	# la prima nube: chiude il passo, si disperde sparando
	_cartello(23, "Le nubi di spore bruciano. Sparale, e si disperdono per un po'.")
	_nube(29.5, 6.5, 9.0)
	_nube(29.5, 8.3, 9.0)
	_cavernicolo("grillo", Vector2(32, 5.5))
	# due cappelli sopra il primo vuoto
	_baratro(34, 46, FONDO)
	_cappello_sul_vuoto(37.6, 5.2)
	_cappello_sul_vuoto(42.4, 5.6)
	_premio(Vector2(37.6, 9.6), "punti")
	_premio(Vector2(42.4, 10.0), "punti")
	# il pianoro con la larva; dentro, la camera murata del segreto
	_rett(46, -26, 53.6, 6.5, "roccia")
	_rett(53.6, 4.7, 62, 6.5, "roccia")
	_rett(53.6, -26, 62, 2, "roccia")
	_rett(61, 2, 62, 4.7, "fragile_roccia")
	_fondo(53.6, 2, 61, 4.7, "roccia", 0.45)
	_segreto(Vector2(56.5, 2), "camera_murata", "eco")
	_premio(Vector2(58.6, 2.8), "punti")
	_salvataggio(Vector2(48.5, 6.5))
	_cartello(49, "La larva cala fili appiccicosi: abbassati o passa raccolta a sfera, oppure abbattila.")
	_rett(52, 6.5 + CreaturaBosco.ALTEZZA_VOLTA, 60.5, 17, "roccia")
	_larva(56.5, 6.5)
	_cavernicolo("nottola", Vector2(59.6, 6.5 + CreaturaBosco.ALTEZZA_VOLTA))
	# la conca degli sfiatatoi
	_suolo(62, 84, 2, "roccia", 30.0)
	_vescia(66, 2, 63.6, 69.5)
	_cartello(62, "Una vescia che scoppia può aprire anche la roccia incrinata.")
	_sfiatatoio(73.5, 2, 0.0)
	_sfiatatoio(78, 2, 2.4)
	_scena("tronchetto", 70.8, 2)
	_scena("funghetti_a", 76, 2)
	_cappello(82, 2, false)
	_suolo(84, 101, 6, "roccia", 34.0)
	_salvataggio(Vector2(86, 6))
	_vescia(91, 6, 88.5, 93.0)
	_cavernicolo("chiocciola", Vector2(99, 6))
	# segreto: sopra il cappello grande c'è una mensola che si raggiunge col rimbalzo più alto
	_cappello(95.6, 6)
	for q in [11.0, 13.0, 15.0]:
		_premio(Vector2(95.6, q), "punti")
	_mensola(99.4, 16.4)
	_segreto(Vector2(99.8, 16.4), "mensola_alta", "rosa")
	_rampa(Vector2(101, 6), Vector2(109, 2), 12.0, "roccia")
	_suolo(109, 119, 2, "roccia", 30.0)


# --- Zona 2: i cappelli giganti ------------------------------------------------------------------

func _zona2() -> void:
	_salvataggio(Vector2(112, 2))
	_scena("funghetti_b", 115.6, 2)
	_cartello(112, "I cappelli giganti. Sotto c'è il vuoto: guarda dove atterri.")
	_baratro(119, 150, FONDO)
	_cappello_sul_vuoto(122.4, 2.2)
	_mensola(127.4, 6.6)
	_cappello_sul_vuoto(132, 5.4)
	_nube(136.8, 11.0, 10.0)
	_mensola_fragile(136.8, 9.0)
	_mensola_fragile(141.8, 9.6)
	_mensola_fragile(146.6, 10.2)
	_cartello(125, "Le mensole crepate reggono poco: salta subito.")
	# segreto: sotto la seconda mensola crepata ce n'è una sana, si vede cadendo
	_mensola(141.8, 4.0)
	_segreto(Vector2(141.4, 4.0), "sotto_le_mensole", "dischi")
	_cappello_sul_vuoto(146.6, 3.6)
	_suolo(150, 170, 10, "roccia", 40.0)
	_salvataggio(Vector2(152, 10))
	_rett(154, 10 + CreaturaBosco.ALTEZZA_VOLTA, 161.5, 22, "roccia")
	_larva(157.8, 10)
	_vescia(159, 10, 156.0, 162.5)
	# il pozzo: un cappello, una mensola, un cappello piccolo e si è in cima
	_cappello(165, 10)
	_mensola(168.2, 16.0)
	_cappello(168.6, 16.0, false)
	_rett(170, -26, 186, 21.5, "roccia")
	_salvataggio(Vector2(173, 21.5))
	_sfiatatoio(177, 21.5, 0.6)
	_cavernicolo("grillo", Vector2(181, 21.5))
	_scena("tronchetto", 183.5, 21.5)
	_cassa(Vector2(180, 24.1), "rosa")
	# si scende a rimbalzi
	_baratro(186, 212, FONDO)
	_cappello_sul_vuoto(189.6, 19.0)
	_cappello_sul_vuoto(195, 17.0)
	_mensola(200.4, 18.0)
	_rett(197.6, 18 + CreaturaBosco.ALTEZZA_VOLTA, 203.2, 30, "roccia")
	_larva(200.4, 18.0)
	_cappello_sul_vuoto(206.6, 14.6)
	_premio(Vector2(206.6, 19.0), "punti")
	_suolo(212, 224, 14, "roccia", 40.0)
	_salvataggio(Vector2(214.5, 14))
	_cavernicolo("chiocciola", Vector2(219, 14))


# --- Zona 3: le radici ------------------------------------------------------------------------

func _zona3() -> void:
	_rampa(Vector2(224, 14), Vector2(233, 9), 12.0, "roccia")
	_suolo(233, 281, 9, "roccia", 40.0)
	_cartello(224, "Le radici. Qui la luce non arriva: fidati delle code delle larve.")
	# la galleria buia
	var volta := 9.0 + CreaturaBosco.ALTEZZA_VOLTA
	_rett(233, volta, 250, 22, "roccia")
	_larva(238, 9)
	_larva(244.5, 9)
	_vescia(241, 9, 236.0, 247.5)
	_nube(248.8, 10.0, 9.0)
	_nube(248.8, 11.8, 9.0)
	_cristalli_luce(Vector2(234.6, 9), 0.7)
	# il passaggio basso: solo a sfera
	_rett(250, 10.4, 256, 22, "roccia")
	_cartello(245, "Il passaggio è basso: raccogliti a sfera.")
	_rett(256, volta + 0.6, 261, 22, "roccia")
	_cristalli_luce(Vector2(259.5, 9), 0.8)
	_salvataggio(Vector2(262.5, 9))
	# segreto: in fondo alla conca una parete falsa, sotto la terrazza
	_suolo(281, 300, 9, "roccia", 40.0)
	_rett(281, 11.7, 286.5, 13.2, "roccia")
	_rett(286.5, 9, 300, 13.2, "roccia")
	_fondo(282, 9, 286.5, 11.7, "roccia", 0.4)
	_falsa(281, 9, 282, 11.7, "roccia")
	_segreto(Vector2(284.6, 9), "parete_falsa", "eco")
	_cavernicolo("nottola", Vector2(257.5, volta + 0.6))
	_vescia(269, 9, 265.5, 273.0)
	_sfiatatoio(272.5, 9, 0.0)
	_scena("funghetti_a", 267, 9)
	_cappello(278, 9)
	# la terrazza degli sfiatatoi
	_sfiatatoio(286.5, 13.2, 0.0)
	_sfiatatoio(290.5, 13.2, 1.6)
	_sfiatatoio(294.5, 13.2, 3.2)
	_cassa(Vector2(288.5, 15.8), "energia")
	_cavernicolo("grillo", Vector2(297.5, 13.2))
	# l'ultimo vuoto
	_baratro(300, 316, FONDO)
	_mensola_fragile(303.4, 13.6)
	_cappello_sul_vuoto(308, 12.6)
	_mensola(312.6, 15.4)
	_nube(312.6, 16.9, 10.0)
	_suolo(316, ARENA_X1, ARENA_Y, "roccia", 44.0)
	_salvataggio(Vector2(318, ARENA_Y))
	# segreto: dal cappello piccolo, tenendo Salto e poi col secondo salto, si arriva alla mensola
	_cappello(322, ARENA_Y, false)
	_premio(Vector2(322, 20.0), "punti")
	_premio(Vector2(322, 21.8), "punti")
	_mensola(325.6, 22.6)
	_segreto(Vector2(326.0, 22.6), "mensola_della_radura", "valanga")
	_scena("tronchetto", 326.5, ARENA_Y)


## Fuori dalla mappa: ci si arriva solo dal tronco cavo della partenza.
func _tana_delle_radici() -> void:
	_rett(396, -14, 456, 0, "roccia")
	_rett(396, 0, 412, 20, "roccia")
	_rett(438, 0, 456, 20, "roccia")
	_rett(412, 7, 438, 20, "roccia")
	_fondo(412, 0, 438, 7, "roccia", 0.5)
	_tronco_cavo(415.2, 0, 1.0, Vector2(-7.6, 0))
	_cappello(428.5, 0, false)
	_premio(Vector2(428.5, 4.4), "lente")
	_vescia(431, 0, 430.5, 433.5)
	_scena("funghetti_b", 418.6, 0)
	_scena("tronchetto", 426, 0)
	_cristalli_luce(Vector2(424.6, 0), 0.7)
	_segreto(Vector2(436, 0), "tana_delle_radici", "rosa")
	_officina(Vector2(421.8, 0))


# --- La radura e il boss ---------------------------------------------------------------------------

func _arena() -> void:
	_velo(ARENA_X0, ARENA_Y)
	_rett(ARENA_X1, ARENA_Y - 40, ARENA_X1 + 12, ARENA_Y + 26, "roccia")
	_cappello(ARENA_X0 + 2.6, ARENA_Y)
	_cappello(ARENA_X1 - 2.6, ARENA_Y)


func _inizia_boss() -> void:
	combattimento = true
	_cancello = _rett(ARENA_X0 - 1.0, ARENA_Y, ARENA_X0, ARENA_Y + 12, "roccia")
	_vesti(_cancello, Vector2(1, 12), "roccia")
	var quota := _cancello.position.y
	_cancello.position.y -= 13 * U
	create_tween().tween_property(_cancello, "position:y", quota, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Suoni.suona("schianto", -4.0)
	camera.limit_left = int((ARENA_X0 - 0.5) * U)
	camera.limit_right = int((ARENA_X1 + 0.5) * U)
	camera.limit_bottom = int(-(ARENA_Y - 2.4) * U)
	camera.limit_top = camera.limit_bottom - 360
	boss = Agarico.new()
	boss.livello = self
	boss.x_sinistra = ARENA_X0 * U
	boss.x_destra = ARENA_X1 * U
	boss.suolo = u(0, ARENA_Y).y
	add_child(boss)
	boss.sconfitto.connect(_su_boss_sconfitto)
	hud.boss = boss
	hud.avviso(boss.nome_boss, 2.5)
	Suoni.musica("grotta_boss")


func _azzera_arena() -> void:
	if not combattimento or vinto:
		return
	combattimento = false
	_riarmo = 1.0
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	hud.boss = null
	for gruppo in ["proiettile_nemico", "agarico_prole"]:
		for n in get_tree().get_nodes_in_group(gruppo):
			n.queue_free()
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	camera.limit_top = int(limiti.position.y)
	camera.limit_bottom = int(limiti.end.y)
	Suoni.musica("")
	_zona = -1


func _su_boss_sconfitto() -> void:
	vinto = true
	hud.boss = null
	hud.avviso("Il bosco torna a respirare", 4.0)
	await get_tree().create_timer(1.5).timeout
	Partita.vinci()


# --- Andamento: zone, musica -------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var x := nives.global_position.x / U
	var z := 0
	for i in ZONE.size():
		if x >= ZONE[i][0]:
			z = i
	if x > 400.0:
		z = _zona  # nella tana il cartello della zona non cambia
	if z != _zona and not combattimento and not vinto:
		_zona = z
		hud.zona(z + 1, ZONE[z][1])
	# anche dopo una vita persa col boss: il tema riprende da qui
	if Partita.in_gioco() and not combattimento and not vinto:
		Suoni.musica("grotta")
	sfondo.interno(_sfuma_fondale(delta, x > ARENA_X0 - ANTICIPO_ARENA and x < 400.0))
	_riarmo -= delta
	var dentro := nives.global_position.y > -(ARENA_Y + 4.0) * U
	if _riarmo <= 0.0 and not combattimento and not vinto and dentro and x > ARENA_X0 + 1.2 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_boss()


# --- Costruttori del bosco ------------------------------------------------------------------------------

func _cappello(x: float, y: float, grande := true, gambo := 0.0) -> Node2D:
	var c := Bosco.Cappello.new()
	c.grande = grande
	c.gambo = gambo * U
	c.position = u(x, y)
	add_child(c)
	return c


## Cappello su un gambo che sale dal vuoto: si dà la quota della cima.
func _cappello_sul_vuoto(x: float, cima: float, grande := true) -> Node2D:
	return _cappello(x, cima - Bosco.Cappello.ALTO[grande] / U, grande, cima - FONDO + 6.0)


func _nube(x: float, y: float, ricresce := 0.0) -> Node2D:
	var n := Bosco.Nube.new()
	n.position = u(x, y)
	n.ricresce = ricresce
	add_child(n)
	return n


func _sfiatatoio(x: float, y: float, scarto: float) -> Node2D:
	var s := Bosco.Sfiatatoio.new()
	s.position = u(x, y)
	s.scarto = scarto
	add_child(s)
	return s


func _mensola_fragile(x: float, y: float) -> Node2D:
	var m := Bosco.MensolaFragile.new()
	m.position = u(x, y)
	add_child(m)
	return m


## Mensola sana, larga 3,6 unità e centrata in x: si attraversa da sotto.
func _mensola(x: float, y: float) -> StaticBody2D:
	var m := StaticBody2D.new()
	m.position = u(x, y)
	var f := Bosco.forma(m, Vector2(3.6 * U - 6.0, 0.5 * U), Vector2(0, 0.25 * U))
	f.one_way_collision = true
	f.one_way_collision_margin = 6.0
	var s := Sprite2D.new()
	s.texture = Bosco.tex("mensola")
	s.centered = false
	s.offset = Vector2(-s.texture.get_width() * 0.5, -1)
	m.add_child(s)
	add_child(m)
	return m


## Oggetto di scena appoggiato al suolo, dietro a Nives.
func _scena(nome: String, x: float, y: float, specchia := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Bosco.tex(nome)
	s.centered = false
	s.flip_h = specchia
	s.position = u(x, y) + Vector2(-s.texture.get_width() * 0.5, -s.texture.get_height() + 3.0)
	s.z_index = -1
	add_child(s)
	return s


## Tronco cavo: galleria in cui si entra rotolando. L'imboccatura è in x, il tronco le sta dietro
## (verso 1: aperto a destra).
func _tronco_cavo(x: float, y: float, verso: float, arrivo: Vector2) -> void:
	var s := _scena("tronco_cavo", x - verso * 1.25, y, verso < 0.0)
	s.position.y += 2.0
	var p := _passaggio(Vector2(x, y), arrivo)
	p.self_modulate.a = 0.0  # l'arco di roccia non si disegna: c'è il tronco


func _vescia(x: float, y: float, x0: float, x1: float) -> Node2D:
	return _creatura("vescia", Vector2(x, y), {"x_min": x0 * U, "x_max": x1 * U})


## Larva appesa sopra il pavimento a quota y (la volta deve stare ALTEZZA_VOLTA più in alto).
func _larva(x: float, y: float) -> Node2D:
	return _creatura("larva", Vector2(x, y + CreaturaBosco.ALTEZZA_VOLTA))


func _creatura(specie: String, pos: Vector2, opzioni := {}) -> Node2D:
	var c := CreaturaBosco.new()
	c.specie = specie
	for k in opzioni:
		c.set(k, opzioni[k])
	c.position = u(pos.x, pos.y)
	add_child(c)
	return c


# --- Terreno: le tavole del bosco -------------------------------------------------------------------------
# I blocchi nascono coi costruttori comuni; a livello costruito prendono i terreni ritagliati
# (assets/c_2_bosco/scena): riempimento scuro, una fila di radici chiare sotto la cima, la cima di
# micelio che sporge, i fianchi di sassi dove il blocco è scoperto, le radici appese sotto le volte.
# Le collisioni non cambiano. Stesso metodo del livello 2 della montagna.

func _blocco(centro: Vector2, misura: Vector2, tipo := "roccia", angolo := 0.0) -> StaticBody2D:
	var corpo := super._blocco(centro, misura, tipo, angolo)
	corpo.set_meta("angolo", angolo)
	_blocchi.append([corpo, misura, tipo])
	return corpo


func _falsa(x0: float, y0: float, x1: float, y1: float, tipo := "roccia") -> StaticBody2D:
	var b := super._falsa(x0, y0, x1, y1, tipo)
	b.z_index = 1
	return b


func _rifinisci_blocchi() -> void:
	for b in _blocchi:
		if is_instance_valid(b[0]):
			_vesti(b[0], b[1], b[2])


func _fondo(x0: float, y0: float, x1: float, y1: float, tipo := "roccia", scuro := 0.45) -> Polygon2D:
	var poli := super._fondo(x0, y0, x1, y1, tipo, scuro)
	_riempi(poli, poli.position)
	poli.color = Color(scuro, scuro * 0.92, scuro * 1.05)
	return poli


func _riempi(poli: Polygon2D, scarto: Vector2) -> void:
	poli.material = null
	poli.texture = Bosco.tex("pieno")
	poli.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	poli.texture_offset = scarto


func _rampa(da: Vector2, a: Vector2, spessore := 12.0, tipo := "roccia") -> void:
	super._rampa(da, a, spessore, tipo)
	var sotto: Polygon2D = get_child(get_child_count() - 1)
	_riempi(sotto, Vector2.ZERO)
	sotto.color = Color(0.92, 0.88, 0.94)


## Una striscia che ripete la sua immagine e si ferma dove finisce il riquadro.
static func _striscia(padre: Node, nome: String, pos: Vector2, misura: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Bosco.tex(nome)
	r.stretch_mode = TextureRect.STRETCH_TILE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = pos
	r.size = misura
	padre.add_child(r)
	return r


## Il punto (pixel, del livello) sta dentro un altro blocco dritto?
func _coperto(p: Vector2, tranne: Node2D) -> bool:
	for b in _blocchi:
		if b[0] == tranne or not is_instance_valid(b[0]) or b[0].is_in_group("falsa") or b[2].begins_with("fragile"):
			continue
		var m: Vector2 = b[1] * U * 0.5
		var q: Vector2 = (p - b[0].position).rotated(-b[0].rotation)
		if absf(q.x) <= m.x and absf(q.y) <= m.y:
			return true
	return false


func _vesti(corpo: StaticBody2D, misura: Vector2, tipo: String) -> void:
	var poli: Polygon2D = corpo.get_child(1)
	var w := misura.x * U
	var h := misura.y * U
	var m := Vector2(w, h) * 0.5
	poli.material = null
	if tipo.begins_with("fragile"):
		poli.color = Color(1, 1, 1, 0)
		_striscia(poli, "fragile_1", -m, Vector2(w, h))
		return
	_riempi(poli, corpo.position)
	# il riempimento scurisce in profondità: l'occhio resta sulla cima, dove si cammina
	var fondo := clampf(h / (9.0 * U), 0.0, 1.0)
	var chiaro := Color(1.0, 0.96, 1.02)
	var scuro := chiaro.lerp(Color(0.3, 0.27, 0.34), fondo)
	var a_meta := minf(h, 9.0 * U)
	poli.polygon = PackedVector2Array([Vector2(-m.x, -m.y), Vector2(m.x, -m.y), Vector2(m.x, -m.y + a_meta), Vector2(m.x, m.y), Vector2(-m.x, m.y), Vector2(-m.x, -m.y + a_meta)])
	poli.vertex_colors = PackedColorArray([chiaro, chiaro, scuro, scuro, scuro, scuro])
	poli.polygons = [PackedInt32Array([0, 1, 2, 5]), PackedInt32Array([5, 2, 3, 4])]
	var dritto := corpo.rotation == 0.0
	var libero_sx := dritto and not _coperto(corpo.position + Vector2(-m.x - 4, -m.y + 6), corpo)
	var libero_dx := dritto and not _coperto(corpo.position + Vector2(m.x + 4, -m.y + 6), corpo)
	var cima_libera := not dritto or not _coperto(corpo.position + Vector2(0, -m.y - 4), corpo)
	# una rampa continua un po' sotto terra dal lato più basso (sta dietro al blocco vicino): così
	# all'attacco col piano non resta un cuneo buio
	var sx := 0.0
	var dx := 0.0
	if corpo.rotation > 0.0:
		dx = 44.0
	elif corpo.rotation < 0.0:
		sx = 44.0
	if cima_libera and h > 40.0:
		_striscia(poli, "radici", Vector2(-m.x - sx, -m.y + 20), Vector2(w + sx + dx, minf(48.0, h - 20)))
	# fianchi, fin dove sono scoperti
	for lato in [[libero_sx, -1.0, "lato_sx"], [libero_dx, 1.0, "lato_dx"]]:
		if not lato[0]:
			continue
		var fino := 0.0
		while fino < h and not _coperto(corpo.position + Vector2(lato[1] * (m.x + 4), -m.y + fino + 6), corpo):
			fino += 12.0
		fino = minf(fino, h)
		_striscia(poli, lato[2], Vector2(-m.x - 5 if lato[1] < 0.0 else m.x - 19, -m.y), Vector2(24, fino))
	# sotto: radici appese alle volte, un orlo corto sotto le lastre
	if dritto and not _coperto(corpo.position + Vector2(0, m.y + 4), corpo) and h < 16.0 * U:
		if h > 2.0 * U:
			var s := _striscia(poli, "sotto", Vector2(-m.x, m.y - 9), Vector2(w, 47))
			s.show_behind_parent = false
			s.z_index = -1
			_striscia(poli, "orlo", Vector2(-m.x, m.y - 14), Vector2(w, 16))
		else:
			_striscia(poli, "orlo", Vector2(-m.x, m.y - 14), Vector2(w, 24))
	if cima_libera:
		_striscia(poli, "cima", Vector2(-m.x - sx, -m.y - 10), Vector2(w + sx + dx, 34))
		if libero_sx and w > 90.0:
			_striscia(poli, "cima_sx", Vector2(-m.x - 5, -m.y - 10), Vector2(41, 34))
		if libero_dx and w > 90.0:
			_striscia(poli, "cima_dx", Vector2(m.x - 36, -m.y - 10), Vector2(41, 34))


## Spore sospese al posto della sabbia portata dal vento.
func _vento() -> void:
	var strato := CanvasLayer.new()
	strato.layer = 3
	add_child(strato)
	var v := CPUParticles2D.new()
	v.position = Vector2(320, 180)
	v.amount = 26
	v.lifetime = 9.0
	v.preprocess = 9.0
	v.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	v.emission_rect_extents = Vector2(340, 190)
	v.direction = Vector2(-0.4, -1)
	v.spread = 40.0
	v.gravity = Vector2.ZERO
	v.initial_velocity_min = 4.0
	v.initial_velocity_max = 14.0
	v.scale_amount_min = 1.0
	v.scale_amount_max = 2.0
	v.color = Color(1.0, 0.8, 0.5, 0.45)
	v.color_ramp = Cicli.dissolvenza()
	strato.add_child(v)


## La caverna: fondo buio coi funghi lontani, una fila di funghi giganti velati, radici in primo
## piano; nell'arena il quadro della radura.
class SfondoBosco extends Sfondo:
	const DIR := "res://assets/c_2_bosco/fondali/"

	func _ready() -> void:
		super._ready()
		_quadro(get_child(0).get_child(0), "caverna")
		get_child(0).get_child(0).position.y = 0.0
		get_child(0).get_child(0).visible = false
		_sostituisci(0, "caverna", 0.05, 0.0, 0.0)
		# più alta dello schermo: i cappelli della tavola sono tagliati in alto e lì non si devono vedere
		_sostituisci(1, "funghi", 0.25, 0.04, -38.0)
		# velati e bui: non devono sembrare cappelli su cui rimbalzare
		_piani[1][0].modulate = Color(0.4, 0.34, 0.44)
		_piani[2][0].visible = false
		_sostituisci(3, "primo_piano", 1.05, 0.0, 292.0)
		_piani[3][0].modulate = Color(0.55, 0.5, 0.6)
		_quadro(_interno.get_child(0), "arena")

	func _quadro(sp: AnimatedSprite2D, nome: String) -> void:
		var sf := SpriteFrames.new()
		sf.add_frame("default", load(DIR + nome + ".png"))
		sp.sprite_frames = sf
		sp.play("default")

	func _sostituisci(i: int, nome: String, fx: float, fy: float, quota: float) -> void:
		var nodo: Node2D = _piani[i][0]
		var sp: Sprite2D = nodo.get_child(0)
		var tex: Texture2D = load(DIR + nome + ".png")
		sp.texture = tex
		sp.region_rect = Rect2(0, 0, tex.get_width() * 3, tex.get_height())
		nodo.modulate = Color.WHITE
		_fondo_piano(nodo, tex)
		_piani[i] = [nodo, fx, fy, float(tex.get_width()), quota]
