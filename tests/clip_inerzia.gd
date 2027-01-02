extends SceneTree
## Ripresa dell'inerzia a terra, con gli stessi tasti in ogni modalità (MODALITA=normale|difficile). Una tacca verticale
## color ambra segna dove si lascia o si inverte il tasto; in alto i tasti premuti.
##   xvfb-run godot --path . --rendering-driver opengl3 --write-movie /tmp/inerzia.avi --fixed-fps 60 -s tests/clip_inerzia.gd
const U := 29.0
var nives: CharacterBody2D
var liv: Node
var tacca: Line2D
var scritta: Label


func _initialize() -> void:
	liv = load("res://scenes/livello1.tscn").instantiate()
	root.add_child(liv)
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.queue_free()
	await _attendi(30)
	nives = liv.nives
	liv.hud.visible = false
	tacca = Line2D.new()
	tacca.width = 2.0
	tacca.default_color = Color(1.0, 0.75, 0.3)
	tacca.z_index = 50
	liv.add_child(tacca)
	var strato := CanvasLayer.new()
	strato.layer = 20
	root.add_child(strato)
	scritta = Label.new()
	scritta.position = Vector2(0, 100)
	scritta.size = Vector2(640, 20)
	scritta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scritta.add_theme_color_override("font_outline_color", Color.BLACK)
	scritta.add_theme_constant_override("outline_size", 6)
	strato.add_child(scritta)
	# corsa e arresto
	await _metti(-5)
	await _tieni("destra", 50, "Corre a destra")
	await _lascia("destra", "Lascia il tasto")
	# passo breve
	await _metti(0)
	for k in 3:
		await _tieni("destra", 5, "Un tocco: un passo")
		await _lascia("destra", "Lascia il tasto", 22)
	# inversione
	await _metti(-2)
	await _tieni("destra", 45, "Corre a destra")
	_segna()
	Input.action_release("destra")
	await _tieni("sinistra", 40, "Inverte a sinistra")
	_segna()
	Input.action_release("sinistra")
	await _tieni("destra", 40, "Inverte a destra")
	await _lascia("destra", "Lascia il tasto")
	# dal rotolamento
	await _metti(-5)
	Input.action_press("rotola")
	await _tieni("destra", 40, "Rotola")
	Input.action_release("rotola")
	await _lascia("destra", "Lascia i tasti")
	quit()


func _segna() -> void:
	var p := nives.global_position
	tacca.points = PackedVector2Array([p, p + Vector2(0, -70)])


func _tieni(tasto: String, n: int, testo: String) -> void:
	scritta.text = testo
	Input.action_press(tasto)
	await _attendi(n)


func _lascia(tasto: String, testo: String, n := 55) -> void:
	scritta.text = testo
	_segna()
	Input.action_release(tasto)
	await _attendi(n)


func _metti(x: float) -> void:
	scritta.text = ""
	tacca.points = PackedVector2Array()
	nives.global_position = Vector2(x, -0.05) * U
	nives.velocity = Vector2.ZERO
	nives.verso = 1
	await _attendi(35)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame
