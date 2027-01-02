extends "res://tests/prova_c_boss2.gd"
## Prove del Siluro delle Condotte, boss intermedio del livello 2 della città riemersa.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_e_boss2.gd
## Con SFIDA=n gioca lo scontro vero col seme n e un giocatore simulato (PROFILO=medio, il predefinito,
## negato o esperto): serve a tarare la difficoltà. Profili e strumenti: tests/prova_c_boss2.gd.


func _initialize() -> void:
	var seme := OS.get_environment("SFIDA")
	seed(int(seme) if seme != "" else 1)
	liv = load("res://scenes/e_livello2.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	for c in liv.get_children():
		if c.is_in_group("creatura") or c.is_in_group("getto"):
			c.process_mode = Node.PROCESS_MODE_DISABLED
	if seme != "":
		await _sfida()
		quit()
		return
	await _prove()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _prove() -> void:
	await _entra()
	var b: Node2D = liv.boss
	_verifica("entrando nella vasca il passaggio si chiude e arriva il Siluro", liv.combattimento and is_instance_valid(b), liv.combattimento)
	var visti := {}
	var dentro := true
	for i in 60 * 60:
		_intoccabile()
		await physics_frame
		visti[b.stato] = true
		if b.fuori():
			dentro = dentro and b.position.x > (liv.ARENA_X0 + 5.0) * U and b.position.x < (liv.ARENA_X1 - 5.0) * U
		if visti.has("risucchio") and visti.has("sputa") and b.mossa == "panciata" and b.stato == "gonfio":
			visti["panciata"] = true
			if b._mosse > 3:
				break
	_verifica("risucchia, sputa e dà la panciata", visti.has("risucchio") and visti.has("sputa") and visti.has("panciata"), visti.keys())
	_verifica("resta lontano dalle pareti: non può inchiodare Nives", dentro, b.position.x / U)
	# la corazza para sempre, la sacca si ferisce solo da gonfio
	await _fino_a_stato(b, "risucchio")
	var v0: int = b.vita
	b._sacca.colpisci(5)
	b._corpo.colpisci(5)
	_verifica("finché non è gonfio para tutto", b.vita == v0, b.vita)
	# i colpi dritti, sparati in piedi, arrivano alla sacca da tutt'e due i lati
	for lato in [-1.0, 1.0]:
		await _fino_a_stato(b, "pausa")
		await _fino_a_stato(b, "gonfio")
		await _attendi(3)
		v0 = b.vita
		b.vita_max = 1000
		nives.global_position = Vector2(b.position.x + lato * 3.4 * U, b.suolo)
		nives.velocity = Vector2.ZERO
		Input.action_press("sinistra" if lato > 0.0 else "destra")
		await physics_frame
		_rilascia()
		Input.action_press("sparo")
		for i in 60:
			_intoccabile()
			await physics_frame
		_rilascia()
		_verifica("gonfio, la Rosa sparata in piedi %s arriva alla sacca" % ("da sinistra" if lato < 0 else "da destra"), b.vita < v0 - 5, [v0, b.vita])
		b.vita = 100
		b.vita_max = 100
	# il risucchio trascina chi sta fermo e non chi corre via
	for corre in [false, true]:
		await _fino_a_mossa(b, "risucchio", "inspira")
		nives.global_position = Vector2(b.position.x + b.verso * 6.0 * U, b.suolo)
		nives.velocity = Vector2.ZERO
		await _fino_a_stato(b, "risucchio")
		var d0 := absf(nives.global_position.x - b.position.x)
		if corre:
			Input.action_press("destra" if b.verso > 0.0 else "sinistra")
		for i in 40:
			_intoccabile()
			await physics_frame
		_rilascia()
		var d1 := absf(nives.global_position.x - b.position.x)
		_verifica("il risucchio %s" % ("non trattiene chi corre via" if corre else "trascina chi sta fermo"), (d1 > d0) == corre, [d0 / U, d1 / U])
	# la mina inghiottita
	await _fino_a_mossa(b, "risucchio", "inspira")
	nives.global_position = Vector2(b.position.x + b.verso * 6.0 * U, b.suolo)
	await _attendi(4)
	await _fino_a_stato(b, "risucchio")
	v0 = b.vita
	nives._lascia_mina(Vector2(-b.verso * 20.0, -8))
	Input.action_press("destra" if b.verso > 0.0 else "sinistra")
	for i in 100:
		_intoccabile()
		await physics_frame
		if b.stato == "gonfio":
			break
	_rilascia()
	_verifica("inghiotte la mina, gli fa male e resta gonfio più a lungo", b.inghiottite == 1 and b.vita < v0 and b._durata > 3.5, [b.inghiottite, b.vita, b._durata])
	# il segno della panciata si ferma prima della caduta: chi si sposta allora è salvo
	for scappa in [false, true]:
		await _fino_a_mossa(b, "panciata", "affaccio")
		while b.stato == "affaccio" and b._t < b._durata - b.FERMO:
			_intoccabile()
			await physics_frame
		nives.global_position = Vector2(b.punto, b.suolo)
		nives._invulnerabile = 0.0
		var c0: int = nives.colpi_subiti
		if scappa:
			Input.action_press("destra" if b.punto < (liv.ARENA_X0 + 10.5) * U else "sinistra")
		for i in 54:
			await physics_frame
			if b.stato == "atterra":
				break
		await _attendi(3)
		_rilascia()
		_verifica("chi si sposta quando il segno si ferma è salvo" if scappa else "chi resta sul segno è colpito", (nives.colpi_subiti == c0) == scappa, nives.colpi_subiti - c0)
	# finite le vite lo scontro si azzera, e rientrando ricomincia
	nives._invulnerabile = 0.0
	Partita.vite = 1
	Partita.danno(999.0)
	await _attendi(10)
	Partita.continua()
	paused = false
	nives.riparti()
	_verifica("finite le vite lo scontro si azzera", not liv.combattimento and liv.boss.stato == "dorme", liv.combattimento)
	await _entra()
	b = liv.boss
	_verifica("rientrando il Siluro torna con tutta la vita", liv.combattimento and b.vita == b.vita_max, liv.combattimento)
	await _fino_a_stato(b, "gonfio")
	await _attendi(3)
	b.vita = 2
	b._sacca.colpisci(3)
	for i in 500:
		await physics_frame
		if Partita.stato == Partita.Stato.VINTO:
			break
	_verifica("sconfitto il Siluro, il livello è superato", Partita.stato == Partita.Stato.VINTO, Partita.stato)


func _fino_a_mossa(b: Node2D, mossa: String, stato: String) -> void:
	await _fino_a_stato(b, "pausa")
	for i in 60 * 60:
		if b.mossa == mossa and b.stato == stato:
			return
		_intoccabile()
		await physics_frame


func _entra() -> void:
	_rilascia()
	await _attendi(2)
	nives.global_position = Vector2((liv.ARENA_X0 - 2.0) * U, -(liv.ARENA_Y + 0.1) * U)
	nives.velocity = Vector2.ZERO
	nives.punto_ripartenza = nives.global_position
	await _attendi(70)
	Input.action_press("destra")
	for i in 120:
		await physics_frame
		if liv.combattimento:
			break
	Input.action_release("destra")
	await _attendi(5)


## Il giocatore simulato: decide per ogni pericolo se lo schiva, dopo il suo tempo di reazione.
var _mossa_vista := ""

func _gioca(prof: Dictionary) -> void:
	var b: Node2D = liv.boss
	var p := nives.global_position
	_rilascia_tranne_salto()
	var dx := b.position.x - p.x
	var verso_b := signf(dx) if dx != 0.0 else 1.0
	var dist := absf(dx) / U
	var vai := 0.0
	var salta := false
	var rotola := false
	var fase: String = "%d%s" % [b._mosse, "r" if b.stato in ["inspira", "risucchio"] else ""]
	if fase != _mossa_vista:  # ogni mossa del boss è un pericolo nuovo
		_mossa_vista = fase
		_decisi.erase(b.get_instance_id())
	var visto := _notato(b, prof)
	match b.stato:
		"affaccio", "balza":
			if b.mossa == "panciata":
				if b._t > b._durata - b.FERMO - 0.05 or b.stato == "balza":
					if visto and absf(p.x - b.punto) < 3.4 * U:
						vai = signf(p.x - b.punto) if absf(p.x - b.punto) > 6.0 else (1.0 if p.x < (liv.ARENA_X0 + 10.5) * U else -1.0)
						if p.x < (liv.ARENA_X0 + 1.2) * U and vai < 0.0 or p.x > (liv.ARENA_X1 - 1.2) * U and vai > 0.0:
							vai = -vai
			elif visto and absf(p.x - b.punto) < 5.0 * U:
				vai = 1.0 if p.x < (liv.ARENA_X0 + 10.5) * U else -1.0
				vai = vai if absf(p.x - b.punto) > 3.0 * U else signf(p.x - b.punto)
		"inspira", "risucchio":
			if visto and signf(p.x - b.position.x) == b.verso:
				vai = b.verso
		"gonfio":
			if _orologio > prof["capisce"]:
				if dist > 4.6:
					vai = verso_b
				elif dist < 2.4:
					vai = -verso_b
		"gonfia", "sgonfia", "atterra":
			if dist < 2.8:
				vai = -verso_b
	for n in get_nodes_in_group("siluro_prole"):
		if not is_instance_valid(n) or n.is_queued_for_deletion() or not _notato(n, prof):
			continue
		var d: float = n.global_position.x - p.x
		if n.get("vel") != null:
			if n._t < n.attesa - 0.2:
				continue
			if n.vel * d < 0.0 and absf(d) < 2.2 * U or absf(d) < 1.0 * U:
				salta = true
		elif absf(d) < 1.4 * U and n._t < 1.1:
			vai = -signf(d) if d != 0.0 else -verso_b
	if b.fuori() and dist < 2.0 and (p.x < (liv.ARENA_X0 + 1.0) * U or p.x > (liv.ARENA_X1 - 1.0) * U or nives.raccolta):
		rotola = true
		vai = vai if vai != 0.0 else verso_b
	if vai != 0.0:
		Input.action_press("destra" if vai > 0.0 else "sinistra")
	if rotola:
		Input.action_press("rotola")
	if salta and nives.is_on_floor():
		_salto_fino = _orologio + 0.33
		Input.action_press("salto")
	if _orologio > _salto_fino:
		Input.action_release("salto")
	if _orologio > _prossima_mira:
		_prossima_mira = _orologio + 0.4
		_mira_giusta = randf() < prof["mira"]
	if b.fuori() and vai == 0.0 and not rotola and _mira_giusta:
		if nives.verso != int(verso_b):
			Input.action_press("destra" if verso_b > 0.0 else "sinistra")
		Input.action_press("sparo")
