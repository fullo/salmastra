extends Node
## Sfondo dello stage della Vipera: l'ultima duna, nell'occhio della tempesta. I due fondali (duna
## intera e città riemersa) hanno la stessa inquadratura: quando la duna frana, sotto c'è la città.

const PAVIMENTO_NEL_FONDALE := 352.0  # a quale altezza del fondale (900 x 450) cade il pavimento

var camera: Camera2D
var centro := Vector2.ZERO  # il centro dell'arena, sul pavimento (pixel); lo imposta il livello
var crollo := 0.0
var _duna: Sprite2D
var _citta: Sprite2D


func _ready() -> void:
	var fondo := CanvasLayer.new()
	fondo.layer = -10
	add_child(fondo)
	var r := ColorRect.new()
	r.size = Vector2(640, 360)
	r.color = Color(0.3, 0.16, 0.22)
	fondo.add_child(r)
	_citta = _fondale("fondale_citta", -9)
	_duna = _fondale("fondale_duna", -8)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/duna.gdshader")
	_duna.material = m


func _fondale(nome: String, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/d_4_vipera/%s.png" % nome)
	s.centered = false
	s.position = centro - Vector2(s.texture.get_width() * 0.5, PAVIMENTO_NEL_FONDALE)
	s.z_index = z
	add_child(s)
	return s


func crolla(durata: float) -> void:
	create_tween().tween_method(func(k: float):
		crollo = k
		_duna.material.set_shader_parameter("crollo", k)
		_duna.visible = k < 1.0, 0.0, 1.0, durata)


## Compatibilità con gli altri sfondi.
func polvere(_k: float) -> void:
	pass
