extends SceneTree
## Partita dimostrativa del livello 1 del bioma B («I Tornanti»), guidata da script, per il video.
## Titolo, un passaggio per zona (con stacchi in dissolvenza) e lo scontro intero con la Testuggine
## della Frana. Nives non può perdere vite (l'energia non scende sotto 60).
##   xvfb-run godot --path . --rendering-driver opengl3 --write-movie /tmp/vb1/b1.avi --fixed-fps 60 -s tests/video_b1.gd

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
	await process_frame
	await process_frame
	gioco.scena_livello = "res://scenes/b_livello1.tscn"
	gioco.set("_stage", gioco.sequenza().find("res://scenes/b_livello1.tscn"))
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
	await _premi("salto")
	await _attendi(30)
	if OS.get_environment("SOLO_BOSS") != "":
		await _taglio(Vector2(403, 23.2))
		await _scontro()
		print("DEMO boss vinto ", liv.vinto, " vita boss ", liv.boss.vita if is_instance_valid(liv.boss) else -1)
		return

	# 1. Le pendici: l'ariete, le prime salite, il segreto del cumulo, la discesa a sfera
	Input.action_press("destra")
	Input.action_press("sparo")
	await _fino_a(44.0)
	await _salta(14)
	await _fino_a(62.0)
	Input.action_release("destra")
	await _attendi(70)  # il fronte del gradino cede ai colpi
	Input.action_press("destra")
	await _fino_a(66.5)
	await _attendi(20)
	Input.action_release("destra")
	Input.action_release("sparo")
	Input.action_press("sinistra")
	await _fino_a(63.0)
	Input.action_release("sinistra")
	Input.action_press("destra")
	await _salta(16)
	await _attendi(10)
	await _fino_a(77.0)
	Input.action_press("rotola")
	await _fino_a(92.8)
	await _salta(14)
	await _attendi(40)
	Input.action_release("rotola")
	await _attendi(20)
	Input.action_release("destra")

	print("DEMO zona1 fine ", P(), " segreti ", Partita.segreti_livello.keys(), " vite ", Partita.vite)
	# 2. I tornanti: su per le rampe a zig-zag coi massi che scendono
	await _taglio(Vector2(119, 1.2))
	Partita.arma = "valanga" if Partita.possiede("valanga") else "rosa"
	Input.action_press("destra")
	Input.action_press("sparo")
	await _fino_a(138.0)
	await _salta(16)
	await _attendi(30)
	Input.action_release("destra")
	Input.action_press("sinistra")
	await _fino_a(113.0)
	await _salta(16)
	await _attendi(30)
	Input.action_release("sinistra")
	Input.action_press("destra")
	await _fino_a(160.0)
	await _attendi(60)
	Input.action_release("destra")
	Input.action_release("sparo")

	print("DEMO zona2 fine ", P())
	# 3. La frana: il ghiaione che cede e i sassi dal costone
	await _taglio(Vector2(178, 20.2))
	Input.action_press("destra")
	Input.action_press("rotola")
	await _fino_a(194.0)
	Input.action_release("rotola")
	await _attendi(8)
	await _fino_a(197.5)
	await _salta(16)
	await _fino_a(234.0)
	Input.action_press("sparo")
	await _fino_a(250.0)
	Input.action_release("destra")
	Input.action_release("sparo")

	print("DEMO zona3 fine ", P())
	# 4. Le prime creste: il ponte di corda coi gracchi
	await _taglio(Vector2(287, 17.2))
	Input.action_press("destra")
	Input.action_press("sparo")
	await _mira("su", 40)
	Input.action_press("destra")
	Input.action_press("sparo")
	await _fino_a(317.0)
	await _fino_a(343.0)
	await _fino_a(355.5)
	await _salta(18)
	await _attendi(40)
	await _fino_a(372.0)
	Input.action_release("destra")
	Input.action_release("sparo")

	print("DEMO zona4 fine ", P())
	# l'arena
	await _taglio(Vector2(403, 23.2))
	await _scontro()
	await _attendi(200)
	print("DEMO boss vinto ", liv.vinto, " vita boss ", liv.boss.vita if is_instance_valid(liv.boss) else -1)
	await _dissolvi(1.0, 40)


func _scontro() -> void:
	Partita.arma = "rosa"
	Partita.livelli_armi["rosa"] = 3
	Input.action_press("destra")
	await _fino_a(412.0)
	Input.action_release("destra")
	var boss: Node = null
	for i in 60 * 120:
		await physics_frame
		if boss == null:
			boss = liv.boss
			if boss == null:
				continue
		if liv.vinto or boss.stato == "sconfitta":
			_rilascia_tutto([])
			return
		var x := P().x
		match boss.stato:
			"chiusura", "rotola":
				Input.action_release("sparo")
				if P().y < liv.ARENA_Y0 + 3.5:
					# al riparo sul cornicione: a sinistra, salto e doppio salto
					if x > liv.ARENA_X0 + 1.8:
						Input.action_press("sinistra")
					else:
						Input.action_release("sinistra")
					if x < liv.ARENA_X0 + 3.0 and nives.is_on_floor():
						Input.action_press("salto")
					elif not nives.is_on_floor() and nives.velocity.y > -40.0:
						Input.action_press("salto")
				else:
					Input.action_release("sinistra")
					Input.action_release("salto")
			"torna":
				# risale rotolando verso destra: Nives si scansa a sinistra, dietro la palla
				Input.action_release("sparo")
				Input.action_release("mira_ferma")
				Input.action_release("salto")
				if x > boss.global_position.x / U - 3.0:
					Input.action_release("destra")
					Input.action_press("sinistra")
				else:
					Input.action_release("sinistra")
			"ribaltata", "ribalta":
				Input.action_release("salto")
				# giù dal cornicione, a destra del guscio, poi fuoco verso il cuore
				var mira_x: float = boss.global_position.x / U + 2.6
				if x < mira_x or not nives.is_on_floor():
					Input.action_release("mira_ferma")
					Input.action_release("sinistra")
					Input.action_press("destra")
				else:
					Input.action_release("destra")
					Input.action_press("mira_ferma")
					Input.action_press("sinistra")
					Input.action_press("sparo")
			_:
				Input.action_release("mira_ferma")
				Input.action_release("salto")
				Input.action_release("sinistra")
				# a metà della lastra, contro la testa
				if x < liv.ARENA_X0 + 11.0:
					Input.action_press("destra")
				elif x > liv.ARENA_X0 + 12.5:
					Input.action_release("destra")
					Input.action_press("sinistra")
				else:
					Input.action_release("destra")
				Input.action_press("sparo")
				# salta i massi che arrivano
				for m in get_nodes_in_group("masso"):
					if m.global_position.x > nives.global_position.x and m.global_position.x - nives.global_position.x < 2.2 * U and nives.is_on_floor():
						Input.action_press("salto")
				if not nives.is_on_floor() and nives.velocity.y > 0:
					Input.action_release("salto")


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
