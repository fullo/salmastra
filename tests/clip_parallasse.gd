extends SceneTree
## Brevi riprese per giudicare il movimento dell'inquadratura (docs: parallasse). SCENA = salti, salita, corsa, torre o cielo
## (Nives ferma: si guardano le nuvole) o faro (l'interno del faro, senza niente davanti).
##   SCENA=salti xvfb-run godot --path . --rendering-driver opengl3 --write-movie /tmp/salti.avi --fixed-fps 60 -s tests/clip_parallasse.gd
## Stampa a ogni passo la posizione di Nives e dell'inquadratura.
const U := 29.0
var liv: Node
var nives: CharacterBody2D
var n := 0

func passi(quanti: int) -> void:
	for i in quanti:
		await physics_frame
		togli_mostri()
		n += 1
		print("P %d %.1f %.1f %.1f %.1f" % [n, nives.global_position.x, nives.global_position.y, liv.camera.get_screen_center_position().x, liv.camera.get_screen_center_position().y])

## Anche quelli che compaiono strada facendo: un colpo ricevuto cambierebbe il percorso fra una ripresa e l'altra.
func togli_mostri() -> void:
	for c in get_nodes_in_group("creatura"):
		c.queue_free()

func salta(tenuto := 20, doppio := false) -> void:
	Input.action_press("salto")
	await passi(tenuto)
	Input.action_release("salto")
	if doppio:
		await passi(3)
		Input.action_press("salto")
		await passi(20)
		Input.action_release("salto")

func _initialize():
	var scena := OS.get_environment("SCENA")
	liv = load("res://scenes/livello1.tscn").instantiate()
	root.add_child(liv)
	await physics_frame
	nives = liv.nives
	togli_mostri()
	var x := {"salti": 255.5, "salita": 198.5, "corsa": 104.0, "torre": 661.0, "cielo": 104.0, "faro": 104.0}[scena] as float
	nives.global_position = Vector2(x * U, (3.0 if scena != "torre" else 9.0) * U - 2)
	liv.camera.global_position = nives.global_position + Vector2(0, -46)
	for i in 50:
		await physics_frame
		togli_mostri()
	match scena:
		"salti":
			for k in 2:
				await salta()
				await passi(65)
			await salta(20, true)
			await passi(60)
			Input.action_press("destra")
			for k in 2:
				await passi(8)
				await salta()
				await passi(32)
			Input.action_release("destra")
			await passi(30)
		"salita":  # tre relitti uno sopra l'altro, poi giù
			for meta in [202.2, 203.9, 206.2]:
				Input.action_press("destra")
				while nives.global_position.x < meta * U:
					await passi(1)
				Input.action_release("destra")
				await passi(25)
				await salta(28)
				await passi(40)
			Input.action_press("sinistra")
			await passi(90)
			Input.action_release("sinistra")
			await passi(40)
		"cielo", "faro":
			if scena == "faro":
				liv.visible = false
				liv.set_process(false)
				liv.sfondo.interno(1.0)
			await passi(1080 if scena == "cielo" else 1200)
		"torre":  # su per la prima rampa, due salti, e giù
			Input.action_press("destra")
			await passi(150)
			Input.action_release("destra")
			await passi(20)
			for k in 2:
				await salta()
				await passi(45)
			Input.action_press("sinistra")
			await passi(110)
			Input.action_release("sinistra")
			await passi(20)
		"corsa":
			Input.action_press("destra")
			await passi(95)
			Input.action_release("destra")
			await passi(20)
			Input.action_press("sinistra")
			await passi(95)
			Input.action_release("sinistra")
			await passi(20)
	print("FERITE %d" % nives.colpi_subiti)
	quit()
