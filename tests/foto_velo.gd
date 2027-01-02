extends SceneTree
## Foto del velo d'ombra: spento, e mentre si scioglie. FUORI=<cartella> STAGE=<scena> xvfb-run -a godot --path .
##   --rendering-driver opengl3 --resolution 1280x720 -s tests/foto_velo.gd

const U := 29.0


func _initialize() -> void:
	await process_frame
	var partita: Node = root.get_node("/root/Partita")
	for nome in OS.get_environment("STAGE").split(","):
		partita.nuova_partita()
		var liv: Node2D = load("res://scenes/%s.tscn" % nome).instantiate()
		root.add_child(liv)
		await _attendi(4)
		for c in get_nodes_in_group("creatura"):
			c.queue_free()
		var velo: Node2D = get_nodes_in_group("velo")[0]
		liv.nives.global_position = velo.global_position + Vector2(-5.5, -1.0) * U
		await _attendi(100)
		_scatta(nome + "_senza")
		partita.armi_possedute.append("fascio")
		partita.arma = "fascio"
		Input.action_press("destra")
		await _attendi(3)
		Input.action_release("destra")
		Input.action_press("sparo")
		for i in 90:
			await process_frame
			if velo.aperto:
				break
		await _attendi(14)
		_scatta(nome + "_torcia")
		Input.action_release("sparo")
		liv.queue_free()
		await process_frame
	quit()


func _attendi(n: int) -> void:
	for i in n:
		await process_frame


func _scatta(nome: String) -> void:
	root.get_texture().get_image().save_png(OS.get_environment("FUORI").path_join(nome + ".png"))
