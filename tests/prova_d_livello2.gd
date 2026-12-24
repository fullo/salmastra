extends "res://tests/prova_c_livello2.gd"
## Prove del livello 2 del deserto di vetro («Il Bosco dei Fulmini»): ogni passaggio obbligato si supera
## coi comandi giusti, fulmini, alberi, lastre, porta e creature funzionano, gli 8 segreti si raggiungono.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_d_livello2.gd
## Con PARTE=1, 2 o 3 si prova una zona sola (le parti sono indipendenti e si possono lanciare insieme).
## Gli strumenti (muovere Nives, attendere, verificare) sono quelli della prova del livello 2 della grotta.


func _initialize() -> void:
	seed(4)
	liv = load("res://scenes/d_livello2.tscn").instantiate()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	_ferma(true)
	var parte := OS.get_environment("PARTE")
	_verifica("il livello ha 11 segreti, tre nelle lanterne", Partita.segreti_totali == 11, Partita.segreti_totali)
	if parte in ["", "1"]:
		await _zona1()
	if parte in ["", "2"]:
		await _zona2()
	if parte in ["", "3"]:
		await _zona3()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


## Creature e temporale fermi: si provano a parte, il percorso si prova da solo.
func _ferma(si: bool) -> void:
	for c in liv.get_children():
		if c.is_in_group("creatura") or c == liv.temporale or c == liv.raffiche:
			c.process_mode = Node.PROCESS_MODE_DISABLED if si else Node.PROCESS_MODE_INHERIT


func _zona1() -> void:
	# segreto: il ceppo cavo
	await _metti(Vector2(-8.5, 0.1))
	await _rotola("sinistra", 40)
	_verifica("rotolando nel ceppo cavo si arriva alla tana", P().x > 412.0, P())
	await _vai_a(435.8)
	await _attendi(20)
	_verifica("nella tana c'è il segreto", _segreto("tana_delle_radici").aperto, P())
	await _vai_a(419.0)
	await _rotola("sinistra", 40)
	_verifica("dalla tana si torna alla partenza", absf(P().x + 7.6) < 2.0, P())

	# l'albero a punta: si accende, poi colpisce chi gli sta accanto e non chi si allontana
	var albero := _vicino("albero_dei_fulmini", Vector2(9.5, 0))
	for vicino in [true, false]:
		await _metti(Vector2(9.5 if vicino else 12.0, 0.1))
		await _fino_a_stato(albero, "spento")
		await _fino_a_stato(albero, "carico")
		var t := 0
		while albero.stato == "carico":
			await physics_frame
			t += 1
		nives._invulnerabile = 0.0
		var c0: int = nives.colpi_subiti
		await _attendi(12)
		_verifica("il fulmine annunciato %s" % ("colpisce chi resta sotto l'albero" if vicino else "non tocca chi si è allontanato"), t > 50 and (nives.colpi_subiti > c0) == vicino, [t, nives.colpi_subiti - c0])
	await _metti(Vector2(15.5, 0.1))
	Input.action_press("destra")
	await _attendi(4)
	await _salta(18)
	await _attendi(30)
	_rilascia()
	_verifica("si sale sul primo pianoro", P().x > 18.0 and absf(P().y - 2.4) < 0.1, P())

	# il mucchio di sabbia non regge, fuso sì, e poi torna sabbia
	var lastra := _lastra(39.5)
	await _fino_a_stato(lastra, "crepata")
	await _fino_a_stato(lastra, "sabbia")
	var vite: int = Partita.vite
	await _metti(Vector2(39.5, 3.0))
	await _attendi(20)
	_verifica("la sabbia non regge", P().y < 2.0, P())
	await _metti(Vector2(33.0, 2.5))
	Partita.vite = vite
	await _su_lastra(39.5)
	_verifica("fusa dal fulmine regge Nives", nives.is_on_floor() and absf(P().y - 2.6) < 0.1, P())
	await _oltre(46.5)
	_verifica("dalla lastra si arriva di là", P().x > 45.0 and absf(P().y - 2.4) < 0.1 and Partita.vite == vite, P())
	await _metti(Vector2(33.0, 2.5))
	await _su_lastra(39.5)
	await _attendi(60 * 7)
	_verifica("chi resta sulla lastra cade, e perde una vita", Partita.vite == vite - 1, [vite, Partita.vite])
	Partita.vite = 3

	# l'albero da colpire: tre colpi, e la lastra collegata porta sul muro
	await _metti(Vector2(49.0, 2.5))
	nives.verso = 1
	albero = _vicino("albero_dei_fulmini", Vector2(52, 2.4))
	await _attendi(60 * 6)
	_verifica("l'albero dormiente non attira fulmini da solo", albero.fulmini == 0, albero.fulmini)
	await _chiama_da(49.0, 2.4, albero)
	_verifica("colpito, chiama il fulmine", albero.fulmini == 1, albero.fulmini)
	await _vai_a(54.6)
	await _su_lastra(57.6, 0.5)
	_verifica("il fulmine ha fuso la lastra collegata", absf(P().y - 5.2) < 0.1, P())
	await _oltre(63.0)
	_verifica("e dalla lastra si sale sul muro", P().x > 62.0 and absf(P().y - 8.0) < 0.1, P())

	# le lucciole: l'arco ferisce, abbattuta una si spegne
	var l: Node2D = _creatura_vicina("lucciola", 70)
	if not l.guida:
		l = l.compagna
	for c in [l, l.compagna]:
		c.process_mode = Node.PROCESS_MODE_INHERIT
	await _metti(Vector2(70.0, 8.1))
	nives._invulnerabile = 99.0
	await _fino_a_stato(l, "arco")
	nives._invulnerabile = 0.0
	var c1: int = nives.colpi_subiti
	await _attendi(10)
	_verifica("l'arco delle lucciole ferisce chi ci sta in mezzo", nives.colpi_subiti > c1, nives.colpi_subiti - c1)
	await _metti(Vector2(65.0, 8.1))
	nives.verso = 1
	Input.action_press("sparo")
	await _attendi(60)
	_rilascia()
	_verifica("da terra si abbatte la lucciola bassa", not l.attivo or not l.compagna.attivo, [l.vita, l.compagna.vita])
	await _attendi(200)
	c1 = nives.colpi_subiti
	await _metti(Vector2(70.0, 8.1))
	await _attendi(240)
	_verifica("e l'arco non torna più", nives.colpi_subiti == c1, nives.colpi_subiti - c1)

	# la tarantola: chiusa para, si affaccia, balza
	var r: Node2D = _creatura_vicina("tarantola", 75.5)
	r.process_mode = Node.PROCESS_MODE_INHERIT
	r.colpisci(3)
	_verifica("chiusa nel tubo la tarantola para", r.attivo and r.vita == 3, r.vita)
	await _metti(Vector2(72.4, 8.1))
	var visti := {}
	for i in 150:
		nives._invulnerabile = 1.0
		await physics_frame
		visti[r.stato] = true
	_verifica("vicino a lei si affaccia, balza e corre", visti.has("spia") and visti.has("balza") and visti.has("corre"), visti.keys())
	r.colpisci(3)
	_verifica("fuori dal tubo si abbatte", not r.attivo, r.vita)

	# l'istrice: aculei ad arco che raggiungono Nives ferma, poi resta spelato
	var ist: Node2D = _creatura_vicina("istrice", 28)
	ist.process_mode = Node.PROCESS_MODE_INHERIT
	await _metti(Vector2(20.0, 2.5))
	c1 = nives.colpi_subiti
	await _fino_a_stato(ist, "carica")
	await _fino_a_stato(ist, "lancia")
	_verifica("scaglia tre aculei", get_nodes_in_group("proiettile_nemico").filter(func(n): return n.get("vel") != null).size() == 3, "")
	await _attendi(90)
	_verifica("un aculeo raggiunge chi resta fermo", nives.colpi_subiti > c1 and ist.stato == "nudo", [nives.colpi_subiti - c1, ist.stato])
	ist.colpisci(9)
	await _attendi(5)

	# segreti: lo stesso albero apre la porta e fonde la scala del ramo alto
	await _metti(Vector2(77.0, 3.7))
	Input.action_press("destra")
	await _attendi(40)
	_verifica("la porta spenta è chiusa", P().x < 78.7, P())
	albero = _vicino("albero_dei_fulmini", Vector2(86, 3.6))
	await _metti(Vector2(83.0, 3.7))
	await _chiama_da(83.0, 3.6, albero)
	await _vai_a(87.8)
	await _su_lastra(90.6, 0.5)
	await _su_lastra(95.2, 0.5)
	await _oltre(99.4)
	await _vai_a(100.5)
	await _attendi(10)
	_verifica("dalle lastre si arriva al ramo alto", _segreto("ramo_alto").aperto, P())
	await _metti(Vector2(82.0, 3.7))
	await _vai_a(73.2)
	await _attendi(10)
	_verifica("riaccesa, la porta fa entrare nella camera del segreto", _segreto("porta_di_folgorite").aperto, P())
	await _metti(Vector2(99.0, 3.7))
	Input.action_press("destra")
	await _attendi(110)
	_rilascia()
	_verifica("si scende fino alla lanterna delle colonne", P().x > 110.0 and absf(P().y - 1.0) < 0.1, P())


func _zona2() -> void:
	var vite: int = Partita.vite
	await _metti(Vector2(118.0, 1.1))
	for x in [123.0, 127.8, 132.6]:
		await _su_lastra(x)
	_verifica("di lastra in lastra", nives.is_on_floor() and absf(P().y - 3.8) < 0.1, P())
	await _oltre(137.5)
	_verifica("fino al ramo", absf(P().y - 5.0) < 0.1 and nives.is_on_floor(), P())
	await _vai_a(138.4)
	for x in [142.6, 147.0]:
		await _su_lastra(x)
	await _oltre(151.5)
	_verifica("e fino alla terra ferma, senza cadere", P().x > 150.0 and absf(P().y - 7.0) < 0.1 and Partita.vite == vite, [P(), Partita.vite])
	# segreto sotto le colonne: ci si cade, e si risale
	var l := _lastra(132.6)
	await _fino_a_stato(l, "crepata")
	await _fino_a_stato(l, "sabbia")
	await _metti(Vector2(132.6, 4.0))
	await _attendi(60)
	_verifica("cadendo dalla terza lastra si trova un ramo", absf(P().y + 3.2) < 0.1 and nives.is_on_floor(), P())
	await _vai_a(131.8)
	await _attendi(10)
	_verifica("con un segreto", _segreto("sotto_le_colonne").aperto, P())
	await _vai_a(133.4)
	await _su_lastra(136.4)
	await _su_lastra(140.4)
	_verifica("da lì si risale con due lastre", absf(P().y - 2.2) < 0.1, P())
	await _oltre(138.4)
	_verifica("fino al ramo del percorso", absf(P().y - 5.0) < 0.1 and Partita.vite == vite, P())
	# la salita
	await _metti(Vector2(158.4, 7.1))
	for x in [[161.0, 9.7], [165.2, 12.3], [161.0, 14.9], [165.2, 17.5]]:
		await _su_lastra(x[0], 1.0, x[1])
	_verifica("la salita di quattro lastre", absf(P().y - 17.5) < 0.1, P())
	await _oltre(169.4)
	_verifica("porta sul pianoro", P().x > 168.0 and absf(P().y - 19.6) < 0.1, P())
	# il temporale: insegue allo scoperto, non sotto il riparo
	liv.temporale.process_mode = Node.PROCESS_MODE_INHERIT
	await _metti(Vector2(173.0, 19.7))
	var n0: int = liv.temporale.caduti
	var c0: int = nives.colpi_subiti
	await _attendi(60 * 5)
	_verifica("allo scoperto il temporale colpisce chi resta fermo", liv.temporale.caduti > n0 and nives.colpi_subiti > c0, [liv.temporale.caduti - n0, nives.colpi_subiti - c0])
	await _metti(Vector2(177.6, 19.7))
	await _attendi(70)
	n0 = liv.temporale.caduti
	await _attendi(60 * 6)
	_verifica("sotto il riparo non cadono fulmini", liv.temporale.caduti == n0, liv.temporale.caduti - n0)
	liv.temporale.process_mode = Node.PROCESS_MODE_DISABLED
	Partita.vite = vite
	# segreto: il ramo sotto il pianoro e la parete falsa
	await _metti(Vector2(183.4, 19.7))
	await _vai_a(184.5)
	await _guida(184.8, 200)
	_verifica("sotto il pianoro c'è un ramo", absf(P().y - 8.6) < 0.1 and nives.is_on_floor(), P())
	nives.verso = -1
	Input.action_press("sinistra")
	await _attendi(3)
	Input.action_release("sinistra")
	Input.action_press("sparo")
	await _attendi(120)
	_rilascia()
	await _attendi(50)
	Input.action_press("sinistra")
	await _salta(10)
	await _attendi(30)
	_rilascia()
	await _vai_a(178.2)
	await _attendi(10)
	_verifica("dietro la parete falsa c'è il segreto", _segreto("parete_falsa").aperto, P())
	await _vai_a(182.0)
	Input.action_press("destra")
	await _attendi(40)
	await _guida(186.0)
	await _su_lastra(191.6, 1.5, 11.2)
	await _su_lastra(187.4, 1.0, 14.0)
	await _oltre(188.4)
	_verifica("e si torna sul percorso", absf(P().y - 17.2) < 0.1 and Partita.vite == vite, [P(), Partita.vite])
	# la discesa
	await _vai_a(189.4)
	await _su_lastra(194.6)
	await _oltre(200.0)
	_verifica("la discesa: lastra e ramo", absf(P().y - 14.4) < 0.1 and nives.is_on_floor(), P())
	await _vai_a(201.6)
	await _su_lastra(206.4)
	await _oltre(213.4)
	_verifica("poi l'ultima lastra e la terra ferma", P().x > 212.0 and absf(P().y - 11.5) < 0.1 and Partita.vite == vite, [P(), Partita.vite])


func _zona3() -> void:
	await _metti(Vector2(224.0, 11.6))
	Input.action_press("destra")
	await _attendi(110)
	_rilascia()
	_verifica("si scende nel cuore del temporale", P().x > 233.0 and absf(P().y - 8.0) < 0.1, P())
	await _metti(Vector2(266.0, 8.1))
	Input.action_press("destra")
	await _attendi(60)
	_verifica("in piedi il passaggio basso non si passa", P().x < 268.6, P())
	_rilascia()
	await _metti(Vector2(265.5, 8.1))
	await _rotola("destra", 80)
	_verifica("a sfera si passa", P().x > 273.5 and absf(P().y - 8.0) < 0.2, P())
	# il fulmine spacca la roccia incrinata
	var albero := _vicino("albero_dei_fulmini", Vector2(279.4, 8))
	await _metti(Vector2(275.6, 8.1))
	await _chiama_da(275.6, 8.0, albero)
	_verifica("il fulmine spacca la roccia incrinata", get_nodes_in_group("fragile").all(func(b): return b.has_method("incrina")), get_nodes_in_group("fragile").filter(func(b): return not b.has_method("incrina")).size())
	await _vai_a(285.2)
	await _attendi(10)
	_verifica("dentro c'è il segreto", _segreto("roccia_incrinata").aperto, P())
	# la terrazza
	await _metti(Vector2(277.0, 8.1))
	await _salta(20)
	await _attendi(30)
	_verifica("si sale sul ramo", absf(P().y - 10.4) < 0.1, P())
	await _oltre(282.5)
	_verifica("e sulla terrazza", absf(P().y - 12.2) < 0.1 and P().x > 281.0, P())
	# l'ultimo vuoto
	var vite: int = Partita.vite
	await _metti(Vector2(297.0, 12.3))
	for x in [302.0, 306.6]:
		await _su_lastra(x)
	await _oltre(311.2)
	_verifica("due lastre e il ramo", absf(P().y - 14.6) < 0.1 and nives.is_on_floor() and Partita.vite == vite, P())
	await _oltre(315.4)
	_verifica("e si arriva allo spiazzo", absf(P().y - 15.0) < 0.1 and P().x > 314.0, P())
	# segreto: la scala dell'ultimo albero
	albero = _vicino("albero_dei_fulmini", Vector2(319, 15))
	await _metti(Vector2(316.4, 15.1))
	await _chiama_da(316.4, 15.0, albero)
	await _vai_a(320.4)
	await _su_lastra(323.0, 0.5)
	await _su_lastra(326.8, 0.5)
	await _oltre(323.0)
	await _vai_a(321.6)
	await _attendi(10)
	_verifica("la scala dell'ultimo albero porta al ramo del segreto", _segreto("ramo_dello_spiazzo").aperto, P())


# --- Strumenti --------------------------------------------------------------------------------

func _lastra(x: float, y := INF) -> Node2D:
	var meglio: Node2D = null
	var vicino := INF
	for s in get_nodes_in_group("sabbia_da_fondere"):
		var d := absf(s.global_position.x / U - x) * 3.0 + absf(-s.global_position.y / U - (y if y != INF else P().y))
		if d < vicino:
			vicino = d
			meglio = s
	return meglio


## Spara all'albero (a destra) finché si carica, poi aspetta il fulmine.
func _chiama_da(x: float, y: float, albero: Node2D) -> void:
	nives.global_position = Vector2(x * U, -y * U - 2)
	nives.verso = 1
	await _attendi(4)
	Input.action_press("sparo")
	await _fino_a_stato(albero, "carico")
	Input.action_release("sparo")
	await _fino_a_stato(albero, "caldo")
	await _attendi(4)


## Aspetta che la lastra regga ancora almeno `resta` secondi, poi ci salta sopra.
func _su_lastra(x: float, resta := 2.0, y := INF) -> void:
	var s := _lastra(x, y)
	for i in 60 * 12:
		if s.stato == "vetro" and s.resta() > resta + 0.7:
			break
		if s.stato == "fusa" and s._t > 0.3:
			break
		await physics_frame
	await _oltre(x, -s.global_position.y / U)


## Salta e atterra in x; se serve usa il secondo salto. Con `y` sa quanto deve salire.
func _oltre(x: float, y := INF) -> void:
	await _attendi(2)
	var lato := "destra" if x > P().x else "sinistra"
	var parte := P()
	var lontano := absf(x - parte.x) > 5.6 or y != INF and y - parte.y > 2.2 or y == INF
	Input.action_press(lato)
	Input.action_press("salto")
	for i in 60:
		await physics_frame
		if nives.velocity.y > -2.5 * U and i > 4:
			break
	Input.action_release("salto")
	if lontano:
		await _attendi(2)
		Input.action_release(lato)
		if absf(x - P().x) > 2.0:
			Input.action_press(lato)
		Input.action_press("su")
		Input.action_press("salto")
		await _attendi(3)
		Input.action_release("su")
	await _guida(x)
