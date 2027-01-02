extends SceneTree
## Prove della Mantide di Vetro (boss del livello 3 del bioma D): corazza, cuore scoperto,
## fendente, lame alte e basse, raffica e sabbia opaca, salto, vita persa, sconfitta e uscita.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_mantide.gd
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
	liv = load("res://scenes/d_livello3.tscn").instantiate()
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
	_verifica("entrando nella navata comincia lo scontro", b != null and liv.combattimento, liv.combattimento)
	await _attendi(110)
	_verifica("la Mantide scende e cammina", b.stato == "cammina" and absf(b.global_position.y - b.suolo) < 2.0, b.stato)
	var v0: int = b.vita
	b.ferisci(5, "cuore")
	b.ferisci(5, "corpo")
	_verifica("ad ali chiuse i colpi non contano", b.vita == v0, b.vita)
	# lame: quella alta passa sopra chi si accovaccia, quella bassa si salta
	for alta in [true, false]:
		_ferma(b)
		_posa(Vector2(508, -0.95))
		Partita.energia = 50.0
		if alta:
			Input.action_press("giu")
		await _attendi(12)
		b._lancia(alta, 10.0 * U)
		for i in 100:
			await physics_frame
			for l in root.get_tree().get_nodes_in_group("boss_pezzo"):
				if not alta and l.global_position.x - nives.global_position.x < 2.4 * U and l.global_position.x > nives.global_position.x:
					Input.action_press("salto")
		_lascia()
		_verifica("la lama %s si schiva" % ("alta" if alta else "bassa"), Partita.energia == 50.0, Partita.energia)
		_posa(Vector2(508, -0.95))
		await _attendi(30)
		b._lancia(alta, 10.0 * U)
		await _attendi(100)
		_verifica("e ferisce chi resta in piedi", Partita.energia < 50.0, Partita.energia)
	# fendente
	_ferma(b)
	_posa(Vector2(b.global_position.x / U - 3.0, -0.95))
	Partita.energia = 50.0
	b._cambia("fendente")
	b._colpito = false
	await _attendi(35)
	_verifica("prima alza le lame", Partita.energia == 50.0 and not b._colpito, b._colpito)
	await _attendi(25)
	_verifica("poi le cala su chi è vicino", Partita.energia < 50.0, Partita.energia)
	# raffica: sul vetro si è spinti via, sulla sabbia quasi no
	var spostata := []
	for x in [512.0, 506.0]:
		_ferma(b)
		b.global_position.x = 519.0 * U
		_posa(Vector2(x, -0.95))
		b._cambia("raffica")
		b._lanci = 9
		b._apri(true)
		await _attendi(100)
		spostata.append(x - nives.global_position.x / U)
	_verifica("la raffica spinge sul vetro e poco sulla sabbia", spostata[0] > 1.5 and spostata[1] < spostata[0] * 0.6, spostata)
	_verifica("nella raffica il cuore è scoperto e le bocche soffiano", b.cuore_scoperto and liv._correnti_arena[0].viva, [b.cuore_scoperto, liv._correnti_arena[0].viva])
	# con le armi di partenza il cuore si prende: saltando e dalla corrente
	for q in [[Vector2(513, -0.95), "saltando"], [Vector2(502.2, 1.6), "dalla corrente"]]:
		_ferma(b)
		b.global_position.x = 519.0 * U
		_posa(q[0])
		nives.verso = 1
		b._cambia("raffica")
		b._lanci = 9
		b._apri(true)
		await _attendi(60)
		v0 = b.vita
		Input.action_press("sparo")
		for i in 120:
			if q[1] == "saltando":
				if i % 45 == 0:
					Input.action_press("salto")
				if i % 45 == 15:
					Input.action_release("salto")
			await physics_frame
		_lascia()
		_verifica("%s i colpi arrivano al cuore" % q[1], b.vita < v0 - 4, [v0, b.vita])
	b._riprendi(1000.0)
	b._apri(true)
	b.ferisci(b.TETTO, "cuore")
	_verifica("raggiunto il tetto richiude le ali", not b.cuore_scoperto, b.stato)
	# salto dall'altra parte
	_ferma(b)
	_posa(Vector2(502, -0.95))
	b.global_position.x = 519.0 * U
	b._mossa = 4
	b._pausa = 0.0
	b._cambia("cammina")
	await _attendi(70)
	_verifica("si alza in volo", b.global_position.y < b.suolo - 2.0 * U, b.stato)
	await _attendi(75)
	_verifica("e atterra dall'altra parte", b.global_position.x < 512.0 * U and absf(b.global_position.y - b.suolo) < 2.0, b.global_position / U)
	# finite le vite: l'arena torna com'era
	nives.set("_invulnerabile", 0.0)
	Partita.vite = 1
	Partita.danno(500.0)
	await _attendi(10)
	Partita.continua()
	paused = false
	nives.riparti()
	_verifica("finite le vite lo scontro ricomincia", not liv.combattimento and not is_instance_valid(b) and liv.raffiche.comando == 0.0, liv.combattimento)
	await _entra()
	b = liv.boss
	await _attendi(110)
	b.vita = b.VITA / 2 + 1
	b._apri(true)
	b.ferisci(3, "cuore")
	_verifica("sotto metà vita si infuria", b.furia, b.vita)
	b.vita = 2
	b._apri(true)
	b.ferisci(3, "cuore")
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


## Mette la Mantide in attesa, ad ali chiuse, senza più pezzi in giro.
func _ferma(b: Node2D) -> void:
	_lascia()
	for n in root.get_tree().get_nodes_in_group("boss_pezzo"):
		n.queue_free()
	b._riprendi(1000.0)
	b.global_position = Vector2(521.0 * U, b.suolo)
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
			visto.append({"stato": b.stato, "x": b.global_position.x, "dir": b._dir, "aperto": b.cuore_scoperto, "colpito": b._colpito,
				"a": b._a.x})
			if visto.size() <= ritardo:
				continue
			if nives.colpi_subiti > colpi:
				colpi = nives.colpi_subiti
				diario[b.stato] = diario.get(b.stato, 0) + 1
				if "traccia" in OS.get_cmdline_user_args():
					print("  ferita a %.1f s in %s: Nives %s, Mantide x %.1f verso %d, vita %d" % [t, b.stato, str((nives.global_position / U).snapped(Vector2(0.1, 0.1))), b.global_position.x / U, int(b._dir), b.vita])
			salto_da = _gioca(visto.pop_front(), b, salto_da)
		_lascia()
		print("riflessi %.2f  partita %d: %s in %.0f s, vite perse %d, ferite %d, vita del boss %s, ferite per stato %s" % [riflessi, k, "VINTA" if liv.vinto else "persa", t, vite - Partita.vite, nives.colpi_subiti - ferite, str(liv.boss.vita) if is_instance_valid(liv.boss) else "-", diario])
		# da capo: si rifà la scena
		liv.queue_free()
		await _attendi(3)
		Partita.nuova_partita()
		liv = load("res://scenes/d_livello3.tscn").instantiate()
		root.add_child(liv)
		preload("res://tests/senza_velo.gd").togli(liv)
		await _attendi(5)
		nives = liv.nives
		_via_creature()


func _lascia() -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)


var _incerto := 0.05
var _errore := 0.0  # quanto sbaglia i tempi la prossima schivata (secondi)
var _giu := 0  # fotogrammi per cui resta accovacciata

## Una decisione: ritorna i fotogrammi da cui dura il salto (0 = nessun salto in corso).
func _gioca(v: Dictionary, b: Node2D, salto: int) -> int:
	var x := nives.global_position.x
	var dx: float = v["x"] - x
	var dist := absf(dx)
	var verso_boss := signf(dx) if dx != 0.0 else 1.0
	var spalle: float = x - b.x_sinistra if verso_boss > 0.0 else b.x_destra - x
	var vai := 0.0
	var spara := false
	var salta := false
	var oltre := false
	match v["stato"]:
		"avvicina":
			vai = -verso_boss
			if spalle < 3.0 * U and dist < 6.0 * U:
				salta = true
				oltre = true
		"fendente":
			if not v["colpito"]:
				vai = -verso_boss if dist < 6.5 * U else 0.0
				if spalle < 1.5 * U and dist < 6.0 * U:
					salta = true
					oltre = true
		"raffica":
			# contro vento, e un salto dopo l'altro sparando al cuore
			spara = dist > 2.5 * U
			vai = verso_boss if dist > 7.5 * U else (0.0 if dist > 5.0 * U else -verso_boss)
			salta = v["aperto"]
		"salto":
			vai = signf(x - v["a"]) if absf(x - v["a"]) < 5.5 * U else 0.0
			spara = true
		_:
			vai = -verso_boss if dist < 7.5 * U else 0.0
			if spalle < 2.0 * U and dist < 5.0 * U:
				salta = true
				oltre = true
	# lame in arrivo: chi gioca ne segue il volo, sbagliando un po' i tempi
	for l in root.get_tree().get_nodes_in_group("boss_pezzo"):
		var d: float = (l.global_position.x - x) * -signf(l.velocita.x)
		if d < 0.0 or d > 5.0 * U:
			continue
		if l.global_position.y < b.suolo - 35.0:
			if d < (4.0 + _errore * 10.0) * U:
				_giu = 26
			salta = false
		else:
			salta = d < (2.6 + _errore * 10.0) * U
			oltre = false
	for a in ["destra", "sinistra", "sparo", "su", "giu"]:
		Input.action_release(a)
	if _giu > 0:
		_giu -= 1
		if nives.is_on_floor():
			Input.action_press("giu")
			return 0
	if spara:
		if vai == 0.0 and nives.verso != int(verso_boss):
			vai = verso_boss
		Input.action_press("sparo")
	if salto > 0:
		if _oltre:
			vai = _verso_salto
			Input.action_release("sparo")
			if salto == 22:
				Input.action_press("su")
				Input.action_press("salto")
		if salto == (20 if _oltre else 12):
			Input.action_release("salto")
		if salto > 34:
			Input.action_release("salto")
		if vai != 0.0:
			Input.action_press("destra" if vai > 0.0 else "sinistra")
		if salto > 10 and nives.is_on_floor():
			Input.action_release("salto")  # tenuto premuto, il salto dopo non partirebbe mai
			return 0
		return salto + 1
	if vai != 0.0:
		Input.action_press("destra" if vai > 0.0 else "sinistra")
	if salta and nives.is_on_floor():
		Input.action_press("salto")
		_oltre = oltre
		_verso_salto = verso_boss
		_errore = randfn(0.0, _incerto)
		return 1
	return 0


var _oltre := false  # il salto in corso serve a scavalcare la Mantide
var _verso_salto := 1.0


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
