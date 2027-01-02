extends SceneTree
## Scontro col Gipeto delle Frane giocato da un giocatore automatico, per il video e per la taratura.
## Il giocatore reagisce con un ritardo (REAZIONE, secondi) e sbaglia ogni tanto, come un giocatore medio.
##   Video (Nives non perde vite):
##     SALVAGENTE=1 xvfb-run godot --path . --rendering-driver opengl3 --write-movie /tmp/gipeto/v.avi --fixed-fps 60 -s tests/video_gipeto.gd
##   Taratura (vite vere, senza video):
##     SEME=1 godot --headless --path . --fixed-fps 60 -s tests/video_gipeto.gd

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var salvagente := false
var reazione := 0.35
var vite_perse := 0
var _colpi := 0
var _voglio := {}
var _rng := RandomNumberGenerator.new()
var _visti := {}  # pericolo -> secondi da quando il giocatore l'ha notato
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	salvagente = OS.get_environment("SALVAGENTE") == "1"
	_rng.seed = int(OS.get_environment("SEME")) if OS.get_environment("SEME") != "" else 1
	seed(_rng.seed)
	if OS.get_environment("REAZIONE") != "":
		reazione = float(OS.get_environment("REAZIONE"))
	await process_frame
	Partita.nuova_partita()
	liv = load("res://scenes/stage_boss_b.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	Partita.vita_persa.connect(func(): vite_perse += 1)
	Partita.rialzata_sul_posto.connect(func(): vite_perse += 1)
	physics_frame.connect(_salvagente)
	preload("res://tests/corredo.gd").metti(Partita)
	await _attendi(30)
	# il sentiero fino all'arena
	Input.action_press("destra")
	for i in 600:
		if P().x > 703.5:
			break
		await physics_frame
	Input.action_release("destra")
	var t := await _scontro()
	print("RISULTATO gipeto: %s in %.0f s, vite perse %d (seme %d, reazione %.2f)" % ["VINTO" if liv.vinto else "NON VINTO", t, vite_perse, _rng.seed, reazione])
	if liv.vinto:
		# entra nella grotta
		for i in 400:
			if liv.grotta_aperta:
				break
			await physics_frame
		Input.action_press("destra" if P().x < 714.0 else "sinistra")
		for i in 300:
			if liv.entrata:
				break
			await physics_frame
		_rilascia()
		await _attendi(150)
	quit()


func _salvagente() -> void:
	Partita.tempo = maxf(Partita.tempo, 600.0)
	if salvagente and Partita.stato == Partita.Stato.GIOCO:
		Partita.energia = maxf(Partita.energia, 60.0)
	if not salvagente and Partita.vite < 2 and Partita.stato == Partita.Stato.GIOCO:
		Partita.vite = 5  # la taratura conta le vite perse, non finisce la partita


func _scontro() -> float:
	var t := 0
	var fase_vista := 0
	while t < 60 * int(OS.get_environment("LIMITE") if OS.has_environment("LIMITE") else "600") and not liv.vinto:
		t += 1
		await physics_frame
		var b: Node2D = liv.boss
		if not is_instance_valid(b):
			# dopo una vita persa: torna nell'arena
			_rilascia()
			Input.action_press("destra")
			continue
		if b.fase != fase_vista or t % 900 == 0:
			fase_vista = b.fase
			print("   %.1f s  fase %d  vita %d  stato %s  vite perse %d" % [t / 60.0, b.fase, b.vita, b.stato, vite_perse])
		if nives.colpi_subiti != _colpi:
			_colpi = nives.colpi_subiti
			var cosa := []
			for m in liv.get_children():
				if m.has_method("_spacca") and m.global_position.distance_to(nives.global_position) < 2.0 * U:
					cosa.append("masso")
				if m.get("tipo") == "sasso" and absf(m.global_position.x - nives.global_position.x) < U:
					cosa.append("sasso")
			for p in get_nodes_in_group("proiettile_nemico"):
				if p.global_position.distance_to(nives.global_position) < 2.0 * U:
					cosa.append(str(p.get("aspetto")))
			print("      colpita: stato %s  x %.1f  boss %.1f  %s  energia %.0f  sfera %s" % [b.stato, P().x, b.global_position.x / U, cosa, Partita.energia, nives.raccolta])
		_voglio.clear()
		_gioca(b, 1.0 / 60.0)
		# tiene premuti i tasti voluti senza rilasciarli e ripremerli (sarebbe un nuovo "appena premuto")
		for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
			if _voglio.has(a):
				if not Input.is_action_pressed(a):
					Input.action_press(a)
			elif Input.is_action_pressed(a):
				Input.action_release(a)
	return t / 60.0


func _gioca(b: Node2D, dt: float) -> void:
	var x := P().x
	var bx: float = b.global_position.x / U
	# --- pericoli, notati con un attimo di ritardo ---
	var pericolo := ""
	var lontano_da := 0.0
	for m in liv.get_children():
		if m.has_method("_spacca") and not m.is_queued_for_deletion() and m._rotola:
			var mx: float = m.global_position.x / U
			if (absf(mx - x) < 6.0 and signf(m._v.x) == signf(x - mx)) or absf(mx - x) < 1.8:
				pericolo = "masso%d" % m.get_instance_id()
		if m.get("tipo") in ["lama", "sasso"] and not m.get("_fatto") and m._t < m.preavviso:
			var sx: float = m.global_position.x / U
			if absf(sx - x) < 2.0:
				pericolo = "segno%d" % m.get_instance_id()
				lontano_da = sx
	for p in get_nodes_in_group("proiettile_nemico"):
		if p.get("aspetto") == "onda" and absf(p.global_position.x / U - x) < 7.0 and signf(p.velocita.x) == signf(x - p.global_position.x / U):
			pericolo = "onda%d" % p.get_instance_id()
			lontano_da = absf(p.global_position.x / U - x)
	var scansa := INF
	if b.stato == "ventaglio" and is_instance_valid(b._segno) and b._segno.get("tipo") == "ventaglio":
		# dove le linee di mira tagliano l'altezza di Nives: si mette nel varco più vicino
		var o: Vector2 = b._segno.global_position
		var tagli := []
		for d in b._segno.direzioni:
			if d.y > 0.05:
				# la linea attraversa Nives tra i piedi e la testa
				for yn in [nives.global_position.y - 4.0, nives.global_position.y - 36.0]:
					tagli.append((o.x + d.x * (yn - o.y) / d.y) / U)
		var vicino := INF
		for xi in tagli:
			vicino = minf(vicino, absf(xi - x))
		if vicino < 0.9 and pericolo == "":
			var meglio := x
			var margine := -1.0
			for k in range(-8, 9):
				var c := x + k * 0.5
				if c < liv.PENDIO_SX.y or c > liv.PENDIO_DX.x:
					continue
				var m := INF
				for xi in tagli:
					m = minf(m, absf(xi - c))
				m = minf(m, 1.2) - absf(k) * 0.02
				if m > margine:
					margine = m
					meglio = c
			scansa = meglio
			pericolo = "ventaglio%d" % b._segno.get_instance_id()
	if pericolo == "" and b.fase == 2:
		for p in get_nodes_in_group("proiettile_nemico"):
			if p.get("aspetto") != "dardo" or p.velocita.y <= 1.0:
				continue
			var tt: float = (nives.global_position.y - 20.0 - p.global_position.y) / p.velocita.y
			var xi: float = (p.global_position.x + p.velocita.x * tt) / U
			if tt > 0.0 and tt < 0.8 and absf(xi - x) < 1.0:
				pericolo = "penna%d" % p.get_instance_id()
				scansa = x + (1.8 if x >= xi else -1.8)
				if scansa < liv.PENDIO_SX.y or scansa > liv.PENDIO_DX.x:
					scansa = x - (scansa - x)
	if b.stato in ["raffica", "raffica_avviso"]:
		pericolo = "raffica"
	if b.fase == 3 and b.stato in ["attesa3", "balzo", "accovaccia", "martello"] and absf(bx - x) < 2.4:
		pericolo = "contatto"
	if pericolo != "":
		_visti[pericolo] = _visti.get(pericolo, 0.0) + dt
		if _visti[pericolo] >= reazione:
			if pericolo.begins_with("masso") or pericolo == "raffica" or pericolo == "contatto":
				_premi("rotola")
				if pericolo == "contatto":
					_premi("destra" if x < bx else "sinistra")
				return
			if pericolo.begins_with("ventaglio") or pericolo.begins_with("penna"):
				if absf(scansa - x) > 0.25:
					_premi("destra" if scansa > x else "sinistra")
				return
			if pericolo.begins_with("onda"):
				# l'ha vista arrivare: salta quando è a un passo
				if nives.is_on_floor() and lontano_da < 2.2:
					_premi("salto")
				return
			if pericolo.begins_with("segno"):
				var verso := 1.0 if x >= lontano_da else -1.0
				if x + verso * 3.0 > liv.PENDIO_DX.x or x + verso * 3.0 < liv.PENDIO_SX.y:
					verso = -verso
				_premi("destra" if verso > 0.0 else "sinistra")
				return
	# --- colpo finale: rincorsa dal pendio e travolgerlo a sfera ---
	if b.stato == "sfinito":
		if not has_meta("rincorsa"):
			set_meta("rincorsa", liv.PENDIO_DX.y + 1.0 if bx < 714.0 else liv.PENDIO_SX.x - 1.0)
		var r: float = get_meta("rincorsa")
		if absf(x - r) > 0.6 and not has_meta("via"):
			_premi("destra" if r > x else "sinistra")
		else:
			set_meta("via", true)
			_premi("rotola")
			_premi("destra" if bx > x else "sinistra")
		return
	# --- attacco: davanti al petto, a qualche passo, mira al cristallo ---
	if b.cristallo_aperto:
		var c: Vector2 = b.cristallo_globale()
		var cx := c.x / U
		var meta := clampf(cx + b._dir * 4.0, liv.PENDIO_SX.x, liv.PENDIO_DX.y)
		if b.fase == 2:
			# in diagonale (45°) sotto il petto, o proprio sotto se di lato non c'è spazio
			var h: float = (nives.bocca().y - c.y) / U
			var prima: float = cx - h if x < cx else cx + h
			var seconda: float = cx + h if x < cx else cx - h
			if prima > liv.PENDIO_SX.y and prima < liv.PENDIO_DX.x:
				meta = prima
			elif seconda > liv.PENDIO_SX.y and seconda < liv.PENDIO_DX.x:
				meta = seconda
			else:
				meta = cx
		if absf(x - meta) > 1.0:
			_premi("destra" if meta > x else "sinistra")
		elif _rng.randf() > 0.08:  # ogni tanto si distrae
			var d: Vector2 = c - nives.bocca()
			_premi("mira_ferma")
			if absf(d.x) > 0.45 * absf(d.y):
				_premi("destra" if d.x > 0.0 else "sinistra")
			if d.y < 0.0 and absf(d.y) > 0.45 * absf(d.x):
				_premi("su")
			_premi("sparo")
		return
	# --- altrimenti tiene le distanze dal gipeto, sul pavimento ---
	var meta: float = 709.5 if bx > 714.0 else 718.5
	if b.fase == 1:
		meta = 711.0 if x < 714.0 else 717.0
	for s in liv.get_children():
		if s.get("tipo") in ["lama", "sasso"] and absf(s.global_position.x / U - meta) < 2.4:
			meta = s.global_position.x / U + (2.6 if meta >= s.global_position.x / U else -2.6)
	if absf(x - meta) > 1.2:
		_premi("destra" if meta > x else "sinistra")


func _premi(a: String) -> void:
	_voglio[a] = true


func _rilascia() -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)


func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame
