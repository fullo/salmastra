extends Node2D
## La schermata "Nives è caduta": lei di spalle, seduta a terra accanto alla lanterna, davanti al paesaggio del bioma in
## cui è caduta, di notte. Figura e paesaggi sono quelli della scena finale. La mostra gioco.gd.

const PAESAGGI := {"b": "montagna_prima", "c": "grotta_prima", "d": "deserto_prima", "e": "citta_prima"}
const NOTTE := Color(0.3, 0.24, 0.36)
const TERRA := 318.0
const X_NIVES := 292.0
const X_LANTERNA := 384.0
const SEDUTA := [2, 3, 4, 5, 4, 3]  # il mantello si muove piano
var _t := 0.0
var _paesaggio: Texture2D
var _nives: Texture2D = preload("res://assets/e_finale/figure/spalle_seduta.png")
var _lanterna: Texture2D = preload("res://assets/nives/lanterna_grande.png")
var _luce := GradientTexture2D.new()


func _ready() -> void:
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.62, 0.28, 0.5))
	g.set_color(1, Color(1.0, 0.5, 0.2, 0.0))
	_luce.gradient = g
	_luce.fill = GradientTexture2D.FILL_RADIAL
	_luce.fill_from = Vector2(0.5, 0.5)
	_luce.fill_to = Vector2(1.0, 0.5)
	_luce.width = 256
	_luce.height = 256


func mostra(livello: String) -> void:
	var scena := livello.get_file()
	var bioma := scena.trim_prefix("stage_boss_").left(1) if scena.begins_with("stage_boss_") else scena.left(1)
	_paesaggio = load("res://assets/e_finale/quadri/%s.png" % PAESAGGI.get(bioma, "salina_asciutta"))
	_t = 0.0
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta
		queue_redraw()


func _draw() -> void:
	if _paesaggio == null:
		return
	draw_texture(_paesaggio, Vector2((640 - _paesaggio.get_width()) * 0.5, 360 - _paesaggio.get_height()).round(), NOTTE)
	_sfuma(0.0, 130.0, 0.6)
	_sfuma(360.0, 316.0, 0.85)
	var lan := Vector2(_lanterna.get_width() / 2.0, _lanterna.get_height())
	var raggio := 150.0 + 5.0 * sin(_t * 7.0) + 3.0 * sin(_t * 17.0)
	draw_texture_rect(_luce, Rect2(Vector2(X_LANTERNA, TERRA - lan.y * 0.6) - Vector2.ONE * raggio, Vector2.ONE * raggio * 2.0), false)
	for x in [X_NIVES, X_LANTERNA]:
		draw_set_transform(Vector2(x, TERRA - 2), 0.0, Vector2(1.0, 0.16))
		draw_circle(Vector2.ZERO, 46.0 if x == X_NIVES else 20.0, Color(0.08, 0.03, 0.09, 0.45))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(_lanterna, Rect2((Vector2(X_LANTERNA, TERRA) - Vector2(lan.x * 0.5, lan.y)).round(), lan), Rect2(Vector2(lan.x * (int(_t * 6.0) % 2), 0), lan))
	var n := Vector2(_nives.get_width() / 6.0, _nives.get_height())
	draw_texture_rect_region(_nives, Rect2((Vector2(X_NIVES, TERRA + 2) - Vector2(n.x * 0.5, n.y)).round(), n), Rect2(Vector2(n.x * SEDUTA[int(_t * 4.0) % SEDUTA.size()], 0), n))


## Ombra che va dal bordo dello schermo verso l'interno, sotto le scritte.
func _sfuma(bordo: float, dentro: float, quanto: float) -> void:
	var scuro := Color(0.08, 0.03, 0.09, quanto)
	var niente := Color(scuro, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, bordo), Vector2(640, bordo), Vector2(640, dentro), Vector2(0, dentro)]), PackedColorArray([scuro, scuro, niente, niente]))
