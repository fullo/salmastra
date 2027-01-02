extends SceneTree
## Prove del livello 3 del bioma D («La Cattedrale del Vento»): correnti, vele, lenti, Libellula, Rotolacampo,
## segreti e percorso intero dall'inizio all'arena con le sole armi di partenza.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_d_livello3.gd [-- meccaniche|percorso|segreti]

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
	await _attendi(5)
	nives = liv.nives
	var arg := OS.get_cmdline_user_args()
	traccia = "traccia" in arg
	var tutte := not ["meccaniche", "percorso", "segreti"].any(func(q): return q in arg)
	if tutte or "meccaniche" in arg:
		_verifica("sei segreti con nomi diversi", _nomi_segreti() == 6 and Partita.segreti_totali == 9, [_nomi_segreti(), Partita.segreti_totali])
		await _prove_correnti()
		await _prove_vele()
		await _prove_lenti()
		await _prove_creature()
		await _prove_vento()
	if tutte or "percorso" in arg:
		await _prove_percorso()
	if tutte or "segreti" in arg:
		await _prove_segreti()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _nomi_segreti() -> int:
	var nomi := {}
	for s in liv.get_children():
		if s.is_in_group("segreto"):
			nomi[s.id] = true
	return nomi.size()


# --- Correnti ---

func _prove_correnti() -> void:
	await _metti(Vector2(18.5, 0.1))
	await _attendi(120)
	_verifica("la corrente porta in alto e tiene sospesa", P().y > 6.5 and P().y < 9.0 and absf(nives.velocity.y) < 2.0 * U, [P(), nives.velocity.y / U])
	Input.action_press("salto")
	await _attendi(14)
	Input.action_release("salto")
	_verifica("dalla cima si salta ancora", P().y > 9.0, P())
	await _metti(Vector2(18.5, 7.0))
	Input.action_press("rotola")
	await _attendi(70)
	_verifica("a sfera si cade attraverso la corrente", P().y < 0.3, P())
	Input.action_release("rotola")
	await _metti(Vector2(114, 0.1))
	var c: Node = _piu_vicino("corrente", Vector2(114, 0))
	var alta := false
	var bassa := false
	for i in 320:
		await physics_frame
		alta = alta or P().y > 6.0
		bassa = bassa or (alta and not c.viva and nives.is_on_floor())
	_verifica("le correnti a tempo salgono e poi tacciono", alta and bassa, [alta, bassa])


# --- Vele ---

func _prove_vele() -> void:
	var prima: Node = _piu_vicino("corrente", Vector2(202.5, -1))
	var seconda: Node = _piu_vicino("corrente", Vector2(215.5, -1))
	_verifica("all'inizio soffia la prima bocca", prima.viva and not seconda.viva, [prima.viva, seconda.viva])
	await _metti(Vector2(206, -0.9))
	nives.verso = 1
	await _tieni(["sparo"], 60)
	await _attendi(70)
	_verifica("una raffica di colpi gira la vela una volta sola", seconda.viva and not prima.viva, [prima.viva, seconda.viva])
	await _tieni(["sparo"], 6)
	await _attendi(70)
	_verifica("un altro colpo la riporta indietro", prima.viva and not seconda.viva, [prima.viva, seconda.viva])


# --- Lenti ---

func _prove_lenti() -> void:
	await _metti(Vector2(311, 8.1))
	Partita.energia = 50.0
	var e := 50.0
	for i in 330:
		await physics_frame
		e = minf(e, Partita.energia)
	_verifica("il raggio scotta chi resta allo scoperto", e < 50.0, e)
	await _metti(Vector2(315.7, 8.1))
	e = 50.0
	for i in 330:
		await physics_frame
		e = minf(e, Partita.energia)
	_verifica("sotto la lastra no", e == 50.0, e)
	await _metti(Vector2(340.5, 8.1))
	await _tieni(["su", "sparo"], 12)
	await _attendi(70)
	_verifica("la lente colpita spacca la parete di vetro", not _solido(Vector2(347.6, 9.0)), "")
	await _metti(Vector2(364.5, 8.1))
	await _tieni(["su", "sparo"], 12)
	await _attendi(70)
	_verifica("e il pavimento incrinato", not _solido(Vector2(357.5, 7.6)), "")


func _solido(p: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = Vector2(p.x, -p.y) * U
	q.collision_mask = 1
	return not liv.get_world_2d().direct_space_state.intersect_point(q).is_empty()


# --- Creature ---

func _prove_creature() -> void:
	await _metti(Vector2(25, 6.1))
	var l: Node = _piu_vicino("creatura", Vector2(30, 10.5), "libellula")
	var visti := {}
	var e := 50.0
	for i in 260:
		await physics_frame
		if is_instance_valid(l):
			visti[l.stato()] = true
		e = minf(e, Partita.energia)
	_verifica("la Libellula sale e scende in picchiata", visti.has("sale") and visti.has("picchiata"), visti.keys())
	_verifica("chi resta fermo viene colpito", e < 50.0, e)
	if is_instance_valid(l):
		l.colpisci(10)
		await _attendi(60)
	_verifica("abbattuta sparisce", not is_instance_valid(l), "")
	await _metti(Vector2(60, 6.1))
	var r: Node = _piu_vicino("creatura", Vector2(66, 6), "rotolacampo")
	var gonfio := false
	for i in 200:
		await physics_frame
		if is_instance_valid(r) and r.stato() == "gonfia":
			gonfio = true
			break
	_verifica("il Rotolacampo arriva e drizza le spine", gonfio, gonfio)
	await _attendi(50)
	_verifica("poi scoppia in schegge", root.get_tree().get_nodes_in_group("proiettile_nemico").size() >= 3, root.get_tree().get_nodes_in_group("proiettile_nemico").size())


# --- Vetro, sabbia e raffiche (parti comuni del deserto) ---

func _prove_vento() -> void:
	_via_creature()
	var strada := []
	for x in [14.0, -10.0]:  # vetro, sabbia
		await _metti(Vector2(x - 3.0, 0.1))
		Input.action_press("destra")
		await _attendi(50)
		Input.action_release("destra")
		var da := P().x
		await _attendi(60)
		strada.append(P().x - da)
	_verifica("sul vetro si scivola, sulla sabbia ci si ferma", strada[0] > 1.5 and strada[1] < 1.0, strada)
	var spinte := []
	for q in [Vector2(84, 1.1), Vector2(95, 1.1), Vector2(87.5, 1.1), Vector2(59, 6.1)]:
		await _metti(q)
		var spinta := 0.0
		for i in int(liv.raffiche.ciclo() * 60.0) + 10:
			await physics_frame
			spinta = maxf(spinta, absf(nives.vento))
			nives.global_position.x = q.x * U
		spinte.append(spinta / U)
	_verifica("la raffica: forte sul vetro, debole sulla sabbia, niente dietro l'onda e fuori zona", spinte[0] > 10.0 and spinte[1] > 0.0 and spinte[1] < 4.0 and spinte[2] == 0.0 and spinte[3] == 0.0, spinte)
	for c in root.get_tree().get_nodes_in_group("corrente"):
		if not c.comandata and liv.raffiche.zona_in(c.global_position.x) >= 0:
			_verifica("nessuna corrente dentro una zona di raffiche", false, c.global_position / U)


# --- Segreti ---

func _prove_segreti() -> void:
	_via_creature()
	var ids := {}
	for s in liv.get_children():
		if s.is_in_group("segreto"):
			ids[s.id] = s
	for q in [["d3_cornicione", Vector2(42, 2.1), Vector2(38.5, 10.8)], ["d3_vela", Vector2(244.8, 5.1), Vector2(241, 13)],
			["d3_guglia", Vector2(409.6, 17.1), Vector2(404.5, 25.4)]]:
		await _metti(q[1])
		if q[0] == "d3_vela":
			await _vela_su(Vector2(249.3, 5.1), 0)
		await _sali(q[1].x, q[2])
		await _cammina_a(ids[q[0]].global_position.x / U)
		_verifica("si raggiunge " + q[0], ids[q[0]].aperto, P())
	# il pozzo: a sfera fino in fondo, poi si risale in piedi
	await _metti(Vector2(148.5, 7.1))
	Input.action_press("destra")
	await _attendi(20)
	Input.action_press("rotola")
	await _attendi(20)
	Input.action_release("destra")
	await _attendi(70)
	_verifica("a sfera si arriva in fondo al pozzo", P().y < 0.0, P())
	Input.action_press("sinistra")
	await _attendi(30)
	Input.action_release("rotola")
	await _attendi(70)
	Input.action_release("sinistra")
	_verifica("in fondo c'è d3_pozzo", ids["d3_pozzo"].aperto, P())
	await _sali(153.0, Vector2(158, 7.0))
	_verifica("e la corrente riporta su", P().y > 6.8 and P().x > 156.0, P())
	# il pavimento bruciato dalla lente
	await _metti(Vector2(364.5, 8.1))
	await _tieni(["su", "sparo"], 12)
	await _attendi(70)
	await _cammina_a(357.5)
	await _attendi(30)
	await _cammina_a(364.0)
	_verifica("sotto il vetro bruciato c'è d3_lente", ids["d3_lente"].aperto, P())
	await _cammina_a(357.5)
	await _tieni(["salto"], 20)
	await _attendi(3)
	await _tieni(["su", "salto"], 12)
	await _tieni(["destra"], 30)
	_verifica("e se ne esce", P().y > 7.8, P())
	# la parete falsa cede ai colpi
	await _metti(Vector2(416.5, 2.1))
	nives.verso = 1
	await _tieni(["sparo"], 40)
	await _attendi(20)
	await _cammina_a(426.0)
	_verifica("dietro la parete falsa c'è d3_parete_falsa", ids["d3_parete_falsa"].aperto, P())


## Gira la vela più vicina a `p`, se serve, così che il suo gruppo stia dalla parte `lato`.
func _vela_su(p: Vector2, lato: int) -> void:
	var v: Node = _piu_vicino("vela", p)
	if v.lato != lato:
		v._silenzio = 1.0
		v.colpisci(1)
	await _attendi(50)


## Si mette nella corrente a x, sale finché può e poi raggiunge `t` (bordo del piano d'arrivo).
func _sali(x: float, t: Vector2) -> bool:
	for prova in 3:
		await _cammina_a(x)
		var fermo := 0
		var bocca: Node = _piu_vicino("corrente", Vector2(x, P().y))
		for i in 420:
			var dx := x - P().x
			_verso(dx if absf(dx) > 0.3 else 0.0)
			await physics_frame
			# si salta dalla cima; se la corrente tace si aspetta sulla bocca che riparta
			fermo = fermo + 1 if bocca.viva and absf(nives.velocity.y) < 1.5 * U and not nives.is_on_floor() else 0
			if fermo > 8:
				break
		Input.action_press("su")
		Input.action_press("salto")
		for i in 130:
			_verso(t.x - P().x if absf(t.x - P().x) > 0.2 else 0.0)
			await physics_frame
			if i == 6:
				Input.action_release("salto")
			if i > 10 and nives.is_on_floor():
				break
		for a in ["su", "salto", "destra", "sinistra"]:
			Input.action_release(a)
		await _attendi(3)
		if absf(P().y - t.y) < 0.4 and nives.is_on_floor():
			return true
		if traccia:
			print("      salita fallita ", P(), " verso ", t)
	return false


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


# --- Percorso intero ---

func _via_creature() -> void:
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.queue_free()


## Una corsa sola dalla partenza all'arena, senza mai spostare Nives a mano. Ogni tratto: correnti
## [x, arrivo, lato della vela o -1] in ordine, poi corsa fino a x.
func _prove_percorso() -> void:
	for n in root.get_tree().get_nodes_in_group("vaso_obbligatorio"):  # il passaggio d'arma ha la sua prova: prova_armi_di_bioma.gd
		n.queue_free()
	_via_creature()
	for l in root.get_tree().get_nodes_in_group("lente"):  # i raggi si provano a parte: qui conta la strada
		if not l.a_colpo:
			l.queue_free()
	await _metti(Vector2(-7, 0.1))
	var vite: int = Partita.vite
	for tratto in [
			["le prime correnti", [[18.5, Vector2(23.5, 6), -1]], 32.0],
			["la prima traversata", [[42.0, Vector2(49.5, 6), -1]], 107.0],
			["le correnti che respirano", [[114.0, Vector2(123.5, 2), -1], [123.5, Vector2(130.5, 7), -1]], 146.0],
			["il pozzo d'aria", [], 160.0],
			["la discesa di vetro, di corsa", [], 185.2],
			["il salto in fondo", [], 206.0],
			["la vela che insegna", [[215.5, Vector2(219.5, 7), 1]], 238.0],
			["tre bocche e una vela", [[244.8, Vector2(253.2, 5), 0], [253.8, Vector2(261, 9), 1], [262.0, Vector2(269.5, 14), 0]], 300.0],
			["la lente da colpire", [], 340.5],
			["fino alla navata", [], 399.0],
			["la navata", [[409.0, Vector2(417, 10), -1], [414.0, Vector2(409.6, 17), -1], [409.6, Vector2(415, 24), -1]], 438.0],
			["la grande vetrata", [], 497.0]]:
		var ok := true
		if tratto[0] == "il salto in fondo":
			Input.action_press("destra")
			await _salto_lungo()
		elif tratto[0] == "fino alla navata":
			await _attendi(20)
			await _tieni(["su", "sparo"], 12)
			await _attendi(80)
		for s in tratto[1]:
			if s[2] >= 0:
				await _vela_su(nives.global_position / U * Vector2(1, -1), s[2])
			if absf(s[0] - P().x) > 4.0 and _vuoto_verso(s[0]):
				await _salta_a(s[0])
			ok = await _sali(s[0], s[1]) and ok
			if traccia:
				print("    ", s, " -> ", P())
		ok = await _corri_fino(tratto[2]) and ok
		_verifica("percorso: " + tratto[0], ok and Partita.vite == vite and P().y > -3.0, [P(), Partita.vite])
	# la stessa discesa a sfera, fino oltre il baratro
	await _metti(Vector2(160, 7.1))
	vite = Partita.vite
	Input.action_press("destra")
	await _attendi(6)
	Input.action_press("rotola")
	for i in 400:
		await physics_frame
		if P().x > 195.0 or Partita.vite < vite:
			break
	Input.action_release("rotola")
	Input.action_release("destra")
	_verifica("a sfera si vola oltre il baratro", P().x > 194.0 and Partita.vite == vite, [P(), Partita.vite])


func _vuoto_verso(x: float) -> bool:
	var spazio := nives.get_world_2d().direct_space_state
	var da := Vector2((P().x + x) * 0.5 * U, nives.global_position.y - 10.0)
	return spazio.intersect_ray(PhysicsRayQueryParameters2D.create(da, da + Vector2(0, 9.0 * U), 1)).is_empty()


## Corre al bordo e salta fino alla colonna d'aria in x.
func _salta_a(x: float) -> void:
	_verso(x - P().x)
	for i in 120:
		await physics_frame
		if _bordo_davanti():
			break
	Input.action_press("salto")
	var doppio := false
	for i in 120:
		await physics_frame
		_verso(x - P().x if absf(x - P().x) > 0.3 else 0.0)
		if i == 20:
			Input.action_release("salto")
		if i > 22 and not doppio and nives.velocity.y > 0.0 and x - P().x > 2.0:
			doppio = true
			Input.action_press("su")
			Input.action_press("salto")
		if i > 10 and (nives.is_on_floor() or absf(x - P().x) < 0.4):
			break
	for a in ["su", "salto", "destra", "sinistra"]:
		Input.action_release(a)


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
