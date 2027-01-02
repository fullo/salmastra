extends SceneTree
## Prove del livello 3 del bioma B («La Cresta Bianca»): lastre scivolose, vento dei Mantici,
## cornici che cedono, creature nuove, valanga, segreti e percorso intero dall'inizio all'arena.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_b_livello3.gd

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/b_livello3.tscn").instantiate()
	preload("res://tests/senza_velo.gd").togli(liv)  # il vaso grande ha la sua prova, prova_vasi.gd
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	await _prove_segreti()
	await _prove_lastre()
	await _prove_creature()
	await _prove_cornici()
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.process_mode = Node.PROCESS_MODE_DISABLED
	await _prove_valanga()
	await _prove_percorso()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


# --- Segreti ---

func _prove_segreti() -> void:
	var ids := []
	for s in liv.get_children():
		if s.is_in_group("segreto") and not s.is_in_group("solo_ripartenza"):
			ids.append(s.id)
	_verifica("almeno cinque segreti", ids.size() >= 5, ids)
	_verifica("i segreti hanno nomi diversi", ids.size() == _unici(ids).size(), ids)
	_verifica("Partita conta i segreti del livello", Partita.segreti_totali == ids.size() + 3, Partita.segreti_totali)
	# un segreto dà il potenziamento di un'arma posseduta (nessun pezzo mancante)
	await _metti(Vector2(59, 10.6))
	var liv_rosa: int = Partita.livelli_armi["rosa"]
	nives.global_position = Vector2(62.2 * U, -13.4 * U)
	await _attendi(60)
	var s: Node = _piu_vicino("segreto", Vector2(62.2, 13.2))
	_verifica("lo scrigno del cumulo si apre", s.aperto, s.aperto)
	for p in liv.get_children():
		if p.get_script() == load("res://scripts/premio.gd"):
			if p.global_position.distance_to(nives.global_position) < 3.0 * U:
				nives.global_position = p.global_position
	await _attendi(40)
	_verifica("il segreto potenzia la Rosa", Partita.livelli_armi["rosa"] > liv_rosa, Partita.livelli_armi)


func _unici(a: Array) -> Array:
	var u := []
	for x in a:
		if not x in u:
			u.append(x)
	return u


# --- Lastre e vento ---

func _prove_lastre() -> void:
	# in pendenza sulla lastra, ferma, Nives scivola in discesa
	await _metti(Vector2(318, 4.0))
	await _attendi(30)
	var x0 := P().x
	await _attendi(60)
	_verifica("sulla lastra in pendenza si scivola giù", P().x > x0 + 1.0 and liv.su_lastra, [x0, P().x])
	# frenata: sulla lastra piana si scivola più a lungo che sulla roccia
	var frenata := []
	for p in [Vector2(242, 0.1), Vector2(-8, 0.1)]:
		await _metti(p)
		await _tieni(["destra"], 40)
		var xa := P().x
		await _attendi(60)
		frenata.append(P().x - xa)
	_verifica("sulla lastra si frena peggio", frenata[0] > frenata[1] + 0.8, frenata)
	# Mantice: quando soffia spinge Nives via
	var m: Node = _piu_vicino("creatura", Vector2(94, 6), "mantice")
	await _metti(Vector2(89.5, 6.1))
	m.set("_attesa", 0.0)
	m._anima("gonfia")
	for i in 120:
		await physics_frame
		if m.soffiando:
			break
	_verifica("il Mantice gonfia il sacco e soffia", m.soffiando, m.get("_stato"))
	await _attendi(4)
	_verifica("il soffio spinge Nives", nives.vento < -10.0 * U, nives.vento)
	var xs := P().x
	await _attendi(40)
	_verifica("sulla lastra il soffio la porta indietro", P().x < xs - 0.8, [xs, P().x])


# --- Creature ---

func _prove_creature() -> void:
	# Slittone sul pendio scivola e para i colpi
	await _metti(Vector2(-7, 0.1))
	var s: Node = _piu_vicino("creatura", Vector2(58, 7), "slittone")
	s.global_position = Vector2(55 * U, -6.6 * U)
	await _metti(Vector2(42, 1.1))
	for i in 60:
		await physics_frame
		if s.scivola():
			break
	_verifica("lo Slittone scivola giù dal pendio", s.scivola(), s.get("_stato"))
	var v0: int = s.vita
	s.colpisci(1)
	_verifica("mentre scivola il guscio para i colpi", s.vita == v0, s.vita)
	# raccolta a sfera Nives lo travolge
	Input.action_press("rotola")
	for i in 120:
		await physics_frame
		if not s.attivo:
			break
	Input.action_release("rotola")
	_verifica("raccolta a sfera Nives travolge lo Slittone", not s.attivo, s.attivo)
	# Pendente: si stacca quando Nives passa sotto, e cade
	var p: Node = _piu_vicino("creatura", Vector2(76, 10.5), "pendente")
	var y0: float = p.global_position.y
	await _metti(Vector2(70, 6.1))
	await _tieni(["destra"], 50)
	await _attendi(40)
	_verifica("il Pendente si stacca e cade", p.global_position.y > y0 + 2.0 * U, [y0, p.global_position.y])


# --- Cornici ---

func _prove_cornici() -> void:
	var c: Node = _piu_vicino("cornice", Vector2(128.5, 0))
	await _metti(Vector2(128.5, 0.2))
	nives.punto_ripartenza = Vector2(113 * U, -0.1 * U)
	await _attendi(4)
	_verifica("Nives sta sulla cornice", nives.is_on_floor(), P())
	await _attendi(20)
	_verifica("la cornice si incrina", c.passo() > 0, c.passo())
	var vite: int = Partita.vite
	await _attendi(90)
	_verifica("la cornice si stacca e Nives cade", not c.intatta(), c.intatta())
	_verifica("cadere nel crepaccio costa una vita", Partita.vite == vite - 1, [vite, Partita.vite])
	await _attendi(240)
	_verifica("la cornice si riforma", c.intatta(), c.intatta())


# --- Valanga ---

func _prove_valanga() -> void:
	var v: Node2D = liv.valanga
	# di corsa la valanga raggiunge Nives
	await _metti(Vector2(356, 0.6))
	var vite: int = Partita.vite
	Input.action_press("destra")
	for i in 900:
		await physics_frame
		if Partita.vite < vite or P().x > 470:
			break
	Input.action_release("destra")
	_verifica("di corsa la valanga raggiunge Nives", Partita.vite < vite, [P(), Partita.vite])
	await _attendi(10)
	_verifica("dopo la vita persa la valanga torna in cima", not v.attiva and not v.finita, [v.attiva, v.finita])
	# raccolta a sfera si scappa
	await _metti(Vector2(356, 0.6))
	vite = Partita.vite
	Input.action_press("destra")
	await _attendi(10)
	Input.action_press("rotola")
	var salto := false
	for i in 900:
		await physics_frame
		if not salto and P().x > 421.5:
			salto = true
			Input.action_press("salto")
			await _attendi(4)
			Input.action_release("salto")
		if Partita.vite < vite or P().x > 478:
			break
	Input.action_release("rotola")
	Input.action_release("destra")
	for i in 900:
		await physics_frame
		if v.finita:
			break
	_verifica("a sfera si sfugge alla valanga", Partita.vite == vite and P().x > 474, [P(), Partita.vite])
	_verifica("la valanga si schianta contro lo sperone", v.finita, [v.finita, v.attiva, v.x / U])


# --- Percorso intero ---

## Tratti del percorso: [da x, a x, rotolando]. Il robot corre a destra e salta ai bordi e ai muri.
func _prove_percorso() -> void:
	liv.valanga.azzera()
	await _metti(Vector2(-7, 0.1))
	var tappe := [122.0, 148.0, 170.0, 218.0, 245.0, 272.0, 300.0, 333.0, 352.0]
	var vite: int = Partita.vite
	var ok := true
	for t in tappe:
		traccia = false
		var arrivato: bool = await _corri_fino(t)
		print("   tappa %.0f -> %s  vite %d" % [t, str(P().snapped(Vector2(0.1, 0.1))), Partita.vite])
		if not arrivato or Partita.vite < vite:
			ok = false
			break
	_verifica("dall'inizio alla valanga senza perdere vite", ok, P())
	# dopo la valanga (provata a parte): dallo sperone all'ultima sella
	await _metti(Vector2(478, -24.9))
	vite = Partita.vite
	ok = await _corri_fino(546.0)
	_verifica("dallo sperone all'ultima sella senza perdere vite", ok and Partita.vite == vite and P().y > -34.5, P())
	await _prove_salita_lastre()


func _prove_salita_lastre() -> void:
	await _metti(Vector2(281, 4.3))
	var ok: bool = await _corri_fino(300.0)
	_verifica("si salgono le lastre a gradini", ok and P().y > 8.5, P())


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
		if nives.velocity.y > -2.0 * U:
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
	var da := nives.global_position + Vector2(0, -20)
	var q := PhysicsRayQueryParameters2D.create(da, da + Vector2(1.1 * U, 0), 1)
	var r := spazio.intersect_ray(q)
	return not r.is_empty() and absf(r["normal"].x) > 0.8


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
	while root.get_node("Partita").stato == 5:  # CADUTA: Nives si accascia, poi riparte dalla lanterna
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
