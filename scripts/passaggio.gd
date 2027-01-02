extends Area2D
## Galleria che porta su un altro piano (o in una stanza nascosta): ci si entra rotolando.
## Lo schermo si oscura un istante e Nives ricompare all'altra imboccatura.

var destinazione := Vector2.ZERO  # in pixel
var solo_raccolta := true
var se_manca := ""  # se è il nome di un'arma, la galleria c'è solo finché Nives non la trova
var _in_corso := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	z_index = -1
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(24, 28)
	f.shape = r
	f.position.y = -14
	add_child(f)


func _draw() -> void:
	# imboccatura della galleria: un arco scuro nel terreno
	draw_rect(Rect2(-13, -30, 26, 30), Color(0.16, 0.08, 0.1))
	draw_circle(Vector2(0, -30), 13.0, Color(0.16, 0.08, 0.1))
	draw_rect(Rect2(-10, -28, 20, 28), Color(0.05, 0.02, 0.04))
	draw_circle(Vector2(0, -28), 10.0, Color(0.05, 0.02, 0.04))
	draw_rect(Rect2(-13, -2, 26, 2), Color(0.5, 0.4, 0.32))


func _physics_process(_delta: float) -> void:
	if se_manca != "":
		visible = not Partita.possiede(se_manca)
	if _in_corso or not visible:
		return
	for b in get_overlapping_bodies():
		if b.is_in_group("giocatrice") and (b.raccolta or not solo_raccolta):
			_attraversa(b)


func _attraversa(n: Node2D) -> void:
	_in_corso = true
	Suoni.suona("galleria")
	var strato := CanvasLayer.new()
	strato.layer = 7
	var r := ColorRect.new()
	r.size = Vector2(640, 360)
	r.color = Color(0.05, 0.02, 0.04, 0.0)
	strato.add_child(r)
	get_parent().add_child(strato)
	var tw := r.create_tween()
	tw.tween_property(r, "color:a", 1.0, 0.2)
	await tw.finished
	n.global_position = destinazione
	n.velocity = Vector2.ZERO
	n.velocita_rotola = 0.0
	var cam := get_viewport().get_camera_2d()
	if cam:
		cam.global_position = destinazione + Vector2(0, -46)
		cam.reset_smoothing()
	tw = r.create_tween()
	tw.tween_property(r, "color:a", 0.0, 0.3)
	tw.tween_callback(strato.queue_free)
	await get_tree().create_timer(0.8).timeout
	_in_corso = false
