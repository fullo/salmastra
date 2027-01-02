extends RefCounted
## Toglie il velo d'ombra (scripts/velo.gd) alle prove che entrano nell'arena senza la Torcia: il velo ha la sua, prova_velo.gd.

static func togli(livello: Node) -> void:
	if livello.is_node_ready():
		_via(livello)
	else:  # dentro _initialize l'albero non è ancora partito: il livello si costruisce dopo
		livello.ready.connect(func(): _via(livello))


static func _via(livello: Node) -> void:
	for n in livello.get_children():
		if n.is_in_group("vaso_obbligatorio"):
			n.queue_free()
		if "scende" in n and "lanterna" in n:  # niente preload di velo.gd: qui Partita può non esserci ancora
			n.lanterna.queue_free()
			n.queue_free()
