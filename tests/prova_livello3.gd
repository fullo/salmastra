extends SceneTree
## Prove del livello 3: i passaggi obbligati si superano, la bufera spinge e copre la vista,
## i ripari fermano il vento, i fanali si accendono, le creature nuove si comportano come previsto.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_livello3.gd

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/livello3.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	await _prove_bufera()
	await _prove_creature()
	# le creature restano ferme durante le prove del percorso
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.process_mode = Node.PROCESS_MODE_DISABLED
	await _prove_percorso()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


# --- Bufera, ripari, velo, fanali ---

func _prove_bufera() -> void:
	var b: Node = liv.bufera
	await _metti(Vector2(-7, 0.1))
	_verifica("all'inizio c'è calma", b.intensita < 0.1 and absf(nives.vento) < 1.0, b.intensita)
	# si salta avanti fino all'avviso: il vento cambia verso e arriva la bufera
	b.set("_t", b.CALMA - 0.1)
	var verso_prima: float = b.verso
	await _attendi(60)
	_verifica("dopo la calma arriva l'avviso e il vento cambia verso", b.verso == -verso_prima, b.verso)
	await _attendi(240)
	_verifica("in piena bufera l'intensità è al massimo", b.in_tempesta(), b.intensita)
	_verifica("il vento spinge Nives", absf(nives.vento) > 8.0 * U, nives.vento)
	_verifica("il velo di sabbia copre la vista", b.velo() > 0.5, b.velo())
	# in piedi contro vento si avanza a fatica; raccolta a sfera si avanza
	b.verso = -1.0
	await _attendi(10)
	var x0 := P().x
	await _tieni(["destra"], 90)
	var in_piedi := P().x - x0
	await _metti_in_bufera(Vector2(-7, 0.1), -1.0)
	x0 = P().x
	await _tieni(["destra", "rotola"], 90)
	var raccolta := P().x - x0
	_verifica("contro vento la sfera avanza più che in piedi", raccolta > in_piedi + 1.0, [in_piedi, raccolta])
	# nella stiva della nave A il vento non soffia
	await _metti_in_bufera(Vector2(170, -1.9), 1.0)
	_verifica("nella stiva il vento non soffia", nives.vento == 0.0, nives.vento)
	await _metti_in_bufera(Vector2(150, -1.9), 1.0)
	_verifica("fuori dalla stiva il vento soffia", absf(nives.vento) > 8.0 * U, nives.vento)
	# fanale: si accende sparandoci e diventa una luce
	var f: Node = _piu_vicino("fanale", Vector2(15, 6))
	await _metti(Vector2(f.global_position.x / U, 0.1))
	_verifica("il primo fanale è spento", not f.acceso and not f.is_in_group("luce"), f.acceso)
	var p0: int = Partita.punteggio
	await _mira_e_spara("su", 60, Vector2(f.global_position.x / U, 0.1))
	_verifica("sparandogli il fanale si accende", f.acceso and f.is_in_group("luce"), f.acceso)
	_verifica("accendere un fanale dà punti", Partita.punteggio >= p0 + 500, Partita.punteggio)
	b.set("_t", 0.0)
	b.intensita = 0.0


# --- Creature nuove ---

func _prove_creature() -> void:
	var b: Node = liv.bufera
	# Velaio: con la calma cammina, con la bufera apre la vela e corre col vento
	await _metti(Vector2(-7, 0.1))
	var v: Node = _piu_vicino("creatura", Vector2(26, 0), "velaio")
	nives._invulnerabile = 999.0
	nives.global_position = Vector2(20 * U, 0)
	await _attendi(30)
	_verifica("con la calma il Velaio cammina", v._stato == "camminata", v._stato)
	b.set("_t", b.CALMA + b.AVVISO + 0.5)
	b.verso = 1.0
	b.intensita = 1.0
	b.set("_avvisato", true)
	var vx: float = v.global_position.x
	await _attendi(40)
	_verifica("con la bufera il Velaio apre la vela", v._stato == "vela", v._stato)
	_verifica("e corre nel verso del vento", v.global_position.x > vx + 1.0 * U, (v.global_position.x - vx) / U)
	b.set("_t", 0.0)
	b.intensita = 0.0
	# Razza: vicina a Nives scende in picchiata
	var r: Node = _piu_vicino("creatura", Vector2(34, 4), "razza")
	nives.global_position = r.global_position + Vector2(-3.0 * U, 2.5 * U)
	r.set("_ricarica", 0.0)
	var visto := false
	for i in 120:
		await physics_frame
		if r._stato == "picchiata":
			visto = true
			break
	_verifica("la Razza scende in picchiata su Nives", visto, r._stato)
	# Medusa: va alla deriva col vento; colpita scoppia e ferisce le creature vicine
	var m: Node = _piu_vicino("creatura", Vector2(90, 2), "medusa")
	nives.global_position = Vector2(86 * U, 2 * U)
	b.set("_t", b.CALMA + b.AVVISO + 0.5)
	b.verso = -1.0
	b.intensita = 1.0
	var mx: float = m.global_position.x
	await _attendi(90)
	_verifica("la Medusa va alla deriva col vento", m.global_position.x < mx - 0.5 * U, (m.global_position.x - mx) / U)
	b.set("_t", 0.0)
	b.intensita = 0.0
	var vicino: Node = _piu_vicino("creatura", m.global_position / Vector2(U, -U), "velaio")
	vicino.global_position = m.global_position + Vector2(0.5 * U, 0.3 * U)
	var vita0: int = vicino.vita
	m.colpisci(1)
	await _attendi(5)
	_verifica("colpita la Medusa scoppia", not m.attivo, m.attivo)
	_verifica("lo scoppio ferisce la creatura vicina", vicino.vita < vita0 or not vicino.attivo, vicino.vita)
	nives._invulnerabile = 0.0
	await _attendi(30)


# --- Percorso ---

func _prove_percorso() -> void:
	# Zona 1: duna e crepaccio
	await _metti(Vector2(36, 0.1))
	await _tieni(["destra"], 150)
	_verifica("si sale sulla duna", P().x > 52.0, P())
	await _metti(Vector2(96, -1.9))
	Input.action_press("destra")
	await _fino_a(99.6)
	await _salta(20)
	await _attendi(50)
	Input.action_release("destra")
	_verifica("si salta il crepaccio della zona 1", P().x > 106.0 and P().y > -2.5, P())
	# Zona 2, nave A: si sale da poppa, si sfonda il ponte marcio, si esce rotolando
	await _metti(Vector2(152, -1.9))
	await _tieni(["destra"], 130)
	_verifica("si sale sul ponte della nave A", P().y > 2.5, P())
	await _metti(Vector2(178, 3.1))
	await _colpo_a_terra()
	_verifica("il ponte marcio si sfonda e si entra nella stiva", P().y < 0.0, P())
	Input.action_press("rotola"); Input.action_press("destra")
	await _attendi(120)
	Input.action_release("rotola"); Input.action_release("destra")
	_verifica("si esce dalla stiva rotolando nel varco", P().x > 197.0, P())
	# nave B: piattaforme fino al ponte
	await _metti(Vector2(201, -1.9))
	for x in [204.0, 206.2, 208.8, 211.2]:
		await _vai_a(x)
		await _salta(20); await _attendi(40)
	Input.action_press("destra")
	await _salta(20); await _attendi(40)
	Input.action_release("destra")
	_verifica("con le piattaforme si sale sul ponte della nave B", P().y > 7.5 and P().x > 214.0, P())
	# la coffa con la vita
	await _metti(Vector2(229.5, 8.1))
	await _salto_doppio("", 20)
	await _attendi(30)
	_verifica("dal ponte si sale alla prima piattaforma della coffa", P().y > 11.5, P())
	await _metti(Vector2(231.5, 12.1))
	await _salto_doppio("", 20)
	await _attendi(20)
	_verifica("e alla seconda, dove c'è la vita", P().y > 15.0, P())
	# stiva della nave B: ponte marcio, poi fuori dal varco
	await _metti(Vector2(241.5, 8.1))
	await _colpo_a_terra()
	await _attendi(40)
	_verifica("il ponte marcio della nave B porta nella stiva", P().y < 0.0, P())
	Input.action_press("rotola"); Input.action_press("destra")
	await _attendi(150)
	Input.action_release("rotola"); Input.action_release("destra")
	_verifica("si esce dalla stiva della nave B rotolando", P().x > 258.5, P())
	# scafo sepolto: sopra si passa col doppio salto, la parete falsa si apre con la Torcia
	await _metti(Vector2(296, -1.9))
	Input.action_press("destra")
	await _fino_a(297.5)
	await _salto_doppio("", 20)
	await _attendi(40)
	Input.action_release("destra")
	_verifica("si sale sullo scafo sepolto", P().y > 1.0, P())
	await _prove_segreti()
	# Zona 3: tutte le isole del ponte di catene, nella calma e in piena bufera
	var esito: Array = await _attraversa_ponte(false)
	_verifica("si attraversa il ponte di catene isola per isola", esito[0], esito[1])
	esito = await _attraversa_ponte(true, 1.0)
	_verifica("in piena bufera col vento alle spalle il ponte si attraversa senza cadere", esito[0], esito[1])
	esito = await _attraversa_ponte(true, -1.0)
	_verifica("in piena bufera col vento contro il ponte si attraversa senza cadere", esito[0], esito[1])
	_verifica("sul ponte ci sono lanterne prima e a metà", _lanterna_vicina(325.0) and _lanterna_vicina(365.0) and _lanterna_vicina(400.0), [_lanterna_vicina(325.0), _lanterna_vicina(365.0)])
	# Zona 4: sartiame, ponte di coperta, cassero
	await _metti(Vector2(497, -1.9))
	for x in [499.5, 502.3, 505.8]:
		await _vai_a(x)
		await _salta(20); await _attendi(40)
	Input.action_press("destra")
	await _salta(20); await _attendi(40)
	Input.action_release("destra")
	_verifica("dal sartiame si sale sul ponte di coperta", P().y > 5.5 and P().x > 510.0, P())
	await _metti(Vector2(528, 6.1))
	for x in [531.5, 534.3, 537.3]:
		await _vai_a(x)
		await _salta(20); await _attendi(40)
	Input.action_press("destra")
	await _salta(20)
	await _attendi(40)
	Input.action_release("destra")
	_verifica("dal ponte di coperta si sale al cassero", P().y > 13.5 and P().x > 540.0, P())
	# l'arena: entrando la Manta compare e il cancello si chiude
	await _metti(Vector2(560, 14.1))
	await _vai_a(569.0)
	await _attendi(10)
	_verifica("sul cassero compare la Manta", liv.boss != null and liv.combattimento, liv.boss)


func _prove_segreti() -> void:
	var segreti := root.get_tree().get_nodes_in_group("segreto")
	_verifica("nel livello ci sono almeno cinque segreti", segreti.size() >= 5, segreti.size())
	var nomi := {}
	for sg in segreti:
		nomi[sg.id] = sg
	# 1. la duna cava: solo rotolando
	await _metti(Vector2(117, -1.9))
	await _tieni(["destra"], 50)
	_verifica("in piedi non si entra nella duna cava", not nomi["l3_duna_cava"].aperto, P())
	await _metti(Vector2(117, -1.9))
	await _tieni(["destra", "rotola"], 70)
	_verifica("rotolando si trova il segreto della duna cava", nomi["l3_duna_cava"].aperto, P())
	_verifica("il segreto si conta (e dà un pezzo della Torcia o un premio)", Partita.segreti_trovati == 1, [Partita.segreti_trovati, Partita.pezzi])
	Input.action_press("rotola"); Input.action_press("sinistra")
	await _attendi(60)
	Input.action_release("rotola"); Input.action_release("sinistra")
	await _attendi(10)
	_verifica("dalla duna cava si esce rotolando", P().x < 121.0, P())
	# 2. la coffa: arrivandoci (provato nel percorso) si prende
	await _metti(Vector2(231.5, 12.1))
	await _salto_doppio("", 20)
	await _attendi(20)
	Input.action_press("destra")
	await _attendi(14)
	Input.action_release("destra")
	await _attendi(20)
	_verifica("in cima alla coffa c'è il segreto", nomi["l3_coffa"].aperto, P())
	# 3. la buca nella sabbia incrinata: colpo a terra
	await _metti(Vector2(268.5, -1.9))
	await _colpo_a_terra()
	await _attendi(20)
	_verifica("col colpo a terra si apre la buca del segreto", nomi["l3_buca"].aperto, P())
	await _attendi(30)
	Input.action_press("destra")
	await _salto_doppio("", 20)
	await _attendi(30)
	Input.action_release("destra")
	_verifica("dalla buca si risale", P().y > -2.2, P())
	# 4. la murata incrinata: una mina
	await _metti(Vector2(298.5, -1.9))
	Input.action_press("giu"); Input.action_press("sparo")
	await _attendi(4)
	Input.action_release("sparo"); Input.action_release("giu")
	await _vai_a(295.5)
	await _attendi(150)
	await _vai_a(303.0)
	await _attendi(10)
	_verifica("una mina apre la murata dello scafo sepolto", nomi["l3_scafo_sepolto"].aperto, P())
	# 5. la cabina dell'ammiraglia: solo rotolando
	await _metti(Vector2(506, -1.9))
	await _tieni(["destra", "rotola"], 70)
	_verifica("rotolando nel varco della fiancata si trova la cabina", nomi["l3_cabina"].aperto, P())
	Input.action_press("rotola"); Input.action_press("sinistra")
	await _attendi(70)
	Input.action_release("rotola"); Input.action_release("sinistra")
	await _attendi(10)
	_verifica("dalla cabina si esce rotolando", P().x < 510.0, P())


func _bordo_davanti() -> bool:
	var spazio := nives.get_world_2d().direct_space_state
	var davanti := nives.global_position + Vector2(0.9 * U, -4)
	var q := PhysicsRayQueryParameters2D.create(davanti, davanti + Vector2(0, 30), 1)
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
	liv.bufera.set("_t", 0.0)
	liv.bufera.intensita = 0.0
	nives.global_position = Vector2(p.x * U, -p.y * U)
	nives.velocity = Vector2.ZERO
	nives.velocita_rotola = 0.0
	nives.punto_ripartenza = nives.global_position
	await _attendi(6)


func _metti_in_bufera(p: Vector2, verso: float) -> void:
	await _metti(p)
	var b: Node = liv.bufera
	b.set("_t", b.CALMA + b.AVVISO + 0.5)
	b.set("_avvisato", true)
	b.verso = verso
	b.intensita = 1.0
	await _attendi(5)


func _mira_e_spara(dir: String, frame: int, _da: Vector2) -> void:
	Input.action_press("mira_ferma")
	Input.action_press(dir)
	Input.action_press("sparo")
	await _attendi(frame)
	Input.action_release("sparo")
	Input.action_release(dir)
	Input.action_release("mira_ferma")


func _fino_a(x: float) -> void:
	for i in 600:
		if (Input.is_action_pressed("destra") and P().x >= x) or (Input.is_action_pressed("sinistra") and P().x <= x):
			return
		await physics_frame


func _vai_a(x: float) -> void:
	var lato := "destra" if x > P().x else "sinistra"
	Input.action_press(lato)
	await _fino_a(x)
	Input.action_release(lato)
	await _attendi(10)


func _tieni(azioni: Array, frame: int) -> void:
	for a in azioni:
		Input.action_press(a)
	await _attendi(frame)
	for a in azioni:
		Input.action_release(a)


func _salta(frame: int) -> void:
	Input.action_press("salto")
	await _attendi(frame)
	Input.action_release("salto")


func _salto_doppio(lato: String, frame: int) -> void:
	if lato != "":
		Input.action_press(lato)
	Input.action_press("salto")
	await _attendi(frame)
	Input.action_release("salto")
	await _attendi(1)
	Input.action_press("su")
	Input.action_press("salto")
	await _attendi(14)
	Input.action_release("salto")
	Input.action_release("su")
	await _attendi(24)
	if lato != "":
		Input.action_release(lato)


func _colpo_a_terra() -> void:
	Input.action_press("rotola")
	await _attendi(4)
	Input.action_press("salto"); await _attendi(3); Input.action_release("salto")
	await _attendi(12)
	Input.action_press("giu"); await _attendi(2); Input.action_release("giu")
	await _attendi(50)
	Input.action_release("rotola")
	await _attendi(4)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame
	while root.get_node("Partita").stato == 5:  # CADUTA: Nives si accascia, poi riparte dalla lanterna
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1


func _lanterna_vicina(x: float) -> bool:
	for c in liv.get_children():
		if c.get_script() == load("res://scripts/salvataggio.gd") and absf(c.position.x / U - x) < 0.5:
			return true
	return false


func _attraversa_ponte(tempesta: bool, verso := 1.0) -> Array:
	await _metti(Vector2(327, -1.9))
	var b: Node = liv.bufera
	var ok := true
	var arrivi := []
	var vite: int = Partita.vite
	var isole: Array = liv.ISOLE.duplicate()
	isole.insert(4, [372.0, 380.0, -1.0])
	isole.insert(5, [384.0, 392.0, -1.0])
	isole.append([453.0, 460.0, -2.0])
	var tieni := func():
		if tempesta:
			b._t = b.CALMA + b.AVVISO + 5.0
			b.intensita = 1.0
			b.verso = verso
	for isola in isole:
		Input.action_press("destra")
		for i in 400:
			tieni.call()
			await physics_frame
			if _bordo_davanti():
				break
		Input.action_press("salto")
		for i in 18:
			tieni.call()
			await physics_frame
		Input.action_release("salto")
		for i in 90:
			tieni.call()
			await physics_frame
			if nives.is_on_floor() and P().x > isola[0] - 1.0:
				break
		Input.action_release("destra")
		for i in 4:
			tieni.call()
			await physics_frame
		arrivi.append(P().snapped(Vector2(0.1, 0.1)))
		if P().x < isola[0] - 1.0 or P().y < isola[2] - 0.6 or Partita.vite < vite:
			ok = false
			break
	if tempesta:
		b._t = 0.0
		b.intensita = 0.0
	return [ok, arrivi]
