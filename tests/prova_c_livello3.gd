extends SceneTree
## Prove del livello 3 del bioma C («Il Geode»): diapason e piattaforme che risuonano, specchi, Lepisma,
## Campana, segreti e percorso intero dall'inizio all'arena con le sole armi di partenza.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_c_livello3.gd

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
	await _attendi(5)
	nives = liv.nives
	_verifica("sei segreti con nomi diversi", _nomi_segreti() == 6 and Partita.segreti_totali == 9, [_nomi_segreti(), Partita.segreti_totali])
	await _prove_risonanza()
	await _prove_specchi()
	await _prove_creature()
	await _prove_percorso()
	await _prove_segreti()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _nomi_segreti() -> int:
	var nomi := {}
	for s in liv.get_children():
		if s.is_in_group("segreto"):
			nomi[s.id] = true
	return nomi.size()


# --- Risonanza ---

func _prove_risonanza() -> void:
	var p: Node = _piu_vicino("piattaforma_risonante", Vector2(31.5, 0.9))
	_verifica("spenta, la piattaforma non regge", not p.solida(), p._stato)
	await _metti(Vector2(17, 0.1))
	await _tieni(["sparo"], 6)
	await _attendi(20)
	_verifica("un colpo al diapason la rende solida", p.solida(), p._stato)
	nives.global_position = Vector2(31.5 * U, -1.2 * U)
	await _attendi(20)
	_verifica("Nives ci sta sopra", nives.is_on_floor() and P().y > 0.7, P())
	await _attendi(330)
	_verifica("prima di sparire trema", p._stato == 3, p._stato)
	await _attendi(110)
	_verifica("finita la nota sparisce e Nives cade nella buca", not p.solida() and P().y < -2.0, P())
	var vite: int = Partita.vite
	await _corri_fino(43.0)
	_verifica("dalla buca di prova si risale senza perdere vite", P().x >= 43.0 and Partita.vite == vite, P())


# --- Specchi ---

func _prove_specchi() -> void:
	for q in [[Vector2(215, -3.9), Vector2(209.5, 3.2), "due specchi"], [Vector2(245, 0.1), Vector2(262.6, 5.2), "lo specchio nel vuoto"]]:
		await _metti(q[0])
		var d: Node = _piu_vicino("diapason", q[1])
		nives.verso = 1
		await _tieni(["sparo"], 10)
		await _attendi(30)
		_verifica("il raggio arriva al diapason: " + q[2], d.suona_ora(), d._resta)


# --- Creature ---

func _prove_creature() -> void:
	# Lepisma: inarcato rimanda i colpi, in corsa no
	await _metti(Vector2(43, 0.1))
	var l: Node = _piu_vicino("creatura", Vector2(48, 0), "lepisma")
	for i in 240:
		await physics_frame
		if l.riflette():
			break
	_verifica("il Lepisma si inarca quando vede Nives", l.riflette(), l.stato())
	var v: int = l.vita
	l.colpisci(1)
	await _attendi(2)
	_verifica("inarcato rimanda il colpo", l.vita == v and root.get_tree().get_nodes_in_group("proiettile_nemico").size() > 0, l.vita)
	l.urto(5)
	_verifica("un colpo a terra lo rovescia", l.stato() == "rovesciata", l.stato())
	v = l.vita
	l.colpisci(1)
	_verifica("rovesciato prende danno doppio", l.vita == v - 2, [v, l.vita])
	# sulla volta: colpito cade sul dorso
	await _metti(Vector2(108, 3.1))
	l = _piu_vicino("creatura", Vector2(113, 9), "lepisma")
	_verifica("un Lepisma corre sulla volta", l.global_position.y < -8.0 * U, l.global_position.y / U)
	if l.riflette():
		await _attendi(110)
	l._anima("corsa")
	l.colpisci(1)
	await _attendi(60)
	_verifica("colpito, cade sul dorso", l.stato() == "rovesciata" and l.global_position.y > -4.0 * U, [l.stato(), l.global_position.y / U])
	# Campana: il rintocco accende i cristalli e l'onda ferisce
	await _metti(Vector2(311, 4.1))
	var p: Node = _piu_vicino("piattaforma_risonante", Vector2(315.4, 4.2))
	var e: float = Partita.energia
	var accesa := false
	for i in 300:
		await physics_frame
		accesa = accesa or p.solida()
	_verifica("il rintocco della Campana accende i cristalli", accesa, accesa)
	_verifica("l'onda ferisce chi resta fermo", Partita.energia < e or Partita.vite < 3, Partita.energia)
	var c: Node = _piu_vicino("creatura", Vector2(316.5, 11), "campana")
	await _attendi(1)
	c.colpisci(50)
	await _attendi(5)
	_verifica("distrutta, suona un'ultima volta", p.solida() and not c.attivo, p._stato)
	await _attendi(480)
	_verifica("poi la Campana ricresce", c.attivo, c.attivo)


# --- Segreti ---

func _prove_segreti() -> void:
	var ids := {}
	for s in liv.get_children():
		if s.is_in_group("segreto"):
			ids[s.id] = s
	# ogni segreto si raggiunge davvero: [partenza, diapason o Campana da suonare, percorso di piattaforme]
	for q in [
		["c3_mensola", Vector2(86.6, 3.1), Vector2(66, 3), [Vector2(87.2, 6.0), Vector2(91, 8.6)]],
		["c3_ritorno", Vector2(196.5, -3.9), Vector2(198, -4), [Vector2(195, -1.6), Vector2(191.4, 0.6), Vector2(187, 3.0)]],
		["c3_specchio", Vector2(271, 0.1), Vector2(262.6, 5.2), [Vector2(269.2, 2.6), Vector2(266.4, 5.2)]],
		["c3_campanile", Vector2(329.6, 4.7), Vector2.ZERO, [Vector2(329.8, 7.2), Vector2(327.4, 9.8), Vector2(324.6, 12.0)]],
	]:
		await _metti(q[1])
		if q[2] == Vector2.ZERO:
			for p in root.get_tree().get_nodes_in_group("piattaforma_risonante"):
				p.risuona(8.0)
		else:
			_piu_vicino("diapason", q[2]).risuona()
		await _attendi(3)
		for t in q[3]:
			await _sali_su(t)
		await _cammina_a(ids[q[0]].global_position.x / U)
		_verifica("si raggiunge " + q[0], ids[q[0]].aperto, P())
	# la camera sotto il pavimento: colpo a terra sul cristallo incrinato, poi si risale
	await _metti(Vector2(135.7, 3.1))
	await _tieni(["salto"], 14)
	await _tieni(["giu", "rotola"], 4)
	Input.action_press("giu")
	Input.action_press("rotola")
	await _attendi(60)
	Input.action_release("giu")
	Input.action_release("rotola")
	if P().y > 2.0:
		nives.onda_urto(nives.global_position, 2.5 * U)
		await _attendi(40)
	if nives.raccolta:
		nives._alzati()
	await _cammina_a(140.0)
	_verifica("sotto il cristallo incrinato c'è c3_camera", ids["c3_camera"].aperto, P())
	await _cammina_a(135.7)
	Input.action_press("salto")
	await _attendi(22)
	Input.action_release("salto")
	await _attendi(3)
	Input.action_press("su")
	Input.action_press("salto")
	await _attendi(16)
	Input.action_release("salto")
	Input.action_release("su")
	await _tieni(["destra"], 30)
	_verifica("e se ne esce", P().y > 2.8, P())
	# la parete falsa cede ai colpi
	await _metti(Vector2(462, 1.1))
	Partita.arma = "rosa"
	nives.verso = 1
	await _tieni(["sparo"], 40)
	await _attendi(20)
	await _cammina_a(471.0)
	_verifica("dietro la parete falsa c'è c3_parete_falsa", ids["c3_parete_falsa"].aperto, P())


## Salta e atterra sulla piattaforma `t` (centro del piano), col secondo salto se serve.
func _sali_su(t: Vector2) -> void:
	for prova in 3:
		Input.action_press("salto")
		var doppio := false
		for i in 110:
			await physics_frame
			var dx := t.x - P().x
			for a in ["destra", "sinistra"]:
				Input.action_release(a)
			if P().y > t.y - 1.4 or i > 14:
				if absf(dx) > 0.25:
					Input.action_press("destra" if dx > 0.0 else "sinistra")
			if i == 20:
				Input.action_release("salto")
			if not doppio and i > 21 and nives.velocity.y > -1.0 * U and P().y < t.y + 0.5:
				doppio = true
				Input.action_press("su")
				Input.action_press("salto")
			if i > 6 and nives.is_on_floor():
				break
		for a in ["destra", "sinistra", "salto", "su"]:
			Input.action_release(a)
		await _attendi(2)
		if absf(P().y - t.y) < 0.4:
			return


func _cammina_a(x: float) -> void:
	for i in 240:
		var dx := x - P().x
		if absf(dx) < 0.2:
			break
		Input.action_press("destra" if dx > 0.0 else "sinistra")
		Input.action_release("sinistra" if dx > 0.0 else "destra")
		await physics_frame
	Input.action_release("destra")
	Input.action_release("sinistra")
	await _attendi(10)


# --- Percorso intero ---

## Il robot corre a destra, salta ai bordi e fa suonare i diapason passandoci accanto (gli specchi e le
## Campane sono provati a parte: qui si aspetta che i cristalli siano accesi).
func _prove_percorso() -> void:
	for n in root.get_tree().get_nodes_in_group("vaso_obbligatorio"):  # il passaggio d'arma ha la sua prova: prova_armi_di_bioma.gd
		n.queue_free()
	for c in liv.get_children():
		if c.is_in_group("creatura") and c.get("specie") != "campana":
			c.process_mode = Node.PROCESS_MODE_DISABLED
			c.position.y += 4000.0
	# [da x, da y, fino a x, gruppo di cristalli, piattaforme da percorrere]
	for tratto in [[-7.0, 0.1, 64.0, "", []],
			[66.0, 3.1, 90.0, "b", [Vector2(71.5, 3.0), Vector2(77, 3.8), Vector2(82.5, 3.4)]],
			[90.0, 3.1, 140.0, "", []], [193.0, -3.9, 216.0, "", []],
			[218.5, -3.9, 236.0, "d", [Vector2(223, -1.6), Vector2(226.2, 0.8), Vector2(229.5, 3.0)]],
			[245.0, 0.1, 266.0, "e", [Vector2(249.6, 0.4), Vector2(254.6, 0), Vector2(260.4, 0.5)]],
			[266.0, 0.1, 310.0, "", []],
			[311.0, 4.1, 327.0, "campane", [Vector2(315.4, 4.2), Vector2(321, 4.8), Vector2(325.5, 4.6)]],
			[329.5, 4.7, 352.0, "campane", [Vector2(333.6, 5.0), Vector2(339.2, 5.6), Vector2(344.8, 5.0)]],
			[352.0, 4.1, 408.0, "", []],
			[410.0, -1.9, 431.0, "h", [Vector2(415.4, -2.0), Vector2(420.6, -1.0), Vector2(425.6, -0.2), Vector2(430.5, 0.4)]],
			[431.4, 0.5, 448.0, "i", [Vector2(436.6, 0.6), Vector2(441.8, 1.4)]],
			[448.0, 1.1, 497.0, "", []]]:
		await _metti(Vector2(tratto[0], tratto[1]))
		var vite: int = Partita.vite
		for d in root.get_tree().get_nodes_in_group("diapason"):
			if d.gruppo == tratto[3]:
				d.risuona()
		if tratto[3] == "campane":
			for i in 600:  # si aspetta il rintocco, come farebbe chi gioca
				await physics_frame
				if _piu_vicino("piattaforma_risonante", tratto[4][0]).solida():
					break
		await _attendi(4)
		var resta := 0.0
		for t in tratto[4]:
			await _sali_su(t)
		if tratto[3] != "" and tratto[3] != "campane":
			for d in root.get_tree().get_nodes_in_group("diapason"):
				if d.gruppo == tratto[3]:
					resta = d._resta
		var ok: bool = await _corri_fino(tratto[2])
		_verifica("percorso %.0f -> %.0f" % [tratto[0], tratto[2]], ok and Partita.vite == vite and P().y > -5.0, [P(), Partita.vite, "restano %.1f s" % resta])
	# il passaggio basso e lo scivolo d'agata, a sfera, fino oltre il baratro
	await _metti(Vector2(141, 3.1))
	var vite: int = Partita.vite
	Input.action_press("destra")
	await _attendi(6)
	Input.action_press("rotola")
	for i in 600:
		await physics_frame
		if P().x > 192.0 or Partita.vite < vite:
			break
	Input.action_release("rotola")
	Input.action_release("destra")
	_verifica("a sfera si passa sotto e si vola oltre il baratro", P().x > 191.0 and Partita.vite == vite, [P(), Partita.vite])


## Corre a destra fino a x saltando i vuoti e i muri; ritorna false se non ci arriva.
var traccia := false

func _corri_fino(x: float) -> bool:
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
