extends SceneTree
## Partita dimostrativa del livello 2 della montagna («Le Teleferiche»), guidata da script, per il
## video del gameplay. Un passaggio per zona (con stacchi in dissolvenza) e lo scontro intero con la
## Cabina Madre. Nives non può perdere vite (l'energia non scende sotto 60); il resto è il gioco vero.
##   xvfb-run godot --path . --rendering-driver opengl3 --write-movie /tmp/video_b2/b2.avi --fixed-fps 60 -s tests/video_b2.gd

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


var _protetta := true  # nel percorso i colpi non la spingono giù dai vagoni; nello scontro sì


func _salvagente() -> void:
	if _protetta and nives and is_instance_valid(nives):
		nives.set("_invulnerabile", 0.5)
	if Partita.stato == Partita.Stato.GIOCO:
		Partita.energia = maxf(Partita.energia, 60.0)
		Partita.tempo = maxf(Partita.tempo, 600.0)


func _dimostrazione() -> void:
	await _attendi(10)
	Partita.nuova_partita()
	gioco._vai_allo_stage(gioco.sequenza().find("res://scenes/b_livello2.tscn"))
	await _attendi(4)
	liv = gioco.livello
	nives = liv.nives
	liv.camera.global_position = nives.global_position + Vector2(0, -46)
	liv.camera.reset_smoothing()
	await _dissolvi(0.0, 40)
	await _attendi(60)

	# 1. La stazione di valle: il rocchetto, la rampa, il pilone, la prima cabina, la discesa
	Input.action_press("destra")
	await _fino_a(1.5)
	Input.action_release("destra")
	await _spara_alle_creature(150)
	await _corri_fino(41.0)
	await _vai_a(42.0)
	for i in 5:
		await _salta(20)
		await _attendi(28)
	Input.action_press("destra")
	await _attendi(30)
	Input.action_release("destra")
	print("pilone ", P())
	await _corri_fino(64.6)
	print("bordo ", P())
	var cabina: Node2D = liv.vagoni[0]
	await _aspetta_vagone(cabina, 67.4)
	await _salto_lungo_verso(67.6)
	await _aspetta_vagone(cabina, 93.4)
	Input.action_press("destra")
	await _salta(16)
	await _fino_a(100.0)
	Input.action_release("destra")
	await _attendi(30)
	print("discesa ", P())
	await _a_sfera_e_salta(127.6)
	print("zona 1 fatta ", P())
	await _attendi(40)

	# 2. Le funi sospese: la cabina, il pilone, le benne sotto il manutentore, il pianale
	await _taglio(Vector2(153.0, 4.1))
	var cabina2: Node2D = liv.vagoni[1]
	await _aspetta_vagone(cabina2, 156.0)
	await _salto_lungo_verso(156.2)
	print("cabina2 ", P(), " ", cabina2.global_position / U)
	await _aspetta_vagone(cabina2, 175.6)
	Input.action_press("destra")
	await _salta(10)
	await _attendi(30)
	Input.action_release("destra")
	print("pinnacolo ", P())
	await _vai_a(180.0)
	for i in 3:
		await _salta(20)
		await _attendi(28)
	print("cima pilone ", P(), " colpi ", nives.colpi_subiti)
	await _spara_alle_creature(150)
	await _vai_a(181.2)
	for i in range(2, 7):
		await _salto_lungo_verso(liv.vagoni[i].global_position.x / U)
		print("benna ", i, " ", P())
		await _attendi(8)
	await _salto_lungo_verso(216.0)
	print("dopo ultima benna ", P(), " colpi ", nives.colpi_subiti)
	print("pinnacolo2 ", P())
	await _vai_a(220.5)
	var pianale: Node2D = liv.vagoni[8]
	await _aspetta_vagone(pianale, 225.6)
	await _salto_lungo_verso(225.6)
	print("su pianale ", P(), " ", pianale.global_position / U)
	await _attendi(20)
	await _vai_a(pianale.global_position.x / U)
	await _spara_alle_creature_finche(func(): return pianale.global_position.x / U < 257.5)
	_rilascia_tutto([])
	print("in fondo ", P(), " ", pianale.global_position / U)
	await _aspetta_vagone(pianale, 258.0)
	Input.action_press("destra")
	await _salta(16)
	await _attendi(40)
	Input.action_release("destra")
	print("zona 2 fatta ", P())

	# 3. Le creste del vento: la raffica, le guglie, la seconda discesa, l'ultimo pilone
	await _corri_fino(286.0)
	await _spara_alle_creature(90)
	var y1: float = P().y
	await _aspetta_calma()
	Input.action_press("destra")
	for bordo in [292.6, 298.0, 304.0]:
		await _fino_a(bordo)
		await _salta(20)
		await _a_terra()
	Input.action_release("destra")
	await _spara_alle_creature(90)
	print("guglie fatte ", P())
	await _vai_a(317.0)
	await _a_sfera_e_salta(334.2)
	print("dopo seconda discesa ", P())
	await _attendi(20)
	await _spara_alle_creature(150)
	print("prima del pilone ", P(), " colpi ", nives.colpi_subiti)
	await _vai_a(363.0)
	await _aspetta_inizio_calma()
	await _vai_a(365.0)
	for i in 5:
		await _salta(18)
		await _attendi(22)
	Input.action_press("destra")
	await _salta(20)
	await _attendi(30)
	Input.action_release("destra")
	await _spara_alle_creature(120)
	print("zona 3 fatta ", P(), " ", y1)
	Input.action_press("destra")
	await _fino_a(402.0)
	Input.action_release("destra")
	await _attendi(20)
	print("davanti al boss ", P(), " ", liv.boss)
	_protetta = false
	await _scontro()
	await _attendi(330)
	await _dissolvi(1.0, 60)


# --- Lo scontro con la Cabina Madre: un giocatore automatico semplice -----------------------

func _scontro() -> void:
	var b: Node2D = liv.boss
	if b == null:
		return
	var t := 0
	while is_instance_valid(b) and not b._vinto and t < 60 * 120:
		t += 1
		if t % 300 == 0:
			print("   boss: %.1f s  vita %d  stato %s  Nives %s" % [t / 60.0, b.vita, b.stato, P()])
		var masso := _masso_vicino()
		if b.stato in ["pendolo_carica", "pendolo"]:
			# a sfera sotto le braccia
			_rilascia_tutto(["rotola"])
			Input.action_press("rotola")
		elif masso != null and nives.is_on_floor() and absf(masso.global_position.x - nives.global_position.x) < 2.6 * U:
			_rilascia_tutto([])
			Input.action_press("salto")
		elif b.aperta:
			if Input.is_action_pressed("rotola"):
				_rilascia_tutto([])
			Input.action_release("salto")
			# sotto la porta aperta si spara dritto in su, nel nucleo
			var c: Vector2 = b.centro() + Vector2(b.NUCLEO_X, 0.1 * U)
			var dx: float = c.x - nives.global_position.x
			if absf(dx) > 0.35 * U:
				Input.action_release("mira_ferma")
				Input.action_release("sparo")
				Input.action_release("su")
				var lato := "destra" if dx > 0 else "sinistra"
				Input.action_release("destra" if lato == "sinistra" else "sinistra")
				Input.action_press(lato)
			else:
				_mira_a(c)
		else:
			_rilascia_tutto(["rotola"] if b.stato == "intontita" else [])
			Input.action_release("rotola")
			Input.action_release("salto")
			# si tiene lontana dal punto dove cadrà la benna
			if b.stato == "benna_scuote" and absf(nives.global_position.x - b.position.x) < 2.0 * U:
				Input.action_press("sinistra" if b.position.x > (b.x_sinistra + b.x_destra) * 0.5 else "destra")
		await physics_frame
	_rilascia_tutto([])
	if is_instance_valid(b) and not b._vinto:
		print("   (lo scontro dura troppo: chiuso a mano)")
		b.vita = 1
		b.aperta = true
		b.ferisci(5, true, b.centro())
	print("   boss finito dopo %.1f s" % (t / 60.0))


func _masso_vicino() -> Node2D:
	for m in get_nodes_in_group("masso_boss"):
		if signf(nives.global_position.x - m.global_position.x) == m.verso:
			return m
	return null


func _spara_alle_creature(frame: int) -> void:
	for i in frame:
		_mira_verso_creatura()
		await physics_frame
	_rilascia_tutto([])


func _spara_alle_creature_finche(cond: Callable) -> void:
	for i in 1200:
		if not cond.call():
			break
		_mira_verso_creatura()
		await physics_frame
	_rilascia_tutto([])


func _aspetta_calma() -> void:
	for i in 900:
		if liv.raffiche.fase == "calma" and liv.raffiche.intensita < 0.05:
			return
		await physics_frame


## Aspetta che la raffica finisca: la calma intera basta per scalare un pilone.
func _aspetta_inizio_calma() -> void:
	for i in 900:
		if liv.raffiche.fase != "calma":
			break
		await physics_frame
	for i in 900:
		if liv.raffiche.fase == "calma":
			return
		await physics_frame


func _a_sfera_e_salta(x_salto: float) -> void:
	Input.action_press("rotola")
	await _attendi(4)
	Input.action_press("destra")
	for i in 900:
		if P().x >= x_salto and nives.is_on_floor():
			break
		await physics_frame
	await _salta(20)
	await _a_terra()
	Input.action_release("destra")
	Input.action_release("rotola")
	await _attendi(30)


func _salto_lungo_verso(x: float) -> void:
	var lato := "destra" if x > P().x else "sinistra"
	Input.action_press(lato)
	await _attendi(3)
	await _salta(20)
	for i in 80:
		if absf(P().x - x) < 0.3:
			break
		await physics_frame
	Input.action_release(lato)
	await _a_terra()


func _aspetta_vagone(v: Node2D, x: float) -> void:
	for i in 1500:
		if absf(v.global_position.x / U - x) < 0.25:
			return
		await physics_frame


func _a_terra() -> void:
	await _attendi(4)
	for i in 120:
		if nives.is_on_floor():
			return
		await physics_frame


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
