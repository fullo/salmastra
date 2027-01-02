extends SceneTree
## Chi cammina tiene i piedi sul terreno anche in pendenza: Nives (ferma e invulnerabile) attira ogni
## mostro di terra da una parte e dall'altra, e si misura per quanto tempo di fila si muove
## di lato a quota fissa coi piedi staccati dal suolo o affondati.
##   LIVELLO=b_livello3 godot --headless --path . --fixed-fps 60 -s tests/prova_mostri_sui_pendii.gd
## SPECIE=pendente limita a una specie; SECONDI=45 è la durata per ogni mostro.

const U := 29.0
const SCARTO := 4.0  # pixel fra i piedi e il suolo
const LIMITE := 0.25  # secondi di fila
## Chi vola, sta appeso, nuota o corre su pareti e volte non ha i piedi a terra.
const SENZA_PIEDI := ["falena", "rondine", "razza", "medusa", "gracchio", "nottola", "libellula", "lucciola",
	"tessitore", "larva", "campana", "lepisma", "manutentore", "patella", "verme", "anguilla"]

var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var visti := {}


func _initialize() -> void:
	seed(7)
	var nome := OS.get_environment("LIVELLO")
	if nome == "":
		nome = "b_livello3"
	var secondi := float(OS.get_environment("SECONDI")) if OS.has_environment("SECONDI") else 45.0
	var solo := OS.get_environment("SPECIE")
	liv = load("res://scenes/%s.tscn" % nome).instantiate()
	root.add_child(liv)
	for i in 5:
		await physics_frame
	nives = liv.nives
	nives.process_mode = Node.PROCESS_MODE_DISABLED
	nives._invulnerabile = 99999.0
	for c in get_nodes_in_group("creatura").filter(func(c): return c is Node2D and c.get("specie") != null):
		if is_instance_valid(c) and not c.specie in SENZA_PIEDI and (solo == "" or c.specie == solo):
			await _osserva(c, secondi)
	print("mostri guardati: ", visti)
	print("\nRISULTATO %s: %s (%d mostri staccati dal suolo)" % [nome, "OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _osserva(c: Node2D, secondi: float) -> void:
	var specie: String = c.specie
	var casa := c.global_position
	visti[specie] = visti.get(specie, 0) + 1
	var prima := casa
	var fuori := 0
	var peggio := 0
	var scarto := 0.0
	var dove := Vector2.ZERO
	for i in int(secondi * 60.0):
		if not is_instance_valid(c) or not c.attivo:
			break
		if i % 300 == 0:
			# all'inizio sotto di lui (il Pendente si stacca), poi 20 secondi da un lato e 20 dall'altro:
			# i più lenti fanno 0,6 unità al secondo e devono arrivare fino alla rampa
			var x: float = c.global_position.x + (0.5 if i == 0 else 7.0 if i < 1500 else -7.0) * U
			_metti_nives(x, c.global_position.y + (2.0 * U if str(c.get("_stato")) == "appeso" else 0.0))
		await physics_frame
		if not is_instance_valid(c):
			break
		var p := c.global_position
		var s := _scarto(p)
		if p.x != prima.x and absf(p.y - prima.y) < 0.01 and absf(s) > SCARTO:
			fuori += 1
			if fuori > peggio:
				peggio = fuori
				dove = p
			if absf(s) > absf(scarto):
				scarto = s
		elif p.x != prima.x or absf(s) <= SCARTO:
			fuori = 0
		prima = p
	if is_instance_valid(c) and str(c.get("_stato")) == "appeso":
		falliti += 1
		print("NO   %s di (%.1f, %.1f): non si è mai staccato, la prova non dice nulla" % [specie, casa.x / U, -casa.y / U])
	if peggio / 60.0 > LIMITE:
		falliti += 1
		print("NO   %s di (%.1f, %.1f): %.1f s di fila staccato, fino a %.0f px dal suolo, a (%.1f, %.1f)" % [specie, casa.x / U, -casa.y / U, peggio / 60.0, scarto, dove.x / U, -dove.y / U])


## Distanza dei piedi dal suolo: positiva se sospesi, negativa se affondati.
func _scarto(p: Vector2) -> float:
	var q := PhysicsRayQueryParameters2D.create(p + Vector2(0, -26), p + Vector2(0, 200), 1)
	var r := liv.get_world_2d().direct_space_state.intersect_ray(q)
	return 200.0 if r.is_empty() else r["position"].y - p.y


func _metti_nives(x: float, y: float) -> void:
	var da := Vector2(x, y - 1.5 * U)
	var r := liv.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(da, da + Vector2(0, 14.0 * U), 1))
	nives.global_position = r["position"] if not r.is_empty() else da
