extends "res://tests/prova_d_livello2.gd"
## Partita dimostrativa del livello 2 del deserto di vetro («Il Bosco dei Fulmini»), dall'inizio fino al
## boss, con creature e temporale svegli. Serve per il video e come prova: il livello si finisce senza aiuti.
##   godot --headless --path . --fixed-fps 60 -s tests/video_d2.gd          (solo il resoconto; SEME=n)
##   xvfb-run godot --path . --rendering-driver opengl3 --write-movie /tmp/d2.avi --fixed-fps 60 -s tests/video_d2.gd
## Il percorso è un elenco di tratti: dopo una caduta si riprende da quello in cui ci si trova.

var _tentativi := {}
var _cadute := []


func _initialize() -> void:
	seed(int(OS.get_environment("SEME")) if OS.get_environment("SEME") != "" else 3)
	liv = load("res://scenes/d_livello2.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(30)
	nives = liv.nives
	Partita.vita_persa.connect(func(): _cadute.append(snappedf(P().x, 0.1)))
	var tratti := _tratti()
	var t0 := Engine.get_physics_frames()
	while P().x < 327.0 and Partita.stato == Partita.Stato.GIOCO and Engine.get_physics_frames() - t0 < 60 * 400:
		var k := 0
		for i in tratti.size():
			if P().x >= tratti[i][0] and P().y >= tratti[i][1]:
				k = i
		_tentativi[k] = _tentativi.get(k, 0) + 1
		await tratti[k][2].call()
		_rilascia()
		await _attendi(4)
	print("PERCORSO: arrivata a %s in %.0f s, vite perse %d a x %s, colpi %d, segreti %d, energia %.0f" % [P(), (Engine.get_physics_frames() - t0) / 60.0, _cadute.size(), _cadute, nives.colpi_subiti, Partita.segreti_trovati, Partita.energia])
	var ripetuti := {}
	for k in _tentativi:
		if _tentativi[k] > 1:
			ripetuti[tratti[k][0]] = _tentativi[k]
	print("tratti ripetuti (x: volte): ", ripetuti)
	quit()


## [x da cui comincia, quota minima, azione]
func _tratti() -> Array:
	return [
		[-100.0, -50.0, func(): await _avanza(7.2)],
		[7.0, -0.5, func(): await _oltre_l_albero(9.5)],
		[11.0, -0.5, func():
			await _avanza(15.6)
			await _oltre(19.4)],
		[18.0, 2.0, func(): await _avanza(33.0)],
		[32.6, 2.0, func():
			await _su_lastra(39.5)
			await _oltre(46.6)],
		[45.0, 2.0, func(): await _avanza(49.0)],
		[48.6, 2.0, func():
			await _chiama_da(P().x, P().y, _vicino("albero_dei_fulmini", Vector2(52, 2.4)))
			await _vai_a(54.6)
			await _su_lastra(57.6, 0.5)
			await _oltre(63.4)],
		[62.0, 7.5, func(): await _avanza(79.0)],
		[78.8, 7.5, func():
			await _vai_a(82.4)
			await _attendi(20)],
		[80.0, 3.0, func(): await _avanza(83.0)],
		[82.8, 3.0, func():
			await _chiama_da(P().x, P().y, _vicino("albero_dei_fulmini", Vector2(86, 3.6)))
			await _vai_a(87.8)
			await _su_lastra(90.6, 0.5)
			await _su_lastra(95.2, 0.5)
			await _oltre(99.4)
			await _vai_a(103.0)
			await _attendi(40)],
		[96.0, 0.5, func(): await _avanza(118.0)],
		[117.6, 0.5, func():
			for x in [123.0, 127.8, 132.6]:
				await _su_lastra(x)
			await _oltre(137.3)],
		[135.4, 4.5, func():
			await _spara_verso("destra", true, 60)
			await _spara_verso("destra", false, 40)
			await _vai_a(138.4)
			await _su_lastra(142.6)
			await _su_lastra(147.0)
			await _oltre(151.5)],
		[150.0, 6.5, func(): await _avanza(154.0)],
		[153.8, 6.5, func(): await _oltre_l_albero(156.5)],
		[157.8, 6.5, func():
			await _vai_a(158.6)
			for x in [[161.0, 9.7], [165.2, 12.3], [161.0, 14.9], [165.2, 17.5]]:
				await _su_lastra(x[0], 1.0, x[1])
			await _oltre(169.4)],
		[168.0, 19.0, func(): await _avanza(177.4)],
		[177.0, 19.0, func(): await _avanza(183.2)],
		[183.0, 16.5, func():
			await _oltre(187.6)
			await _vai_a(189.4)
			await _su_lastra(194.6)
			await _oltre(199.4)],
		[197.8, 14.0, func():
			await _spara_verso("destra", false, 50)
			await _spara_verso("destra", true, 40)
			await _vai_a(201.6)
			await _su_lastra(206.4)
			await _oltre(213.4)],
		[212.0, 11.0, func(): await _avanza(234.0)],
		[234.0, 7.5, func(): await _avanza(241.0)],
		[240.8, 7.5, func(): await _avanza(255.0)],
		[254.8, 7.5, func(): await _avanza(266.6)],
		[266.2, 7.5, func(): await _rotola("destra", 90)],
		[273.5, 7.5, func():
			await _avanza(276.8)
			await _oltre(277.4, 10.4)
			await _oltre(282.6)],
		[281.0, 11.8, func(): await _avanza(297.0)],
		[296.6, 11.8, func():
			await _su_lastra(302.0)
			await _su_lastra(306.6)
			await _oltre(311.2)
			await _oltre(315.4)],
		[314.0, 14.5, func(): await _avanza(328.0)],
	]


## Corre verso x sparando a ciò che ha davanti, si tiene a distanza dai nemici e si scosta dai fulmini.
func _avanza(x: float) -> void:
	var fermo := 0
	for i in 1500:
		if P().x >= x:
			break
		var davanti := 99.0
		var alto := false
		var arco := false
		for c in get_nodes_in_group("creatura"):
			var d: float = (c.global_position.x - nives.global_position.x) / U
			var dy: float = (nives.global_position.y - c.global_position.y) / U
			if c.attivo and d > -1.0 and absf(dy) < 2.4 and str(c.get("stato")) != "chiusa":
				davanti = minf(davanti, d)
			if c.attivo and c.specie == "lucciola" and d > -0.5 and d < 6.0 and dy > -1.0 and dy < 6.0:
				arco = c._coppia_viva()
				alto = dy > 2.0
		var pericolo := 0.0
		for f in get_nodes_in_group("proiettile_nemico"):
			if f.get("avviso") != null and f.ferisce and absf(f.global_position.x - nives.global_position.x) < 1.6 * U:
				pericolo = 1.0 if nives.global_position.x >= f.global_position.x else -1.0
		_rilascia()
		if davanti < 11.0:
			Input.action_press("sparo")
		if pericolo != 0.0:
			Input.action_press("destra" if pericolo > 0.0 or davanti > 5.0 else "sinistra")
		elif davanti < 2.6:
			Input.action_press("sinistra")
		elif davanti > 4.6 and not (arco and davanti < 5.5) or fermo > 420:
			Input.action_press("destra")
		else:
			nives.verso = 1
			fermo += 1
			if alto and i % 40 < 20:
				Input.action_press("mira_ferma")
				Input.action_press("destra")
				Input.action_press("su")
		await physics_frame
	_rilascia()


func _spara_verso(lato: String, in_alto: bool, n: int) -> void:
	_rilascia()
	Input.action_press("mira_ferma")
	Input.action_press(lato)
	if in_alto:
		Input.action_press("su")
	Input.action_press("sparo")
	await _attendi(n)
	_rilascia()


## Aspetta che il fulmine sia caduto, poi passa accanto all'albero.
func _oltre_l_albero(x: float) -> void:
	var a := _vicino("albero_dei_fulmini", Vector2(x, P().y))
	await _fino_a_stato(a, "caldo")
	await _avanza(x + 1.8)
