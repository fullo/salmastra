class_name SfondoGrotta
extends Sfondo
## Sfondo del livello 1 del bioma C (la grotta), dalle tavole approvate da Francesco (assets/c_1_grotta/originali,
## preparate da tools/prepara_grotta.py): il buio lontano, le colonne di sale e, davanti a tutto, una bassa
## fila di stalagmiti. Nell'arena dell'Opilione compare la sala delle volte.

const DAVANTI_Y := 312.0  # le stalagmiti in primo piano occupano solo il fondo dello schermo

var _sala: Sprite2D
var _sala_x := 0.0
var _davanti: Node2D


func _ready() -> void:
	_terrazza = CanvasLayer.new()
	_terrazza.visible = false
	add_child(_terrazza)
	_piano(-10, "c_1_grotta/fondali/buio", 0.05, 0.03, -40.0)
	_piano(-9, "c_1_grotta/fondali/colonne", 0.2, 0.06, -40.0)
	_piano(2, "c_1_grotta/fondali/primo_piano", 1.05, 0.0, DAVANTI_Y)
	_davanti = _piani[-1][0]
	_interno = CanvasLayer.new()
	_interno.layer = -6
	_interno.visible = false
	add_child(_interno)
	_sala = Sprite2D.new()
	_sala.texture = load("res://assets/c_1_grotta/fondali/arena.png")
	_sala.centered = false
	_interno.add_child(_sala)


func interno(k: float) -> void:
	_interno.visible = k > 0.0
	_sala.modulate.a = k
	_davanti.modulate.a = 1.0 - k  # nell'arena il pavimento deve restare sgombro


## La sala delle volte dietro l'arena (k da 0 a 1), centrata sul punto centro_x (pixel del livello).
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
