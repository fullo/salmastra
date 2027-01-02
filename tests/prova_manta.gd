extends SceneTree
## Prove della Manta della tempesta: comparsa, mosse, punto debole, vento del battito d'ali,
## passaggio radente schivato rotolando, azzeramento dopo una vita persa, sconfitta e fine livello.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_manta.gd

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/livello3.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	await _prove()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _prove() -> void:
	Partita.nuova_partita()
	await _metti(Vector2(560, 14.1))
	_verifica("prima dell'arena la Manta non c'è", liv.boss == null, liv.boss)
	await _vai_a(569.0)
	var m: Node2D = liv.boss
	_verifica("sul cassero compare la Manta", m != null, m)
	_verifica("il cancello si chiude alle spalle", is_instance_valid(liv._cancello), liv._cancello)
	_verifica("la barra del boss è nell'interfaccia", liv.hud.boss == m, liv.hud.boss)
	_verifica("nell'arena soffia la bufera", liv.bufera.attiva, liv.bufera.attiva)
	_verifica("parte la musica della Manta", root.get_node("/root/Suoni").get("_brano") == "tempesta_boss", root.get_node("/root/Suoni").get("_brano"))
	await _fino_a_stato(m, "attesa", 300)
	_verifica("dopo l'entrata la Manta aspetta in volo", m.stato == "attesa", m.stato)
	var v0: int = m.vita
	m.ferisci(5, "branchie")
	_verifica("a branchie chiuse i colpi vengono parati", m.vita == v0, m.vita)
	m.ferisci(5, "corpo")
	_verifica("il corpo para sempre", m.vita == v0, m.vita)

	# radente: in piedi si viene colpiti, raccolti a sfera si passa sotto
	nives._invulnerabile = 0.0
	await _fino_a_stato(m, "radente", 400)
	_verifica("prima mossa: passaggio radente", m.stato == "radente", m.stato)
	Input.action_press("rotola")
	var e0: float = Partita.energia
	await _fino_a_stato(m, "attesa", 400)
	_verifica("raccolta a sfera il passaggio radente non ferisce", Partita.energia == e0, Partita.energia)
	Input.action_release("rotola")
	await _attendi(10)

	# meduse: le branchie si aprono e cadono le meduse
	await _fino_a_stato(m, "meduse", 400)
	await _attendi(150)
	_verifica("durante le meduse le branchie sono aperte", m.branchie_aperte, m.branchie_aperte)
	var meduse := 0
	for c in root.get_tree().get_nodes_in_group("boss_pezzo"):
		if c.get("specie") == "medusa":
			meduse += 1
	_verifica("la Manta lascia cadere le meduse", meduse >= 3, meduse)
	v0 = m.vita
	m.ferisci(5, "branchie")
	_verifica("le branchie aperte subiscono il colpo", m.vita == v0 - 5, m.vita)
	# un colpo vero: Rosa di schegge in diagonale verso le branchie
	nives._invulnerabile = 999.0
	Partita.livelli_armi["rosa"] = 5
	var bx: float = m.branchie_globali().x / U
	await _metti_qui(Vector2(bx - 4.0, 14.1))
	v0 = m.vita
	Input.action_press("mira_ferma"); Input.action_press("su"); Input.action_press("destra"); Input.action_press("sparo")
	await _attendi(50)
	Input.action_release("sparo"); Input.action_release("destra"); Input.action_release("su"); Input.action_release("mira_ferma")
	_verifica("sparando in diagonale si colpiscono le branchie", m.vita < v0 or not m.branchie_aperte, [v0, m.vita, m.stato])

	# battito: vento fortissimo verso il bordo e dardi
	await _fino_a_stato(m, "battito", 500)
	_verifica("terza mossa: battito d'ali", m.stato == "battito", m.stato)
	await _attendi(80)
	_verifica("il battito d'ali spinge Nives", absf(nives.vento) > 12.0 * U or liv.bufera.al_riparo(nives.global_position), nives.vento)
	_verifica("durante il battito le branchie sono aperte", m.branchie_aperte, m.branchie_aperte)
	await _attendi(70)
	_verifica("il battito lancia dardi di sabbia", root.get_tree().get_nodes_in_group("proiettile_nemico").size() > 0 or m.stato != "battito", m.stato)
	# dietro il parapetto non soffia
	var dietro := Vector2(577.5 * U, -14.05 * U)
	_verifica("dietro il parapetto si è al riparo", liv.bufera.al_riparo(dietro), dietro)
	await _fino_a_stato(m, "attesa", 400)
	_verifica("finito il battito il vento extra si ferma", liv.bufera.spinta_extra == 0.0, liv.bufera.spinta_extra)

	# metà vita: furia
	m.vita = VITA_META(m) + 1
	m.branchie_aperte = true
	m.ferisci(2, "branchie")
	_verifica("sotto metà vita la Manta si infuria", m.furia, m.furia)

	# finite le vite: l'arena si azzera e la Manta ricomincia entrando di nuovo
	nives._invulnerabile = 0.0
	Partita.vite = 1
	Partita.energia = 1.0
	nives.ferisci(10.0, nives.global_position + Vector2(10, 0))
	await _attendi(10)
	Partita.continua()
	paused = false
	nives.riparti()
	_verifica("finite le vite la Manta sparisce", liv.boss == null and not liv.combattimento, liv.boss)
	_verifica("e il cancello si riapre", not is_instance_valid(liv._cancello), liv._cancello)
	await _metti(Vector2(560, 14.1))
	await _attendi(70)
	await _vai_a(569.0)
	m = liv.boss
	_verifica("rientrando la Manta ricompare con la vita piena", m != null and m.vita == m.vita_max, m.vita if m else null)

	# sconfitta
	await _fino_a_stato(m, "attesa", 300)
	m.branchie_aperte = true
	m.ferisci(m.vita, "branchie")
	_verifica("a vita zero la Manta si sgretola", m.stato == "sconfitta", m.stato)
	await _attendi(400)
	_verifica("la bufera si placa", not liv.bufera.attiva and liv.bufera.intensita < 0.3, liv.bufera.intensita)
	_verifica("il livello è superato", Partita.stato == Partita.Stato.VINTO, Partita.stato)


func VITA_META(m: Node) -> int:
	return int(m.VITA / 2)


# --- Utilità ---

func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _metti(p: Vector2) -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)
	await _attendi(2)
	if nives.raccolta and nives.puo_alzarsi():
		nives._alzati()
	Partita.nuova_partita()
	await _metti_qui(p)


func _metti_qui(p: Vector2) -> void:
	nives.global_position = Vector2(p.x * U, -p.y * U)
	nives.velocity = Vector2.ZERO
	nives.velocita_rotola = 0.0
	nives.punto_ripartenza = nives.global_position
	await _attendi(6)


func _fino_a_stato(m: Node, s: String, frame: int) -> void:
	for i in frame:
		if not is_instance_valid(m) or m.stato == s:
			return
		await physics_frame


func _fino_a(x: float) -> void:
	for i in 600:
		if (Input.is_action_pressed("destra") and P().x >= x) or (Input.is_action_pressed("sinistra") and P().x <= x):
			return
		await physics_frame


func _vai_a(x: float) -> void:
	var lato := "destra" if x > P().x else "sinistra"
	Input.action_press(lato)
	await _fino_a(x)
	Input.action_release(lato)
	await _attendi(10)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame
	while root.get_node("Partita").stato == 5:  # CADUTA: Nives si accascia, poi riparte dalla lanterna
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
