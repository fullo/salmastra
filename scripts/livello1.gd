extends LivelloBase
## Livello 1: la Salina dei Relitti. Cinque zone dal punto d'approdo alla cima della torre del faro:
##   1. L'approdo nelle dune      (x -14..150)  corsa, Rosa di schegge, prima discesa rotolando
##   2. Il cimitero di navi       (x 150..318)  ponti marci da sfondare, panoramica, primi segreti,
##                                              il pozzo della "Clementina" (ramo che salta le miniere)
##   3. Le miniere di sale        (x 318..466)  buio, Fascio, cunicoli, muro da aprire con una mina
##   4. Le dune del vento         (x 466..650)  tempesta di sabbia, slancio, Verme, Corazza vuota
##   5. La torre del faro         (x 650..705)  spirale intorno alla torre che ruota, pianerottolo
## Poi l'arena del Paguro della Lente in cima (x 714..738), dentro la lanterna del faro.
## Coordinate in unità (U = 29 px), Y verso l'alto.

const Buio := preload("res://scripts/buio.gd")
const Tempesta := preload("res://scripts/tempesta.gd")
const Paguro := preload("res://scripts/paguro.gd")

const ARENA_X0 := 714.0
const ARENA_X1 := 738.0
const ARENA_Y := 23.0

const ZONE := [
	[-100.0, "L'approdo nelle dune", "salina"],
	[150.0, "Il cimitero di navi", "salina"],
	[318.0, "Le miniere di sale", "miniera"],
	[466.0, "Le dune del vento", "dune"],
	[650.0, "La torre del faro", "torre"],
]

var buio: CanvasLayer
var tempesta: Node
var torre: ColorRect
var _zona := -1
var _panoramica := 0.0
var _panoramica_fatta := false
var _zoom := 1.0
var arena_x := 705.0  # da qui in poi la musica del pianerottolo tace
var boss: Node2D
var fase_boss := 1  # fase raggiunta: dopo una vita persa il paguro riprende da qui
var combattimento := false
var vinto := false
var _cancello: StaticBody2D
var _pilastri: Array[StaticBody2D] = []
var cornicione: StaticBody2D
var corda: Node2D
var _riarmo := 0.0  # dopo una vita persa il varco si riarma solo quando Nives è tornata alla lanterna


func _costruisci() -> void:
	partenza = Vector2(-7, 0)
	tratto_cartelli = 22.0
	limiti = Rect2(-14 * U, -100000, 200000, 200000)
	_zona1()
	_zona2()
	_cabina_del_guardiano()
	_zona3()
	_zona4()
	_zona5()
	_arena()


func _dopo_nives() -> void:
	nives.limite_caduta = 45.0 * U
	hud_senza_aiuto.call_deferred()
	buio = Buio.new()
	buio.nives = nives
	# miniere e pozzo della Clementina
	buio.zone.append(Rect2(u(326, -1), Vector2((462 - 326) * U, 40 * U)))
	buio.zone.append(Rect2(u(234, -3), Vector2(30 * U, 33 * U)))
	add_child(buio)
	tempesta = Tempesta.new()
	tempesta.livello = self
	tempesta.x0 = 468 * U
	tempesta.x1 = 650 * U
	tempesta.set("_t", 14.0)
	add_child(tempesta)
	Partita.vita_persa.connect(_azzera_arena)
	Partita.fine_partita.connect(_azzera_arena)


func hud_senza_aiuto() -> void:
	hud.mostra_aiuto = false


## Chiamata da gioco.gd quando si preme Invio sul titolo.
func inizio() -> void:
	_zona = -1


# --- Zona 1: l'approdo nelle dune --------------------------------------------------

func _zona1() -> void:
	_rett(-20, -12, -12, 24, "sale")
	_suolo(-14, 30, 0)
	_salvataggio(Vector2(-3, 0))
	_cartello(-6, "Corri, salta (più a lungo tieni Spazio, più in alto) e spara con J. Tieni L per mirare da fermo in 8 direzioni.")
	_cassa(Vector2(8, 3.2), "rosa")
	_piattaforma(12, 16, 2.5)
	_premio(Vector2(14, 3.4), "punti")
	_mostro("scarabeo", Vector2(18, 0))
	_mostro("falena", Vector2(24, 4))
	# la duna: si sale e poi si scende rotolando
	_rampa(Vector2(30, 0), Vector2(38, 3))
	_suolo(38, 44, 3)
	_cartello(36, "Tieni premuto K per raccoglierti a sfera: in discesa la sfera accelera. In aria premi di nuovo Spazio per il balzo.")
	# coffa di un albero spezzato, sopra la cima della duna: primo frammento di lente
	_palo(40.5, 3, 7)
	_piattaforma(38.5, 42.5, 6.5, "relitto")
	_premio(Vector2(40.5, 7.5), "lente")
	_rampa(Vector2(44, 3), Vector2(64, -5))
	_suolo(64, 84, -5)
	_mostro("scarabeo", Vector2(70, -5))
	_mostro("scarabeo", Vector2(78, -5))
	_mostro("falena", Vector2(74, -1))
	_suolo(84, 100, -3)
	_cassa(Vector2(92, 0.4), "energia")
	_baratro(100, 103, -14)
	_suolo(103, 150, -3)
	_salvataggio(Vector2(110, -3))
	_stormo(118, -3, 10)
	_mostro("falena", Vector2(128, 1))
	_mostro("falena", Vector2(134, 2))
	_mostro("scarabeo", Vector2(140, -3))
	_cassa(Vector2(145, 0.6), "dischi")
	_cristalli_luce(Vector2(124, -3), 1.2)


# --- Zona 2: il cimitero di navi ---------------------------------------------------

func _zona2() -> void:
	_suolo(150, 244, -3)
	_salvataggio(Vector2(156, -3))
	# Scafo A: si entra sfondando il ponte marcio dall'alto, si esce rotolando da poppa
	_rampa(Vector2(160, -3), Vector2(167, 2), 4.0, "relitto")
	_rett(167, 1.4, 176, 2, "relitto")
	_rett(176, 1.4, 180, 2, "fragile")
	_rett(180, 1.4, 196, 2, "relitto")
	_rett(195, -1.7, 196.5, 2, "relitto")
	_fondo(167, -3, 195, 1.4, "relitto", 0.38)
	_cartello(168, "Ponte marcio: salta, raccogliti a sfera e premi Giù per il colpo a terra.")
	_mostro("cannoniere", Vector2(190, 2))
	_mostro("scarabeo", Vector2(186, -3))
	_cassa(Vector2(173.5, -1.2), "lampo")
	_premio(Vector2(178, -2.4), "punti")
	_premio(Vector2(181, -2.4), "punti")
	_premio(Vector2(184, -2.4), "punti")
	_mostro("scarabeo", Vector2(201, -3))
	_mostro("falena", Vector2(204, 1.5))
	# Scafo B: la "Clementina", alta, con un pozzo che scende sotto la sabbia
	_piattaforma(200, 204, -0.6, "relitto")
	_piattaforma(202.5, 206.5, 1.6, "relitto")
	_piattaforma(205, 208.9, 3.9, "relitto")
	_rett(209, -3, 210, 6, "relitto")
	_rett(210, 5.4, 244, 6, "relitto")
	_rett(244, 5.4, 247, 6, "fragile")
	_rett(247, 5.4, 252, 6, "relitto")
	_rett(251, -3, 252, 5.4, "relitto")
	_fondo(210, -3, 251, 5.4, "relitto", 0.3)
	_mostro("cannoniere", Vector2(222, 6))
	_mostro("cannoniere", Vector2(238, 6))
	_palo(230, 6, 15)
	_piattaforma(227, 233, 9.5, "relitto")
	_piattaforma(229, 235, 12.5, "relitto")
	_cassa(Vector2(232, 14.2), "lampo")
	# il pozzo: pareti interne e due fondi marci da sfondare col colpo a terra
	_rett(243, -3, 244, 5.4, "relitto")
	_rett(247, -3, 248, 5.4, "relitto")
	_rett(244, -10.6, 247, -10, "fragile")
	_rett(244, -20.6, 247, -20, "fragile")
	_rett(241, -24, 244, -17, "relitto")
	_rett(247, -24, 264, -17, "relitto")
	_rett(234, -24, 241, -17, "relitto")
	_rett(228, -36, 268, -30, "relitto")
	_rett(228, -30, 236, -17, "relitto")
	_rett(262, -30, 268, -17, "relitto")
	_fondo(236, -30, 262, -3, "relitto", 0.28)
	_premio(Vector2(238.5, -29), "lente")
	_premio(Vector2(250, -29), "punti")
	_premio(Vector2(253, -29), "punti")
	_cristalli_luce(Vector2(245.5, -30), 0.9)
	_passaggio(Vector2(259.5, -30), Vector2(548, -8))
	_suolo(247, 318, -3)
	_salvataggio(Vector2(258, -3))
	_mostro("falena", Vector2(262, 1))
	_mostro("falena", Vector2(268, 3))
	_mostro("scarabeo", Vector2(266, -3))
	_rett(272, -3, 276, 0, "sale")
	_mostro("cannoniere", Vector2(274, 0))
	_cassa(Vector2(282, 1.5), "rosa")
	_mostro("scarabeo", Vector2(288, -3))
	# la rupe: alla base una parete falsa nasconde una grotta con la galleria del guardiano
	_piattaforma(294, 299.5, -0.4, "relitto")
	_falsa(300, -3, 301.5, -0.4)
	_rett(300, -0.4, 318, 1.6, "sale")
	_rett(310, -3, 318, -0.4, "sale")
	_fondo(301.5, -3, 310, -0.4, "sale", 0.35)
	_premio(Vector2(303.5, -2.3), "lente")
	_passaggio(Vector2(308.5, -3), Vector2(899, 60))
	_cristalli_luce(Vector2(305.5, -3), 0.6)


## La cabina del vecchio guardiano, su un piano nascosto: un diario e le mine potenziate.
func _cabina_del_guardiano() -> void:
	_rett(890, 52, 926, 60, "relitto")
	_rett(890, 60, 896, 70, "relitto")
	_rett(920, 60, 926, 70, "relitto")
	_rett(890, 66, 926, 72, "relitto")
	_fondo(896, 60, 920, 66, "relitto", 0.5)
	_cartello(902, "Diario del guardiano: «Il paguro ha preso la lente. Senza la luce le carovane si perdono nella tempesta. Chi legge salga sulla torre.»")
	_premio(Vector2(906, 61), "mine")
	_premio(Vector2(910, 61), "punti")
	_passaggio(Vector2(917.5, 60), Vector2(296, -3))
	var lume := Node2D.new()
	lume.position = u(908, 64.5)
	lume.add_to_group("luce")
	lume.set_meta("raggio", 90.0)
	add_child(lume)


# --- Zona 3: le miniere di sale ------------------------------------------------------

func _zona3() -> void:
	_rampa(Vector2(318, 1.6), Vector2(334, -12), 12.0, "sale")
	_rett(330, -1, 462, 8, "miniera")
	_fondo(326, -26, 466, -1, "miniera", 0.35)
	_suolo(334, 380, -12, "miniera")
	_salvataggio(Vector2(348, -12))
	_cristalli_luce(Vector2(340, -12))
	_cristalli_luce(Vector2(366, -12), 0.8)
	_mostro("scarabeo", Vector2(360, -12))
	_mostro("falena", Vector2(368, -8))
	_cartello(352, "Al buio la lanterna illumina poco: il Fascio (cambia arma con Q) fa luce lontano, ma attira le falene.")
	# cunicolo basso: si passa solo rotolando
	_rett(380, -10.7, 392, -1, "miniera")
	_rett(380, -12.7, 392, -12, "miniera")
	_rett(370, -28, 392, -14, "miniera")
	# sotto il cunicolo, dietro una parete falsa, un condotto nascosto
	_falsa(390.5, -14, 392, -12.7, "miniera")
	_premio(Vector2(383, -13.5), "lente")
	_premio(Vector2(386, -13.5), "punti")
	_premio(Vector2(388.5, -13.5), "punti")
	# seconda sala, più bassa e alta
	_suolo(392, 450, -14, "miniera")
	_piattaforma(398, 404, -10, "relitto")
	_piattaforma(408, 414, -7, "relitto")
	_cassa(Vector2(411, -5.4), "fascio")
	_mostro("falena", Vector2(400, -6))
	_mostro("falena", Vector2(414, -10))
	_mostro("cannoniere", Vector2(417, -14))
	_cristalli_luce(Vector2(395, -14))
	_cristalli_luce(Vector2(405, -14), 0.7)
	# il muro di sale incrinato: si apre con una mina
	_rett(420, -14, 422, -1, "fragile")
	_cartello(414, "Il sale incrinato si apre con una mina: in piedi Giù + Sparo.")
	_mostro("scarabeo", Vector2(430, -14))
	_mostro("scarabeo", Vector2(440, -14))
	_mostro("falena", Vector2(436, -8))
	_cassa(Vector2(445, -11), "energia")
	_cristalli_luce(Vector2(426, -14))
	_cristalli_luce(Vector2(447, -14), 0.8)
	_rampa(Vector2(450, -14), Vector2(466, -3), 12.0, "miniera")


# --- Zona 4: le dune del vento -------------------------------------------------------

func _zona4() -> void:
	_suolo(466, 480, -3)
	_salvataggio(Vector2(474, -3))
	_stormo(470, -3, 12)
	_cartello(476, "Rotola giù dalla duna e sfrutta lo slancio per superare il crepaccio. Durante la tempesta la sfera resiste meglio al vento.")
	_rampa(Vector2(480, -3), Vector2(500, -12))
	_suolo(500, 505, -12)
	_rampa(Vector2(505, -12), Vector2(511, -8.5))
	_baratro(511, 521, -22)
	_suolo(521, 560, -8)
	_mostro("verme", Vector2(532, -8))
	_cassa(Vector2(540, -5), "rosa")
	_tombino(548, -8)
	_mostro("scarabeo", Vector2(554, -8))
	_rampa(Vector2(560, -8), Vector2(575, -2))
	_suolo(575, 578, -2)
	_mostro("falena", Vector2(576, 2))
	_rampa(Vector2(578, -2), Vector2(594, -12))
	_suolo(594, 596, -12)
	_rampa(Vector2(596, -12), Vector2(599, -9))
	_baratro(599, 607, -24)
	# la piattaforma altissima: solo con lo slancio perfetto (un salto proprio in cima al trampolino)
	_palo(609.5, -10, -3.6)
	_piattaforma(607.5, 611.5, -3.6, "relitto")
	_premio(Vector2(610, -2.7), "vita")
	_suolo(607, 650, -10)
	_salvataggio(Vector2(611, -10))
	_mostro("verme", Vector2(620, -10))
	_mostro("verme", Vector2(628, -10), {"raggio_azione": 13.0})
	_cassa(Vector2(624, -6.5), "fascio")
	# la Corazza vuota, esame di metà livello
	_mostro("corazza", Vector2(642, -10), {"premio": "energia"})
	_cartello(632, "La Corazza para i colpi davanti: il colpo a terra o una mina le strappano lo scudo.")


## Il tombino da cui si esce dal pozzo della Clementina.
func _tombino(x: float, y: float) -> void:
	var t := Polygon2D.new()
	var p := u(x, y)
	t.polygon = PackedVector2Array([p + Vector2(-16, 0), p + Vector2(-12, -6), p + Vector2(12, -6), p + Vector2(16, 0)])
	t.color = Color(0.3, 0.2, 0.16)
	t.z_index = -1
	add_child(t)


# --- Zona 5: la torre del faro ------------------------------------------------------

func _zona5() -> void:
	_suolo(650, 700, -10, "pietra")
	_salvataggio(Vector2(653, -10))
	torre = ColorRect.new()
	var a := u(656, -10)
	var b := u(698, 26)
	torre.position = Vector2(a.x, b.y)
	torre.size = Vector2(b.x - a.x, a.y - b.y)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/torre.gdshader")
	m.set_shader_parameter("misura", torre.size)
	torre.material = m
	torre.z_index = -2
	torre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(torre)
	# rampe a spirale, sottili: si attraversano saltando da sotto
	_rampa_sottile(Vector2(656, -10), Vector2(696, -5))
	_rampa_sottile(Vector2(699.5, -2.2), Vector2(658, 3))
	_rampa_sottile(Vector2(656, 6), Vector2(696, 11))
	_rampa_sottile(Vector2(698, 14), Vector2(664, 19))
	_piattaforma(656, 664, 19, "pietra")
	_rett(699.5, -10, 702, 21, "pietra")
	_mostro("falena", Vector2(670, 0))
	_mostro("falena", Vector2(684, 8))
	_mostro("falena", Vector2(668, 16))
	_stormo(676, 5, 6, false)
	# frammento sul cornicione esterno
	_piattaforma(645, 651, 16.5, "pietra")
	_premio(Vector2(648, 17.4), "lente")
	_cassa(Vector2(690, 7.5), "energia")


## Rampa sottile della spirale (si sale saltandoci attraverso da sotto).
func _rampa_sottile(da: Vector2, a: Vector2) -> void:
	var dir := a - da
	var ang := dir.angle()
	var normale := Vector2(-sin(ang), cos(ang))
	if normale.y < 0.0:
		normale = -normale
	var centro := (da + a) * 0.5 - normale * 0.25
	var corpo := _blocco(centro, Vector2(dir.length() + 0.4, 0.5), "pietra", ang if dir.x > 0 else ang - PI)
	var forma: CollisionShape2D = corpo.get_child(0)
	forma.one_way_collision = true
	forma.one_way_collision_margin = 8.0


# --- Pianerottolo e arena del boss ------------------------------------------------------

func _arena() -> void:
	_rett(664, 21, ARENA_X1, 23, "pietra")
	_piattaforma(657.5, 663.5, 21.4, "pietra")
	_salvataggio(Vector2(676, 23))
	_mostro("cannoniere", Vector2(668, 23))
	_cartello(684, "Il pianerottolo del faro. Si sente solo il vento.")
	_cartello(694, "La porta della lanterna. Dentro, qualcosa respira.")
	cartelli[-1][2] = (ARENA_X0 - 1.0) * U  # dentro l'arena il cartello sparisce
	_rett(ARENA_X1, 21, ARENA_X1 + 12, 60, "pietra")
	# due cornicioni di pietra ai lati e una corda che pende dal centro: nella terza fase il paguro
	# salta da un cornicione all'altro appendendosi alla corda
	for lato in [-1.0, 1.0]:
		var x0: float = ARENA_X1 - 6.5 if lato > 0.0 else ARENA_X0
		var c := _piattaforma(x0, x0 + 6.5, ARENA_Y + 4.5, "pietra")
		c.z_index = -1
		c.collision_layer = 8  # solo per i piedi: spari e raggio ci passano attraverso
		if lato > 0.0:
			cornicione = c
		for x in [x0 + 1.0, x0 + 4.5]:
			var mensola := Polygon2D.new()
			var a := u(x, ARENA_Y + 4.5)
			mensola.polygon = PackedVector2Array([a + Vector2(-8, 4), a + Vector2(8, 4), a + Vector2(2, 34), a + Vector2(-2, 34)])
			mensola.color = Color(0.36, 0.3, 0.3)
			mensola.z_index = -1
			add_child(mensola)
	corda = Corda.new()
	corda.position = u((ARENA_X0 + ARENA_X1) * 0.5, ARENA_Y + 15.0)
	corda.lunghezza = 5.0 * U
	add_child(corda)

## Si entra nella lanterna: il cancello si chiude alle spalle e il paguro esce dalla sabbia.
func _inizia_boss() -> void:
	combattimento = true
	_cancello = _rett(ARENA_X0 - 1.0, ARENA_Y, ARENA_X0, ARENA_Y + 14, "pietra")
	var quota_cancello := _cancello.position.y
	_cancello.position.y += 14 * U
	create_tween().tween_property(_cancello, "position:y", quota_cancello, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Suoni.suona("schianto", -4.0)
	camera.limit_left = int(ARENA_X0 * U - U)
	camera.limit_right = int(ARENA_X1 * U)
	camera.limit_bottom = int(-(ARENA_Y - 0.7) * U)
	camera.limit_top = camera.limit_bottom - 360
	boss = Paguro.new()
	boss.livello = self
	boss.fase = fase_boss
	boss.x_sinistra = ARENA_X0 * U
	boss.x_destra = ARENA_X1 * U
	boss.suolo = u(0, ARENA_Y).y
	boss.position = u(ARENA_X1 - 5.0, ARENA_Y)
	if fase_boss == 2:
		boss.position = u((ARENA_X0 + ARENA_X1) * 0.5, ARENA_Y)
	add_child(boss)
	boss.sconfitto.connect(_su_boss_sconfitto)
	hud.boss = boss
	hud.avviso("Il Paguro della Lente", 2.5)
	Suoni.musica("boss")


## Dopo una vita persa (o un continue) durante lo scontro l'arena torna com'era:
## il paguro sparisce e riprenderà dalla fase raggiunta.
func _azzera_arena() -> void:
	if not combattimento or vinto:
		return
	combattimento = false
	_riarmo = 1.0
	if is_instance_valid(boss):
		fase_boss = maxi(fase_boss, boss.fase)
		boss.queue_free()
	boss = null
	hud.boss = null
	for g in ["proiettile_nemico", "boss_pezzo"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	for c in get_tree().get_nodes_in_group("creatura"):
		if c.global_position.x > (ARENA_X0 - 1.0) * U:
			c.queue_free()
	for p in _pilastri:
		if is_instance_valid(p):
			p.queue_free()
	_pilastri.clear()
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	tempesta.attiva = false
	tempesta.velo_max = 0.42
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	camera.limit_top = int(limiti.position.y)
	camera.limit_bottom = int(limiti.end.y)
	Suoni.musica("")


## Fase 3: due pilastri di pietra cadono dall'alto, riparo dal raggio della lente.
func pilastri() -> void:
	for x in [ARENA_X0 + 7.0, ARENA_X0 + 14.0]:
		var p := _rett(x - 0.6, ARENA_Y, x + 0.6, ARENA_Y + 2.2, "pietra")
		p.add_to_group("boss_pezzo")
		var quota := p.position.y
		p.position.y -= 12 * U
		var tw := create_tween()
		tw.tween_interval(0.3 if x < ARENA_X0 + 10.0 else 0.7)
		tw.tween_property(p, "position:y", quota, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): Effetti.scuoti(0.6); Suoni.suona("schianto", -6.0))
		_pilastri.append(p)


## La lente torna al suo posto: il faro si riaccende e il livello è superato.
func faro_acceso() -> void:
	vinto = true
	hud.boss = null
	var luce := Node2D.new()
	luce.position = u((ARENA_X0 + ARENA_X1) * 0.5, ARENA_Y + 9.0)
	luce.add_to_group("luce")
	luce.set_meta("raggio", 400.0)
	add_child(luce)
	hud.avviso("Il faro di Salmastra è di nuovo acceso", 4.0)
	await get_tree().create_timer(1.5).timeout
	Partita.vinci()


func _su_boss_sconfitto() -> void:
	tempesta.attiva = false


# --- Decorazioni ------------------------------------------------------------------

## Albero o palo spezzato (solo disegno).
func _palo(x: float, y0: float, y1: float) -> void:
	var l := Line2D.new()
	l.points = PackedVector2Array([u(x, y0), u(x, y1)])
	l.width = 6.0
	l.default_color = Color(0.32, 0.22, 0.16)
	l.z_index = -1
	add_child(l)
	var l2 := Line2D.new()
	l2.points = PackedVector2Array([u(x, y0), u(x, y1)])
	l2.width = 2.0
	l2.default_color = Color(0.5, 0.36, 0.26)
	l2.z_index = -1
	add_child(l2)


# --- Andamento: zone, musica, telecamera --------------------------------------------

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var x := nives.global_position.x / U
	var z := 0
	for i in ZONE.size():
		if x >= ZONE[i][0]:
			z = i
	if x > 880.0:
		z = _zona  # la cabina nascosta non cambia zona
	if z != _zona and z >= 0:
		_zona = z
		hud.avviso("%d · %s" % [z + 1, ZONE[z][1]], 3.0)
		if Partita.in_gioco():
			Suoni.musica(ZONE[z][2])
	# panoramica all'ingresso del cimitero di navi
	if not _panoramica_fatta and x > 152.0 and x < 170.0:
		_panoramica_fatta = true
		_panoramica = 3.0
	_panoramica -= delta
	var meta := 1.0
	if _panoramica > 0.0:
		meta = 0.6
	elif z == 3 and nives.raccolta:
		# nelle dune la visuale si allarga con la velocità
		meta = lerpf(1.0, 0.75, clampf((absf(nives.velocity.x) - 10.0 * U) / (12.0 * U), 0.0, 1.0))
	_zoom = move_toward(_zoom, meta, delta * (0.6 if meta < _zoom else 0.4))
	camera.zoom = Vector2(_zoom, _zoom)
	# la torre gira mentre Nives sale
	if torre:
		torre.material.set_shader_parameter("giro", nives.global_position.x / U * 0.09 + nives.global_position.y / U * -0.05)
	# sul pianerottolo la musica si spegne
	var sul_pianerottolo := nives.global_position.y < -20.5 * U
	if x > 664.0 and x < arena_x and sul_pianerottolo and not combattimento:
		Suoni.musica("")
	# l'interno della lanterna prende il posto del cielo
	if sfondo and sfondo.has_method("interno"):
		var k := clampf((x - (ARENA_X0 - 8.0)) / 6.0, 0.0, 1.0) if sul_pianerottolo and x < 880.0 else 0.0
		sfondo.interno(k)
	_riarmo -= delta
	if _riarmo <= 0.0 and not combattimento and not vinto and sul_pianerottolo and x > ARENA_X0 + 1.5 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_boss()


## La corda che pende dal soffitto della lanterna: oscilla piano, e tesa segue il paguro.
class Corda extends Node2D:
	var lunghezza := 200.0
	var angolo := 0.0
	var presa := false
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if not presa:
			angolo = lerpf(angolo, sin(_t * 1.3) * 0.04, clampf(delta * 2.0, 0.0, 1.0))
		queue_redraw()

	func _draw() -> void:
		var fine := Vector2(sin(angolo), cos(angolo)) * lunghezza
		var curva := Vector2(-fine.y, fine.x).normalized() * (0.0 if presa else 6.0 * sin(_t * 1.3))
		var punti := PackedVector2Array()
		for i in 13:
			var k := i / 12.0
			punti.append(fine * k + curva * sin(k * PI))
		draw_polyline(punti, Color(0.2, 0.12, 0.08), 6.0)
		draw_polyline(punti, Color(0.56, 0.4, 0.26), 3.0)
		draw_circle(fine, 4.0, Color(0.42, 0.3, 0.2))
