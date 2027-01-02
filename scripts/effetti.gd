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


## Vampata alla bocca del fucile: segue Nives e dura un attimo.
static func vampa(nives: Node2D, pos: Vector2, angolo: float) -> void:
	var v := Scoppio.new("vampa")
	v.position = pos
	v.rotation = angolo
	v.offset = Vector2(v.misura.w / 2.0 - 20.0, 0)  # il fuoco comincia a 20 pixel dal bordo del fotogramma
	v.passo = 0.03
	v.ultimo = 2
	v.z_index = 1
	nives.add_child(v)


## Scoppio disegnato, più qualche scheggia. `tipo` è una striscia di assets/apertura/scoppi; se manca la sceglie il
## colore: viola il cristallo, bianco il sale, bruno la sabbia, caldo il fuoco (dalla scala 1,1 quello dei boss).
static func esplosione(padre: Node, pos: Vector2, c: Color, scala := 1.0, tipo := "") -> void:
	if tipo == "":
		if c.b > c.r * 0.9:
			tipo = "sale" if c.g > 0.85 else "cristallo"
		elif c.r < 0.8:
			tipo = "sabbia"
		else:
			tipo = "boss" if scala >= 1.1 else "fuoco"
	_scoppio(padre, pos, [Color(1, 0.95, 0.7), c, Color(0.6, 0.25, 0.1)], 12, 320.0 * scala, 0.6, 3.0 * scala)
	var s := Scoppio.new(tipo)
	padre.add_child(s)
	s.global_position = pos.round()


static func polvere(padre: Node, pos: Vector2) -> void:
	var p := _scoppio(padre, pos, [Color(0.9, 0.78, 0.58), Color(0.7, 0.55, 0.38)], 22, 220.0, 0.5, 4.0, 300.0)
	p.direction = Vector2(0, -1)
	p.spread = 80.0


## La polvere sollevata dai piedi che frenano, lanciata nel verso della corsa.
static func sbuffo(padre: Node, pos: Vector2, verso: float) -> void:
	var p := _scoppio(padre, pos, [Color(0.9, 0.78, 0.58), Color(0.7, 0.55, 0.38)], 7, 70.0, 0.35, 2.5, 160.0)
	p.direction = Vector2(verso, -0.6)
	p.spread = 25.0


static func crollo(padre: Node, blocco: Node2D) -> void:
	var forma: RectangleShape2D = blocco.get_child(0).shape
	var p := _scoppio(padre, blocco.global_position, [Color(0.93, 0.9, 0.85), Color(0.78, 0.62, 0.48), Color(0.6, 0.42, 0.3)], 40, 260.0, 1.0, 6.0, 900.0)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = forma.size * 0.5
	scuoti(0.6)


## Lampo del faro: lo schermo diventa bianco-ambra per un istante.
static func lampo_schermo(padre: Node) -> void:
	var strato := CanvasLayer.new()
	strato.layer = 6
	var r := ColorRect.new()
	r.size = Vector2(640, 360)
	r.color = Color(1.0, 0.92, 0.7, 0.9)
	strato.add_child(r)
	padre.add_child(strato)
	var tw := r.create_tween()
	tw.tween_property(r, "color:a", 0.0, 0.5)
	tw.tween_callback(strato.queue_free)


## Scritta che sale e svanisce (punti, nome del premio).
static func testo(padre: Node, pos: Vector2, scritta: String, colore := Color(1.0, 0.95, 0.75)) -> void:
	var l := Label.new()
	l.text = scritta
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", colore)
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.06, 0.08))
	l.add_theme_constant_override("outline_size", 3)
	l.z_index = 20
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(160, 12)
	padre.add_child(l)
	l.global_position = pos - Vector2(80, 6)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 22.0, 0.9)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.4)
	tw.tween_callback(l.queue_free)


## Una striscia di tools/prepara_apertura.py, mostrata una volta sola.
class Scoppio extends Sprite2D:
	static var _misure := {}
	var misura: Dictionary
	var passo := 0.06  # secondi per fotogramma
	var ultimo := 0
	var _t := 0.0

	func _init(nome: String) -> void:
		if _misure.is_empty():
			_misure = JSON.parse_string(FileAccess.get_file_as_string("res://assets/apertura/scoppi/scoppi.json"))
		misura = _misure[nome]
		texture = load("res://assets/apertura/scoppi/%s.png" % nome)
		hframes = int(misura.n)
		ultimo = hframes
		offset = Vector2(0, roundf(misura.h / 2.0 - misura.cy))
		z_index = 5

	func _process(delta: float) -> void:
		_t += delta
		if _t >= passo * ultimo:
			queue_free()
		else:
			frame = int(_t / passo)
