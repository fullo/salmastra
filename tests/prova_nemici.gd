extends SceneTree
## Prove automatiche delle creature, in un'arena piatta:
##   godot --headless --path . --fixed-fps 60 -s tests/prova_nemici.gd

const U := 29.0
var arena: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	var s := Node2D.new()
	s.set_script(load("res://tests/arena.gd"))
	arena = s
	root.add_child(arena)
	await _attendi(5)
	nives = arena.nives
	await _prove()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _pulisci() -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)
	for n in arena.get_children():
		if n.is_in_group("creatura") or n.is_in_group("proiettile_nemico"):
			n.queue_free()
	Partita.nuova_partita()
	Partita.tempo = 900.0
	await _attendi(2)
	if nives.raccolta:
		nives._alzati()
	nives.global_position = Vector2(0, -2)
	nives.velocity = Vector2.ZERO
	nives.set("_invulnerabile", 0.0)
	nives.verso = 1
	await _attendi(5)


func _prove() -> void:
	# Cristallo cannoniere: mira e spara, i cristalli feriscono
	await _pulisci()
	arena._mostro("cannoniere", Vector2(9, 0))
	var colpita := false
	var proiettili := 0
	for i in 240:
		await physics_frame
		proiettili = maxi(proiettili, get_nodes_in_group("proiettile_nemico").size())
		if Partita.energia < Partita.ENERGIA_MAX:
			colpita = true
			break
	_verifica("il Cannoniere spara raffiche che feriscono", proiettili > 0 and colpita, [proiettili, Partita.energia])

	# I proiettili colpiscono anche la forma raccolta
	await _pulisci()
	Input.action_press("rotola")
	await _attendi(10)
	var p = load("res://scripts/proiettile_nemico.gd").new()
	p.velocita = Vector2(-12 * U, 0)
	p.position = nives.global_position + Vector2(5 * U, -14)
	arena.add_child(p)
	await _attendi(40)
	Input.action_release("rotola")
	_verifica("i proiettili colpiscono anche la sfera", Partita.energia < Partita.ENERGIA_MAX, Partita.energia)

	# Verme: sotto la sabbia non si colpisce; quando Nives passa esce e morde
	await _pulisci()
	var v = arena._mostro("verme", Vector2(6, 0))
	await _attendi(10)
	v.colpisci(3)
	_verifica("il Verme sotto la sabbia non si può colpire", v.vita == v.vita_max, v.vita)
	nives.global_position = Vector2(3.5 * U, -2)
	var stati := {}
	for i in 150:
		await physics_frame
		stati[v._stato] = true
	_verifica("il Verme si annuncia ed esce; chi si ferma prima non viene morso", stati.has("preavviso") and stati.has("morso") and Partita.energia == Partita.ENERGIA_MAX, [stati.keys(), Partita.energia])
	await _attendi(110)  # finito il ciclo il verme resta sotto per un po'
	Input.action_press("destra")
	for i in 120:
		await physics_frame
		if Partita.energia < Partita.ENERGIA_MAX:
			break
	Input.action_release("destra")
	_verifica("camminando sopra il Verme si viene morsi", Partita.energia < Partita.ENERGIA_MAX, Partita.energia)

	# Rotolando a piena velocità si passa sopra il verme senza danni
	await _pulisci()
	v = arena._mostro("verme", Vector2(20, 0))
	nives.global_position = Vector2(-25 * U, -2)
	Input.action_press("rotola"); Input.action_press("destra")
	for i in 300:
		await physics_frame
		if nives.global_position.x > 30 * U:
			break
	Input.action_release("rotola"); Input.action_release("destra")
	_verifica("a piena velocità si supera il Verme", Partita.energia == Partita.ENERGIA_MAX and nives.global_position.x > 26 * U, [Partita.energia, nives.global_position.x / U])

	# Scarabeo: colpito si chiude e para
	await _pulisci()
	var s = arena._mostro("scarabeo", Vector2(8, 0))
	await _attendi(5)
	s.colpisci(1)
	await _attendi(15)
	var vita = s.vita
	s.colpisci(1)
	_verifica("lo Scarabeo chiuso para i colpi", s.vita == vita and s._stato in ["chiusura", "parata"], [s.vita, s._stato])
	nives.onda_urto(s.global_position, 2.0 * U)
	_verifica("il colpo a terra lo ribalta", s._stato == "ribaltato" or not s.attivo, s._stato)

	# Corazza vuota: para davanti, lancia onde, lo scudo si strappa col colpo a terra
	await _pulisci()
	var c = arena._mostro("corazza", Vector2(7, 0))
	await _attendi(5)
	var onde := 0
	Input.action_press("sparo")
	for i in 120:
		await physics_frame
		for n in get_nodes_in_group("proiettile_nemico"):
			if n.aspetto == "onda":
				onde += 1
		if i == 30:
			Input.action_release("sparo")
	Input.action_release("sparo")
	_verifica("la Corazza para i colpi davanti", c.vita == c.vita_max, c.vita)
	_verifica("la Corazza lancia onde di sale col colpo di scudo", onde > 0, onde)
	nives.onda_urto(c.global_position, 2.5 * U)
	await _attendi(40)
	_verifica("il colpo a terra strappa lo scudo alla Corazza", not c.con_scudo, c._stato)
	c.colpisci(3)
	_verifica("senza scudo la Corazza è vulnerabile", c.vita == c.vita_max - 3, c.vita)
	var dardi := 0
	nives.global_position = c.global_position + Vector2(-7 * U, -2)
	for i in 200:
		await physics_frame
		for n in get_nodes_in_group("proiettile_nemico"):
			if n.aspetto == "dardo":
				dardi += 1
	_verifica("senza scudo lancia dardi di cristallo", dardi > 0, dardi)

	# Falena: attratta dalla Torcia
	await _pulisci()
	var f = arena._mostro("falena", Vector2(6, 3))
	Partita.arma = "fascio"
	Input.action_press("sparo")
	var attratta := false
	for i in 60:
		await physics_frame
		if is_instance_valid(f) and f._stato == "attratta":
			attratta = true
	Input.action_release("sparo")
	_verifica("la Falena è attratta dalla Torcia", attratta, attratta)

	# Ondata di rondini
	await _pulisci()
	var st = load("res://scripts/stormo.gd").new()
	st.position = Vector2(3 * U, 0)
	arena.add_child(st)
	nives.global_position = Vector2(4 * U, -2)
	await _attendi(150)
	var rondini := 0
	for n in get_nodes_in_group("creatura"):
		if n.specie == "rondine":
			rondini += 1
	_verifica("passando il punto arriva uno stormo di rondini", rondini >= 6, rondini)

	# Le creature abbattute danno punti e non ricompaiono
	await _pulisci()
	s = arena._mostro("scarabeo", Vector2(8, 0))
	await _attendi(3)
	var punti = Partita.punteggio
	s.colpisci(10)
	await _attendi(90)
	_verifica("abbattere una creatura dà punti e non ricompare", Partita.punteggio > punti and not is_instance_valid(s), Partita.punteggio)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
