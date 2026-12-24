extends Node2D
## Il piccolo quadro della schermata "Nives è caduta": lei a terra accanto all'ultima lanterna accesa,
## e sotto le vite che restano. Lo mostra gioco.gd.

const INGRANDIMENTO := 2.0
var _t := 0.0
var _nives: Texture2D
var _cella := Vector2.ZERO


func _ready() -> void:
	_nives = load("res://assets/nives/caduta.png")
	_cella = Vector2(_nives.get_width() / 6.0, _nives.get_height())


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * INGRANDIMENTO)
	var f := 0.85 + 0.15 * sin(_t * 9.0)
	for i in 3:
		draw_circle(Vector2(44, -34), (22.0 + 16.0 * i) * f, Color(1.0, 0.65, 0.3, 0.07))
	draw_rect(Rect2(-90, 0, 180, 1), Color(0.95, 0.6, 0.35, 0.5))
	draw_texture_rect_region(_nives, Rect2(Vector2(-_cella.x * 0.5 - 16, -_cella.y), _cella), Rect2(Vector2(_cella.x * 5.0, 0), _cella))
	Scenario.disegna(self, "lanterna", 2 + int(_t * 6.0) % 2, Vector2(38, 1))
	# le vite che restano, come nella barra in alto
	var n := mini(Partita.vite, 9)
	for i in n:
		var x := -n * 5.5 + i * 11.0
		draw_colored_polygon(PackedVector2Array([Vector2(x + 1, 11), Vector2(x + 9, 11), Vector2(x + 8, 16), Vector2(x + 5, 19), Vector2(x + 2, 16)]), Color(1.0, 0.78, 0.35))
		draw_rect(Rect2(x + 2, 12, 2, 3), Color(1.0, 0.95, 0.7))
