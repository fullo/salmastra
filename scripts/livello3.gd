extends LivelloBase
## Livello 3 (ecosistema A): la flotta nella tempesta. Quattro zone dentro la grande bufera:
##   1. Il margine della tempesta  (x -14..150)  dune aperte, prime bufere, primo fanale
##   2. La flotta arenata          (x 150..330)  ponti e stive delle navi, meduse alla deriva
##   3. Il ponte di catene         (x 330..470)  crepacci tra pennoni e catene, vento che butta giù
##   4. L'ammiraglia               (x 470..566)  si sale lungo la fiancata fino al cassero
## Poi l'arena della Manta della tempesta sul cassero dell'ammiraglia (x 566..592, quota 14).
## Design in docs/livello3.md. Coordinate in unità (U = 29 px), Y verso l'alto.

const Bufera := preload("res://scripts/bufera.gd")
const Creatura3 := preload("res://scripts/creatura3.gd")
const Fanale := preload("res://scripts/fanale.gd")
const Manta := preload("res://scripts/manta.gd")
const Segreto := preload("res://scripts/segreto.gd")

const ARENA_X0 := 566.0
const ARENA_X1 := 592.0
const ARENA_Y := 14.0

const ZONE := [
	[-100.0, "Il margine della tempesta"],
	[150.0, "La flotta arenata"],
	[330.0, "Il ponte di catene"],
	[470.0, "L'ammiraglia"],
]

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


func _dopo_nives() -> void:
	nives.limite_caduta = 30.0 * U
	_senza_aiuto.call_deferred()
	bufera = Bufera.new()
	bufera.livello = self
	bufera.x0 = -20 * U
	bufera.x1 = ARENA_X0 * U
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
	_cartello(-6, "La grande bufera arriva a ondate: quando soffia, la sabbia nasconde tutto e il vento spinge. Raccolta a sfera (K) resisti meglio.")
	_palo(14, 0, 8)
	_fanale(Vector2(15.2, 6.0), 1.6)
	_cartello(10, "Spara al fanale per accenderlo: nella bufera fa luce.")
	_cartello(30, "In questo livello ci sono cinque segreti: cerca varchi bassi, sabbia e murate incrinate, cime degli alberi.")
	_cassa(Vector2(20, 1.8), "rosa")
	_creatura("velaio", Vector2(26, 0))
	_creatura("razza", Vector2(34, 4))
	_rampa(Vector2(40, 0), Vector2(50, 4))
	_suolo(50, 60, 4)
	_rampa(Vector2(60, 4), Vector2(76, -2))
	_suolo(76, 100, -2)
	_creatura("velaio", Vector2(84, -2))
	_creatura("medusa", Vector2(90, 2))
	_creatura("velaio", Vector2(95, -2))
	_baratro(100, 104.5, -14)
	_suolo(104.5, 150, -2)
	_salvataggio(Vector2(112, -2))
	_cassa(Vector2(118, -0.2), "energia")
	# segreto 1: la duna cava, si entra solo rotolando
	_rett(121, -0.7, 131, 0.5, "sale")
	_rett(129.5, -2, 131, -0.7, "sale")
	_fondo(121, -2, 129.5, -0.7, "sale", 0.4)
	_cristalli_luce(Vector2(127.5, -2), 0.5)
	_segreto("l3_duna_cava", Vector2(128, -1.4), "fascio")
	_creatura("razza", Vector2(126, 4))
	_palo(130, 0.5, 7)
	_fanale(Vector2(131.2, 5.0), 1.6)
	_creatura("razza", Vector2(136, 4))
	_mostro("scarabeo", Vector2(142, -2))


# --- Zona 2: la flotta arenata ---------------------------------------------------------

func _zona2() -> void:
	_suolo(150, 267, -2)
	_suolo(270, 330, -2)
	# segreto 3: la sabbia incrinata tra le navi nasconde una buca (colpo a terra)
	_rett(267, -2.6, 270, -2, "fragile")
	_rett(267, -16, 270, -4.8, "sale")
	_fondo(267, -4.8, 270, -2.6, "sale", 0.35)
	_segreto("l3_buca", Vector2(268.5, -4.1), "dischi")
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
	_piattaforma(228, 234, 12, "relitto")
	_piattaforma(230, 236, 15.2, "relitto")
	_segreto("l3_coffa", Vector2(233, 16.2), "rosa")
	_premio(Vector2(235, 16.1), "vita")
	# nella stiva
	_mostro("corazza", Vector2(228, -2), {"premio": "energia"})
	_cassa(Vector2(222, -0.2), "fascio")
	_creatura("medusa", Vector2(247, 2))
	_cristalli_luce(Vector2(218, -2), 0.8)
	_cristalli_luce(Vector2(252, -2), 0.8)
	_cartello(244, "La Corazza para i colpi davanti: il colpo a terra o una mina le strappano lo scudo.")
	# dopo le navi: campo di meduse
	_salvataggio(Vector2(264, -2))
	_creatura("medusa", Vector2(272, 3))
	_mostro("scarabeo", Vector2(277, -2))
	_creatura("medusa", Vector2(282, 1))
	_cassa(Vector2(288, -0.2), "dischi")
	_creatura("medusa", Vector2(294, 4))
	_creatura("razza", Vector2(298, 5))
	# lo scafo sepolto: sopra si passa, alla base una parete falsa nasconde una stanza
	_rett(300, 0, 320, 1.5, "relitto")
	_rett(308, -2, 320, 0, "relitto")
	# segreto 4: la murata incrinata dello scafo sepolto si apre con una mina
	_rett(300, -2, 301.5, 0, "fragile")
	_fondo(301.5, -2, 308, 0, "relitto", 0.34)
	_segreto("l3_scafo_sepolto", Vector2(303, -1.3), "rosa")
	_premio(Vector2(304.5, -1.4), "mine")
	_premio(Vector2(305.5, -1.4), "punti")
	_cristalli_luce(Vector2(306.5, -2), 0.5)
	_creatura("velaio", Vector2(314, 1.5))
	_palo(318, 1.5, 9)
	_fanale(Vector2(319.2, 7.0), 1.6)
	_creatura("razza", Vector2(326, 4))


# --- Zona 3: il ponte di catene ---------------------------------------------------------

## Isole di relitto sopra il crepaccio: [x0, x1, quota]
const ISOLE := [
	[334.0, 341.0, -2.0], [345.0, 350.0, -1.0], [354.0, 358.0, 0.0], [362.0, 368.0, -1.5],
	[396.0, 406.0, -2.0], [410.0, 414.0, -0.5], [418.0, 422.0, 1.0], [426.0, 430.0, -0.5],
	[434.0, 440.0, -2.0], [444.0, 449.0, -1.0],
]

func _zona3() -> void:
	_cartello(328, "Il ponte di catene: con la bufera il vento butta giù. Attraversa nella calma, o rotolando.")
	_baratro(330, 453, -16)
	var prec := Vector2(330, -2)
	for i in ISOLE.size():
		var isola: Array = ISOLE[i]
		_rett(isola[0], isola[2] - 1.2, isola[1], isola[2], "relitto")
		_pilone(isola[0] + 0.6, isola[2] - 1.2)
		_pilone(isola[1] - 0.6, isola[2] - 1.2)
		_catena(prec, Vector2(isola[0], isola[2] - 0.3))
		prec = Vector2(isola[1], isola[2] - 0.3)
		if i == 3:
			# il ponte di pennoni tra le isole 4 e 5
			_piattaforma(372, 380, -1, "relitto")
			_piattaforma(384, 392, -1, "relitto")
			_catena(prec, Vector2(372, -1.3))
			_catena(Vector2(380, -1.3), Vector2(384, -1.3))
			prec = Vector2(392, -1.3)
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


## Pilone di legno che regge un'isola sopra il crepaccio (solo disegno).
func _pilone(x: float, y: float) -> void:
	var l := Line2D.new()
	l.points = PackedVector2Array([u(x, y), u(x + 0.4, -16)])
	l.width = 7.0
	l.default_color = Color(0.3, 0.2, 0.15)
	l.z_index = -2
	add_child(l)


## Catena tesa tra due punti, un po' cadente (solo disegno).
func _catena(a: Vector2, b: Vector2) -> void:
	var l := Line2D.new()
	var punti := PackedVector2Array()
	for i in 13:
		var k := i / 12.0
		var p := a.lerp(b, k)
		punti.append(u(p.x, p.y - sin(k * PI) * 0.9))
	l.points = punti
	l.width = 3.0
	l.default_color = Color(0.36, 0.3, 0.3)
	l.texture_mode = Line2D.LINE_TEXTURE_NONE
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
	_segreto("l3_cabina", Vector2(518, -1.3), "dischi")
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


# --- Arena della Manta ----------------------------------------------------------------------

func _arena() -> void:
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
	Suoni.musica("manta")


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


## Segreto: modulo d'arma nascosto, con un nome stabile per il sistema comune dei segreti.
func _segreto(nome: String, pos: Vector2, arma: String) -> Node2D:
	var s := Segreto.new()
	s.nome_segreto = nome
	s.arma = arma
	s.position = u(pos.x, pos.y)
	add_child(s)
	return s


func _fanale(pos: Vector2, corda := 1.0) -> Node2D:
	var f := Fanale.new()
	f.corda = corda
	f.position = u(pos.x, pos.y)
	add_child(f)
	return f


## Albero spezzato con un pennone corto in cima (solo disegno).
func _palo(x: float, y0: float, y1: float) -> void:
	for spessore in [7.0, 3.0]:
		var l := Line2D.new()
		l.points = PackedVector2Array([u(x, y0), u(x, y1)])
		l.width = spessore
		l.default_color = Color(0.3, 0.2, 0.15) if spessore > 5.0 else Color(0.48, 0.34, 0.24)
		l.z_index = -1
		add_child(l)
	var pennone := Line2D.new()
	pennone.points = PackedVector2Array([u(x - 0.5, y1 - 0.6), u(x + 1.6, y1 - 0.6)])
	pennone.width = 4.0
	pennone.default_color = Color(0.3, 0.2, 0.15)
	pennone.z_index = -1
	add_child(pennone)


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
		hud.avviso("%d · %s" % [z + 1, ZONE[z][1]], 3.0)
		if Partita.in_gioco() and not combattimento:
			Suoni.musica("tempesta")
	_riarmo -= delta
	var sul_cassero := nives.global_position.y < -(ARENA_Y - 0.5) * U
	if _riarmo <= 0.0 and not combattimento and not vinto and sul_cassero and x > ARENA_X0 + 1.5 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_boss()
