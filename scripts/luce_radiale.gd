class_name LuceRadiale
extends Sprite2D
## Chiarore caldo che trema, da posare sopra un quadro dipinto: lanterne del titolo e della scena d'apertura.

var forza := 0.4
var _t := randf() * 10.0


static func crea(dove: Vector2, raggio: float, quanta: float, colore := Color(1.0, 0.6, 0.25)) -> LuceRadiale:
	var l := LuceRadiale.new()
	var g := Gradient.new()
	g.set_color(0, colore)
	g.set_color(1, Color(colore, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = int(raggio * 2.0)
	t.height = int(raggio * 2.0)
	l.texture = t
	l.position = dove
	l.forza = quanta
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	l.material = m
	return l


func _process(delta: float) -> void:
	_t += delta
	modulate.a = forza * (0.82 + 0.1 * sin(_t * 7.0) + 0.08 * sin(_t * 17.3))
