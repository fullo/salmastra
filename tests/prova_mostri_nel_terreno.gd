extends SceneTree
## Nessun mostro resta dentro il terreno: Nives (ferma e invulnerabile) gli si mette attorno, lo provoca,
## e si misura per quanto tempo di fila il centro del mostro sta dentro un corpo solido.
##   LIVELLO=livello3 godot --headless --path . --fixed-fps 60 -s tests/prova_mostri_nel_terreno.gd
## SPECIE=razza limita a una specie; SECONDI=12 è la durata per ogni mostro.

const U := 29.0
const LIMITE := 0.5  # secondi di fila
## Chi sta sottoterra, in un tubo o attaccato alla roccia per mestiere.
const NASCOSTI := ["verme", "tarantola", "anguilla", "patella", "pendente", "campana", "larva", "tessitore"]

var liv: Node2D
var nives: CharacterBody2D
var falliti := 0


func _initialize() -> void:
	seed(7)
	var nome := OS.get_environment("LIVELLO")
	if nome == "":
		nome = "livello3"
	var secondi := float(OS.get_environment("SECONDI")) if OS.has_environment("SECONDI") else 12.0
	var solo := OS.get_environment("SPECIE")
	liv = load("res://scenes/%s.tscn" % nome).instantiate()
	root.add_child(liv)
	for i in 5:
		await physics_frame
	nives = liv.nives
	nives.process_mode = Node.PROCESS_MODE_DISABLED
	nives._invulnerabile = 99999.0
	var mostri: Array = get_nodes_in_group("creatura").filter(func(c): return c is Node2D and c.get("specie") != null and c.get("_forma") != null)
	for c in mostri:
		if is_instance_valid(c) and not c.specie in NASCOSTI and (solo == "" or c.specie == solo):
			await _osserva(c, secondi)
	print("\nRISULTATO %s: %s (%d mostri nel terreno)" % [nome, "OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _osserva(c: Node2D, secondi: float) -> void:
	var casa := c.global_position
	var specie: String = c.specie
	var dentro := 0
	var peggio := 0
	var dove := Vector2.ZERO
	var scarti := [-5.0, 2.0, 5.0, -2.0]
	for i in int(secondi * 60.0):
		if not is_instance_valid(c) or not c.attivo:
			break
		if i % 150 == 0:
			_metti_nives(c.global_position.x + scarti[(i / 150) % 4] * U, minf(c.global_position.y, casa.y))
		await physics_frame
		if is_instance_valid(c) and _nel_solido(c._forma.global_position):
			dentro += 1
			if dentro > peggio:
				peggio = dentro
				dove = c.global_position
		else:
			dentro = 0
	var ok := peggio / 60.0 <= LIMITE
	if not ok:
		falliti += 1
	if not ok or peggio > 6:
		print("%s %s di (%.1f, %.1f): %.1f s di fila nel terreno, a (%.1f, %.1f)" % ["OK  " if ok else "NO  ", specie, casa.x / U, -casa.y / U, peggio / 60.0, dove.x / U, -dove.y / U])


## Nives coi piedi sul primo suolo sotto la quota data; se lì c'è roccia, sul suolo che la copre.
func _metti_nives(x: float, y: float) -> void:
	var spazio := liv.get_world_2d().direct_space_state
	for k in 12:
		var da := Vector2(x, y - k * U)
		if _nel_solido(da):
			continue
		var r := spazio.intersect_ray(PhysicsRayQueryParameters2D.create(da, da + Vector2(0, 14.0 * U), 1))
		nives.global_position = r["position"] if not r.is_empty() else da
		return


func _nel_solido(p: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = p
	q.collision_mask = 1
	for r in liv.get_world_2d().direct_space_state.intersect_point(q, 8):
		var b: Object = r["collider"]
		if not b is CollisionObject2D or not b.is_shape_owner_one_way_collision_enabled(b.shape_find_owner(r["shape"])):
			return true
	return false
