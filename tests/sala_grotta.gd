extends LivelloBase
## Sala vuota con pavimento e soffitto, usata da tests/prova_grotta.gd.

func _costruisci() -> void:
	_suolo(-30, 60, 0, "sale")
	_rett(-30, 9, 60, 20, "sale")
	_rett(-31, 0, -30, 9, "sale")
