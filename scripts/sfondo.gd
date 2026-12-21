class_name Sfondo
extends Node
## Sfondo della Salina a piani di parallasse, disegnato in codice:
## cielo a bande con il sole, mese lontane e il faro spento, dune con scheletri di navi,
## un relitto con cristalli viola, e in primo piano detriti scuri.
## Ogni piano si sposta di una frazione del movimento della telecamera.

var camera: Camera2D
var _piani: Array = []  # [nodo, fattore x, fattore y]


func _ready() -> void:
	var cielo_strato := CanvasLayer.new()
	cielo_strato.layer = -10
	add_child(cielo_strato)
	var cielo := ColorRect.new()
	cielo.size = Vector2(640, 360)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/cielo.gdshader")
	cielo.material = m
	cielo_strato.add_child(cielo)
	_piano(-9, 0.05, 0.03, PianoMese.new())
	_piano(-9, 0.015, 0.03, PianoFaro.new())
	_piano(-8, 0.16, 0.08, PianoScheletri.new())
	_piano(-7, 0.4, 0.2, PianoRelitti.new())
	_piano(4, 1.25, 0.0, PianoDetriti.new())


func _piano(strato: int, fx: float, fy: float, disegno: Node2D) -> void:
	var cl := CanvasLayer.new()
	cl.layer = strato
	add_child(cl)
	cl.add_child(disegno)
	_piani.append([disegno, fx, fy])


## Tempesta di sabbia: i piani lontani spariscono nella polvere (k da 0 a 1).
func polvere(k: float) -> void:
	for i in _piani.size():
		var p = _piani[i]
		if p[1] < 1.0:
			var quanto: float = k * (1.0 - float(p[1]))
			p[0].modulate = Color(1, 1, 1).lerp(Color(1.0, 0.82, 0.6, 1.0 - quanto * 0.9), quanto)


func _process(_delta: float) -> void:
	if camera == null:
		return
	var c := camera.get_screen_center_position()
	for p in _piani:
		p[0].position = Vector2(320, 180) - Vector2(c.x * p[1], c.y * p[2])


# --- Utilità di disegno ---------------------------------------------------------

static func poligono(n: Node2D, punti: PackedVector2Array, colore: Color, bordo := Color(0, 0, 0, 0), spessore := 2.0) -> void:
	n.draw_colored_polygon(punti, colore)
	if bordo.a > 0.0:
		var chiuso := punti.duplicate()
		chiuso.append(punti[0])
		n.draw_polyline(chiuso, bordo, spessore)


static func cristalli(n: Node2D, base: Vector2, scala: float, rng: RandomNumberGenerator) -> void:
	for k in rng.randi_range(3, 5):
		var h := rng.randf_range(10, 26) * scala
		var w := rng.randf_range(4, 7) * scala
		var x := base.x + rng.randf_range(-10, 10) * scala
		var inc := rng.randf_range(-0.4, 0.4)
		var cima := Vector2(x + inc * h, base.y - h)
		var pts := PackedVector2Array([Vector2(x - w, base.y), Vector2(x - w * 0.8 + inc * h * 0.8, base.y - h * 0.8), cima, Vector2(x + w * 0.8 + inc * h * 0.8, base.y - h * 0.8), Vector2(x + w, base.y)])
		poligono(n, pts, Color(0.58, 0.36, 0.82), Color(0.25, 0.12, 0.3), 1.5)
		n.draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.2, base.y), cima, Vector2(x + w * 0.8 + inc * h * 0.8, base.y - h * 0.8), Vector2(x + w, base.y)]), Color(0.8, 0.62, 1.0))


static func duna(n: Node2D, x0: float, x1: float, base: float, altezza: float, colore: Color, seme: int, fondo := 400.0) -> void:
	var pts := PackedVector2Array()
	var passi := int((x1 - x0) / 8.0)
	for i in passi + 1:
		var x := x0 + i * 8.0
		var y := base - altezza * (0.5 + 0.3 * sin(x * 0.011 + seme) + 0.2 * sin(x * 0.027 + seme * 2.0))
		pts.append(Vector2(x, y))
	pts.append(Vector2(x1, base + fondo))
	pts.append(Vector2(x0, base + fondo))
	n.draw_colored_polygon(pts, colore)


## Costole di una nave come lo scheletro di un animale.
static func scheletro(n: Node2D, base: Vector2, lunghezza: float, altezza: float, colore: Color, bordo: Color, spessore: float) -> void:
	n.draw_line(base + Vector2(-lunghezza * 0.5, 0), base + Vector2(lunghezza * 0.5, -altezza * 0.08), bordo, spessore + 2)
	n.draw_line(base + Vector2(-lunghezza * 0.5, 0), base + Vector2(lunghezza * 0.5, -altezza * 0.08), colore, spessore)
	var costole := 8
	for c in costole:
		var t := float(c) / (costole - 1)
		var x := base.x - lunghezza * 0.42 + t * lunghezza * 0.84
		var h := altezza * (0.55 + 0.45 * sin(PI * t))
		var pts := PackedVector2Array()
		for s in 7:
			var k := float(s) / 6.0
			pts.append(Vector2(x - sin(k * 1.3) * h * 0.28, base.y - k * h))
		n.draw_polyline(pts, bordo, spessore + 2)
		n.draw_polyline(pts, colore, spessore)


# --- I piani -------------------------------------------------------------------

class PianoMese extends Node2D:
	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var col := Color(0.52, 0.32, 0.32)
		var luce := Color(0.64, 0.4, 0.36)
		var x := -700.0
		while x < 1700.0:
			var w := rng.randf_range(60, 150)
			var h := rng.randf_range(18, 60)
			var base := 25.0
			var pts := PackedVector2Array([Vector2(x, base), Vector2(x + 8, base - h), Vector2(x + w - 10, base - h), Vector2(x + w, base)])
			Sfondo.poligono(self, pts, col)
			draw_rect(Rect2(x + 8, base - h, w - 18, 3), luce)
			if rng.randf() < 0.5:
				draw_rect(Rect2(x + w * 0.3, base - h - 12, w * 0.3, 12), col)
				draw_rect(Rect2(x + w * 0.3, base - h - 12, w * 0.3, 2), luce)
			x += w + rng.randf_range(-20, 40)
		draw_rect(Rect2(-700, 25, 2400, 300), Color(0.7, 0.5, 0.4))


## Il faro spento, controluce davanti al sole: si sposta pochissimo, così resta
## all'orizzonte per tutto il livello e si avvicina al centro man mano che si avanza.
class PianoFaro extends Node2D:
	func _draw() -> void:
		var f := Vector2(170, 25)
		var scuro := Color(0.27, 0.15, 0.17)
		Sfondo.poligono(self, PackedVector2Array([f + Vector2(-9, 0), f + Vector2(-6, -62), f + Vector2(6, -62), f + Vector2(9, 0)]), scuro)
		draw_rect(Rect2(f.x - 9, f.y - 66, 18, 4), scuro)
		draw_rect(Rect2(f.x - 6, f.y - 78, 3, 12), scuro)
		draw_rect(Rect2(f.x + 3, f.y - 78, 3, 12), scuro)
		Sfondo.poligono(self, PackedVector2Array([f + Vector2(-8, -78), f + Vector2(0, -86), f + Vector2(8, -78)]), scuro)
		draw_rect(Rect2(f.x - 16, f.y - 6, 32, 6), scuro)


class PianoScheletri extends Node2D:
	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 21
		Sfondo.duna(self, -800, 4200, 45, 30, Color(0.84, 0.64, 0.44), 3)
		var osso := Color(0.66, 0.52, 0.42)
		var bordo := Color(0.36, 0.24, 0.2)
		var x := -650.0
		while x < 4000.0:
			Sfondo.scheletro(self, Vector2(x, 36 + rng.randf_range(-6, 6)), rng.randf_range(90, 150), rng.randf_range(45, 80), osso, bordo, 3)
			x += rng.randf_range(260, 420)
		Sfondo.duna(self, -800, 4200, 62, 24, Color(0.78, 0.58, 0.4), 7)


class PianoRelitti extends Node2D:
	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 31
		Sfondo.duna(self, -700, 10000, 70, 40, Color(0.76, 0.56, 0.37), 5)
		var x := -500.0
		var i := 0
		while x < 9800.0:
			if i % 2 == 0:
				_relitto(Vector2(x, 62 + rng.randf_range(-6, 6)), rng.randf_range(0.8, 1.15), rng)
			else:
				Sfondo.scheletro(self, Vector2(x, 70), rng.randf_range(150, 210), rng.randf_range(80, 120), Color(0.7, 0.56, 0.44), Color(0.3, 0.18, 0.14), 5)
			for k in 3:
				Sfondo.cristalli(self, Vector2(x + rng.randf_range(-150, 150), 80 + rng.randf_range(0, 15)), rng.randf_range(0.8, 1.3), rng)
			x += rng.randf_range(380, 520)
			i += 1
		Sfondo.duna(self, -700, 10000, 100, 22, Color(0.7, 0.5, 0.33), 9)

	func _relitto(b: Vector2, s: float, rng: RandomNumberGenerator) -> void:
		var ruggine := Color(0.48, 0.32, 0.22)
		var patina := Color(0.36, 0.46, 0.38)
		var scuro := Color(0.2, 0.12, 0.1)
		var luce := Color(0.66, 0.46, 0.3)
		var t := Transform2D(-0.12, Vector2(s, s), 0.0, b)
		draw_set_transform_matrix(t)
		# scafo
		var scafo := PackedVector2Array([Vector2(-110, -40), Vector2(95, -48), Vector2(125, -95), Vector2(130, -95), Vector2(105, 10), Vector2(-100, 10)])
		Sfondo.poligono(self, scafo, ruggine, scuro, 3)
		for k in 6:  # chiazze di verderame
			var px := rng.randf_range(-90, 80)
			var py := rng.randf_range(-35, 0)
			draw_rect(Rect2(px, py, rng.randf_range(12, 30), rng.randf_range(5, 12)), patina)
		for k in 7:  # file di rivetti e linee delle lamiere
			draw_line(Vector2(-100 + k * 30, -42), Vector2(-98 + k * 30, 8), Color(0.32, 0.2, 0.14), 1.0)
		draw_line(Vector2(-108, -36), Vector2(100, -44), luce, 2.0)
		for k in 3:  # oblò
			draw_circle(Vector2(-60 + k * 45, -22), 6, scuro)
			draw_circle(Vector2(-60 + k * 45, -22), 4, Color(0.15, 0.1, 0.12))
		# cabina, albero, parapetto
		Sfondo.poligono(self, PackedVector2Array([Vector2(-20, -46), Vector2(45, -49), Vector2(45, -82), Vector2(-16, -80)]), ruggine, scuro, 3)
		for k in 4:
			draw_rect(Rect2(-10 + k * 13, -74, 8, 9), scuro)
		draw_rect(Rect2(-12, -88, 62, 6), Color(0.4, 0.26, 0.18))
		draw_line(Vector2(15, -88), Vector2(18, -150), scuro, 5)
		draw_line(Vector2(15, -88), Vector2(18, -150), Color(0.42, 0.28, 0.2), 3)
		draw_line(Vector2(0, -130), Vector2(36, -132), scuro, 3)
		draw_line(Vector2(18, -150), Vector2(110, -95), scuro, 1)
		draw_line(Vector2(-105, -52), Vector2(95, -60), scuro, 2)
		for k in 12:
			draw_line(Vector2(-105 + k * 17, -52 - k * 0.7), Vector2(-105 + k * 17, -42 - k * 0.7), scuro, 2)
		Sfondo.cristalli(self, Vector2(-70, -40), 1.0, rng)
		Sfondo.cristalli(self, Vector2(60, -48), 0.8, rng)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		# sabbia accumulata contro lo scafo
		Sfondo.poligono(self, PackedVector2Array([b + Vector2(-140 * s, 30), b + Vector2(-60 * s, -6), b + Vector2(20 * s, 4), b + Vector2(140 * s, -4), b + Vector2(180 * s, 30)]), Color(0.8, 0.6, 0.4))


class PianoDetriti extends Node2D:
	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 41
		var scuro := Color(0.2, 0.11, 0.09)
		var medio := Color(0.3, 0.17, 0.12)
		var x := -400.0
		while x < 30000.0:
			var w := rng.randf_range(50, 120)
			var h := rng.randf_range(20, 50)
			var base := 172.0
			Sfondo.poligono(self, PackedVector2Array([Vector2(x, base + 100), Vector2(x + 6, base - h), Vector2(x + w * 0.4, base - h - 10), Vector2(x + w, base - h * 0.6), Vector2(x + w + 10, base + 100)]), scuro)
			if rng.randf() < 0.5:  # assi spezzate
				draw_line(Vector2(x + w * 0.5, base - h), Vector2(x + w * 0.5 + rng.randf_range(-30, 30), base - h - rng.randf_range(30, 60)), medio, 5)
			if rng.randf() < 0.35:
				Sfondo.cristalli(self, Vector2(x + w * 0.7, base - h * 0.5), 1.4, rng)
			x += w + rng.randf_range(250, 600)
