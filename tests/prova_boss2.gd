extends SceneTree
## Prove della Scolopendra di Quarzo, boss intermedio del livello 2.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_boss2.gd

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/livello2.tscn").instantiate()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.process_mode = Node.PROCESS_MODE_DISABLED
	await _prove()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _prove() -> void:
	await _entra()
	var b: Node2D = liv.boss
	_verifica("entrando nel bacino il cancello si chiude e la Scolopendra esce", liv.combattimento and is_instance_valid(b), liv.combattimento)
	# le mosse si susseguono: gonfio, salto, corsa, stordita, sputo
	var visti := {}
	for i in 60 * 40:
		await physics_frame
		Partita.energia = 100.0
		visti[b.stato] = true
		if visti.has("stordita") and visti.has("sputo") and visti.has("salto"):
			break
	_verifica("la Scolopendra salta, corre contro il muro e sputa cristalli", visti.has("salto") and visti.has("stordita") and visti.has("sputo"), visti.keys())
	# le placche parano sempre, la testa solo a mandibole chiuse
	await _fino_a_stato(b, "salto")
	var v0: int = b.vita
	b._parti[3].colpisci(3)
	_verifica("le placche parano i colpi", b.vita == v0, b.vita)
	b._testa.colpisci(3)
	_verifica("a mandibole chiuse la testa para", b.vita == v0 or b.aperta, b.vita)
	await _fino_a_stato(b, "stordita")
	v0 = b.vita
	b._testa.colpisci(3)
	_verifica("stordita contro il muro apre le mandibole e la testa si ferisce", b.aperta and b.vita == v0 - 3, [b.aperta, b.vita])
	# contatto: a sfera non fa male
	await _fino_a_stato(b, "corsa")
	Input.action_press("rotola")
	await _attendi(4)
	var colpi: int = nives.colpi_subiti
	for i in 200:
		nives.global_position = b._parti[4].global_position + Vector2(0, 14)
		nives.velocity = Vector2.ZERO
		await physics_frame
		if b.stato != "corsa":
			break
	_verifica("a sfera il contatto con la Scolopendra non fa male", nives.colpi_subiti == colpi, nives.colpi_subiti - colpi)
	Input.action_release("rotola")
	await _attendi(10)
	# il Fascio sugli occhi la abbaglia
	await _fino_a_stato(b, "sputo")
	for i in 120:
		await physics_frame
		if b.testa.y < b.suolo - 3.0 * U:
			break
	nives.set("_invulnerabile", 99.0)
	nives.global_position = Vector2(b.testa.x - 2.2 * U, b.suolo)
	nives.velocity = Vector2.ZERO
	await _attendi(4)
	Partita.arma = "fascio"
	Partita.lanterna = Partita.lanterna_max
	Input.action_press("mira_ferma"); Input.action_press("destra"); Input.action_press("su"); Input.action_press("sparo")
	var abbagliata := false
	for i in 90:
		await physics_frame
		if b.stato == "abbagliata":
			abbagliata = true
			break
	for a in ["mira_ferma", "destra", "su", "sparo"]:
		Input.action_release(a)
	Partita.arma = "rosa"
	_verifica("il Fascio sugli occhi la abbaglia", abbagliata, b.stato)
	if abbagliata:
		await _attendi(5)
		v0 = b.vita
		b._testa.colpisci(2)
		_verifica("abbagliata subisce il doppio", b.vita == v0 - 4, b.vita)
	nives.set("_invulnerabile", 0.0)
	# finite le vite lo scontro si azzera, e rientrando ricomincia
	Partita.vite = 1
	Partita.danno(999.0)
	await _attendi(10)
	Partita.continua()
	paused = false
	nives.riparti()
	_verifica("finite le vite lo scontro si azzera", not liv.combattimento and liv.boss == null, liv.combattimento)
	await _entra()
	b = liv.boss
	_verifica("rientrando la Scolopendra torna", liv.combattimento and is_instance_valid(b), liv.combattimento)
	# sconfitta: la testa a terra, le placche scoppiano, il livello è superato
	await _fino_a_stato(b, "stordita")
	b.vita = 2
	b._testa.colpisci(3)
	for i in 400:
		await physics_frame
		if Partita.stato == Partita.Stato.VINTO:
			break
	_verifica("sconfitta la Scolopendra, il livello è superato", Partita.stato == Partita.Stato.VINTO, Partita.stato)


func _entra() -> void:
	nives.global_position = Vector2(406 * U, -(-6 + 0.1) * U)
	nives.velocity = Vector2.ZERO
	nives.punto_ripartenza = Vector2(394 * U, 0)
	await _attendi(120)
	Input.action_press("destra")
	await _attendi(30)
	Input.action_release("destra")
	await _attendi(10)


func _fino_a_stato(b: Node2D, s: String) -> void:
	for i in 60 * 40:
		if b.stato == s:
			return
		Partita.energia = 100.0
		await physics_frame
	print("   (stato %s mai raggiunto)" % s)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame
	while root.get_node("Partita").stato == 5:  # CADUTA: Nives si accascia, poi riparte dalla lanterna
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
