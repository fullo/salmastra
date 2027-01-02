extends SceneTree
## Prove della Gru (boss del livello 3 del bioma E): corazza, becco e forno aperto, penne di ferro, gancio,
## furia, vita persa, sconfitta e uscita.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_gru.gd
## Con "-- duello [riflessi] [partite]" un giocatore simulato affronta il boss senza trucchi, con le armi
## di partenza: riflessi in secondi (0.3 il medio, 0.15 l'esperto, 0.5 il negato).

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/e_livello3.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	_via_creature()
	var arg := OS.get_cmdline_user_args()
	if arg.size() > 0 and arg[0] == "duello":
		await _duelli(float(arg[1]) if arg.size() > 1 else 0.3, int(arg[2]) if arg.size() > 2 else 3)
		quit()
		return
	await _entra()
	var b: Node2D = liv.boss
	_verifica("entrando nel bacino comincia lo scontro", b != null and liv.combattimento, liv.combattimento)
	await _attendi(115)
	_verifica("la Gru scende dal cielo e cammina", b.stato == "cammina" and absf(b.global_position.y - b.suolo) < 2.0, b.stato)
	var v0: int = b.vita
	b.ferisci(5, "forno")
	b.ferisci(5, "corpo")
	_verifica("a forno chiuso i colpi non contano", b.vita == v0, b.vita)
	# il becco: chi resta sul segno è colpito, chi si sposta no; e dopo il forno è aperto
	for ferma in [true, false]:
		_ferma(b)
		_posa(Vector2(550, -0.95))
		await _attendi(10)
		b._picchi = 0
		b._cambia("mira")
		for i in 200:
			await physics_frame
			if not ferma and b.stato == "piega":
				Input.action_press("sinistra")
			if b.stato == "piantata":
				break
		_lascia()
		_verifica("il becco %s" % ("prende chi resta sul segno" if ferma else "manca chi si sposta"), (Partita.energia < 50.0) == ferma, Partita.energia)
	_verifica("piantata, il forno è aperto", b.stato == "piantata" and b.forno_aperto, b.stato)
	# con le armi di partenza il forno si prende da terra e saltando
	for q in ["da terra", "saltando"]:
		_ferma(b)
		b.global_position.x = 556.0 * U
		b._dir = -1.0
		_posa(Vector2(550.5, -0.95))
		await _attendi(10)
		nives.verso = 1
		b._cambia("piantata")
		b._apri(true)
		v0 = b.vita
		Input.action_press("sparo")
		if q == "da terra":
			Input.action_press("destra")
			Input.action_press("su")
			Input.action_press("mira_ferma")
		for i in 100:
			if q == "saltando":
				if i % 45 == 0:
					Input.action_press("salto")
				if i % 45 == 15:
					Input.action_release("salto")
			await physics_frame
		_lascia()
		_verifica("%s i colpi arrivano al forno" % q, b.vita < v0 - 4, [v0, b.vita])
	b._riprendi(1000.0)
	b._cambia("piantata")
	b._apri(true)
	b.ferisci(b.TETTO, "forno")
	_verifica("raggiunto il tetto si libera", not b.forno_aperto and b.stato == "stacca", b.stato)
	# le penne: tra due segni si è al sicuro
	for sul_segno in [true, false]:
		_ferma(b)
		_posa(Vector2(550, -0.95))
		await _attendi(10)
		b._salve = 1
		b._cambia("penne")
		b._segna_penne()
		if not sul_segno:
			_posa(Vector2(551.5, -0.95))
		await _attendi(130)
		_verifica("le penne %s" % ("colpiscono sul segno" if sul_segno else "lasciano posto tra i segni"), (Partita.energia < 50.0) == sul_segno, Partita.energia)
	# il gancio: chi resta a terra è colpito, con due salti no
	for salta in [false, true]:
		_ferma(b)
		b.global_position.x = 556.0 * U
		b._dir = -1.0
		_posa(Vector2(550, -0.95))
		await _attendi(10)
		b._cambia("gancio")
		b._gancio = b.PETTO
		b._gancio_fuori = true
		var prima := 0.0
		for i in 260:
			await physics_frame
			var d: float = b.gancio_globale().x - nives.global_position.x
			if salta and b.stato == "gancio" and b._colpito and nives.is_on_floor() and absf(d) < 2.6 * U and absf(d) < absf(prima):
				Input.action_press("salto")
			elif nives.velocity.y > -2.0 * U:
				Input.action_release("salto")
			prima = d
		_lascia()
		_verifica("il gancio %s" % ("si salta all'andata e al ritorno" if salta else "prende chi resta a terra"), (Partita.energia == 50.0) == salta, Partita.energia)
	# finite le vite: l'arena torna com'era
	nives.set("_invulnerabile", 0.0)
	Partita.vite = 1
	Partita.danno(500.0)
	await _attendi(10)
	Partita.continua()
	paused = false
	nives.riparti()
	_verifica("finite le vite lo scontro ricomincia", not liv.combattimento and not is_instance_valid(b), liv.combattimento)
	await _entra()
	b = liv.boss
	await _attendi(115)
	b.vita = b.VITA / 2 + 1
	b._apri(true)
	b.ferisci(3, "forno")
	_verifica("sotto metà vita si infuria", b.furia, b.vita)
	b.vita = 2
	b._apri(true)
	b.ferisci(3, "forno")
	_verifica("a zero cede", b.stato == "sconfitta", b.stato)
	await _attendi(230)
	_verifica("la chiusa di destra è aperta", liv.vinto and not is_instance_valid(liv._parete_destra), liv.vinto)
	Input.action_press("destra")
	for i in 900:
		await physics_frame
		if Partita.stato == Partita.Stato.VINTO:
			break
	Input.action_release("destra")
	_verifica("oltre la chiusa il livello è superato", Partita.stato == Partita.Stato.VINTO, nives.global_position.x / U)
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


## Mette la Gru in attesa, a forno chiuso, senza più pezzi in giro.
func _ferma(b: Node2D) -> void:
	_lascia()
	for n in root.get_tree().get_nodes_in_group("boss_pezzo"):
		n.queue_free()
	b._riprendi(1000.0)
	b.global_position = Vector2(558.0 * U, b.suolo)
	Partita.energia = 50.0


func _via_creature() -> void:
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.queue_free()


# --- Duello: un giocatore simulato ----------------------------------------------------------

func _duelli(riflessi: float, partite: int) -> void:
	_incerto = riflessi * 0.35
	for k in partite:
		seed(100 + k + 100 * int(OS.get_environment("SEME")))
		var pronti := riflessi * randf_range(0.85, 1.15)  # nessuna partita è uguale all'altra
		await _entra()
		preload("res://tests/corredo.gd").metti(Partita)
		var vite: int = Partita.vite
		var t := 0.0
		var ferite: int = nives.colpi_subiti
		var visto := []  # lo stato del boss come lo vede chi gioca: in ritardo
		var ritardo := int(pronti * 60.0)
		var salto_da := 0
		var colpi := ferite
		var diario := {}  # in quale stato del boss arrivano le ferite
		while Partita.vite > 0 and not liv.vinto and t < 300.0:
			await physics_frame
			t += 1.0 / 60.0
			var b: Node2D = liv.boss
			if b == null or not is_instance_valid(b):
				visto.clear()
				_lascia()
				if not liv.vinto:
					Input.action_press("destra")
				continue
			visto.append({"stato": b.stato, "x": b.global_position.x, "dir": b._dir, "aperto": b.forno_aperto, "colpito": b._colpito,
				"punta": b.punta(), "gancio": b.gancio_globale().x, "segni": b._segni.duplicate()})
			if visto.size() <= ritardo:
				continue
			if nives.colpi_subiti > colpi:
				colpi = nives.colpi_subiti
				diario[b.stato] = diario.get(b.stato, 0) + 1
				if "traccia" in OS.get_cmdline_user_args():
					print("  ferita a %.1f s in %s: Nives %s, Gru x %.1f verso %d, vita %d" % [t, b.stato, str((nives.global_position / U).snapped(Vector2(0.1, 0.1))), b.global_position.x / U, int(b._dir), b.vita])
			salto_da = _gioca(visto.pop_front(), b, salto_da)
		_lascia()
		print("riflessi %.2f  partita %d: %s in %.0f s, vite perse %d, ferite %d, vita del boss %s, ferite per stato %s" % [riflessi, k, "VINTA" if liv.vinto else "persa", t, vite - Partita.vite, nives.colpi_subiti - ferite, str(liv.boss.vita) if is_instance_valid(liv.boss) else "-", diario])
		# da capo: si rifà la scena
		liv.queue_free()
		await _attendi(3)
		Partita.nuova_partita()
		liv = load("res://scenes/e_livello3.tscn").instantiate()
		root.add_child(liv)
		preload("res://tests/senza_velo.gd").togli(liv)
		await _attendi(5)
		nives = liv.nives
		_via_creature()


func _lascia() -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)


var _incerto := 0.05
var _errore := 0.0  # quanto sbaglia i tempi il prossimo salto (secondi)
var _gancio_prima := 0.0
var _passa := 0.0  # verso in cui sta passando sotto la Gru

## Una decisione su quello che ha visto (in ritardo): ritorna i fotogrammi da cui dura il salto (0 = a terra).
func _gioca(v: Dictionary, b: Node2D, salto: int) -> int:
	var x := nives.global_position.x
	var dx: float = v["x"] - x
	var dist := absf(dx)
	var verso_boss := signf(dx) if dx != 0.0 else 1.0
	if v["stato"] not in ["cammina", "stacca"]:
		_passa = 0.0
	var vai := 0.0
	var spara := false
	var salta := false
	match v["stato"]:
		"cammina", "entrata", "stacca":
			# a distanza media; se è finita in un angolo le passa sotto mentre è ferma
			vai = -verso_boss if dist < 5.0 * U else 0.0
			if minf(x - b.x_sinistra, b.x_destra - x) < 4.0 * U and dist < 7.0 * U and _passa == 0.0:
				_passa = verso_boss
			if _passa != 0.0:
				vai = _passa
				if (x - v["x"]) * _passa > 5.0 * U:
					_passa = 0.0
		"mira", "piega", "becca":
			# via dal segno, dalla parte dove c'è più posto
			var d: float = x - v["punta"]
			if absf(d) < 2.2 * U and v["stato"] != "mira":
				vai = signf(d) if absf(d) > 0.3 * U else -verso_boss
				if (vai < 0.0 and x - b.x_sinistra < 1.2 * U) or (vai > 0.0 and b.x_destra - x < 1.2 * U):
					vai = -vai
		"piantata":
			spara = true
			vai = verso_boss if dist > 5.5 * U else (-verso_boss if dist < 3.6 * U else 0.0)
			salta = dist < 7.5 * U
		"penne":
			# nel posto libero più vicino tra due segni
			vai = _riparo(v["segni"], x) if not v["segni"].is_empty() else 0.0
		"gancio":
			# esce dalla striscia che segna fin dove arriva; se non c'è posto, salta
			vai = -verso_boss if dist < 10.4 * U else 0.0
			# chi gioca segue il volo del gancio, che è regolare, sbagliando un po' i tempi
			var g: float = b.gancio_globale().x - x
			var arriva := absf(g) < absf(_gancio_prima)
			salta = v["colpito"] and arriva and absf(g) < (3.0 + _errore * 10.0) * U
			_gancio_prima = g
	for a in ["destra", "sinistra", "sparo"]:
		Input.action_release(a)
	if spara:
		if vai == 0.0 and nives.verso != int(verso_boss):
			vai = verso_boss
		Input.action_press("sparo")
	if vai != 0.0:
		Input.action_press("destra" if vai > 0.0 else "sinistra")
	if salto > 0:
		if salto == 14:
			Input.action_release("salto")
		if salto > 10 and nives.is_on_floor():
			Input.action_release("salto")  # tenuto premuto, il salto dopo non partirebbe mai
			return 0
		return salto + 1
	Input.action_release("salto")
	if salta and nives.is_on_floor():
		Input.action_press("salto")
		_errore = randfn(0.0, _incerto)
		return 1
	return 0


func _riparo(segni: Array, x: float) -> float:
	var vicino := INF
	for s in segni:
		if absf(s - x) < absf(vicino):
			vicino = s - x
	if absf(vicino) > 1.2 * U:
		return 0.0
	var via := -signf(vicino) if absf(vicino) > 2.0 else 1.0
	return via


# --- Utilità ---

func _entra() -> void:
	Partita.nuova_partita()
	_posa(Vector2(536, -0.9))
	nives.punto_ripartenza = Vector2(533 * U, 0.9 * U)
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
