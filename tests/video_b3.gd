extends SceneTree
## Partita dimostrativa del livello 3 del bioma B («La Cresta Bianca»), guidata da script, per il video.
## Titolo, un passaggio per zona (con stacchi in dissolvenza), la fuga dalla valanga e lo scontro
## intero con la Salamandra di Brina, poi la discesa finale. Nives non può perdere vite.
##   xvfb-run godot --path . --rendering-driver opengl3 --write-movie /tmp/vb3/b3.avi --fixed-fps 60 -s tests/video_b3.gd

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
	gioco.scena_livello = "res://scenes/b_livello3.tscn"
	gioco.set("_stage", gioco.sequenza().find("res://scenes/b_livello3.tscn"))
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
	preload("res://tests/senza_velo.gd").togli(liv)
	nives = liv.nives
	await _dissolvi(0.0, 40)
	await _attendi(100)
	await _premi("salto")
	await _attendi(30)
	# 1. Il crinale: saliscendi, Slittoni, la prima lastra e il Mantice
	await _corri_fino(110.0, true)
	print("zona 1 ", P())
	# 2. Le cornici che cedono
	await _taglio(Vector2(119, 0))
	await _corri_fino(149.0, true)
	await _taglio(Vector2(169, 4))
	await _corri_fino(218.0, true)
	print("zona 2 ", P())
	# 3. Le lastre: si sale a gradini e si scende scivolando
	await _taglio(Vector2(281, 4.2))
	await _corri_fino(334.0, true)
	print("zona 3 ", P())
	# 4. La valanga: raccolta a sfera giù per il pendio
	await _taglio(Vector2(353, 0.5))
	Input.action_press("destra")
	await _attendi(20)
	Input.action_press("rotola")
	var salto := false
	for i in 1200:
		await physics_frame
		if not salto and P().x > 421.5:
			salto = true
			await _salta(4)
		if P().x > 480:
			break
	Input.action_release("rotola")
	await _attendi(60)
	Input.action_release("destra")
	await _attendi(60)
	print("zona 4 ", P())
	# 5. La discesa fino all'ultima sella, poi lo scontro
	await _taglio(Vector2(500.5, -27.6))
	await _corri_fino(552.0, true)
	for i in 120:
		await physics_frame
		if liv.combattimento:
			break
	print("davanti alla Salamandra ", P(), " boss ", liv.boss)
	await _scontro()
	await _attendi(160)
	Input.action_press("destra")
	for i in 900:
		await physics_frame
		if Partita.stato == Partita.Stato.VINTO:
			break
	Input.action_release("destra")
	await _attendi(200)
	await _dissolvi(1.0, 40)


## Corre a destra fino a x saltando vuoti e muri, sparando se sparo è vero.
func _corri_fino(x: float, sparo := false) -> void:
	Input.action_press("destra")
	if sparo:
		Input.action_press("sparo")
	var ferma := 0
	var ultima := P().x
	for i in 3000:
		await physics_frame
		if P().x >= x:
			break
		if nives.is_on_floor() and (_bordo_davanti() or _muro_davanti() or ferma > 20):
			await _salto_lungo()
			ferma = 0
		ferma = ferma + 1 if absf(P().x - ultima) < 0.01 else 0
		ultima = P().x
	Input.action_release("destra")
	Input.action_release("sparo")
	await _attendi(10)


func _salto_lungo() -> void:
	Input.action_press("salto")
	await _attendi(22)
	Input.action_release("salto")
	for i in 30:
		await physics_frame
		if nives.is_on_floor():
			return
		if nives.velocity.y > -2.0 * U:
			break
	if not nives.is_on_floor() and (_vuoto_sotto() or _muro_davanti()):
		Input.action_press("su")
		Input.action_press("salto")
		await _attendi(3)
		Input.action_release("salto")
		Input.action_release("su")


func _bordo_davanti() -> bool:
	var spazio := nives.get_world_2d().direct_space_state
	var davanti := nives.global_position + Vector2(0.55 * U, -4)
	var q := PhysicsRayQueryParameters2D.create(davanti, davanti + Vector2(0, 40), 1)
	return spazio.intersect_ray(q).is_empty()


func _muro_davanti() -> bool:
	var spazio := nives.get_world_2d().direct_space_state
	var da := nives.global_position + Vector2(0, -20)
	var q := PhysicsRayQueryParameters2D.create(da, da + Vector2(1.1 * U, 0), 1)
	var r := spazio.intersect_ray(q)
	return not r.is_empty() and absf(r["normal"].x) > 0.8


func _vuoto_sotto() -> bool:
	var spazio := nives.get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(nives.global_position, nives.global_position + Vector2(0, 4.0 * U), 1)
	return spazio.intersect_ray(q).is_empty()


# --- Lo scontro: un giocatore automatico semplice ---------------------------------

func _scontro() -> void:
	var b: Node2D = liv.boss
	Partita.livelli_armi["rosa"] = 3
	Partita.arma = "rosa"
	var t := 0
	while is_instance_valid(b) and b.stato != "sconfitta" and t < 60 * 240:
		t += 1
		if t % 300 == 0:
			print("   salamandra: %.1f s  vita %d  stato %s  Nives %s" % [t / 60.0, b.vita, b.stato, P()])
		var sacco: Vector2 = b.sacco_globale()
		var centro: float = (b.x_sinistra + b.x_destra) * 0.5
		var meta: float
		if b.stato == "parete":
			meta = sacco.x + signf(centro - sacco.x) * 6.0 * U
		else:
			meta = b.bocca().x + b.get("_dir") * 7.2 * U
		# lontano dai segni dei blocchi in arrivo
		for s in b.get("_segni"):
			if absf(meta - s[0]) < 1.3 * U:
				meta = s[0] + (2.0 * U if meta < centro else -2.0 * U)
		meta = clampf(meta, b.x_sinistra + 0.8 * U, b.x_destra - 0.8 * U)
		# le onde d'urto si saltano
		var onda := false
		for o in b.get("_onde"):
			if absf(o[0] - nives.global_position.x) < 1.6 * U and signf(nives.global_position.x - o[0]) == o[1]:
				onda = true
		if onda and nives.is_on_floor():
			_rilascia_tutto([])
			await _salta(14)
			continue
		var dx := meta - nives.global_position.x
		if absf(dx) > 0.7 * U:
			_rilascia_tutto(["sparo"])
			Input.action_press("destra" if dx > 0 else "sinistra")
			Input.action_press("sparo")
		else:
			_rilascia_tutto(["sparo"])
			var d := sacco - (nives.global_position + Vector2(0, -30))
			Input.action_press("mira_ferma")
			Input.action_press("destra" if d.x > 0 else "sinistra")
			if d.y < -1.2 * U and absf(d.y) > absf(d.x) * 0.35:
				Input.action_press("su")
			Input.action_press("sparo")
		await physics_frame
	_rilascia_tutto([])
	print("   Salamandra finita dopo %.1f s, stato %s" % [t / 60.0, b.stato if is_instance_valid(b) else "?"])


func _rilascia_tutto(tranne: Array) -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		if not a in tranne:
			Input.action_release(a)


# --- Utilità ---------------------------------------------------------------

func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _taglio(p: Vector2) -> void:
	_rilascia_tutto([])
	Partita.arma = "rosa"
	if is_instance_valid(liv.valanga) and not liv.valanga.finita:
		liv.valanga.azzera()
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
