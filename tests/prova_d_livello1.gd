extends SceneTree
## Prove del livello 1 del bioma D («Le Dune Lucide») e del Formicaleone.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_d_livello1.gd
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
	liv = load("res://scenes/d_livello1.tscn").instantiate()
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
	var massimo := -100.0
	var fermo := 0
	while P().x < 396.0 and fermo < 60 * 8:
		_guida()
		await physics_frame
		fermo += 1
		if P().x > massimo + 0.5:
			massimo = P().x
			fermo = 0
	_rilascia()
	_verifica("dall'ingresso all'arena si arriva con corsa, salti e sfera", P().x >= 396.0, P())
	_verifica("il percorso non costringe a cadere", Partita.vite == 3, Partita.vite)
	if fermo > 0: print("       ferma a ", P())
	print("       tempo del percorso senza nemici: %.0f s" % (900.0 - Partita.tempo))


## Chi corre a testa bassa sparando non deve morire più di qualche volta: misura, non schivata.
func _nemici() -> void:
	var energia: float = Partita.energia
	var vite: int = Partita.vite
	var t := 0
	Input.action_press("sparo")
	while P().x < 396.0 and t < 60 * 150 and Partita.vite > 0:
		_guida()
		# vicino alle pareti false non spara, altrimenti finisce nei vicoli ciechi dei segreti
		_tasto("sparo", not (P().x > 46.0 and P().x < 62.0))
		await physics_frame
		t += 1
		if Partita.energia < energia or Partita.vite < vite:
			print("       colpita a x %.0f y %.0f: energia %.0f, vite %d" % [P().x, P().y, Partita.energia, Partita.vite])
		energia = Partita.energia
		vite = Partita.vite
	_rilascia()
	_verifica("si arriva in fondo anche coi nemici", P().x >= 396.0, [P(), Partita.vite])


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
	var tutti := get_nodes_in_group("segreto")
	_verifica("il livello ha almeno 5 segreti", tutti.size() >= 5 and Partita.segreti_totali == tutti.size() + 3, tutti.size())
	_verifica("nel livello si assembla la Folgore", Partita.armi_da_assemblare == ["folgore"], Partita.armi_da_assemblare)
	for c in get_nodes_in_group("creatura"):
		c.process_mode = Node.PROCESS_MODE_DISABLED
		c.collision_layer = 0
	# 1. il fronte falso del gradino cede ai colpi
	await _porta(54, -3)
	await _tieni(["sparo"], 150)
	await _tieni(["destra"], 90)
	_trovato("d1_gradino")
	# 2. la lastra sotto l'orlo, poi si torna su
	liv.raffiche.ferme = true
	await _porta(117.0, 0)
	await _tieni(["destra"], 22)
	await _tieni(["sinistra"], 45)
	_trovato("d1_sotto_l_orlo")
	await _tieni(["salto", "destra"], 16)
	await _tieni(["salto", "destra"], 40)
	await _tieni(["destra"], 30)
	_verifica("dalla lastra sotto l'orlo si torna sul percorso", P().y > -0.3 and Partita.vite == 3, P())
	# 3. il salto lungo: senza vento non basta, col vento sì
	await _salto_lungo()
	_verifica("senza vento la mensola non si raggiunge", not Partita.segreti_livello.has("d1_salto_col_vento"), P())
	liv.raffiche.ferme = false
	await _porta(245.0, 6.9)
	while liv.raffiche.intensita < 0.95:
		nives.global_position.x = 245.2 * U
		nives.velocity.x = 0.0
		await physics_frame
	await _salto_lungo(false)
	_trovato("d1_salto_col_vento")
	_verifica("tre pezzi ricompongono la Folgore, già al terzo segreto", Partita.possiede("folgore"), Partita.pezzi)
	# 4. il vetro incrinato e l'uscita
	await _porta(349.0, -5)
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
	_trovato("d1_sotto_il_vetro")
	await _porta(347.7, -7.5)
	await _tieni(["salto"], 16)
	await _attendi(2)
	await _tieni(["salto"], 14)
	await _tieni(["destra"], 50)
	_verifica("dalla camera sotto il vetro si risale", P().y > -5.3, P())
	# 5. la porta di folgorite
	await _porta(356.5, -5)
	Partita.arma = "folgore"
	await _tieni(["sparo"], 4)
	await _attendi(60)
	await _tieni(["destra"], 60)
	_trovato("d1_porta_di_folgore")
	# 6. il cunicolo sotto il lastrone, a sfera
	await _porta(371.0, -5)
	await _tieni(["rotola"], 20)
	await _tieni(["rotola", "destra"], 150)
	_trovato("d1_cunicolo")


## Rincorsa sulla lastra alta e doppio salto verso destra.
func _salto_lungo(porta := true) -> void:
	if porta:
		await _porta(245.2, 6.9)
	Input.action_press("destra")
	while P().x < 249.4:
		await physics_frame
	await _tieni(["salto", "destra"], 24)
	Input.action_press("destra")
	await _attendi(4)
	await _tieni(["salto", "destra"], 3)
	Input.action_press("destra")
	for i in 80:
		if nives.is_on_floor():
			break
		await physics_frame
	await _attendi(14)
	_rilascia()


func _trovato(id: String) -> void:
	_verifica("segreto %s raggiunto coi comandi" % id, Partita.segreti_livello.has(id), P())


# --- Il Formicaleone --------------------------------------------------------------------------------------

func _boss() -> void:
	Partita.nuova_partita()
	await _porta(liv.ARENA_X0 + 2.0, liv.ORLO)
	await _attendi(20)
	var boss = liv.boss
	_verifica("entrando nell'arena si sveglia il Formicaleone", liv.combattimento and boss and boss.stato != "dorme", boss)
	nives._invulnerabile = 9999.0
	# la sabbia trascina, ma correndo se ne esce
	await _aspetta(boss, "attesa")
	nives.global_position = Vector2((liv.ARENA_X0 + 5.0) * U, -(liv.ORLO + 0.2) * U)
	var da := P().x
	await _attendi(40)
	_verifica("la sabbia trascina verso il centro", P().x > da + 1.0, P().x - da)
	da = P().x
	Input.action_press("sinistra")
	await _attendi(40)
	Input.action_release("sinistra")
	_verifica("correndo in salita se ne esce", P().x < da - 1.0, P().x - da)
	nives.set_physics_process(false)
	nives.global_position = Vector2((liv.ARENA_X0 + 1.5) * U, -liv.ORLO * U)
	var visti := {}
	for i in 60 * 30:
		await physics_frame
		visti[boss.stato] = true
		if visti.has("ritorno") and boss.stato == "attesa":
			break
	_verifica("alterna lancio, preavviso, scatto e ritorno", visti.has("lancio") and visti.has("prepara") and visti.has("scatto") and visti.has("disteso"), visti.keys())
	_verifica("torna esattamente nella tana", boss.position == boss._tana, boss.position)
	boss.colpo("corazza", 9)
	_verifica("la corazza para", boss.vita == boss.VITA, boss.vita)
	await _aspetta(boss, "disteso")
	for i in 50:
		boss.colpo("sacca", 1)
	_verifica("a ogni uscita la sacca regge al più 30", boss.vita == boss.VITA - 30, boss.vita)

	# finite le vite si ricomincia da capo
	nives.set_physics_process(true)
	nives.punto_ripartenza = Vector2(388 * U, -liv.ORLO * U)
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
	_verifica("finite le vite, l'arena torna com'era", not liv.combattimento and is_instance_valid(liv.boss) and liv.boss.vita == liv.boss.VITA and liv.raffiche.spinta_extra == 0.0, liv.combattimento)

	# il giocatore di prova: sta sul bordo, evita i segni, salta lo scatto e spara alla sacca
	Partita.nuova_partita()
	await _porta(liv.ARENA_X0 + 2.0, liv.ORLO)
	var t := 0
	var energia: float = Partita.energia
	while not liv.vinto and t < 60 * 180 and Partita.vite > 1:
		t += 1
		_combatti()
		await physics_frame
		if Partita.energia < energia and is_instance_valid(liv.boss):
			print("       colpita durante %s: energia %.0f" % [liv.boss.stato, Partita.energia])
		energia = Partita.energia
	_rilascia()
	print("       scontro: %.0f s, vite perse %d, energia rimasta %.0f" % [t / 60.0, 3 - Partita.vite, Partita.energia])
	_verifica("con la sola Rosa al primo livello lo scontro si vince", liv.vinto, [liv.boss.vita if is_instance_valid(liv.boss) else null, Partita.vite])
	_verifica("lo scontro dura fra 25 e 150 secondi", t > 60 * 25 and t < 60 * 150, t / 60.0)
	for i in 60 * 5:
		await physics_frame
		if Partita.stato == Partita.Stato.VINTO:
			break
	_verifica("sconfitto il Formicaleone il livello è superato", Partita.stato == Partita.Stato.VINTO, Partita.stato)


var D := float(OS.get_environment("DIST")) if OS.has_environment("DIST") else 2.2


func _combatti() -> void:
	var b = liv.boss
	if not is_instance_valid(b):
		return
	if not liv.combattimento:
		_rilascia()
		Input.action_press("destra")
		return
	var x := nives.global_position.x
	var lato := -1.0 if x < b._tana.x else 1.0
	var meta: float = b._tana.x + lato * 8.6 * U  # quasi in cima al pendio
	var spara := false
	var salta := false
	var su := false
	match b.stato:
		"scatto":
			var d := absf(b.position.x - x)
			meta = b._tana.x  # gli passa sopra
			salta = d < 6.5 * U
		"disteso":
			var dietro: float = b.position.x + (14.0 * -b._verso)
			meta = dietro + (D * U if x > dietro else -D * U)
			spara = absf(x - meta) < 0.6 * U
			su = spara
			if spara:
				nives.verso = 1 if dietro > x else -1
		_:
			for z in get_nodes_in_group("proiettile_nemico"):
				if z.get("segno") and absf(z.segno.x - x) < 46.0:
					meta = z.segno.x + (60.0 if z.segno.x < b.x_sinistra + 90.0 or (x > z.segno.x and z.segno.x < b.x_destra - 90.0) else -60.0)
	_tasto("destra", meta > x + 8.0 or spara and nives.verso > 0)
	_tasto("sinistra", meta < x - 8.0 or spara and nives.verso < 0)
	_tasto("su", su)
	_tasto("mira_ferma", spara)
	_tasto("sparo", spara)
	if salta:
		if nives.is_on_floor():
			_tasto("salto", not Input.is_action_pressed("salto"))
		elif nives.velocity.y > -40.0 and nives.balzo_disponibile:
			_tasto("salto", not Input.is_action_pressed("salto"))
	elif nives.is_on_floor():
		_tasto("salto", false)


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
