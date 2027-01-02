extends SceneTree
## Scontro con la Piovra di Ruggine giocato da un giocatore automatico, per il video e per la taratura.
## Reagisce con un ritardo (REAZIONE, secondi) e ogni tanto si distrae, come un giocatore medio.
##   Video (Nives non perde vite):
##     SALVAGENTE=1 xvfb-run godot --path . --rendering-driver opengl3 --write-movie /tmp/piovra/v.avi --fixed-fps 60 -s tests/video_piovra.gd
##   Taratura (vite vere, senza video); PROFILO=negato|medio|esperto, FURBO=0: non spara mai alla cabina
##     SEME=1 PROFILO=medio godot --headless --path . --fixed-fps 60 -s tests/video_piovra.gd

const U := 29.0
const TASTI := ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]
const PROFILI := {"negato": [0.55, 0.45], "medio": [0.35, 0.2], "esperto": [0.22, 0.05]}  # reazione, errore
var liv: Node2D
var nives: CharacterBody2D
var salvagente := false
var furbo := true
var profilo := "medio"
var reazione := 0.35
var errore := 0.2
var vite_perse := 0
var _colpi := 0
var _voglio := {}
var _rng := RandomNumberGenerator.new()
var _visti := {}  # pericolo -> secondi da quando il giocatore l'ha notato
var _scelte := {}
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	salvagente = OS.get_environment("SALVAGENTE") == "1"
	furbo = OS.get_environment("FURBO") != "0"
	if PROFILI.has(OS.get_environment("PROFILO")):
		profilo = OS.get_environment("PROFILO")
	reazione = PROFILI[profilo][0]
	errore = PROFILI[profilo][1]
	_rng.seed = int(OS.get_environment("SEME")) if OS.get_environment("SEME") != "" else 1
	seed(_rng.seed)
	await process_frame
	Partita.nuova_partita()
	liv = load("res://scenes/stage_boss_e.tscn").instantiate()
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
	print("RISULTATO piovra: %s in %.0f s, vite perse %d (seme %d, %s, furbo %s)" % ["VINTO" if liv.vinto else "NON VINTO", t, vite_perse, _rng.seed, profilo, furbo])
	_rilascia()
	if liv.vinto:
		for i in 500:
			if Partita.stato == Partita.Stato.VINTO:
				break
			await physics_frame
		await _attendi(20)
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
	while t < 60 * int(OS.get_environment("LIMITE") if OS.has_environment("LIMITE") else "600") and not liv.vinto:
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
			for p in liv.get_children():
				if p.has_method("scotta") and p.scotta() and absf(p.global_position.x - nives.global_position.x) < 1.6 * U:
					cosa.append("fuoco")
			if P().x > 726.0 and liv.macina.accesa:
				cosa.append("macina")
			print("      colpita: %s/%s %.2f  x %.1f y %.1f  boss %.1f  %s  energia %.0f  piovra %d" % [b._corrente, b.stato, b._t, P().x, P().y - 30.0, b.global_position.x / U, cosa, Partita.energia, b.vita])
		_voglio.clear()
		if not b._vinto:
			_gioca(b, 1.0 / 60.0)
			_non_nel_fuoco()
		if OS.get_environment("TRACCIA") != "" and str(b.stato) in OS.get_environment("TRACCIA").split(",") and t % 6 == 0:
			print("        . %s %.2f x %.1f y %.1f boss %.1f mira %.1f %s" % [b.stato, b._t, P().x, P().y - 30.0, b.global_position.x / U, b._mira / U, _voglio.keys()])
		for a in TASTI:
			if _voglio.has(a):
				if not Input.is_action_pressed(a):
					Input.action_press(a)
			elif Input.is_action_pressed(a):
				Input.action_release(a)
	return t / 60.0


## Ha notato il pericolo da abbastanza tempo? La prima volta può distrarsi.
func _notato(chiave: String, dt: float, attesa := 1.0) -> bool:
	if not _visti.has(chiave) and _rng.randf() < errore:
		_visti[chiave] = -0.5
	_visti[chiave] = _visti.get(chiave, 0.0) + dt
	return _visti[chiave] >= reazione * attesa


## Le onde e le ruote arrivano in serie: ci si distrae al più sulla prima, poi si tiene il ritmo.
func _vede_onda(p: Node2D, giro: String, dt: float) -> bool:
	if not _visti.has("serie" + giro):
		_visti["serie" + giro] = -0.5 if _rng.randf() < errore else 0.0
		_visti["onda%d" % p.get_instance_id()] = _visti["serie" + giro]
	var chiave := "onda%d" % p.get_instance_id()
	_visti[chiave] = _visti.get(chiave, 0.0) + dt
	return _visti[chiave] >= reazione * 0.6


func _gioca(b: Node2D, dt: float) -> void:
	var x := P().x
	var bx: float = b.global_position.x / U
	var giro := "%d_%d_%d" % [b.fase, b._mossa, b.cabine]
	# cose che corrono a terra: si saltano
	for p in get_nodes_in_group("proiettile_nemico"):
		var dx: float = x - p.global_position.x / U
		if p.get("aspetto") == "onda" and absf(dx) < 8.0 and signf(p.velocita.x) == signf(dx):
			if _vede_onda(p, giro, dt) and (absf(dx) < maxf(absf(p.velocita.x) / U * 0.27, 1.5) or not nives.is_on_floor()):
				_premi("salto")
				return
	if is_instance_valid(b.braccio):
		var px: float = b.braccio.punta.x / U
		var dx := x - px
		if b.stato == "tira" and b._t > 0.3 and signf(dx) == -b._dir and absf(dx) < 9.0:
			if _notato("tira" + giro, dt) and (absf(dx) < 3.6 or not nives.is_on_floor()):
				_premi("salto")
			return
		if b._corrente == "sega" and b.stato in ["affila", "sega"] and signf(x - bx) == b._dir:
			if b.stato == "affila":
				_notato("sega" + giro, dt)
				_allontana(bx, 8.5)
				return
			if signf(b._velocita) == signf(dx) and _notato("sega" + giro + str(b._fatti), dt, 0.5) and (absf(dx) < 4.6 or not nives.is_on_floor()):
				_premi("salto")
				_premi("destra" if dx < 0.0 else "sinistra")  # le salta incontro
			return
		if (b._corrente == "sega_alta" and b.stato in ["affila", "sega"]) or b.stato in ["mira_gancio", "gancio"]:
			if signf(x - bx) == b._dir and _notato("basso" + giro, dt):
				_premi("giu")
			return
	# segni a terra: maglio, àncora, rottami, salto, olio, tonfo
	for m in liv.get_children():
		if m.get("tipo") == "lama" and not m.is_queued_for_deletion():
			var sx: float = m.global_position.x / U
			var r: float = 3.2 if m.largo else 1.7
			if m == b._segno:
				r = 3.4 if b.fase > 1 else 2.6
				if not _fermo(b):
					continue
			if absf(sx - x) < r + (0.8 if _scelte.has("segno%d" % m.get_instance_id()) else 0.0) and _scappa("segno%d" % m.get_instance_id(), sx, r, b, dt):
				return
		elif m.has_method("scotta") and m.t < m.BRUCIA and absf(m.global_position.x / U - x) < 2.2:
			if _scappa("fuoco%d" % m.get_instance_id(), m.global_position.x / U, 2.5, b, dt):
				return
	# la carica: attraversarla a sfera
	if b.stato in ["rincorsa", "carica"] and (signf(x - bx) == b._dir or absf(x - bx) < 3.4):
		if _notato("carica" + giro, dt) and (absf(x - bx) < 7.5):
			_premi("rotola")
			_premi("destra" if b._dir < 0.0 else "sinistra")
		return
	if b.fase == 3 and x > liv.ARENA_X1 - 5.0:
		_premi("sinistra")
		if absf(x - bx) < 3.0 and b.quota_corpo < 3.0 and not b.cristallo_aperto:
			_premi("rotola")
		return
	if b.cristallo_aperto:
		_spara_al_cuore(b, x)
		return
	if b.fase < 3 and absf(x - bx) < 4.6 and (b._contatto or b.stato in ["attesa", "passo"]):
		if _notato("corpo" + giro, dt):
			_allontana(bx, 5.5)
		return
	# fra una mossa e l'altra colpisce la cabina, per incrinarla
	if b.fase == 2 and furbo and b.stato in ["passo", "urto", "atterra"] and absf(x - bx) > 4.5:
		_mira_a(Vector2(signf(bx - x), 0))
		return
	if b.fase == 3:
		var meta := clampf(bx, 706.0, 720.0) + (-5.0 if bx > 712.0 else 5.0)
		if absf(x - meta) > 1.0:
			_premi("destra" if meta > x else "sinistra")
		return
	if b.stato in ["attesa", "passo", "cabina", "crolla", "esce", "sale"]:
		var meta := clampf(bx + (7.5 if x > bx else -7.5), 701.5, 726.5)
		if absf(x - meta) > 1.0:
			_premi("destra" if meta > x else "sinistra")


func _fermo(b: Node2D) -> bool:
	match b.stato:
		"alza": return b._t > b.PREAVVISO * 0.85 - b.BLOCCA_MIRA
		"cala", "salto", "tonfo": return true
		"molleggia": return b._t > b.PREAVVISO_SALTO - b.BLOCCA_MIRA
		"mira_tonfo": return b._t > b.PREAVVISO_TONFO * 0.9 - b.BLOCCA_MIRA
	return false


## Si sposta dal punto `da`; presa una direzione non cambia idea. Contro la parete passa a sfera.
func _scappa(chiave: String, da: float, largo: float, b: Node2D, dt: float) -> bool:
	if not _notato(chiave, dt, 0.75 if chiave.begins_with("segno") else 1.0):
		return false
	var x := P().x
	if not _scelte.has(chiave):
		var verso := 1.0 if x >= da else -1.0
		var fine: float = liv.ARENA_X1 - (3.0 if b.fase == 3 else 0.7)
		if x + verso * largo > fine or x + verso * largo < liv.ARENA_X0 + 0.7:
			verso = -verso
		_scelte[chiave] = verso
	_premi("destra" if _scelte[chiave] > 0.0 else "sinistra")
	# attraversare la Piovra o restare stretti: a sfera
	var bx: float = b.global_position.x / U
	if b.fase < 3 and signf(bx - x) == _scelte[chiave] and absf(bx - x) < 5.0:
		_premi("rotola")
	return true


func _allontana(da: float, quanto: float) -> void:
	var x := P().x
	var verso := 1.0 if x >= da else -1.0
	if absf(x - da) >= quanto:
		return
	if x + verso > liv.ARENA_X1 - 0.6 or x + verso < liv.ARENA_X0 + 0.6:
		return
	_premi("destra" if verso > 0.0 else "sinistra")


func _spara_al_cuore(b: Node2D, x: float) -> void:
	var c: Vector2 = b.cristallo_globale()
	var cx := c.x / U
	var h: float = (nives.global_position.y - 44.0 - c.y) / U
	var lato := 1.0 if x > cx else -1.0
	var meta := cx + lato * h
	if meta < liv.ARENA_X0 + 0.7 or meta > liv.ARENA_X1 - (2.5 if b.fase == 3 else 0.7):
		lato = -lato
		meta = cx + lato * h
	if absf(x - meta) > 0.6:
		_premi("destra" if meta > x else "sinistra")
		if absf(b.global_position.x / U - x) < 3.0 and signf(meta - x) == signf(b.global_position.x / U - x):
			_premi("rotola")
	elif _rng.randf() > 0.08:
		_mira_a(Vector2(-lato, 1.0))


## Le pozze accese si vedono: non ci cammina dentro.
func _non_nel_fuoco() -> void:
	if _voglio.has("rotola") or _voglio.has("mira_ferma"):
		return
	var verso := 1.0 if _voglio.has("destra") else (-1.0 if _voglio.has("sinistra") else 0.0)
	for m in liv.get_children():
		var acceso: bool = m.has_method("scotta") and m.t < m.BRUCIA
		var d: float = (m.global_position.x / U - P().x) * verso if acceso else -1.0
		if d > 0.6 and d < 2.6:
			var fretta: bool = is_instance_valid(liv.boss._segno) and absf(liv.boss._segno.global_position.x / U - P().x) < 4.2
			if fretta or P().x > liv.ARENA_X1 - 7.0 and verso < 0.0:
				_premi("rotola")  # alle spalle ci sono gli ingranaggi: passa a sfera
				return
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
