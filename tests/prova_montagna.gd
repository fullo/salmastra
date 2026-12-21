extends SceneTree
## Prove dei nemici comuni del bioma B (scripts/montagna/creatura_montagna.gd), nella palestra.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_montagna.gd

const U := 29.0
var falliti := 0
var liv: Node
var nives: Node


func _initialize() -> void:
	liv = load("res://scenes/palestra.tscn").instantiate()
	root.add_child(liv)
	await _attendi(5)
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.queue_free()
	nives = liv.nives
	nives.set_physics_process(false)
	await _attendi(2)

	# --- Ariete: carica Nives sulla sua quota e si stordisce contro il muro ---
	# la palestra ha un muro a x -15.5 (stazione 1, terreno a quota 0)
	nives.global_position = Vector2(-13.5 * U, 0)
	var a = liv._montanaro("ariete", Vector2(-4, 0), {"raggio_pascolo": 1.0})
	await _attendi(30)
	_verifica("l'ariete vede Nives e raspa prima di caricare", a.stato() in ["preparazione", "carica"], a.stato())
	nives.global_position = Vector2(-13.5 * U, -6 * U)  # Nives salta via: l'ariete prosegue fino al muro
	var stordito := false
	for i in 150:
		await physics_frame
		if a.stato() == "stordito":
			stordito = true
			break
	_verifica("caricando sbatte contro il muro e resta stordito", stordito, [a.stato(), a.global_position / U])
	var v0: int = a.vita
	a.colpisci(1)
	_verifica("stordito prende danno doppio", a.vita == v0 - 2, [v0, a.vita])
	a.queue_free()

	# --- Ariete sull'orlo: non si butta nel vuoto ---
	nives.global_position = Vector2(-10 * U, -12 * U)
	await _attendi(2)

	# --- Riccio: si chiude, para, e sulla duna rotola a valle ---
	var r = liv._montanaro("riccio", Vector2(22, -0.86), {"raggio_pascolo": 0.5})
	await _attendi(5)
	nives.global_position = Vector2(19 * U, 0)
	var chiuso := false
	for i in 60:
		await physics_frame
		if r.chiuso():
			chiuso = true
			break
	_verifica("il riccio si chiude a palla quando Nives è vicina", chiuso, r.stato())
	var vr: int = r.vita
	r.colpisci(3)
	_verifica("chiuso para i colpi", r.vita == vr, r.vita)
	var x0: float = r.global_position.x
	for i in 90:
		await physics_frame
	_verifica("sulla duna rotola a valle", r.global_position.x > x0 + 3.0 * U, (r.global_position.x - x0) / U)
	r.urto(10)
	await _attendi(2)
	_verifica("il colpo a terra lo spacca anche chiuso", not r.attivo, r.vita)

	# --- Gracchio: lascia cadere il sasso sopra Nives ---
	nives.global_position = Vector2(-4 * U, 0)
	var g = liv._montanaro("gracchio", Vector2(-8, 0), {"quota_volo": 5.0})
	var sasso := false
	for i in 300:
		await physics_frame
		for p in get_nodes_in_group("proiettile_nemico"):
			if p.aspetto == "sasso":
				sasso = true
		if sasso:
			break
	_verifica("il gracchio raggiunge Nives e lascia cadere un sasso", sasso, [g.stato(), g.global_position / U])
	var picchiata := false
	for i in 200:
		await physics_frame
		if g.stato() == "picchiata":
			picchiata = true
			break
	_verifica("dopo il sasso attacca in picchiata", picchiata, g.stato())
	g.colpisci(5)
	await _attendi(2)
	_verifica("due colpi lo abbattono", not g.attivo, g.vita)

	print("\nMONTAGNA: %s" % ("TUTTE VERDI" if falliti == 0 else "%d FALLITE" % falliti))
	quit(1 if falliti > 0 else 0)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, dato = null) -> void:
	if not ok:
		falliti += 1
	print(("  ok   " if ok else "  NO   ") + nome + ("" if ok else "   -> " + str(dato)))
