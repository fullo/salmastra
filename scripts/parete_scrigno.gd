extends StaticBody2D
## Un pezzo di parete uguale a tutto il resto: colpendolo compare uno scrigno segreto ai suoi piedi, che
## prima non si vede e non si può prendere. La parete resta dov'è. Lo scrigno dà sempre il suo premio.

const COLPI := 3
var scrigno: Node2D  # il segreto da far comparire, già al suo posto
var _presi := 0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("parete_scrigno")
	scrigno.visible = false
	scrigno.process_mode = Node.PROCESS_MODE_DISABLED


func incrina(_n := 1) -> void:
	_presi += 1
	if _presi == COLPI:
		_compare()


func _compare() -> void:
	if scrigno.aperto:
		return  # partita ripresa: era già stato trovato
	scrigno.visible = true
	scrigno.set_deferred("process_mode", Node.PROCESS_MODE_INHERIT)
	scrigno.modulate = Color(2.0, 1.8, 1.4, 0.0)
	scrigno.create_tween().tween_property(scrigno, "modulate", Color.WHITE, 0.5)
	Suoni.suona("segreto", -4.0)
	Effetti.scintille(get_parent(), scrigno.global_position + Vector2(0, -14), Color(1.0, 0.9, 0.55))
