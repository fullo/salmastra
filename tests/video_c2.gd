extends "res://tests/prova_c_livello2.gd"
## Partita dimostrativa del livello 2 della grotta («Il Bosco Pallido»), dall'inizio fino al boss, con
## tutte le creature sveglie. Serve per il video e come prova: il livello si finisce senza aiuti.
##   godot --headless --path . --fixed-fps 60 -s tests/video_c2.gd          (solo il resoconto)
##   xvfb-run godot --path . --rendering-driver opengl3 --write-movie /tmp/c2.avi --fixed-fps 60 -s tests/video_c2.gd
## Il percorso è un elenco di tratti: dopo una caduta si riprende da quello in cui ci si trova.

var _tentativi := {}
var _cadute := []


func _initialize() -> void:
	seed(int(OS.get_environment("SEME")) if OS.get_environment("SEME") != "" else 3)
	liv = load("res://scenes/c_livello2.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(30)
	nives = liv.nives
	Partita.vita_persa.connect(func(): _cadute.append(snappedf(P().x, 0.1)))
	var tratti := _tratti()
	var t0 := Engine.get_physics_frames()
	while P().x < 327.0 and Partita.vite > 0 and Engine.get_physics_frames() - t0 < 60 * 300:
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
		[-100.0, -50.0, func(): await _avanza(10.2)],
		[10.0, -0.5, func():
			await _sul(12.0)
			await _guida(17.0)],
		[14.9, 5.0, func(): await _avanza(27.0)],
		[26.8, 5.0, func():
			await _spara_avanti(70)
			await _avanza(33.0)],
		[32.6, 5.0, func():
			await _sul(37.6)
			await _guida(42.4, 200, true)
			await _guida(47.8)],
		[46.0, 6.0, func(): await _avanza(52.0)],
		[51.8, 6.0, func(): await _sotto_la_larva(56.5, 60.8)],
		[60.5, 1.0, func(): await _avanza(71.5)],
		[71.0, 1.0, func(): await _oltre_lo_sfiatatoio(73.5)],
		[75.0, 1.0, func(): await _oltre_lo_sfiatatoio(78.0)],
		[79.4, 1.0, func():
			await _sul(82.0)
			await _guida(86.0)],
		[84.0, 5.5, func(): await _avanza(94.0)],
		[93.8, 5.5, func():
			if _segreto("mensola_alta").aperto:
				await _avanza(112.0)
				return
			await _sul(95.6, true)
			await _in_cima()
			Input.action_press("destra")
			await _salta(20)
			await _guida(99.6)
			await _attendi(60)],
		[101.0, 1.0, func(): await _avanza(117.6)],
		[117.4, 1.0, func():
			await _sul(122.4)
			await _guida(127.0)],
		[125.4, 6.0, func():
			await _avanza(128.4)
			await _sul(132.0)
			await _guida(136.4)
			for x in [141.8, 146.6, 151.6]:
				Input.action_press("destra")
				await _attendi(5)
				await _salta(20)
				await _guida(x)],
		[150.0, 9.5, func(): await _avanza(154.0)],
		[153.8, 9.5, func(): await _sotto_la_larva(157.8, 161.6)],
		[161.0, 9.5, func():
			await _avanza(163.2)
			await _sul(165.0)
			await _guida(167.0)],
		[165.4, 15.5, func():
			await _sul(168.4, true)
			await _in_cima()
			Input.action_press("destra")
			await _salta(20)
			await _guida(171.8)],
		[170.0, 21.0, func(): await _avanza(174.8)],
		[174.4, 21.0, func(): await _oltre_lo_sfiatatoio(177.0)],
		[178.6, 21.0, func(): await _avanza(185.2)],
		[184.9, 21.0, func():
			await _guida(189.6, 200, true)
			await _guida(195.0, 200, true)
			await _guida(199.6)],
		[198.4, 17.0, func():
			await _accovacciati_finche_passa(200.4)
			Input.action_press("destra")
			await _attendi(18)
			await _guida(206.6, 200, true)
			await _guida(213.4)],
		[212.0, 13.5, func(): await _avanza(233.6)],
		[233.4, 8.5, func(): await _sotto_la_larva(238.0, 241.2)],
		[240.9, 8.5, func(): await _sotto_la_larva(244.5, 247.0)],
		[246.6, 8.5, func():
			await _spara_avanti(80)
			await _rotola("destra", 70)],
		[256.0, 8.5, func(): await _avanza(270.0)],
		[269.6, 8.5, func(): await _oltre_lo_sfiatatoio(272.5)],
		[274.2, 8.5, func():
			await _avanza(276.0)
			await _sul(278.0)
			await _guida(283.0)],
		[281.0, 12.5, func(): await _avanza(284.2)],
		[284.0, 12.5, func(): await _oltre_lo_sfiatatoio(286.5)],
		[288.0, 12.5, func(): await _oltre_lo_sfiatatoio(290.5)],
		[292.0, 12.5, func(): await _oltre_lo_sfiatatoio(294.5)],
		[296.0, 12.5, func():
			await _avanza(298.6)
			await _attendi(10)
			Input.action_press("destra")
			await _attendi(8)
			await _salta(14)
			await _guida(303.4)
			await _spara_avanti(18, true)
			Input.action_press("destra")
			await _attendi(3)
			await _salta(10)
			await _guida(308.0, 200, true)
			await _guida(312.4)],
		[310.8, 15.0, func():
			Input.action_press("destra")
			await _salta(16)
			await _guida(318.0)],
		[316.0, 15.5, func(): await _avanza(328.0)],
	]


func _sul(x: float, tieni := false) -> void:
	await _attendi(2)  # rilascio e pressione nello stesso fotogramma accorcerebbero il salto
	await _salta_sul_cappello(x, tieni)


## Corre verso x sparando a ciò che ha davanti; si ferma se un nemico o una vescia gonfia è vicino.
func _avanza(x: float) -> void:
	for i in 900:
		if P().x >= x:
			break
		var davanti := 99.0
		var gonfia := false
		for c in get_nodes_in_group("creatura"):
			var d: float = (c.global_position.x - nives.global_position.x) / U
			var dy: float = absf(c.global_position.y - nives.global_position.y) / U
			if c.attivo and dy < 2.2 and c.specie != "larva" and d > -2.5:
				if d > 0.0:
					davanti = minf(davanti, d)
				if c.specie == "vescia" and c.stato == "gonfia" and absf(d) < 3.0:
					gonfia = true
		for n in get_nodes_in_group("nube"):
			var d: float = (n.global_position.x - nives.global_position.x) / U
			if n.attivo and d > 0.0 and d < 3.2 and absf(n.global_position.y - nives.global_position.y + 30.0) < 50.0:
				davanti = minf(davanti, d)
		_rilascia()
		if davanti < 12.0:
			Input.action_press("sparo")
		if gonfia and davanti < 3.0:
			Input.action_press("sinistra")
		elif davanti > 3.4 and not gonfia:
			Input.action_press("destra")
		else:
			nives.verso = 1
		await physics_frame
	_rilascia()


func _spara_avanti(n: int, anche_in_alto := false) -> void:
	_rilascia()
	nives.verso = 1
	Input.action_press("sparo")
	if anche_in_alto:
		Input.action_press("mira_ferma")
		Input.action_press("destra")
	await _attendi(n)
	_rilascia()


## Abbatte o fa scoppiare ciò che c'è sotto la volta, poi passa a sfera.
func _sotto_la_larva(x: float, fine: float) -> void:
	for i in 60:
		var libero := true
		for c in get_nodes_in_group("creatura"):
			if c.attivo and c.specie != "larva" and absf(c.global_position.x / U - x) < 7.0 and absf(c.global_position.y - nives.global_position.y) < 2.0 * U:
				libero = false
		if libero:
			break
		await _spara_avanti(8)
	Input.action_press("rotola")
	await _attendi(4)
	Input.action_press("destra")
	for i in 120:
		if P().x > fine:
			break
		await physics_frame
	Input.action_release("destra")
	Input.action_press("sinistra")
	await _attendi(8)
	_rilascia()
	await _attendi(20)


func _accovacciati_finche_passa(x: float) -> void:
	var l := _creatura_vicina("larva", x)
	Input.action_press("giu")
	for i in 400:
		if l == null or not l.attivo or l.stato in ["ritira", "riposo"]:
			break
		await physics_frame
	_rilascia()


## Aspetta che la nube si dissolva e passa mentre lo sfiatatoio riposa.
func _oltre_lo_sfiatatoio(x: float) -> void:
	var s: Node2D = null
	for c in liv.get_children():
		if c.has_method("_soffia") and absf(c.position.x / U - x) < 0.5:
			s = c
	for i in 400:
		if s._t < 0.7:
			break
		await physics_frame
	await _avanza(x + 1.8)

