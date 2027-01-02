class_name SfondoTempesta
extends Sfondo
## Sfondo del livello 3, dai fondali di Francesco (assets/a_3_tempesta/originali, preparati da
## tools/prepara_livello3.py): cielo al tramonto, tre piani della flotta arenata (il più lontano
## quasi sparito nella foschia), la striscia di rocce in primo piano tinta di sabbia.
## Sul cassero dell'ammiraglia compare il suo ponte, dietro l'arena della Manta.
## Tutti i piani lontani spariscono nella polvere quando la bufera monta.

var _ammiraglia: Sprite2D
var _ammiraglia_x := 0.0  # punto del livello (pixel) in cui il ponte sta al centro dello schermo


func _ready() -> void:
	# i piani speciali della Salina (interno del faro, terrazza) qui non ci sono: restano vuoti e nascosti
	_terrazza = CanvasLayer.new()
	_terrazza.visible = false
	add_child(_terrazza)
	_piano(-10, "a_3_tempesta/fondali/cielo_tramonto", 0.01, 0.0, 0.0)
	_piano(-9, "a_3_tempesta/fondali/flotta_lontanissima", 0.04, 0.03, 175.0)
	_piano(-8, "a_3_tempesta/fondali/flotta_lontana", 0.1, 0.06, 150.0)
	_piano(-7, "a_3_tempesta/fondali/flotta", 0.25, 0.12, 60.0)
	_piani[-1][0].modulate = Color(0.9, 0.84, 0.86)
	_interno = CanvasLayer.new()
	_interno.layer = -6
	_interno.visible = false
	add_child(_interno)
	_ammiraglia = Sprite2D.new()
	_ammiraglia.texture = load("res://assets/a_3_tempesta/fondali/ammiraglia.png")
	_ammiraglia.centered = false
	_interno.add_child(_ammiraglia)
	_piano(2, "a_1_salina/fondali/primo_piano", 1.05, 0.0, 205.0)
	_piani[-1][0].modulate = Color(1.0, 0.86, 0.68)


## Bufera: i piani lontani si perdono nella sabbia (k da 0 a 1).
func polvere(k: float) -> void:
	for p in _piani:
		if p[1] < 1.0 and p[1] > 0.0:
			var quanto: float = k * (1.0 - float(p[1]) * 0.6)
			var base := Color(0.9, 0.84, 0.86) if p[1] == 0.25 else Color(1, 1, 1)
			p[0].modulate = base.lerp(Color(1.0, 0.8, 0.58, 1.0 - quanto * 0.85), quanto)
	if _ammiraglia:
		var tinta := Color(1, 1, 1).lerp(Color(1.0, 0.82, 0.62), k * 0.6)
		_ammiraglia.modulate = Color(tinta, _ammiraglia.modulate.a)  # la trasparenza è della dissolvenza


## Il ponte dell'ammiraglia dietro il cassero (k da 0 a 1), centrato sul punto centro_x.
func interno(k: float) -> void:
	_interno.visible = k > 0.0
	_ammiraglia.modulate.a = k


func ammiraglia(k: float, centro_x: float) -> void:
	_ammiraglia_x = centro_x
	interno(k)


func terrazza(_k: float, _centro_x: float) -> void:
	pass


func _process(delta: float) -> void:
	super._process(delta)
	if camera == null or not _interno.visible:
		return
	var c := camera.get_screen_center_position()
	var w := float(_ammiraglia.texture.get_width())
	_ammiraglia.position.x = clampf(320.0 - w * 0.5 - (c.x - _ammiraglia_x) * 0.35, 640.0 - w, 0.0)
