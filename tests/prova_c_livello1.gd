extends SceneTree
## Prove del livello 1 del bioma C («La Gola Buia») e dell'Opilione delle Volte.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_c_livello1.gd
## PARTE=percorso|segreti|boss per una parte sola (si possono lanciare insieme).
## PARTE=nemici: la stessa corsa coi nemici svegli, sparando sempre dritto; dice dove si perde energia.

const U := 29.0
const TASTI := ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]
var falliti := 0
var liv: Node2D
var nives: CharacterBody2D
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/c_livello1.tscn").instantiate()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	var parte := OS.get_environment("PARTE")
	if parte in ["", "percorso"]:
		await _percorso()
	if parte == "nemici":
		await _nemici()
	if parte in ["", "segreti"]:
		await _segreti()
	if parte in ["", "boss"]:
		await _boss()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "NO", falliti])
	quit(1 if falliti > 0 else 0)


# --- Il percorso si fa dall'inizio all'arena coi soli comandi di base ---------------------------

func _percorso() -> void:
	var creature := get_nodes_in_group("creatura")
	var specie := {}
	for c in creature:
		specie[c.specie] = true
	_verifica("ci sono i tre nemici comuni del bioma", specie.size() == 3, specie.keys())
	var lanterne: Array = liv.get_children().filter(func(n): return n.get_script() == load("res://scripts/salvataggio.gd"))
	_verifica("ci sono almeno 8 lanterne", lanterne.size() >= 8, lanterne.size())
	for c in creature:  # qui si misura solo il terreno
		c.process_mode = Node.PROCESS_MODE_DISABLED
		c.collision_layer = 0
	for s in get_nodes_in_group("stalattite"):
		s.process_mode = Node.PROCESS_MODE_DISABLED
	var massimo := -100.0
	var fermo := 0
	while P().x < 404.0 and fermo < 60 * 8:
		_guida()
		await physics_frame
		fermo += 1
		if P().x > massimo + 0.5:
			massimo = P().x
			fermo = 0
	_rilascia()
	_verifica("dall'ingresso all'arena si arriva con corsa, salti e sfera", P().x >= 404.0, P())
	_verifica("il percorso non costringe a cadere", Partita.vite == 3, Partita.vite)
	if fermo > 0: print("       ferma a ", P())
	print("       tempo del percorso senza nemici: %.0f s" % (900.0 - Partita.tempo))


## Chi corre a testa bassa sparando non deve morire più di qualche volta: misura, non schivata.
func _nemici() -> void:
	var energia: float = Partita.energia
	var vite: int = Partita.vite
	var t := 0
	Input.action_press("sparo")
	while P().x < 404.0 and t < 60 * 150 and Partita.vite > 0:
		_guida()
		# vicino alle pareti false non spara, altrimenti finisce nei vicoli ciechi dei segreti
		_tasto("sparo", not (P().x > 34.0 and P().x < 50.0))
		await physics_frame
		t += 1
		if Partita.energia < energia or Partita.vite < vite:
			print("       colpita a x %.0f y %.0f: energia %.0f, vite %d" % [P().x, P().y, Partita.energia, Partita.vite])
		energia = Partita.energia
		vite = Partita.vite
	_rilascia()
	_verifica("si arriva in fondo anche coi nemici", P().x >= 404.0, [P(), Partita.vite])


func _raggio(da: Vector2, a: Vector2) -> bool:
	return not nives.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(da, a, 1)).is_empty()


## Guida automatica: corre a destra, salta i vuoti e i gradini, si raccoglie nelle strettoie.
func _guida() -> void:
	var p := nives.global_position
	Input.action_press("destra")
	var basso := _raggio(p + Vector2(0, -46), p + Vector2(1.3 * U, -46)) and not _raggio(p + Vector2(0, -14), p + Vector2(3.0 * U, -14)) \
		and _raggio(p + Vector2(0, -4.4 * U), p + Vector2(2.5 * U, -4.4 * U))  # se sopra si passa, meglio scavalcare
	var sotto: bool = nives.raccolta and _raggio(p + Vector2(0, -20), p + Vector2(0, -60))
	if basso or sotto:
		Input.action_press("rotola")
		Input.action_release("salto")
		return
	Input.action_release("rotola")
	var muro := _raggio(p + Vector2(0, -20), p + Vector2(1.2 * U, -20)) and _raggio(p + Vector2(0, -34), p + Vector2(1.3 * U, -34))
	var vuoto := not _raggio(p + Vector2(0.45 * U, -10), p + Vector2(0.45 * U, 2.5 * U))
	if nives.is_on_floor():
		if Input.is_action_pressed("salto"):
			Input.action_release("salto")
		elif muro or vuoto:
			Input.action_press("salto")
	elif nives.velocity.y > (-110.0 if muro else -30.0):
		# in discesa: se sotto e davanti non c'è appoggio, il secondo salto
		var appoggio := false
		for k in 6:
			var x := p + Vector2(k * 0.5 * U, -8)
			appoggio = appoggio or _raggio(x, x + Vector2(0, (0.8 + k * 0.7) * U))
		if muro or not appoggio:
			if Input.is_action_pressed("salto"):
				Input.action_release("salto")
			else:
				Input.action_press("salto")


# --- Segreti ---------------------------------------------------------------------------------------

func _segreti() -> void:
	var tutti := get_nodes_in_group("segreto").filter(func(n): return not n.is_in_group("solo_ripartenza"))
	_verifica("il livello ha almeno 5 segreti", tutti.size() >= 5 and Partita.segreti_totali == tutti.size() + 4, tutti.size())
	_verifica("nel livello si assembla l'Eco", Partita.armi_da_assemblare == ["eco"], Partita.armi_da_assemblare)
	for c in get_nodes_in_group("creatura"):
		c.process_mode = Node.PROCESS_MODE_DISABLED
		c.collision_layer = 0
	for s in get_nodes_in_group("stalattite"):
		s.process_mode = Node.PROCESS_MODE_DISABLED

	# 1. il fronte falso del gradino cede ai colpi
	await _porta(41, -3)
	await _tieni(["sparo"], 150)
	await _tieni(["destra"], 60)
	_trovato("c1_gradino")
	# 2. il camino: dalla cornice, da una parete all'altra
	await _porta(86.8, 3.6)
	Input.action_press("destra")
	for i in 500:
		if P().y > 11.0 and nives.is_on_floor():
			break
		# salta dalla parete a cui è appoggiata, verso l'altra
		if nives.is_on_floor() or nives.is_on_wall():
			var a_destra := P().x > 87.5
			Input.action_release("salto")
			await physics_frame
			Input.action_press("salto")
			if not nives.is_on_floor() and P().y < 10.2:
				Input.action_release("destra" if a_destra else "sinistra")
				Input.action_press("sinistra" if a_destra else "destra")
			await _attendi(12)
		if P().y > 10.2:
			Input.action_release("sinistra")
			Input.action_press("destra")
		await physics_frame
	await _attendi(60)
	_rilascia()
	_trovato("c1_camino")
	# 3. il cunicolo sotto il lastrone, a sfera
	await _porta(130.2, -5)
	await _tieni(["rotola"], 20)
	await _tieni(["rotola", "destra"], 150)
	_trovato("c1_cunicolo")
	# 4. il pilastro cavo: dalla cornice, colpi e poi un salto dentro
	await _porta(234.5, -6.2)
	Input.action_press("destra")
	await _attendi(4)
	Input.action_release("destra")
	await _tieni(["sparo"], 150)
	Input.action_press("destra")
	await _attendi(6)
	await _tieni(["salto"], 7)
	Input.action_press("destra")
	await _attendi(70)
	_rilascia()
	_trovato("c1_pilastro_cavo")
	# 5. la cornice sotto l'orlo, poi si torna su col doppio salto
	await _porta(269.3, -10)
	await _tieni(["destra"], 14)
	await _tieni(["sinistra"], 40)
	_trovato("c1_sotto_l_orlo")
	_verifica("tre pezzi ricompongono l'Eco, già al quarto segreto", Partita.possiede("eco"), Partita.pezzi)
	Input.action_press("destra")
	await _attendi(8)
	await _tieni(["salto", "destra"], 16)
	Input.action_press("destra")
	await _attendi(2)
	await _tieni(["salto", "destra"], 40)
	await _tieni(["destra"], 30)
	_verifica("dalla cornice sotto l'orlo si torna sul percorso", P().y > -10.3 and Partita.vite == 3, P())
	# 6. il pavimento crepato e l'uscita
	await _porta(368.3, 0)
	Input.action_press("rotola")
	await _attendi(6)
	await _tieni(["salto"], 4)
	Input.action_press("rotola")
	await _attendi(12)
	Input.action_press("giu")
	await _attendi(4)
	Input.action_release("giu")
	await _attendi(50)
	Input.action_release("rotola")
	await _tieni(["destra"], 70)
	_trovato("c1_sotto_il_pavimento")
	await _porta(366.7, -2.5)
	await _tieni(["salto"], 16)
	await _attendi(2)
	await _tieni(["salto"], 14)
	await _tieni(["destra"], 50)
	_verifica("dalla camera sotto il pavimento si risale", P().y > -0.3, P())


func _trovato(id: String) -> void:
	_verifica("segreto %s raggiunto coi comandi" % id, Partita.segreti_livello.has(id), P())


# --- L'Opilione --------------------------------------------------------------------------------------

func _boss() -> void:
	Partita.nuova_partita()
	Partita.armi_possedute = ["rosa", "dischi"]
	Partita.arma = "rosa"
	await _porta(liv.ARENA_X0 + 3.0, liv.ARENA_Y)
	await _attendi(20)
	var boss = liv.boss
	_verifica("entrando nell'arena si sveglia l'Opilione", liv.combattimento and boss and boss.stato != "dorme", boss)
	nives.set_physics_process(false)
	nives._invulnerabile = 9999.0
	nives.position.x = (liv.ARENA_X0 + 6.0) * U
	var visti := {}
	var scivola := 0.0
	var tese := 0.0
	var prima := {}
	for i in 60 * 45:
		await physics_frame
		visti[boss.stato] = true
		for z in boss._zampe:
			if z.t >= 1.0 and prima.has(z) and prima[z][1] >= 1.0:
				scivola = maxf(scivola, z.punta.distance_to(prima[z][0]))
			tese = maxf(tese, z.punta.distance_to(boss.position))
			prima[z] = [z.punta, z.t]
		if visti.has("passeggia") and visti.has("scuote") and boss.stato == "volta":
			break
	_verifica("alterna lance, stalattiti e passeggiata", visti.has("piantato") and visti.has("scuote") and visti.has("passeggia"), visti.keys())
	_verifica("le zampe poggiate non strisciano mai", scivola < 0.01, scivola)
	_verifica("le zampe non si stirano oltre misura", tese < 330.0, tese)
	boss.colpo("cristallo", 5)
	_verifica("sulla volta il cristallo non è a tiro", boss.vita == boss.VITA, boss.vita)
	await _aspetta(boss, "piantato")
	boss.colpo("guscio", 9)
	_verifica("il guscio para", boss.vita == boss.VITA, boss.vita)
	for i in 50:
		boss.colpo("cristallo", 1)
	_verifica("a ogni discesa il cristallo regge al più 30", boss.vita == boss.VITA - 30, boss.vita)

	# finite le vite si ricomincia da capo
	nives.set_physics_process(true)
	nives._invulnerabile = 0.0
	nives.punto_ripartenza = Vector2(398 * U, -4 * U)
	Partita.vite = 1
	for i in 8:
		nives._invulnerabile = 0.0
		nives.ferisci(200.0, nives.global_position)
		await _attendi(5)
		if Partita.vite < 3:
			break
	await _attendi(150)
	while Partita.stato == Partita.Stato.CADUTA:
		await physics_frame
	Partita.continua()
	paused = false
	nives.riparti()
	await _attendi(5)
	_verifica("finite le vite, l'arena torna com'era", not liv.combattimento and is_instance_valid(liv.boss) and liv.boss.vita == boss.VITA if is_instance_valid(boss) else not liv.combattimento, liv.combattimento)

	# il giocatore di prova: corre via dai segni, poi spara in alto sotto il cristallo
	Partita.nuova_partita()
	Partita.armi_possedute = ["rosa", "dischi"]
	Partita.arma = "rosa"
	await _porta(liv.ARENA_X0 + 3.0, liv.ARENA_Y)
	var t := 0
	while not liv.vinto and t < 60 * 180 and Partita.vite > 1:
		t += 1
		_combatti()
		await physics_frame
	_rilascia()
	print("       scontro: %.0f s, vite perse %d, energia rimasta %.0f" % [t / 60.0, 3 - Partita.vite, Partita.energia])
	_verifica("con la sola Rosa al primo livello lo scontro si vince", liv.vinto, [liv.boss.vita if is_instance_valid(liv.boss) else null, Partita.vite])
	_verifica("lo scontro dura fra 25 e 150 secondi", t > 60 * 25 and t < 60 * 150, t / 60.0)
	for i in 60 * 5:
		await physics_frame
		if Partita.stato == Partita.Stato.VINTO:
			break
	_verifica("sconfitto l'Opilione il livello è superato", Partita.stato == Partita.Stato.VINTO, Partita.stato)


func _combatti() -> void:
	var b = liv.boss
	if not is_instance_valid(b):
		return
	if not liv.combattimento:
		_rilascia()
		Input.action_press("destra")
		return
	var x := nives.global_position.x
	var meta := x
	var su := false
	match b.stato:
		"mira":
			# fra le due lance interne c'è posto: proprio sotto il corpo
			meta = b.position.x
		"piantato":
			meta = b.position.x + 6.0
			su = absf(x - meta) < 10.0
		"passeggia", "scende":
			meta = b.position.x + 6.0 if absf(b.position.x - x) < 200.0 else x
			su = absf(x - meta) < 10.0
	var pericoli := []
	for s in get_nodes_in_group("stalattite"):
		if s.subito and s.stato in ["trema", "cade"]:
			pericoli.append(s.global_position.x)
	if b.stato in ["scuote", "volta"] and not pericoli.is_empty():
		var meglio := -1.0
		for k in range(-6, 7):
			var c: float = clampf(x + k * 20.0, b.x_sinistra + 30.0, b.x_destra - 30.0)
			var d := 999.0
			for q in pericoli:
				d = minf(d, absf(q - c))
			if minf(d, 40.0) - absf(k) * 0.5 > meglio:
				meglio = minf(d, 40.0) - absf(k) * 0.5
				meta = c
	_tasto("destra", meta > x + 8.0)
	_tasto("sinistra", meta < x - 8.0)
	_tasto("su", su)
	_tasto("mira_ferma", su)
	_tasto("sparo", su)


func _tasto(a: String, si: bool) -> void:
	if si:
		Input.action_press(a)
	else:
		Input.action_release(a)


func _aspetta(boss, stato: String) -> void:
	for i in 60 * 20:
		if boss.stato == stato:
			return
		await physics_frame


# --- Utilità --------------------------------------------------------------------------------------------

func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _porta(x: float, y: float) -> void:
	_rilascia()
	if nives.raccolta:
		nives._alzati()
	nives.global_position = Vector2(x * U, -y * U - 1)
	nives.velocity = Vector2.ZERO
	nives.verso = 1
	nives.punto_ripartenza = nives.global_position
	await _attendi(12)


func _tieni(tasti: Array, frame: int) -> void:
	for a in tasti:
		Input.action_press(a)
	await _attendi(frame)
	for a in tasti:
		Input.action_release(a)
	await _attendi(1)


func _rilascia() -> void:
	for a in TASTI:
		Input.action_release(a)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, dato = null) -> void:
	if not ok:
		falliti += 1
	print(("  ok   " if ok else "  NO   ") + nome + ("" if ok else "   -> " + str(dato)))
