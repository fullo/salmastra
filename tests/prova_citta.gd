extends SceneTree
## Prove delle parti comuni del bioma E: ruota a sfera, ponte, nemici comuni, Calamita, saracinesca.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_citta.gd

const U := 29.0
var falliti := 0
var liv: Node2D
var nives: CharacterBody2D
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://tests/campo_citta.gd").new()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	nives._invulnerabile = 9999.0

	# --- ruota e ponte ---
	var r = liv.ruota
	var visti := {}
	r.oltre_giro.connect(func(): visti["oltre"] = true)
	r.piena.connect(func(): visti["piena"] = true)
	await _porta(3, 0)
	_premi(["rotola", "destra"])
	await _attendi(90)
	_verifica("la sfera che entra nella ruota resta al centro e la fa girare", r.dentro and absf(P().x - 8.0) < 0.1 and r.carica > 0.15, [P(), r.carica])
	await _attendi(100)
	_verifica("correndo la carica si riempie e alza il ponte", visti.has("piena") and liv.ponte.position.y < -3.5 * U, [r.carica, liv.ponte.position.y / U])
	_verifica("chi continua a correre fa scattare il segnale oltre", not visti.has("oltre"))
	await _attendi(70)
	_verifica("dopo un secondo in più scatta e la ruota lascia andare Nives", visti.has("oltre") and not r.dentro and P().x > 9.0, [visti, P()])
	_rilascia()
	await _attendi(60 * 5)
	_verifica("ferma, la ruota torna giù piano col ponte", r.carica == 0.0 and liv.ponte.position.y > 0.0, [r.carica, liv.ponte.position.y])
	await _porta(3, 0)
	_premi(["rotola", "destra"])
	await _attendi(70)
	_premi(["salto"])
	await _attendi(8)
	_verifica("dalla ruota si esce saltando", not r.dentro, P())
	_rilascia()
	r.fissa = true
	r.oltre = 0.0
	await _porta(3, 0)
	_premi(["rotola", "destra"])
	await _attendi(200)
	_rilascia()
	await _attendi(200)
	_verifica("una ruota fissa resta in fondo", r.carica == 1.0 and r.bloccata, r.carica)
	await _porta(15, 4.1)
	await _attendi(20)
	_verifica("sul ponte alzato si sta in piedi", nives.is_on_floor() and absf(P().y - 4.0) < 0.1, P())

	# --- nemici ---
	var p = _creatura("piccione")
	visti = {}
	await _porta(27, 0)
	for i in 300:
		visti[p.stato()] = true
		if get_nodes_in_group("proiettile_nemico").size() > 0:
			visti["bullone"] = true
		await physics_frame
	_verifica("il piccione si alza, si ferma sopra Nives e lascia il bullone", visti.has("vola") and visti.has("mira") and visti.has("bullone"), visti.keys())
	var t = _creatura("topo")
	await _porta(t.position.x / U - 2.4, 0)
	visti = {}
	Partita.energia = 50.0
	var vita := 0
	for i in 150:
		visti[t.stato()] = true
		if t.stato() == "gonfia" and vita == 0:
			vita = t.vita
			t.colpisci(1)
			vita -= t.vita
		if t.stato() == "soffia":
			nives._invulnerabile = 0.0
		await physics_frame
	_verifica("il topo corre, si gonfia e soffia", visti.has("gonfia") and visti.has("soffia"), visti.keys())
	_verifica("mentre è gonfio i colpi fanno il doppio", vita == 2, vita)
	_verifica("il vapore ferisce chi gli sta davanti", Partita.energia < 50.0, Partita.energia)
	nives._invulnerabile = 9999.0
	var g = _creatura("gargolla")
	g.colpisci(3)
	_verifica("la gargolla addormentata para tutto", g.vita == g.vita_max, g.vita)
	await _porta(82.5, 4)
	visti = {}
	for i in 420:
		visti[g.stato()] = true
		await physics_frame
	_verifica("la gargolla si sveglia, sputa sabbia e balza", visti.has("sveglia") and visti.has("sputa") and visti.has("salto"), visti.keys())
	g.queue_free()
	var malato = liv._della_citta("topo", Vector2(119, 4))
	await _porta(113, 4)
	malato.vita = 1
	malato.set_physics_process(false)
	var ragno = _creatura("ragno")
	await _attendi(60 * 6)
	_verifica("il ragno scende dal cavo e ripara il topo ferito", malato.vita == malato.vita_max, [malato.vita, ragno.stato()])
	malato.queue_free()

	# --- Calamita ---
	for a in get_nodes_in_group("creatura"):
		a.queue_free()
	await _attendi(3)
	Partita.armi_possedute = ["rosa", "dischi", "calamita"]
	Partita.arma = "calamita"
	Partita.livelli_armi["calamita"] = 3  # al livello I gittata e attrazione non bastano per questa distanza
	await _porta(104.8, 4)
	var volatile = liv._della_citta("piccione", Vector2(112.6, 5))
	volatile.set_physics_process(false)
	var pesante = liv._della_citta("topo", Vector2(113, 4))
	pesante.set_physics_process(false)
	var x0: float = volatile.position.x
	var x1: float = pesante.position.x
	var colpo = load("res://scripts/proiettile_nemico.gd").new()
	colpo.velocita = Vector2(-3.0 * U, 0)
	colpo.position = Vector2(112.4 * U, -6.6 * U)
	liv.add_child(colpo)
	_premi(["sparo"])
	await _attendi(3)
	_rilascia()
	await _attendi(60)
	_verifica("la Calamita attira i nemici leggeri, non i pesanti", volatile.position.x < x0 - 0.8 * U and pesante.position.x == x1, [(volatile.position.x - x0) / U, pesante.position.x - x1])
	_verifica("e spegne i colpi nemici", not is_instance_valid(colpo) or colpo.is_queued_for_deletion(), colpo)
	await _attendi(40)
	_verifica("poi scoppia e ferisce chi ha attirato", not is_instance_valid(volatile) or volatile.vita < volatile.vita_max)
	await _porta(-10.5, 0)
	await _attendi(5)
	nives.verso = -1
	_premi(["sinistra"])
	await _attendi(2)
	_rilascia()
	_premi(["sparo"])
	await _attendi(3)
	_rilascia()
	await _attendi(80)
	_verifica("la Calamita piega la saracinesca", liv.grata.aperta, P())
	_premi(["sinistra"])
	await _attendi(70)
	_rilascia()
	_verifica("oltre la saracinesca si prende lo scrigno, che dà un pezzo a chi non ha l'arma", Partita.segreti_livello.has("campo_grata") and Partita.pezzi.get("calamita", 0) == 1, P())

	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "NO", falliti])
	quit(1 if falliti > 0 else 0)


func _creatura(specie: String):
	for c in get_nodes_in_group("creatura"):
		if c.specie == specie:
			return c
	return null


func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _porta(x: float, y: float) -> void:
	_rilascia()
	if nives.raccolta:
		nives._alzati()
	nives.global_position = Vector2(x * U, -y * U - 1)
	nives.velocity = Vector2.ZERO
	nives.verso = 1
	nives.punto_ripartenza = nives.global_position
	await _attendi(10)


func _premi(tasti: Array) -> void:
	for t in tasti:
		Input.action_press(t)


func _rilascia() -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola"]:
		Input.action_release(a)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, dato = null) -> void:
	if not ok:
		falliti += 1
	print(("  ok   " if ok else "  NO   ") + nome + ("" if ok else "   -> " + str(dato)))
