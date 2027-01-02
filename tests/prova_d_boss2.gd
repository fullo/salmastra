extends "res://tests/prova_c_boss2.gd"
## Prove dello Scorpione Parafulmine, boss intermedio del livello 2 del deserto di vetro.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_d_boss2.gd
## Con SFIDA=n gioca lo scontro vero col seme n e un giocatore simulato (PROFILO=medio, il predefinito,
## negato o esperto): serve a tarare la difficoltà. Profili e strumenti: tests/prova_c_boss2.gd.


func _initialize() -> void:
	var seme := OS.get_environment("SFIDA")
	seed(int(seme) if seme != "" else 1)
	liv = load("res://scenes/d_livello2.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	for c in liv.get_children():
		if c.is_in_group("creatura") or c == liv.temporale or c.is_in_group("sabbia_da_fondere"):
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
	_verifica("entrando nello spiazzo il passaggio si chiude e arriva lo Scorpione", liv.combattimento and is_instance_valid(b), liv.combattimento)
	var visti := {}
	var dentro := true
	for i in 60 * 45:
		_intoccabile()
		await physics_frame
		visti[b.stato] = true
		dentro = dentro and b.position.x > (liv.ARENA_X0 + 4.0) * U and b.position.x < (liv.ARENA_X1 - 4.0) * U
		if visti.has("bloccato") and visti.has("scarica") and visti.has("pinze") and visti.has("temporale"):
			break
	_verifica("pianta il pungiglione, scarica, carica con le pinze e chiama il temporale", visti.has("bloccato") and visti.has("scarica") and visti.has("pinze") and visti.has("temporale"), visti.keys())
	_verifica("resta lontano dalle pareti: non può inchiodare Nives", dentro, b.position.x / U)
	# la corazza para sempre, il bulbo si ferisce solo piantato
	await _fino_a_stato(b, "cammina")
	var v0: int = b.vita
	b._bulbo.colpisci(5)
	b._corpo.colpisci(5)
	_verifica("a coda alta para tutto", b.vita == v0, b.vita)
	await _fino_a_stato(b, "bloccato")
	await _attendi(4)
	b._corpo.colpisci(5)
	_verifica("col pungiglione piantato la corazza para ancora", b.vita == v0, b.vita)
	b._bulbo.colpisci(5)
	_verifica("col pungiglione piantato il bulbo si ferisce", b.vita == v0 - 5, b.vita)
	# i colpi orizzontali sparati in piedi arrivano al bulbo
	await _fino_a_stato(b, "pausa")
	await _fino_a_stato(b, "bloccato")
	v0 = b.vita
	var lato: float = b.verso
	nives.global_position = Vector2(b.punto + lato * 2.4 * U, b.suolo)
	nives.velocity = Vector2.ZERO
	Input.action_press("sinistra" if lato > 0.0 else "destra")
	await physics_frame
	_rilascia()
	Input.action_press("sparo")
	for i in 60:
		_intoccabile()
		await physics_frame
	_rilascia()
	_verifica("la Rosa sparata dritta, in piedi, arriva al bulbo", b.vita < v0 - 6, [v0, b.vita])
	# il segno si ferma prima del colpo: chi si sposta allora è salvo, chi resta no
	for scappa in [false, true]:
		await _fino_a_stato(b, "cammina")
		await _fino_a_stato(b, "mira")
		while b.stato == "mira" and b._t < b._durata - b.FERMO:
			_intoccabile()
			nives.global_position.x = clampf(nives.global_position.x, b.punto - 3 * U, b.punto + 3 * U)
			await physics_frame
		nives.global_position = Vector2(b.punto, b.suolo)
		nives.velocity = Vector2.ZERO
		nives._invulnerabile = 0.0
		var c0: int = nives.colpi_subiti
		if scappa:
			Input.action_press("destra" if b.verso > 0.0 else "sinistra")
		await _attendi(32)
		_rilascia()
		_verifica("chi %s" % ("si sposta quando il segno si ferma è salvo" if scappa else "resta sul segno è colpito"), (nives.colpi_subiti == c0) == scappa, nives.colpi_subiti - c0)
	# le scintille si saltano, da fermi colpiscono
	for salta in [false, true]:
		await _fino_a_stato(b, "scarica")
		nives.global_position = Vector2(b.position.x + (7.0 if b.position.x < (liv.ARENA_X0 + 11.0) * U else -7.0) * U, b.suolo)
		nives.velocity = Vector2.ZERO
		await _attendi(3)
		nives._invulnerabile = 0.0
		var colpi: int = nives.colpi_subiti
		for i in 62:
			await physics_frame
			for o in get_nodes_in_group("proiettile_nemico"):
				if salta and o.get("x_max") != null and signf(o.verso) == signf(nives.global_position.x - o.global_position.x) and absf(o.global_position.x - nives.global_position.x) < 1.7 * U:
					Input.action_press("salto")
		_rilascia()
		_verifica("saltando, la scintilla passa sotto" if salta else "da fermi la scintilla colpisce", (nives.colpi_subiti == colpi) == salta, nives.colpi_subiti - colpi)
	# la carica delle pinze si attraversa a sfera
	await _fino_a_stato(b, "pinze_carica")
	nives.global_position = Vector2(clampf(b.position.x + b.verso * 4.5 * U, (liv.ARENA_X0 + 1) * U, (liv.ARENA_X1 - 1) * U), b.suolo)
	Input.action_press("rotola")
	await _fino_a_stato(b, "pinze")
	nives._invulnerabile = 0.0
	var c1: int = nives.colpi_subiti
	await _attendi(44)
	_rilascia()
	_verifica("a sfera la carica delle pinze non ferisce", nives.colpi_subiti == c1, nives.colpi_subiti - c1)
	# l'albero ruba il fulmine
	await _fino_a_stato(b, "carica")
	for i in 3:
		liv._alberi_arena[0].colpisci(1)
	for i in 80:
		_intoccabile()
		await physics_frame
		if b.stato == "bloccato":
			break
	_verifica("un fulmine attirato dall'albero gli blocca il pungiglione più a lungo", b.stato == "bloccato" and b._durata > 3.0, [b.stato, b._durata])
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
	_verifica("rientrando lo Scorpione torna con tutta la vita", liv.combattimento and b.vita == b.vita_max, liv.combattimento)
	await _fino_a_stato(b, "bloccato")
	b.vita = 2
	b._bulbo.colpisci(3)
	for i in 500:
		await physics_frame
		if Partita.stato == Partita.Stato.VINTO:
			break
	_verifica("sconfitto lo Scorpione, il livello è superato", Partita.stato == Partita.Stato.VINTO, Partita.stato)


## Il giocatore simulato: decide per ogni pericolo se lo schiva, dopo il suo tempo di reazione.
var _mossa_vista := -1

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
	# ogni mossa del boss è un pericolo nuovo: si dimentica la decisione precedente
	if b._mosse * 10 + (1 if b.stato == "mira" else 0) != _mossa_vista:
		_mossa_vista = b._mosse * 10 + (1 if b.stato == "mira" else 0)
		_decisi.erase(b.get_instance_id())
	for n in get_nodes_in_group("scorpione_prole"):
		if not is_instance_valid(n) or n.is_queued_for_deletion() or not _notato(n, prof):
			continue
		var d: float = n.global_position.x - p.x
		if n.get("x_max") != null:
			if n.verso * d < 0.0 and absf(d) < 2.0 * U:
				salta = true
		elif n.get("ferisce") and absf(d) < 1.5 * U:
			vai = -signf(d) if d != 0.0 else -verso_b
	match b.stato:
		"mira":
			if b._t > b._durata - b.FERMO - 0.1 and _notato(b, prof) and absf(p.x - b.punto) < 1.7 * U:
				vai = signf(p.x - b.punto) if absf(p.x - b.punto) > 4.0 else -verso_b
		"pinze_carica", "pinze":
			if _notato(b, prof) and b.verso == -verso_b:
				if dist < 5.0:
					rotola = true
				else:
					vai = -verso_b
		"carica":  # prende le distanze: le scintille arrivano dopo
			if _notato(b, prof) and dist < 6.5:
				vai = -verso_b
		"cammina", "pausa":
			if dist < 3.6:
				vai = -verso_b
			elif dist > 6.0:
				vai = verso_b
		"bloccato":
			var davanti: bool = signf(p.x - b.position.x) == b.verso
			if _orologio > prof["capisce"]:
				if not davanti:  # gli è finita alle spalle: gli passa sotto a sfera
					vai = b.verso
					rotola = dist < 3.2
				elif absf(p.x - b.punto) > 4.5 * U:
					vai = verso_b
				elif absf(p.x - b.punto) < 0.9 * U:
					vai = b.verso
	# contro la parete col boss vicino: gli passa attraverso a sfera
	var al_muro: bool = p.x < (liv.ARENA_X0 + 1.0) * U or p.x > (liv.ARENA_X1 - 1.0) * U
	if al_muro and dist < 3.0 and b.stato in ["cammina", "pausa"]:
		rotola = true
		vai = verso_b
	if dist < 2.1 and nives.raccolta:  # non si rialza addosso al boss
		rotola = true
		if vai == 0.0:
			vai = -verso_b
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
	if vai == 0.0 and not rotola and _mira_giusta:
		if nives.verso != int(verso_b):
			Input.action_press("destra" if verso_b > 0.0 else "sinistra")
		Input.action_press("sparo")
