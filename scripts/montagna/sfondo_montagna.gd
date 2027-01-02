class_name SfondoMontagna
extends Sfondo
## Sfondo del bioma B (montagna), dai fondali di Francesco (assets/b_1_montagna/originali, preparati da
## tools/prepara_montagna.py): cielo di quota con la luna, catena lontana, pendii coi tornanti e i
## relitti trascinati a monte, rocce vicine. Nell'arena della Testuggine compare la prima cresta.
## Salendo il livello, i piani lontani scendono poco: la montagna resta all'orizzonte.

var _cresta: Sprite2D
var _cresta_x := 0.0


func _ready() -> void:
	_terrazza = CanvasLayer.new()
	_terrazza.visible = false
	add_child(_terrazza)
	_piano(-10, "b_1_montagna/fondali/cielo", 0.01, 0.0, 0.0)
	_piano(-9, "b_1_montagna/fondali/catena", 0.04, 0.03, 140.0)
	_piano(-8, "b_1_montagna/fondali/pendii", 0.14, 0.07, 120.0)
	_piano(-7, "b_1_montagna/fondali/rocce", 0.38, 0.16, 210.0)
	_piani[-1][0].modulate = Color(0.82, 0.76, 0.84)  # smorzate, per staccarle dal piano di gioco
	_interno = CanvasLayer.new()
	_interno.layer = -6
	_interno.visible = false
	add_child(_interno)
	_cresta = Sprite2D.new()
	_cresta.texture = load("res://assets/b_1_montagna/fondali/cresta.png")
	_cresta.centered = false
	_interno.add_child(_cresta)


func interno(k: float) -> void:
	_interno.visible = k > 0.0
	_cresta.modulate.a = k


## La prima cresta dietro l'arena (k da 0 a 1), centrata sul punto centro_x (pixel del livello).
func cresta(k: float, centro_x: float) -> void:
	_cresta_x = centro_x
	interno(k)


func terrazza(_k: float, _centro_x: float) -> void:
	pass


func _process(delta: float) -> void:
	super._process(delta)
	if camera == null or not _interno.visible:
		return
	var c := camera.get_screen_center_position()
	var w := float(_cresta.texture.get_width())
	_cresta.position.x = clampf(320.0 - w * 0.5 - (c.x - _cresta_x) * 0.3, 640.0 - w, 0.0)
