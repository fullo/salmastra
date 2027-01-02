extends SceneTree
## Prove del Cervo Volante di Quarzo (boss del livello 3 del bioma C): corazza, carica contro la parete,
## geode scoperto, piattaforme che risuonano, volo, vita persa, sconfitta e uscita.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_cervo.gd
## Con "-- duello [riflessi] [partite]" un giocatore simulato affronta il boss senza trucchi, con le armi
## di partenza: riflessi in secondi (0.3 il medio, 0.15 l'esperto, 0.55 il negato).

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/c_livello3.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.queue_free()
	var arg := OS.get_cmdline_user_args()
	if arg.size() > 0 and arg[0] == "duello":
		await _duelli(float(arg[1]) if arg.size() > 1 else 0.3, int(arg[2]) if arg.size() > 2 else 3)
		quit()
		return
	await _entra()
	var b: Node2D = liv.boss
	_verifica("entrando nella sala comincia lo scontro", b != null and liv.combattimento, liv.combattimento)
	await _attendi(125)
	_verifica("il Cervo scende e cammina", b.stato == "cammina" and absf(b.global_position.y - b.suolo) < 2.0, b.stato)
	var v0: int = b.vita
	b.ferisci(5, "geode")
	b.ferisci(5, "corpo")
	_verifica("a elitre chiuse i colpi non contano", b.vita == v0, b.vita)
	# carica: attraversa l'arena, resta incastrato, il geode si scopre e le piattaforme risuonano
	b.global_position.x = b.x_sinistra + 6.0 * U
	_posa(Vector2(520, -0.9))
	b._dir = 1.0
	b._cambia("mira")
	await _attendi(50)
	_verifica("raspa prima di caricare", b.stato == "mira", b.stato)
	_posa(Vector2(505, 5.0))  # fuori strada
	for i in 200:
		await physics_frame
		nives.velocity = Vector2.ZERO
		if b.stato == "incastrato":
			break
	_verifica("la carica finisce con le mandibole nella parete", b.stato == "incastrato", b.stato)
	_posa(Vector2(512, -0.9))
	await _attendi(30)
	_verifica("incastrato, il geode è scoperto", b.geode_scoperto, b.geode_scoperto)
	var accese := 0
	for p in root.get_tree().get_nodes_in_group("piattaforma_risonante"):
		if p.gruppo == "arena" and p.solida():
			accese += 1
	_verifica("lo schianto fa risuonare le piattaforme", accese == 2, accese)
	# un tiro orizzontale da dietro, in piedi, lo prende davvero
	nives.verso = 1
	v0 = b.vita
	await _tieni(["sparo"], 40)
	_verifica("da dietro, in piedi, i colpi arrivano al geode", b.vita < v0, [v0, b.vita])
	await _attendi(200)
	_verifica("poi si libera e si richiude", not b.geode_scoperto or b.stato != "incastrato", b.stato)
	# volo e tuffo
	b._cambia("volo")
	b._apri(true)
	await _attendi(80)
	_verifica("si alza in volo", b.global_position.y < b.suolo - 4.0 * U, (b.suolo - b.global_position.y) / U)
	await _attendi(110)
	_verifica("e ricade", absf(b.global_position.y - b.suolo) < 2.0, b.stato)
	# schegge
	b._cambia("schegge")
	b._lanci = 0
	b._apri(true)
	var n := 0
	for i in 130:
		await physics_frame
		n = maxi(n, root.get_tree().get_nodes_in_group("boss_pezzo").size())
	_verifica("lancia schegge ad arco", n >= 3, n)
	# finite le vite: l'arena torna com'era
	Partita.vite = 1
	Partita.danno(500.0)
	await _attendi(10)
	Partita.continua()
	paused = false
	nives.riparti()
	_verifica("finite le vite lo scontro ricomincia", not liv.combattimento and not is_instance_valid(b), liv.combattimento)
	await _entra()
	b = liv.boss
	await _attendi(130)
	b.vita = b.VITA / 2 + 1
	b._apri(true)
	b.ferisci(3, "geode")
	_verifica("sotto metà vita si infuria", b.furia, b.vita)
	b.vita = 2
	b.ferisci(3, "geode")
	_verifica("a zero cede", b.stato == "sconfitta", b.stato)
	await _attendi(230)
	_verifica("la parete di destra è in frantumi", liv.vinto and not is_instance_valid(liv._parete_destra), liv.vinto)
	Input.action_press("destra")
	for i in 900:
		await physics_frame
		if Partita.stato == Partita.Stato.VINTO:
			break
	Input.action_release("destra")
	_verifica("oltre la parete il livello è superato", Partita.stato == Partita.Stato.VINTO, nives.global_position.x / U)
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


# --- Duello: un giocatore simulato ----------------------------------------------------------

func _duelli(riflessi: float, partite: int) -> void:
	_incerto = riflessi * 0.35
	for k in partite:
		seed(100 + k + 100 * int(OS.get_environment("SEME")))
		await _entra()
		preload("res://tests/corredo.gd").metti(Partita)
		var vite: int = Partita.vite
		var t := 0.0
		var ferite: int = nives.colpi_subiti
		var visto := []  # lo stato del boss come lo vede chi gioca: in ritardo
		var ritardo := int(riflessi * 60.0)
		var salto_da := 0
		var colpi := ferite
		var diario := {}  # in quale stato del boss arrivano le ferite
		while Partita.vite > 0 and not liv.vinto and t < (float(OS.get_environment("LIMITE")) if OS.has_environment("LIMITE") else 300.0):
			await physics_frame
			t += 1.0 / 60.0
			var b: Node2D = liv.boss
			if b == null or not is_instance_valid(b):
				visto.clear()
				_lascia()
				if not liv.vinto:
					Input.action_press("destra")
				continue
			visto.append({"stato": b.stato, "x": b.global_position.x, "dir": b._dir, "aperto": b.geode_scoperto,
				"onde": b._onde.duplicate(true), "segni": b._segni.duplicate(true), "bersagli": b._bersagli.duplicate(true)})
			if visto.size() <= ritardo:
				continue
			if nives.colpi_subiti > colpi:
				colpi = nives.colpi_subiti
				diario[b.stato] = diario.get(b.stato, 0) + 1
				if "traccia" in OS.get_cmdline_user_args():
					print("  ferita a %.1f s in %s: Nives %s, Cervo x %.1f verso %d, vita %d" % [t, b.stato, str((nives.global_position / U).snapped(Vector2(0.1, 0.1))), b.global_position.x / U, int(b._dir), b.vita])
			salto_da = _gioca(visto.pop_front(), b, salto_da)
		_lascia()
		print("riflessi %.2f  partita %d: %s in %.0f s, vite perse %d, ferite %d, vita del boss %s, ferite per stato %s" % [riflessi, k, "VINTA" if liv.vinto else "persa", t, vite - Partita.vite, nives.colpi_subiti - ferite, str(liv.boss.vita) if is_instance_valid(liv.boss) else "-", diario])
		# da capo: si rifà la scena
		liv.queue_free()
		await _attendi(3)
		Partita.nuova_partita()
		liv = load("res://scenes/c_livello3.tscn").instantiate()
		root.add_child(liv)
		preload("res://tests/senza_velo.gd").togli(liv)
		await _attendi(5)
		nives = liv.nives
		for c in liv.get_children():
			if c.is_in_group("creatura"):
				c.queue_free()


func _lascia() -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)


var _oltre := false  # il salto in corso serve a scavalcare il Cervo
var _verso_salto := 1.0
var _errore := 0.0  # quanto sbaglia i tempi il prossimo salto (secondi)
var _incerto := 0.05

## Una decisione: ritorna i fotogrammi da cui dura il salto (0 = nessun salto in corso).
func _gioca(v: Dictionary, b: Node2D, salto: int) -> int:
	var x := nives.global_position.x
	var dx: float = v["x"] - x
	var dist := absf(dx)
	var verso_boss := signf(dx) if dx != 0.0 else 1.0
	var vai := 0.0
	var spara := false
	var alto := false
	var spalle: float = x - b.x_sinistra if verso_boss > 0.0 else b.x_destra - x  # spazio dietro di sé
	var salta := false
	match v["stato"]:
		"mira":
			vai = -verso_boss if dist < 9.0 * U else 0.0
			if dist < 9.0 * U:  # da vicino si salta appena finisce di raspare
				vai = 0.0
				salta = b._tempo > (0.75 if b.furia else 0.95) + _errore * 0.4
		"carica":
			# chi gioca anticipa: conta dov'è adesso il Cervo, non dov'era
			var ora := absf(b.global_position.x - x)
			salta = v["dir"] == -verso_boss and ora < (8.2 + _errore * 6.0) * U
			vai = verso_boss if salta or salto > 0 else 0.0
		"incastrato":
			vai = verso_boss if dist > 7.5 * U else (-verso_boss if dist < 5.5 * U else 0.0)
			spara = v["aperto"]
		"schegge":
			alto = dist < 6.0 * U
			spara = true
			for m in v["bersagli"]:
				# arrivano di sbieco: dalla parte del Cervo serve più spazio
				var scarto: float = (x - m[0]) * -verso_boss
				if scarto > -1.6 * U and scarto < 0.9 * U:
					vai = verso_boss if scarto < -0.5 * U else -verso_boss
		"volo":
			vai = -verso_boss if dist < 6.0 * U else 0.0
			alto = true
			spara = dist > 3.0 * U
		"tuffo":
			vai = -verso_boss
		"posato":
			vai = -verso_boss if dist < 4.5 * U else 0.0
			spara = true
		_:
			vai = -verso_boss if dist < 7.0 * U else 0.0
			if spalle < 2.0 * U and dist < 5.5 * U:
				salta = true  # con le spalle al muro si passa di là saltandolo
	for o in b._onde:  # vanno a velocità costante: si anticipano
		if absf(o[0] - x) < (2.4 + _errore * 3.0) * U and signf(x - o[0]) == o[1]:
			salta = true
	for s in v["segni"]:
		if absf(s[0] - x) < 1.2 * U:
			vai = signf(x - s[0]) if x != s[0] else -verso_boss
	# mai restare addosso al Cervo: via, o di là saltandolo
	if dist < 3.8 * U and v["stato"] in ["schegge", "posato", "incastrato"]:
		vai = -verso_boss
		if spalle < 1.5 * U:
			salta = true
	# contro la parete ci si gira e si salta oltre
	if vai < 0.0 and x < b.x_sinistra + 1.2 * U or vai > 0.0 and x > b.x_destra - 1.2 * U:
		vai = 0.0
	for a in ["destra", "sinistra", "sparo", "su"]:
		Input.action_release(a)
	if spara:
		if vai == 0.0 and nives.verso != int(verso_boss):
			vai = verso_boss
		Input.action_press("sparo")
		if alto:
			Input.action_press("su")
			if vai == 0.0:
				vai = verso_boss
	if vai != 0.0:
		Input.action_press("destra" if vai > 0.0 else "sinistra")
	# salto lungo e secondo salto al culmine
	if salto > 0:
		if salto == 20:
			Input.action_release("salto")
		if salto == 22 and _oltre:
			Input.action_press("su")
			Input.action_press("salto")
		if salto > 34:
			Input.action_release("salto")
		if _oltre:
			for a in ["destra", "sinistra", "sparo"]:
				Input.action_release(a)
			Input.action_press("destra" if _verso_salto > 0.0 else "sinistra")
		if salto > 10 and nives.is_on_floor():
			Input.action_release("salto")  # tenuto premuto, il salto dopo non partirebbe mai
			return 0
		return salto + 1
	if salta and nives.is_on_floor():
		Input.action_press("salto")
		_oltre = v["stato"] in ["carica", "mira", "cammina", "schegge", "posato"] and dist < 9.0 * U and v["onde"].is_empty()
		_verso_salto = verso_boss
		_errore = randfn(0.0, _incerto)
		return 1
	return 0


# --- Utilità ---

func _entra() -> void:
	Partita.nuova_partita()
	_posa(Vector2(497, -0.9))
	nives.punto_ripartenza = Vector2(494 * U, 0.9 * U)
	await _attendi(70)
	Input.action_press("destra")
	for i in 240:
		await physics_frame
		if liv.combattimento:
			break
	Input.action_release("destra")


func _posa(p: Vector2) -> void:
	nives.global_position = Vector2(p.x * U, -p.y * U)
	nives.velocity = Vector2.ZERO
	nives.set("_invulnerabile", 0.0)


func _tieni(azioni: Array, frame: int) -> void:
	for a in azioni:
		Input.action_press(a)
	await _attendi(frame)
	for a in azioni:
		Input.action_release(a)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame
	while root.get_node("Partita").stato == 5:  # CADUTA: Nives si accascia, poi riparte dalla lanterna
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
