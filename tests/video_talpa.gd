extends SceneTree
## Scontro con la Talpa della Stella giocato da un giocatore automatico, per il video e per la taratura.
## Reagisce con un ritardo (REAZIONE, secondi) e ogni tanto si distrae, come un giocatore medio.
##   Video (Nives non perde vite):
##     SALVAGENTE=1 xvfb-run godot --path . --rendering-driver opengl3 --write-movie /tmp/talpa/v.avi --fixed-fps 60 -s tests/video_talpa.gd
##   Taratura (vite vere, senza video); FURBO=0: non usa i cristalli né le lame
##     SEME=1 godot --headless --path . --fixed-fps 60 -s tests/video_talpa.gd

const U := 29.0
const TASTI := ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]
var liv: Node2D
var nives: CharacterBody2D
var salvagente := false
var furbo := true
var reazione := 0.35
var errore := 0.2  # quante volte su cento si accorge tardi di un pericolo (ERRORE, da 0 a 1)
var vite_perse := 0
var _colpi := 0
var _voglio := {}
var _rng := RandomNumberGenerator.new()
var _visti := {}  # pericolo -> secondi da quando il giocatore l'ha notato
var _scelte := {}
var _rincorsa := INF
var _via := false
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	salvagente = OS.get_environment("SALVAGENTE") == "1"
	furbo = OS.get_environment("FURBO") != "0"
	_rng.seed = int(OS.get_environment("SEME")) if OS.get_environment("SEME") != "" else 1
	seed(_rng.seed)
	if OS.get_environment("REAZIONE") != "":
		reazione = float(OS.get_environment("REAZIONE"))
	if OS.get_environment("ERRORE") != "":
		errore = float(OS.get_environment("ERRORE"))
	await process_frame
	Partita.nuova_partita()
	liv = load("res://scenes/stage_boss_c.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	Partita.vita_persa.connect(func(): vite_perse += 1)
	Partita.rialzata_sul_posto.connect(func(): vite_perse += 1)
	physics_frame.connect(_salvagente)
	preload("res://tests/corredo.gd").metti(Partita)
	await _attendi(30)
	Input.action_press("destra")
	for i in 600:
		if P().x > 703.5:
			break
		await physics_frame
	Input.action_release("destra")
	var t := await _scontro()
	print("RISULTATO talpa: %s in %.0f s, vite perse %d (seme %d, reazione %.2f, furbo %s)" % ["VINTO" if liv.vinto else "NON VINTO", t, vite_perse, _rng.seed, reazione, furbo])
	_rilascia()
	if liv.vinto:
		await _attendi(150)
		for i in 400:
			if liv.uscita:
				break
			_rilascia()
			if absf(P().x - 714.0) > 1.0:
				Input.action_press("destra" if P().x < 714.0 else "sinistra")
			await physics_frame
		_rilascia()
		await _attendi(170)
	quit()


func _salvagente() -> void:
	Partita.tempo = maxf(Partita.tempo, 600.0)
	if salvagente and Partita.stato == Partita.Stato.GIOCO:
		Partita.energia = maxf(Partita.energia, 25.0)
	if not salvagente and Partita.vite < 2 and Partita.stato == Partita.Stato.GIOCO:
		Partita.vite = 5  # la taratura conta le vite perse, non finisce la partita


func _scontro() -> float:
	var t := 0
	var fase_vista := 0
	while t < 60 * int(OS.get_environment("LIMITE") if OS.has_environment("LIMITE") else "420") and not liv.vinto:
		t += 1
		await physics_frame
		var b: Node2D = liv.boss
		if not is_instance_valid(b):
			_rilascia()
			Input.action_press("destra")  # dopo una vita persa: torna nell'arena
			continue
		if b.fase != fase_vista:
			fase_vista = b.fase
			print("   %.1f s  fase %d  vite perse %d" % [t / 60.0, b.fase, vite_perse])
		if nives.colpi_subiti != _colpi:
			_colpi = nives.colpi_subiti
			var cosa := []
			for p in get_nodes_in_group("proiettile_nemico"):
				if p.global_position.distance_to(nives.global_position) < 2.0 * U:
					cosa.append(str(p.get("aspetto")))
			print("      colpita: fase %d %s %.2f  x %.1f  boss %.1f  %s  energia %.0f" % [b.fase, b.stato, b._t, P().x, b.global_position.x / U, cosa, Partita.energia])
		_voglio.clear()
		if not b._vinto:
			_gioca(b, 1.0 / 60.0)
		for a in TASTI:
			if _voglio.has(a):
				if not Input.is_action_pressed(a):
					Input.action_press(a)
			elif Input.is_action_pressed(a):
				Input.action_release(a)
	return t / 60.0


func _gioca(b: Node2D, dt: float) -> void:
	var x := P().x
	var bx: float = b.global_position.x / U
	var pericolo := ""
	var da := 0.0
	var largo := 2.0
	# segni a terra: emersione, artigli, zolle, sassi, balzo
	for m in liv.get_children():
		if m.get("tipo") in ["lama", "sasso"] and not m.get("_fatto") and not m.is_queued_for_deletion():
			var sx: float = m.global_position.x / U
			var r: float = 3.0 if m.largo else 1.8
			if absf(sx - x) < r and (b.stato != "ascolto" or m.tipo == "sasso"):
				pericolo = "segno%d" % m.get_instance_id()
				da = sx
				largo = r
	for p in get_nodes_in_group("proiettile_nemico"):
		var dx: float = x - p.global_position.x / U
		if p.get("aspetto") == "onda" and absf(dx) < 7.0 and signf(p.velocita.x) == signf(dx):
			pericolo = "onda%d" % p.get_instance_id()
			da = absf(dx)
	if b.stato == "ascolto" and b._t > b.blocca_udito() - 0.5 and b._sentito != Vector2.INF and absf(b._dentro(b._sentito.x) / U - x) < 3.6:
		pericolo = "balzo%d" % int(b._orologio - b._t)
		da = b._dentro(b._sentito.x) / U
		largo = 3.6
	if b.stato in ["rincorsa", "carica"] and (signf(x - bx) == b._dir or absf(x - bx) < 3.4):
		pericolo = "carica%d" % b._mossa
	if b.stato == "colpo" and b._t < b.COLPO and absf(bx + b._dir * 1.7 - x) < 3.2:
		pericolo = "zampe%d" % b._mossa
		da = bx + b._dir * 1.7
		largo = 3.2
	if pericolo != "":
		if not _visti.has(pericolo) and _rng.randf() < errore:
			_visti[pericolo] = -0.5  # questa volta se ne accorge tardi
		_visti[pericolo] = _visti.get(pericolo, 0.0) + dt
		# le onde le aspetta già: il segno a terra le annuncia mentre la talpa si alza
		if _visti[pericolo] >= (reazione * 0.35 if pericolo.begins_with("onda") else reazione):
			if pericolo.begins_with("carica"):
				if absf(bx - x) < 9.0:
					_premi("rotola")
					_premi("destra" if b._dir < 0.0 else "sinistra")
				return
			if pericolo.begins_with("onda"):
				if nives.is_on_floor() and da < 2.3:
					_premi("salto")
				elif not nives.is_on_floor():
					_premi("salto")
				return
			if _scelte.has(pericolo):  # presa una direzione, non cambia idea a metà
				_premi("destra" if _scelte[pericolo] > 0.0 else "sinistra")
				return
			var verso := 1.0 if x >= da else -1.0
			if x + verso * largo > liv.ARENA_X1 - 0.8 or x + verso * largo < liv.ARENA_X0 + 0.8:
				verso = -verso
			_scelte[pericolo] = verso
			_premi("destra" if verso > 0.0 else "sinistra")
			return
	if b.stato == "sfinito":
		if _rincorsa == INF:
			_rincorsa = bx - 9.0 if bx > 714.0 else bx + 9.0
		if not _via and absf(x - _rincorsa) > 0.6:
			_premi("destra" if _rincorsa > x else "sinistra")
		else:
			_via = true
			_premi("rotola")
			_premi("destra" if bx > x else "sinistra")
		return
	# in ascolto: fa suonare il cristallo intero più vicino da qualche passo, poi si allontana
	if furbo and b.in_ascolto():
		var c: Node2D = null
		for k in liv.cristalli:
			if k.intero() and (c == null or absf(k.global_position.x / U - x) < absf(c.global_position.x / U - x)):
				c = k
		if c:
			var cx := c.global_position.x / U
			if c.suona > 0.0:
				var fuga := cx + (5.0 if x >= cx else -5.0)
				if absf(fuga - x) > 0.5:
					_premi("destra" if fuga > x else "sinistra")
				return
			if b._t > reazione and absf(cx - x) > 1.0:
				_mira_a(Vector2(1.0 if cx > x else -1.0, 0))
				return
	if b.stato == "balzo" or (b.stato == "ascolto" and b._t > b.blocca_udito() - 0.5):
		return  # sta per balzare: resta lontano dal segno
	if b.cristallo_aperto:
		var c: Vector2 = b.cristallo_globale()
		var cx := c.x / U
		var h: float = (nives.global_position.y - 38.0 - c.y) / U
		# stella bassa: di fronte, a qualche passo; stella alta: in diagonale
		var dist := 4.0 if h < 1.1 else h
		var meta := clampf(cx + b._dir * dist, liv.ARENA_X0 + 0.8, liv.ARENA_X1 - 0.8)
		if absf(cx - meta) < dist - 1.5:
			meta = cx - b._dir * dist
		if absf(x - meta) > 0.7:
			_premi("destra" if meta > x else "sinistra")
		elif _rng.randf() > 0.08:
			var d := Vector2(signf(cx - x), 1.0 if h >= 1.1 else 0.0)
			_mira_a(d)
		return
	# altrimenti tiene le distanze
	var meta := 709.0 if bx > 714.0 else 719.0
	if b.fase == 1 and b.stato in ["sotto", "affiora"]:
		return
	if absf(x - meta) > 1.2:
		_premi("destra" if meta > x else "sinistra")


func _mira_a(d: Vector2) -> void:
	_premi("mira_ferma")
	if d.x != 0.0:
		_premi("destra" if d.x > 0.0 else "sinistra")
	if d.y > 0.0:
		_premi("su")
	_premi("sparo")


func _premi(a: String) -> void:
	_voglio[a] = true


func _rilascia() -> void:
	for a in TASTI:
		Input.action_release(a)


func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame
