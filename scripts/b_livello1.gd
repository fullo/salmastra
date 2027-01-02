extends LivelloBase
## Bioma B (la montagna), livello 1: «I Tornanti». La salita dai relitti trascinati a monte fino
## alla prima cresta, con molti saliscendi: i pendii lunghi danno slancio alla sfera in discesa.
##   1. Le pendici dei relitti (x -14..110)  prime salite, la discesa lunga e il salto del crepaccio
##   2. I tornanti             (x 110..176)  rampe a zig-zag, massi che rotolano giù dalla cima
##   3. La frana               (x 176..284)  ghiaione che cede sotto i piedi, sassi dal costone
##   4. Le prime creste        (x 284..408)  ponti di corda, creste strette, l'ultimo pianerottolo
## Poi l'arena della Testuggine della Frana (x 408..436): una lastra di roccia che sale a destra.
## Si assembla la Valanga (3 pezzi) con i segreti. Coordinate in unità (U = 29 px), Y verso l'alto.

const Testuggine := preload("res://scripts/montagna/testuggine.gd")
const MassoFrana := preload("res://scripts/montagna/masso.gd")
const TER := "res://assets/b_1_montagna/terreno/"

const ARENA_X0 := 408.0
const ARENA_X1 := 436.0
const ARENA_Y0 := 23.0  # quota del pavimento a sinistra
const ARENA_Y1 := 27.0  # quota a destra

const ZONE := [
	[-100.0, "Le pendici dei relitti"],
	[110.0, "I tornanti"],
	[176.0, "La frana"],
	[284.0, "Le prime creste"],
]

## materiale del gioco -> [cima, riempimento] nelle tavole della montagna
const MATERIALI := {
	"sabbia": ["sentiero", "roccia"], "sentiero": ["sentiero", "roccia"], "roccia": ["roccia", "roccia"],
	"sale": ["roccia", "roccia"], "muro": ["muro", "muro"], "frana": ["frana", "frana"],
	"fragile": ["frana", "frana"], "ghiaione": ["ghiaione", "roccia"],
}
## pareti di fondo (senza cima): il riempimento delle rampe resta a strati, le nicchie scure
const FONDI := {}
static var _info := {}

var nome_livello := "I Tornanti"
var boss: Node2D
var combattimento := false
var vinto := false
var _zona := -1
var _cancello: StaticBody2D
var _riarmo := 0.0
var _frane: Array = []  # punti da cui partono i massi dei tornanti [pos, periodo, prossimo]


static func _terreno() -> Dictionary:
	if _info.is_empty():
		_info = JSON.parse_string(FileAccess.get_file_as_string(TER + "terreno.json"))
	return _info


func _crea_sfondo() -> Node:
	return SfondoMontagna.new()


func _costruisci() -> void:
	partenza = Vector2(-7, 0)
	tratto_cartelli = 22.0
	armi_da_trovare = ["valanga"]
	limiti = Rect2(-14 * U, -100000, 200000, 200000)
	_zona1()
	_zona2()
	_zona3()
	_zona4()
	_arena()
	_lanterne()


## Lanterne segrete (docs/gameplay/lanterne-segrete.md): le accende solo la Torcia e sono tutte facoltative.
func _lanterne() -> void:
	_lanterna(Vector2(38, 8.4), "lanterna_pendio", "rosa")
	_lanterna_nel_blocco(Vector2(142.25, 13.6), "lanterna_tornante", "dischi", "fragile")
	_lanterna(Vector2(202, 14.6), "lanterna_frana", "energia")  # sopra le lastre che cedono
	_lanterna_mostri(Vector2(310.5, 21.5), [[_montanaro, "gracchio", Vector2(307.5, 17), {"quota_volo": 5.0}],
		[_montanaro, "gracchio", Vector2(316, 17), {"quota_volo": 6.0}]], "lampo")


func _dopo_nives() -> void:
	nives.limite_caduta = 12.0 * U
	Partita.vita_persa.connect(_azzera_arena)
	Partita.fine_partita.connect(_azzera_arena)


func inizio() -> void:
	_zona = -1


# --- Zona 1: le pendici dei relitti ----------------------------------------------------

func _zona1() -> void:
	_rett(-20, -12, -12, 24, "roccia")
	_suolo(-14, 18, 0, "sentiero")
	_salvataggio(Vector2(-3, 0))
	_cartello(-6, "I Tornanti: il sentiero sale dai relitti alle prime creste. In discesa la sfera (K) prende slancio.")
	_cartello(5, "Qui si ricompone la Valanga: tre pezzi nei segreti. Spara palle pesanti che rotolano giù per i pendii.")
	_montanaro("ariete", Vector2(13, 0), {"raggio_pascolo": 3.0})
	_oggetto("palo", Vector2(9, 0))
	_oggetto("teschio", Vector2(16, 0))
	_rampa(Vector2(18, 0), Vector2(34, 4), 12.0, "sentiero")
	_suolo(34, 44, 4, "roccia")
	_montanaro("riccio", Vector2(40, 4))
	_rampa(Vector2(44, 4), Vector2(52, 7), 12.0, "sentiero")
	_suolo(52, 64, 7, "roccia")
	_cassa(Vector2(56, 10), "rosa")
	_oggetto("ometto_basso", Vector2(53.5, 7))
	_oggetto("cespuglio", Vector2(61, 7))
	# segreto 1: il gradino di roccia ha il fronte incrinato (colpi, mina o colpo a terra);
	# il sentiero passa sopra, con un salto
	_rett(64, 9.2, 69, 9.6, "roccia")
	_rett(69, 7, 74, 9.6, "roccia")
	_falsa(64, 7, 65, 9.2, "roccia")
	_fondo(65, 7, 69, 9.2, "roccia", 0.4)
	_segreto(Vector2(67, 7), "b1_cumulo", "rosa")
	_suolo(64, 69, 7, "roccia", 4.0)
	_montanaro("gracchio", Vector2(72, 7), {"quota_volo": 6.0})
	# la discesa lunga: in sfera si arriva al crepaccio con lo slancio per saltarlo
	_rampa(Vector2(74, 9.6), Vector2(92, -1), 12.0, "ghiaione")
	_cartello(76, "Discesa lunga: rotola giù a sfera e salta in fondo, oltre il crepaccio.")
	_suolo(92, 94, -1, "roccia")
	_baratro(94, 99, -14)
	_suolo(99, 116, -1, "roccia")
	_salvataggio(Vector2(104, -1))
	_oggetto("cristalli_2", Vector2(101, -1))
	_oggetto("arbusto", Vector2(113, -1))
	_montanaro("riccio", Vector2(110, -1))


# --- Zona 2: i tornanti ------------------------------------------------------------------

func _zona2() -> void:
	# tre rampe a zig-zag; dalla cima, ogni tanto, un masso scende lungo i tornanti
	_rampa(Vector2(116, -1), Vector2(118, 1), 12.0, "sentiero")
	_suolo(118, 141, 1, "sentiero")
	_cartello(118, "I massi scendono lungo i tornanti: saltali, oppure spaccali a colpi.")
	_rampa_sottile(Vector2(119, 1), Vector2(134, 6))
	_rett(133, 4, 141, 6, "muro")
	# a ogni tornante un gradino di roccia: la rampa che torna indietro passa più in alto
	_rett(140, 4, 143, 8.5, "roccia")
	_rampa_sottile(Vector2(140.2, 8.5), Vector2(117, 13.5))
	_rett(105, 11.5, 118, 13.5, "muro")
	_montanaro("gracchio", Vector2(126, 12), {"quota_volo": 5.0})
	_montanaro("riccio", Vector2(130, 10.9))
	# segreto 2: il gradino del secondo tornante ha il fronte incrinato
	_rett(108, 15.2, 111, 16, "roccia")
	_rett(105, 13.5, 108, 16, "roccia")
	_falsa(110, 13.5, 111, 15.2, "muro")
	_fondo(108, 13.5, 110, 15.2, "roccia", 0.4)
	_segreto(Vector2(109, 13.5), "b1_muretto", "dischi")
	_rampa_sottile(Vector2(110.8, 16), Vector2(137, 21))
	# uscita in cima, verso destra
	_suolo(136, 176, 21, "roccia", 5.0)
	_rett(143, 4, 176, 16, "roccia")
	_frane.append([u(139.5, 22.5), 4.2, 1.5])
	_oggetto("mucchio", Vector2(139.5, 21), true)
	_oggetto("ometto_alto", Vector2(150, 21))
	_oggetto("cespuglio", Vector2(157, 21))
	_salvataggio(Vector2(144, 21))
	_montanaro("ariete", Vector2(160, 21), {"raggio_pascolo": 4.0})
	_cassa(Vector2(166, 24), "dischi")
	_rett(170, 21, 172, 22.5, "roccia")  # un sasso contro cui l'ariete si stordisce


func _rampa_sottile(da: Vector2, a: Vector2) -> void:
	var dir := a - da
	var ang := dir.angle()
	var normale := Vector2(-sin(ang), cos(ang))
	if normale.y < 0.0:
		normale = -normale
	var centro := (da + a) * 0.5 - normale * 0.25
	var corpo := _blocco(centro, Vector2(dir.length() + 0.4, 0.5), "muro", ang if dir.x > 0 else ang - PI)
	var forma: CollisionShape2D = corpo.get_child(0)
	forma.one_way_collision = true
	forma.one_way_collision_margin = 8.0


# --- Zona 3: la frana ---------------------------------------------------------------------

func _zona3() -> void:
	_rampa(Vector2(176, 21), Vector2(195, 8), 12.0, "ghiaione")
	_cartello(178, "Il ghiaione cede sotto i piedi: non fermarti sulle lastre crepate.")
	_suolo(195, 198, 8, "roccia")
	_baratro(198, 216, -6)
	for i in 6:
		_lastra(198.0 + i * 3.0, 201.0 + i * 3.0, 8.0)
	_suolo(216, 220, 8, "roccia")
	_rampa(Vector2(220, 8), Vector2(236, 14), 12.0, "sentiero")
	# sassi dal costone: l'ombra a terra avverte dove cadono
	for x in [224.0, 229.0, 233.0]:
		var s := Costone.new()
		s.livello = self
		s.position = u(x, 22)
		s.periodo = 2.6
		s.scarto = (x - 224.0) * 0.3
		add_child(s)
	_suolo(236, 254, 14, "roccia")
	_oggetto("cassa_rotta", Vector2(238, 14))
	_oggetto("corda", Vector2(243.5, 14))
	_salvataggio(Vector2(240, 14))
	_montanaro("gracchio", Vector2(246, 14), {"quota_volo": 5.5})
	# segreto 3: la cengia alta sopra il pianoro, col doppio salto da sopra il masso
	_rett(247, 14, 249, 15.5, "roccia")
	_piattaforma(250, 254, 19.4, "relitto")
	_segreto(Vector2(252, 19.4), "b1_cengia", "energia")
	_rampa(Vector2(254, 14), Vector2(264, 10), 12.0, "ghiaione")
	_suolo(264, 268, 10, "roccia")
	_montanaro("riccio", Vector2(259, 12.2))
	# la lezione della Valanga: dall'alto del ghiaione, il vaso in fondo. Chi non l'ha ancora vede solo un vaso
	var vaso: WeakRef = weakref(_vaso(Vector2(266.3, 10), "b1_vaso", "lampo"))
	_lezione_arma("valanga", Vector2(251.5, 14), func() -> bool: return vaso.get_ref() == null)
	_rampa(Vector2(268, 10), Vector2(284, 17), 12.0, "sentiero")
	_cassa(Vector2(275, 16), "energia")


## Lastra di ghiaione che cede: dopo un attimo sotto i piedi trema e precipita, poi si ricompone.
func _lastra(x0: float, x1: float, y: float) -> void:
	var b := _rett(x0 + 0.05, y - 0.8, x1 - 0.05, y, "frana")
	var l := Lastra.new()
	b.add_child(l)


class Lastra extends Node:
	var _corpo: StaticBody2D
	var _peso := 0.0
	var _giu := false
	var _quota := 0.0
	func _ready() -> void:
		_corpo = get_parent()
		_quota = _corpo.position.y
	func _physics_process(delta: float) -> void:
		if _giu:
			return
		var n: Node2D = get_tree().get_first_node_in_group("giocatrice")
		if n == null:
			return
		var r: RectangleShape2D = _corpo.get_child(0).shape
		var d := n.global_position - _corpo.global_position
		var sopra: bool = absf(d.x) < r.size.x * 0.5 + 6.0 and d.y < -r.size.y * 0.5 + 4.0 and d.y > -r.size.y * 0.5 - 6.0 and n.is_on_floor()
		_peso = _peso + delta if sopra else maxf(_peso - delta * 0.5, 0.0)
		_corpo.position = Vector2(_corpo.position.x, _quota) + (Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 1.5 if _peso > 0.15 else Vector2.ZERO)
		if _peso > 0.55:
			_cede()
	func _cede() -> void:
		_giu = true
		Suoni.suona("sgretola", -6.0)
		_corpo.get_child(0).set_deferred("disabled", true)
		var t := _corpo.create_tween()
		t.tween_property(_corpo, "position:y", _quota + 8.0 * 29.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(_corpo, "modulate:a", 0.0, 0.8)
		t.tween_interval(2.5)
		t.tween_callback(func():
			_corpo.position.y = _quota
			_corpo.get_child(0).disabled = false
			_peso = 0.0
			_giu = false)
		t.tween_property(_corpo, "modulate:a", 1.0, 0.4)


## Sassi che cadono a tempo da un costone: un'ombra a terra li annuncia, si allarga mentre il sasso scende
## e all'impatto è larga quanto lui.
class Costone extends Node2D:
	const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
	var livello: Node
	var periodo := 2.6
	var scarto := 0.0
	var _t := 0.0
	var _suolo_y := 0.0
	var _pendio := 0.0  # inclinazione del terreno sotto il costone: l'ombra ci si appoggia
	var _sasso: Node2D
	const AVVISO := 1.1
	const RAGGIO := 12.0  # mezza larghezza del sasso
	func _ready() -> void:
		add_to_group("costone")
		_t = scarto
		var q := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 30 * 29.0), 1)
		await get_tree().physics_frame
		var r := get_world_2d().direct_space_state.intersect_ray(q)
		_suolo_y = (r["position"].y - global_position.y) if not r.is_empty() else 8.0 * 29.0
		if not r.is_empty():
			_pendio = (r["normal"] as Vector2).angle() + PI * 0.5
	func _physics_process(delta: float) -> void:
		var n: Node2D = get_tree().get_first_node_in_group("giocatrice")
		if n == null or absf(n.global_position.x - global_position.x) > 16 * 29.0:
			return
		_t += delta
		if _t >= periodo:
			_t = 0.0
			var p := ProiettileNemico.new()
			p.aspetto = "sasso"
			p.masso = true
			p.velocita = Vector2(0, 1.0 * 29.0)
			p.gravita = 22.0 * 29.0
			p.danno = 10.0
			p.position = livello.to_local(global_position)
			livello.add_child(p)
			_sasso = p
		Vista.ridisegna(self, 600.0)
	func _draw() -> void:
		var k := ombra()
		if k > 0.0:
			draw_set_transform(Vector2(0, _suolo_y + 1), _pendio, Vector2(1.0, 0.32))
			draw_circle(Vector2.ZERO, RAGGIO * (0.5 + 0.5 * k), Color(0.1, 0.04, 0.1, 0.3 + 0.4 * k))
			draw_set_transform(Vector2.ZERO)
	## Da 0 (niente ombra) a 1 (il sasso tocca terra): metà nel preavviso, metà durante la caduta.
	func ombra() -> float:
		if is_instance_valid(_sasso) and not _sasso.is_queued_for_deletion():
			return 0.5 + 0.5 * clampf((_sasso.global_position.y - global_position.y) / (_suolo_y - RAGGIO), 0.0, 1.0)
		return 0.5 * clampf((_t - (periodo - AVVISO)) / AVVISO, 0.0, 1.0)


# --- Zona 4: le prime creste -------------------------------------------------------------

func _zona4() -> void:
	_suolo(284, 290, 17, "roccia")
	_salvataggio(Vector2(286, 17))
	# il ponte di corda sul primo crepaccio
	_baratro(290, 306, 3)
	_piattaforma(290, 306, 17, "corda")
	_cartello(288, "Ponte di corda: i gracchi aspettano chi si ferma a metà.")
	_montanaro("gracchio", Vector2(296, 17), {"quota_volo": 5.0})
	_montanaro("gracchio", Vector2(304, 17), {"quota_volo": 6.5})
	_suolo(306, 318, 17, "roccia")
	_oggetto("cristalli_3", Vector2(309, 17))
	_oggetto("teschio", Vector2(316, 17), true)
	_montanaro("ariete", Vector2(314, 17), {"raggio_pascolo": 2.0})
	_rampa(Vector2(318, 17), Vector2(330, 22), 12.0, "sentiero")
	_suolo(330, 344, 22, "roccia")
	_cassa(Vector2(334, 25), "lampo")
	# segreto 4: la cresta è cava, il fianco incrinato si apre a colpi
	_falsa(338, 19.8, 339, 22, "roccia")
	_suolo(338, 344, 19.8, "roccia", 6.0)
	_fondo(339, 19.8, 343, 21.9, "roccia", 0.4)
	_segreto(Vector2(341, 19.8), "b1_cresta_cava", "lampo")
	_rampa(Vector2(344, 22), Vector2(356, 18), 12.0, "ghiaione")
	_montanaro("riccio", Vector2(350, 20.3))
	_baratro(356, 361.5, 4)
	_suolo(361.5, 380, 18, "roccia")
	_oggetto("arbusto", Vector2(364, 18))
	_oggetto("palo", Vector2(379, 18))
	_montanaro("ariete", Vector2(374, 18), {"raggio_pascolo": 3.0})
	# segreto 5: sotto il secondo ponte, una cengia raggiungibile calandosi dal bordo
	_piattaforma(380, 388, 18, "corda")
	_baratro(380, 388, 4)
	_piattaforma(381, 384, 14.5, "relitto")
	_segreto(Vector2(382.5, 14.5), "b1_sotto_il_ponte", "rosa")
	_suolo(388, 392, 18, "roccia")
	_rampa(Vector2(392, 18), Vector2(400, 23), 12.0, "sentiero")
	# segreto 6: in cima al cairn del pianerottolo, un balzo dalla roccia
	_suolo(400, ARENA_X0, 23, "roccia")
	_salvataggio(Vector2(402, 23))
	_oggetto("ometto_alto", Vector2(405.5, 23))
	_oggetto("cristalli_1", Vector2(401, 23))
	_rett(398, 23, 400, 26, "roccia")
	_piattaforma(396, 399.5, 29.0, "relitto")
	_segreto(Vector2(397.5, 29.0), "b1_ometto", "energia")
	_cartello(404, "La prima cresta. Sulla lastra in alto c'è un mucchio di massi che respira.")


# --- Arena della Testuggine ----------------------------------------------------------------

func _arena() -> void:
	_velo(ARENA_X0, ARENA_Y0)
	# la lastra sale verso destra; in fondo la parete della cresta
	_rampa(Vector2(ARENA_X0, ARENA_Y0), Vector2(ARENA_X1, ARENA_Y1), 12.0, "roccia")
	_rett(ARENA_X1, ARENA_Y1, ARENA_X1 + 12, ARENA_Y1 + 30, "roccia")
	# il cornicione a sinistra: lì sopra la macina non arriva
	_piattaforma(ARENA_X0 + 0.2, ARENA_X0 + 3.4, ARENA_Y0 + 4.4, "relitto")
	_piattaforma(ARENA_X0 + 5.0, ARENA_X0 + 7.4, ARENA_Y0 + 2.6, "relitto")
	_cartello(ARENA_X0 + 1.0, "Quando si chiude nel guscio, sali sul cornicione a sinistra.")
	cartelli[-1][2] = (ARENA_X0 + 2.0) * U


func _quota_arena(x: float) -> float:
	return lerpf(ARENA_Y0, ARENA_Y1, (x - ARENA_X0) / (ARENA_X1 - ARENA_X0))


func _inizia_boss() -> void:
	combattimento = true
	_cancello = _rett(ARENA_X0 - 1.0, ARENA_Y0, ARENA_X0, ARENA_Y0 + 14, "roccia")
	var quota := _cancello.position.y
	_cancello.position.y += 14 * U
	create_tween().tween_property(_cancello, "position:y", quota, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Suoni.suona("schianto", -4.0)
	camera.limit_left = int((ARENA_X0 - 1.0) * U)
	camera.limit_right = int(ARENA_X1 * U + U)
	camera.limit_bottom = int(-(ARENA_Y0 - 1.0) * U)
	camera.limit_top = camera.limit_bottom - 360
	if not is_instance_valid(boss):
		_crea_boss()
	boss.sveglia()
	hud.boss = boss
	hud.avviso("La Testuggine della Frana", 2.5)
	Suoni.musica("montagna_boss")


func _crea_boss() -> void:
	boss = Testuggine.new()
	boss.livello = self
	boss.x_sinistra = ARENA_X0 * U
	boss.x_destra = ARENA_X1 * U
	boss.x_casa = (ARENA_X1 - 4.0) * U
	boss.position = u(ARENA_X1 - 4.0, _quota_arena(ARENA_X1 - 4.0))
	add_child(boss)
	boss.sconfitta.connect(_su_boss_sconfitto)


## Dopo una vita persa durante lo scontro l'arena torna com'era e la Testuggine si riaddormenta.
func _azzera_arena() -> void:
	if not combattimento or vinto:
		return
	combattimento = false
	_riarmo = 1.0
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	hud.boss = null
	for g in ["proiettile_nemico", "masso"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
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
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	hud.avviso("La via per le teleferiche è libera", 3.0)
	Suoni.musica("")
	await get_tree().create_timer(2.0).timeout
	Partita.vinci()


# --- Grafica: le tavole della montagna ---------------------------------------------------

func _materiale(tipo: String, mezza: float, crosta := true) -> ShaderMaterial:
	var mat := super._materiale(tipo, mezza, crosta)
	if not MATERIALI.has(tipo):
		return mat
	var nomi: Array = MATERIALI[tipo]
	mat.set_shader_parameter("usa_tavole", true)
	mat.set_shader_parameter("tex_cima", load(TER + nomi[0] + "_cima.png"))
	var pieno: String = nomi[1] if crosta else FONDI.get(tipo, nomi[1])
	mat.set_shader_parameter("tex_pieno", load(TER + pieno + "_pieno.png"))
	mat.set_shader_parameter("cima_bordo", float(_terreno()[nomi[0]]["cima_bordo"]))
	if pieno in ["roccia", "sentiero", "profonda", "scura"]:
		mat.set_shader_parameter("onda", 26.0)  # roccia a strati
	return mat


## Piattaforme: passerella di assi ("relitto") o ponte di corda ("corda"), dalla tavola delle passerelle.
func _piattaforma(x0: float, x1: float, y: float, tipo := "relitto") -> StaticBody2D:
	var corpo := _blocco(Vector2((x0 + x1) * 0.5, y - 0.25), Vector2(x1 - x0, 0.5), "roccia")
	var forma: CollisionShape2D = corpo.get_child(0)
	forma.one_way_collision = true
	forma.one_way_collision_margin = 6.0
	var nome := "ponte_corda" if tipo == "corda" else "passerella"
	var poli: Polygon2D = corpo.get_meta("blocco")
	corpo.remove_meta("blocco")
	var tex: Texture2D = load(TER + nome + "_piattaforma.png")
	var mat: ShaderMaterial = poli.material
	mat.set_shader_parameter("usa_tavole", true)
	mat.set_shader_parameter("piattaforma", true)
	mat.set_shader_parameter("tex_cima", tex)
	var d: Dictionary = _terreno()[nome]
	var bordo: float = d["piattaforma_bordo"]
	mat.set_shader_parameter("cima_bordo", bordo)
	mat.set_shader_parameter("estremi", minf(float(d["estremi"]), (x1 - x0) * U * 0.4))
	var m := Vector2((x1 - x0) * U * 0.5, 0.25 * U)
	poli.polygon = PackedVector2Array([Vector2(-m.x, -m.y - bordo), Vector2(m.x, -m.y - bordo), Vector2(m.x, -m.y - bordo + tex.get_height()), Vector2(-m.x, -m.y - bordo + tex.get_height())])
	return corpo


## Oggetto di scena dalla tavola degli oggetti (assets/b_1_montagna/oggetti), appoggiato al suolo in pos.
func _oggetto(nome: String, pos: Vector2, specchia := false, davanti := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/b_1_montagna/oggetti/%s.png" % nome)
	s.centered = false
	s.offset = Vector2(-s.texture.get_width() * 0.5, -s.texture.get_height() + 2)
	s.flip_h = specchia
	s.position = u(pos.x, pos.y)
	s.z_index = 1 if davanti else -3
	add_child(s)
	return s


func _fondo(x0: float, y0: float, x1: float, y1: float, tipo := "miniera", scuro := 0.42) -> Polygon2D:
	return super._fondo(x0, y0, x1, y1, tipo, clampf(scuro * 2.0, 0.6, 0.85))


# --- Andamento ----------------------------------------------------------------------------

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
	# il limite di caduta segue la quota del sentiero: sotto i baratri si perde una vita
	nives.limite_caduta = -((-14.0 if x < 116 else (-6.0 if x < 284 else 2.0)) * U)
	# i massi dei tornanti
	for f in _frane:
		f[2] -= delta
		if f[2] <= 0.0:
			f[2] = f[1]
			if absf(nives.global_position.x - f[0].x) < 24 * U and Partita.in_gioco():
				var m := MassoFrana.new()
				m.misura = ["medio", "piccolo", "grande"][randi() % 3]
				m.velocita = -2.0 * U
				m.position = f[0]
				add_child(m)
	# dietro l'arena, la prima cresta
	sfondo.cresta(_sfuma_fondale(delta, x > ARENA_X0 - ANTICIPO_ARENA), (ARENA_X0 + ARENA_X1) * 0.5 * U)
	_riarmo -= delta
	if _riarmo <= 0.0 and not combattimento and not vinto and x > ARENA_X0 + 1.5 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_boss()
