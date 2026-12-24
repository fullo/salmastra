extends CharacterBody2D
## Disco rimbalzante: rimbalza su pareti e soffitti, utile negli angoli e nei cunicoli. A ogni livello va più lontano e
## fa il doppio dei rimbalzi (valori di Francesco).

const U := 29.0
const VELOCITA := 17.0  # unità al secondo
const GITTATA := [17.0, 23.0, 27.0]  # unità, per livello
const RIMBALZI := [2, 4, 8]
var direzione := Vector2.RIGHT
var livello := 1
var durata := 0.0
var rimbalzi := 0
var _respinto := 0.0  # secondi prima di poter toccare di nuovo un guscio
var _area: Area2D
var _t := 0.0


func _ready() -> void:
	durata = GITTATA[livello - 1] / VELOCITA
	rimbalzi = RIMBALZI[livello - 1]
	collision_layer = 0
	collision_mask = 1
	var f := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 4.0
	f.shape = c
	add_child(f)
	_area = Area2D.new()
	_area.collision_layer = 0
	_area.collision_mask = 4
	var f2 := CollisionShape2D.new()
	var c2 := CircleShape2D.new()
	c2.radius = 6.0 + livello
	f2.shape = c2
	_area.add_child(f2)
	add_child(_area)
	_area.area_entered.connect(_su_area)
	add_child(preload("res://scripts/proiettile.gd").presa_bassa(self, direzione, _su_area))
	velocity = direzione * VELOCITA * U


func _physics_process(delta: float) -> void:
	_t += delta
	durata -= delta
	_respinto -= delta
	var urto := move_and_collide(velocity * delta)
	if urto:
		if urto.get_collider().has_method("incrina"):
			urto.get_collider().incrina(livello + 1)
		velocity = velocity.bounce(urto.get_normal())
		rimbalzi -= 1
		Effetti.scintille(get_parent(), global_position, Color(1.0, 0.8, 0.45))
	if durata <= 0.0 or rimbalzi < 0:
		queue_free()
	queue_redraw()


func _su_area(a: Area2D) -> void:
	if is_queued_for_deletion() or _respinto > 0.0 or not a.has_method("colpisci"):
		return
	if DatiArmi.colpisci(a, livello + 1, "dischi"):
		queue_free()
		return
	# scudi e gusci lo rimandano indietro, un po' verso l'alto
	_respinto = 0.15
	rimbalzi -= 1
	var via := Vector2(signf(global_position.x - a.global_position.x), -0.35).normalized()
	velocity = via * velocity.length()
	Effetti.scintille(get_parent(), global_position, Color(1.0, 0.8, 0.45))


func _draw() -> void:
	var r := 5.0 + livello
	draw_circle(Vector2.ZERO, r + 1.5, Color(0.28, 0.12, 0.1))
	draw_circle(Vector2.ZERO, r, Color(0.93, 0.6, 0.24))
	var a := _t * 30.0
	draw_line(Vector2(cos(a), sin(a)) * r, -Vector2(cos(a), sin(a)) * r, Color(1.0, 0.95, 0.75), 2.0)
