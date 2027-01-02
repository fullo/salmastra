class_name SfondoDeserto
extends Sfondo
## Sfondo del livello 1 del bioma D, dalle tavole approvate da Francesco (assets/d_1_deserto/originali,
## preparate da tools/prepara_deserto.py): cielo del mattino, dune come onde ferme e, davanti, una bassa
## fila di schegge scure. Nell'arena compare la conca. Gli altri livelli possono passare i loro fondali:
## [strato, file sotto assets senza .png, fattore x, fattore y, quota]; l'ultimo è il primo piano.

var piani: Array = [
	[-10, "d_1_deserto/fondali/cielo", 0.03, 0.02, -40.0],
	[-9, "d_1_deserto/fondali/dune", 0.18, 0.05, 112.0],
	[2, "d_1_deserto/fondali/primo_piano", 1.05, 0.0, 292.0],
]
var arena := "d_1_deserto/fondali/arena"
var _sala: Sprite2D
var _sala_x := 0.0
var _davanti: Node2D


func _ready() -> void:
	_terrazza = CanvasLayer.new()
	_terrazza.visible = false
	add_child(_terrazza)
	for p in piani:
		_piano(p[0], p[1], p[2], p[3], p[4])
	_davanti = _piani[-1][0]
	_interno = CanvasLayer.new()
	_interno.layer = -6
	_interno.visible = false
	add_child(_interno)
	_sala = Sprite2D.new()
	_sala.texture = load("res://assets/%s.png" % arena)
	_sala.centered = false
	_interno.add_child(_sala)


func interno(k: float) -> void:
	_interno.visible = k > 0.0
	_sala.modulate.a = k
	_davanti.modulate.a = 1.0 - k  # nell'arena il pavimento deve restare sgombro


## Il fondale dell'arena (k da 0 a 1), centrato sul punto centro_x (pixel del livello).
func sala(k: float, centro_x: float) -> void:
	_sala_x = centro_x
	interno(k)


func terrazza(_k: float, _centro_x: float) -> void:
	pass


func _process(delta: float) -> void:
	super._process(delta)
	if camera == null or not _interno.visible:
		return
	var c := camera.get_screen_center_position()
	var w := float(_sala.texture.get_width())
	_sala.position.x = clampf(320.0 - w * 0.5 - (c.x - _sala_x) * 0.3, 640.0 - w, 0.0)
