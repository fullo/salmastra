extends Area2D
## Scheggia della Rosa di schegge: vola dritta, si ferma sui muri, danneggia i bersagli.

const U := 29.0
var direzione := Vector2.RIGHT
var velocita := 26.0 * U
var durata := 0.7
var arma := "rosa"  # anche le schegge della Calamita sono fatte così


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 4
	var f := CollisionShape2D.new()
	var s := CircleShape2D.new()
	s.radius = 4.0
	f.shape = s
	add_child(f)
	rotation = direzione.angle()
	area_entered.connect(_su_area)
	add_child(presa_bassa(self, direzione, _su_area))
	body_entered.connect(func(b):
		if b.has_method("incrina"):
			b.incrina(1)
		_fine())


## Il fucile sta più in alto del petto: i colpi orizzontali prendono anche i nemici bassi, fino a
## 12 pixel sotto la loro traiettoria. Vale solo per i bersagli, non per il terreno.
static func presa_bassa(colpo: Node2D, dir: Vector2, su_area: Callable) -> Area2D:
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = 4 if absf(dir.y) < 0.45 else 0
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(8, 12)
	f.shape = r
	f.position = Vector2(0, 6)
	a.add_child(f)
	a.rotation = -colpo.rotation
	a.area_entered.connect(su_area)
	return a


func _draw() -> void:
	draw_line(Vector2(-12, 0), Vector2(5, 0), Color(1.0, 0.55, 0.15), 4.0)
	draw_line(Vector2(-8, 0), Vector2(6, 0), Color(1.0, 0.95, 0.7), 2.0)


func _su_area(a: Area2D) -> void:
	if is_queued_for_deletion():
		return
	if a.has_method("colpisci"):
		DatiArmi.colpisci(a, 1, arma)
		_fine()


func _fine() -> void:
	Effetti.scintille(get_parent(), global_position, Color(1.0, 0.75, 0.3))
	queue_free()


func _physics_process(delta: float) -> void:
	global_position += direzione * velocita * delta
	durata -= delta
	if durata <= 0.0:
		queue_free()
