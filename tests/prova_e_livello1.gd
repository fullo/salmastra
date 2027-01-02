extends SceneTree
## Prove del livello 1 del bioma E («I Tetti Sepolti») e del Battitore d'Ore.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_e_livello1.gd
## PARTE=percorso|segreti|boss per una parte sola (si possono lanciare insieme).
## SFIDA=n PROFILO=negato|medio|esperto: gioca lo scontro vero col seme n, con i riflessi e gli errori di una
## persona; serve a tarare la difficoltà.
## PARTE=nemici (SENZA_SPARO=1 per non sparare): la stessa corsa coi nemici svegli, sparando sempre dritto; dice dove si perde energia.

const U := 29.0
const TASTI := ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]
var falliti := 0
var liv: Node2D
var nives: CharacterBody2D
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/e_livello1.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	var parte := OS.get_environment("PARTE")
	if OS.has_environment("SFIDA"):
		await _sfida(int(OS.get_environment("SFIDA")), OS.get_environment("PROFILO"))
		quit()
		return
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
	_verifica("ci sono i quattro nemici comuni del bioma", specie.size() == 4, specie.keys())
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
	if fermo > 0: print("       ferma a ", P(), " ruote ", liv.ruota_ponte.carica, " ", liv.ponte._k, " ", liv.montacarichi._k, " ", liv.ponte._meta)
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
		_tasto("sparo", not OS.has_environment("SENZA_SPARO") and not (P().x > 266.0 and P().x < 276.0))
		await physics_frame
		t += 1
		if Partita.energia < energia or Partita.vite < vite:
			print("       colpita a x %.0f y %.0f: energia %.0f, vite %d" % [P().x, P().y, Partita.energia, Partita.vite])
		energia = Partita.energia
		vite = Partita.vite
	_rilascia()
	_verifica("si arriva in fondo anche coi nemici", P().x >= 396.0, [P(), Partita.vite])


func _raggio(da: Vector2, a: Vector2) -> bool:
	return not nives.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(da, a, 1 | 8)).is_empty()


## Le due ruote: ci si corre dentro a sfera, poi si aspetta il ponte o il montacarichi. Vero se sta aspettando.
func _ruote() -> bool:
	var x := P().x
	for r in [liv.ruota_ponte, liv.ruota_montacarichi]:
		var rx: float = r.global_position.x / U
		if x > rx - 2.5 and x < rx + 0.4 and r.carica < 1.0 and P().y > r.global_position.y / -U - 0.6 and not _fatte.has(r):
			_tasto("salto", false)
			_tasto("destra", true)
			_tasto("rotola", true)
			return true
		if r.carica >= 1.0:
			_fatte[r] = true
	if x > 124.5 and x < 128.0 and liv.ponte._k < 0.99:
		_rilascia()
		return true
	var m: Node2D = liv.montacarichi
	if x > 298.6 and x < 299.8 and m._k < 0.95 and m._k <= m._meta:  # aspetta che arrivi in basso
		_rilascia()
		return true
	if x > 303.0 and x < 306.0 and absf(P().y + m.position.y / U) < 0.3 and m._k > 0.02:
		_rilascia()
		return true
	return false


var _fatte := {}


## Guida automatica: corre a destra, salta i vuoti e i gradini, si raccoglie nelle strettoie.
func _guida() -> void:
	var p := nives.global_position
	if _ruote():
		return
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
	_verifica("il livello ha 7 segreti e 3 lanterne col premio", tutti.size() == 7 and Partita.segreti_totali == 10, [tutti.size(), Partita.segreti_totali])
	_verifica("nel livello si assembla la Calamita", Partita.armi_da_assemblare == ["calamita"], Partita.armi_da_assemblare)
	for c in get_nodes_in_group("creatura"):
		c.process_mode = Node.PROCESS_MODE_DISABLED
		c.collision_layer = 0
	# 1. il tetto rotto cede, si cade nella soffitta e se ne esce
	await _porta(59, 2.7)
	await _attendi(70)
	await _tieni(["sinistra"], 60)
	_trovato("e1_soffitta")
	await _porta(59, -1.2)
	await _tieni(["salto"], 18)
	await _attendi(4)
	await _tieni(["salto"], 14)
	await _tieni(["destra"], 40)
	_verifica("dalla soffitta si risale", P().y > 2.3, P())
	# 2. il balcone: col ponte giù non si vede, col ponte su è appena sotto l'orlo
	liv.ruota_ponte.carica = 1.0
	liv.ruota_ponte.bloccata = true
	liv.ruota_ponte.mossa.emit(1.0)
	await _attendi(80)
	await _porta(127.0, 3.4)
	_verifica("il ponte arriva al piano della terrazza", absf(liv.ponte.position.y + 3.4 * U) < 1.0, liv.ponte.position)
	await _porta(131.0, 3.4)
	await _tieni(["sinistra"], 14)
	await _tieni(["destra"], 60)
	_trovato("e1_balcone")
	await _tieni(["sinistra"], 46)
	await _tieni(["salto", "sinistra"], 18)
	await _attendi(3)
	await _tieni(["salto"], 14)
	await _tieni(["sinistra"], 40)
	_verifica("dal balcone si torna su", P().y > 3.2 and Partita.vite == 3, P())
	# 3. la cupola si sfonda col colpo a terra
	await _porta(167, 6)
	Input.action_press("rotola")
	await _attendi(6)
	await _tieni(["salto"], 4)
	Input.action_press("rotola")
	await _attendi(12)
	await _tieni(["giu"], 4)
	await _attendi(50)
	Input.action_release("rotola")
	await _tieni(["destra"], 50)
	_trovato("e1_cupola")
	_verifica("tre pezzi ricompongono la Calamita, già al terzo segreto", Partita.possiede("calamita"), Partita.pezzi)
	await _porta(167, 2.2)
	await _tieni(["salto"], 18)
	await _attendi(4)
	await _tieni(["salto"], 14)
	await _tieni(["destra"], 40)
	_verifica("dalla cupola si risale", P().y > 4.0, P())
	# 4. il fianco falso della torre dell'orologio
	await _porta(270.6, 9.6)
	await _tieni(["sparo"], 150)
	await _tieni(["salto", "destra"], 14)
	await _tieni(["destra"], 70)
	_trovato("e1_quadrante")
	# 5. la ruota tenuta oltre il necessario
	await _porta(294.5, 6.6)
	await _tieni(["rotola", "destra"], 60 * 5)
	_rilascia()
	await _attendi(60 * 7)
	await _porta(306, 3.4)
	await _tieni(["destra"], 80)
	_trovato("e1_oltre_la_ruota")
	await _porta(302, 3.4)
	await _tieni(["salto"], 18)
	await _attendi(4)
	await _tieni(["salto", "sinistra"], 14)
	await _tieni(["sinistra"], 30)
	_verifica("dal pozzo del montacarichi si torna alla ruota", P().y > 6.3, P())
	# 6. la saracinesca
	await _porta(369.5, liv.ARENA_Y)
	await _tieni(["destra"], 60)
	_verifica("senza Calamita la saracinesca è chiusa", P().x < 374.0, P())
	await _porta(369.5, liv.ARENA_Y)
	Partita.arma = "calamita"
	for i in 6:
		await _tieni(["sparo"], 30)
	await _attendi(90)
	await _tieni(["destra"], 110)
	_trovato("e1_saracinesca")
	# le lanterne: nessuna è a portata di mano, tutte sono a portata della Torcia
	for l in get_nodes_in_group("lanterna_segreta"):
		print("       lanterna segreta a ", l.global_position / Vector2(U, -U))


func _trovato(id: String) -> void:
	_verifica("segreto %s raggiunto coi comandi" % id, Partita.segreti_livello.has(id), P())


# --- Il Battitore d'Ore ------------------------------------------------------------------------------

func _boss() -> void:
	Partita.nuova_partita()
	await _porta(liv.ARENA_X0 + 2.0, liv.ARENA_Y)
	await _attendi(20)
	var boss = liv.boss
	_verifica("entrando nella cella si sveglia il Battitore", liv.combattimento and boss and boss.stato != "dorme", boss)
	nives._invulnerabile = 9999.0
	nives.set_physics_process(false)
	var visti := {}
	for i in 60 * 40:
		await physics_frame
		visti[boss.stato] = true
		if visti.has("rintocco") and visti.has("piantato") and boss.stato == "attesa":
			break
	_verifica("alterna martello e campana", visti.has("alza") and visti.has("piantato") and visti.has("rintocco"), visti.keys())
	boss.colpo("corazza", 9)
	_verifica("il bronzo para", boss.vita == boss.VITA, boss.vita)
	await _aspetta(boss, "piantato")
	for i in 50:
		boss.colpo("quadrante", 1)
	_verifica("a ogni apertura il quadrante regge al più 30", boss.vita == boss.VITA - 30, boss.vita)
	nives.set_physics_process(true)
	# l'anello: in piedi ferisce, a sfera passa
	for a_sfera in [false, true]:
		Partita.energia = 50.0
		nives._invulnerabile = 0.0
		boss.process_mode = Node.PROCESS_MODE_DISABLED
		for z in get_nodes_in_group("onda_campana") + get_nodes_in_group("proiettile_nemico"):
			z.queue_free()
		await _porta(liv.ARENA_X0 + 4.0, liv.ARENA_Y)
		if a_sfera:
			Input.action_press("rotola")
			await _attendi(8)
		nives._invulnerabile = 0.0
		var a = boss.Anello.new()
		a.position = nives.global_position + Vector2(200, -100)
		liv.add_child(a)
		await _attendi(70)
		_rilascia()
		_verifica("l'onda della campana %s" % ("si attraversa a sfera" if a_sfera else "ferisce chi sta in piedi"), (Partita.energia == 50.0) == a_sfera, Partita.energia)
	boss.process_mode = Node.PROCESS_MODE_INHERIT

	# finite le vite si ricomincia da capo
	nives.punto_ripartenza = Vector2(390.5 * U, -liv.ARENA_Y * U)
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
	_verifica("finite le vite, l'arena torna com'era", not liv.combattimento and is_instance_valid(liv.boss) and liv.boss.vita == liv.boss.VITA, liv.combattimento)

	# il giocatore di prova: aspetta lontano, passa l'onda a sfera, salta le pietre, colpisce il quadrante aperto
	Partita.nuova_partita()
	await _porta(liv.ARENA_X0 + 2.0, liv.ARENA_Y)
	var t := 0
	var energia: float = Partita.energia
	while not liv.vinto and t < 60 * 180 and Partita.vite > 1:
		t += 1
		_combatti()
		await physics_frame
		if Partita.energia < energia and is_instance_valid(liv.boss):
			print("       colpita durante %s: energia %.0f, distanza %.1f" % [liv.boss.stato, Partita.energia, (nives.global_position.x - liv.boss.position.x) / U])
		energia = Partita.energia
	_rilascia()
	print("       scontro: %.0f s, vite perse %d, energia rimasta %.0f" % [t / 60.0, 3 - Partita.vite, Partita.energia])
	_verifica("con la sola Rosa al primo livello lo scontro si vince", liv.vinto, [liv.boss.vita if is_instance_valid(liv.boss) else null, Partita.vite])
	_verifica("lo scontro dura fra 25 e 150 secondi", t > 60 * 25 and t < 60 * 150, t / 60.0)
	for i in 60 * 5:
		await physics_frame
		if Partita.stato == Partita.Stato.VINTO:
			break
	_verifica("sconfitto il Battitore il livello è superato", Partita.stato == Partita.Stato.VINTO, Partita.stato)


## Riflessi in fotogrammi, probabilità di sbagliare una schivata, secondi prima di capire il punto debole.
const PROFILI := {"negato": [27, 0.45, 60.0], "medio": [15, 0.2, 20.0], "esperto": [8, 0.05, 0.0]}
var _coda: Array = []
var _sbaglia := 0.0
var _anticipo := 0.0  # chi gioca prevede: decide su dove sarà quando il tasto arriva
var _sparava := false
var _capito := true
var _errore := {}  # minaccia -> la schivata è sbagliata, deciso una volta sola


func _sfida(seme: int, chi: String) -> void:
	seed(seme)
	var p: Array = PROFILI[chi if PROFILI.has(chi) else "medio"]
	_sbaglia = p[1]
	_anticipo = p[0] / 60.0
	Partita.nuova_partita()
	preload("res://tests/corredo.gd").metti(Partita)
	var vite_prima: int = Partita.vite
	nives.punto_ripartenza = Vector2(390.5 * U, -liv.ARENA_Y * U)
	nives.global_position = nives.punto_ripartenza
	var t := 0
	var danni := {}
	var energia: float = Partita.energia
	while not liv.vinto and t < 60 * int(OS.get_environment("LIMITE") if OS.has_environment("LIMITE") else "600") and Partita.stato != Partita.Stato.FINE:
		if Partita.stato != Partita.Stato.GIOCO:
			await physics_frame
			continue
		t += 1
		_capito = t / 60.0 > p[2]
		_combatti()
		_coda.append(TASTI.filter(func(k): return Input.is_action_pressed(k)))
		var ora: Array = _coda.pop_front() if _coda.size() > p[0] else []
		for k in TASTI:
			_tasto(k, k in ora)
		await physics_frame
		if Partita.energia < energia and is_instance_valid(liv.boss):
			danni[liv.boss.stato] = danni.get(liv.boss.stato, 0) + 1
			if OS.has_environment("TRACCIA"):
				print("  %.1f s, %s da %.2f s: -%.0f, x %.0f y %.0f, statua %.0f verso %.0f, vita %d, in aria %s, onde %s" % [t / 60.0, liv.boss.stato, liv.boss._t_stato, energia - Partita.energia, nives.global_position.x - liv.ARENA_X0 * U, -nives.global_position.y - liv.ARENA_Y * U, liv.boss.position.x - liv.ARENA_X0 * U, liv.boss._verso, liv.boss.vita, not nives.is_on_floor(), get_nodes_in_group("proiettile_nemico").map(func(z): return roundi(z.global_position.x - nives.global_position.x))])
		energia = Partita.energia
	_rilascia()
	print("SFIDA %s seme %d: %s in %.0f s, vite perse %d, colpita %s" % [chi, seme, "vinta" if liv.vinto else "PERSA", t / 60.0, vite_prima - Partita.vite, danni])


func _sbagliata(m: Object) -> bool:
	if not _errore.has(m.get_instance_id()):
		_errore[m.get_instance_id()] = randf() < _sbaglia
	return _errore[m.get_instance_id()]


func _combatti() -> void:
	var b = liv.boss
	if not liv.combattimento or not is_instance_valid(b):
		_rilascia()
		_tasto("destra", not liv.vinto)
		return
	var x := nives.global_position.x + nives.velocity.x * _anticipo
	var d: float = b.position.x - x
	var lato := -1.0 if d > 0.0 else 1.0
	var meta: float = x
	var spara := false
	var sfera := false
	var salta := false
	for a in get_nodes_in_group("onda_campana"):
		if _sbagliata(a):
			continue
		var r: float = (nives.global_position + Vector2(0, -20)).distance_to(a.global_position)
		sfera = sfera or (r - a.raggio > -30.0 and r - a.raggio < 75.0 + a.VELOCITA * _anticipo)
	for z in get_nodes_in_group("proiettile_nemico"):
		if _sbagliata(z):
			continue
		var dz: float = z.global_position.x + z.velocita.x * _anticipo - x
		salta = salta or (absf(dz) < 75.0 and dz * z.velocita.x < 0.0)
	match b.stato:
		"alza":  # fuori dal segno a terra, verso le spalle o più lontano
			var colpo: float = b.position.x + b._verso * b.TIRO
			if absf(x - colpo) < 125.0:
				var via := 1.0 if x > colpo else -1.0
				if colpo + via * 135.0 < (liv.ARENA_X0 + 0.8) * U or colpo + via * 135.0 > (liv.ARENA_X1 - 0.8) * U:
					via = -via  # contro la parete non c'è posto: passa dietro la statua
				meta = colpo + via * 135.0
		"piantato":
			meta = b.position.x + b._verso * 74.0
			if not _capito:
				meta = b.position.x + b._verso * 150.0
			spara = absf(x - meta) < (34.0 if _sparava else 14.0)
			if spara:
				meta = x
		"stride", "carica":
			sfera = sfera or absf(d) < 4.0 * U
		"avvicina", "attesa", "alla_campana":
			if absf(d) < 5.0 * U:
				meta = b.position.x + lato * 6.0 * U
	_sparava = spara
	meta = clampf(meta, (liv.ARENA_X0 + 0.8) * U, (liv.ARENA_X1 - 0.8) * U)
	if spara:
		nives.verso = -int(b._verso)
	_tasto("destra", meta > x + 6.0 or spara and nives.verso > 0)
	_tasto("sinistra", meta < x - 6.0 or spara and nives.verso < 0)
	_tasto("su", spara)
	_tasto("mira_ferma", spara)
	_tasto("sparo", spara)
	_tasto("rotola", sfera)
	if salta and not sfera:
		if nives.is_on_floor():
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
