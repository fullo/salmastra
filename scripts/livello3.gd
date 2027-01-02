extends LivelloBase
## Livello 3 (ecosistema A): la flotta nella tempesta. Quattro zone dentro la grande bufera:
##   1. Il margine della tempesta  (x -14..150)  dune aperte, prime bufere, primo fanale
##   2. La flotta arenata          (x 150..330)  ponti e stive delle navi, meduse alla deriva
##   3. Il ponte di catene         (x 330..470)  crepacci tra pennoni e catene, vento che butta giù
##   4. L'ammiraglia               (x 470..566)  si sale lungo la fiancata fino al cassero
## Poi l'arena della Manta della tempesta sul cassero dell'ammiraglia (x 566..592, quota 14).
## Design in docs/bioma_a/a_livello_3.md. Coordinate in unità (U = 29 px), Y verso l'alto.

const Bufera := preload("res://scripts/bufera.gd")
const Creatura3 := preload("res://scripts/creatura3.gd")
const Fanale := preload("res://scripts/fanale.gd")
const Manta := preload("res://scripts/manta.gd")

const ARENA_X0 := 566.0
const ARENA_X1 := 592.0
const ARENA_Y := 14.0

const ZONE := [
	[-100.0, "Il margine della tempesta"],
	[150.0, "La flotta arenata"],
	[330.0, "Il ponte di catene"],
	[470.0, "L'ammiraglia"],
]

var nome_livello := "La flotta nella tempesta"
var bufera: Node
var boss: Node2D
var combattimento := false
var vinto := false
var _zona := -1
var _cancello: StaticBody2D
var _riarmo := 0.0


func _crea_sfondo() -> Node:
	return SfondoTempesta.new()


func _costruisci() -> void:
	partenza = Vector2(-7, 0)
	tratto_cartelli = 22.0
	limiti = Rect2(-14 * U, -100000, 200000, 200000)
	_zona1()
	_zona2()
	_zona3()
	_zona4()
	_arena()
	_lanterne()
	_segreti_della_ripartenza()


## Ciò che si apre solo ricominciando con le armi trovate più avanti (docs/gameplay/ripartenza.md).
func _segreti_della_ripartenza() -> void:
	_per_chi_riparte(_vaso(Vector2(79, -2), "r_vaso_della_duna", "valanga"))
	_grata(Vector2(184, -2), "r_grata_della_stiva", "sabbia")
	_piattaforma(352.6, 355.7, 7.2)
	_argano("passerella", Vector2(354.3, 0), Vector2(356.5, 3.6), Vector2(359.8, 3.6), Vector2(356.2, 6.4), "r_verricello", Vector2(354, 7.2))
	_per_chi_riparte(_scala_d_eco(Vector2(486, -2), "r_scala_dell_ammiraglia", "relitto"))


## Lanterne segrete (docs/gameplay/lanterne-segrete.md): le accende solo la Torcia e sono tutte facoltative.
func _lanterne() -> void:
	_lanterna(Vector2(188, 0.9), "lanterna_stiva", "rosa", "catena", 0.9)
	_lanterna_nel_blocco(Vector2(258.75, 3), "lanterna_fiancata", "dischi", "fragile")
	_lanterna(Vector2(382, 4.8), "lanterna_catene", "energia")  # sopra il vuoto, fra i due pennoni
	_lanterna_mostri(Vector2(462, 2.6), [[_creatura, "medusa", Vector2(466, 2), {}], [_creatura, "velaio", Vector2(457.5, -2), {}]], "lampo")


func _dopo_nives() -> void:
	nives.limite_caduta = 30.0 * U
	_senza_aiuto.call_deferred()
	bufera = Bufera.new()
	bufera.livello = self
	bufera.x0 = -20 * U
	bufera.x1 = ARENA_X0 * U
	# sul ponte di catene, in salto sopra il vuoto, il vento non spinge: si cade solo per un salto sbagliato
	bufera.calma_in_aria.append(Vector2(330 * U, 453 * U))
	# stive e stanze al riparo dal vento
	for r in [[164, -2, 195, 2.4], [215, -2, 257, 7.4], [301.5, -2, 308, 0], [121, -2, 129.5, -0.7], [514, -2, 522, 1.5]]:
		bufera.ripari.append(Rect2(u(r[0], r[3]), Vector2((r[2] - r[0]) * U, (r[3] - r[1]) * U)))
	# riparo dietro il parapetto dell'arena
	bufera.ripari.append(Rect2(u(576.0, ARENA_Y + 3.0), Vector2(6.0 * U, 3.0 * U)))
	add_child(bufera)
	Partita.vita_persa.connect(_azzera_arena)
	Partita.fine_partita.connect(_azzera_arena)


func _senza_aiuto() -> void:
	hud.mostra_aiuto = false


## Chiamata da gioco.gd quando si preme Invio sul titolo.
func inizio() -> void:
	_zona = -1


# --- Zona 1: il margine della tempesta ------------------------------------------------

func _zona1() -> void:
	_rett(-20, -12, -12, 24, "sale")
	_suolo(-14, 40, 0)
	_salvataggio(Vector2(-3, 0))
	_officina(Vector2(7, 0), true)
	_cartello(-6, "La grande bufera arriva a ondate: quando soffia, la sabbia nasconde tutto e il vento spinge. Raccolta a sfera (K) resisti meglio.")
	_palo(14, 0, 8)
	_fanale(Vector2(15.2, 6.0), 1.6)
	_cartello(10, "Spara al fanale per accenderlo: nella bufera fa luce.")
	_cartello(30, "In questo livello ci sono otto segreti, tre nelle lanterne: cerca varchi bassi, sabbia e murate incrinate, cime degli alberi.")
	_cassa(Vector2(20, 1.8), "rosa")
	_creatura("velaio", Vector2(26, 0))
	_creatura("razza", Vector2(34, 4))
	_rampa(Vector2(40, 0), Vector2(50, 4))
	_suolo(50, 60, 4)
	_rampa(Vector2(60, 4), Vector2(76, -2))
	_suolo(76, 100, -2)
	# la Corazza nella piana, lontana dal bordo del baratro (x 100); la Medusa le può scoppiare addosso
	_mostro("corazza", Vector2(88, -2), {"premio": "energia"})
	_creatura("medusa", Vector2(90, 2))
	_cartello(72, "La Corazza para i colpi davanti: il colpo a terra o una mina le strappano lo scudo.")
	_baratro(100, 104.5, -14)
	_suolo(104.5, 150, -2)
	_salvataggio(Vector2(112, -2))
	_cassa(Vector2(118, -0.2), "energia")
	# segreto 1: la duna cava, si entra solo rotolando
	_rett(121, -0.7, 131, 0.5, "sale")
	_rett(129.5, -2, 131, -0.7, "sale")
	_fondo(121, -2, 129.5, -0.7, "sale", 0.4)
	_cristalli_luce(Vector2(127.5, -2), 0.5)
	_segreto(Vector2(127.5, -2), "l3_duna_cava", "fascio")
	_creatura("razza", Vector2(126, 4))
	_palo(130, 0.5, 7)
	_fanale(Vector2(131.2, 5.0), 1.6)
	_creatura("razza", Vector2(136, 4))
	_mostro("scarabeo", Vector2(142, -2))
	# scena: relitti piccoli nella sabbia
	_oggetto("ancora", Vector2(4, 0), -2, false, Color(0.85, 0.8, 0.82))
	_oggetto("conchiglie", Vector2(9, 0))
	_oggetto("erba", Vector2(23, 0))
	_oggetto("lisca", Vector2(37, 0))
	_oggetto("viola_cristalli", Vector2(55, 4))
	_oggetto("cannone", Vector2(66, 1.0), -2, true, Color(0.85, 0.8, 0.82))
	_oggetto("stella", Vector2(80, -2))
	_oggetto("mucchio_sale", Vector2(92, -2), -2, false, Color(0.88, 0.84, 0.86))
	_oggetto("barile_steso", Vector2(109, -2))
	_oggetto("sale_cristalli", Vector2(134, -2))
	_oggetto("polena", Vector2(146, -2), -2, false, Color(0.85, 0.8, 0.82))


# --- Zona 2: la flotta arenata ---------------------------------------------------------

func _zona2() -> void:
	_suolo(150, 267, -2)
	_suolo(270, 330, -2)
	# segreto 3: la sabbia incrinata tra le navi nasconde una buca (colpo a terra)
	_rett(267, -2.6, 270, -2, "fragile_sale")
	_rett(267, -16, 270, -4.8, "sale")
	_fondo(267, -4.8, 270, -2.6, "sale", 0.35)
	_segreto(Vector2(268.5, -4.8), "l3_buca", "dischi")
	_cartello(152, "Nelle stive il vento non entra. I ponti marci si sfondano col colpo a terra.")
	# Nave A: si sale da poppa, ponte marcio, si esce rotolando dal varco in fondo alla stiva
	_rampa(Vector2(156, -2), Vector2(164, 3), 4.0, "relitto")
	_rett(164, 2.4, 176, 3, "relitto")
	_rett(176, 2.4, 180, 3, "fragile")
	_rett(180, 2.4, 196.5, 3, "relitto")
	_rett(195, -0.7, 196.5, 2.4, "relitto")
	_fondo(164, -2, 195, 2.4, "relitto", 0.36)
	_mostro("cannoniere", Vector2(190, 3))
	_palo(184, 3, 12)
	_fanale(Vector2(185.2, 10.0), 1.6)
	_creatura("medusa", Vector2(172, 7))
	_cassa(Vector2(170, -0.2), "lampo")
	_creatura("velaio", Vector2(186, -2))
	_premio(Vector2(178, -1.4), "punti")
	_premio(Vector2(181, -1.4), "punti")
	_ringhiera(166, 195, 3)
	_oggetto("barile", Vector2(167, -2))
	_oggetto("cassa_rotta", Vector2(192, -2))
	_oggetto("cima_arrotolata", Vector2(174, 3))
	# tra le navi
	_creatura("velaio", Vector2(201, -2))
	_creatura("razza", Vector2(205, 4))
	# Nave B: alta, si sale con le piattaforme; stiva con la Corazza vuota
	_piattaforma(203, 207, 0.2, "relitto")
	_piattaforma(205.5, 209.5, 2.4, "relitto")
	_piattaforma(208, 212, 4.6, "relitto")
	_piattaforma(210.5, 213.9, 6.6, "relitto")
	_rett(214, -2, 215, 8, "relitto")
	_rett(215, 7.4, 240, 8, "relitto")
	_rett(240, 7.4, 243, 8, "fragile")
	_rett(243, 7.4, 258, 8, "relitto")
	_rett(257, -0.7, 258, 7.4, "relitto")
	_fondo(215, -2, 257, 7.4, "relitto", 0.3)
	_creatura("velaio", Vector2(224, 8))
	_mostro("cannoniere", Vector2(236, 8))
	_creatura("velaio", Vector2(250, 8))
	_palo(232, 8, 18)
	_fanale(Vector2(233.2, 14.5), 2.0)
	# la coffa: segreto con una vita
	_piattaforma(228, 234, 12, "pennone")
	_piattaforma(230, 236, 15.2, "pennone")
	_segreto(Vector2(233, 15.2), "l3_coffa", "rosa")
	_premio(Vector2(235, 16.1), "vita")
	# nella stiva
	_mostro("corazza", Vector2(228, -2), {"premio": "energia"})
	_cassa(Vector2(222, -0.2), "fascio")
	_creatura("medusa", Vector2(247, 2))
	_cristalli_luce(Vector2(218, -2), 0.8)
	_cristalli_luce(Vector2(252, -2), 0.8)
	_ringhiera(216, 256, 8)
	_oggetto("barile", Vector2(216.5, -2))
	_oggetto("barile", Vector2(217.6, -2))
	_oggetto("cassa", Vector2(255, -2))
	_oggetto("secchio", Vector2(239, -2))
	_oggetto("campana", Vector2(247, 8))
	_oggetto("scala_corda", Vector2(212.6, 7.1), -2)
	# dopo le navi: campo di meduse
	_salvataggio(Vector2(264, -2))
	_creatura("medusa", Vector2(272, 3))
	_mostro("scarabeo", Vector2(277, -2))
	_creatura("medusa", Vector2(282, 1))
	_cassa(Vector2(288, -0.2), "dischi")
	# terza Corazza, allo scoperto tra le Meduse
	_mostro("corazza", Vector2(289, -2), {"premio": "energia"})
	_creatura("medusa", Vector2(294, 4))
	_creatura("razza", Vector2(298, 5))
	# lo scafo sepolto: sopra si passa, alla base una parete falsa nasconde una stanza
	_rett(300, 0, 320, 1.5, "relitto")
	_rett(308, -2, 320, 0, "relitto")
	# segreto 4: la murata incrinata dello scafo sepolto si apre con una mina
	_rett(300, -2, 301.5, 0, "fragile")
	_fondo(301.5, -2, 308, 0, "relitto", 0.34)
	_segreto(Vector2(303, -2), "l3_scafo_sepolto", "rosa")
	_premio(Vector2(304.5, -1.4), "mine")
	_premio(Vector2(305.5, -1.4), "punti")
	_cristalli_luce(Vector2(306.5, -2), 0.5)
	_creatura("velaio", Vector2(314, 1.5))
	_palo(318, 1.5, 9)
	_fanale(Vector2(319.2, 7.0), 1.6)
	_creatura("razza", Vector2(326, 4))
	_oggetto("conchiglie", Vector2(285, -2))
	_oggetto("lisca", Vector2(297, -2))
	_oggetto("ancora", Vector2(324, -2), -2, true, Color(0.85, 0.8, 0.82))


# --- Zona 3: il ponte di catene ---------------------------------------------------------

## Isole di relitto sopra il crepaccio: [x0, x1, quota]
const ISOLE := [
	[334.0, 341.0, -2.0], [345.0, 350.0, -1.0], [354.0, 358.0, 0.0], [362.0, 368.0, -1.5],
	[396.0, 406.0, -2.0], [410.0, 414.0, -0.5], [418.0, 422.0, 1.0], [426.0, 430.0, -0.5],
	[434.0, 440.0, -2.0], [444.0, 449.0, -1.0],
]

const LARGO := 0.75

func _zona3() -> void:
	_cartello(328, "Il ponte di catene: con la bufera il vento butta giù. Attraversa nella calma, o rotolando.")
	_baratro(330, 453, -16)
	# una lanterna prima del ponte e una sull'isola 4, oltre a quella dell'isola 5 (x 400)
	_salvataggio(Vector2(325, -2))
	var prec := Vector2(330, -2)
	for i in ISOLE.size():
		var isola: Array = ISOLE[i]
		# ogni isola è allargata di LARGO per lato: i salti fra le isole sono di 2,5 unità
		var a: float = isola[0] - LARGO
		var b: float = isola[1] + LARGO
		_rett(a, isola[2] - 1.2, b, isola[2], "relitto")
		_pilone(a + 0.6, isola[2] - 1.2)
		_pilone(b - 0.6, isola[2] - 1.2)
		_catena(prec, Vector2(a, isola[2] - 0.3))
		prec = Vector2(b, isola[2] - 0.3)
		if i == 3:
			_salvataggio(Vector2(365, isola[2]))
			# il ponte di pennoni tra le isole 4 e 5
			_piattaforma(372 - LARGO, 380 + LARGO, -1, "pennone")
			_piattaforma(384 - LARGO, 392 + LARGO, -1, "pennone")
			_catena(prec, Vector2(372 - LARGO, -1.3))
			_catena(Vector2(380 + LARGO, -1.3), Vector2(384 - LARGO, -1.3))
			prec = Vector2(392 + LARGO, -1.3)
	_catena(prec, Vector2(453, -2.3))
	_palo(356, 0, 9)
	_fanale(Vector2(357.2, 7.0), 1.6)
	_creatura("razza", Vector2(362, 4))
	_creatura("razza", Vector2(388, 3))
	_salvataggio(Vector2(400, -2))
	_cassa(Vector2(404, -0.2), "energia")
	_stormo(412, -2, 8)
	_palo(420, 1, 11)
	_fanale(Vector2(421.2, 9.0), 1.6)
	_creatura("razza", Vector2(424, 6))
	_creatura("medusa", Vector2(442, 3))
	_mostro("scarabeo", Vector2(437, -2))


## Pilone di legno che regge un'isola sopra il crepaccio (dalla tavola del sartiame).
func _pilone(x: float, y: float) -> void:
	var tex: Texture2D = load(OGG + "pilone.png")
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.centered = false
	var alto := (y + 16.0) * U
	s.region_rect = Rect2(0, 0, tex.get_width(), alto)
	s.position = u(x, y) - Vector2(tex.get_width() * 0.5, 0)
	s.modulate = Color(0.62, 0.55, 0.55)
	s.z_index = -2
	add_child(s)


## Catena tesa tra due punti, un po' cadente: gli anelli della tavola ripetuti lungo la linea.
func _catena(a: Vector2, b: Vector2) -> void:
	var l := Line2D.new()
	var punti := PackedVector2Array()
	for i in 17:
		var k := i / 16.0
		var p := a.lerp(b, k)
		punti.append(u(p.x, p.y - sin(k * PI) * 0.9))
	l.points = punti
	var tex: Texture2D = load(OGG + "catena.png")
	l.texture = tex
	l.width = tex.get_height()
	l.texture_mode = Line2D.LINE_TEXTURE_TILE
	l.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	l.z_index = -1
	add_child(l)


# --- Zona 4: l'ammiraglia ----------------------------------------------------------------

func _zona4() -> void:
	_suolo(453, 520, -2)
	_salvataggio(Vector2(470, -2))
	_cartello(472, "L'ammiraglia della flotta. Sul cassero, nella bufera, qualcosa nuota.")
	_creatura("velaio", Vector2(480, -2))
	_mostro("verme", Vector2(488, -2))
	_creatura("medusa", Vector2(494, 3))
	# sartiame sulla fiancata fino al ponte di coperta
	_piattaforma(498, 503, 0.4, "relitto")
	_piattaforma(501.5, 506.5, 2.8, "relitto")
	_piattaforma(505, 509.8, 5.0, "relitto")
	_catena(Vector2(498, 0.1), Vector2(492, 12))
	# segreto 5: un varco basso alla base della fiancata, solo rotolando, porta a una cabina
	_rett(510, 1.5, 540, 6, "relitto")
	_rett(510, -0.7, 514, 1.5, "relitto")
	_rett(522, -2, 540, 1.5, "relitto")
	_fondo(514, -2, 522, 1.5, "relitto", 0.38)
	_cristalli_luce(Vector2(520.5, -2), 0.5)
	_segreto(Vector2(518, -2), "l3_cabina", "dischi")
	_premio(Vector2(516, -1.4), "energia")
	_creatura("velaio", Vector2(520, 6))
	_mostro("cannoniere", Vector2(534, 6))
	_palo(526, 6, 16)
	_fanale(Vector2(527.2, 12.5), 2.0)
	_creatura("razza", Vector2(518, 10))
	# dal ponte di coperta al cassero
	_piattaforma(530, 535.5, 8.3, "relitto")
	_piattaforma(533.5, 539, 10.6, "relitto")
	_piattaforma(536.5, 539.9, 12.6, "relitto")
	_rett(540, -2, ARENA_X1 + 12, ARENA_Y, "relitto")
	_salvataggio(Vector2(546, ARENA_Y))
	_cassa(Vector2(551, ARENA_Y + 1.8), "energia")
	_creatura("razza", Vector2(556, ARENA_Y + 4))
	_mostro("cannoniere", Vector2(560, ARENA_Y))
	_oggetto("cassa", Vector2(458, -2))
	_oggetto("mucchio_sale", Vector2(466, -2), -2, false, Color(0.88, 0.84, 0.86))
	_oggetto("cannone", Vector2(478, -2), -2, false, Color(0.85, 0.8, 0.82))
	_oggetto("botola", Vector2(519.5, -2))
	_oggetto("barile", Vector2(515, -2))
	_ringhiera(511, 539, 6)
	_ringhiera(541, ARENA_X0 - 1, ARENA_Y)
	_oggetto("timone", Vector2(548.5, ARENA_Y), -2)


# --- Arena della Manta ----------------------------------------------------------------------

func _arena() -> void:
	_velo(ARENA_X0, ARENA_Y)
	_rett(ARENA_X1, ARENA_Y, ARENA_X1 + 12, ARENA_Y + 30, "relitto")
	# parapetto al centro: riparo dal vento del battito d'ali
	_rett(578.5, ARENA_Y, 579.5, ARENA_Y + 1.0, "relitto")
	for x in [570.0, 588.0]:
		_palo(x, ARENA_Y, ARENA_Y + 16)
	_fanale(Vector2(571.2, ARENA_Y + 11), 2.0)
	_fanale(Vector2(589.2, ARENA_Y + 11), 2.0)


func _inizia_boss() -> void:
	combattimento = true
	_cancello = _rett(ARENA_X0 - 1.0, ARENA_Y, ARENA_X0, ARENA_Y + 14, "relitto")
	var quota := _cancello.position.y
	_cancello.position.y += 14 * U
	create_tween().tween_property(_cancello, "position:y", quota, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Suoni.suona("schianto", -4.0)
	camera.limit_left = int(ARENA_X0 * U - U)
	camera.limit_right = int(ARENA_X1 * U)
	camera.limit_bottom = int(-(ARENA_Y - 0.7) * U)
	camera.limit_top = camera.limit_bottom - 360
	bufera.attiva = true
	bufera.velo_max = 0.45
	boss = Manta.new()
	boss.livello = self
	boss.x_sinistra = ARENA_X0 * U
	boss.x_destra = ARENA_X1 * U
	boss.suolo = u(0, ARENA_Y).y
	add_child(boss)
	boss.sconfitta.connect(_su_boss_sconfitto)
	hud.boss = boss
	hud.avviso("La Manta della tempesta", 2.5)
	Suoni.musica("tempesta_boss")


## Dopo una vita persa durante lo scontro l'arena torna com'era e la Manta ricomincia.
func _azzera_arena() -> void:
	if not combattimento or vinto:
		return
	combattimento = false
	_riarmo = 1.0
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	hud.boss = null
	for g in ["proiettile_nemico", "boss_pezzo"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	bufera.attiva = false
	bufera.spinta_extra = 0.0
	bufera.velo_max = 0.86
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	camera.limit_top = int(limiti.position.y)
	camera.limit_bottom = int(limiti.end.y)
	Suoni.musica("")


func _su_boss_sconfitto() -> void:
	vinto = true
	hud.boss = null
	bufera.attiva = false
	bufera.spinta_extra = 0.0
	bufera.x1 = -INF  # la bufera si placa
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	hud.avviso("La bufera si placa", 3.0)
	Suoni.musica("")
	await get_tree().create_timer(2.0).timeout
	Partita.vinci()


# --- Costruttori del livello 3 ------------------------------------------------------------

func _creatura(specie: String, pos: Vector2, opzioni := {}) -> Node2D:
	var c := Creatura3.new()
	c.specie = specie
	c.ricompare = ricompaiono
	for k in opzioni:
		c.set(k, opzioni[k])
	c.position = u(pos.x, pos.y)
	add_child(c)
	return c


func _fanale(pos: Vector2, corda := 1.0) -> Node2D:
	var f := Fanale.new()
	f.corda = corda
	f.position = u(pos.x, pos.y)
	add_child(f)
	return f


## Albero spezzato con un pennone e una vela strappata in cima (pezzi della tavola del sartiame).
func _palo(x: float, y0: float, y1: float, vela := -1) -> void:
	var fusto: Texture2D = load(OGG + "fusto.png")
	var s := Sprite2D.new()
	s.texture = fusto
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.centered = false
	s.region_rect = Rect2(0, 0, fusto.get_width(), (y1 - y0) * U - 30.0)
	s.position = u(x, y1) + Vector2(-fusto.get_width() * 0.5, 30.0)
	s.z_index = -2
	add_child(s)
	var cima := _oggetto("cima_spezzata", Vector2(x, y1 - 30.0 / U), -2)
	cima.offset.y += 0.0
	_oggetto("piede_sabbia" if y0 <= 0.5 else "piede_ponte", Vector2(x, y0 - 0.15), -2)
	# la vela pende dal pennone, che porta il fanale a destra dell'albero
	if vela < 0:
		vela = int(absf(x * 7.0)) % 3 + 1
	var v := _oggetto("vela_%d" % vela, Vector2(x + 0.55, y1 - 0.6), -2)
	v.offset.y = v.texture.get_height() * 0.5 - 4.0


## Oggetto di scena dalle tavole di Francesco (assets/a_3_tempesta/oggetti): base in pos.
func _oggetto(nome: String, pos: Vector2, z := -1, specchia := false, tinta := Color(1, 1, 1)) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(OGG + nome + ".png")
	s.offset = Vector2(0, -s.texture.get_height() * 0.5 + 2.0)
	s.position = u(pos.x, pos.y)
	s.flip_h = specchia
	s.z_index = z
	s.modulate = tinta
	add_child(s)
	return s


## Ringhiera del ponte di una nave, dietro il percorso.
func _ringhiera(x0: float, x1: float, y: float) -> void:
	var tex: Texture2D = load(TER + "ringhiera.png")
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.centered = false
	s.region_rect = Rect2(0, 0, (x1 - x0) * U, tex.get_height())
	s.position = u(x0, y) - Vector2(0, tex.get_height() - 3.0)
	s.z_index = -1
	add_child(s)


# --- Materiali dalle tavole del livello 3 ----------------------------------------------------

const TER := "res://assets/a_3_tempesta/terreno/"
const OGG := "res://assets/a_3_tempesta/oggetti/"
## materiale del gioco -> [cima, riempimento] nelle tavole del livello 3
const MATERIALI3 := {
	"sabbia": ["duna", "duna"], "sale": ["duna", "duna"], "relitto": ["scafo", "scafo"],
	"fragile": ["fragile", "fragile"], "fragile_sale": ["duna", "sale_incrinato"],
}
## pareti di fondo (senza cima)
const FONDI3 := {"relitto": "stiva", "sale": "duna_scura", "sabbia": "duna_scura"}
static var _info3 := {}

static func _terreno3() -> Dictionary:
	if _info3.is_empty():
		_info3 = JSON.parse_string(FileAccess.get_file_as_string(TER + "terreno.json"))
	return _info3


func _materiale(tipo: String, mezza: float, crosta := true) -> ShaderMaterial:
	var mat := super._materiale(tipo, mezza, crosta)
	if not MATERIALI3.has(tipo):
		return mat
	var nomi: Array = MATERIALI3[tipo]
	mat.set_shader_parameter("usa_tavole", true)
	mat.set_shader_parameter("tex_cima", load(TER + nomi[0] + "_cima.png"))
	var pieno: String = nomi[1] if crosta else FONDI3.get(tipo, nomi[1])
	mat.set_shader_parameter("tex_pieno", load(TER + pieno + "_pieno.png"))
	mat.set_shader_parameter("cima_bordo", float(_terreno3()[nomi[0]]["cima_bordo"]))
	return mat


## Sotto le rampe continua la stessa sabbia del blocco, non quella scura delle pareti di fondo.
func _rampa(da: Vector2, a: Vector2, spessore := 12.0, tipo := "sabbia") -> void:
	super._rampa(da, a, spessore, tipo)
	var sotto: Polygon2D = get_child(get_child_count() - 1)
	if MATERIALI3.has(tipo):
		(sotto.material as ShaderMaterial).set_shader_parameter("tex_pieno", load(TER + MATERIALI3[tipo][1] + "_pieno.png"))


## Le pareti delle stive di Francesco sono già scure: si scuriscono meno di quelle disegnate.
func _fondo(x0: float, y0: float, x1: float, y1: float, tipo := "miniera", scuro := 0.42) -> Polygon2D:
	return super._fondo(x0, y0, x1, y1, tipo, clampf(scuro * 2.2, 0.6, 0.85))


## Piattaforme: assi legate ("relitto") o pennoni di bronzo ("pennone"), dalla tavola del sartiame.
func _piattaforma(x0: float, x1: float, y: float, tipo := "relitto") -> StaticBody2D:
	var corpo := _blocco(Vector2((x0 + x1) * 0.5, y - 0.25), Vector2(x1 - x0, 0.5), "relitto")
	var forma: CollisionShape2D = corpo.get_child(0)
	forma.one_way_collision = true
	forma.one_way_collision_margin = 6.0
	var nome := "pennone" if tipo == "pennone" else "ponte"
	var poli: Polygon2D = corpo.get_meta("blocco")
	corpo.remove_meta("blocco")
	var tex: Texture2D = load(TER + nome + "_piattaforma.png")
	var mat: ShaderMaterial = poli.material
	mat.set_shader_parameter("usa_tavole", true)
	mat.set_shader_parameter("piattaforma", true)
	mat.set_shader_parameter("tex_cima", tex)
	var d: Dictionary = _terreno3()[nome]
	var bordo: float = d["piattaforma_bordo"]
	mat.set_shader_parameter("cima_bordo", bordo)
	mat.set_shader_parameter("estremi", minf(float(d["estremi"]), (x1 - x0) * U * 0.4))
	var m := Vector2((x1 - x0) * U * 0.5, 0.25 * U)
	poli.polygon = PackedVector2Array([Vector2(-m.x, -m.y - bordo), Vector2(m.x, -m.y - bordo), Vector2(m.x, -m.y - bordo + tex.get_height()), Vector2(-m.x, -m.y - bordo + tex.get_height())])
	return corpo


# --- Andamento ---------------------------------------------------------------------------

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
		Suoni.musica("tempesta")
	# sul cassero, dietro l'arena, il ponte dell'ammiraglia
	var sopra := nives.global_position.y < -(ARENA_Y - 3.0) * U
	sfondo.ammiraglia(_sfuma_fondale(delta, sopra and x > 541.0), 579.0 * U)
	_riarmo -= delta
	var sul_cassero := nives.global_position.y < -(ARENA_Y - 0.5) * U
	if _riarmo <= 0.0 and not combattimento and not vinto and sul_cassero and x > ARENA_X0 + 1.5 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_boss()
