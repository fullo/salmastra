extends CharacterBody2D
## Sfera di vetro calciata dallo stercorario: rotola, segue i pendii e la porta il vento (nei due versi: può
## tornare indietro). Ferisce Nives in piedi e travolge le altre creature; si spacca contro i muri, coi colpi
## o se Nives la investe a sfera.

const U := 29.0
const RAGGIO := 16.0

var padrone: Node2D
var _area: Zona
var _sprite: AnimatedSprite2D
var _t := 0.0
var _rotta := false


class Zona extends Area2D:
	var sfera: Node2D
	var attivo := true
	var danno_contatto := 12.0
	var vita := 5

	func colpisci(d: int) -> void:
		vita -= d
		Suoni.suona("parata", -12.0, 1.7)
		if vita <= 0:
			sfera.rompi()

	func urto(_d: int) -> void:
		sfera.rompi()


func _ready() -> void:
	add_to_group("sfera_vetro")
	collision_layer = 0
	collision_mask = 1
	floor_stop_on_slope = false
	floor_snap_length = 6.0
	floor_max_angle = deg_to_rad(50)
	var f := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = RAGGIO
	f.shape = c
	add_child(f)
	_area = Zona.new()
	_area.sfera = self
	_area.collision_layer = 4
	_area.collision_mask = 2 | 4
	_area.add_to_group("bersaglio")
	var f2 := CollisionShape2D.new()
	f2.shape = c
	_area.add_child(f2)
	add_child(_area)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = load("res://scripts/deserto/creatura_deserto.gd").fotogrammi("sfera")
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	_t += delta
	var r := get_tree().get_first_node_in_group("raffiche")
	var vento: float = r.vento_in(global_position) if r else 0.0
	velocity.x += vento * 0.9 * delta
	if is_on_floor():
		velocity.x += get_floor_normal().x * 26.0 * U * delta
		velocity.x = move_toward(velocity.x, 0.0, 1.2 * U * delta)
	velocity.x = clampf(velocity.x, -13.0 * U, 13.0 * U)
	velocity.y = minf(velocity.y + 34.0 * U * delta, 22.0 * U)
	var prima := velocity.x
	move_and_slide()
	_sprite.rotation += velocity.x * delta / RAGGIO
	if is_on_wall() and absf(get_wall_normal().x) > 0.75 and absf(prima) > 2.0 * U:
		rompi()
		return
	if _t > 9.0 or absf(velocity.x) < 0.6 * U and _t > 1.5:
		rompi()
		return
	for b in _area.get_overlapping_bodies():
		if b.has_method("tocca_nemico"):
			b.tocca_nemico(_area)
			if not b.raccolta:
				rompi()
			return
	for a in _area.get_overlapping_areas():
		if a.is_in_group("creatura") and (a != padrone or _t > 0.8):
			a.urto(6)
			rompi()
			return
	var n := get_tree().get_first_node_in_group("giocatrice") as Node2D
	if n and global_position.y > n.global_position.y + 25.0 * U:
		queue_free()


func rompi() -> void:
	if _rotta:
		return
	_rotta = true
	spacca(get_parent(), global_position)
	queue_free()


## Lo scoppio di una sfera: anche per quella che lo stercorario tiene ancora fra le zampe.
static func spacca(padre: Node, pos: Vector2) -> void:
	Suoni.suona("vetro_rotto", -5.0)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = load("res://scripts/deserto/creatura_deserto.gd").fotogrammi("sfera")
	s.position = pos
	s.z_index = 1
	padre.add_child(s)
	s.play("crepata")
	var t := s.create_tween()
	t.tween_interval(0.06)
	t.tween_callback(s.play.bind("rotta"))
	t.tween_property(s, "scale", Vector2(1.5, 1.5), 0.25)
	t.parallel().tween_property(s, "modulate:a", 0.0, 0.25)
	t.tween_callback(s.queue_free)
