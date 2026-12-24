extends SceneTree
## Dalla Scolopendra si arriva con la Rosa almeno al III: tre segreti la potenziano sempre, il resto lo dà la
## lanterna del bacino.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_rosa_boss.gd

const U := 29.0
var falliti := 0
var liv
var nives
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	await process_frame
	# coi Dischi in mano e il Fascio ancora da ricomporre: i tre segreti danno comunque la Rosa
	Partita.nuova_partita()
	await _apri("livello1")
	for i in 3:
		get_first_node_in_group("parete_scrigno").incrina()
	Partita.arma = "dischi"
	await _scopri("parete_di_partenza")
	_verifica("primo segreto: Rosa II", Partita.livelli_armi["rosa"] == 2 and Partita.pezzi.get("fascio", 0) == 0, Partita.livelli_armi)
	liv.free()
	await _apri("livello2")
	Partita.armi_da_assemblare = ["fascio"]
	for s in [["cumulo_di_sale", 3], ["stiva_dello_scafo", 4]]:
		Partita.arma = "dischi"
		await _scopri(s[0])
		_verifica("%s: Rosa %d" % s, Partita.livelli_armi["rosa"] == s[1] and Partita.pezzi.get("fascio", 0) == 0, Partita.livelli_armi)
	await _alla_lanterna()
	_verifica("a chi li ha trovati la lanterna non dà altro", Partita.livelli_armi["rosa"] == 4 and liv._dono == null, Partita.livelli_armi)
	liv.free()

	# chi salta tutto: ci pensa la lanterna, anche coi Dischi in mano e anche passando di corsa
	for partenza in [1, 2]:
		Partita.nuova_partita()
		await _apri("livello2")
		Partita.livelli_armi["rosa"] = partenza
		Partita.arma = "dischi"
		await _metti(Vector2(388, 0.1))
		_verifica("prima della lanterna la Rosa resta al %d" % partenza, Partita.livelli_armi["rosa"] == partenza, Partita.livelli_armi)
		await _alla_lanterna()
		_verifica("dalla lanterna in poi la Rosa è al III", Partita.livelli_armi["rosa"] == 3 and Partita.livelli_armi["dischi"] == 1, Partita.livelli_armi)
		liv.free()

	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _apri(nome: String) -> void:
	Partita.livello_corrente = "res://scenes/%s.tscn" % nome
	liv = load(Partita.livello_corrente).instantiate()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	for c in get_nodes_in_group("creatura"):
		c.process_mode = Node.PROCESS_MODE_DISABLED


func _scopri(id: String) -> void:
	var s = get_nodes_in_group("segreto").filter(func(n): return n.id == id)[0]
	await _metti(s.position / U * Vector2(1, -1) + Vector2(0, 0.1))
	await _attendi(80)


func _alla_lanterna() -> void:
	await _metti(Vector2(395, 0.1))
	await _attendi(60)


func _metti(p: Vector2) -> void:
	nives.global_position = Vector2(p.x, -p.y) * U
	nives.velocity = Vector2.ZERO
	await _attendi(8)


func _attendi(n: int) -> void:
	for i in n:
		if is_instance_valid(nives):
			nives._invulnerabile = 1.0
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
