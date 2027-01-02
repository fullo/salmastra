extends Node
## Sfondo provvisorio della vetta (stage del boss del bioma B), disegnato dal codice finché non
## arriva il fondale di Francesco: cielo al tramonto, cerchio di cime lontane col sale in cima,
## e la parete di roccia con la bocca della grotta, ferma nel mondo sopra il centro dell'arena.

const U := 29.0
const CENTRO := 714.0
const PAVIMENTO := 30.0

var camera: Camera2D
var _lontano: Node2D
var _cielo: CanvasLayer
var _monti: CanvasLayer
var _parete: Node2D


func _ready() -> void:
	_cielo = CanvasLayer.new()
	_cielo.layer = -10
	add_child(_cielo)
	var c := Cielo.new()
	_cielo.add_child(c)
	_monti = CanvasLayer.new()
	_monti.layer = -9
	add_child(_monti)
	_lontano = Cime.new()
	_monti.add_child(_lontano)
	_parete = Parete.new()
	_parete.position = Vector2(CENTRO * U, -PAVIMENTO * U)
	_parete.z_index = -8
	add_child(_parete)
	var tex := "res://assets/b_4_gipeto/fondale.png"
	if ResourceLoader.exists(tex):
		# il fondale di Francesco prende il posto delle cime e della parete: fermo nel mondo,
		# con la bocca della grotta sul centro dell'arena e il suo pavimento sul pavimento
		var s := Sprite2D.new()
		s.texture = load(tex)
		s.centered = false
		s.position = Vector2(CENTRO * U - 391.0, -PAVIMENTO * U - 314.0)
		s.z_index = -8
		add_child(s)
		_lontano.visible = false
		_parete.visible = false


func _process(_delta: float) -> void:
	if camera == null:
		return
	var c := camera.get_screen_center_position()
	_lontano.position = Vector2(-fposmod(c.x * 0.05, 640.0), 0)


## Compatibilità con gli altri sfondi.
func polvere(_k: float) -> void:
	pass


class Cielo extends Node2D:
	func _draw() -> void:
		var alto := Color(0.24, 0.1, 0.22)
		var medio := Color(0.62, 0.26, 0.3)
		var basso := Color(0.98, 0.6, 0.32)
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(640, 0), Vector2(640, 200), Vector2(0, 200)]),
			PackedColorArray([alto, alto, medio, medio]))
		draw_polygon(PackedVector2Array([Vector2(0, 200), Vector2(640, 200), Vector2(640, 360), Vector2(0, 360)]),
			PackedColorArray([medio, medio, basso, basso]))
		draw_circle(Vector2(470, 250), 34, Color(1.0, 0.82, 0.5, 0.9))
		for i in 7:
			draw_line(Vector2(-40 + i * 110, 120 + i * 9), Vector2(160 + i * 110, 104 + i * 9), Color(1.0, 0.85, 0.7, 0.12), 2.0)


class Cime extends Node2D:
	func _draw() -> void:
		for giro in 2:
			var ox := giro * 640.0
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			var punti := PackedVector2Array([Vector2(ox, 360)])
			var x := 0.0
			while x <= 640.0:
				var y := rng.randf_range(170, 250)
				punti.append(Vector2(ox + x, y))
				x += rng.randf_range(40, 80)
			punti.append(Vector2(ox + 640, 220))
			punti.append(Vector2(ox + 640, 360))
			draw_colored_polygon(punti, Color(0.42, 0.22, 0.3))
			for i in range(1, punti.size() - 2):
				var p := punti[i]
				if p.y < 200:
					draw_colored_polygon(PackedVector2Array([p, p + Vector2(-12, 14), p + Vector2(12, 14)]), Color(0.92, 0.86, 0.84))


## La parete in cima alla montagna con la bocca della grotta, centrata sull'arena.
class Parete extends Node2D:
	func _draw() -> void:
		var roccia := Color(0.48, 0.28, 0.24)
		var scura := Color(0.34, 0.19, 0.19)
		draw_colored_polygon(PackedVector2Array([Vector2(-520, 60), Vector2(-520, -110), Vector2(-420, -150), Vector2(-300, -220),
			Vector2(-200, -290), Vector2(-60, -320), Vector2(80, -310), Vector2(220, -280), Vector2(320, -220),
			Vector2(430, -160), Vector2(520, -110), Vector2(520, 60)]), roccia)
		# strati di roccia e vene di sale
		for i in 6:
			var y := -40.0 - i * 40.0
			draw_line(Vector2(-500 + i * 20, y), Vector2(500 - i * 25, y + 8), scura, 3.0)
			draw_line(Vector2(-380 + i * 30, y - 12), Vector2(-200 + i * 30, y - 20), Color(0.93, 0.9, 0.86, 0.6), 2.0)
		# la bocca della grotta: un arco scuro
		var arco := PackedVector2Array()
		for i in 21:
			var a := PI + PI * i / 20.0
			arco.append(Vector2(cos(a) * 92.0, -110.0 + sin(a) * 78.0))
		arco.append(Vector2(92, 10))
		arco.append(Vector2(-92, 10))
		draw_colored_polygon(arco, Color(0.08, 0.03, 0.1))
		draw_polyline(arco.slice(0, 21), Color(0.25, 0.13, 0.15), 6.0)
		# qualche cristallo viola nelle crepe
		for p in [Vector2(-260, -90), Vector2(180, -150), Vector2(330, -70), Vector2(-120, -260)]:
			draw_colored_polygon(PackedVector2Array([p, p + Vector2(5, -16), p + Vector2(10, 0)]), Color(0.66, 0.42, 0.9))
