extends Node3D
## Mina a scaglia: esplode dopo 2 secondi o quando un bersaglio la tocca.

var miccia := 2.0
var raggio := 2.6
var _mesh: MeshInstance3D
var _esplosa := false


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.22
	sm.height = 0.3
	_mesh.mesh = sm
	_mesh.material_override = Colori.materiale(Colori.AMBRA, 2.0)
	add_child(_mesh)


func _physics_process(delta: float) -> void:
	if _esplosa:
		return
	miccia -= delta
	_mesh.visible = miccia > 0.6 or int(miccia * 10.0) % 2 == 0
	var tocca := false
	for b in get_tree().get_nodes_in_group("bersaglio"):
		if b.attivo and b.global_position.distance_to(global_position) < 0.9:
			tocca = true
	if miccia <= 0.0 or tocca:
		esplodi()


func esplodi() -> void:
	_esplosa = true
	var nives := get_tree().get_first_node_in_group("giocatrice")
	if nives:
		nives.onda_urto(global_position, raggio)
	# Lampo dell'esplosione, solo visivo.
	var luce := OmniLight3D.new()
	luce.light_color = Colori.AMBRA
	luce.light_energy = 6.0
	luce.omni_range = raggio * 2.0
	add_child(luce)
	var palla := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = raggio
	sm.height = raggio * 2.0
	palla.mesh = sm
	palla.material_override = Colori.materiale(Colori.AMBRA, 3.0, 0.35)
	add_child(palla)
	_mesh.visible = false
	var tw := create_tween()
	tw.tween_property(palla, "scale", Vector3.ONE * 0.1, 0.3).from(Vector3.ONE)
	tw.parallel().tween_property(luce, "light_energy", 0.0, 0.3)
	tw.tween_callback(queue_free)
