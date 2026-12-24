extends SceneTree
## Prove delle Corazze vuote sparse nel bioma A: in ogni punto si può vincere il duello (colpo a terra,
## poi la Rosa), si può passare oltre rotolando senza combattere, e la Corazza resta sul suo terreno.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_corazze.gd

const U := 29.0
## [scena, x della Corazza, quota, partenza di Nives, traguardo per chi passa oltre, bordi del terreno]
const PUNTI := [
	["livello2", 275.0, -5.0, 264.5, 279.0, 263.0, 280.0],
	["livello3", 88.0, -2.0, 77.0, 98.0, 74.0, 100.0],
	["livello3", 289.0, -2.0, 279.0, 299.0, 267.0, 300.0],
]
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	await _attendi(2)  # gli autoload entrano dopo il primo fotogramma
	for p in PUNTI:
		var nome := "%s x %d" % [p[0], p[1]]
		var c: Node = await _prepara(p)
		_verifica(nome + ": la Corazza c'è", c != null, c)
		if c == null:
			continue
		await _duello(nome, c)
		c = await _prepara(p)
		await _passa_oltre(nome, p)
		c = await _prepara(p)
		await _resta_sul_terreno(nome, p, c)
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


## Livello nuovo, con le altre creature ferme: si prova solo la Corazza di quel punto.
func _prepara(p: Array) -> Node:
	if liv:
		liv.queue_free()
		await _attendi(3)
	Partita.nuova_partita()
	liv = load("res://scenes/%s.tscn" % p[0]).instantiate()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	var trovata: Node = null
	for c in liv.get_children():
		if not c.is_in_group("creatura"):
			continue
		if c.get("specie") == "corazza" and absf(c.position.x / U - p[1]) < 1.0 and absf(-c.position.y / U - p[2]) < 0.5:
			trovata = c
		else:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	nives.global_position = Vector2(p[3] * U, -p[2] * U - 3)
	nives.velocity = Vector2.ZERO
	nives.punto_ripartenza = nives.global_position
	await _attendi(6)
	return trovata


func _duello(nome: String, c: Node) -> void:
	var vite: int = Partita.vite
	for i in 3600:
		if not is_instance_valid(c) or not c.attivo or Partita.vite < vite:
			break
		var d: float = c.global_position.x - nives.global_position.x
		var lato := "destra" if d > 0.0 else "sinistra"
		if c.con_scudo and c._stato != "scudo_strappato":
			# a sfera fin sotto lo scudo, poi salto e colpo a terra
			Input.action_press("rotola")
			if absf(d) > 3.0 * U:
				Input.action_press(lato)
				await physics_frame
				Input.action_release(lato)
			else:
				Input.action_press("salto"); await _attendi(3); Input.action_release("salto")
				await _attendi(12)
				Input.action_press("giu"); await _attendi(2); Input.action_release("giu")
				await _attendi(40)
		else:
			Input.action_release("rotola")
			if (nives.verso > 0.0) != (d > 0.0):
				Input.action_press(lato)
				await _attendi(2)
				Input.action_release(lato)
			Input.action_press("sparo")
			await physics_frame
	for a in ["rotola", "sparo"]:
		Input.action_release(a)
	_verifica(nome + ": il duello si vince senza perdere vite", (not is_instance_valid(c) or not c.attivo) and Partita.vite == vite, [Partita.vite, Partita.energia])
	await _attendi(5)


func _passa_oltre(nome: String, p: Array) -> void:
	var vite: int = Partita.vite
	Input.action_press("rotola")
	Input.action_press("destra")
	for i in 600:
		await physics_frame
		if nives.global_position.x > p[4] * U:
			break
	Input.action_release("rotola")
	Input.action_release("destra")
	_verifica(nome + ": rotolando si passa oltre", nives.global_position.x > p[4] * U and Partita.vite == vite, [nives.global_position.x / U, Partita.energia])


func _resta_sul_terreno(nome: String, p: Array, c: Node) -> void:
	nives._invulnerabile = 999.0
	var dentro := true
	for x in [p[5] + 1.0, p[6] - 1.0]:
		nives.global_position = Vector2(x * U, -p[2] * U - 3)
		for i in 480:
			await physics_frame
			var cx: float = c.global_position.x / U
			dentro = dentro and cx > p[5] and cx < p[6]
	_verifica(nome + ": la Corazza resta sul suo terreno", dentro, c.global_position.x / U)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
