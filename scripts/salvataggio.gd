extends Area2D
## Punto di salvataggio: una piccola lanterna su un palo. Passandoci si accende.

var acceso := false
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var f := CollisionShape2D.new()
	var b := RectangleShape2D.new()
	b.size = Vector2(40, 80)
	f.shape = b
	f.position.y = -40
	add_child(f)
	body_entered.connect(_su_corpo)
	add_to_group("luce")
	set_meta("raggio", 30.0)
	set_meta("intensita", 0.6)


func _process(delta: float) -> void:
	_t += delta
	if acceso:
		queue_redraw()


func _draw() -> void:
	var legno := Color(0.36, 0.24, 0.16)
	var bordo := Color(0.18, 0.1, 0.08)
	draw_rect(Rect2(-2, -44, 4, 44), bordo)
	draw_rect(Rect2(-1, -44, 2, 44), legno)
	draw_rect(Rect2(-6, -48, 12, 3), bordo)
	draw_rect(Rect2(-5, -58, 10, 11), bordo)
	var vetro := Color(1.0, 0.75, 0.3) if acceso else Color(0.4, 0.36, 0.38)
	draw_rect(Rect2(-4, -57, 8, 9), vetro)
	draw_rect(Rect2(-6, -61, 12, 3), bordo)
	if acceso:
		var f := 0.85 + 0.15 * sin(_t * 9.0)
		draw_circle(Vector2(0, -52), 16 * f, Color(1.0, 0.7, 0.3, 0.18))
		draw_circle(Vector2(0, -52), 9 * f, Color(1.0, 0.8, 0.4, 0.25))


func _su_corpo(corpo: Node) -> void:
	if corpo.is_in_group("giocatrice"):
		corpo.punto_ripartenza = global_position + Vector2(0, -2)
		if not acceso:
			acceso = true
			set_meta("raggio", 70.0)
			set_meta("intensita", 1.0)
			Partita.cura(Partita.ENERGIA_MAX)
			Suoni.suona("lanterna")
			Effetti.testo(get_parent(), global_position + Vector2(0, -70), "Lanterna accesa", Color(1.0, 0.85, 0.5))
			queue_redraw()
