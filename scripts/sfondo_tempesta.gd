class_name SfondoTempesta
extends Sfondo
## Sfondo del livello 3: il cielo ocra della grande bufera, una flotta arenata lontana nella
## polvere, gli scafi più vicini e la striscia di rocce in primo piano (la stessa della Salina,
## tinta di sabbia). Tutti i piani lontani spariscono nella polvere quando la bufera monta.
## Immagini originali da tools/genera_grafica_livello3.py.


func _ready() -> void:
	# i piani speciali della Salina (interno del faro, terrazza) qui non ci sono: restano vuoti e nascosti
	_interno = CanvasLayer.new()
	_interno.visible = false
	add_child(_interno)
	_terrazza = CanvasLayer.new()
	_terrazza.visible = false
	add_child(_terrazza)
	_piano(-10, "tempesta/cielo", 0.0, 0.0, 0.0)
	_piano(-9, "tempesta/flotta_lontana", 0.06, 0.04, -40.0)
	_piano(-8, "tempesta/flotta", 0.22, 0.1, 30.0)
	_piano(4, "primo_piano", 1.25, 0.0, 205.0)
	_piani[-1][0].modulate = Color(1.0, 0.86, 0.68)


## Bufera: i piani lontani si perdono nella sabbia (k da 0 a 1).
func polvere(k: float) -> void:
	for p in _piani:
		if p[1] < 1.0 and p[1] > 0.0:
			var quanto: float = k * (1.0 - float(p[1]) * 0.6)
			p[0].modulate = Color(1, 1, 1).lerp(Color(1.0, 0.8, 0.58, 1.0 - quanto * 0.85), quanto)


func interno(_k: float) -> void:
	pass


func terrazza(_k: float, _centro_x: float) -> void:
	pass
