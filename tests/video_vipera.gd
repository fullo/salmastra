extends SceneTree
## Scontro con la Vipera Cornuta giocato da un giocatore automatico, per il video e per la taratura.
## Reagisce con un ritardo (REAZIONE, secondi) e ogni tanto si distrae, come un giocatore medio.
##   Video (Nives non perde vite):
##     SALVAGENTE=1 xvfb-run godot --path . --rendering-driver opengl3 --write-movie /tmp/vipera/v.avi --fixed-fps 60 -s tests/video_vipera.gd
##   Taratura (vite vere, senza video); FURBO=0: non usa le onde di vetro come riparo
##     SEME=1 godot --headless --path . --fixed-fps 60 -s tests/video_vipera.gd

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
	liv = load("res://scenes/stage_boss_d.tscn").instantiate()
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
	print("RISULTATO vipera: %s in %.0f s, vite perse %d (seme %d, reazione %.2f, furbo %s)" % ["VINTO" if liv.vinto else "NON VINTO", t, vite_perse, _rng.seed, reazione, furbo])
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
		await _attendi(200)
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
			print("      colpita: %s %.2f  x %.1f  boss %.1f  %s  energia %.0f  vipera %d" % [b.stato, b._t, P().x, b.global_position.x / U, cosa, Partita.energia, b.vita])
		_voglio.clear()
		if not b._vinto:
			_gioca(b, 1.0 / 60.0)
			_non_nel_fuoco()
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
	var m_scatto: bool = b.stato in ["raccolta", "ricarica", "scatto"]
	# segni a terra: scatto, scaglie, gocce
	for m in liv.get_children():
		if m.get("tipo") in ["lama", "sasso"] and not m.get("_fatto") and not m.is_queued_for_deletion():
			var sx: float = m.global_position.x / U
			var r: float = 2.6 if m.largo else 1.8
			if absf(sx - x) < r and (m != b._segno or b._t > (b.BLOCCA_MIRA if b.stato == "raccolta" else 0.4) or b.stato == "scatto"):
				pericolo = "segno%d" % m.get_instance_id()
				da = sx
				largo = r
	for m in liv.get_children():
		if m.has_method("scotta") and m.scotta() and absf(m.global_position.x / U - x) < 2.0:
			pericolo = "pozza%d" % m.get_instance_id()
			da = m.global_position.x / U
			largo = 2.2
	for p in get_nodes_in_group("proiettile_nemico"):
		var dx: float = x - p.global_position.x / U
		if p.get("aspetto") == "onda" and absf(dx) < 7.0 and signf(p.velocita.x) == signf(dx):
			pericolo = "onda%d" % p.get_instance_id()
			da = absf(dx)
	if b.stato in ["rincorsa", "striscio"] and (signf(x - bx) == b._dir or absf(x - bx) < 3.6):
		pericolo = "striscio%d_%s" % [b._mossa, b._doppia]
	if b.stato == "striscia" and absf(x - bx) < 4.5:
		pericolo = "corpo%d" % b._mossa
		da = bx
		largo = 5.0
	if pericolo != "":
		if not _visti.has(pericolo) and _rng.randf() < errore:
			_visti[pericolo] = -0.5  # questa volta se ne accorge tardi
		_visti[pericolo] = _visti.get(pericolo, 0.0) + dt
		# le onde le aspetta già: il segno a terra le annuncia mentre la vipera si raccoglie
		if _visti[pericolo] >= (reazione * 0.35 if pericolo.begins_with("onda") else reazione):
			if pericolo.begins_with("striscio"):
				if absf(bx - x) < 9.0:
					_premi("rotola")
					_premi("destra" if b._dir < 0.0 else "sinistra")
				return
			if pericolo.begins_with("onda"):
				if not nives.is_on_floor() or da < 2.4:
					_premi("salto")
				return
			if _scelte.has(pericolo):  # presa una direzione, non cambia idea a metà
				_premi("destra" if _scelte[pericolo] > 0.0 else "sinistra")
				return
			var verso := 1.0 if x >= da else -1.0
			if m_scatto and pericolo.begins_with("segno"):
				# dallo scatto si scappa all'indietro; con la parete vicina la si attraversa a sfera
				verso = 1.0 if x > bx else -1.0
				if x + verso * 2.6 > liv.ARENA_X1 - 0.5 or x + verso * 2.6 < liv.ARENA_X0 + 0.5:
					_premi("rotola")
					_premi("destra" if verso < 0.0 else "sinistra")
					return
			if b.fase == 2 and b.stato == "soffio":
				# si scansa restando nella scia dell'onda che lo ripara
				for r in liv.ripari:
					var d: float = (x - r.global_position.x / U) * r.verso
					if r.intero() and d > -0.5 and d < 4.6:
						verso = r.verso if d < 2.3 else -r.verso
						_scelte[pericolo] = verso
						_premi("destra" if verso > 0.0 else "sinistra")
						return
			var bordo := 2.2 if b.fase == 2 else 0.8
			if x + verso * largo > liv.ARENA_X1 - bordo or x + verso * largo < liv.ARENA_X0 + bordo:
				verso = -verso
			_scelte[pericolo] = verso
			_premi("destra" if verso > 0.0 else "sinistra")
			return
	if b.stato == "sfinito":
		if _rincorsa == INF:
			_rincorsa = bx - 9.0 if bx > 714.0 else bx + 9.0
		if not _via and absf(x - _rincorsa) > 0.8:
			_premi("destra" if _rincorsa > x else "sinistra")
		else:
			_via = true
			_premi("rotola")
			_premi("destra" if bx > x else "sinistra")
		return
	# nella bufera sta dietro l'onda di vetro intera più vicina (se furbo) e da lì spara alla gola
	if b.fase == 2 and b.stato in ["colonna", "soffio", "smette", "va_colonna", "risale"]:
		var posto := 711.0 if x < 714.0 else 717.0
		if furbo:
			posto = INF
			for r in liv.ripari:
				var rx: float = r.global_position.x / U + r.verso * 1.6
				if r.intero() and absf(rx - x) < absf(posto - x):
					posto = rx
			if posto == INF or (b.stato == "soffio" and b._t > 0.4 and signf(posto - 714.0) != signf(x - 714.0)):
				posto = 706.0 if x < 714.0 else 722.0
				if b.stato == "soffio":
					posto = 714.0 - b._dir * 4.0  # onda rotta: passa alle spalle della Vipera
		if absf(x - posto) > 0.6:
			_premi("destra" if posto > x else "sinistra")
		elif b.cristallo_aperto and _rng.randf() > 0.08:
			_mira_a(Vector2(signf(bx - x), 0))
		return
	if b.cristallo_aperto:
		var c: Vector2 = b.cristallo_globale()
		var cx := c.x / U
		var h: float = (nives.global_position.y - 38.0 - c.y) / U
		# gola bassa: di fronte, a qualche passo; gola alta: in diagonale
		var dist := 4.0 if h < 1.1 else h
		var meta := clampf(cx + b._dir * dist, liv.ARENA_X0 + 0.8, liv.ARENA_X1 - 0.8)
		if absf(cx - meta) < dist - 1.5:
			meta = cx - b._dir * dist
		if absf(x - meta) > 0.7:
			_premi("destra" if meta > x else "sinistra")
		elif _rng.randf() > 0.08:
			_mira_a(Vector2(signf(cx - x), 1.0 if h >= 1.1 else 0.0))
		return
	if b.stato in ["raccolta", "ricarica", "scatto", "scaglie", "cade", "rincorsa"]:
		return
	# altrimenti tiene le distanze
	var meta := 708.0 if bx > 714.0 else 720.0
	if absf(x - meta) > 1.2:
		_premi("destra" if meta > x else "sinistra")


## Le pozze accese e i segni delle gocce si vedono: non ci cammina dentro (a sfera sì, non scottano).
func _non_nel_fuoco() -> void:
	if _voglio.has("rotola") or _voglio.has("mira_ferma"):
		return
	var verso := 1.0 if _voglio.has("destra") else (-1.0 if _voglio.has("sinistra") else 0.0)
	for m in liv.get_children():
		var acceso: bool = (m.has_method("scotta") and m.scotta()) or (m.get("tipo") == "lama" and m.get("fine") != null and m.fine > 0.0)
		var d: float = (m.global_position.x / U - P().x) * verso if acceso else -1.0
		if d > 0.6 and d < 2.4:
			_voglio.erase("destra")
			_voglio.erase("sinistra")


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
