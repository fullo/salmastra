extends LivelloCitta
## Bioma E (la città riemersa), livello 3: «Il Cantiere». Le macchine si rimettono in moto.
##   1. I nastri       (x -14..100)  nastri che portano, che resistono e che attraversano il vuoto
##   2. Le presse      (x 100..200)  l'officina: magli a tempo, un forno che soffia
##   3. I magneti      (x 200..306)  sollevano la sfera e la portano oltre i vuoti
##   4. Lo scafo       (x 306..405)  la nave mai finita: cani di guardia, catene che cedono
##   5. La grande gru  (x 405..540)  la salita, il braccio sospeso, la discesa nel bacino
## Poi l'arena della Gru (x 540..568, quota -1). Vinta, la chiusa di destra cede.
## Design in docs/bioma_e/e_livello_3.md. Coordinate in unità (U = 29 px), Y verso l'alto.

const CreaturaCantiere := preload("res://scripts/citta3/creatura_cantiere.gd")
const Nastro := preload("res://scripts/citta3/nastro.gd")
const Pressa := preload("res://scripts/citta3/pressa.gd")
const Magnete := preload("res://scripts/citta3/magnete.gd")
const Forno := preload("res://scripts/citta3/forno.gd")
const Appesa := preload("res://scripts/citta3/appesa.gd")
const Gru := preload("res://scripts/citta3/gru.gd")

const ARENA_X0 := 540.0
const ARENA_X1 := 568.0
const ARENA_Y := -1.0
const FINE_X := 586.0

const NOMI_ZONE := [
	[-100.0, "I nastri"],
	[100.0, "Le presse"],
	[200.0, "I magneti"],
	[306.0, "Lo scafo mai finito"],
	[405.0, "La grande gru"],
]

var nome_livello := "Il Cantiere"
var finito := false
var _parete_destra: StaticBody2D


func _crea_sfondo() -> Node:
	return SfondoCantiere.new()


func _costruisci() -> void:
	partenza = Vector2(-7, 0)
	tratto_cartelli = 20.0
	armi_da_trovare = ["calamita"]
	zone_nomi = NOMI_ZONE
	musica_livello = "cantiere"
	musica_boss = "cantiere_boss"
	for nome in ["banchina", "rottami", "lamiera", "fragile"]:
		materiali[nome + "_e3"] = [TER_E3, nome, nome, float(_terreno()[nome]["cima_bordo"])]
	materiali["fondo"] = [TER_E3, "lamiera", "tubi", 3.0]
	limiti = Rect2(-14 * U, -100000, (FINE_X + 22.0) * U, 200000)
	_zona1()
	_zona2()
	_zona3()
	_zona4()
	_zona5()
	_arena()
	_lanterne()
	_nemici_della_citta()
	_decori()


# --- Zona 1: i nastri -----------------------------------------------------------------------

func _zona1() -> void:
	_rett(-22, -14, -12, 24, "lamiera_e3")
	_banchina(-14, 14, 0)
	_salvataggio(Vector2(-3, 0))
	_cartello(-6, "Il Cantiere. Le macchine non hanno mai smesso di aspettare.")
	_cartello(9, "I nastri portano con sé chi ci sta sopra. Le frecce dicono da che parte.")
	_rett(14, -14, 24, -1.6, "rottami_e3")
	_nastro(14, 24, 0, 3.5)
	_banchina(24, 30, 0)
	_cassa(Vector2(27, 1.8), "rosa")
	_cartello(27, "Questo rema contro: a sfera (K) lo si supera d'un fiato.")
	# segreto 1: il cunicolo sotto il nastro, dalla fossa in fondo
	_rett(30, -14, 44.6, -3, "rottami_e3")
	_nastro(30, 42, 0, -4.0)
	_fondo(30, -3, 44.6, -1.6)
	_segreto(Vector2(31.4, -3), "e3_sotto_il_nastro", "rosa").z_index = -1  # la luce non passa il ferro
	_copertura(30, -3, 41.6, -1.7)
	_banchina(44.6, 57, 0)
	_creatura("cane", Vector2(54, 0))
	_cartello(46, "Il Cane tenaglia balza e morde. Se lo eviti resta piantato: è il momento di colpirlo.")
	_salvataggio(Vector2(47.5, 0))
	# il primo vuoto: due nastri sospesi, uno per verso
	_baratro(57, 82, -16)
	_nastro(60, 67.5, 0.8, 3.0, {"passaggio": true})
	_nastro(70.5, 78, 2.2, -3.0, {"passaggio": true})
	_banchina(82, 106, 3)
	_salvataggio(Vector2(85, 3))
	_creatura("rana", Vector2(96, 3))
	_scala_d_eco(Vector2(89.6, 3), "e3_scala_d_eco", "solaio")
	_cartello(87, "La Rana pressa cade dove vede il segno, poi sfiata e resta ferma.")


# --- Zona 2: le presse ------------------------------------------------------------------------

func _zona2() -> void:
	# l'officina: parete di fondo a tubi e tetto di lamiera
	_sbreccia(_fondo(106.4, 3, 191.6, 15), true, true)
	_rett(106, 15, 192, 29, "lamiera_e3")
	_banchina(106, 122, 3)
	_salvataggio(Vector2(103, 3))
	_cartello(105, "Quando la pressa trema sta per calare. Poi risale piano: è il momento di passare.")
	_pressa(114, 3)
	_rett(122, -14, 142, 1.4, "rottami_e3")
	_nastro(122, 142, 3, 2.5)
	for i in 3:
		_pressa(127 + i * 5.6, 3, {"fase": 2.6 - i * 0.9})
	_banchina(142, 162, 3)
	_salvataggio(Vector2(144, 3))
	_forno(152.5, 3)
	_cartello(144, "Il forno si attizza prima di soffiare. Aspetta che taccia.")
	_cassa(Vector2(148, 7.4), "energia")
	# segreto 2: dietro il forno spento c'è un passaggio, da fare a sfera
	_rett(162, 4.4, 180, 8, "lamiera_e3")
	_rett(162, -14, 180, 3, "banchina_e3")
	_fondo(162, 3, 174, 4.4)
	_rett(174, 3, 180, 4.4, "lamiera_e3")
	_segreto(Vector2(172.6, 3), "e3_forno_spento", "dischi").z_index = -1  # la luce non passa il ferro
	_copertura(162, 3, 174, 4.4)
	var f := _forno(162.6, 3, {"spento": true})
	f.z_index = 4
	_trave(155.6, 159.4, 5.7)
	_cartello(158, "Uno dei forni è freddo da secoli.")
	_creatura("cane", Vector2(174, 8))
	# il nastro contrario sotto le presse
	_rett(180, -14, 194, 1.4, "rottami_e3")
	_nastro(180, 194, 3, -3.5)
	_pressa(184.4, 3, {"fase": 0.4})
	_pressa(189.6, 3, {"fase": 2.2})
	_banchina(194, 214, 3)


# --- Zona 3: i magneti ----------------------------------------------------------------------------

func _zona3() -> void:
	_salvataggio(Vector2(199, 3))
	_cartello(201, "Il magnete solleva solo la sfera (K). Riapriti per lasciarti cadere: puoi ancora saltare.")
	_magnete(210, 11.2, {"corsa": Vector2(8, 0), "aspetta_carico": true, "portata": 8.6 * U, "largo": 2.0 * U})
	_banchina(214, 229, 9)
	_salvataggio(Vector2(221, 9))
	_baratro(229, 262, -14)
	# avanti e indietro sopra il vuoto; in mezzo, in basso, il segreto 3
	_cartello(222, "Questo va e viene da solo. Aspettalo sull'orlo.")
	_magnete(227, 14, {"corsa": Vector2(16, 0), "velocita": 5.5, "portata": 11.5 * U, "largo": 2.0 * U})
	_rett(233.4, -30, 237, 4, "rottami_e3")
	_segreto(Vector2(235.2, 4), "e3_sotto_il_magnete", "eco")
	_rett(241, -30, 248, 8, "banchina_e3")
	_magnete(246, 13.5, {"corsa": Vector2(17, 1), "velocita": 5.5, "portata": 7.0 * U, "largo": 2.0 * U})
	_banchina(262, 276, 9)
	_salvataggio(Vector2(266, 9))
	_creatura("rana", Vector2(273, 9))
	# magneti a tempo: quando ronzano stanno per accendersi
	_cartello(270, "Se si spegne, la sfera cade. Il ronzio dice che sta per riaccendersi.")
	_baratro(276, 294, -14)
	_rett(279.5, -30, 284.8, 7.4, "rottami_e3")
	_rett(287.2, -30, 291.0, 7.4, "banchina_e3")
	_magnete(288.5, 17.4, {"acceso_per": 2.6, "spento_per": 1.6, "portata": 10.8 * U, "largo": 2.0 * U})
	_banchina(294, 312, 13)


# --- Zona 4: lo scafo mai finito ----------------------------------------------------------------------

func _zona4() -> void:
	_salvataggio(Vector2(299, 13))
	_cartello(304, "Una nave mai varata. Qualcuno le fa ancora la guardia.")
	_rampa(Vector2(312, 13), Vector2(326, 6), 12.0, "rottami_e3")
	_banchina(326, 352, 6)
	_creatura("cane", Vector2(335, 6))
	_creatura("cane", Vector2(343, 6))
	_trave(331, 339, 10.2)
	_cassa(Vector2(335, 12.0), "dischi")
	_salvataggio(Vector2(328, 6))
	# segreto 4: la stiva, sotto le lastre incrinate
	_rett(352, -14, 366, 1.4, "lamiera_e3")
	_rett(352, 4.8, 354.6, 6, "banchina_e3")
	_rett(354.6, 4.8, 358, 6, "fragile_e3")
	_rett(358, 4.8, 366, 6, "banchina_e3")
	_fondo(352, 1.4, 366, 4.8)
	_segreto(Vector2(364, 1.4), "e3_stiva", "valanga")
	_officina(Vector2(361, 1.4))
	_copertura(351.6, 1.4, 366.4, 4.8)
	_cartello(346, "Le lastre incrinate cedono a una mina o a un colpo a terra.")
	# lo squarcio nel fondo: le catene non reggono a lungo
	_baratro(366, 382, -14)
	for x in [370.2, 376.6]:
		_appesa(x, 6.4, {"cede": true})
	_banchina(382, 390, 6)
	_salvataggio(Vector2(384, 6))
	# segreto 5: la saracinesca (Calamita), o il condotto lungo che ci arriva da sotto
	_rett(390, 8.8, 404, 10, "lamiera_e3")
	_rett(398, 1.3, 404, 8.8, "lamiera_e3")
	_rett(390, -14, 409, 0, "banchina_e3")
	_rett(390, 1.3, 393, 6, "banchina_e3")
	_rett(395.4, 1.3, 398, 6, "banchina_e3")
	_rett(390, 0, 393, 1.3, "banchina_e3")
	_sbreccia(_fondo(390, 0, 408.6, 8.8), false, true)
	_trave(393, 395.4, 3.1)
	_trave(406.4, 409, 3.0)
	_segreto(Vector2(396.6, 6), "e3_saracinesca", "folgore")
	_copertura(393, 0, 404, 1.3)
	_saracinesca(390.4, 6.0, 8.8)
	_trave(385.6, 388.6, 8.2)  # il gradino per salire sul tetto
	_cartello(383, "Una saracinesca di ferro. Ma un condotto porta sempre da qualche parte.")


# --- Zona 5: la grande gru -------------------------------------------------------------------------------

func _zona5() -> void:
	# la fossa oltre l'officina: in fondo, a sinistra, comincia il condotto
	_banchina(409, 434, 6)
	_salvataggio(Vector2(412, 6))
	_creatura("rana", Vector2(422, 6))
	_cartello(411, "La grande gru. In cima c'è ancora corrente.")
	_appesa(430, 6.8, {"corsa": Vector2(0, 7.6)})
	_rett(434, -14, 450, 14, "banchina_e3")
	_salvataggio(Vector2(437, 14))
	_pressa(442, 14)
	# il magnete della gru sale fino in cima; l'uscita è a metà, chi resta attaccato trova il segreto 6
	_cartello(439, "Il magnete della gru sale fino in cima. Tu dove scendi?")
	_magnete(448, 19, {"corsa": Vector2(0, 16), "velocita": 4.5, "aspetta_carico": true, "portata": 5.6 * U, "largo": 2.2 * U, "catena": 20.0 * U, "binario": 37.6})
	_trave(452, 460, 23)
	_trave(438, 445.4, 33)
	_segreto(Vector2(439.6, 33), "e3_cima", "rosa")
	# il braccio: travi, nastri e piattaforme sopra il vuoto
	_baratro(450, 494, -6)
	_salvataggio(Vector2(455, 23))
	_nastro(463, 471, 23, -3.0, {"passaggio": true})
	_appesa(475, 23, {"corsa": Vector2(6.5, 0)})
	_trave(485, 495, 23)
	_banchina(494, 500, 21, 34.0)
	_salvataggio(Vector2(497, 21))
	_cartello(495, "Giù nel bacino di carenaggio.")
	_rampa(Vector2(500, 21), Vector2(526, ARENA_Y), 14.0, "rottami_e3")
	_banchina(526, ARENA_X0, ARENA_Y)
	_salvataggio(Vector2(531, ARENA_Y))
	_cassa(Vector2(529, ARENA_Y + 1.8), "energia")
	# il passaggio obbligato: una saracinesca come quella de I Tetti Sepolti
	var varco := _passaggio_d_arma("calamita", Vector2(537.4, ARENA_Y), "lamiera_e3")
	var rif: WeakRef = weakref(varco)
	_lezione_arma("calamita", Vector2(533.6, ARENA_Y), func() -> bool: return rif.get_ref() == null or rif.get_ref().aperto)
	_cartello(527, "In fondo al bacino una gru volta la testa.")


# --- Arena della Gru ------------------------------------------------------------------------------------

func _arena() -> void:
	_velo(ARENA_X0, ARENA_Y)
	arena_x0 = ARENA_X0
	arena_x1 = ARENA_X1
	arena_y = ARENA_Y
	arena_alta = 16.0
	_banchina(ARENA_X0, FINE_X + 24, ARENA_Y)
	_parete_destra = _rett(ARENA_X1, ARENA_Y, ARENA_X1 + 3, ARENA_Y + 16, "lamiera_e3")


func _nuovo_boss() -> Node2D:
	var b := Gru.new()
	b.livello = self
	b.x_sinistra = ARENA_X0 * U
	b.x_destra = ARENA_X1 * U
	b.suolo = u(0, ARENA_Y).y
	return b


func _azzera_arena() -> void:
	if combattimento and not vinto:
		for n in get_tree().get_nodes_in_group("boss_pezzo"):
			n.queue_free()
	super._azzera_arena()


func _su_boss_sconfitto() -> void:
	vinto = true
	hud.boss = null
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	camera.limit_top = int(limiti.position.y)
	camera.limit_bottom = int(limiti.end.y)
	hud.avviso("La chiusa cede: oltre, un battito lontano", 3.0)
	Suoni.musica("")
	Suoni.suona("schianto", 0.0, 0.7)
	Effetti.scuoti(0.7)
	Effetti.crollo(self, _parete_destra)
	_parete_destra.queue_free()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if vinto and not finito and nives.global_position.x > FINE_X * U:
		finito = true
		hud.avviso("Verso il Cimitero delle Macchine", 2.0)
		await get_tree().create_timer(1.0).timeout
		Partita.vinci()


# --- Lanterne segrete e nemici comuni della città --------------------------------------------------------

## Tutte facoltative: si accendono solo con la Torcia (docs/gameplay/lanterne-segrete.md).
func _lanterne() -> void:
	_lanterna(Vector2(521, 6.6), "e3_lanterna_bacino", "dischi")  # la più vicina al boss, per chi torna indietro
	_lanterna_nel_blocco(Vector2(171, 9), "e3_lanterna_murata", "rosa", "fragile_e3", 2.0)
	_lanterna(Vector2(305, 20.2), "e3_lanterna_alta", "energia")  # fuori portata, ma dentro l'inquadratura
	_lanterna_mostri(Vector2(420, 11.5), [[_creatura, "cane", Vector2(415.5, 6), {}], [_creatura, "rana", Vector2(426, 6), {}]], "energia")


func _nemici_della_citta() -> void:
	for p in [Vector2(36, 5.5), Vector2(268, 14), Vector2(349, 11.5), Vector2(489, 27.5)]:
		_della_citta("piccione", p)
	for p in [Vector2(118.5, 3), Vector2(225, 9), Vector2(361, 6), Vector2(418, 6)]:
		_della_citta("topo", p)
	_della_citta("ragno", Vector2(149, 15))


# --- Decori -----------------------------------------------------------------------------------------------

func _decori() -> void:
	for d in [["lastre", 5, 0], ["ancora", -9.5, 0], ["elica", 50.5, 0], ["lastre", 90, 3], ["volano", 119, 3], ["cassa", 146, 3],
			["volano", 168, 8], ["ancora", 206, 3], ["cassa", 218, 9], ["lastre", 269.5, 9], ["elica", 307, 13], ["cassa_rotta", 330.5, 6],
			["lastre", 348.5, 6], ["ancora", 387, 6], ["cassa", 415, 6], ["cassa_rotta", 417, 6], ["volano", 426.5, 6],
			["elica", 535.5, ARENA_Y], ["ancora", 576, ARENA_Y], ["cassa_rotta", 582, ARENA_Y]]:
		_arredo(d[0], d[1], d[2])
	for x in [108.5, 119.5, 145.5, 164.5, 177.5]:
		_lampada(x, 9.5 if x < 160 else 11.5)
	for q in [Vector2(-2, 2.6), Vector2(48, 2.6), Vector2(103.6, 5.6), Vector2(221, 11.6), Vector2(300, 15.6), Vector2(384.6, 8.6), Vector2(455, 25.6)]:
		_lampada(q.x, q.y, true)
	# le costole della nave: montanti e correnti d'acciaio dietro al percorso
	for i in 9:
		_montante(328.0 + i * 6.0, 6.0 if i < 7 else -2.0, 17.0 + 2.5 * absf(i - 4.0) * 0.5)
	# il traliccio della grande gru
	for x in [435.5, 449.0]:
		_montante(x, 14.0, 39.0)
	for x in [454.0, 458.0]:
		_montante(x, -10.0, 22.4)
	for x in [487.0, 492.0]:
		_montante(x, -10.0, 22.4)
	for q in [[434.0, 451.0, 38.0], [434.0, 451.0, 28.0]]:
		_corrente_ferro(q[0], q[1], q[2])


# --- Costruttori ------------------------------------------------------------------------------

func _banchina(x0: float, x1: float, y: float, profondita := 16.0) -> StaticBody2D:
	return _suolo(x0, x1, y, "banchina_e3", profondita)


func _metti(nodo: Node2D, x: float, y: float, opzioni := {}) -> Node2D:
	for k in opzioni:
		nodo.set(k, opzioni[k])
	nodo.position = u(x, y)
	add_child(nodo)
	return nodo


func _creatura(specie: String, pos: Vector2, opzioni := {}) -> Node2D:
	var c := CreaturaCantiere.new()
	c.specie = specie
	c.ricompare = ricompaiono
	return _metti(c, pos.x, pos.y, opzioni)


## Nastro da x0 a x1 con la superficie a quota y; velocità in unità al secondo, positiva verso destra.
func _nastro(x0: float, x1: float, y: float, velocita: float, opzioni := {}) -> Node2D:
	var n := Nastro.new()
	n.larghezza = (x1 - x0) * U
	n.velocita = velocita
	return _metti(n, x0, y, opzioni)


func _pressa(x: float, y: float, opzioni := {}) -> Node2D:
	return _metti(Pressa.new(), x, y, opzioni)


## x, y: la faccia di sotto del magnete.
func _magnete(x: float, y: float, opzioni := {}) -> Node2D:
	return _metti(Magnete.new(), x, y, opzioni)


func _forno(x: float, y: float, opzioni := {}) -> Node2D:
	return _metti(Forno.new(), x, y, opzioni)


func _appesa(x: float, y: float, opzioni := {}) -> Node2D:
	return _metti(Appesa.new(), x, y, opzioni)


## Trave d'acciaio: ci si sale saltando da sotto.
func _trave(x0: float, x1: float, y: float) -> StaticBody2D:
	var corpo := StaticBody2D.new()
	corpo.position = u(x0, y)
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2((x1 - x0) * U, 12)
	f.shape = r
	f.position = r.size * 0.5
	f.one_way_collision = true
	f.one_way_collision_margin = 6.0
	corpo.add_child(f)
	var d := Trave.new()
	d.larga = (x1 - x0) * U
	corpo.add_child(d)
	add_child(corpo)
	return corpo


class Trave extends Node2D:
	var larga := 100.0
	var p: Array = range(4).map(func(i): return load(TER_E3 + "trave_%d.png" % i))

	func _draw() -> void:
		var capo := minf(p[0].get_width(), larga * 0.5)
		draw_texture_rect_region(p[0], Rect2(-2, -2, capo, p[0].get_height()), Rect2(0, 0, capo, p[0].get_height()))
		var x := capo - 2.0
		var i := 0
		while x < larga + 2.0 - capo - 0.5:
			var w := minf(larga + 2.0 - capo - x, p[1].get_width())
			draw_texture_rect_region(p[1 + i % 2], Rect2(x, -2, w, p[1].get_height()), Rect2(0, 0, w, p[1].get_height()))
			x += w
			i += 1
		var w3 := float(p[3].get_width())
		draw_texture_rect_region(p[3], Rect2(larga + 2.0 - capo, -2, capo, p[3].get_height()), Rect2(w3 - capo, 0, capo, p[3].get_height()))


## Roccia o lamiera davanti a una camera nascosta: da fuori non si vede niente, svanisce quando Nives entra.
func _copertura(x0: float, y0: float, x1: float, y1: float) -> void:
	var c := Copertura.new()
	c.rett = Rect2(u(x0, y1), Vector2(x1 - x0, y1 - y0) * U)
	var poli := Polygon2D.new()
	var giu := Vector2(0, 0.4 * U)
	poli.polygon = PackedVector2Array([c.rett.position, c.rett.position + Vector2(c.rett.size.x, 0), c.rett.end + giu, c.rett.position + Vector2(0, c.rett.size.y) + giu])
	var mat: ShaderMaterial = _materiale("rottami_e3" if y0 < 0.0 else "lamiera_e3", 29.0, false).duplicate()
	mat.set_shader_parameter("riempimento", true)
	mat.set_shader_parameter("linea_cima", Vector4(c.rett.position.x, c.rett.position.y - 2.0 * U, c.rett.end.x, c.rett.position.y - 2.0 * U))
	poli.material = mat
	c.add_child(poli)
	c.z_index = 3
	add_child(c)


class Copertura extends Node2D:
	var rett: Rect2

	func _process(delta: float) -> void:
		var n := get_tree().get_first_node_in_group("giocatrice") as Node2D
		var dentro := n != null and rett.grow(4.0).has_point(n.global_position + Vector2(0, -12))
		modulate.a = move_toward(modulate.a, 0.0 if dentro else 1.0, delta * 4.0)


func _arredo(nome: String, x: float, y: float, z := -2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(OGG_E3 + nome + ".png")
	s.offset.y = -s.texture.get_height() * 0.5 + 3.0
	s.position = u(x, y)
	s.z_index = z
	s.modulate = Color(0.66, 0.6, 0.68)  # smorzati: non sono piattaforme
	add_child(s)
	return s


## Lampada a muro (o su un palo): fa luce e segna le soste.
func _lampada(x: float, y: float, palo := false) -> void:
	var s := Sprite2D.new()
	s.texture = load(OGG_E3 + "lampada_1.png")
	s.position = u(x, y)
	s.z_index = -2
	s.add_to_group("luce")
	s.set_meta("raggio", 60.0)
	s.set_meta("intensita", 0.7)
	add_child(s)
	var alone := Alone.new()
	alone.position = Vector2(9, 6)
	s.add_child(alone)
	if palo:
		var p := Line2D.new()
		p.points = PackedVector2Array([Vector2(-17, -22), Vector2(-17, 2.6 * U)])
		p.width = 4.0
		p.default_color = Color(0.24, 0.17, 0.2)
		p.show_behind_parent = true
		s.add_child(p)


class Alone extends Node2D:
	func _ready() -> void:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m

	func _draw() -> void:
		for r in [44.0, 30.0, 18.0]:
			draw_circle(Vector2.ZERO, r, Color(1.0, 0.62, 0.25, 0.07))


## Montante d'acciaio sullo sfondo vicino, da y0 a y1.
func _montante(x: float, y0: float, y1: float) -> void:
	var s := Sprite2D.new()
	s.texture = load(TER_E3 + "montante.png")
	s.centered = false
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, s.texture.get_width(), (y1 - y0) * U)
	s.position = u(x, y1) - Vector2(s.texture.get_width() * 0.5, 0)
	s.z_index = -5
	s.modulate = Color(0.5, 0.44, 0.54)
	add_child(s)


func _corrente_ferro(x0: float, x1: float, y: float) -> void:
	var t := Trave.new()
	t.larga = (x1 - x0) * U
	t.position = u(x0, y)
	t.z_index = -5
	t.modulate = Color(0.5, 0.44, 0.54)
	add_child(t)


const TER_E3 := "res://assets/e_3_cantiere/terreno/"
const OGG_E3 := "res://assets/e_3_cantiere/oggetti/"
static var _info := {}


static func _terreno() -> Dictionary:
	if _info.is_empty():
		_info = JSON.parse_string(FileAccess.get_file_as_string(TER_E3 + "terreno.json"))
	return _info


## Sfondo: la notte, il cantiere con le gru, i rottami in primo piano; nell'arena il bacino di carenaggio
## (assets/e_3_cantiere/fondali, da tools/ritaglia_e3.py).
class SfondoCantiere extends Sfondo:
	var _bacino: CanvasLayer
	var _centro := 0.0

	func _ready() -> void:
		# la classe madre si aspetta questi due strati
		_terrazza = CanvasLayer.new()
		_terrazza.visible = false
		add_child(_terrazza)
		_interno = CanvasLayer.new()
		_interno.visible = false
		add_child(_interno)
		_strato(-10, "notte", 0.05, 0.0, 0.0)
		_piani[-1][0].modulate = Color(1.0, 0.88, 0.97)
		_strato(-8, "gru", 0.2, 0.06, 14.0)
		_piani[-1][0].modulate = Color(0.58, 0.52, 0.66)
		_bacino = CanvasLayer.new()
		_bacino.layer = -7
		_bacino.visible = false
		add_child(_bacino)
		var s := Sprite2D.new()
		s.texture = load("res://assets/e_3_cantiere/fondali/arena.png")
		s.centered = false
		s.position.y = -34.0
		_bacino.add_child(s)
		_strato(2, "primo_piano", 1.05, 0.0, 0.0)
		var h: float = load("res://assets/e_3_cantiere/fondali/primo_piano.png").get_height()
		_piani[-1][4] = 360.0 - h * 0.42
		_piani[-1][0].modulate = Color(0.6, 0.55, 0.62)

	func _strato(livello: int, nome: String, fx: float, fy: float, quota: float) -> void:
		var cl := CanvasLayer.new()
		cl.layer = livello
		add_child(cl)
		var tex: Texture2D = load("res://assets/e_3_cantiere/fondali/%s.png" % nome)
		var nodo := Node2D.new()
		cl.add_child(nodo)
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = false
		sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		sp.region_enabled = true
		sp.region_rect = Rect2(0, 0, tex.get_width() * 3, tex.get_height())
		nodo.add_child(sp)
		if fy > 0.0:
			_fondo_piano(nodo, tex)
		muovi_cielo(sp, "res://assets/e_3_cantiere/fondali/" + nome, 0.0, true)
		_piani.append([nodo, fx, fy, float(tex.get_width()), quota])

	## Il bacino della Gru (k da 0 a 1), centrato su `centro` (pixel del livello).
	func sala(k: float, centro: float) -> void:
		_centro = centro
		_bacino.visible = k > 0.0
		_bacino.get_child(0).modulate.a = k
		# nell'arena i rottami in primo piano coprirebbero i segni a terra
		_piani[-1][0].modulate.a = 1.0 - k

	func _process(delta: float) -> void:
		super._process(delta)
		if camera and _bacino.visible:
			var dx := camera.get_screen_center_position().x - _centro
			_bacino.get_child(0).position.x = clampf(-80.0 - dx * 0.5, -160.0, 0.0)
