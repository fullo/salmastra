extends CharacterBody2D
## Colpo della Valanga (arma del bioma B): una palla pesante di sale e pietra. Parte nella direzione
## di mira, cade a terra e rotola; in discesa accelera, in salita rallenta. Passa attraverso i nemici
## travolgendoli (colpisce ognuno al massimo una volta ogni QUANTO_RICOLPO secondi).

const U := 29.0
const GRAVITA := 34.0 * U
const QUANTO_RICOLPO := 0.3
const DURATA := [1.77, 2.25, 2.82]  # secondi, per livello: in piano sono 15, 18 e 21 unità (valori di Francesco)
var direzione := Vector2.RIGHT
var livello := 1
var durata := 0.0
var _area: Area2D
var _giro := 0.0
var _colpiti := {}  # bersaglio -> secondi prima di poterlo colpire di nuovo
var _rimbalzi_muro := 2
var raggio := 6.0
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group("colpo_valanga")
	raggio = 5.0 + livello * 1.5
	durata = DURATA[livello - 1]
	collision_layer = 0
	collision_mask = 1
	floor_stop_on_slope = false
	floor_constant_speed = false
	floor_snap_length = 6.0
	floor_max_angle = deg_to_rad(50.0)
	# la palla disegnata da Francesco (tavola degli oggetti della montagna), girata mentre rotola
	if ResourceLoader.exists("res://assets/b_1_montagna/oggetti/valanga_1.png"):
		_sprite = Sprite2D.new()
		_sprite.texture = load("res://assets/b_1_montagna/oggetti/valanga_1.png")
		_sprite.scale = Vector2.ONE * (2.4 * raggio / float(_sprite.texture.get_width()))
		add_child(_sprite)
	var f := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = raggio
	f.shape = c
	add_child(f)
	_area = Area2D.new()
	_area.collision_layer = 0
	_area.collision_mask = 4 | 16  # 16: i vasi, che tocca solo lei (vaso.gd)
	var f2 := CollisionShape2D.new()
	var c2 := CircleShape2D.new()
	c2.radius = raggio + 3.0
	f2.shape = c2
	_area.add_child(f2)
	add_child(_area)
	# lancio corto e pesante: se si mira in orizzontale la palla parte un po' verso l'alto
	var d := direzione.normalized()
	if absf(d.y) < 0.3:
		d = (d + Vector2(0, -0.25)).normalized()
	velocity = d * 10.0 * U


func _physics_process(delta: float) -> void:
	durata -= delta
	velocity.y += GRAVITA * delta
	if is_on_floor():
		var n := get_floor_normal()
		# lungo il pendio la gravità spinge verso valle (n.x > 0 se il pendio scende a destra)
		velocity.x += n.x * GRAVITA * 0.9 * delta
		# attrito di rotolamento: senza pendio la palla rallenta piano
		velocity.x = move_toward(velocity.x, 0.0, 2.0 * U * delta)
		if absf(velocity.x) < 3.0 * U and absf(n.x) < 0.05:
			velocity.x = signf(velocity.x if velocity.x != 0.0 else direzione.x) * 3.0 * U
	var vx := velocity.x
	move_and_slide()
	if is_on_wall() and absf(vx) > 1.0:
		var muro := get_last_slide_collision()
		if muro and muro.get_collider() and muro.get_collider().has_method("incrina"):
			muro.get_collider().incrina(livello + 2)
		_rimbalzi_muro -= 1
		velocity.x = -vx * 0.5
		Effetti.scintille(get_parent(), global_position, Color(0.85, 0.8, 0.9))
		if _rimbalzi_muro < 0:
			_fine()
			return
	_giro += velocity.x * delta / raggio
	for b in _colpiti.keys():
		_colpiti[b] -= delta
		if _colpiti[b] <= 0.0 or not is_instance_valid(b):
			_colpiti.erase(b)
	for a in _area.get_overlapping_areas():
		if a.has_method("colpisci") and not _colpiti.has(a):
			DatiArmi.colpisci(a, livello + 1, "valanga")
			_colpiti[a] = QUANTO_RICOLPO
	if durata <= 0.0 or global_position.y > 4000.0:
		_fine()
	queue_redraw()


func _fine() -> void:
	Effetti.scintille(get_parent(), global_position, Color(0.9, 0.85, 0.95))
	queue_free()


func _draw() -> void:
	if _sprite:
		_sprite.rotation = _giro
		return
	var r := raggio
	draw_circle(Vector2.ZERO, r + 1.5, Color(0.2, 0.15, 0.22))
	draw_circle(Vector2.ZERO, r, Color(0.66, 0.62, 0.72))
	draw_circle(Vector2(-r * 0.3, -r * 0.3), r * 0.45, Color(0.92, 0.9, 0.95))
	var dir := Vector2(cos(_giro), sin(_giro))
	draw_line(dir * r * 0.9, -dir * r * 0.9, Color(0.62, 0.42, 0.9), 2.0)
	draw_line(dir.orthogonal() * r * 0.6, -dir.orthogonal() * r * 0.6, Color(0.35, 0.3, 0.42), 1.0)
