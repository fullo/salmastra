extends Area2D
## Scheggia della Rosa di schegge: vola dritta, si ferma sui muri, danneggia i bersagli.

const U := 29.0
var direzione := Vector2.RIGHT
var velocita := 26.0 * U
var durata := 0.7


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 4
	var f := CollisionShape2D.new()
	var s := CircleShape2D.new()
	s.radius = 4.0
	f.shape = s
	add_child(f)
	rotation = direzione.angle()
	body_entered.connect(func(b):
		if b.has_method("incrina"):
			b.incrina(1)
		_fine())
	area_entered.connect(_su_area)


func _draw() -> void:
	draw_line(Vector2(-12, 0), Vector2(5, 0), Color(1.0, 0.55, 0.15), 4.0)
	draw_line(Vector2(-8, 0), Vector2(6, 0), Color(1.0, 0.95, 0.7), 2.0)


func _su_area(a: Area2D) -> void:
	if a.has_method("colpisci"):
		a.colpisci(1)
		_fine()


func _fine() -> void:
	Effetti.scintille(get_parent(), global_position, Color(1.0, 0.75, 0.3))
	queue_free()


func _physics_process(delta: float) -> void:
	global_position += direzione * velocita * delta
	durata -= delta
	if durata <= 0.0:
		queue_free()
