extends LivelloBase
## Stage del boss del bioma B (la montagna): la bocca della grotta in cima alla vetta.
## Dopo i tre livelli della montagna Nives arriva in cima, dove il Gipeto delle Frane fa il nido
## sopra l'ingresso della grotta (tre fasi). Sconfitto il gipeto, la frana che chiude la grotta
## crolla e Nives entra: comincia il bioma della grotta.
## Coordinate in unità (U = 29 px), Y verso l'alto.
##
## L'arena ha un pavimento al centro e due pendii ai lati che salgono a due ripiani: i massi
## del gipeto rotolano giù dai pendii, e Nives può prendere la rincorsa a sfera. I colpi della
## Valanga (arma del bioma) spaccano i massi e, lanciati giù dal pendio, fanno inciampare il gipeto.

const Gipeto := preload("res://scripts/gipeto.gd")
const SfondoVetta := preload("res://scripts/sfondo_vetta.gd")

const ARENA_X0 := 700.0  # parete sinistra (dietro il cancello)
const ARENA_X1 := 728.0  # parete destra
const PAVIMENTO := 30.0  # quota del pavimento al centro
const RIPIANO := 33.0  # quota dei ripiani in cima ai pendii
const PENDIO_SX := Vector2(703.5, 707.0)  # da dove a dove scende il pendio di sinistra
const PENDIO_DX := Vector2(721.0, 724.5)
const CENTRO := 714.0  # la bocca della grotta
const NIDO := 35.1  # quota dei piedi del gipeto sul nido

var nome_livello := "La bocca della grotta"
var boss: Node2D
var fase_boss := 1  # fase raggiunta: dopo una vita persa il gipeto riprende da qui
var combattimento := false
var vinto := false
var grotta_aperta := false
var entrata := false
var nido: Node2D
var frana: Node2D
var _cancello: StaticBody2D
var _riarmo := 0.0  # dopo una vita persa il varco si riarma solo quando Nives è tornata alla lanterna


func _crea_sfondo() -> Node:
	return SfondoVetta.new()


func _costruisci() -> void:
	partenza = Vector2(684, RIPIANO)
	tratto_cartelli = 22.0
	# la telecamera tiene il pavimento ben sopra la barra del boss: i segnali a terra restano visibili
	limiti = Rect2(674 * U, -(PAVIMENTO - 2.2) * U - 360, (ARENA_X1 - 674) * U, 360)
	# il sentiero che arriva in cima e il ripiano di sinistra
	_rett(660, 18, 676, 60, "sale")
	_rett(676, 18, PENDIO_SX.x, RIPIANO, "sale")
	_salvataggio(Vector2(690, RIPIANO))
	_velo(ARENA_X0, RIPIANO)
	_cartello(686, "La bocca della grotta. Sopra l'ingresso, un nido enorme.")
	cartelli[-1][2] = (ARENA_X0 + 1.0) * U
	# pavimento, pendii e ripiano di destra
	_rett(PENDIO_SX.x, 18, PENDIO_DX.y, PAVIMENTO, "sale")
	_rampa(Vector2(PENDIO_SX.x, RIPIANO), Vector2(PENDIO_SX.y, PAVIMENTO), 6.0, "sale")
	_rampa(Vector2(PENDIO_DX.x, PAVIMENTO), Vector2(PENDIO_DX.y, RIPIANO), 6.0, "sale")
	_rett(PENDIO_DX.y, 18, ARENA_X1 + 12, RIPIANO, "sale")
	_rett(ARENA_X1, RIPIANO, ARENA_X1 + 12, 60, "sale")
	# la frana che chiude la grotta e il nido sopra l'ingresso (sul fondo, senza collisioni)
	frana = Frana.new()
	frana.position = u(CENTRO, PAVIMENTO)
	frana.z_index = -3
	add_child(frana)
	nido = Nido.new()
	nido.position = u(CENTRO, NIDO)
	nido.z_index = -3
	add_child(nido)


func _dopo_nives() -> void:
	nives.limite_caduta = 50.0 * U
	hud_senza_aiuto.call_deferred()
	Partita.vita_persa.connect(_azzera_arena)
	Partita.fine_partita.connect(_azzera_arena)


func hud_senza_aiuto() -> void:
	hud.mostra_aiuto = false


func inizio() -> void:
	pass


## Quota del terreno (pixel, Y in basso) nel punto x (pixel): ripiani, pendii e pavimento.
func quota(x: float) -> float:
	var xu := x / U
	var y := PAVIMENTO
	if xu <= PENDIO_SX.x or xu >= PENDIO_DX.y:
		y = RIPIANO
	elif xu < PENDIO_SX.y:
		y = lerpf(RIPIANO, PAVIMENTO, (xu - PENDIO_SX.x) / (PENDIO_SX.y - PENDIO_SX.x))
	elif xu > PENDIO_DX.x:
		y = lerpf(PAVIMENTO, RIPIANO, (xu - PENDIO_DX.x) / (PENDIO_DX.y - PENDIO_DX.x))
	return -y * U


## Si entra nell'arena: il cancello di roccia si chiude alle spalle e il gipeto si sveglia.
func _inizia_boss() -> void:
	combattimento = true
	_cancello = _rett(ARENA_X0 - 1.0, RIPIANO, ARENA_X0, RIPIANO + 14, "sale")
	var quota_cancello := _cancello.position.y
	_cancello.position.y += 14 * U
	create_tween().tween_property(_cancello, "position:y", quota_cancello, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Suoni.suona("schianto", -4.0)
	camera.limit_left = int(ARENA_X0 * U - U)
	camera.limit_right = int(ARENA_X1 * U)
	boss = Gipeto.new()
	boss.livello = self
	boss.fase = fase_boss
	boss.x_sinistra = ARENA_X0 * U
	boss.x_destra = ARENA_X1 * U
	boss.nido = u(CENTRO, NIDO)
	boss.position = u(CENTRO, NIDO) if fase_boss < 3 else u(CENTRO + 3.0, PAVIMENTO)
	add_child(boss)
	boss.sconfitto.connect(_su_boss_sconfitto)
	hud.boss = boss
	hud.avviso("Il Gipeto delle Frane", 2.5)
	Suoni.musica("montagna_boss")


## Dopo una vita persa (o un continue) durante lo scontro l'arena torna com'era:
## il gipeto sparisce e riprenderà dalla fase raggiunta.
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
	nives.vento = 0.0
	for g in ["proiettile_nemico", "boss_pezzo"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	Suoni.musica("")


## Fase 2: il gipeto spicca il volo e il nido si spacca e cade.
func crolla_nido() -> void:
	if nido.rotto:
		return
	nido.rotto = true
	Effetti.scuoti(0.6)
	Suoni.suona("sgretola", -2.0)
	for i in 10:
		Effetti.polvere(self, nido.global_position + Vector2(randf_range(-120, 120), randf_range(-10, 20)))


func _su_boss_sconfitto() -> void:
	vinto = true
	hud.boss = null
	nives.vento = 0.0
	await get_tree().create_timer(0.6).timeout
	# la frana davanti alla grotta crolla in tre scosse
	for i in 3:
		frana.crollo = i + 1
		Effetti.scuoti(0.8)
		Suoni.suona("schianto", -3.0)
		for k in 6:
			Effetti.polvere(self, frana.global_position + Vector2(randf_range(-100, 100), randf_range(-140, 0)))
		await get_tree().create_timer(0.55).timeout
	grotta_aperta = true
	hud.avviso("La grotta è aperta", 3.0)


# --- Andamento -------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var x := nives.global_position.x / U
	if not combattimento and not vinto:
		Suoni.musica("")
	_riarmo -= delta
	if _riarmo <= 0.0 and not combattimento and not vinto and x > ARENA_X0 + 1.5 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_boss()
	# a grotta aperta Nives entra appena arriva davanti all'ingresso
	if grotta_aperta and not entrata and absf(x - CENTRO) < 1.4 and nives.is_on_floor():
		_entra()


func _entra() -> void:
	entrata = true
	nives.set_physics_process(false)
	nives.velocity = Vector2.ZERO
	var tw := create_tween()
	tw.tween_property(nives, "modulate", Color(0.2, 0.1, 0.25, 0.0), 1.0)
	await tw.finished
	hud.avviso("Nives entra nella grotta", 2.0)
	await get_tree().create_timer(1.0).timeout
	Partita.vinci()


## Il nido sopra l'ingresso: costole di nave, corde e rami secchi (provvisorio, disegnato dal codice).
class Nido extends Node2D:
	var rotto := false:
		set(v):
			rotto = v
			_t_rotto = 0.0
			if _vista:
				_vista.texture = load("res://assets/b_4_gipeto/arena/nido_rotto.png")
	var _t_rotto := 0.0
	var _vista: Sprite2D

	func _ready() -> void:
		if ResourceLoader.exists("res://assets/b_4_gipeto/arena/nido.png"):
			# il nido di Francesco: intero, poi spaccato che scivola giù e svanisce
			_vista = Sprite2D.new()
			_vista.texture = load("res://assets/b_4_gipeto/arena/nido_rotto.png" if rotto else "res://assets/b_4_gipeto/arena/nido.png")
			_vista.position.y = -_vista.texture.get_height() * 0.12
			add_child(_vista)

	func _process(delta: float) -> void:
		if rotto:
			_t_rotto += delta
			if _vista:
				var k := minf(_t_rotto, 1.2)
				_vista.position.y = -_vista.texture.get_height() * 0.12 + 150.0 * k * k
				_vista.modulate.a = clampf(1.6 - _t_rotto, 0.0, 1.0)
			else:
				queue_redraw()

	func _draw() -> void:
		if _vista:
			return
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var caduta := 0.0
		var a := 1.0
		if rotto:
			caduta = minf(_t_rotto, 1.2) * 180.0 * minf(_t_rotto, 1.2)
			a = clampf(1.6 - _t_rotto, 0.0, 1.0)
			if a <= 0.0:
				return
		for lato in [-1.0, 1.0]:
			var off := Vector2(lato * caduta * 0.25, caduta)
			var giro: float = lato * minf(_t_rotto, 1.2) * 0.5 if rotto else 0.0
			draw_set_transform(off, giro, Vector2.ONE)
			draw_colored_polygon(PackedVector2Array([Vector2(lato * 130, -6), Vector2(lato * 4, -14), Vector2(lato * 4, 6), Vector2(lato * 110, 6)]), Color(0.55, 0.42, 0.3, a))
			for i in 14:
				var x: float = lato * rng.randf_range(8, 128)
				var y := rng.randf_range(-22, 4)
				var l := rng.randf_range(20, 46)
				var ang := rng.randf_range(-0.5, 0.5)
				var col := Color(0.86, 0.82, 0.72, a) if i % 3 == 0 else Color(0.42, 0.3, 0.2, a)
				draw_line(Vector2(x, y), Vector2(x, y) + Vector2(l, 0).rotated(ang), col, 3.0 if i % 3 == 0 else 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## La frana di massi che chiude la bocca della grotta (provvisoria). crollo: 0 intera, 3 un mucchio ai lati.
class Frana extends Node2D:
	var crollo := 0:
		set(v):
			crollo = v
			queue_redraw()

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var file := "res://assets/b_4_gipeto/arena/frana_%d.png" % crollo
		if ResourceLoader.exists(file):
			var tex: Texture2D = load(file)
			var s := 0.72
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
			draw_texture(tex, Vector2(-tex.get_width() * 0.5, -tex.get_height() + 6))
			draw_set_transform(Vector2.ZERO)
			return
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var alt := 150.0 * (1.0 - crollo / 3.0) + 22.0
		for i in 26:
			var x := rng.randf_range(-96, 96)
			var y := -rng.randf_range(0, alt)
			if crollo >= 3 and absf(x) < 50:
				x = signf(x) * (50 + absf(x) * 0.5)
			var r := rng.randf_range(12, 24)
			draw_circle(Vector2(x, y - r * 0.5), r, Color(0.5, 0.33, 0.26))
			draw_circle(Vector2(x - r * 0.25, y - r * 0.75), r * 0.6, Color(0.62, 0.43, 0.32))
			draw_arc(Vector2(x, y - r * 0.5), r, PI * 1.1, PI * 1.6, 6, Color(0.92, 0.9, 0.85), 2.0)
