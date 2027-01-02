extends SceneTree
## L'inerzia a terra (docs/gameplay/inerzia.md): chi cammina si ferma lì, chi corre o rotola un passo dopo, di più da difficile in su.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_inerzia.gd

const U := 29.0
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	var livello: Node = load("res://scenes/palestra.tscn").instantiate()
	root.add_child(livello)
	await _attendi(5)
	nives = livello.nives
	for c in get_nodes_in_group("creatura"):
		c.queue_free()
	var corsa := {}
	for m in ["normale", "difficile", "inferno"]:
		Partita.modalita = m
		# un tocco breve: è un passo, non una corsa
		await _metti()
		var d: Array = await _arresto(["destra"], 4)
		_verifica(m + ": dopo un tocco breve si ferma lì", d[0] < 6.0 and d[1] <= 6, d)
		# leva inclinata a metà: cammina
		await _metti()
		Input.action_press("destra", 0.5); await _attendi(40)
		d = await _arresto([], 0)
		_verifica(m + ": camminando si ferma lì", d[0] < 6.0 and d[1] <= 6, d)
		await _metti()
		corsa[m] = await _arresto(["destra"], 50)
		# Mira ferma: piedi puntati
		await _metti()
		Input.action_press("destra"); await _attendi(50)
		Input.action_press("mira_ferma")
		d = await _arresto([], 0)
		_verifica(m + ": Mira ferma arresta subito", d[0] < 14.0, d)
		# dal rotolamento
		await _metti()
		Input.action_press("rotola"); Input.action_press("destra"); await _attendi(30)
		d = await _arresto([], 0)
		_verifica(m + ": rialzandosi dal rotolamento fa un passo", d[0] > 18.0, d)
		# inversione: fotogrammi per tornare alla corsa piena dall'altra parte
		await _metti()
		Input.action_press("destra"); await _attendi(50)
		Input.action_release("destra"); Input.action_press("sinistra")
		var n := 0
		while nives.velocity.x > -7.4 * U and n < 90:
			await physics_frame
			n += 1
		_verifica(m + ": inversione", n <= (18 if m == "normale" else 30), n)
		_lascia()
	_verifica("normale: correndo si ferma circa 20 pixel dopo", corsa["normale"][0] > 15.0 and corsa["normale"][0] < 24.0, corsa["normale"])
	_verifica("difficile: correndo si ferma un passo dopo", corsa["difficile"][0] > 30.0 and corsa["difficile"][0] < 45.0, corsa["difficile"])
	_verifica("inferno come difficile", absf(corsa["inferno"][0] - corsa["difficile"][0]) < 2.0, corsa["inferno"])
	# lasciando il tasto poco prima dell'orlo del fossato (x 74, y -3.2): in normale si ferma, in difficile cade
	for m in ["normale", "difficile"]:
		Partita.modalita = m
		await _metti()
		nives.global_position = Vector2(95.0, 3.15) * U
		await _attendi(10)
		Input.action_press("sinistra")
		while nives.global_position.x > 74.6 * U:
			await physics_frame
		_lascia()
		await _attendi(40)
		var su := nives.global_position.y < 3.5 * U
		_verifica(m + (": sull'orlo punta i piedi" if m == "normale" else ": sull'orlo lo slancio la porta giù"), su == (m == "normale"), nives.global_position / U)
	Partita.modalita = "normale"
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


## Tiene i tasti per n fotogrammi, li lascia e misura: [pixel, fotogrammi] fino a fermarsi.
func _arresto(tasti: Array, n: int) -> Array:
	for t in tasti:
		Input.action_press(t)
	await _attendi(n)
	for t in ["destra", "sinistra", "rotola"]:
		Input.action_release(t)
	var x0 := nives.global_position.x
	var f := 0
	while (absf(nives.velocity.x) > 1.0 or f == 0) and f < 120:
		await physics_frame
		f += 1
	return [absf(nives.global_position.x - x0), f]


func _lascia() -> void:
	for t in ["destra", "sinistra", "rotola", "mira_ferma"]:
		Input.action_release(t)


func _metti() -> void:
	_lascia()
	nives.global_position = Vector2(-8, -0.05) * U
	nives.velocity = Vector2.ZERO
	await _attendi(30)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore: Variant) -> void:
	print("%s  %s  [%s]" % ["ok    " if ok else "FALLITA", nome, valore])
	if not ok:
		falliti += 1
