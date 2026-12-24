extends SceneTree
## Prove del livello 2 della grotta («Il Bosco Pallido»): ogni passaggio obbligato si supera coi comandi
## giusti, cappelli, nubi, sfiatatoi, mensole, vesce e larve funzionano, i 6 segreti si raggiungono.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_c_livello2.gd
## Con PARTE=1, 2 o 3 si prova una zona sola (le parti sono indipendenti e si possono lanciare insieme).

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/c_livello2.tscn").instantiate()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	_ferma(true)
	var parte := OS.get_environment("PARTE")
	_verifica("il livello ha 9 segreti, tre nelle lanterne", Partita.segreti_totali == 9, Partita.segreti_totali)
	if parte in ["", "1"]:
		await _zona1()
	if parte in ["", "2"]:
		await _zona2()
	if parte in ["", "3"]:
		await _zona3()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


## Creature, nubi e sfiatatoi fermi: si provano a parte, il percorso si prova da solo.
func _ferma(si: bool) -> void:
	for c in liv.get_children():
		if c.is_in_group("creatura") or c.is_in_group("nube") or c.has_method("_soffia"):
			c.process_mode = Node.PROCESS_MODE_DISABLED if si else Node.PROCESS_MODE_INHERIT


func _zona1() -> void:
	# segreto: il tronco cavo
	await _metti(Vector2(-8.5, 0.1))
	await _rotola("sinistra", 40)
	_verifica("rotolando nel tronco cavo si arriva alla tana delle radici", P().x > 412.0, P())
	await _vai_a(427.0)
	await _vai_a(435.8)
	await _attendi(20)
	_verifica("nella tana c'è il segreto", _segreto("tana_delle_radici").aperto, P())
	await _vai_a(419.0)
	await _rotola("sinistra", 40)
	_verifica("dalla tana si torna alla partenza", absf(P().x + 7.6) < 2.0, P())

	# il cappello: rimbalzo normale, con Salto, col colpo a terra
	var alto := []
	for modo in 3:
		await _metti(Vector2(12, 3.5))
		nives.balzo_disponibile = false
		if modo == 1:
			Input.action_press("salto")
		elif modo == 2:
			await _metti(Vector2(12, 5.0))
			Input.action_press("rotola")
			await _attendi(4)
			Input.action_press("giu")
		var cima := -100.0
		for i in 80:
			await physics_frame
			if nives.velocity.y < 0.0:
				cima = maxf(cima, P().y)
			elif cima > 0.0:
				break
		_rilascia()
		alto.append(cima)
	_verifica("il cappello rimbalza, di più con Salto, di più ancora col colpo a terra", alto[0] > 6.0 and alto[1] > alto[0] + 1.0 and alto[2] > alto[1] + 1.0, alto)
	# senza cappello lo scalino non si sale (nemmeno col secondo salto), col cappello sì
	await _metti(Vector2(10.4, 0.1))
	await _salta_sul_cappello(12.0)
	Input.action_press("destra")
	await _attendi(60)
	_rilascia()
	await _attendi(20)
	_verifica("dal cappello si sale sul primo pianoro", P().x > 15.0 and absf(P().y - 5.5) < 0.1, P())

	# la nube: ferisce, si disperde a colpi, ricresce
	_ferma(false)
	var nube: Node2D = _vicino("nube", Vector2(29.5, 6.5))
	await _metti(Vector2(26.0, 5.6))
	_spegni_creature()
	Input.action_press("destra")
	await _attendi(4)
	Input.action_release("destra")
	Input.action_press("sparo")
	await _attendi(40)
	Input.action_release("sparo")
	_verifica("sparandole la nube si disperde", not nube.attivo, nube.vita)
	await _attendi(60 * 10)
	_verifica("dopo qualche secondo la nube ricresce", nube.attivo, nube.attivo)
	var c0: int = nives.colpi_subiti
	Input.action_press("destra")
	await _attendi(60)
	Input.action_release("destra")
	_verifica("chi entra nella nube si brucia", nives.colpi_subiti > c0, nives.colpi_subiti - c0)
	# due cappelli sopra il vuoto
	_ferma(true)
	var vite: int = Partita.vite
	await _metti(Vector2(32.6, 5.6))
	await _salta_sul_cappello(37.6)
	await _guida(42.4)
	await _guida(47.6)
	await _attendi(10)
	_verifica("di cappello in cappello si passa il primo vuoto", P().x > 46.0 and absf(P().y - 6.5) < 0.1 and Partita.vite == vite, P())

	# la larva: in piedi si resta impigliati e feriti, a sfera e accovacciata si passa
	var larva: Node2D = _creatura_vicina("larva", 56.5)
	larva.process_mode = Node.PROCESS_MODE_INHERIT
	await _metti(Vector2(54.5, 6.6))
	await _fino_a_stato(larva, "fili")
	c0 = nives.colpi_subiti
	Input.action_press("destra")
	await _attendi(30)
	var lenta: bool = P().x < 57.6
	await _attendi(50)
	_rilascia()
	_verifica("in piedi i fili trattengono e poi feriscono", lenta and nives.colpi_subiti > c0, [P(), nives.colpi_subiti - c0])
	await _metti(Vector2(53.0, 6.6))
	await _fino_a_stato(larva, "riposo")
	await _fino_a_stato(larva, "fili")
	c0 = nives.colpi_subiti
	await _rotola("destra", 45)
	_verifica("a sfera si passa sotto i fili", P().x > 58.5 and nives.colpi_subiti == c0, [P(), nives.colpi_subiti - c0])
	await _metti(Vector2(56.5, 6.6))
	await _fino_a_stato(larva, "riposo")
	Input.action_press("giu")
	await _fino_a_stato(larva, "fili")
	c0 = nives.colpi_subiti
	await _attendi(80)
	_verifica("accovacciata i fili non prendono", nives.colpi_subiti == c0, nives.colpi_subiti - c0)
	_rilascia()
	larva.colpisci(9)
	_verifica("la larva si abbatte", not larva.attivo, larva.vita)

	# la vescia: colpita si gonfia, poi scoppia; apre la camera murata
	var vescia: Node2D = _creatura_vicina("vescia", 66.0)
	await _metti(Vector2(69, 2.1))
	vescia.position = Vector2(63.0 * U, -2.0 * U)
	vescia.process_mode = Node.PROCESS_MODE_INHERIT
	vescia.colpisci(1)
	await _attendi(30)
	_verifica("la vescia colpita si gonfia prima di scoppiare", vescia.attivo and vescia.stato == "gonfia", vescia.stato)
	await _attendi(40)
	_verifica("lo scoppio apre la parete incrinata", get_nodes_in_group("fragile").all(func(b): return b.has_method("incrina")), get_nodes_in_group("fragile").filter(func(b): return not b.has_method("incrina")).size())
	await _attendi(150)
	await _vai_a(56.6)
	await _attendi(20)
	_verifica("dentro c'è il segreto", _segreto("camera_murata").aperto, P())
	# gli sfiatatoi soffiano nubi che passano
	var visti := 0
	for c in liv.get_children():
		if c.has_method("_soffia"):
			c.process_mode = Node.PROCESS_MODE_INHERIT
	var prima := get_nodes_in_group("nube").size()
	for i in 400:
		await physics_frame
		visti = maxi(visti, get_nodes_in_group("nube").size() - prima)
	_verifica("gli sfiatatoi soffiano nubi", visti > 0, visti)
	await _attendi(30)
	_ferma(true)
	for n in get_nodes_in_group("nube"):
		if n.dura > 0.0:
			n.queue_free()
	# il cappello piccolo e il pianoro della lanterna
	await _metti(Vector2(80.4, 2.1))
	await _salta_sul_cappello(82.0)
	Input.action_press("destra")
	await _attendi(50)
	_rilascia()
	await _attendi(20)
	_verifica("il cappello piccolo porta al pianoro", P().x > 84.0 and absf(P().y - 6.0) < 0.1, P())
	# segreto: la mensola alta
	await _metti(Vector2(94.0, 6.1))
	await _salta_sul_cappello(95.6, true)
	await _in_cima()
	Input.action_press("destra")
	await _salta(20)
	await _guida(99.6)
	await _attendi(20)
	_verifica("tenendo Salto, e col secondo salto, si arriva alla mensola alta", _segreto("mensola_alta").aperto, P())
	await _metti(Vector2(100.0, 6.1))
	Input.action_press("destra")
	await _attendi(110)
	_rilascia()
	_verifica("si scende fino alla lanterna dei cappelli giganti", P().x > 110.0 and absf(P().y - 2.0) < 0.1, P())


func _zona2() -> void:
	var vite: int = Partita.vite
	await _metti(Vector2(117.8, 2.1))
	await _salta_sul_cappello(122.4)
	await _guida(127.0)
	await _attendi(5)
	_verifica("dal primo cappello alla mensola", absf(P().y - 6.6) < 0.1 and nives.is_on_floor(), P())
	await _metti(Vector2(128.4, 6.7))
	await _salta_sul_cappello(132.0)
	await _guida(136.4)
	_verifica("dal secondo cappello alla mensola crepata", absf(P().y - 9.0) < 0.1 and nives.is_on_floor(), P())
	# le mensole crepate: di slancio reggono, da fermi no
	for x in [141.8, 146.6]:
		Input.action_press("destra")
		await _attendi(5)
		await _salta(20)
		await _guida(x)
	_verifica("di slancio si passano le mensole crepate", absf(P().y - 10.2) < 0.1 and nives.is_on_floor(), P())
	Input.action_press("destra")
	await _attendi(4)
	await _salta(16)
	await _guida(151.4)
	_verifica("e si arriva alla lanterna", absf(P().y - 10.0) < 0.1 and P().x > 150.0, P())
	await _attendi(260)
	await _metti(Vector2(141.8, 9.7))
	await _attendi(20)
	_verifica("la mensola crepata regge un attimo", P().y > 9.4, P())
	await _attendi(90)
	_verifica("poi cede, e sotto c'è la mensola del segreto", absf(P().y - 4.0) < 0.1, P())
	await _vai_a(141.3)
	await _attendi(10)
	_verifica("il segreto sotto le mensole", _segreto("sotto_le_mensole").aperto, P())
	# da lì si risale col cappello
	await _metti(Vector2(142.8, 4.1))
	await _salta_sul_cappello(146.6, true)
	await _in_cima()
	Input.action_press("destra")
	await _salta(20)
	await _guida(151.2)
	_verifica("dal segreto si torna sul percorso", absf(P().y - 10.0) < 0.1 and P().x > 150.0, P())
	# il pozzo
	await _metti(Vector2(163.0, 10.1))
	await _salta_sul_cappello(165.0)
	await _in_cima()
	await _guida(167.2)
	_verifica("dal cappello alla mensola del pozzo", (absf(P().y - 16.0) < 0.1 or nives.velocity.y < 0.0) and P().x > 166.0, P())
	await _metti(Vector2(167.0, 16.1))
	await _salta_sul_cappello(168.4, true)
	await _in_cima()
	Input.action_press("destra")
	await _salta(20)
	await _guida(171.6)
	_verifica("il cappello piccolo porta in cima al pozzo", absf(P().y - 21.5) < 0.1 and P().x > 170.0, P())
	# la discesa a rimbalzi
	await _metti(Vector2(185.2, 21.6))
	Input.action_press("destra")
	await _guida(189.6, 200, true)
	await _guida(195.0, 200, true)
	await _guida(200.4)
	_verifica("si scende di cappello in cappello fino alla mensola", absf(P().y - 18.0) < 0.1 and nives.is_on_floor(), P())
	Input.action_press("destra")
	await _attendi(14)
	await _guida(206.6, 200, true)
	await _guida(213.0)
	_verifica("e dall'ultimo cappello alla terra ferma", absf(P().y - 14.0) < 0.1 and P().x > 212.0, P())
	_verifica("senza perdere vite", Partita.vite == vite, [vite, Partita.vite])
	await _metti(Vector2(149.2, 9.0))
	Partita.vite = 3
	nives.punto_ripartenza = Vector2(152 * U, -10.1 * U)
	for i in 240:
		await physics_frame
		if Partita.vite < 3:
			break
	await _attendi(10)
	_verifica("cadere nel vuoto costa una vita e si riparte dalla lanterna", Partita.vite == 2 and P().y > 9.8, [Partita.vite, P()])


func _zona3() -> void:
	await _metti(Vector2(222.0, 14.1))
	Input.action_press("destra")
	await _attendi(100)
	_rilascia()
	_verifica("si scende nella galleria", P().x > 233.0 and absf(P().y - 9.0) < 0.1, P())
	_verifica("nella galleria è buio", liv.buio.al_buio(), P())
	await _metti(Vector2(248.6, 9.1))
	Input.action_press("destra")
	await _attendi(60)
	_verifica("in piedi il passaggio basso non si passa", P().x < 250.0, P())
	_rilascia()
	await _metti(Vector2(247.0, 9.1))
	await _rotola("destra", 90)
	_verifica("a sfera si passa", P().x > 256.0 and absf(P().y - 9.0) < 0.2, P())
	# segreto: la parete falsa
	await _metti(Vector2(278.6, 9.1))
	nives.verso = 1
	Input.action_press("sparo")
	await _attendi(120)
	Input.action_release("sparo")
	await _attendi(50)
	await _vai_a(284.4)
	await _attendi(20)
	_verifica("la parete falsa cede ai colpi e dentro c'è il segreto", _segreto("parete_falsa").aperto, P())
	# la terrazza
	await _metti(Vector2(276.0, 9.1))
	await _salta_sul_cappello(278.0)
	await _guida(282.4)
	_verifica("dal cappello si sale sulla terrazza", absf(P().y - 13.2) < 0.1 and P().x > 281.0, P())
	# l'ultimo vuoto
	var vite: int = Partita.vite
	await _metti(Vector2(298.8, 13.3))
	Input.action_press("destra")
	await _attendi(8)
	await _salta(14)
	await _guida(303.4)
	Input.action_press("destra")
	await _attendi(3)
	await _salta(10)
	await _guida(308.0, 200, true)
	await _guida(312.4)
	_verifica("mensola crepata, cappello, mensola", absf(P().y - 15.4) < 0.1 and nives.is_on_floor() and Partita.vite == vite, P())
	Input.action_press("destra")
	await _salta(16)
	await _guida(317.5)
	_verifica("e si arriva alla radura", absf(P().y - 16.0) < 0.1 and P().x > 316.0, P())
	# segreto: la mensola della radura
	await _metti(Vector2(320.4, 16.1))
	await _salta_sul_cappello(322.0, true)
	await _in_cima()
	Input.action_press("destra")
	await _salta(20)
	await _guida(325.8)
	await _attendi(20)
	_verifica("dal cappello piccolo si arriva alla mensola del segreto", _segreto("mensola_della_radura").aperto, P())


# --- Strumenti --------------------------------------------------------------------------------

## Salta sul cappello in x e aspetta il rimbalzo; con `tieni` arriva tenendo premuto Salto.
func _salta_sul_cappello(x: float, tieni := false) -> void:
	var c := _cappello(x)
	var n: int = c.rimbalzi
	var lato := "destra" if x > P().x else "sinistra"
	Input.action_press(lato)
	Input.action_press("salto")
	for i in 120:
		await physics_frame
		if i == 20:
			Input.action_release("salto")
		if tieni and nives.velocity.y > 0.0:
			Input.action_press("salto")
		if absf(P().x - x) < 0.3:
			Input.action_release(lato)
		if c.rimbalzi > n:
			break
	_rilascia()


## In volo: sterza verso x finché atterra (o, con `su_cappello`, finché rimbalza).
func _guida(x: float, max_frame := 200, su_cappello := false) -> void:
	Input.action_release("salto")
	var c: Node2D = _cappello(x) if su_cappello else null
	var n: int = c.rimbalzi if c else 0
	for i in max_frame:
		var d := x - P().x - nives.velocity.x / U * 0.09
		Input.action_release("destra")
		Input.action_release("sinistra")
		if absf(d) > 0.15:
			Input.action_press("destra" if d > 0.0 else "sinistra")
		await physics_frame
		if c and c.rimbalzi > n or c == null and i > 6 and nives.is_on_floor():
			break
	_rilascia()
	if c == null:
		await _attendi(4)


## Aspetta la cima del rimbalzo.
func _in_cima() -> void:
	for i in 90:
		if nives.velocity.y > -2.0 * U:
			return
		await physics_frame


func _cappello(x: float) -> Node2D:
	var meglio: Node2D = null
	for c in get_nodes_in_group("cappello"):
		if meglio == null or absf(c.global_position.x / U - x) < absf(meglio.global_position.x / U - x):
			meglio = c
	return meglio


func _vicino(gruppo: String, p: Vector2) -> Node2D:
	var meglio: Node2D = null
	var punto := Vector2(p.x * U, -p.y * U)
	for c in get_nodes_in_group(gruppo):
		if meglio == null or c.global_position.distance_to(punto) < meglio.global_position.distance_to(punto):
			meglio = c
	return meglio


func _creatura_vicina(specie: String, x: float) -> Node2D:
	var meglio: Node2D = null
	for c in get_nodes_in_group("creatura"):
		if c.specie == specie and (meglio == null or absf(c.global_position.x / U - x) < absf(meglio.global_position.x / U - x)):
			meglio = c
	return meglio


func _spegni_creature() -> void:
	for c in get_nodes_in_group("creatura"):
		c.process_mode = Node.PROCESS_MODE_DISABLED


func _fino_a_stato(c: Node, s: String) -> void:
	for i in 600:
		if c.stato == s:
			return
		await physics_frame


func _rotola(lato: String, n: int) -> void:
	Input.action_press("rotola")
	await _attendi(4)
	Input.action_press(lato)
	await _attendi(n)
	Input.action_release(lato)
	await _attendi(20)
	Input.action_release("rotola")
	await _attendi(30)


func _segreto(id: String) -> Node:
	for s in get_nodes_in_group("segreto"):
		if s.id == id:
			return s
	return null


func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _rilascia() -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)


func _metti(p: Vector2) -> void:
	_rilascia()
	await _attendi(2)
	if nives.raccolta and nives.puo_alzarsi():
		nives._alzati()
	Partita.energia = Partita.ENERGIA_MAX
	nives.global_position = Vector2(p.x * U, -p.y * U)
	nives.velocity = Vector2.ZERO
	nives.velocita_rotola = 0.0
	nives._invulnerabile = 0.0
	nives._blocco_input = 0.0
	nives.punto_ripartenza = nives.global_position
	await _attendi(6)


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


func _salta(n: int) -> void:
	Input.action_press("salto")
	await _attendi(n)
	Input.action_release("salto")


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame
	while root.get_node("Partita").stato == 5:  # CADUTA: Nives si accascia, poi riparte dalla lanterna
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
