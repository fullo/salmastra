extends LivelloDeserto
## Campo di prova delle parti comuni del bioma D (lo usano prova_deserto.gd e foto_deserto.gd).

func _costruisci() -> void:
	partenza = Vector2(0, 0)
	_suolo(-20, 20, 0, "sabbia")
	_suolo(20, 60, 0, "vetro")
	_rampa(Vector2(60, 0), Vector2(70, 4), 12.0, "vetro")
	_suolo(70, 90, 4, "vetro")
	_suolo(90, 130, 4, "sabbia")
	_piattaforma(94, 98, 6.5)
	_cede(_piattaforma(100, 104, 6.5, "lastra_rotta"))
	_onda(40, 0)
	_bandiera(35, 0)
	_oggetto("schegge", Vector2(30, 0))
	raffiche.zone = [[20.0, 60.0, 1.0], [70.0, 90.0, 0.0]]
	_del_deserto("stercorario", Vector2(112, 4))
	_del_deserto("locusta", Vector2(120, 4))
	_del_deserto("geco", Vector2(106, 4))
	_porta_di_folgore(Vector2(-14, 0), Vector2(-17, 0), "campo_porta", "energia")
	armi_da_trovare = ["folgore"]
