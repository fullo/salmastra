extends Node2D
## Forno del Cantiere (bioma E, livello 3): si attizza (preavviso), poi soffia una fiammata di lato.
## La fiamma è alta quanto Nives: si passa quando tace. La posizione è il punto a terra al centro;
## `verso` è il lato da cui esce la fiamma. Con `spento` non soffia mai.

const U := 29.0
const TEX := "res://assets/e_3_cantiere/oggetti/"
const PREAVVISO := 0.8
const SOFFIA := 1.1
const LUNGA := 100.0  # pixel della fiamma, dal centro del forno

var verso := -1.0
var attesa := 1.7
var fase := 0.0
var spento := false
var soffia := false

var _t := 0.0
var _k := 0.0
var _nives: Node2D
var _forni: Array = []
var _fiamma: Texture2D


func _ready() -> void:
	add_to_group("forno")
	z_index = -1
	_t = fase
	for i in 2:
		_forni.append(load(TEX + "forno_%d.png" % i))
	_fiamma = load(TEX + "fiamma.png")


func ciclo() -> float:
	return attesa + PREAVVISO + SOFFIA


func _physics_process(delta: float) -> void:
	if spento:
		return
	_t += delta
	var c := fmod(_t, ciclo())
	var prima := soffia
	soffia = c > attesa + PREAVVISO
	_k = move_toward(_k, 1.0 if soffia else 0.0, delta * 7.0)
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		return
	var d := _nives.global_position - global_position
	if soffia and not prima and absf(d.x) < 11.0 * U:
		Suoni.suona("soffione", -8.0, 0.7)
	if soffia and _k > 0.5:
		var avanti := d.x * verso
		if avanti > -14.0 and avanti < LUNGA * _k and d.y < 10.0 and d.y > -62.0:
			_nives.ferisci(16.0, global_position - Vector2(verso * 40.0, 0))
	if absf(d.x) < 16.0 * U:
		queue_redraw()


func _draw() -> void:
	var c := fmod(_t, ciclo())
	var acceso := not spento and c > attesa
	var tex: Texture2D = _forni[1 if acceso else 0]
	draw_texture(tex, Vector2(-tex.get_width() * 0.5, 2 - tex.get_height()).round())
	if acceso and not soffia:
		# si attizza: scintille davanti alla bocca, dalla parte da cui uscirà la fiamma
		for i in 5:
			var q := fposmod(_t * 2.2 + i * 0.2, 1.0)
			draw_rect(Rect2(roundf(verso * (8.0 + q * 46.0)), roundf(-34.0 - q * 10.0 + 9.0 * sin(i * 3.0)), 3, 2), Color(1.0, 0.7, 0.3, 1.0 - q))
	if _k > 0.0:
		var w := LUNGA * _k
		var h := _fiamma.get_height() * (0.95 + 0.08 * sin(_t * 40.0))
		draw_set_transform(Vector2(0, -34), 0.0, Vector2(-verso, 1))
		draw_texture_rect(_fiamma, Rect2(-w, -h * 0.5, w + 6.0, h), false)
		draw_set_transform(Vector2.ZERO)
