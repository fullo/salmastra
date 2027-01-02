extends SceneTree
## Prove del livello 3 del bioma E («Il Cantiere»): nastri, presse, magneti, forni, catene, Cane tenaglia,
## Rana pressa, segreti e percorso intero dall'inizio all'arena con le sole armi di partenza.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_e_livello3.gd [-- meccaniche|percorso|segreti|lanterne]

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var traccia := false
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/e_livello3.tscn").instantiate()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	var arg := OS.get_cmdline_user_args()
	traccia = "traccia" in arg
	var tutte := not ["meccaniche", "percorso", "segreti", "lanterne"].any(func(q): return q in arg)
	if tutte or "meccaniche" in arg:
		_verifica("dieci segreti con nomi diversi (tre sono lanterne)", _nomi_segreti() == 10 and Partita.segreti_totali == 10, [_nomi_segreti(), Partita.segreti_totali])
		await _prove_macchine()
		await _prove_magneti()
		await _prove_creature()
	if tutte or "percorso" in arg:
		await _prove_percorso()
	if tutte or "segreti" in arg:
		await _prove_segreti()
	if tutte or "lanterne" in arg:
		await _prove_lanterne()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _nomi_segreti() -> int:
	var nomi := {}
	for s in liv.get_children():
		if s.is_in_group("segreto") or (s.is_in_group("lanterna_con_premio")):
			nomi[s.id] = true
	return nomi.size()


# --- Nastri, presse, forni, catene ---

func _prove_macchine() -> void:
	_via_creature()
	await _metti(Vector2(16, 0.1))
	await _attendi(60)
	_verifica("il nastro porta avanti chi sta fermo", P().x > 18.5, P())
	await _metti(Vector2(38, 0.1))
	await _attendi(60)
	_verifica("quello contrario porta indietro", P().x < 35.5, P())
	await _metti(Vector2(29, 0.1))
	Input.action_press("destra")
	Input.action_press("rotola")
	var t := 0
	while P().x < 42.0 and t < 240:
		await physics_frame
		t += 1
	_verifica("a sfera lo si supera", P().x >= 42.0 and t < 110, [P(), t])
	# la pressa: ferisce chi resta sotto, non chi passa mentre è su
	var p: Node = _piu_vicino("pressa", Vector2(114, 3))
	await _metti(Vector2(114, 3.1))
	var ferita := false
	for i in int(p.ciclo() * 60.0) + 10:
		await physics_frame
		ferita = ferita or Partita.energia < 50.0
	_verifica("la pressa schiaccia chi resta sotto", ferita, Partita.energia)
	# a terra ferisce solo il blocco: lo stelo sopra si attraversa senza danno
	await _metti(Vector2(109, 3.1))
	while p._giu < 1.0:
		await physics_frame
	nives._invulnerabile = 0.0
	var colpi: int = nives.colpi_subiti
	for alto in [1.5, 2.0, 2.7]:
		nives.global_position = Vector2(114, -(3.0 + alto)) * U
		nives.velocity = Vector2.ZERO
		await physics_frame
	_verifica("lo stelo della pressa non ferisce", p._giu == 1.0 and nives.colpi_subiti == colpi, [p._giu, nives.colpi_subiti - colpi])
	nives.global_position = Vector2(114, -3.6) * U
	await _attendi(2)
	_verifica("il blocco a terra ferisce ancora", p._giu == 1.0 and nives.colpi_subiti == colpi + 1, [p._giu, nives.colpi_subiti - colpi])
	await _metti(Vector2(109, 3.1))
	while p.manca() < 1.6:
		await physics_frame
	Input.action_press("destra")
	await _attendi(75)
	_verifica("appena risalita si passa di corsa", P().x > 117.0 and Partita.energia == 50.0, [P(), Partita.energia])
	var f: Node = _piu_vicino("forno", Vector2(152.5, 3))
	await _metti(Vector2(150.5, 3.1))
	ferita = false
	for i in int(f.ciclo() * 60.0) + 10:
		await physics_frame
		ferita = ferita or Partita.energia < 50.0
	_verifica("il forno brucia chi gli sta davanti", ferita, Partita.energia)
	await _metti(Vector2(370.2, 6.6))
	await _attendi(15)
	_verifica("la piattaforma appesa regge un attimo", nives.is_on_floor(), P())
	await _attendi(60)
	_verifica("poi la catena si spezza", not nives.is_on_floor(), P())
	nives.global_position = Vector2(384 * U, -6.1 * U)
	await _attendi(230)
	_verifica("e la piattaforma torna al suo posto", absf(_piu_vicino("appesa", Vector2(370.2, 6.4)).global_position.y + 6.4 * U) < 2.0, "")


# --- Magneti ---

func _prove_magneti() -> void:
	var m: Node = _piu_vicino("magnete", Vector2(210, 11))
	await _metti(Vector2(210, 3.1))
	await _attendi(40)
	_verifica("in piedi il magnete non prende Nives", P().y < 3.3, P())
	Input.action_press("rotola")
	await _attendi(60)
	_verifica("a sfera la solleva", P().y > 9.0 and m.tiene, P())
	await _attendi(130)
	_verifica("e la porta dall'altra parte", P().x > 217.0 and P().y > 9.0, P())
	Input.action_release("rotola")
	await _attendi(40)
	_verifica("aprendosi si scende sul piano", nives.is_on_floor() and absf(P().y - 9.0) < 0.2, P())
	await _attendi(150)
	_verifica("il magnete torna indietro da solo", m.global_position.x < 210.5 * U, m.global_position / U)
	await _metti(Vector2(210, 3.1))
	Input.action_press("rotola")
	await _attendi(50)
	Input.action_press("giu")
	await _attendi(3)
	Input.action_release("giu")
	await _attendi(16)
	_verifica("un colpo a terra stacca dal magnete", P().y < 5.0, P())
	Input.action_release("rotola")
	# a tempo
	await _metti(Vector2(288.5, 7.5))
	Input.action_press("rotola")
	var su := false
	var giu := false
	for i in 320:
		await physics_frame
		su = su or P().y > 13.0
		giu = giu or (su and P().y < 8.0)
	_verifica("quello a tempo solleva e poi lascia cadere", su and giu, [su, giu])


# --- Creature ---

func _prove_creature() -> void:
	_via_creature()
	await _metti(Vector2(206, 3.1))
	var c: Node = liv._creatura("cane", Vector2(200, 3))
	var visti := {}
	for i in 300:
		await physics_frame
		visti[c.stato()] = true
		# lo si salta quando si raccoglie
		if c.stato() == "balzo" and c._tempo > 0.25 and nives.is_on_floor():
			Input.action_press("salto")
		elif nives.velocity.y > 0.0:
			Input.action_release("salto")
		if c.stato() == "piantato":
			break
	_verifica("il Cane si alza, corre, balza e resta piantato", visti.has("corsa") and visti.has("balzo") and visti.has("piantato") and Partita.energia == 50.0, [visti.keys(), Partita.energia])
	var v: int = c.vita
	c.colpisci(1)
	_verifica("piantato, i colpi valgono doppio", c.vita == v - 2, [v, c.vita])
	c.colpisci(9)
	await _metti(Vector2(206, 3.1))
	c = liv._creatura("cane", Vector2(200, 3))
	await _attendi(170)
	_verifica("chi resta fermo viene morso", Partita.energia < 50.0, Partita.energia)
	c.colpisci(20)
	await _metti(Vector2(206, 3.1))
	c = liv._creatura("rana", Vector2(200, 3))
	visti = {}
	for i in 240:
		await physics_frame
		visti[c.stato()] = true
		if c.stato() == "salto":
			Input.action_press("destra")
	_verifica("la Rana salta, batte e sfiata; spostandosi non si è presi", visti.has("salto") and visti.has("sfiata") and Partita.energia == 50.0, [visti.keys(), Partita.energia])
	c.colpisci(30)
	await _attendi(60)
	_verifica("abbattuta sparisce", not is_instance_valid(c), "")
	# la pressa schiaccia anche loro
	c = liv._creatura("cane", Vector2(114, 3))
	await _metti(Vector2(102, 3.1))
	c._attesa = 100.0
	for i in 240:
		await physics_frame
		if not is_instance_valid(c):
			break
	_verifica("la pressa schiaccia anche i nemici", not is_instance_valid(c), "")


# --- Segreti ---

func _prove_segreti() -> void:
	_via_creature()
	var ids := {}
	for s in liv.get_children():
		if s.is_in_group("segreto"):
			ids[s.id] = s
	# 1: dalla fossa in fondo al nastro, a sfera verso sinistra
	await _metti(Vector2(43.3, 0.2))
	await _attendi(30)
	await _tieni(["rotola", "sinistra"], 120)
	_verifica("sotto il nastro c'è e3_sotto_il_nastro", ids["e3_sotto_il_nastro"].aperto, P())
	await _tieni(["rotola", "destra"], 120)
	await _cammina_a(43.4)
	await _su_a(45.4, 0.0)
	_verifica("e se ne esce", P().y > -0.2, P())
	# 2: dentro il forno spento
	await _metti(Vector2(159, 3.1))
	await _tieni(["rotola", "destra"], 110)
	_verifica("dentro il forno spento c'è e3_forno_spento", ids["e3_forno_spento"].aperto, P())
	await _tieni(["rotola", "sinistra"], 120)
	_verifica("e si torna fuori", P().x < 161.0, P())
	# 3: dal magnete ci si lascia cadere sul pilastro basso, e lo stesso magnete riporta su
	await _metti(Vector2(227, 9.1))
	await _aggancia(227.0)
	while P().x < 234.8:
		await physics_frame
	Input.action_release("rotola")
	await _attendi(70)
	_verifica("sotto il magnete c'è e3_sotto_il_magnete", ids["e3_sotto_il_magnete"].aperto, P())
	await _cammina_a(235.6)
	Input.action_press("rotola")
	for i in 700:
		await physics_frame
		if P().y > 10.0 and P().x > 241.5:
			break
	Input.action_release("rotola")
	await _attendi(50)
	_verifica("e lo stesso magnete riporta su", nives.is_on_floor() and P().y > 7.9, P())
	# 4: le lastre incrinate con un colpo a terra
	await _metti(Vector2(356.3, 6.1))
	await _colpo_a_terra()
	await _attendi(60)
	await _cammina_a(364.0)
	_verifica("sotto le lastre c'è e3_stiva", ids["e3_stiva"].aperto, P())
	await _cammina_a(356.3)
	await _su_a(359.5, 6.0)
	_verifica("e se ne esce", P().y > 5.8, P())
	# 5: il condotto lungo
	await _metti(Vector2(405.2, 0.1))
	await _tieni(["rotola", "sinistra"], 100)
	await _cammina_a(394.2)
	await _dritto_su(3.1)
	await _su_a(396.2, 6.0)
	await _cammina_a(396.6)
	_verifica("dal condotto si arriva a e3_saracinesca", ids["e3_saracinesca"].aperto, P())
	await _metti(Vector2(405.2, 0.1))
	await _cammina_a(407.6)
	await _dritto_su(3.0)
	await _su_a(410.0, 6.0)
	_verifica("dalla fossa si risale", P().y > 5.8 and P().x > 409.0, P())
	# 6: fino in cima col magnete della gru
	await _metti(Vector2(448, 14.1))
	Input.action_press("rotola")
	for i in 500:
		await physics_frame
		if P().y > 33.6:
			break
	Input.action_release("rotola")
	await _attendi(1)
	await _balza("sinistra", 60)
	await _cammina_a(439.6)
	_verifica("in cima alla gru c'è e3_cima", ids["e3_cima"].aperto, P())


## Il colpo a terra: salto, sfera, giù.
func _colpo_a_terra() -> void:
	await _tieni(["salto"], 16)
	Input.action_press("rotola")
	await _attendi(6)
	await _tieni(["giu"], 4)
	await _attendi(20)
	Input.action_release("rotola")


## Doppio salto sul posto, fino alla trave a quota y.
func _dritto_su(y: float) -> void:
	await _tieni(["salto"], 20)
	Input.action_press("su")
	await _tieni(["salto"], 10)
	Input.action_release("su")
	await _attendi(60)
	if traccia:
		print("      dritto su a ", y, ": ", P())


## Doppio salto verso x, su un piano a quota y.
func _su_a(x: float, y: float) -> void:
	for prova in 3:
		await _tieni(["salto"], 20)
		Input.action_press("su")
		Input.action_press("salto")
		await _attendi(4)
		for i in 70:
			_verso(x - P().x if P().y > y - 0.4 and absf(x - P().x) > 0.3 else 0.0)
			await physics_frame
			if i > 20 and nives.is_on_floor():
				break
		for a in ["su", "salto", "destra", "sinistra"]:
			Input.action_release(a)
		await _attendi(4)
		if P().y > y - 0.3:
			return


## Lasciata la presa: un balzo in diagonale verso un lato.
func _balza(lato: String, durata: int) -> void:
	Input.action_press("su")
	Input.action_press(lato)
	Input.action_press("salto")
	await _attendi(4)
	Input.action_release("salto")
	Input.action_release("su")
	for i in durata:
		await physics_frame
		if traccia and i % 6 == 0:
			print("      balzo ", P().snapped(Vector2(0.1, 0.1)))
		if nives.is_on_floor():
			break
	Input.action_release(lato)


## Si mette sotto il magnete più vicino a x, a sfera, e aspetta di essere presa.
func _aggancia(x: float) -> Node:
	await _cammina_a(x)
	Input.action_press("rotola")
	for i in 900:
		await physics_frame
		for m in root.get_tree().get_nodes_in_group("magnete"):
			if m.tiene:
				return m
		if absf(P().x - x) > 0.8 and nives.is_on_floor():
			_verso(x - P().x)
		else:
			_verso(0.0)
	return null


# --- Lanterne segrete (solo con la Torcia) ---

func _prove_lanterne() -> void:
	_via_creature()
	var tutte := {}
	for l in root.get_tree().get_nodes_in_group("lanterna_segreta"):
		tutte[l.id if l.id != "" else "mostri"] = l
	for q in [["e3_lanterna_bacino", 521.0, 3.5], ["e3_lanterna_alta", 305.0, 13.1], ["mostri", 420.0, 6.1]]:
		await _metti(Vector2(q[1], q[2]))
		_col_fascio()
		await _tieni(["su", "sparo"], 60)
		_verifica("la Torcia accende %s da terra" % q[0], tutte[q[0]].accesa, P())
	await _attendi(70)
	_verifica("compaiono il Cane e la Rana", tutte["mostri"]._creati.size() == 2, tutte["mostri"]._creati.size())
	_via_creature()
	await _metti(Vector2(305, 13.1))
	await _tieni(["salto"], 20)
	Input.action_press("su")
	await _tieni(["salto"], 10)
	Input.action_release("su")
	var su := 0.0
	for i in 60:
		await physics_frame
		su = maxf(su, P().y)
	_verifica("quella alta resta fuori portata dei salti", su + 2.0 < 20.2 - 0.3, su)
	await _metti(Vector2(167, 8.1))
	nives.verso = 1
	await _tieni(["sparo"], 150)
	_verifica("i colpi aprono il blocco della lanterna murata", not tutte["e3_lanterna_murata"].nascosta(), "")
	_col_fascio()
	await _tieni(["sparo"], 60)
	_verifica("e la Torcia la accende", tutte["e3_lanterna_murata"].accesa, tutte["e3_lanterna_murata"].luce)


func _col_fascio() -> void:
	if not Partita.armi_possedute.has("fascio"):
		Partita.armi_possedute.append("fascio")
	Partita.arma = "fascio"
	Partita.lanterna = Partita.lanterna_max


# --- Percorso intero ---

func _via_creature() -> void:
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.queue_free()


## Una corsa sola dalla partenza all'arena, senza mai spostare Nives a mano. Ogni tratto è
## [nome, azione]: un numero vuol dire «corri fino a x».
func _prove_percorso() -> void:
	_via_creature()
	await _metti(Vector2(-7, 0.1))
	var vite: int = Partita.vite
	for tratto in [
			["i primi nastri", func(): return await _corri_fino(50.0)],
			["i nastri sopra il vuoto", func(): return await _corri_fino(104.0)],
			["la prima pressa", func(): return await _sotto_pressa(114.0, 118.0)],
			["tre presse sul nastro", func():
				var ok := true
				for x in [127.0, 132.6, 138.2]:
					ok = await _sotto_pressa(x, x + 2.6) and ok
				return await _corri_fino(147.0) and ok],
			["il forno", func():
				var f: Node = _piu_vicino("forno", Vector2(152.5, 3))
				while not f.soffia:
					await physics_frame
				while f.soffia:
					await physics_frame
				return await _corri_fino(157.0)],
			["sopra l'officina", func():
				await _cammina_a(157.0)
				await _dritto_su(5.7)
				await _cammina_a(158.9)
				await _su_a(163.5, 8.0)
				return await _corri_fino(179.0)],
			["il nastro contrario", func():
				var ok := true
				for x in [184.4, 189.6]:
					ok = await _sotto_pressa(x, x + 2.6) and ok
				return await _corri_fino(204.0) and ok],
			["il primo magnete", func():
				await _aggancia(210.0)
				return await _lascia_a(217.5, "destra")],
			["il magnete che va e viene", func():
				await _corri_fino(226.0)
				await _aggancia(227.4)
				return await _lascia_a(242.8, "")],
			["il secondo", func():
				await _aggancia(246.0)
				return await _lascia_a(262.6, "destra")],
			["i pilastri", func():
				await _corri_fino(281.0)
				return await _corri_fino(288.4)],
			["il magnete a tempo", func():
				await _aggancia(288.5)
				return await _lascia_a(288.0, "destra")],
			["giù nello scafo", func(): return await _corri_fino(364.0)],
			["le catene che cedono", func():
				await _cammina_a(365.3)
				for q in [[370.2, 6.4], [376.6, 6.4], [383.2, 6.0]]:
					await _su_a(q[0], q[1])
				return P().x > 382.0],
			["sopra la stiva di prua", func():
				await _cammina_a(387.0)
				await _dritto_su(8.2)
				await _su_a(392.0, 10.0)
				return await _corri_fino(424.0)],
			["il montacarichi", func():
				await _corri_fino(427.4)
				var a: Node = _piu_vicino("appesa", Vector2(430, 6.8))
				while a.global_position.y < -7.0 * U or a._attesa <= 0.0:
					await physics_frame
				await _su_a(430.0, 6.8)
				while P().y < 13.6:
					await physics_frame
				return await _corri_fino(437.0)],
			["il magnete della gru", func():
				var ok: bool = await _sotto_pressa(442.0, 446.0)
				await _aggancia(448.0)
				while P().y < 23.6:
					await physics_frame
				Input.action_release("rotola")
				await _attendi(1)
				await _balza("destra", 80)
				await _attendi(4)
				return ok and nives.is_on_floor() and P().y > 22.8],
			["il braccio", func():
				await _corri_fino(470.2)
				var a: Node = _piu_vicino("appesa", Vector2(475, 23))
				Input.action_press("destra")
				while a.global_position.x > 475.4 * U or a._attesa <= 0.0:
					_verso(470.4 - P().x if absf(470.4 - P().x) > 0.2 else 0.0)
					await physics_frame
				await _corri_fino(474.5)
				await _attendi(20)
				while a.global_position.x < 481.2 * U:
					_verso(a.global_position.x / U - P().x if absf(a.global_position.x / U - P().x) > 0.5 else 0.0)
					await physics_frame
				return await _corri_fino(496.0)],
			["la discesa nel bacino", func(): return await _corri_fino(536.0)]]:
		var ok: bool = await tratto[1].call()
		_verifica("percorso: " + tratto[0], ok and Partita.vite == vite and P().y > -4.0, [P(), Partita.vite, Partita.energia])
		if not ok or Partita.vite < vite:
			break
	_verifica("percorso: nessuna ferita dalle macchine", Partita.energia == 50.0, Partita.energia)


## Aspetta davanti alla pressa in x che sia appena risalita, poi corre oltre.
func _sotto_pressa(x: float, oltre: float) -> bool:
	var p: Node = _piu_vicino("pressa", Vector2(x, P().y))
	for i in 600:
		_verso(x - 2.5 - P().x if absf(x - 2.5 - P().x) > 0.25 else 0.0)
		await physics_frame
		if absf(x - 2.5 - P().x) < 0.6 and p.sicura() and p.manca() > 1.35:
			break
	return await _corri_fino(oltre)


## Attaccata a un magnete: aspetta di arrivare a x, si apre e balza di lato (o si lascia cadere).
func _lascia_a(x: float, lato: String) -> bool:
	for i in 700:
		await physics_frame
		if P().x >= x - 0.1:
			break
	Input.action_release("rotola")
	await _attendi(1)
	if lato != "":
		await _balza(lato, 80)
	for i in 60:
		await physics_frame
		if nives.is_on_floor():
			break
	return nives.is_on_floor()


func _verso(dx: float) -> void:
	Input.action_release("destra")
	Input.action_release("sinistra")
	if dx != 0.0:
		Input.action_press("destra" if dx > 0.0 else "sinistra")


func _cammina_a(x: float) -> void:
	for i in 300:
		var dx := x - P().x
		if absf(dx) < 0.25:
			break
		_verso(dx)
		await physics_frame
	_verso(0.0)
	await _attendi(6)


## Corre a destra fino a x saltando i vuoti e i muri; ritorna false se non ci arriva.
func _corri_fino(x: float) -> bool:
	Input.action_release("sinistra")  # può essere rimasto premuto da un'attesa sul nastro
	Input.action_press("destra")
	var bloccata := 0
	var ultima := P().x
	for i in 2400:
		await physics_frame
		if traccia and i % 10 == 0:
			print("      ", P().snapped(Vector2(0.1, 0.1)), " a terra ", nives.is_on_floor())
		if P().x >= x:
			Input.action_release("destra")
			await _attendi(6)
			return true
		if nives.is_on_floor() and (_bordo_davanti() or _muro_davanti() or bloccata > 20):
			await _salto_lungo()
			bloccata = 0
		if absf(P().x - ultima) < 0.01:
			bloccata += 1
		else:
			bloccata = 0
		ultima = P().x
	Input.action_release("destra")
	return false


func _salto_lungo() -> void:
	Input.action_press("salto")
	for i in 22:
		await physics_frame
	Input.action_release("salto")
	# il secondo salto (balzo) se sotto c'è ancora il vuoto o davanti un muro
	for i in 30:
		await physics_frame
		if nives.is_on_floor():
			return
		if nives.velocity.y > (-5.5 if _muro_davanti() else -2.0) * U:
			break
	if not nives.is_on_floor() and (_vuoto_sotto() or _muro_davanti()):
		Input.action_press("su")
		Input.action_press("salto")
		await _attendi(3)
		Input.action_release("salto")
		Input.action_release("su")


func _bordo_davanti() -> bool:
	var spazio := nives.get_world_2d().direct_space_state
	var davanti := nives.global_position + Vector2(0.55 * U, -4)
	var q := PhysicsRayQueryParameters2D.create(davanti, davanti + Vector2(0, 40), 1)
	return spazio.intersect_ray(q).is_empty()


func _muro_davanti() -> bool:
	var spazio := nives.get_world_2d().direct_space_state
	for y in [-20.0, 6.0 if not nives.is_on_floor() else -20.0]:
		var da := nives.global_position + Vector2(0, y)
		var r := spazio.intersect_ray(PhysicsRayQueryParameters2D.create(da, da + Vector2(1.1 * U, 0), 1))
		if not r.is_empty() and absf(r["normal"].x) > 0.8:
			return true
	return false


func _vuoto_sotto() -> bool:
	var spazio := nives.get_world_2d().direct_space_state
	var da := nives.global_position
	var q := PhysicsRayQueryParameters2D.create(da, da + Vector2(0, 4.0 * U), 1)
	return spazio.intersect_ray(q).is_empty()


# --- Utilità ---

func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _piu_vicino(gruppo: String, p: Vector2, specie := "") -> Node:
	var meglio: Node = null
	var d := INF
	for n in root.get_tree().get_nodes_in_group(gruppo):
		if specie != "" and n.get("specie") != specie:
			continue
		var dd: float = n.global_position.distance_to(Vector2(p.x * U, -p.y * U))
		if dd < d:
			d = dd
			meglio = n
	return meglio


func _metti(p: Vector2) -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)
	await _attendi(2)
	if nives.raccolta and nives.puo_alzarsi():
		nives._alzati()
	Partita.nuova_partita()
	nives.global_position = Vector2(p.x * U, -p.y * U)
	nives.velocity = Vector2.ZERO
	nives.velocita_rotola = 0.0
	nives.punto_ripartenza = nives.global_position
	await _attendi(6)


func _tieni(azioni: Array, frame: int) -> void:
	for a in azioni:
		Input.action_press(a)
	await _attendi(frame)
	for a in azioni:
		Input.action_release(a)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
