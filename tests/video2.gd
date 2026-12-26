extends SceneTree
## Partita dimostrativa del livello 2 (il porto arenato), guidata da script, per il video del gameplay.
## Mostra un passaggio per zona (con stacchi in dissolvenza) e lo scontro intero con la Scolopendra.
## Nives non può perdere vite (l'energia non scende sotto 60), tutto il resto è il gioco vero.
##   xvfb-run godot --path . --rendering-driver opengl3 --write-movie /tmp/video/porto.avi --fixed-fps 30 -s tests/video2.gd

const U := 29.0
var gioco: Node
var liv: Node2D
var nives: CharacterBody2D
var _nero: ColorRect
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	gioco = load("res://scenes/main.tscn").instantiate()
	root.add_child(gioco)
	var strato := CanvasLayer.new()
	strato.layer = 30
	strato.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(strato)
	_nero = ColorRect.new()
	_nero.size = Vector2(640, 360)
	_nero.color = Color(0, 0, 0, 1)
	strato.add_child(_nero)
	physics_frame.connect(_salvagente)
	await _dimostrazione()
	quit()


func _salvagente() -> void:
	if Partita.stato == Partita.Stato.GIOCO:
		Partita.energia = maxf(Partita.energia, 60.0)
		Partita.tempo = maxf(Partita.tempo, 600.0)


func _dimostrazione() -> void:
	await _attendi(10)
	# si parte dal livello 2, come arrivandoci dal livello 1
	Partita.nuova_partita()
	gioco._vai_allo_stage(gioco.sequenza().find("res://scenes/livello2.tscn"))
	root.get_node("/root/Suoni").musica("porto")
	await _attendi(4)
	liv = gioco.livello
	nives = liv.nives
	liv.camera.global_position = nives.global_position + Vector2(0, -46)
	liv.camera.reset_smoothing()
	await _dissolvi(0.0, 40)
	await _attendi(60)
	# la Torcia ricomposta nel livello 1
	if not Partita.possiede("fascio"):
		Partita.armi_possedute.append("fascio")
	Partita.livelli_armi["rosa"] = 2
	Partita.cambiato.emit()

	# 1. Le saline a terrazze: la crosta cede, le terrazze, lo sfiato
	Input.action_press("destra")
	Input.action_press("sparo")
	await _fino_a(17.5)
	Input.action_release("destra")
	await _attendi(110)  # la crosta cede, giù nella vasca col geode
	await _corri_fino(63.0)
	Input.action_release("sparo")
	await _vai_a(64.8)
	Input.action_press("rotola")
	await _aspetta_getto(64.8)
	await _attendi(12)
	Input.action_press("destra")
	await _attendi(70)
	Input.action_release("rotola")
	Input.action_press("sparo")
	await _fino_a(76.0)
	Input.action_release("destra")
	await _attendi(60)
	Input.action_release("sparo")
	print("zona 1 fatta ", P())
	await _taglio(Vector2(85, 9.1))
	await _tieni(["rotola", "destra"], 110)
	Input.action_press("destra"); Input.action_press("sparo")
	await _attendi(120)
	Input.action_release("destra"); Input.action_release("sparo")

	# 2. I canali asciutti: il carrello, le travi, il cunicolo
	await _taglio(Vector2(142, 1.1))
	Input.action_press("destra")
	await _fino_a(148.0)
	Input.action_release("destra")
	await _attendi(20)
	for i in 900:
		var t := _trave_vicina()
		if t < 6.0 * U:
			if not Input.is_action_pressed("rotola"):
				Input.action_release("sparo")
				Input.action_press("rotola")
		elif t > 4.0 * U:
			if Input.is_action_pressed("rotola"):
				Input.action_release("rotola")
			_mira_verso_creatura()
		await physics_frame
		if liv.carrello.stato == "arrivato":
			break
	_rilascia_tutto([])
	print("carrello fatto ", P())
	await _attendi(20)
	Input.action_press("destra")
	await _fino_a(248.0)
	Input.action_press("rotola")
	await _fino_a(266.0)
	Input.action_release("rotola")
	Input.action_press("sparo")
	await _fino_a(279.3)
	await _salta(18)
	await _fino_a(285.3)
	await _salta(18)
	await _fino_a(291.3)
	await _salta(18)
	await _attendi(40)
	Input.action_release("destra"); Input.action_release("sparo")
	print("zona 2 fatta ", P())

	# 3. Il porto arenato: il casotto, la gru, lo scafo, la lanterna del molo
	await _taglio(Vector2(303, 0.1))
	Partita.arma = "fascio"
	Partita.cambiato.emit()
	nives.verso = 1
	await _tieni(["sparo"], 50)
	Partita.arma = "rosa"
	Partita.cambiato.emit()
	await _vai_a(310.0)
	await _attendi(40)
	await _vai_a(305.0)
	Input.action_press("destra")
	await _salto_doppio(18)
	Input.action_release("destra")
	await _vai_a(317.0)
	var carico: Node2D = null
	for c in liv.get_children():
		if c.get("quota_braccio") != null:
			carico = c
	for i in 600:
		await physics_frame
		if absf(carico.global_position.x / U - 321.0) < 0.3:
			break
	Input.action_press("destra")
	await _salta(16)
	await _attendi(12)
	Input.action_release("destra")
	Input.action_press("sparo")
	for i in 600:
		await physics_frame
		if absf(carico.global_position.x / U - 335.0) < 0.3:
			break
	Input.action_release("sparo")
	Input.action_press("destra")
	await _salta(16)
	await _attendi(30)
	Input.action_release("destra")
	print("gru fatta ", P())
	await _vai_a(340.0)
	Input.action_press("destra")
	await _salto_doppio(18)
	Input.action_release("destra")
	await _vai_a(348.5)
	await _colpo_a_terra()
	await _vai_a(349.5)
	await _tieni(["rotola", "destra"], 70)
	await _attendi(20)
	await _vai_a(354.0)
	Partita.arma = "fascio"
	Partita.cambiato.emit()
	nives.verso = 1
	await _tieni(["sparo"], 70)
	Partita.arma = "rosa"
	Partita.cambiato.emit()
	await _attendi(90)
	print("ponte fatto ", P())
	# la Corazza: colpo a terra per lo scudo, poi la Rosa
	Input.action_press("destra"); Input.action_press("sparo")
	await _fino_a(381.0)
	Input.action_release("destra"); Input.action_release("sparo")
	Input.action_press("destra")
	await _salta(12)
	await _attendi(8)
	Input.action_release("destra")
	Input.action_press("rotola")
	await _attendi(4)
	Input.action_press("giu"); await _attendi(2); Input.action_release("giu")
	await _attendi(30)
	Input.action_release("rotola")
	await _tieni(["sinistra"], 20)
	Input.action_press("destra"); await _attendi(2); Input.action_release("destra")
	Input.action_press("sparo")
	await _attendi(170)
	Input.action_release("sparo")
	print("corazza: ", liv.get_children().filter(func(c): return c.get("specie") == "corazza").map(func(c): return [c.vita, c.con_scudo]))
	await _taglio(Vector2(394, 0.1))
	Input.action_press("destra")
	await _fino_a(408.0)
	Input.action_release("destra")
	await _attendi(20)
	print("davanti al boss ", P(), " ", liv.boss)
	await _scontro()
	await _attendi(330)
	await _dissolvi(1.0, 60)


# --- Lo scontro con la Scolopendra: un giocatore automatico semplice -----------------

func _scontro() -> void:
	var b: Node2D = liv.boss
	if b == null:
		return
	var t := 0
	while is_instance_valid(b) and not b._vinto and t < 60 * 90:
		t += 1
		if t % 300 == 0:
			print("   boss: %.1f s  vita %d  stato %s  Nives %s" % [t / 60.0, b.vita, b.stato, P()])
		var h: Vector2 = b.testa
		var sopra: bool = h.y < b.suolo - 4.0
		if b.stato in ["corsa", "salto", "emersione", "gonfio", "rientro"] and not b.aperta:
			# a sfera il contatto non fa male: si rotola via dalla testa
			_rilascia_tutto(["rotola", "destra", "sinistra"])
			Input.action_press("rotola")
			var via := "sinistra" if h.x > nives.global_position.x else "destra"
			if nives.global_position.x < b.x_sinistra + 2.0 * U:
				via = "destra"
			elif nives.global_position.x > b.x_destra - 2.0 * U:
				via = "sinistra"
			Input.action_release("destra" if via == "sinistra" else "sinistra")
			Input.action_press(via)
		elif b.aperta and sopra:
			if Input.is_action_pressed("rotola"):
				_rilascia_tutto([])
			if Partita.arma != "rosa":
				Partita.arma = "rosa"
				Partita.cambiato.emit()
			_mira_a(h)
		elif b.stato == "sputo" and sopra:
			if Input.is_action_pressed("rotola"):
				_rilascia_tutto([])
			if Partita.arma != "fascio":
				Partita.arma = "fascio"
				Partita.cambiato.emit()
			_mira_a(h)
		else:
			_rilascia_tutto([])
		await physics_frame
	_rilascia_tutto([])
	if is_instance_valid(b) and not b._vinto:
		print("   (lo scontro dura troppo: chiuso a mano)")
		b.vita = 1
		b.aperta = true
		b.ferisci(5, true, b.testa)
	print("   boss finito dopo %.1f s" % (t / 60.0))


func _mira_a(p: Vector2) -> void:
	var d := p - (nives.global_position + Vector2(0, -1.0 * U))
	var dirs := []
	if absf(d.x) > 0.38 * d.length():
		dirs.append("destra" if d.x > 0 else "sinistra")
	if d.y < -0.38 * d.length():
		dirs.append("su")
	for a in ["destra", "sinistra", "su", "giu"]:
		if a in dirs:
			Input.action_press(a)
		else:
			Input.action_release(a)
	Input.action_press("mira_ferma")
	Input.action_press("sparo")


func _mira_verso_creatura() -> void:
	var meglio: Node2D = null
	for c in get_nodes_in_group("creatura"):
		if c.attivo and c.global_position.distance_to(nives.global_position) < 9.0 * U:
			meglio = c
	if meglio:
		_mira_a(meglio.global_position + Vector2(0, -10))
	else:
		_rilascia_tutto([])


func _trave_vicina() -> float:
	var m := INF
	for c in liv.get_children():
		if c.get("larga") != null and c is Area2D:
			var dx: float = c.global_position.x - nives.global_position.x
			if dx > -1.8 * U:
				m = minf(m, dx)
	return m


func _aspetta_getto(x: float) -> void:
	var s: Node2D = null
	for c in liv.get_children():
		if c.has_method("attivo") and c.get("spinta_sfera") != null and absf(c.global_position.x / U - x) < 1.0:
			s = c
	for i in 400:
		if not s.attivo():
			break
		await physics_frame
	for i in 400:
		await physics_frame
		if s.attivo():
			return


## Corre verso destra fino a x, saltando da sola quando sbatte contro un gradino.
func _corri_fino(x: float) -> void:
	Input.action_press("destra")
	var fermo := 0
	for i in 1800:
		if P().x >= x:
			break
		fermo = fermo + 1 if absf(nives.velocity.x) < 20.0 and nives.is_on_floor() else 0
		if fermo > 4:
			fermo = 0
			await _salta(20)
		await physics_frame
	Input.action_release("destra")


func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _rilascia_tutto(tranne: Array) -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		if not a in tranne:
			Input.action_release(a)


func _taglio(p: Vector2) -> void:
	_rilascia_tutto([])
	await _dissolvi(1.0, 18)
	if nives.raccolta and nives.puo_alzarsi():
		nives._alzati()
	nives.global_position = Vector2(p.x * U, -p.y * U)
	nives.velocity = Vector2.ZERO
	nives.velocita_rotola = 0.0
	nives.punto_ripartenza = nives.global_position
	liv.camera.global_position = nives.global_position
	liv.camera.reset_smoothing()
	await _attendi(4)
	await _dissolvi(0.0, 18)


func _dissolvi(a: float, frame: int) -> void:
	var da := _nero.color.a
	for i in frame:
		_nero.color.a = lerpf(da, a, float(i + 1) / frame)
		await physics_frame


func _fino_a(x: float) -> void:
	for i in 900:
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


func _mira(dir: String, frame: int) -> void:
	Input.action_press("mira_ferma")
	Input.action_press(dir)
	Input.action_press("sparo")
	await _attendi(frame)
	Input.action_release(dir)
	Input.action_release("mira_ferma")


func _premi(a: String) -> void:
	Input.action_press(a)
	await _attendi(3)
	Input.action_release(a)


func _salta(frame: int) -> void:
	Input.action_press("salto")
	await _attendi(frame)
	Input.action_release("salto")


func _salto_doppio(frame: int) -> void:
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
