extends Node
## Sfondo dello stage finale: il Cimitero delle Macchine, di notte, con l'ultima draga accesa.
## La grande ruota gira piano da secoli; quando la Piovra vi si appende gira più forte.

const PAVIMENTO_NEL_FONDALE := 424.0  # a quale altezza del fondale (1040 x 520) cade il pavimento
const PERNO := Vector2(435, 216)  # il centro della ruota, nel fondale
const STRETTA := 0.9  # la sede della ruota è vista un po' di lato
const LUCI := [[334, 116], [351, 113], [416, 93], [430, 93], [504, 78], [540, 73], [562, 74], [580, 77], [598, 95], [617, 101]]

var camera: Camera2D
var centro := Vector2.ZERO  # il centro dell'arena, sul pavimento (pixel); lo imposta il livello
var velocita := 0.35  # radianti al secondo, in senso antiorario
var strappi := 0.0  # 0: gira liscia; 1: qualcosa la frena a scatti
var _voluta := 0.35
var _t := 0.0
var _ruota: Node2D
var _luci: Node2D


func _ready() -> void:
	var fondo := CanvasLayer.new()
	fondo.layer = -10
	add_child(fondo)
	var r := ColorRect.new()
	r.size = Vector2(640, 360)
	r.color = Color(0.13, 0.1, 0.17)
	fondo.add_child(r)
	var s := Sprite2D.new()
	s.texture = load("res://assets/e_4_piovra/fondale_cimitero.png")
	s.centered = false
	s.position = centro - Vector2(s.texture.get_width() * 0.5, PAVIMENTO_NEL_FONDALE)
	s.z_index = -9
	add_child(s)
	var telaio := Node2D.new()
	telaio.position = perno()
	telaio.scale = Vector2(STRETTA, 1.0)
	telaio.z_index = -8
	telaio.modulate = Color(0.78, 0.72, 0.8)  # è lontana: un po' più scura di ciò che sta davanti
	add_child(telaio)
	_ruota = Sprite2D.new()
	_ruota.texture = load("res://assets/e_4_piovra/draga/ruota.png")
	telaio.add_child(_ruota)
	_luci = Luci.new()
	_luci.position = s.position
	_luci.z_index = -8
	add_child(_luci)


func perno() -> Vector2:
	return centro + PERNO - Vector2(520.0, PAVIMENTO_NEL_FONDALE)


## La ruota passa piano alla nuova velocità.
func gira(v: float) -> void:
	_voluta = v


func _process(delta: float) -> void:
	_t += delta
	velocita = move_toward(velocita, _voluta, delta * 0.6)
	var v := velocita
	if strappi > 0.0:
		v *= lerpf(1.0, maxf(0.0, 1.6 * sin(_t * 9.0)), strappi)
		_ruota.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 2.0 * strappi
	_ruota.rotation -= v * delta


## Compatibilità con gli altri sfondi.
func polvere(_k: float) -> void:
	pass


## Le finestre accese della draga respirano insieme alla macchina.
class Luci extends Node2D:
	var _t := 0.0

	func _ready() -> void:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var k := 0.5 + 0.5 * sin(_t * TAU / 1.6)
		for l in LUCI:
			draw_circle(Vector2(l[0], l[1]), 9.0, Color(1.0, 0.5, 0.15, 0.05 + 0.07 * k))
			draw_circle(Vector2(l[0], l[1]), 4.0, Color(1.0, 0.6, 0.2, 0.08 + 0.1 * k))
