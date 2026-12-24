extends SceneTree
## Prove della Salamandra di Brina (boss del livello 3 del bioma B): l'arena si chiude, il sacco è
## l'unico punto debole e solo quando è acceso, il fiato ferisce solo da vicino, la coda fa cadere
## blocchi sui punti segnati, la parete, la sconfitta apre la discesa finale e il livello finisce.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_salamandra.gd

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/b_livello3.tscn").instantiate()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.process_mode = Node.PROCESS_MODE_DISABLED
	await _entra()
	var b: Node2D = liv.boss
	_verifica("sulla sella comincia lo scontro", b != null and liv.combattimento, liv.combattimento)
	await _attendi(150)
	_verifica("la Salamandra scende sulla sella", b.stato == "cammina" and absf(b.global_position.y - b.suolo) < 2.0, [b.stato, b.global_position.y - b.suolo])
	# il sacco spento para i colpi
	var v0: int = b.vita
	b.ferisci(5, "sacco")
	b.ferisci(5, "corpo")
	_verifica("col sacco spento i colpi non contano", b.vita == v0, b.vita)
	# fiato: il sacco si accende e prende danno; il soffio ferisce da vicino ma non da lontano
	await _davanti(3.0)
	b._inizia_fiato()
	await _attendi(10)
	_verifica("prendendo fiato il sacco si accende", b.sacco_acceso, b.sacco_acceso)
	b.ferisci(5, "sacco")
	_verifica("il sacco acceso prende danno", b.vita == v0 - 5, b.vita)
	var e0: float = Partita.energia
	await _attendi(90)
	_verifica("il fiato ferisce Nives da vicino", Partita.energia < e0 or Partita.vite < 3, Partita.energia)
	await _attendi(120)
	await _davanti(9.0)
	b._inizia_fiato()
	e0 = Partita.energia
	await _attendi(140)
	_verifica("lontano dalla bocca il fiato non arriva", Partita.energia == e0, [Partita.energia, e0])
	await _attendi(120)
	# coda: tre segni a terra e poi i blocchi
	b._inizia_coda()
	await _attendi(40)
	_verifica("la coda segna tre punti dove cadranno i blocchi", b._segni.size() >= 3, b._segni.size())
	await _attendi(120)
	_verifica("i blocchi sono caduti", b._segni.is_empty(), b._segni.size())
	await _attendi(60)
	# parete: sale sulla cresta, il sacco si accende e sputa schegge
	b._inizia_parete()
	var sputi := 0
	var acceso := false
	for i in 400:
		await physics_frame
		acceso = acceso or b.sacco_acceso
		sputi = maxi(sputi, root.get_tree().get_nodes_in_group("proiettile_nemico").size())
		if b.stato == "cammina":
			break
	_verifica("sulla parete il sacco si accende", acceso, acceso)
	_verifica("dalla parete sputa schegge", sputi > 0, sputi)
	_verifica("poi torna giù sulla sella", b.stato == "cammina" and absf(b.global_position.y - b.suolo) < 2.0, b.stato)
	# furia sotto metà vita
	b.vita = b.VITA / 2 + 2
	b._accendi(true)
	b.ferisci(5, "sacco")
	_verifica("sotto metà vita si infuria", b.furia, b.furia)
	# finite le vite durante lo scontro, l'arena torna com'era
	Partita.vite = 1
	Partita.danno(500.0)
	await _attendi(10)
	Partita.continua()
	paused = false
	nives.riparti()
	_verifica("finite le vite lo scontro ricomincia da capo", not liv.combattimento and not is_instance_valid(b), liv.combattimento)
	await _entra()
	b = liv.boss
	await _attendi(120)
	# sconfitta
	b.vita = 3
	b._accendi(true)
	b.ferisci(5, "sacco")
	_verifica("con il sacco colpito a fondo la Salamandra cede", b.stato == "sconfitta", b.stato)
	await _attendi(220)
	_verifica("la Salamandra è sconfitta", liv.vinto, liv.vinto)
	await _attendi(90)
	_verifica("la cresta di destra si apre", not is_instance_valid(liv._cresta_destra), is_instance_valid(liv._cresta_destra))
	Input.action_press("destra")
	for i in 600:
		await physics_frame
		if Partita.stato == Partita.Stato.VINTO:
			break
	Input.action_release("destra")
	_verifica("giù per la discesa finale il livello è superato", Partita.stato == Partita.Stato.VINTO, P())
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _entra() -> void:
	Partita.nuova_partita()
	nives.global_position = Vector2(545 * U, -33.9 * U)
	nives.velocity = Vector2.ZERO
	nives.punto_ripartenza = nives.global_position
	await _attendi(4)
	Input.action_press("destra")
	for i in 200:
		await physics_frame
		if liv.combattimento:
			break
	Input.action_release("destra")


## Mette Nives a d unità davanti alla bocca della Salamandra.
func _davanti(d: float) -> void:
	var b: Node2D = liv.boss
	var x: float = clampf(b.bocca().x + b.get("_dir") * d * U, b.x_sinistra + U, b.x_destra - U)
	nives.global_position = Vector2(x, b.suolo - 2)
	nives.velocity = Vector2.ZERO
	nives.set("_invulnerabile", 0.0)
	Partita.energia = 100.0  # più del massimo: qui si provano le mosse, non la resistenza
	await _attendi(2)


func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame
	while root.get_node("Partita").stato == 5:  # CADUTA: Nives si accascia, poi riparte dalla lanterna
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
