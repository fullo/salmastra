extends SceneTree
## Partita dimostrativa del livello 3, guidata da script, per il video del gameplay.
## Titolo, un passaggio per zona (con stacchi in dissolvenza), una bufera vera e lo scontro intero
## con la Manta della tempesta. Nives non può perdere vite (l'energia non scende sotto 60).
##   xvfb-run godot --path . --rendering-driver opengl3 --write-movie /tmp/video3/l3.avi --fixed-fps 30 -s tests/video3.gd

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
	# si parte direttamente dal livello 3 della sequenza degli stage
	await process_frame
	await process_frame
	gioco.scena_livello = "res://scenes/livello3.tscn"
	gioco.set("_stage", gioco.sequenza().find("res://scenes/livello3.tscn"))
	gioco._carica_livello()
	gioco._mostra_titolo()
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
	liv = gioco.livello
	nives = liv.nives
	await _dissolvi(0.0, 40)
	await _attendi(120)  # titolo
	await _premi("pausa")
	await _attendi(30)

	# 1. Il margine della tempesta: corsa, il primo fanale, Velaio e Razza
	Input.action_press("destra")
	Input.action_press("sparo")
	await _fino_a(15.2)
	Input.action_release("destra")
	await _mira("su", 30)  # accende il fanale
	Input.action_press("destra")
	Input.action_press("sparo")
	await _fino_a(39.0)
	await _attendi(1)
	await _fino_a(58.0)
	Input.action_press("rotola")
	await _attendi(90)
	Input.action_release("rotola")
	await _fino_a(99.6)
	await _salta(20)
	await _attendi(40)
	Input.action_release("destra")
	Input.action_release("sparo")
	# arriva la bufera: il velo di sabbia, il vento, e Nives che avanza raccolta a sfera
	liv.bufera.set("_t", liv.bufera.CALMA - 0.5)
	liv.bufera.verso = 1.0  # all'avviso si gira: contro
	await _attendi(150)
	Input.action_press("destra")
	await _attendi(70)
	Input.action_press("rotola")
	await _attendi(110)
	Input.action_release("rotola")
	Input.action_press("sparo")
	await _attendi(60)
	Input.action_release("sparo")
	Input.action_release("destra")
	print("zona 1 fatta ", P())

	# 2. La flotta arenata: nave A, ponte marcio, stiva al riparo, fuori rotolando
	await _taglio(Vector2(152, -1.9))
	liv.bufera.set("_t", 2.0)
	liv.bufera.intensita = 0.0
	Input.action_press("destra")
	Input.action_press("sparo")
	await _fino_a(177.5)
	Input.action_release("destra")
	Input.action_release("sparo")
	await _colpo_a_terra()
	Input.action_press("sparo")
	await _attendi(40)
	Input.action_release("sparo")
	Input.action_press("rotola"); Input.action_press("destra")
	await _attendi(110)
	Input.action_release("rotola")
	Input.action_press("sparo")
	await _fino_a(203.0)
	Input.action_release("destra")
	Input.action_release("sparo")
	for x in [204.0, 206.2, 208.8, 211.2]:
		await _vai_a(x)
		await _salta(20); await _attendi(30)
	Input.action_press("destra")
	Input.action_press("sparo")
	await _salta(20)
	await _fino_a(226.0)
	Input.action_release("destra")
	await _mira("su", 40)
	Input.action_release("sparo")
	print("zona 2 fatta ", P())

	# 3. Il ponte di catene, con la bufera in arrivo
	await _taglio(Vector2(347, -0.9))
	liv.bufera.set("_t", 1.0)
	liv.bufera.intensita = 0.0
	for i in 6:
		Input.action_press("destra")
		Input.action_press("sparo")
		for k in 400:
			await physics_frame
			if _bordo_davanti():
				break
		await _salta(18)
		for k in 90:
			await physics_frame
			if nives.is_on_floor():
				break
		Input.action_release("destra")
		await _attendi(4)
	Input.action_release("sparo")
	# sull'isola del salvataggio arriva la bufera: si aspetta al riparo dal salto
	liv.bufera.set("_t", liv.bufera.CALMA - 0.5)
	await _attendi(240)
	print("zona 3 fatta ", P())

	# 4. L'ammiraglia: sartiame e cassero
	await _taglio(Vector2(496, -1.9))
	liv.bufera.set("_t", 1.0)
	liv.bufera.intensita = 0.0
	for x in [499.5, 502.3, 505.8]:
		await _vai_a(x)
		await _salta(20); await _attendi(30)
	Input.action_press("destra")
	Input.action_press("sparo")
	await _salta(20)
	await _fino_a(531.5)
	Input.action_release("destra")
	Input.action_release("sparo")
	for x in [531.5, 534.3, 537.3]:
		await _vai_a(x)
		await _salta(20); await _attendi(30)
	Input.action_press("destra")
	await _salta(20)
	Input.action_press("sparo")
	await _fino_a(562.0)
	Input.action_release("sparo")
	await _fino_a(569.0)
	Input.action_release("destra")
	print("davanti alla Manta ", P(), " boss ", liv.boss)
	await _scontro()
	await _attendi(200)
	await _dissolvi(1.0, 40)


# --- Lo scontro: un giocatore automatico semplice ---------------------------------

func _scontro() -> void:
	var m: Node2D = liv.boss
	Partita.livelli_armi["rosa"] = 3
	Partita.arma = "rosa"
	var t := 0
	while is_instance_valid(m) and m.stato != "sconfitta" and t < 60 * 120:
		t += 1
		if t % 300 == 0:
			print("   manta: %.1f s  vita %d  stato %s  Nives %s" % [t / 60.0, m.vita, m.stato, P()])
		if m.stato == "radente":
			# raccolta a sfera, ferma: ci passa sopra
			_rilascia_tutto(["rotola"])
			Input.action_press("rotola")
		elif m.branchie_aperte:
			Input.action_release("rotola")
			if nives.raccolta:
				await physics_frame
				continue
			# si mette sotto le branchie, un po' di lato, e spara in diagonale
			var b: Vector2 = m.branchie_globali()
			var lato := -1.0 if nives.global_position.x < b.x else 1.0
			var meta := b.x + lato * 2.6 * U
			meta = clampf(meta, (liv.ARENA_X0 + 1.0) * U, (liv.ARENA_X1 - 1.0) * U)
			var dx := meta - nives.global_position.x
			if absf(dx) > 0.6 * U:
				Input.action_release("mira_ferma"); Input.action_release("su")
				Input.action_press("destra" if dx > 0 else "sinistra")
				Input.action_release("sinistra" if dx > 0 else "destra")
				Input.action_press("sparo")
			else:
				Input.action_release("destra"); Input.action_release("sinistra")
				Input.action_press("mira_ferma")
				Input.action_press("su")
				Input.action_press("destra" if lato < 0 else "sinistra")
				Input.action_release("sinistra" if lato < 0 else "destra")
				Input.action_press("sparo")
		else:
			_rilascia_tutto([])
			# aspetta al centro, dietro il parapetto
			var dx := 577.5 * U - nives.global_position.x
			if absf(dx) > 0.5 * U:
				Input.action_press("destra" if dx > 0 else "sinistra")
		await physics_frame
	_rilascia_tutto([])
	print("   Manta finita dopo %.1f s, stato %s" % [t / 60.0, m.stato if is_instance_valid(m) else "?"])


func _bordo_davanti() -> bool:
	var spazio := nives.get_world_2d().direct_space_state
	var davanti := nives.global_position + Vector2(0.9 * U, -4)
	var q := PhysicsRayQueryParameters2D.create(davanti, davanti + Vector2(0, 30), 1)
	return spazio.intersect_ray(q).is_empty()


func _rilascia_tutto(tranne: Array) -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		if not a in tranne:
			Input.action_release(a)


# --- Utilità ---------------------------------------------------------------

func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _taglio(p: Vector2) -> void:
	_rilascia_tutto([])
	Partita.arma = "rosa"  # i segreti cambiano l'arma in mano: per la dimostrazione si torna alla Rosa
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


func _mira(dir: String, frame: int) -> void:
	Input.action_press("mira_ferma")
	Input.action_press(dir)
	Input.action_press("sparo")
	await _attendi(frame)
	Input.action_release(dir)
	Input.action_release("mira_ferma")
	Input.action_release("sparo")


func _premi(a: String) -> void:
	Input.action_press(a)
	await _attendi(3)
	Input.action_release(a)


func _salta(frame: int) -> void:
	Input.action_press("salto")
	await _attendi(frame)
	Input.action_release("salto")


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
