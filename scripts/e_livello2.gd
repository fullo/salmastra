extends LivelloCitta
## Bioma E (la città riemersa), livello 2: «Le Condotte», cisterne e tubi asciutti sotto la città.
##   1. La cisterna asciutta  (x -14..108)   il vapore bianco solleva chi sta in piedi, la sfera resta a terra;
##                                            il primo tubo che spara
##   2. I grandi tubi         (x 108..211)   di tubo in tubo sopra il vuoto, la valvola e la saracinesca
##   3. La sala delle pompe   (x 211..309)   vapore che brucia, la valvola a tempo, l'ultimo sparo
## Poi la vasca di raccolta (x 320..341) con il Siluro delle Condotte, a una sola fase.
## Ogni mossa nuova si vede prima in un punto dove sbagliare non costa una vita.
## Dieci segreti, tre dei quali sono lanterne da accendere con la Torcia; una quarta lanterna sveglia dei mostri.
## Nessun passaggio obbligato né il boss chiede un'arma da assemblare.
## Oggetti in scripts/condotte/condotte.gd, creature in creatura_condotte.gd, boss in siluro.gd.
## Prove: tests/prova_e_livello2.gd, tests/prova_e_boss2.gd.

const CreaturaCondotte := preload("res://scripts/condotte/creatura_condotte.gd")
const Siluro := preload("res://scripts/condotte/siluro.gd")

const ARENA_X0 := 320.0
const ARENA_X1 := 341.0
const ARENA_Y := 15.0
const FONDO := -14.0  # quota di morte dei baratri

var nome_livello := "Le Condotte"
var titolo_vittoria := "LE CONDOTTE TORNANO A TACERE"
var _blocchi: Array = []  # [corpo, misura in unità, tipo]


func _costruisci() -> void:
	partenza = Vector2(-7, 0)
	tratto_cartelli = 18.0
	zone_nomi = [[-100.0, "La cisterna asciutta"], [108.0, "I grandi tubi"], [211.0, "La sala delle pompe"]]
	musica_livello = "condotte"
	musica_boss = "condotte_boss"
	arena_x0 = ARENA_X0
	arena_x1 = ARENA_X1
	arena_y = ARENA_Y - 1.4  # sotto il pavimento resta posto per la barra del boss
	arena_alta = 13.4
	ingresso_boss = 1.2
	testo_vittoria = "Le condotte tornano a tacere"
	armi_da_trovare = ["calamita"]
	limiti = Rect2(-14 * U, -100000, 200000, 200000)
	_zona1()
	_zona2()
	_zona3()
	_arena()


func _crea_sfondo() -> Node:
	return SfondoCondotte.new()


func _dopo_nives() -> void:
	super._dopo_nives()
	_crea_boss()


# --- Zona 1: la cisterna asciutta ---------------------------------------------------------------

func _zona1() -> void:
	_rett(-22, -14, -14, 26, "mattoni")
	_suolo(-14, 16, 0, "mattoni", 30.0)
	_salvataggio(Vector2(-3, 0))
	_scena("attrezzi", 4.0, 0)
	_cartello(5, "Il vapore bianco solleva chi sta in piedi. In cima si resta sospesi: poi salta.")
	_getto(13.4, 0, 6.2)
	_suolo(16, 34, 5.4, "mattoni", 34.0)
	_anguilla(33.0, 5.4, 19, 30.5)
	_cartello(18, "Quando l'anguilla accende la lampadina, salta: la scintilla corre a terra.")
	# sotto la volta che brucia il vapore solleva: a sfera si resta giù
	_suolo(34, 57.5, 5.4, "mattoni", 2.4)
	_cartello(33, "La sfera è pesante: il vapore bianco non la solleva.")
	_rett(37.5, 10.2, 49, 24, "mattoni")
	for x in [40.5, 45.5]:
		_getto(x, 5.4, 4.2)
		_getto(x, 10.2, 1.7, {"caldo": true, "giu": true})
	# due tubi: la freccia di sale indica quello di sinistra. Quello di destra porta alla camera qui sotto
	_cartello(48, "Entra nel tubo a sfera: ti spara dall'altra parte.")
	_tubo([Vector2(52.2, 6.3), Vector2(52.2, 9.6), Vector2(58.0, 9.6)], Vector2(16.5, 10))
	_tubo([Vector2(55.8, 6.3), Vector2(55.8, 0.7), Vector2(51.0, 0.7)], Vector2(-5, 2))
	_freccia(54.0, 8.2)
	_rett(34, -30, 57.5, -0.2, "mattoni")
	_rett(52.5, -0.2, 57.5, 3.0, "mattoni")
	_fondo(34, -0.2, 52.5, 3.0, "parete")
	_segreto(Vector2(44, -0.2), "tubo_di_destra", "rosa")
	_premio(Vector2(47, 0.8), "punti")
	_tubo([Vector2(38.4, 0.7), Vector2(35.6, 0.7), Vector2(35.6, 6.4)], Vector2(1.5, 9))
	_baratro(57.5, 70, FONDO)
	_suolo(70, 92, 5.4, "mattoni", 34.0)
	_salvataggio(Vector2(73.5, 5.4))
	_rett(77, 12.0, 87, 24, "mattoni")
	_patella(82, 12.0, PI)
	_cartello(75, "La patella chiusa para tutto. Trema, si apre e spara: colpiscila allora.")
	_lanterna(Vector2(85.4, 10.4), "lanterna_della_volta", "rosa", "catena", 1.2)
	_scena("attrezzi", 88, 5.4)
	_lanterna_nel_blocco(Vector2(91, 6.4), "lanterna_murata", "dischi", "fragile_mattoni", 2.0)
	_suolo(92, 110, 8, "mattoni", 36.0)
	_della_citta("topo", Vector2(102, 8))
	# segreto: la cisterna sopra il getto; ci si arriva saltando dalla cima della colonna
	_getto(96.4, 8, 8.2, {"periodo": 4.2, "soffio": 2.2})
	_rett(98.4, 15.4, 106, 16.6, "mattoni")
	_rett(105, 16.6, 106, 20.4, "mattoni")
	_rett(99.6, 20.4, 106, 21.6, "mattoni")
	_fondo(99.6, 16.6, 105, 20.4, "impianti")
	_segreto(Vector2(103.4, 16.6), "cisterna_alta", "dischi")
	_cassa(Vector2(102, 10.4), "energia")


# --- Zona 2: i grandi tubi ------------------------------------------------------------------------

func _zona2() -> void:
	_salvataggio(Vector2(107.4, 8))
	_baratro(110, 150, FONDO)
	_condotta(112.4, 121.6, 9.4)
	_premio(Vector2(117, 11.6), "punti")
	_pilone(124.6, 127.6, 7.4)
	_getto(126.1, 7.4, 6.0, {"periodo": 3.6, "soffio": 2.0})
	_passerella(129, 136.4, 13.2)
	_cartello(127, "Quel vetro sul tubo sembra sottile.")
	# segreto: rotto il vetro d'ispezione, il tubo perde proprio lì e spara in alto
	_tubo([Vector2(134.6, 14.1), Vector2(141.6, 14.1), Vector2(141.6, 8.2), Vector2(146, 8.2)], Vector2(9, 6),
		{"finestra": u(138.4, 14.1), "lancio_finestra": Vector2(4.2, 22)})
	_passerella(139.8, 144.6, 19.4)
	_segreto(Vector2(143, 19.4), "vetro_di_ispezione", "folgore")
	_suolo(150, 178, 6, "mattoni", 36.0)
	_salvataggio(Vector2(152.4, 6))
	# la valvola: da sinistra alza la saracinesca, da destra apre un tubo che porta sul tetto
	_cartello(153, "Spara alla valvola: gira dalla parte opposta a te.")
	var grata := _paratoia(166, 6)
	var tetto := _tubo([Vector2(155.4, 6.9), Vector2(155.4, 18), Vector2(158.6, 18)], Vector2(10.5, 3), {"chiuso": true})
	_valvola(159.4, 6, [grata], [tetto])
	_rett(163, 8.35, 169, 16, "mattoni")
	_fondo(163, 6, 169, 8.35, "parete")
	_segreto(Vector2(167.4, 16), "valvola_rovescia", "eco")
	_patella(163, 11.4, -PI * 0.5)
	_della_citta("piccione", Vector2(172.5, 6))
	_lanterna_mostri(Vector2(173, 10.6), [[_della_citta, "topo", Vector2(176.5, 6), {}], [_della_citta, "piccione", Vector2(170.4, 6), {}]], "energia")
	# di tubo in tubo
	_baratro(178, 211, FONDO)
	_tubo([Vector2(175.4, 6.9), Vector2(180.4, 6.9), Vector2(180.4, 12.6)], Vector2(7.5, 10))
	_passerella(183.6, 191.6, 11)
	# segreto: il vapore che sale dalla grata viene da un ripiano qui sotto
	_getto(189.6, 2, 10.2)
	_passerella(186.6, 191, 2)
	_segreto(Vector2(187.4, 2), "sotto_la_grata", "folgore")
	_cassa(Vector2(186, 13.4), "energia")
	_pilone(194.2, 197.2, 8)
	_getto(195.7, 8, 7.2, {"periodo": 3.6, "soffio": 2.0, "scarto": 1.0})
	_passerella(199.4, 205.6, 14.6)
	_patella(202, 14.1, PI)
	_tubo([Vector2(204, 15.5), Vector2(207.6, 15.5), Vector2(207.6, 9.4), Vector2(209.4, 9.4)], Vector2(6, 3))


# --- Zona 3: la sala delle pompe -------------------------------------------------------------------

func _zona3() -> void:
	_suolo(211, 236, 7, "mattoni", 40.0)
	_salvataggio(Vector2(214, 7))
	_cartello(214, "Il vapore arancio brucia anche la sfera: passa quando la bocchetta tace.")
	_getto(219.4, 7, 4.2, {"caldo": true, "periodo": 3.2, "soffio": 1.3})
	_getto(223.8, 7, 4.2, {"caldo": true, "periodo": 3.2, "soffio": 1.3, "scarto": 1.6})
	# lassù non si arriva: si può solo illuminarla da terra
	_lanterna(Vector2(216.6, 12.7), "lanterna_lontana", "folgore")
	# segreto: la bocca della fontana asciutta è una galleria
	var fontana := _scena("fontana", 228.6, 7)
	fontana.z_index = -1
	var p := _passaggio(Vector2(228.6, 7), Vector2(410, 0))
	p.self_modulate.a = 0.0
	_vasca()
	# il pozzo: vapore e patelle
	_getto(233.8, 7, 10.2, {"periodo": 4.0, "soffio": 2.4})
	_passerella(229.6, 232.2, 13.4)
	_suolo(236, 256, 17, "mattoni", 50.0)
	_patella(236, 12.6, -PI * 0.5)
	_salvataggio(Vector2(238.4, 17))
	_della_citta("piccione", Vector2(241, 17))
	# il cunicolo: a sfera, fra un soffio e l'altro
	_rett(243, 18.4, 249, 30, "mattoni")
	_getto(246, 17, 1.4, {"caldo": true, "periodo": 3.0, "soffio": 1.1})
	_cartello(240, "Il cunicolo è basso: aspetta che la bocchetta taccia, poi rotola.")
	# la valvola a tempo
	_cartello(250, "Questa valvola torna indietro da sola. Corri!")
	var grata := _paratoia(271, 13)
	_valvola(253, 17, [grata], [], 9.0)
	_baratro(256, 264, FONDO)
	_condotta(258, 262, 15.4)
	_suolo(264, 274, 13, "mattoni", 44.0)
	_rett(268, 15.35, 274, 26, "mattoni")
	_fondo(268, 13, 274, 15.35, "parete")
	_patella(268, 18.4, -PI * 0.5)
	# segreto: il pavimento incrinato
	_suolo(274, 278, 13, "mattoni", 1.6)
	_rett(278, 11.4, 280, 13, "fragile_mattoni")
	_suolo(280, 294, 13, "mattoni", 1.6)
	_rett(274, -30, 294, 7.6, "mattoni")
	_rett(288.6, 7.6, 294, 11.4, "mattoni")
	_fondo(274, 7.6, 288.6, 11.4, "impianti")
	_segreto(Vector2(276, 7.6), "pavimento_incrinato", "rosa")
	_premio(Vector2(282, 8.6), "lente")
	_tubo([Vector2(284, 8.5), Vector2(286.8, 8.5), Vector2(286.8, 14.0)], Vector2(-2, 8))
	_salvataggio(Vector2(276, 13))
	_anguilla(293.6, 13, 281, 290.6)
	# l'ultimo sparo
	_baratro(294, 309, FONDO)
	_tubo([Vector2(289.4, 13.9), Vector2(289.4, 19.4), Vector2(299.6, 19.4)], Vector2(15.5, 5))
	_suolo(309, ARENA_X1, ARENA_Y, "mattoni", 46.0)
	_salvataggio(Vector2(313, ARENA_Y))


## Fuori dalla mappa: ci si arriva solo dalla bocca della fontana.
func _vasca() -> void:
	_rett(388, -14, 446, 0, "mattoni")
	_rett(388, 0, 404, 20, "mattoni")
	_rett(430, 0, 446, 20, "mattoni")
	_rett(404, 7, 430, 20, "mattoni")
	_fondo(404, 0, 430, 7, "impianti")
	_scena("fontana", 407, 0).z_index = -1
	var p := _passaggio(Vector2(407, 0), Vector2(226, 7))
	p.self_modulate.a = 0.0
	_patella(418, 7, PI)
	_della_citta("ragno", Vector2(412.5, 7))
	_premio(Vector2(422, 1.0), "punti")
	_segreto(Vector2(427.6, 0), "fontana_asciutta", "valanga")
	_officina(Vector2(424.6, 0))


# --- La vasca di raccolta e il boss ------------------------------------------------------------------

func _arena() -> void:
	_velo(ARENA_X0, ARENA_Y)
	_rett(ARENA_X1, ARENA_Y - 40, ARENA_X1 + 12, ARENA_Y + 26, "mattoni")


func _nuovo_boss() -> Node2D:
	var b := Siluro.new()
	b.livello = self
	b.x_sinistra = ARENA_X0 * U
	b.x_destra = ARENA_X1 * U
	b.suolo = u(0, ARENA_Y).y
	return b


## Nell'arena la telecamera sta ferma: le quattro bocche del fondale devono combaciare con quelle da cui
## esce il Siluro.
func _inizia_boss() -> void:
	super._inizia_boss()
	_vesti(_cancello, Vector2(1, arena_alta), "mattoni")
	camera.limit_left = int(ARENA_X0 * U) - 15
	camera.limit_right = camera.limit_left + 640


func _azzera_arena() -> void:
	if combattimento and not vinto:
		for gruppo in ["proiettile_nemico", "siluro_prole"]:
			for n in get_tree().get_nodes_in_group(gruppo):
				n.queue_free()
	super._azzera_arena()


# --- Costruttori delle condotte ------------------------------------------------------------------------

## Getto di vapore: `alto` in unità. Opzioni: caldo, giu, periodo (0 = continuo), soffio, scarto.
func _getto(x: float, y: float, alto: float, opzioni := {}) -> Node2D:
	var g := Condotte.Getto.new()
	g.alto = alto * U
	for k in opzioni:
		g.set(k, opzioni[k])
	g.position = u(x, y)
	add_child(g)
	return g


## Tubo che spara la sfera. `punti` in unità; il primo sta 0,9 sopra il pavimento della bocca.
func _tubo(punti: Array, lancio: Vector2, opzioni := {}) -> Node2D:
	var t := Condotte.Tubo.new()
	for p in punti:
		t.punti.append(u(p.x, p.y))
	t.lancio = lancio
	for k in opzioni:
		t.set(k, opzioni[k])
	add_child(t)
	return t


func _valvola(x: float, y: float, dritti: Array, rovesci := [], dura := 0.0) -> Node2D:
	var v := Condotte.Valvola.new()
	v.dritti = dritti
	v.rovesci = rovesci
	v.dura = dura
	v.position = u(x, y)
	add_child(v)
	return v


func _paratoia(x: float, y: float) -> Node2D:
	var p := Condotte.Paratoia.new()
	p.position = u(x, y)
	add_child(p)
	return p


func _freccia(x: float, y: float) -> void:
	var f := Condotte.Freccia.new()
	f.position = u(x, y)
	add_child(f)


## Un piano sottile che si attraversa da sotto.
func _sottile(x0: float, x1: float, y: float) -> StaticBody2D:
	var c := StaticBody2D.new()
	c.position = u(x0, y)
	var w := (x1 - x0) * U
	var f := Condotte.forma(c, Vector2(w, 0.5 * U), Vector2(w * 0.5, 0.25 * U))
	f.one_way_collision = true
	f.one_way_collision_margin = 6.0
	add_child(c)
	return c


func _passerella(x0: float, x1: float, y: float) -> StaticBody2D:
	var c := _sottile(x0, x1, y)
	var w := (x1 - x0) * U
	_striscia(c, "passerella", Vector2(0, -5), Vector2(w, 24))
	for r in [["ringhiera_sx", 0.0], ["ringhiera_dx", w - 45.0]]:
		var s := Sprite2D.new()
		s.texture = Condotte.tex(r[0])
		s.centered = false
		s.position = Vector2(r[1], -23)
		s.z_index = -1
		s.modulate = Color(0.8, 0.76, 0.8)
		c.add_child(s)
	return c


## Una condotta su cui si cammina.
func _condotta(x0: float, x1: float, y: float) -> StaticBody2D:
	var c := _sottile(x0, x1, y)
	var w := (x1 - x0) * U
	_striscia(c, "tubo", Vector2(24, -3), Vector2(w - 48, 44))
	for r in [["tubo_sx", -4.0], ["tubo_dx", w - 48.0]]:
		var s := Sprite2D.new()
		s.texture = Condotte.tex(r[0])
		s.centered = false
		s.position = Vector2(r[1], -5)
		c.add_child(s)
	return c


## Pilone stretto che sale dal fondo del vuoto.
func _pilone(x0: float, x1: float, y: float) -> void:
	_rett(x0, FONDO - 14.0, x1, y, "mattoni")


## Oggetto di scena appoggiato al suolo, dietro a Nives.
func _scena(nome: String, x: float, y: float, specchia := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Condotte.tex(nome)
	s.centered = false
	s.flip_h = specchia
	s.position = u(x, y) + Vector2(-s.texture.get_width() * 0.5, -s.texture.get_height() + 3.0)
	s.z_index = -2
	add_child(s)
	return s


## Anguilla: x è la bocca del tubo, che guarda a sinistra (verso -1) o a destra.
func _anguilla(x: float, y: float, x0: float, x1: float, verso := -1.0) -> Node2D:
	return _creatura("anguilla", Vector2(x, y), {"x_min": x0 * U, "x_max": x1 * U, "verso": verso})


func _patella(x: float, y: float, posa := 0.0) -> Node2D:
	return _creatura("patella", Vector2(x, y), {"posa": posa})


func _creatura(specie: String, pos: Vector2, opzioni := {}) -> Node2D:
	var c := CreaturaCondotte.new()
	c.specie = specie
	for k in opzioni:
		c.set(k, opzioni[k])
	c.position = u(pos.x, pos.y)
	add_child(c)
	return c


# --- Terreno: le tavole delle condotte ------------------------------------------------------------------
# Stesso metodo del livello 2 del deserto: i blocchi nascono coi costruttori comuni e a livello costruito
# prendono i terreni ritagliati (assets/e_2_condotte/scena). Le collisioni non cambiano.

func _blocco(centro: Vector2, misura: Vector2, tipo := "mattoni", angolo := 0.0) -> StaticBody2D:
	var corpo := super._blocco(centro, misura, tipo, angolo)
	corpo.set_meta("angolo", angolo)
	_blocchi.append([corpo, misura, tipo])
	return corpo


func _falsa(x0: float, y0: float, x1: float, y1: float, tipo := "mattoni") -> StaticBody2D:
	var b := super._falsa(x0, y0, x1, y1, tipo)
	b.z_index = 1
	return b


func _rifinisci_blocchi() -> void:
	super._rifinisci_blocchi()
	for b in _blocchi:
		if is_instance_valid(b[0]):
			_vesti(b[0], b[1], b[2])


func _fondo(x0: float, y0: float, x1: float, y1: float, tipo := "mattoni", scuro := 0.45) -> Polygon2D:
	var poli := super._fondo(x0, y0, x1, y1, tipo, scuro)
	poli.material = null
	poli.texture = Condotte.tex("impianti" if tipo == "impianti" else "parete")
	poli.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	poli.texture_offset = poli.position
	poli.color = Color(0.86, 0.82, 0.88)
	return poli


func _riempi(poli: Polygon2D, scarto: Vector2) -> void:
	poli.material = null
	poli.texture = Condotte.tex("pieno")
	poli.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	poli.texture_offset = scarto


func _rampa(da: Vector2, a: Vector2, spessore := 12.0, tipo := "mattoni") -> void:
	super._rampa(da, a, spessore, tipo)
	var sotto: Polygon2D = get_child(get_child_count() - 1)
	_riempi(sotto, Vector2.ZERO)
	sotto.color = Color(0.92, 0.88, 0.94)


## Una striscia che ripete la sua immagine e si ferma dove finisce il riquadro.
static func _striscia(padre: Node, nome: String, pos: Vector2, misura: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Condotte.tex(nome)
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
		poli.z_index = 1
		return
	_riempi(poli, corpo.position)
	# il riempimento scurisce in profondità: l'occhio resta sulla cima, dove si cammina
	var fondo := clampf(h / (9.0 * U), 0.0, 1.0)
	var chiaro := Color(0.95, 0.88, 0.95)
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
		_striscia(poli, "vene", Vector2(-m.x - sx, -m.y + 30), Vector2(w + sx + dx, minf(48.0, h - 30))).modulate = Color(0.82, 0.72, 0.76)
	# fianchi, fin dove sono scoperti
	for lato in [[libero_sx, -1.0, "lato_sx"], [libero_dx, 1.0, "lato_dx"]]:
		if not lato[0]:
			continue
		var fino := 0.0
		while fino < h and not _coperto(corpo.position + Vector2(lato[1] * (m.x + 4), -m.y + fino + 6), corpo):
			fino += 10.0
		fino = minf(fino, h)
		_striscia(poli, lato[2], Vector2(-m.x - 4 if lato[1] < 0.0 else m.x - 18, -m.y), Vector2(22, fino))
	# sotto: mattoni, tubi e grate che pendono
	if dritto and not _coperto(corpo.position + Vector2(0, m.y + 4), corpo) and h < 16.0 * U:
		_striscia(poli, "orlo", Vector2(-m.x, m.y - 14), Vector2(w, 48))
	if cima_libera:
		_striscia(poli, "cima", Vector2(-m.x - sx, -m.y - 5), Vector2(w + sx + dx, minf(36.0, h + 5.0)))
		if libero_sx and w > 90.0:
			_striscia(poli, "cima_sx", Vector2(-m.x - 5, -m.y - 5), Vector2(23, minf(36.0, h + 5.0)))
		if libero_dx and w > 90.0:
			_striscia(poli, "cima_dx", Vector2(m.x - 18, -m.y - 5), Vector2(23, minf(36.0, h + 5.0)))


## Cisterne in fondo, tubature velate a metà, rottami in primo piano; nell'arena il quadro della vasca.
class SfondoCondotte extends Sfondo:
	const DIR := "res://assets/e_2_condotte/fondali/"

	func _ready() -> void:
		super._ready()
		get_child(0).get_child(0).visible = false
		_sostituisci(0, "condotte", 0.04, 0.0, 0.0)
		_sostituisci(1, "tubi", 0.25, 0.05, -30.0)
		_piani[2][0].visible = false
		_sostituisci(3, "primo_piano", 1.05, 0.0, 296.0)
		var sf := SpriteFrames.new()
		sf.add_frame("default", load(DIR + "arena.png"))
		var quadro: AnimatedSprite2D = _interno.get_child(0)
		quadro.sprite_frames = sf
		quadro.play("default")
		quadro.self_modulate = Color(0.86, 0.82, 0.9)
		_piani[0][0].modulate = Color(0.86, 0.82, 0.9)
		# velato e scuro: non deve sembrare terreno su cui camminare
		_piani[1][0].modulate = Color(0.4, 0.35, 0.45)
		_piani[3][0].modulate = Color(0.75, 0.7, 0.78)

	func sala(k: float, _centro: float) -> void:
		interno(k)
		_piani[3][0].modulate.a = 1.0 - k

	func _sostituisci(i: int, nome: String, fx: float, fy: float, quota: float) -> void:
		var nodo: Node2D = _piani[i][0]
		var sp: Sprite2D = nodo.get_child(0)
		var tex: Texture2D = load(DIR + nome + ".png")
		sp.texture = tex
		sp.region_rect = Rect2(0, 0, tex.get_width() * 3, tex.get_height())
		nodo.modulate = Color.WHITE
		_fondo_piano(nodo, tex)
		_piani[i] = [nodo, fx, fy, float(tex.get_width()), quota]
