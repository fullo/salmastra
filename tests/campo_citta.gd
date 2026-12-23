extends LivelloCitta
## Campo di prova delle parti comuni del bioma E (lo usano prova_citta.gd e foto_citta.gd).

var ruota: Node2D
var ponte: Node2D
var grata: Node2D

func _costruisci() -> void:
	partenza = Vector2(0, 0)
	_suolo(-20, 20, 0)
	ruota = _ruota(Vector2(8, 0), {"discesa": 3.0, "resta": 0.5, "oltre": 1.0})
	ponte = _ponte(Vector2(15, -0.2), Vector2(15, 4), ruota)
	_lampione(-4, 0)
	_oggetto("comignolo", Vector2(-7, 0))
	_oggetto("banderuola", Vector2(-9, 0))
	_oggetto("corallo", Vector2(3, 0))
	_suolo(20, 60, 0, "tegole")
	_rampa(Vector2(60, 0), Vector2(70, 4), 12.0, "tegole")
	_suolo(70, 130, 4)
	_rett(74, 4, 78, 5, "fragile")
	_piattaforma(94, 98, 6.5)
	_cede(_piattaforma(100, 104, 6.5, "solaio_rotto"))
	_rett(-20, 3.2, -14, 8)
	grata = _saracinesca(-14.4, 0, 3.2)
	_segreto(Vector2(-17, 0), "campo_grata", "energia")
	_della_citta("piccione", Vector2(30, 0))
	_della_citta("topo", Vector2(48, 0))
	_della_citta("gargolla", Vector2(86, 4))
	_rett(110, 11, 122, 13)
	_della_citta("ragno", Vector2(116, 11))
	armi_da_trovare = ["calamita"]
