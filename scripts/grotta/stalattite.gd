extends Area2D
## Stalattite che cade. In agguato trema quando Nives le passa sotto (o quando la si colpisce), poi si stacca.
## Ferisce Nives e schiaccia le creature; lo schianto è un rumore. La usa anche l'Opilione delle Volte, con
## `subito` vero: allora un'ombra a terra segna dove cadrà.

const U := 29.0
const PREAVVISO := 0.6

@export var subito := false
@export var preavviso := PREAVVISO
@export var danno := 14.0
var attivo := false
var stato := "appesa"
var _t := 0.0
var _vy := 0.0
var _y0 := 0.0
var _suolo := 0.0  # distanza dal suolo, per l'ombra
var _sprite: Sprite2D
var _nives: Node2D


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("stalattite")
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	_y0 = position.y
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(16, 40)
	f.shape = r
	f.position.y = 22
	add_child(f)
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/c_1_grotta/oggetti/stalattite.png")
	_sprite.hframes = 4
	_sprite.offset.y = _sprite.texture.get_height() * 0.5 - 2
	add_child(_sprite)
	Partita.vita_persa.connect(_ricresci)
	if subito:
		_trema()


func colpisci(_danno: int) -> void:
	if stato == "appesa":
		_trema()


func urto(_danno: int) -> void:
	colpisci(0)


func _trema() -> void:
	stato = "trema"
	_t = 0.0
	_sprite.frame = 1
	Suoni.suona("sgretola", -14.0, 1.5)
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, 8), global_position + Vector2(0, 30 * U), 1)
	var r := get_world_2d().direct_space_state.intersect_ray(q)
	_suolo = r["position"].y - global_position.y if not r.is_empty() else 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	match stato:
		"appesa":
			if _nives == null or not is_instance_valid(_nives):
				_nives = get_tree().get_first_node_in_group("giocatrice")
				return
			var d := _nives.global_position - global_position
			# si stacca in tempo per chi corre: guarda un poco avanti
			if absf(d.x + _nives.velocity.x * 0.35) < 1.3 * U and d.y > 0.0 and d.y < 13.0 * U:
				_trema()
		"trema":
			_sprite.position.x = roundf(sin(_t * 60.0) * 1.5)
			queue_redraw()
			if _t >= preavviso:
				stato = "cade"
				_sprite.position.x = 0.0
				_sprite.frame = 2
				queue_redraw()
		"cade":
			_vy = minf(_vy + 34.0 * U * delta, 20.0 * U)
			position.y += _vy * delta
			for a in get_overlapping_areas():
				if a.is_in_group("creatura") and a.has_method("urto") and stato == "cade":
					a.urto(8)
			for b in get_overlapping_bodies():
				if b.is_in_group("giocatrice"):
					b.ferisci(danno, global_position)
				_schianto(b)
				return
			if position.y - _y0 > 40.0 * U:
				_sparisci()
		"rotta":
			modulate.a = clampf(1.6 - _t * 1.6, 0.0, 1.0)
			if _t > 1.0:
				_sparisci()


func _schianto(_contro: Node) -> void:
	stato = "rotta"
	_t = 0.0
	_sprite.frame = 3
	Rumori.fai(global_position)
	Suoni.suona("schianto", -12.0, 1.5)
	Effetti.scuoti(0.15)
	Effetti.scintille(get_parent(), global_position + Vector2(0, 36), Color(0.9, 0.87, 0.95))


func _sparisci() -> void:
	if subito:
		queue_free()
		return
	stato = "caduta"
	visible = false
	set_deferred("monitorable", false)


## Dopo una vita persa le trappole tornano al loro posto.
func _ricresci() -> void:
	if subito:
		queue_free()
		return
	stato = "appesa"
	position.y = _y0
	_vy = 0.0
	modulate.a = 1.0
	visible = true
	_sprite.frame = 0
	_sprite.position.x = 0.0
	set_deferred("monitorable", true)


func _draw() -> void:
	if stato == "trema" and _suolo > 0.0:
		var k := clampf(_t / preavviso, 0.0, 1.0)
		draw_set_transform(Vector2(0, _suolo - 2), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 8.0 + 12.0 * k, Color(0.55, 0.12, 0.3, 0.3 + 0.4 * k))
		draw_set_transform(Vector2.ZERO)
