extends Area2D
## Nemico di prova: una creatura con il guscio di sale a punte e il nucleo di cristallo viola.
## Si abbatte sparando, rotolandoci contro o con mine e colpo a terra; ricompare dopo 3 secondi.
## Toccarla in piedi fa male.

const U := 29.0
var sospeso := false
var vita_max := 4
var vita := 4
var attivo := true
var _lampo := 0.0
var _origine := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	add_to_group("bersaglio")
	collision_layer = 4
	collision_mask = 2
	var f := CollisionShape2D.new()
	var b := RectangleShape2D.new()
	b.size = Vector2(30, 26)
	f.shape = b
	f.position.y = -13
	add_child(f)
	body_entered.connect(_su_corpo)
	_origine = position
	_t = randf() * 6.0


func _physics_process(delta: float) -> void:
	_t += delta
	if sospeso and attivo:
		position.y = _origine.y + sin(_t * 2.0) * 7.0
	if _lampo > 0.0:
		_lampo -= delta
	queue_redraw()
	if attivo:
		for b in get_overlapping_bodies():
			_su_corpo(b)


func _draw() -> void:
	var bianco := Color(0.93, 0.92, 0.88) if _lampo <= 0.0 else Color(1, 1, 1)
	var ombra := Color(0.62, 0.62, 0.7)
	var bordo := Color(0.2, 0.12, 0.12)
	var viola := Color(0.62, 0.3, 0.9)
	var y0 := -13.0
	if sospeso:  # ali di cristallo
		var batti := sin(_t * 14.0) * 4.0
		draw_colored_polygon(PackedVector2Array([Vector2(-6, y0 - 4), Vector2(-24, y0 - 12 + batti), Vector2(-14, y0 + 2)]), Color(0.75, 0.55, 1.0, 0.85))
		draw_colored_polygon(PackedVector2Array([Vector2(6, y0 - 4), Vector2(24, y0 - 12 + batti), Vector2(14, y0 + 2)]), Color(0.75, 0.55, 1.0, 0.85))
	else:  # zampe
		for i in 3:
			var x := -9.0 + i * 9.0
			var passo := sin(_t * 8.0 + i) * 2.0
			draw_line(Vector2(x, y0 + 6), Vector2(x - 5 + passo, 0), bordo, 2.0)
			draw_line(Vector2(x, y0 + 6), Vector2(x + 5 - passo, 0), bordo, 2.0)
	# guscio a punte
	var punte := PackedVector2Array()
	for i in 13:
		var a := PI + i * PI / 12.0
		var r := 15.0 if i % 2 == 0 else 10.0
		punte.append(Vector2(cos(a) * r, y0 + 2 + sin(a) * r * 0.9))
	punte.append(Vector2(13, y0 + 6))
	punte.append(Vector2(-13, y0 + 6))
	draw_colored_polygon(punte, bordo)
	var dentro := PackedVector2Array()
	for p in punte:
		dentro.append(p * 0.86 + Vector2(0, y0 * 0.14))
	draw_colored_polygon(dentro, bianco)
	draw_rect(Rect2(-11, y0 + 1, 22, 4), ombra)
	# occhi e nucleo
	draw_circle(Vector2(-5, y0 + 2), 3.5, bordo)
	draw_circle(Vector2(5, y0 + 2), 3.5, bordo)
	draw_circle(Vector2(-5, y0 + 2), 2.5, viola)
	draw_circle(Vector2(5, y0 + 2), 2.5, viola)
	draw_circle(Vector2(-4, y0 + 1), 1.0, Color(1, 0.85, 1))
	draw_circle(Vector2(6, y0 + 1), 1.0, Color(1, 0.85, 1))


func _su_corpo(corpo: Node) -> void:
	if attivo and corpo.has_method("tocca_nemico"):
		corpo.tocca_nemico(self)


func colpisci(danno: int) -> void:
	if not attivo:
		return
	vita -= danno
	_lampo = 0.08
	if vita <= 0:
		_abbatti()


func _abbatti() -> void:
	attivo = false
	Effetti.esplosione(get_parent(), global_position + Vector2(0, -12), Color(0.7, 0.4, 1.0), 0.8)
	visible = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	var nives := get_tree().get_first_node_in_group("giocatrice")
	if nives:
		nives.bersagli_abbattuti += 1
	await get_tree().create_timer(3.0).timeout
	vita = vita_max
	attivo = true
	visible = true
	monitoring = true
	monitorable = true
