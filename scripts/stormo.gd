extends Node2D
## Ondata di rondini di polvere: quando Nives supera questo punto, uno stormo di 8-12
## rondini entra dal bordo dello schermo, passa in picchiata e se ne va.

const U := 29.0
const Mostro := preload("res://scripts/mostro.gd")

@export var quante := 10
@export var da_destra := true
var _partito := false


func _ready() -> void:
	add_to_group("stormo")


func _physics_process(_delta: float) -> void:
	if _partito:
		return
	var nives := get_tree().get_first_node_in_group("giocatrice")
	if nives and nives.global_position.x > global_position.x and absf(nives.global_position.y - global_position.y) < 10.0 * U:
		_partito = true
		_lancia(nives)


func _lancia(nives: Node2D) -> void:
	Suoni.suona("stormo")
	var cam := get_viewport().get_camera_2d()
	var centro := cam.get_screen_center_position() if cam else nives.global_position
	var lato := 1.0 if da_destra else -1.0
	for i in quante:
		var r := Mostro.new()
		r.specie = "rondine"
		r.stormo = true
		r.raggio_azione = 40.0
		r.set_meta("esemplare", get_meta("esemplare", -1))
		get_parent().add_child(r)
		r.global_position = centro + Vector2(lato * (340 + (i % 4) * 18), -110 + (i % 5) * 24 + randf_range(-6, 6))
		r.set("_vel", Vector2(-lato * 7.0 * U, 0))
		await get_tree().create_timer(0.18).timeout
		if not is_inside_tree():
			return
