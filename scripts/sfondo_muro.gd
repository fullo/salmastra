extends Node
## Sfondo dello stage della Talpa: l'ultima sala della grotta, col muro che la separa dal deserto
## di vetro. I due fondali (muro chiuso e muro aperto) coincidono ai lati: quando il muro crolla
## si passa dall'uno all'altro.

const U := 29.0
const PAVIMENTO_NEL_FONDALE := 367.0  # a quale altezza del fondale (900 x 450) cade il pavimento

var camera: Camera2D
var centro := Vector2.ZERO  # il centro dell'arena, sul pavimento (pixel); lo imposta il livello
var _chiuso: Sprite2D
var _aperto: Sprite2D


func _ready() -> void:
	var nero := CanvasLayer.new()
	nero.layer = -10
	add_child(nero)
	var r := ColorRect.new()
	r.size = Vector2(640, 360)
	r.color = Color(0.06, 0.04, 0.08)
	nero.add_child(r)
	_chiuso = _fondale("fondale_chiuso")
	_aperto = _fondale("fondale_aperto")
	_aperto.modulate.a = 0.0


func _fondale(nome: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/c_4_talpa/%s.png" % nome)
	s.centered = false
	s.position = centro - Vector2(s.texture.get_width() * 0.5, PAVIMENTO_NEL_FONDALE)
	s.z_index = -8
	add_child(s)
	return s


func apri_muro() -> void:
	create_tween().tween_property(_aperto, "modulate:a", 1.0, 0.35)


## Compatibilità con gli altri sfondi.
func polvere(_k: float) -> void:
	pass
