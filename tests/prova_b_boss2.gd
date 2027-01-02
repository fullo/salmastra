extends SceneTree
## Prove della Cabina Madre, boss intermedio del livello 2 della montagna («Le Teleferiche»).
##   godot --headless --path . --fixed-fps 60 -s tests/prova_b_boss2.gd

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/b_livello2.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.process_mode = Node.PROCESS_MODE_DISABLED
	liv.raffiche.process_mode = Node.PROCESS_MODE_DISABLED
	await _prove()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _prove() -> void:
	await _entra()
	var b: Node2D = liv.boss
	_verifica("entrando nella stazione di vetta il cancello si chiude e arriva la Cabina Madre", liv.combattimento and is_instance_valid(b), liv.combattimento)
	# le mosse a giro: benna, bulloni, benna, pendolo
	var visti := {}
	var dentro := true
	var massi := false
	for i in 60 * 50:
		await physics_frame
		Partita.energia = 100.0
		nives.set("_invulnerabile", 99.0)
		visti[b.stato] = true
		if b.position.x < liv.ARENA_X0 * U or b.position.x > liv.ARENA_X1 * U and b.stato != "ingresso":
			dentro = false
		if not get_nodes_in_group("masso_boss").is_empty():
			massi = true
		if visti.has("pendolo") and visti.has("intontita") and visti.has("bulloni") and visti.has("aperta"):
			break
	nives.set("_invulnerabile", 0.0)
	_verifica("la Cabina Madre sgancia la benna, lascia i bulloni e fa il pendolo", visti.has("benna_scuote") and visti.has("bulloni") and visti.has("pendolo"), visti.keys())
	_verifica("dalla benna caduta rotola un masso", massi, massi)
	_verifica("resta sempre dentro l'arena", dentro, b.position.x / U)
	# a porte chiuse para tutto, a porte aperte il nucleo si ferisce
	await _fino_a_stato(b, "bulloni")
	var v0: int = b.vita
	b._corpo.colpisci(5)
	b._nucleo.colpisci(5)
	_verifica("a porte chiuse le placche e le porte parano", b.vita == v0, b.vita)
	await _fino_a_stato(b, "aperta")
	v0 = b.vita
	b._corpo.colpisci(5)
	_verifica("a porte aperte il corpo para ancora", b.vita == v0, b.vita)
	b._nucleo.colpisci(5)
	_verifica("a porte aperte il nucleo si ferisce", b.vita == v0 - 5, b.vita)
	# il pendolo: in piedi le braccia colpiscono, a sfera ci si passa sotto
	await _fino_a_stato(b, "pendolo")
	nives.set("_invulnerabile", 0.0)
	var colpi: int = nives.colpi_subiti
	for i in 200:
		Partita.energia = 100.0
		nives.global_position = Vector2(b.position.x, b.suolo)
		nives.velocity = Vector2.ZERO
		await physics_frame
		if b.stato != "pendolo" or nives.colpi_subiti > colpi:
			break
	_verifica("in piedi il pendolo colpisce", nives.colpi_subiti > colpi, nives.colpi_subiti - colpi)
	await _attendi(70)
	await _fino_a_stato(b, "pendolo_carica")
	Input.action_press("rotola")
	await _attendi(4)
	nives.set("_invulnerabile", 0.0)
	colpi = nives.colpi_subiti
	for i in 400:
		Partita.energia = 100.0
		nives.global_position = Vector2(b.position.x, b.suolo)
		nives.velocity = Vector2.ZERO
		nives.velocita_rotola = 0.0
		await physics_frame
		if b.stato == "intontita":
			break
	Input.action_release("rotola")
	_verifica("a sfera il pendolo passa sopra", nives.colpi_subiti == colpi and b.stato == "intontita", [nives.colpi_subiti - colpi, b.stato])
	# la Torcia sui finestrini la abbaglia: porte aperte e colpi doppi
	await _fino_a_stato(b, "bulloni")
	await _fino_a_stato(b, "pausa")
	nives.set("_invulnerabile", 99.0)
	nives.global_position = Vector2(b.position.x - 4.0 * U, b.suolo)
	nives.velocity = Vector2.ZERO
	await _attendi(4)
	Partita.arma = "fascio"
	Partita.lanterna = Partita.lanterna_max
	Input.action_press("mira_ferma"); Input.action_press("destra"); Input.action_press("su"); Input.action_press("sparo")
	var abbagliata := false
	for i in 120:
		await physics_frame
		nives.global_position.x = b.position.x - 3.0 * U
		if b.stato == "abbagliata":
			abbagliata = true
			break
	for a in ["mira_ferma", "destra", "su", "sparo"]:
		Input.action_release(a)
	Partita.arma = "rosa"
	_verifica("la Torcia sui finestrini la abbaglia", abbagliata, b.stato)
	if abbagliata:
		await _attendi(5)
		v0 = b.vita
		b._nucleo.colpisci(2)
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
	_verifica("rientrando la Cabina Madre torna", liv.combattimento and is_instance_valid(b), liv.combattimento)
	await _fino_a_stato(b, "aperta")
	b.vita = 2
	b._nucleo.colpisci(3)
	for i in 500:
		await physics_frame
		if Partita.stato == Partita.Stato.VINTO:
			break
	_verifica("sconfitta la Cabina Madre, il livello è superato", Partita.stato == Partita.Stato.VINTO, Partita.stato)


func _entra() -> void:
	nives.global_position = Vector2(392 * U, -(liv.ARENA_Y + 0.1) * U)
	nives.velocity = Vector2.ZERO
	nives.punto_ripartenza = Vector2(390 * U, -(liv.ARENA_Y + 0.1) * U)
	await _attendi(60)
	Input.action_press("destra")
	await _attendi(80)
	Input.action_release("destra")
	await _attendi(10)


func _fino_a_stato(b: Node2D, s: String) -> void:
	for i in 60 * 40:
		if b.stato == s:
			return
		Partita.energia = 100.0
		nives.set("_invulnerabile", 99.0)
		await physics_frame
	nives.set("_invulnerabile", 0.0)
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
