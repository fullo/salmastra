extends SceneTree
## Partita dimostrativa guidata da script, per il video del gameplay.
## Mostra il titolo, un passaggio per zona (con stacchi in dissolvenza) e lo scontro intero col Paguro.
## Nives non può perdere vite (l'energia non scende sotto 30), tutto il resto è il gioco vero.
##   xvfb-run godot --path . --rendering-driver opengl3 --write-movie /tmp/video/salmastra.avi --fixed-fps 60 -s tests/video.gd

const U := 29.0
var gioco: Node
var liv: Node2D
var nives: CharacterBody2D
var _nero: ColorRect
var _salto := 0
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
	# PARTE=boss: solo lo stage del Paguro (per il video del bioma intero); PARTE=1: solo il livello 1
	var parte := OS.get_environment("PARTE")
	if parte == "boss":
		Partita.nuova_partita()
		gioco._vai_allo_stage(gioco.sequenza().find("res://scenes/stage_boss_a.tscn"))
		root.get_node("/root/Suoni").musica("salina")
		await _attendi(4)
		liv = gioco.livello
		nives = liv.nives
		await _dissolvi(0.0, 40)
		await _stage_boss()
		return
	liv = gioco.livello
	nives = liv.nives
	await _dissolvi(0.0, 40)
	await _attendi(150)  # titolo
	await _premi("salto")
	await _attendi(60)

	# 1. L'approdo: corsa, spari, la cassa della Rosa, la duna in discesa rotolando
	Input.action_press("destra")
	await _attendi(20)
	Input.action_press("sparo")
	await _fino_a(6.5)
	Input.action_release("destra")
	await _mira("su", 40)  # apre la cassa sopra la testa
	Input.action_press("destra")
	await _fino_a(10.5)
	await _salta(18)
	await _fino_a(31.0)
	Input.action_release("sparo")
	await _fino_a(43.0)
	Input.action_press("rotola")
	await _attendi(150)
	Input.action_release("rotola")
	Input.action_press("sparo")
	await _attendi(90)
	Input.action_release("sparo")
	Input.action_release("destra")

	print("zona 1 fatta ", P())
	# il primo segreto: lo scrigno sulla coffa, primo pezzo della Torcia
	await _taglio(Vector2(39.6, 6.6))
	await _attendi(30)
	Input.action_press("destra")
	await _fino_a(41.6)
	Input.action_release("destra")
	await _attendi(110)
	# 2. Il cimitero di navi: si sale sulla prua, colpo a terra sul ponte marcio, fuori rotolando
	await _taglio(Vector2(158, -2.9))
	Input.action_press("destra")
	Input.action_press("sparo")
	await _fino_a(164.5)
	await _salta(16)
	await _fino_a(177.5)
	Input.action_release("destra")
	Input.action_release("sparo")
	await _attendi(10)
	print("  prima del colpo a terra ", P())
	await _colpo_a_terra()
	print("  dopo il colpo a terra ", P())
	Input.action_press("sparo")
	await _attendi(40)
	Input.action_release("sparo")
	Input.action_press("rotola"); Input.action_press("destra")
	await _attendi(110)
	Input.action_release("rotola")
	Input.action_press("sparo")
	await _attendi(60)
	Input.action_release("sparo"); Input.action_release("destra")

	print("zona 2 fatta ", P())
	# secondo segreto in fondo al pozzo della Clementina
	await _taglio(Vector2(237.5, -29.9))
	Input.action_press("destra")
	await _fino_a(240.9)
	Input.action_release("destra")
	await _attendi(100)
	# la parete della rupe luccica: la Rosa la sbriciola, dietro c'è il terzo segreto
	await _taglio(Vector2(296.5, -2.9))
	nives.verso = 1
	Input.action_press("sparo")
	await _attendi(80)
	Input.action_release("sparo")
	Input.action_press("destra")
	await _fino_a(306.5)
	Input.action_release("destra")
	await _attendi(130)
	print("segreti ", Partita.segreti_livello.keys(), " Torcia: ", Partita.possiede("fascio"))
	# 3. Le miniere al buio: la Torcia fa luce e attira le falene
	await _taglio(Vector2(352, -11.9))
	_arma("fascio")
	Input.action_press("destra")
	Input.action_press("sparo")
	await _fino_a(378.0)
	Input.action_release("sparo")
	Input.action_press("rotola")
	await _fino_a(394.0)
	Input.action_release("rotola")
	Input.action_press("sparo")
	await _fino_a(412.0)
	Input.action_release("sparo"); Input.action_release("destra")
	Partita.arma = "rosa"
	Partita.livelli_armi["rosa"] = 2
	Partita.cambiato.emit()
	await _taglio(Vector2(418.5, -13.9))
	nives.verso = 1
	Input.action_press("giu"); await _attendi(2); Input.action_press("sparo"); await _attendi(3)
	Input.action_release("sparo"); Input.action_release("giu")
	await _tieni(["sinistra"], 30)
	await _attendi(110)
	Input.action_press("destra"); Input.action_press("sparo")
	await _attendi(150)
	Input.action_release("destra"); Input.action_release("sparo")

	print("zona 3 fatta ", P())
	# 4. Le dune del vento: tempesta, slancio sul crepaccio, il Verme, la Corazza
	await _taglio(Vector2(477, -2.9))
	liv.tempesta.set("_t", 21.0)
	Input.action_press("rotola"); Input.action_press("destra")
	for i in 360:
		await physics_frame
		if P().x > 528.0 and nives.is_on_floor():
			break
	Input.action_release("rotola")
	Input.action_press("sparo")
	await _attendi(120)
	Input.action_release("sparo"); Input.action_release("destra")
	await _taglio(Vector2(633, -9.9))
	liv.tempesta.set("_t", 0.0)
	Partita.livelli_armi["rosa"] = 3
	Input.action_press("destra"); Input.action_press("sparo")
	await _fino_a(637.0)
	Input.action_release("destra")
	await _attendi(60)
	Input.action_release("sparo")
	# colpo a terra vicino alla Corazza: lo scudo si strappa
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
	await _attendi(150)
	Input.action_release("sparo")

	print("zona 4 fatta ", P(), " corazza: ", liv.get_children().filter(func(c): return c.get("specie") == "corazza").map(func(c): return [c.vita, c.con_scudo]))
	# 5. La torre del faro: la spirale fino al pianerottolo
	await _taglio(Vector2(654, -9.9))
	await _sali_torre()
	Input.action_press("destra")
	if P().y < 22.5:
		await _salta(20)
	Input.action_press("sparo")
	await _fino_a(684.0)
	Input.action_release("sparo")
	await _fino_a(690.0)
	Input.action_release("destra")
	print("torre fatta ", P())

	# La Sentinella di Sale, poi la porta della lanterna
	await _sentinella()
	Input.action_press("destra")
	await _fino_a(713.5)
	Input.action_release("destra")
	await _attendi(330)  # schermata di livello superato
	if parte == "1":
		await _dissolvi(1.0, 60)
		return
	# il livello 1 si collega direttamente allo stage del boss (in mezzo ci sono i livelli 2 e 3)
	gioco._vai_allo_stage(gioco.sequenza().find("res://scenes/stage_boss_a.tscn"))
	await _attendi(20)
	liv = gioco.livello
	nives = liv.nives
	await _attendi(60)
	await _stage_boss()


func _stage_boss() -> void:
	# Lo stage del boss: il Paguro della Lente
	Input.action_press("destra")
	await _fino_a(717.0)
	Input.action_release("destra")
	print("davanti al boss ", P(), " boss ", liv.boss)
	await _scontro()
	await _attendi(420)  # il faro si accende, poi la schermata finale
	await _dissolvi(1.0, 60)


## La Sentinella: colpo a terra vicino per strapparle lo scudo, poi spari finché è senza.
func _sentinella() -> void:
	var t := 0
	await _attendi(30)
	var s: Node2D = liv.sentinella
	while is_instance_valid(s) and s.attivo and t < 60 * 120:
		t += 1
		_rilascia_tutto([])
		var sx: float = s.global_position.x / U
		var x := P().x
		if s.con_scudo and s._stato != "scudo_strappato":
			if absf(x - (sx - 3.0)) > 0.5:
				Input.action_press("destra" if sx - 3.0 > x else "sinistra")
			else:
				await _colpo_a_terra()
				continue
		else:
			var meta: float = sx - 6.0
			if absf(x - meta) > 1.0:
				Input.action_press("destra" if meta > x else "sinistra")
			else:
				_mira_verso(sx, false)
		await physics_frame
	_rilascia_tutto([])
	print("   Sentinella finita dopo %.1f s" % (t / 60.0), " valida ", is_instance_valid(s), " ", s.attivo if is_instance_valid(s) else "-", " vita ", s.vita if is_instance_valid(s) else -1, " stato ", Partita.stato, " comb ", liv.combattimento)
	await _attendi(90)


# --- Lo scontro col boss: un giocatore automatico semplice ------------------------

func _scontro() -> void:
	var b: Node2D = liv.boss
	var t := 0
	var fase_vista := 0
	while is_instance_valid(b) and not b._vinto and t < 60 * 240:
		t += 1
		if b.fase != fase_vista or t % 600 == 0:
			fase_vista = b.fase
			print("   boss: %.1f s  fase %d  vita %d  stato %s  Nives %s" % [t / 60.0, b.fase, b.vita, b.stato, P()])
		_rilascia_tutto(["salto"])
		var bx: float = b.global_position.x / U
		var x := P().x
		match b.fase:
			1:
				if b.stato in ["carica", "chela"] and b._t > 0.4:
					Input.action_press("rotola")  # in forma raccolta il contatto non fa male
				elif b.lente_aperta:
					# sotto tiro: a circa 3 unità dalla lente, mira in diagonale verso l'alto
					var meta: float = bx + (3.2 if x > bx else -3.2)
					meta = clampf(meta, liv.ARENA_X0 + 1.0, liv.ARENA_X1 - 1.0)
					if absf(x - meta) > 0.6:
						Input.action_press("destra" if meta > x else "sinistra")
					else:
						_mira_verso(bx, true)
				elif b.corpo_vulnerabile:
					var meta: float = bx + (5.0 if x > bx else -5.0)
					meta = clampf(meta, liv.ARENA_X0 + 1.0, liv.ARENA_X1 - 1.0)
					if absf(x - meta) > 1.0:
						Input.action_press("destra" if meta > x else "sinistra")
					else:
						_mira_verso(bx, false)
				else:
					# tiene le distanze dal paguro
					var meta: float = liv.ARENA_X0 + 3.0 if bx > (liv.ARENA_X0 + liv.ARENA_X1) * 0.5 else liv.ARENA_X1 - 3.0
					if absf(x - meta) > 1.0:
						Input.action_press("destra" if meta > x else "sinistra")
			2:
				var ancora := _ancora()
				if b.stato == "onda" and b._t > 0.3 and nives.is_on_floor() and _onda_vicina():
					Input.action_press("salto")
				elif ancora:
					var ax: float = ancora.global_position.x / U
					var meta: float = ax - 3.5 if x < ax else ax + 3.5
					if absf(x - meta) > 0.8:
						Input.action_press("destra" if meta > x else "sinistra")
					else:
						_mira_verso(ax, false)
				elif b.stato == "falene":
					# con la Torcia in diagonale sulla lente: le falene seguono la luce e ci scoppiano sopra
					_arma("fascio")
					var lx: float = b.lente_globale().x / U
					var alto: float = -b.lente_globale().y / U - 24.0
					var meta: float = lx - alto
					if absf(x - meta) > 0.4:
						Input.action_press("destra" if meta > x else "sinistra")
					else:
						_mira_verso(lx, true)
				elif b.lente_aperta:
					_arma("rosa")
					var lx: float = b.lente_globale().x / U
					var meta: float = lx - 4.0 if x < lx else lx + 4.0
					if absf(x - meta) > 0.8:
						Input.action_press("destra" if meta > x else "sinistra")
					else:
						_mira_verso(lx, true)
			3:
				_arma("rosa")
				# riparo: dietro il pilastro, dalla parte opposta al paguro
				var riparo: float = liv.ARENA_X0 + 13.0 if b._lato > 0.0 else liv.ARENA_X0 + 8.0
				if b.stato == "appiglio":
					var lx: float = b.lente_globale().x / U
					if absf(x - lx) > 0.5:
						Input.action_press("destra" if lx > x else "sinistra")
					else:
						await _colpo_a_terra()
				elif b.stato == "raggio":
					# la lente si carica: dietro il pilastro
					if absf(x - riparo) > 0.4:
						Input.action_press("destra" if riparo > x else "sinistra")
				else:
					var lx: float = b.lente_globale().x / U
					var meta: float = lx - 5.6 * b._lato
					if b.stato in ["balzo", "corda", "atterraggio"]:
						meta = x  # aspetta che atterri
					if absf(x - meta) > 0.6:
						Input.action_press("destra" if meta > x else "sinistra")
					elif b.lente_aperta:
						_mira_verso(lx, true)
		# davanti a un ostacolo (i pilastri) salta
		if _salto <= 0 and nives.is_on_floor() and nives.is_on_wall() and (Input.is_action_pressed("destra") or Input.is_action_pressed("sinistra")) and not Input.is_action_pressed("mira_ferma"):
			Input.action_press("salto")
			_salto = 20
		elif _salto > 0:
			_salto -= 1
		elif Input.is_action_pressed("salto") and nives.is_on_floor() and b.stato != "onda":
			Input.action_release("salto")
		if _salto == 1:
			Input.action_release("salto")
		await physics_frame
	_rilascia_tutto([])
	print("   boss finito dopo %.1f s, vinto=%s" % [t / 60.0, b._vinto if is_instance_valid(b) else "?"])


func _arma(nome: String) -> void:
	if Partita.arma != nome and Partita.possiede(nome):
		Partita.arma = nome
		Partita.cambiato.emit()


func _mira_verso(bx: float, in_alto: bool) -> void:
	Input.action_press("mira_ferma")
	Input.action_press("destra" if bx > P().x else "sinistra")
	if in_alto:
		Input.action_press("su")
	Input.action_press("sparo")


func _ancora() -> Node:
	for n in root.find_children("*", "Area2D", true, false):
		if n.get("parte") == "ancora" and is_instance_valid(n):
			return n
	return null


func _onda_vicina() -> bool:
	for p in get_nodes_in_group("proiettile_nemico"):
		if p.get("aspetto") == "onda" and absf(p.global_position.x - nives.global_position.x) < 2.2 * U:
			return true
	return false


func _rilascia_tutto(tranne: Array) -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		if not a in tranne:
			Input.action_release(a)


# --- Utilità ---------------------------------------------------------------

func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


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


func _sali_torre() -> void:
	var lato := "destra"
	for giro in 4:
		Input.action_press(lato)
		await _fino_a(694.0 if lato == "destra" else 660.5)
		Input.action_release(lato)
		await _salto_doppio(20)
		await _attendi(30)
		lato = "sinistra" if lato == "destra" else "destra"
	await _vai_a(660.0)
	await _salta(20)
	await _attendi(40)
	Input.action_press("destra")
	await _salta(20)
	await _attendi(60)
	Input.action_release("destra")


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame
