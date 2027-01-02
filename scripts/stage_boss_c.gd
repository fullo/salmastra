extends LivelloBase
## Stage del boss del bioma C (la grotta): il Muro di Luce, l'ultima sala prima del deserto di vetro.
## La Talpa della Stella (tre fasi, vedi talpa.gd) è cieca e sente tutto. Nella fase 2 la sala è buia
## e i tre cristalli che suonano la ingannano; nella fase 3 ogni sua testata contro le pareti apre
## una lama di luce che la abbaglia. Sconfitta, sfonda il muro di fondo e si esce nel deserto.
## Coordinate in unità (U = 29 px), Y verso l'alto.

const Talpa := preload("res://scripts/talpa.gd")
const Grafica := preload("res://scripts/talpa_grafica.gd")
const SfondoMuro := preload("res://scripts/sfondo_muro.gd")
const Buio := preload("res://scripts/buio.gd")
const OmbraGuida := preload("res://scripts/ombra_guida.gd")

const ARENA_X0 := 700.0  # parete sinistra (dietro il cancello)
const ARENA_X1 := 728.0  # parete destra
const PAVIMENTO := 30.0
const CENTRO := 714.0  # il muro di luce
const VOLTA := 36.5  # soffitto della galleria d'ingresso
const CRISTALLI := [706.0, 714.0, 722.0]
const LAME := [719.5, 708.5, 714.0]  # dove cadono le lame di luce, nell'ordine in cui si aprono
const BUIO_ASCOLTO := 0.7  # quanto è scura la sala nella fase 2: i preavvisi devono restare leggibili

var nome_livello := "Il muro di luce"
var boss: Node2D
var fase_boss := 1  # fase raggiunta: dopo una vita persa la talpa riprende da qui
var combattimento := false
var vinto := false
var muro_aperto := false
var uscita := false
var cristalli: Array = []
var lame: Array = []
var buio: CanvasLayer
var _guida: Node2D
var _x_camera := 0.0  # durante lo scontro la telecamera tiene in vista anche la talpa
var _cancello: StaticBody2D
var _riarmo := 0.0  # dopo una vita persa il varco si riarma solo quando Nives è tornata alla lanterna


func _crea_sfondo() -> Node:
	var s := SfondoMuro.new()
	s.centro = u(CENTRO, PAVIMENTO)
	return s


func _costruisci() -> void:
	partenza = Vector2(684, PAVIMENTO)
	tratto_cartelli = 22.0
	# la telecamera tiene il pavimento ben sopra la barra del boss: i segnali a terra restano visibili
	limiti = Rect2(674 * U, -(PAVIMENTO - 2.2) * U - 360, (ARENA_X1 + 1.0 - 674) * U, 360)
	# la galleria d'ingresso
	_rett(660, 18, ARENA_X1 + 12, PAVIMENTO, "terra")
	_rett(660, PAVIMENTO, 676, 60, "terra")
	_rett(676, VOLTA, ARENA_X0, VOLTA + 6.0, "terra")
	_sbreccia(_fondo(676, PAVIMENTO, ARENA_X0 - 0.4, VOLTA, "terra", 0.3), false, true)
	var arrivo: AnimatedSprite2D = Grafica.sprite("galleria")
	arrivo.position = u(679, PAVIMENTO)
	arrivo.z_index = -3
	arrivo.modulate = Color(0.75, 0.68, 0.78)
	add_child(arrivo)
	_salvataggio(Vector2(690, PAVIMENTO))
	_velo(ARENA_X0, PAVIMENTO)
	_cartello(686, "Il muro di luce. Oltre la parete c'è il giorno; sotto i piedi, qualcosa scava.")
	cartelli[-1][2] = (ARENA_X0 + 1.0) * U
	# la sala
	_rett(ARENA_X1, PAVIMENTO, ARENA_X1 + 12, 60, "terra")
	for d in [["macerie_0", 702.3, false], ["macerie_1", 725.6, false]]:
		var s: AnimatedSprite2D = Grafica.sprite(d[0])
		s.position = u(d[1], PAVIMENTO)
		s.flip_h = d[2]
		s.z_index = -3
		s.modulate = Color(0.8, 0.74, 0.82)
		add_child(s)
	for x in CRISTALLI:
		var c := Cristallo.new()
		c.livello = self
		c.position = u(x, PAVIMENTO)
		add_child(c)
		cristalli.append(c)
	for i in LAME.size():
		var l := Lama.new()
		l.position = u(LAME[i], PAVIMENTO)
		# le crepe del fondale da cui entra la luce
		l.origine = u(CENTRO, PAVIMENTO) + [Vector2(45, -238), Vector2(-52, -156), Vector2(-66, -304)][i] - l.position
		add_child(l)
		lame.append(l)


## Terra battuta e sale, dalla tavola dell'arena.
func _materiale(tipo: String, mezza: float, crosta := true) -> ShaderMaterial:
	var mat := super._materiale(tipo, mezza, crosta)
	if tipo == "terra":
		mat.set_shader_parameter("usa_tavole", true)
		mat.set_shader_parameter("tex_cima", load("res://assets/c_4_talpa/arena/terra_cima.png"))
		mat.set_shader_parameter("tex_pieno", load("res://assets/c_4_talpa/arena/terra_pieno.png"))
		mat.set_shader_parameter("cima_bordo", 4.0)
	return mat


## Nella sala non soffia la sabbia: solo pulviscolo sospeso che scende piano.
func _vento() -> void:
	var v := CPUParticles2D.new()
	v.position = u(CENTRO, PAVIMENTO + 6.0)
	v.amount = 40
	v.lifetime = 7.0
	v.preprocess = 7.0
	v.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	v.emission_rect_extents = Vector2(14.0 * U, 5.0 * U)
	v.gravity = Vector2.ZERO
	v.direction = Vector2(0.3, 1)
	v.initial_velocity_min = 3.0
	v.initial_velocity_max = 10.0
	v.color = Color(1.0, 0.85, 0.65, 0.5)
	v.color_ramp = Cicli.dissolvenza()
	v.z_index = -2
	add_child(v)


func _dopo_nives() -> void:
	nives.limite_caduta = 50.0 * U
	hud_senza_aiuto.call_deferred()
	Partita.vita_persa.connect(_azzera_arena)
	Partita.fine_partita.connect(_azzera_arena)
	buio = Buio.new()
	buio.nives = nives
	buio.velo = BUIO_ASCOLTO
	add_child(buio)


func hud_senza_aiuto() -> void:
	hud.mostra_aiuto = false


func inizio() -> void:
	pass


func quota(_x: float) -> float:
	return -PAVIMENTO * U


## Fase 2: la sala si fa buia (o torna la luce).
func fai_buio(si: bool) -> void:
	buio.zone.clear()
	if si:
		buio.zone.append(Rect2(660 * U, -60 * U, 90 * U, 60 * U))


## Fase 2: l'ombra guida mostra come far suonare un cristallo, finché Nives non inganna la talpa.
func mostra_guida() -> void:
	if is_instance_valid(_guida):
		return
	_guida = OmbraGuida.new()
	_guida.mossa = "suona"
	_guida.position = u(CRISTALLI[1] - 3.2, PAVIMENTO)
	_guida.imparata = func(): return not is_instance_valid(boss) or boss.fase != 2 or boss.ingannata > 0
	add_child(_guida)


## Fase 3: una testata contro la parete incrina il muro. Si apre la prima lama ancora chiusa.
func incrina() -> void:
	for l in lame:
		if not l.accesa:
			l.accendi()
			return


func spegni_lame() -> void:
	for l in lame:
		l.accesa = false


# --- Scontro -----------------------------------------------------------------------

func _inizia_boss() -> void:
	combattimento = true
	_cancello = _rett(ARENA_X0 - 1.0, PAVIMENTO, ARENA_X0, VOLTA + 0.5, "terra")
	var y := _cancello.position.y
	_cancello.position.y -= 7.0 * U
	create_tween().tween_property(_cancello, "position:y", y, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Suoni.suona("schianto", -4.0)
	camera.limit_left = int((ARENA_X0 - 1.0) * U)
	boss = Talpa.new()
	boss.livello = self
	boss.fase = fase_boss
	boss.x_sinistra = ARENA_X0 * U
	boss.x_destra = ARENA_X1 * U
	boss.position = u(CENTRO + 5.0, PAVIMENTO)
	add_child(boss)
	boss.sconfitto.connect(_su_boss_sconfitto)
	hud.boss = boss
	hud.avviso("La Talpa della Stella", 2.5)
	Suoni.musica("grotta_boss")


## Dopo una vita persa (o un continue) l'arena torna com'era: la talpa riprenderà dalla fase raggiunta.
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
	for c in cristalli:
		c.ripristina()
	spegni_lame()
	fai_buio(false)
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	camera.limit_left = int(limiti.position.x)
	Suoni.musica("")


## La talpa, scaraventata contro il muro di fondo, lo sfonda: entra il giorno.
func apri_muro() -> void:
	muro_aperto = true
	sfondo.apri_muro()
	spegni_lame()
	Effetti.lampo_schermo(self)
	Effetti.scuoti(1.0)
	Suoni.suona("schianto")
	Suoni.suona("sgretola", -2.0)
	for i in 12:
		Grafica.effetto(self, "sasso_rotto", u(CENTRO + randf_range(-5.0, 5.0), PAVIMENTO), true, randf_range(0.7, 1.2))
		Effetti.polvere(self, u(CENTRO + randf_range(-5.0, 5.0), PAVIMENTO + randf_range(0.0, 7.0)))


func _su_boss_sconfitto() -> void:
	vinto = true
	hud.boss = null
	hud.avviso("Il muro è aperto: oltre c'è il deserto di vetro", 3.0)


# --- Andamento -------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var x := nives.global_position.x / U
	if not combattimento and not vinto:
		Suoni.musica("")
	if is_instance_valid(boss) or vinto:
		var altro: float = boss.global_position.x if is_instance_valid(boss) else nives.global_position.x
		var meta := clampf((nives.global_position.x + altro) * 0.5, nives.global_position.x - 230.0, nives.global_position.x + 230.0)
		_x_camera = lerpf(_x_camera, meta, clampf(delta * 3.0, 0.0, 1.0))
		camera.global_position.x = _x_camera
	else:
		_x_camera = camera.global_position.x
	_riarmo -= delta
	if _riarmo <= 0.0 and not combattimento and not vinto and x > ARENA_X0 + 1.5 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_boss()
	if vinto and not uscita and absf(x - CENTRO) < 1.4 and nives.is_on_floor():
		_esce()


## Nives sale verso la breccia e la luce la inghiotte.
func _esce() -> void:
	uscita = true
	nives.set_physics_process(false)
	nives.velocity = Vector2.ZERO
	var tw := create_tween()
	tw.tween_property(nives, "position:y", nives.position.y - 26.0, 1.2)
	tw.parallel().tween_property(nives, "scale", Vector2(0.7, 0.7), 1.2)
	tw.parallel().tween_property(nives, "modulate", Color(2.0, 1.7, 1.3, 0.0), 1.2)
	await tw.finished
	hud.avviso("Nives esce nel deserto di vetro", 2.0)
	await get_tree().create_timer(1.0).timeout
	Partita.vinci()


## Cristallo che suona se colpito (o se lo raggiunge l'Eco: gruppo "risonante"). Ferma i colpi solo
## mentre la talpa ascolta; nel resto dello scontro gli spari ci passano davanti.
class Cristallo extends Area2D:
	const DURATA := 2.6  # per quanto suona
	const RICRESCE := 9.0

	var livello: Node
	var attivo := false  # le mine lo guardano prima di esplodere al contatto
	var suona := 0.0
	var rotto := 0.0
	var _vista: AnimatedSprite2D
	var _t := 0.0

	func _ready() -> void:
		add_to_group("bersaglio")
		add_to_group("risonante")
		add_to_group("luce")
		collision_mask = 0
		collision_layer = 0
		z_index = -2
		var f := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(26, 60)
		f.shape = r
		f.position.y = -30
		add_child(f)
		_vista = Grafica.sprite("cristallo")
		add_child(_vista)

	func intero() -> bool:
		return rotto <= 0.0

	func colpisci(_danno: int) -> void:
		if collision_layer != 0:
			risuona()

	func urto(_danno: int) -> void:
		risuona()

	func risuona() -> void:
		if not intero() or not is_instance_valid(livello.boss) or not livello.boss.in_ascolto():
			return
		if suona <= 0.0:
			Suoni.suona("cristallo", -2.0)
			_onda()
			Rumori.fai(global_position)
		suona = DURATA

	func _onda() -> void:
		_t = 0.0
		var s: AnimatedSprite2D = Grafica.effetto(livello, "onda_suono", global_position + Vector2(0, -40), false, 1.2)
		s.add_to_group("boss_pezzo")

	func spezza() -> void:
		suona = 0.0
		rotto = RICRESCE
		Grafica.effetto(livello, "cristallo_rotto", global_position)
		Suoni.suona("geode")

	func ripristina() -> void:
		suona = 0.0
		rotto = 0.0

	func _physics_process(delta: float) -> void:
		var ascolta: bool = is_instance_valid(livello.boss) and livello.boss.in_ascolto()
		collision_layer = 4 if ascolta and intero() else 0
		if suona > 0.0:
			suona -= delta
			_t += delta
			if _t > 0.55:
				_onda()
		if rotto > 0.0:
			rotto -= delta
			if rotto <= 0.0:
				Suoni.suona("prisma", -8.0)
		_vista.frame = 3 if not intero() else (0 if suona <= 0.0 else (2 if fmod(_t, 0.28) < 0.14 else 1))
		# fuori dalla fase in cui servono restano spenti
		_vista.modulate = Color.WHITE if ascolta or not intero() else Color(0.62, 0.58, 0.7)
		set_meta("raggio", 110.0 if suona > 0.0 else 44.0)
		set_meta("intensita", 1.0 if suona > 0.0 else (0.6 if intero() else 0.25))


## Lama di luce che entra da una crepa del muro e taglia la sala fino al pavimento.
## Accesa abbaglia la talpa che ci passa; poi la polvere la copre e si spegne.
class Lama extends Node2D:
	var origine := Vector2.ZERO  # la crepa, rispetto al punto a terra
	var accesa := false
	var _forza := 0.0
	var _t := 0.0

	func _ready() -> void:
		z_index = 1
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m

	func accendi() -> void:
		accesa = true
		Suoni.suona("abbaglio", -8.0)

	func _process(delta: float) -> void:
		_t += delta
		_forza = move_toward(_forza, 1.0 if accesa else 0.0, delta * 2.5)
		visible = _forza > 0.0
		queue_redraw()

	func _draw() -> void:
		var a := _forza * (0.85 + 0.15 * sin(_t * 2.3))
		var caldo := Color(1.0, 0.8, 0.5)
		for k in [[30.0, 0.16], [17.0, 0.24]]:
			var w: float = k[0]
			var c := Color(caldo, float(k[1]) * a)
			draw_polygon(PackedVector2Array([origine + Vector2(-5, 0), origine + Vector2(5, 0), Vector2(w, 0), Vector2(-w, 0)]),
				PackedColorArray([Color(c, minf(c.a * 2.4, 1.0)), Color(c, minf(c.a * 2.4, 1.0)), c, c]))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.18))
		draw_circle(Vector2.ZERO, 36.0, Color(caldo, 0.45 * a))
		draw_set_transform(Vector2.ZERO)
