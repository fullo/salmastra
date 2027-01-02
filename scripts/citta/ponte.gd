extends AnimatableBody2D
## Ponte di pietra che sale e scende (bioma E), largo 184 pixel (6,3 unità). L'origine è al centro del piano su
## cui si cammina. `muovi(k)` lo porta da `giu` a `su`: di solito lo collega una ruota a sfera.

const U := 29.0
const LARGO := 184.0
var giu := Vector2.ZERO  # in pixel del livello
var su := Vector2.ZERO
var _k := 0.0
var _meta := 0.0


func _ready() -> void:
	sync_to_physics = false
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(LARGO, 20)
	f.shape = r
	f.position.y = 10
	add_child(f)
	var s := Sprite2D.new()
	s.texture = load("res://assets/e_1_citta/oggetti/ponte.png")
	s.position.y = s.texture.get_height() * 0.5 - 2
	s.z_index = -1
	add_child(s)
	position = giu


func muovi(k: float) -> void:
	_meta = k


func _physics_process(delta: float) -> void:
	if is_equal_approx(_k, _meta):
		return
	_k = move_toward(_k, _meta, delta * 1.5)
	position = giu.lerp(su, _k)
