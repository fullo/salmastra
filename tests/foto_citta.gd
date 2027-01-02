extends SceneTree
## Foto del campo di prova delle parti comuni del bioma E in /tmp/e_*.png (serve xvfb).
func _initialize():
	var liv = load("res://tests/campo_citta.gd").new()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	var Partita = root.get_node("/root/Partita")
	Partita.armi_possedute = ["calamita"]
	Partita.arma = "calamita"
	var punti := [[-6, 0, 60, []], [8, 0, 70, ["rotola", "destra"]], [31, 0, 80, []], [46, 0, 75, []], [64, 2, 40, []], [83, 4, 65, []], [114, 4, 60, []], [97, 4, 40, ["sparo"]]]
	var k := 0
	for p in punti:
		liv.nives.global_position = Vector2(p[0] * 29.0, -p[1] * 29.0 - 2)
		liv.nives.velocity = Vector2.ZERO
		liv.nives._invulnerabile = 5.0
		liv.camera.global_position = liv.nives.global_position
		liv.camera.reset_smoothing()
		for t in p[3]: Input.action_press(t)
		for i in p[2]: await physics_frame
		liv.nives._invulnerabile = 0.0
		await process_frame
		await process_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/e_%d.png" % k)
		for t in p[3]: Input.action_release(t)
		k += 1
	quit()
