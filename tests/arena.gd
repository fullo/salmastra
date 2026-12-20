extends LivelloBase
## Arena piatta per le prove delle creature: terreno da -30 a 60 con due muri.

func _costruisci() -> void:
	partenza = Vector2(0, 0)
	_suolo(-30, 60, 0)
	_rett(-31, 0, -30, 12)
	_rett(60, 0, 61, 12)
