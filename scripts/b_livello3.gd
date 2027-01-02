extends LivelloBase
## Bioma B (la montagna), livello 3: «La Cresta Bianca». La cresta più alta, coperta di sale gelato.
##   1. Il crinale        (x -14..124)  saliscendi, primi Slittoni sui pendii, prima lastra scivolosa
##   2. Le cornici        (x 124..240)  un grande crepaccio attraversato da cornici che cedono,
##                                      pilastri di roccia, Pendenti sotto le volte, Mantici
##   3. Le lastre         (x 240..350)  pendii di sale vetrato, in salita a gradini e in discesa
##   4. La valanga        (x 350..474)  la cresta si stacca: lunga discesa inseguiti dalla valanga
##   5. La discesa        (x 474..548)  tornanti verso l'ultima sella
## Poi l'arena della Salamandra di Brina sull'ultima sella (x 548..574, quota -34); vinta, la
## cresta di destra si apre sulla discesa finale verso la bocca della grotta (laggiù, lontana).
## Design in docs/bioma_b/b_livello_3.md. Coordinate in unità (U = 29 px), Y verso l'alto.

const Creatura := preload("res://scripts/b3_creatura.gd")
const Cornice := preload("res://scripts/b3_cornice.gd")
const Valanga := preload("res://scripts/b3_valanga.gd")
const Salamandra := preload("res://scripts/b3_salamandra.gd")

const ARENA_X0 := 548.0
const ARENA_X1 := 574.0
const ARENA_Y := -34.0
const FINE_X := 598.0  # dopo la discesa finale il livello è superato

const ZONE := [
	[-100.0, "Il crinale"],
	[124.0, "Le cornici"],
	[240.0, "Le lastre"],
	[350.0, "La valanga"],
	[474.0, "La discesa"],
]

## Spinta delle lastre in pendenza (pixel/s², come il vento: in piedi è un'offerta di velocità).
const SPINTA_LASTRA := 16.0 * U
const PRESA_LASTRA := 9.0 * U  # accelerazione in piedi sulle lastre (sul resto: 70 U/s²)

var nome_livello := "La Cresta Bianca"
var valanga: Node2D
var boss: Node2D
var combattimento := false
var vinto := false
var finito := false
var su_lastra := false
var _zona := -1
var _cancello: StaticBody2D
var _cresta_destra: StaticBody2D
var _riarmo := 0.0
var _presa_normale := 70.0 * U


func _crea_sfondo() -> Node:
	return SfondoCresta.new()


func _costruisci() -> void:
	partenza = Vector2(-7, 0)
	tratto_cartelli = 22.0
	limiti = Rect2(-14 * U, -100000, (FINE_X + 30.0) * U, 200000)
	_zona1()
	_zona2()
	_zona3()
	_zona4()
	_zona5()
	_arena()
	_decori()
	_lanterne()
	_segreti_della_ripartenza()


## Ciò che si apre solo ricominciando con le armi trovate più avanti (docs/gameplay/ripartenza.md).
func _segreti_della_ripartenza() -> void:
	_per_chi_riparte(_scala_d_eco(Vector2(245.2, 0), "r_scala_delle_lastre", "neve"))
	_grata(Vector2(277.3, 3.7), "r_grata_del_gradino", "neve", Vector2(2.6, 1.7), true)
	_forca(302.6, 302.6, 9, 9.0)
	_piattaforma(299.3, 302.3, 16.2, "neve")
	_argano("passerella", Vector2(303.6, 9), Vector2(302.9, 12.6), Vector2(305.9, 12.6), Vector2(302.9, 15.6), "r_argano_della_cima", Vector2(300.6, 16.2))


## Lanterne segrete (docs/gameplay/lanterne-segrete.md): le accende solo la Torcia e sono tutte facoltative.
func _lanterne() -> void:
	_lanterna(Vector2(116.5, 4.6), "lanterna_sella", "rosa")
	_lanterna_nel_blocco(Vector2(187.4, 7.85), "lanterna_volta", "dischi", "fragile_neve")
	_lanterna(Vector2(504.5, -22.8), "lanterna_discesa", "energia")  # la più vicina al boss, per chi torna indietro
	_lanterna_mostri(Vector2(483.5, -20.4), [[_creatura, "slittone", Vector2(487.5, -25), {}],
		[_montanaro, "gracchio", Vector2(480.5, -25), {"quota_volo": 5.0}]], "lampo")


func _dopo_nives() -> void:
	nives.limite_caduta = 50.0 * U
	_presa_normale = nives.accel_terra
	valanga = Valanga.new()
	valanga.x_inizio = 360.0 * U
	valanga.x_fine = 466.0 * U
	valanga.partenza = 343.0 * U
	add_child(valanga)
	Partita.vita_persa.connect(_dopo_vita_persa)
	Partita.fine_partita.connect(_dopo_vita_persa)


## Chiamata da gioco.gd quando si preme Invio sul titolo.
func inizio() -> void:
	_zona = -1


# --- Zona 1: il crinale ----------------------------------------------------------------

## Oggetti di scena della cresta (dietro il percorso): tralicci della vecchia funivia, un relitto
## portato quassù dalle frane, bandiere di segnalazione, cumuli di sale, cristalli e brina.
func _decori() -> void:
	for d in [
		["bandiera", 2, 0], ["brina", 6, 0], ["cumulo_sale", 22, 4], ["brina", 24.5, 4],
		["cristalli_2", 38, 1], ["brina", 41, 1], ["teschio", 61, 7], ["slitta", 72, 6],
		["brina", 111, 0], ["cristalli_3", 120, 0], ["bandiera_strappata", 147, 2],
		["corda", 168, 4], ["campana", 216, 1], ["cristalli_1", 219.5, 1], ["brina", 246, 0],
		["cumulo_sale_basso", 334, -2], ["cassa", 352, 0.5], ["barile", 353.1, 0.5],
		["brina", 356, 0.5], ["bandiera", 382, -5], ["cristalli_4", 484, -25], ["teschio", 488, -25],
		["cristalli_2", 531, -34], ["brina", 516, -31],
	]:
		_oggetto(d[0], Vector2(d[1], d[2]))
	# i grandi, più indietro
	for d in [["traliccio", 116, 0], ["relitto", 244.5, 0], ["masso", 274, 2], ["guglia", 302, 9],
			["traliccio", 458, -25], ["masso", 517, -31]]:
		_oggetto(d[0], Vector2(d[1], d[2]), -2, false, Color(0.88, 0.86, 0.92))


func _zona1() -> void:
	_rett(-20, -12, -12, 24, "neve")
	_suolo(-14, 10, 0, "neve")
	_salvataggio(Vector2(-3, 0))
	_officina(Vector2(5, 0), true)
	_cartello(-6, "La Cresta Bianca: la cima più alta, tutta sale gelato. Gli Slittoni scivolano giù dai pendii a testa bassa: saltali, o aspettali in fondo.")
	_rampa(Vector2(10, 0), Vector2(18, 4), 12.0, "neve")
	_suolo(18, 26, 4, "neve")
	_creatura("slittone", Vector2(23, 4))
	_rampa(Vector2(26, 4), Vector2(34, 1), 12.0, "neve")
	_suolo(34, 44, 1, "neve")
	_cassa(Vector2(39, 2.8), "rosa")
	_montanaro("ariete", Vector2(42, 1))
	_cartello(36, "In questo livello ci sono nove segreti, tre nelle lanterne: cime da raggiungere, sale incrinato, varchi bassi.")
	_rampa(Vector2(44, 1), Vector2(56, 7), 12.0, "neve")
	_creatura("slittone", Vector2(58, 7))
	_suolo(56, 64, 7, "neve")
	# segreto 1: in cima al cumulo, col doppio salto
	_piattaforma(57.5, 60.5, 10.5, "neve")
	_piattaforma(60.5, 63.8, 13.2, "neve")
	_segreto(Vector2(62.2, 13.2), "b3_cumulo", "rosa")
	_baratro(64, 68, -14)
	_suolo(68, 80, 6, "neve")
	_creatura("pendente", Vector2(76, 10.5))
	_rett(73, 10.5, 79, 11.5, "neve")
	# la prima lastra: il Mantice soffia contro, la presa è poca
	_suolo(80, 90, 6, "ghiaccio")
	_cartello(78, "Le lastre di sale vetrato scivolano: si frena male e in pendenza si scende da soli.")
	_suolo(90, 96, 6, "neve")
	_creatura("mantice", Vector2(94, 6), {"verso_soffio": -1.0})
	_cartello(88, "Il Mantice gonfia il sacco e soffia: il vento ti spinge via. Abbattilo prima, o passa mentre riprende fiato.")
	_rampa(Vector2(96, 6), Vector2(108, 0), 12.0, "ghiaccio")
	_suolo(108, 124, 0, "neve")
	_salvataggio(Vector2(113, 0))
	_creatura("slittone", Vector2(119, 0))


# --- Zona 2: le cornici -------------------------------------------------------------------

func _zona2() -> void:
	_baratro(124, 240, -16)
	_cartello(121, "Le cornici di sale cedono appena ci sali sopra: non fermarti.")
	_cornice(125.5, 129.5, 0)
	_cornice(131.5, 135.5, 1)
	_cornice(137.5, 141.5, 2)
	_pilastro(143.5, 151, 2)
	_rett(144, 6.6, 151.5, 7.6, "neve")
	_creatura("pendente", Vector2(149, 6.6))
	_salvataggio(Vector2(145.5, 2))
	_cornice(153, 157, 2.5)
	_cornice(159, 163, 3.5)
	_pilastro(165, 192, 4)
	_creatura("mantice", Vector2(170, 4), {"verso_soffio": -1.0})
	# la volta con i Pendenti
	_rett(176, 8.6, 192, 9.8, "neve")
	_creatura("pendente", Vector2(180, 8.6))
	_creatura("pendente", Vector2(185, 8.6))
	_creatura("pendente", Vector2(189.5, 8.6))
	_cartello(174, "Sotto la volta pendono ghiaccioli vivi: si staccano quando ci passi sotto.")
	# segreto 2: il sale incrinato sotto la volta si sfonda col colpo a terra; dentro, la grotta
	_rett(182, 3.4, 185, 4, "fragile_neve")
	_fondo(178, -1, 191, 3.4, "neve", 0.4)
	_rett(178, -1, 191, 0, "neve")
	_cristalli_luce(Vector2(188, 0), 0.6)
	_segreto(Vector2(186.5, 0), "b3_grotta_volta", "dischi")
	_premio(Vector2(180, 0.6), "energia")
	_passaggio(Vector2(190, 0), Vector2(191, 4))
	_cassa(Vector2(173, 5.8), "energia")
	_cornice(193, 197, 4)
	_cornice(198, 202, 3)
	_cornice(203, 207, 2)
	_cornice(208, 212, 1)
	_pilastro(213, 222, 1)
	_salvataggio(Vector2(215.5, 1))
	# segreto 3: le cornici alte sopra il crepaccio portano a un terrazzino
	_cornice(220.5, 224.5, 4.4)
	_cornice(226, 230, 7.0)
	_pilastro(231.5, 235, 9.6, 6.0)
	_segreto(Vector2(233.6, 9.6), "b3_terrazzino", "dischi")
	_premio(Vector2(232.3, 10.4), "lampo")
	_cornice(223, 228, 0.5)
	_cornice(229.5, 234.5, 0.5)
	_cornice(236, 239, 0.5)


## Pilastro di roccia che sale dal fondo del crepaccio fino a quota y.
func _pilastro(x0: float, x1: float, y: float, alto := 30.0) -> void:
	_rett(x0, y - alto, x1, y, "neve")


func _cornice(x0: float, x1: float, y: float) -> Node:
	var c := Cornice.new()
	c.larghezza = x1 - x0
	c.position = u((x0 + x1) * 0.5, y)
	add_child(c)
	return c


# --- Zona 3: le lastre --------------------------------------------------------------------

func _zona3() -> void:
	_suolo(240, 250, 0, "ghiaccio")
	_rampa(Vector2(250, 0), Vector2(262, 5), 12.0, "neve")
	_creatura("slittone", Vector2(264, 5))
	_montanaro("riccio", Vector2(258, 3.5))
	_montanaro("gracchio", Vector2(278, 4.2), {"quota_volo": 6.0})
	_rampa(Vector2(262, 5), Vector2(272, 2), 12.0, "ghiaccio")
	_suolo(272, 276, 2, "neve")
	_rett(276, -10, 280, 4.2, "neve")
	_suolo(280, 284, 4.2, "neve")
	_cassa(Vector2(281.5, 6.0), "dischi")
	_cartello(276, "In salita sulle lastre si scivola indietro: fermati sui gradini di roccia, o salta da uno all'altro.")
	_rampa(Vector2(284, 4.2), Vector2(290, 6.6), 12.0, "ghiaccio")
	_suolo(290, 292.5, 6.6, "neve")
	_rampa(Vector2(292.5, 6.6), Vector2(298, 9), 12.0, "ghiaccio")
	_suolo(298, 306, 9, "neve")
	_creatura("mantice", Vector2(304, 9), {"verso_soffio": -1.0})
	_salvataggio(Vector2(300, 9))
	# la lunga lastra in discesa: si scende da soli, gli Slittoni in fondo
	_rampa(Vector2(306, 9), Vector2(330, -2), 12.0, "ghiaccio")
	_creatura("pendente", Vector2(318, 9.0))
	_rett(315, 9.0, 321, 10.2, "neve")
	_suolo(330, 338, -2, "neve")
	_creatura("slittone", Vector2(334, -2))
	_salvataggio(Vector2(331.5, -2))
	# segreto 4: il cumulo cavo, si entra solo rotolando dal varco basso
	_rett(338, -0.7, 348, 0.5, "neve")
	_rett(346.5, -2, 348, -0.7, "neve")
	_suolo(338, 348, -2, "neve")
	_fondo(338, -2, 346.5, -0.7, "neve", 0.4)
	_cristalli_luce(Vector2(345, -2), 0.5)
	_segreto(Vector2(344, -2), "b3_cumulo_cavo", "rosa")


# --- Zona 4: la valanga --------------------------------------------------------------------

func _zona4() -> void:
	_suolo(348, 360, 0.5, "neve")
	_salvataggio(Vector2(352, 0.5))
	_cartello(350, "La cresta trema. Se il sale si stacca, raccogliti a sfera (K) e rotola giù: di corsa non ce la fai.")
	_rampa(Vector2(360, 0.5), Vector2(380, -5), 12.0, "neve")
	_suolo(380, 384, -5, "neve")
	_rampa(Vector2(384, -5), Vector2(400, -10), 12.0, "neve")
	_rampa(Vector2(400, -10), Vector2(403, -9.4), 12.0, "neve")
	_rampa(Vector2(403, -9.4), Vector2(420, -15), 12.0, "neve")
	# il salto del crepaccio: lo spigolo fa da trampolino, rotolando si passa
	_rampa(Vector2(420, -15), Vector2(424, -14.2), 12.0, "neve")
	_baratro(424, 429, -40)
	_suolo(429, 432, -16, "neve")
	_rampa(Vector2(432, -16), Vector2(452, -25), 12.0, "neve")
	_suolo(452, 490, -25, "neve")
	# lo sperone: la valanga ci si schianta contro; sotto l'arco si passa solo raccolti
	_rett(466, -23.6, 474, -18, "neve")
	_cartello(456, "Sotto lo sperone si passa solo a sfera.")
	_creatura("slittone", Vector2(484, -25))
	_montanaro("gracchio", Vector2(506, -29), {"quota_volo": 6.0})
	# segreto 5: sopra lo sperone
	_piattaforma(477, 480, -22.6, "neve")
	_piattaforma(474.4, 477.4, -20.2, "neve")
	_segreto(Vector2(469, -18), "b3_sperone", "fascio")


# --- Zona 5: la discesa ----------------------------------------------------------------------

func _zona5() -> void:
	_salvataggio(Vector2(478, -25))
	_rett(490, -60, 500, -27, "neve")
	_creatura("mantice", Vector2(497, -27), {"verso_soffio": -1.0})
	_rampa(Vector2(500, -27), Vector2(512, -31), 12.0, "ghiaccio")
	_suolo(512, 520, -31, "neve")
	_rett(511, -27.4, 521, -26.4, "neve")
	_creatura("pendente", Vector2(514, -27.4))
	_creatura("pendente", Vector2(518, -27.4))
	_rampa(Vector2(520, -31), Vector2(530, -34), 12.0, "neve")
	_creatura("slittone", Vector2(522, -31.6))
	# segreto 6: sale incrinato sul ripiano, colpo a terra; sotto una nicchia
	_suolo(530, 532, ARENA_Y, "neve")
	_rett(532, ARENA_Y - 0.6, 534.5, ARENA_Y, "fragile_neve")
	_rett(532, ARENA_Y - 16, 534.5, ARENA_Y - 3.0, "neve")
	_fondo(532, ARENA_Y - 3.0, 534.5, ARENA_Y - 0.6, "neve", 0.35)
	_segreto(Vector2(533.25, ARENA_Y - 3.0), "b3_nicchia", "dischi")
	_suolo(534.5, ARENA_X1, ARENA_Y, "neve")
	_salvataggio(Vector2(537.6, ARENA_Y))
	_montanaro("ariete", Vector2(536, ARENA_Y))
	# il passaggio obbligato: chi non ha la Valanga torna indietro a piedi a cercarne i pezzi
	var vaso: WeakRef = weakref(_passaggio_d_arma("valanga", Vector2(540.5, ARENA_Y), "neve"))
	_lezione_arma("valanga", Vector2(535.5, ARENA_Y), func() -> bool: return vaso.get_ref() == null)
	_cassa(Vector2(543, ARENA_Y + 1.8), "energia")
	_cartello(538, "L'ultima sella. Laggiù, lontana, la bocca della grotta.")


# --- Arena della Salamandra -------------------------------------------------------------------

func _arena() -> void:
	_velo(ARENA_X0, ARENA_Y)
	# la cresta di destra: dopo la vittoria si apre sulla discesa finale
	_cresta_destra = _rett(ARENA_X1, ARENA_Y - 2.5, ARENA_X1 + 6, ARENA_Y + 14, "neve")  # il piede segue la discesa
	_rampa(Vector2(ARENA_X1, ARENA_Y), Vector2(ARENA_X1 + 22, ARENA_Y - 8), 12.0, "neve")
	_suolo(ARENA_X1 + 22, FINE_X + 30, ARENA_Y - 8, "neve")


func _inizia_boss() -> void:
	combattimento = true
	_cancello = _rett(ARENA_X0 - 1.0, ARENA_Y, ARENA_X0, ARENA_Y + 14, "neve")
	var quota := _cancello.position.y
	_cancello.position.y += 14 * U
	create_tween().tween_property(_cancello, "position:y", quota, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Suoni.suona("schianto", -4.0)
	camera.limit_left = int(ARENA_X0 * U - U)
	camera.limit_right = int(ARENA_X1 * U + U)
	camera.limit_bottom = int(-(ARENA_Y - 2.4) * U)
	camera.limit_top = camera.limit_bottom - 360
	boss = Salamandra.new()
	boss.livello = self
	boss.x_sinistra = ARENA_X0 * U
	boss.x_destra = ARENA_X1 * U
	boss.suolo = u(0, ARENA_Y).y
	add_child(boss)
	boss.sconfitta.connect(_su_boss_sconfitto)
	hud.boss = boss
	hud.avviso("La Salamandra di Brina", 2.5)
	Suoni.musica("montagna_boss")


## Dopo una vita persa: la valanga torna in cima e, durante lo scontro, l'arena torna com'era.
func _dopo_vita_persa() -> void:
	if is_instance_valid(valanga) and not valanga.finita:
		valanga.azzera()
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
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	camera.limit_top = int(limiti.position.y)
	camera.limit_bottom = int(limiti.end.y)
	Suoni.musica("")


func _su_boss_sconfitto() -> void:
	vinto = true
	hud.boss = null
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	camera.limit_top = int(limiti.position.y)
	camera.limit_bottom = int(limiti.end.y)
	hud.avviso("La cresta si apre: giù, verso la grotta", 3.0)
	Suoni.musica("")
	Suoni.suona("schianto", 0.0, 0.7)
	Effetti.scuoti(0.6)
	# la cresta di destra si sbriciola e scopre la discesa finale
	var c := _cresta_destra
	var tw := create_tween()
	tw.tween_property(c, "position:y", c.position.y + 15.0 * U, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(c.queue_free)


func _finisci() -> void:
	finito = true
	hud.avviso("Verso la grotta", 2.0)
	await get_tree().create_timer(1.0).timeout
	Partita.vinci()


# --- Costruttori ------------------------------------------------------------------------------

func _creatura(specie: String, pos: Vector2, opzioni := {}) -> Node2D:
	var c := Creatura.new()
	c.specie = specie
	c.ricompare = ricompaiono
	for k in opzioni:
		c.set(k, opzioni[k])
	c.position = u(pos.x, pos.y)
	add_child(c)
	return c


func _blocco(centro: Vector2, misura: Vector2, tipo := "sabbia", angolo := 0.0) -> StaticBody2D:
	var b := super._blocco(centro, misura, tipo, angolo)
	if tipo == "ghiaccio":
		b.set_meta("ghiaccio", true)
	return b


## Materiali della cresta: lo shader della roccia con le tavole di Francesco (assets/b_3_cresta/terreno,
## da tools/ritaglia_b3.py): neve sulla roccia, lastre vetrate, neve fragile sui blocchi
## incrinati. I colori freddi restano per gli spigoli e le sporgenze disegnati dallo shader.
func _materiale(tipo: String, mezza: float, crosta := true) -> ShaderMaterial:
	if not tipo in ["neve", "ghiaccio", "fragile_neve"]:
		return super._materiale(tipo, mezza, crosta)
	var chiave := "%s_%d_%s" % [tipo, int(mezza), crosta]
	if _materiali.has(chiave):
		return _materiali[chiave]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/roccia.gdshader")
	mat.set_shader_parameter("mezza_altezza", mezza)
	if not crosta:
		mat.set_shader_parameter("crosta", 0.0)
	mat.set_shader_parameter("col_sale", Color(0.97, 0.97, 1.0))
	mat.set_shader_parameter("col_sale_ombra", Color(0.74, 0.8, 0.93))
	match tipo:
		"ghiaccio":
			mat.set_shader_parameter("col_chiaro", Color(0.8, 0.9, 0.98))
			mat.set_shader_parameter("col_medio", Color(0.62, 0.76, 0.9))
			mat.set_shader_parameter("col_scuro", Color(0.44, 0.55, 0.72))
			mat.set_shader_parameter("col_crepa", Color(0.24, 0.3, 0.45))
			mat.set_shader_parameter("cella", 1.2)
		_:
			mat.set_shader_parameter("col_chiaro", Color(0.8, 0.77, 0.86))
			mat.set_shader_parameter("col_medio", Color(0.62, 0.57, 0.7))
			mat.set_shader_parameter("col_scuro", Color(0.42, 0.37, 0.5))
			mat.set_shader_parameter("col_crepa", Color(0.2, 0.15, 0.26))
			mat.set_shader_parameter("cella", 0.7)
			if tipo == "fragile_neve":
				mat.set_shader_parameter("crepe", 1.0)
				mat.set_shader_parameter("cella", 0.6)
	var nomi: Array = MATERIALI_B3[tipo]
	mat.set_shader_parameter("usa_tavole", true)
	mat.set_shader_parameter("tex_cima", load(TER_B3 + nomi[0] + "_cima.png"))
	mat.set_shader_parameter("tex_pieno", load(TER_B3 + nomi[1] + "_pieno.png"))
	mat.set_shader_parameter("cima_bordo", float(_terreno_b3()[nomi[0]]["cima_bordo"]))
	_materiali[chiave] = mat
	return mat


const TER_B3 := "res://assets/b_3_cresta/terreno/"
const OGG_B3 := "res://assets/b_3_cresta/oggetti/"
## materiale del gioco -> [cima, riempimento] nelle tavole della cresta
const MATERIALI_B3 := {"neve": ["neve", "neve"], "ghiaccio": ["lastra", "lastra"], "fragile_neve": ["fragile_neve", "fragile_neve"]}
static var _info_b3 := {}

static func _terreno_b3() -> Dictionary:
	if _info_b3.is_empty():
		_info_b3 = JSON.parse_string(FileAccess.get_file_as_string(TER_B3 + "terreno.json"))
	return _info_b3


## Pareti di fondo: la roccia scura della tavola (già scura: si scurisce meno).
func _fondo(x0: float, y0: float, x1: float, y1: float, tipo := "miniera", scuro := 0.42) -> Polygon2D:
	var poli := super._fondo(x0, y0, x1, y1, tipo, clampf(scuro * 2.0, 0.6, 0.85))
	if MATERIALI_B3.has(tipo):
		(poli.material as ShaderMaterial).set_shader_parameter("tex_pieno", load(TER_B3 + "roccia_scura_pieno.png"))
	return poli


## Oggetto di scena dalla tavola di Francesco (assets/b_3_cresta/oggetti): base in pos (unità).
func _oggetto(nome: String, pos: Vector2, z := -1, specchia := false, tinta := Color(1, 1, 1)) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(OGG_B3 + nome + ".png")
	s.offset = Vector2(0, -s.texture.get_height() * 0.5 + 2.0)
	s.position = u(pos.x, pos.y)
	s.flip_h = specchia
	s.z_index = z
	s.modulate = tinta
	add_child(s)
	return s


## Piattaforme di neve: la cornice intera della tavola di Francesco, in tre parti.
func _piattaforma(x0: float, x1: float, y: float, tipo := "neve") -> StaticBody2D:
	var corpo := _blocco(Vector2((x0 + x1) * 0.5, y - 0.25), Vector2(x1 - x0, 0.5), tipo)
	var forma: CollisionShape2D = corpo.get_child(0)
	forma.one_way_collision = true
	forma.one_way_collision_margin = 6.0
	var poli: Polygon2D = corpo.get_meta("blocco")
	corpo.remove_meta("blocco")
	var tex: Texture2D = load(TER_B3 + "cornice.png")
	var mat: ShaderMaterial = (poli.material as ShaderMaterial).duplicate()
	poli.material = mat
	mat.set_shader_parameter("usa_tavole", true)
	mat.set_shader_parameter("piattaforma", true)
	mat.set_shader_parameter("tex_cima", tex)
	var d: Dictionary = _terreno_b3()["cornice"]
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
		Suoni.musica("montagna")
	_vento_e_lastre()
	sfondo.sella(_sfuma_fondale(delta, x > 530.0))
	_riarmo -= delta
	var sulla_sella := nives.global_position.y < -(ARENA_Y - 0.5) * U and nives.global_position.y > -(ARENA_Y + 6.0) * U
	if _riarmo <= 0.0 and not combattimento and not vinto and sulla_sella and x > ARENA_X0 + 1.5 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_boss()
	if vinto and not finito and x > FINE_X:
		_finisci()


## Il vento dei Mantici e la poca presa delle lastre vetrate (in pendenza spingono in discesa).
func _vento_e_lastre() -> void:
	var v := 0.0
	for c in get_tree().get_nodes_in_group("creatura"):
		if c.get("specie") == "mantice":
			v += c.vento_su(nives.global_position)
	su_lastra = false
	if nives.is_on_floor():
		for i in nives.get_slide_collision_count():
			var corpo := nives.get_slide_collision(i).get_collider()
			if corpo and corpo.has_meta("ghiaccio"):
				su_lastra = true
				break
	if su_lastra:
		nives.accel_terra = PRESA_LASTRA
		var n: Vector2 = nives.get_floor_normal()
		if absf(n.x) > 0.05:
			v += signf(n.x) * SPINTA_LASTRA
	else:
		nives.accel_terra = _presa_normale
	nives.vento = v


## Sfondo della cresta: cielo al crepuscolo, vette lontane, creste vicine, primo piano di brina;
## sull'ultima sella compare il suo fondale con la grotta laggiù. Fondali di Francesco
## (assets/b_3_cresta/fondali, da tools/ritaglia_b3.py).
class SfondoCresta extends Sfondo:
	var _sella: CanvasLayer

	func _ready() -> void:
		_terrazza = CanvasLayer.new()
		_terrazza.visible = false
		add_child(_terrazza)
		_interno = CanvasLayer.new()
		_interno.visible = false
		add_child(_interno)
		_strato(-10, "cielo", 0.01, 0.0, 0.0)
		_strato(-9, "vette", 0.04, 0.03, 90.0)
		_strato(-8, "creste", 0.18, 0.08, 120.0)
		_sella = CanvasLayer.new()
		_sella.layer = -7
		_sella.visible = false
		add_child(_sella)
		var s := Sprite2D.new()
		s.texture = load("res://assets/b_3_cresta/fondali/sella.png")
		s.centered = false
		s.position = Vector2(-400, 0)
		_sella.add_child(s)
		_strato(2, "primo_piano", 1.05, 0.0, 300.0)
		_piani[-1][0].modulate = Color(0.8, 0.75, 0.85)

	func _strato(livello: int, nome: String, fx: float, fy: float, quota: float) -> void:
		var cl := CanvasLayer.new()
		cl.layer = livello
		add_child(cl)
		var tex: Texture2D = load("res://assets/b_3_cresta/fondali/%s.png" % nome)
		var nodo := Node2D.new()
		cl.add_child(nodo)
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = false
		sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		sp.region_enabled = true
		sp.region_rect = Rect2(0, 0, tex.get_width() * 3, tex.get_height())
		nodo.add_child(sp)
		_fondo_piano(nodo, tex)
		muovi_cielo(sp, "res://assets/b_3_cresta/fondali/" + nome)
		_piani.append([nodo, fx, fy, float(tex.get_width()), quota])

	## Il fondale dell'ultima sella (k da 0 a 1).
	func sella(k: float) -> void:
		_sella.visible = k > 0.0
		_sella.get_child(0).modulate.a = k
