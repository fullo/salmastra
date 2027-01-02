extends LivelloBase
## Bioma C (la grotta), livello 1: «La Gola Buia». Dietro la frana del Gipeto, giù fino alla sala delle volte.
##   1. L'ingresso          (x -14..100)  il campo degli esploratori, le nottole, il primo cristallo
##   2. Le colonne di sale  (x 100..200)  stalattiti che cadono, grilli ciechi, cornici sul vuoto
##   3. La gola             (x 200..308)  buio pieno: fanno luce i cristalli colpiti e le chiocciole
##   4. Le volte            (x 308..406)  pilastri spezzati sul baratro, fino all'ultimo pianerottolo
## Poi l'arena dell'Opilione delle Volte (x 406..428.5).
## Si assembla l'Eco (3 pezzi) con i segreti. Coordinate in unità (U = 29 px), Y verso l'alto.

const Opilione := preload("res://scripts/grotta/opilione.gd")
const Cristallo := preload("res://scripts/grotta/cristallo.gd")
const Stalattite := preload("res://scripts/grotta/stalattite.gd")
const Buio := preload("res://scripts/buio.gd")
const TER := "res://assets/c_1_grotta/terreno/"
const OGG := "res://assets/c_1_grotta/oggetti/"

const ARENA_X0 := 406.0
const ARENA_X1 := 428.5
const ARENA_Y := 4.0  # pavimento
const ARENA_VOLTA := 14.8  # soffitto

const ZONE := [
	[-100.0, "L'ingresso della grotta"],
	[100.0, "Le colonne di sale"],
	[200.0, "La gola"],
	[308.0, "Le volte"],
]

## materiale del gioco -> [cima, riempimento] nelle tavole della grotta
const MATERIALI := {
	"roccia": ["roccia", "roccia"], "vena": ["vena", "vena"], "fragile": ["fragile", "fragile"], "fondo": ["roccia", "fondo"],
}
static var _info := {}

var nome_livello := "La Gola Buia"
var boss: Node2D
var combattimento := false
var vinto := false
var buio: CanvasLayer
var _zona := -1
var _cancello: StaticBody2D
var _riarmo := 0.0


static func _terreno() -> Dictionary:
	if _info.is_empty():
		_info = JSON.parse_string(FileAccess.get_file_as_string(TER + "terreno.json"))
	return _info


func _crea_sfondo() -> Node:
	return SfondoGrotta.new()


func _costruisci() -> void:
	partenza = Vector2(-9, 0)
	tratto_cartelli = 20.0
	armi_da_trovare = ["eco"]
	massi_viola = true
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
	# al campo: una lampada su un palo, e accanto una nicchia che al buio non si vede
	var palo := _oggetto("../../b_1_montagna/oggetti/palo", Vector2(5.2, 0))
	palo.z_index = -2
	_argano("nicchia", Vector2(5.9, 0.6), Vector2.ZERO, Vector2(8.2, 0), Vector2.ZERO, "r_lampada_del_campo")
	_grata(Vector2(248, -10), "r_grata_della_gola", "roccia")


## Lanterne segrete (docs/gameplay/lanterne-segrete.md): le accende solo la Torcia e sono tutte facoltative.
func _lanterne() -> void:
	_lanterna(Vector2(71, 4.4), "lanterna_volta", "rosa", "catena", 2.1)
	_lanterna_nel_blocco(Vector2(189.2, 4.45), "lanterna_murata", "dischi", "fragile")
	_lanterna(Vector2(340.6, 5.0), "lanterna_baratro", "energia", "catena", 1.5)  # si vede dai pilastri spezzati
	_lanterna_mostri(Vector2(279, -5.4), [[_cavernicolo, "grillo", Vector2(283, -10), {}], [_cavernicolo, "nottola", Vector2(277, -3), {}]],
		"lampo", "catena", 1.9)


func _dopo_nives() -> void:
	Partita.vita_persa.connect(_azzera_arena)
	Partita.fine_partita.connect(_azzera_arena)
	buio = Buio.new()
	buio.nives = nives
	buio.velo = 0.84  # le sagome del terreno si devono intuire: il buio nasconde, non inganna
	buio.zone = [_riquadro(27, 50, -14, 14), _riquadro(204, 308, -30, 14)] as Array[Rect2]
	add_child(buio)


func inizio() -> void:
	_zona = -1


func _riquadro(x0: float, x1: float, y0: float, y1: float) -> Rect2:
	return Rect2(u(x0, y1), Vector2((x1 - x0) * U, (y1 - y0) * U))


## Nella grotta non soffia il vento: al suo posto, polvere di sale che scende piano.
func _vento() -> void:
	var strato := CanvasLayer.new()
	strato.layer = 3
	add_child(strato)
	var p := CPUParticles2D.new()
	p.position = Vector2(320, -10)
	p.amount = 26
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(340, 6)
	p.direction = Vector2(-0.2, 1)
	p.spread = 12.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 28.0
	p.initial_velocity_max = 52.0
	p.color = Color(0.9, 0.85, 1.0, 0.35)
	p.color_ramp = Cicli.dissolvenza()
	strato.add_child(p)


# --- Zona 1: l'ingresso ------------------------------------------------------------------

func _zona1() -> void:
	_rett(-28, -14, -14, 24, "roccia")
	_suolo(-14, 20, 0, "roccia")
	_soffitto(-14, 24, 6.8)
	add_child(LuceGiorno.new())
	_salvataggio(Vector2(-5, 0))
	_cartello(-9, "La Gola Buia. Dietro la frana c'era una grotta: laggiù qualcosa ascolta.")
	_cartello(2, "Qui si ricompone l'Eco: tre pezzi nei segreti. La sua onda attraversa le pareti sottili.")
	# il campo abbandonato degli esploratori
	_oggetto("cassa_campo", Vector2(2.5, 0))
	_oggetto("coperta", Vector2(4.5, 0))
	_oggetto("piccone", Vector2(6.3, 0))
	_colonna(Vector2(10.5, 0), 6.8)
	_punta(8, 6.8, 1)
	_punta(13, 6.8, 3)
	_cavernicolo("nottola", Vector2(18, 6.8))
	_cartello(13, "Le nottole dormono appese: gli spari le svegliano.")
	_rampa(Vector2(20, 0), Vector2(28, -3), 12.0, "roccia")
	_suolo(28, 44, -3, "roccia")
	_soffitto(24, 50, 5)
	_cristallo(33, -3)
	_cartello(27, "Colpisci i cristalli: risuonano e per qualche secondo fanno luce.")
	_cavernicolo("grillo", Vector2(40, -3))
	# segreto 1: il gradino ha il fronte falso; il sentiero passa sopra, col doppio salto
	_suolo(44, 50, -3, "roccia", 11.0)
	_rett(44, -0.95, 50, -0.3, "roccia")
	_rett(49, -3, 50, -0.95, "roccia")
	_falsa(44, -3, 45, -0.95, "roccia")
	_fondo(45, -3, 49, -0.95, "fondo", 0.4)
	_segreto(Vector2(47, -3), "c1_gradino", "rosa")
	_suolo(50, 62, 0.5, "roccia")
	_soffitto(50, 66, 6.8)
	_punta(52.5, 6.8, 4)
	_cavernicolo("chiocciola", Vector2(56, 0.5))
	_cassa(Vector2(59.5, 3.6), "rosa")
	_baratro(62, 67, -14)
	_suolo(67, 100, 0.5, "roccia")
	_soffitto(66, 86, 7)
	_salvataggio(Vector2(69, 0.5))
	_cartello(63, "Le stalattiti tremano prima di cadere: non fermarti lì sotto.")
	_stalattite(74, 7)
	_stalattite(78, 7)
	_stalattite(81, 7)
	_oggetto("stalagmite", Vector2(76, 0.5))
	_oggetto("sassi", Vector2(83, 0.5))
	# segreto 2: un camino nella volta. Dalla cornice si sale saltando da una parete all'altra
	_piattaforma(84.6, 88, 3.6, "cornice")
	_rett(66, 11, 86, 24, "roccia")
	_soffitto(89, 101, 7, 4.0)
	_rett(97, 11, 101, 18, "roccia")
	_rett(86, 17, 101, 26, "roccia")
	_fondo(86, 7, 89, 17, "fondo", 0.36)
	_fondo(89, 11, 97, 17, "fondo", 0.36)
	_segreto(Vector2(94, 11), "c1_camino", "energia")
	_oggetto("cristallini", Vector2(91, 11))
	_cavernicolo("grillo", Vector2(94, 0.5))


# --- Zona 2: le colonne di sale ------------------------------------------------------------

func _zona2() -> void:
	_rampa(Vector2(100, 0.5), Vector2(112, -5), 12.0, "roccia")
	_soffitto(101, 114, 5)
	_suolo(112, 142, -5, "roccia")
	_soffitto(114, 150, 3.4)
	_salvataggio(Vector2(114, -5))
	_cartello(112, "Il grillo è cieco e salta verso l'ultimo rumore. Chi non spara passa inosservato.")
	_colonna(Vector2(118, -5), 3.4)
	_colonna(Vector2(123, -5), 3.4, true)
	_cavernicolo("grillo", Vector2(121, -5))
	_cristallo(125, -5)
	_cavernicolo("nottola", Vector2(119.5, 3.4))
	_cavernicolo("nottola", Vector2(128, 3.4))
	# segreto 3: la strada scavalca il lastrone; sotto resta un cunicolo da fare a sfera
	_rett(127.4, -5, 129.2, -3.6, "roccia")  # il gradino invita a scavalcare
	_rett(131, -3.5, 142, -1.5, "roccia")
	_fondo(131, -5, 142, -3.5, "fondo", 0.36)
	_segreto(Vector2(140.6, -5), "c1_cunicolo", "dischi")
	_suolo(142, 160, -1.5, "roccia")
	_soffitto(150, 176, 5.2)
	_stalattite(146, 3.4)
	_stalattite(151.5, 5.2)
	_stalattite(155, 5.2)
	_cavernicolo("chiocciola", Vector2(149, -1.5))
	_cassa(Vector2(157, 1.8), "dischi")
	# le cornici sul vuoto: quelle crepate cedono
	_baratro(160, 176, -16)
	_piattaforma(161.8, 165, -1.0, "cornice")
	_cede(_piattaforma(167, 170.2, 0.4, "cornice_rotta"))
	_cede(_piattaforma(172, 174.8, -0.6, "cornice_rotta"))
	_cavernicolo("nottola", Vector2(168.5, 5.2))
	_cartello(158, "Le cornici crepate cedono sotto i piedi.")
	_suolo(176, 200, -1.5, "roccia")
	_soffitto(176, 206, 5.2)
	_salvataggio(Vector2(178, -1.5))
	_colonna(Vector2(182, -1.5), 5.2)
	_cavernicolo("chiocciola", Vector2(187, -1.5))
	_cristallo(191, -1.5)
	_cavernicolo("grillo", Vector2(194, -1.5))
	# la lezione dell'Eco: un cristallo che alle altre armi non risponde
	var muto: WeakRef = weakref(_vaso(Vector2(197.6, -1.5), "c1_cristallo_muto", "lampo", "eco"))
	_lezione_arma("eco", Vector2(193.2, -1.5), func() -> bool: return muto.get_ref() == null)
	_punta(185, 5.2, 2)
	_punta(197, 5.2, 1)


# --- Zona 3: la gola -------------------------------------------------------------------------

func _zona3() -> void:
	_rampa(Vector2(200, -1.5), Vector2(216, -10), 12.0, "roccia")
	_soffitto(206, 212, 1.5)
	_soffitto(212, 238, -2.6)
	_suolo(216, 270, -10, "roccia")
	_cartello(203, "Buio pieno. I cristalli e le chiocciole sono le sole luci: usale.")
	_cristallo(219, -10)
	_cavernicolo("nottola", Vector2(224, -2.6))
	_cavernicolo("grillo", Vector2(227, -10))
	_cavernicolo("nottola", Vector2(231, -2.6))
	_cristallo(231, -10)
	# segreto 4: il pilastro che pende dalla volta è cavo; dalla cornice si apre a colpi
	_piattaforma(231.5, 235.8, -6.2, "cornice")
	_rett(238, -7, 246, -6, "roccia")
	_falsa(238, -6, 239, -3.8, "roccia")
	_rett(245, -6, 246, -3.8, "roccia")
	_soffitto(238, 246, -3.8, 14.0, false)
	_fondo(239, -6, 245, -3.8, "fondo", 0.4)
	_segreto(Vector2(242.5, -6), "c1_pilastro_cavo", "eco")
	_cavernicolo("chiocciola", Vector2(243, -10))
	# la strettoia: si passa solo raccolti
	_soffitto(246, 250, -3)
	_soffitto(250, 259, -8.6, 14.0, false)
	_fondo(250, -10, 259, -8.6, "fondo", 0.36)
	_cartello(245, "Strettoia: raccogliti a sfera (K) e rotola.")
	_soffitto(259, 284, -3)
	_salvataggio(Vector2(262, -10))
	_cristallo(266, -10)
	# segreto 5: una cornice sotto l'orlo del baratro, che si vede solo col cristallo acceso
	_baratro(270, 276, -26)
	_piattaforma(270.1, 273, -13.6, "cornice")
	_segreto(Vector2(271.2, -13.6), "c1_sotto_l_orlo", "lampo")
	_suolo(276, 292, -10, "roccia")
	_cavernicolo("nottola", Vector2(274, -3))
	_cavernicolo("chiocciola", Vector2(281, -10))
	_soffitto(284, 298, -3.2)
	_stalattite(285.5, -3.2)
	_cristallo(287.3, -10)
	_stalattite(289, -3.2)
	_cavernicolo("grillo", Vector2(290, -10))
	_rampa(Vector2(292, -10), Vector2(308, -3), 12.0, "roccia")
	_soffitto(298, 312, 3.4)
	_cavernicolo("nottola", Vector2(303, 3.4))


# --- Zona 4: le volte ----------------------------------------------------------------------------

func _zona4() -> void:
	_suolo(308, 322, -3, "roccia")
	_soffitto(312, 360, 7)
	_salvataggio(Vector2(311, -3))
	_cristallo(316, -3)
	_colonna(Vector2(319, -3), 7)
	_cassa(Vector2(319.5, 0.2), "energia")
	# i pilastri spezzati sul baratro
	_baratro(322, 350, -18)
	for p in [[325.2, 328.4, -2.2], [332.0, 335.0, -0.4], [338.8, 341.8, -1.4], [345.4, 348.2, 0.0]]:
		_rett(p[0], -22, p[1], p[2], "vena")
	_cartello(320, "I pilastri delle vecchie volte: le nottole aspettano sopra il vuoto.")
	_cavernicolo("nottola", Vector2(330, 7))
	_stalattite(333.5, 7)
	_cavernicolo("nottola", Vector2(343.5, 7))
	_punta(337, 7, 1)
	_suolo(350, 366, 0, "roccia")
	_salvataggio(Vector2(352, 0))
	_soffitto(360, 390, 6.6)
	_cavernicolo("grillo", Vector2(357, 0))
	_cavernicolo("grillo", Vector2(362, 0))
	_colonna(Vector2(359, 0), 7, true)
	# segreto 6: il pavimento crepato si sfonda con un colpo a terra; sotto, una camera
	_rett(366, -0.9, 369.5, 0, "fragile")
	_rett(369.5, -1.4, 375, 0, "roccia")
	_suolo(366, 375, -4, "roccia", 10.0)
	_fondo(366, -4, 375, -0.9, "fondo", 0.4)
	_rett(366, -4, 367.4, -2.5, "roccia")  # il gradino per risalire
	_segreto(Vector2(373, -4), "c1_sotto_il_pavimento", "eco")
	_oggetto("cristallini", Vector2(371, -4))
	_cartello(363, "Il pavimento qui è crepato: in aria, a sfera, premi Giù.")
	_suolo(375, 384, 0, "roccia")
	_cavernicolo("chiocciola", Vector2(379, 0))
	_stalattite(377.5, 6.6)
	_stalattite(382, 6.6)
	_rampa(Vector2(384, 0), Vector2(394, ARENA_Y), 12.0, "roccia")
	_soffitto(390, ARENA_X0, 10.8)
	_cavernicolo("nottola", Vector2(394, 10.8))
	_suolo(394, ARENA_X0, ARENA_Y, "roccia")
	_salvataggio(Vector2(398, ARENA_Y))
	_cassa(Vector2(396, ARENA_Y + 3.4), "energia")
	_colonna(Vector2(402, ARENA_Y), 10.8)
	_cartello(400, "Graffi lunghi sulla volta. Quando pianta le zampe, il cristallo sotto il ventre è a tiro.")


# --- Arena dell'Opilione ---------------------------------------------------------------------------

func _arena() -> void:
	_velo(ARENA_X0, ARENA_Y)
	_suolo(ARENA_X0, ARENA_X1, ARENA_Y, "roccia")
	_soffitto(ARENA_X0, ARENA_X1, ARENA_VOLTA)
	_rett(ARENA_X1, ARENA_Y - 14, ARENA_X1 + 14, ARENA_VOLTA + 14, "roccia")


func _inizia_boss() -> void:
	combattimento = true
	_cancello = _rett(ARENA_X0 - 1.0, ARENA_Y, ARENA_X0, ARENA_VOLTA + 2, "roccia")
	var quota := _cancello.position.y
	_cancello.position.y -= 11 * U
	create_tween().tween_property(_cancello, "position:y", quota, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Suoni.suona("schianto", -4.0)
	camera.limit_left = int((ARENA_X0 - 0.5) * U)
	camera.limit_right = camera.limit_left + 666
	camera.limit_bottom = int(-(ARENA_Y - 1.0) * U)
	camera.limit_top = camera.limit_bottom - 360
	if not is_instance_valid(boss):
		_crea_boss()
	boss.sveglia()
	hud.boss = boss
	hud.avviso("L'Opilione delle Volte", 2.5)
	Suoni.musica("grotta_boss")


func _crea_boss() -> void:
	boss = Opilione.new()
	boss.x_sinistra = ARENA_X0 * U
	boss.x_destra = ARENA_X1 * U
	boss.y_suolo = -ARENA_Y * U
	boss.y_volta = -ARENA_VOLTA * U
	add_child(boss)
	boss.sconfitta.connect(_su_boss_sconfitto)


## Dopo una vita persa durante lo scontro l'arena torna com'era e l'Opilione si riaddormenta.
func _azzera_arena() -> void:
	if not combattimento or vinto:
		return
	combattimento = false
	_riarmo = 1.0
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	hud.boss = null
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	camera.limit_top = int(limiti.position.y)
	camera.limit_bottom = int(limiti.end.y)
	Suoni.musica("")
	_crea_boss.call_deferred()


func _su_boss_sconfitto() -> void:
	vinto = true
	hud.boss = null
	hud.avviso("La via per il bosco pallido è aperta", 3.0)
	Suoni.musica("")
	await get_tree().create_timer(2.0).timeout
	Partita.vinci()


# --- Costruttori e grafica della grotta ---------------------------------------------------------------

func _materiale(tipo: String, mezza: float, crosta := true) -> ShaderMaterial:
	var mat := super._materiale(tipo, mezza, crosta)
	if not MATERIALI.has(tipo):
		return mat
	var nomi: Array = MATERIALI[tipo]
	mat.set_shader_parameter("usa_tavole", true)
	mat.set_shader_parameter("tex_cima", load(TER + nomi[0] + "_cima.png"))
	mat.set_shader_parameter("tex_pieno", load(TER + nomi[1] + "_pieno.png"))
	mat.set_shader_parameter("cima_bordo", float(_terreno()[nomi[0]]["cima_bordo"]))
	return mat


func _fondo(x0: float, y0: float, x1: float, y1: float, tipo := "fondo", scuro := 0.42) -> Polygon2D:
	return super._fondo(x0, y0, x1, y1, tipo, clampf(scuro * 1.8, 0.6, 0.85))


## Volta della grotta da x0 a x1 col bordo di sotto a quota y; dal bordo colano le frange di sale.
func _soffitto(x0: float, x1: float, y: float, alto := 14.0, frange := true) -> StaticBody2D:
	var b := _rett(x0, y, x1, y + alto, "roccia")
	if frange:
		var tex: Texture2D = load(TER + "soffitto.png")
		var pieno: float = _terreno()["soffitto"]["pieno"]
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.region_enabled = true
		s.region_rect = Rect2(fposmod(x0 * U, tex.get_width()), 0, (x1 - x0) * U, tex.get_height())
		s.position = u(x0, y) - Vector2(0, pieno)
		add_child(s)
	return b


## Piattaforme: cornice di roccia sospesa, intera o crepata.
func _piattaforma(x0: float, x1: float, y: float, tipo := "cornice") -> StaticBody2D:
	var corpo := _blocco(Vector2((x0 + x1) * 0.5, y - 0.25), Vector2(x1 - x0, 0.5), "roccia")
	var forma: CollisionShape2D = corpo.get_child(0)
	forma.one_way_collision = true
	forma.one_way_collision_margin = 6.0
	var poli: Polygon2D = corpo.get_meta("blocco")
	corpo.remove_meta("blocco")
	var tex: Texture2D = load(TER + tipo + "_piattaforma.png")
	var mat: ShaderMaterial = poli.material
	mat.set_shader_parameter("piattaforma", true)
	mat.set_shader_parameter("tex_cima", tex)
	var bordo: float = _terreno()[tipo]["piattaforma_bordo"]
	mat.set_shader_parameter("cima_bordo", bordo)
	mat.set_shader_parameter("estremi", float(_terreno()[tipo]["estremi"]))
	var m := Vector2((x1 - x0) * U * 0.5, 0.25 * U)
	var sotto := -m.y - bordo + tex.get_height()
	poli.polygon = PackedVector2Array([Vector2(-m.x, -m.y - bordo), Vector2(m.x, -m.y - bordo), Vector2(m.x, sotto), Vector2(-m.x, sotto)])
	return corpo


func _cede(piattaforma: StaticBody2D) -> void:
	piattaforma.add_child(Cedevole.new())


func _oggetto(nome: String, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(OGG + nome + ".png")
	s.centered = false
	s.offset = Vector2(-s.texture.get_width() * 0.5, -s.texture.get_height() + 3)
	s.position = u(pos.x, pos.y)
	s.z_index = -3
	add_child(s)
	return s


## Colonna di sale dietro al percorso, dal suolo fino alla volta: il disegno è alto 4,5 unità e da solo si
## fermerebbe a mezz'aria. Intera: il tratto dritto del fusto si ripete. Rotta: il pezzo di sopra pende dalla volta.
func _colonna(pos: Vector2, volta: float, rotta := false) -> void:
	var tex: Texture2D = load(OGG + ("colonna_rotta" if rotta else "colonna") + ".png")
	var nodo := Node2D.new()
	nodo.position = u(pos.x, pos.y) + Vector2(-tex.get_width() * 0.5, 3)
	nodo.z_index = -3
	nodo.modulate = Color(0.62, 0.58, 0.7)
	add_child(nodo)
	var cima := roundf((pos.y - volta) * U) - 11.0  # entra un po' nella roccia della volta
	var alta := tex.get_height()
	if rotta:
		_fetta(nodo, tex, 0, 64, cima)
		_fetta(nodo, tex, 64, alta, 64.0 - alta)
		return
	const DA := 41
	const A := 86
	_fetta(nodo, tex, 0, A, cima)
	var y := cima + A
	var fine := float(A - alta)  # da qui in giù c'è il piede
	while y < fine:
		var h := minf(A - DA, fine - y)
		_fetta(nodo, tex, int(A - h), A, y)
		y += h
	_fetta(nodo, tex, A, alta, fine)


func _fetta(nodo: Node2D, tex: Texture2D, da: int, a: int, y: float) -> void:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.region_enabled = true
	s.region_rect = Rect2(0, da, tex.get_width(), a - da)
	s.position.y = y
	nodo.add_child(s)


## Stalattite ferma, solo decoro: bruna, mentre quelle che cadono sono chiare.
func _punta(x: float, y: float, quale: int) -> void:
	var s := Sprite2D.new()
	s.texture = load(OGG + "punta_%d.png" % quale)
	s.offset.y = s.texture.get_height() * 0.5 - 3
	s.position = u(x, y)
	s.z_index = -1
	add_child(s)


func _stalattite(x: float, y: float) -> void:
	var s := Stalattite.new()
	s.position = u(x, y) + Vector2(0, -3)
	add_child(s)


func _cristallo(x: float, y: float) -> void:
	var c := Cristallo.new()
	c.position = u(x, y)
	add_child(c)


## Cornice crepata: dopo mezzo secondo sotto i piedi si stacca, poi torna al suo posto.
class Cedevole extends Node:
	var _corpo: StaticBody2D
	var _peso := 0.0
	var _giu := false
	var _casa := Vector2.ZERO

	func _ready() -> void:
		_corpo = get_parent()
		_casa = _corpo.position

	func _physics_process(delta: float) -> void:
		var n := get_tree().get_first_node_in_group("giocatrice") as CharacterBody2D
		if _giu or n == null:
			return
		var mezza: Vector2 = _corpo.get_child(0).shape.size * 0.5
		var d := n.global_position - _corpo.global_position
		var sopra := absf(d.x) < mezza.x + 8.0 and absf(d.y + mezza.y) < 6.0 and n.is_on_floor()
		_peso = _peso + delta if sopra else maxf(_peso - delta * 0.5, 0.0)
		_corpo.position = _casa + (Vector2(randf_range(-1.5, 1.5), 0) if _peso > 0.1 else Vector2.ZERO)
		if _peso > 0.6:
			_cade()

	func _cade() -> void:
		_giu = true
		Suoni.suona("sgretola", -6.0)
		Rumori.fai(_corpo.global_position)
		var forma: CollisionShape2D = _corpo.get_child(0)
		forma.set_deferred("disabled", true)
		var t := _corpo.create_tween()
		t.tween_property(_corpo, "position:y", _casa.y + 230.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(_corpo, "modulate:a", 0.0, 0.8)
		t.tween_interval(2.2)
		t.tween_callback(func():
			_corpo.position = _casa
			forma.disabled = false
			_peso = 0.0
			_giu = false)
		t.tween_property(_corpo, "modulate:a", 1.0, 0.4)


## L'ultima luce del giorno, che filtra dalla frana alle spalle di Nives.
class LuceGiorno extends Node2D:
	func _ready() -> void:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
		z_index = -2

	func _draw() -> void:
		var x := -14.0 * 29.0
		for k in 3:
			var y := -150.0 + k * 34.0
			var c := Color(1.0, 0.72, 0.42, 0.2)
			draw_polygon(PackedVector2Array([Vector2(x, y), Vector2(x, y + 16), Vector2(x + 330, y + 190), Vector2(x + 330, y + 110)]),
				PackedColorArray([c, c, Color(c, 0.0), Color(c, 0.0)]))


# --- Andamento -------------------------------------------------------------------------------------------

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
		Suoni.musica("grotta")
	nives.limite_caduta = 30.0 * U
	sfondo.sala(_sfuma_fondale(delta, x > ARENA_X0 - ANTICIPO_ARENA), (ARENA_X0 + ARENA_X1) * 0.5 * U)
	_riarmo -= delta
	if _riarmo <= 0.0 and not combattimento and not vinto and x > ARENA_X0 + 1.5 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_boss()
