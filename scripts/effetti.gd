class_name Effetti
## Effetti visivi brevi in 2D: scintille, esplosioni, polvere, crolli, scossa della telecamera.

static var scossa := 0.0  # letta dalla telecamera


static func scuoti(forza: float) -> void:
	scossa = maxf(scossa, forza)


static func _scoppio(padre: Node, pos: Vector2, colori: Array, quanti: int, vel: float, durata: float, misura: float, gravita := 600.0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = quanti
	p.lifetime = durata
	p.explosiveness = 1.0
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.gravity = Vector2(0, gravita)
	p.initial_velocity_min = vel * 0.35
	p.initial_velocity_max = vel
	p.scale_amount_min = misura * 0.5
	p.scale_amount_max = misura
	var g := Gradient.new()
	g.colors = PackedColorArray(colori)
	p.color_initial_ramp = g
	padre.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	return p


static func scintille(padre: Node, pos: Vector2, c: Color) -> void:
	_scoppio(padre, pos, [c, Color(1, 1, 0.8)], 6, 160.0, 0.2, 2.0)


static func esplosione(padre: Node, pos: Vector2, c: Color, scala := 1.0) -> void:
	_scoppio(padre, pos, [Color(1, 0.95, 0.7), c, Color(0.6, 0.25, 0.1)], 28, 320.0 * scala, 0.6, 4.0 * scala)
	_scoppio(padre, pos, [Color(0.8, 0.65, 0.45), Color(0.55, 0.4, 0.28)], 16, 120.0 * scala, 0.9, 6.0 * scala, -40.0)
	var lampo := Lampo.new()
	lampo.raggio = 34.0 * scala
	lampo.colore = c
	padre.add_child(lampo)
	lampo.global_position = pos


static func polvere(padre: Node, pos: Vector2) -> void:
	var p := _scoppio(padre, pos, [Color(0.9, 0.78, 0.58), Color(0.7, 0.55, 0.38)], 22, 220.0, 0.5, 4.0, 300.0)
	p.direction = Vector2(0, -1)
	p.spread = 80.0


static func crollo(padre: Node, blocco: Node2D) -> void:
	var forma: RectangleShape2D = blocco.get_child(0).shape
	var p := _scoppio(padre, blocco.global_position, [Color(0.93, 0.9, 0.85), Color(0.78, 0.62, 0.48), Color(0.6, 0.42, 0.3)], 40, 260.0, 1.0, 6.0, 900.0)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = forma.size * 0.5
	scuoti(0.6)


## Cerchio di luce che si allarga e svanisce.
class Lampo extends Node2D:
	var raggio := 30.0
	var colore := Color.WHITE
	var t := 0.0

	func _ready() -> void:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
		if t > 0.25:
			queue_free()

	func _draw() -> void:
		var k := t / 0.25
		draw_circle(Vector2.ZERO, raggio * (0.5 + k), Color(colore, 0.8 * (1.0 - k)))
		draw_circle(Vector2.ZERO, raggio * 0.5 * (1.0 - k), Color(1, 1, 0.9, 1.0 - k))
