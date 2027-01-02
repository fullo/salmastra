extends SceneTree
## Foto del campo di prova delle parti comuni del bioma D in /tmp/d_*.png (serve xvfb).
func _initialize():
	var liv = load("res://tests/campo_deserto.gd").new()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	var punti := [["-9", "0", ""], ["20", "0", ""], ["38", "0", "vento"], ["66", "2.5", ""], ["100", "4", ""], ["114", "4", "folgore"]]
	var k := 0
	for p in punti:
		liv.nives.global_position = Vector2(float(p[0]) * 29, -float(p[1]) * 29 - 2)
		liv.nives.velocity = Vector2.ZERO
		liv.nives._invulnerabile = 5.0
		liv.camera.global_position = liv.nives.global_position
		liv.camera.reset_smoothing()
		if p[2] == "vento": liv.raffiche._t = 6.5
		if p[2] == "folgore":
			Input.action_press("sparo")
			root.get_node("/root/Partita").armi_possedute = ["folgore"]
			root.get_node("/root/Partita").arma = "folgore"
		for i in 47: await physics_frame
		liv.nives._invulnerabile = 0.0
		await process_frame
		await process_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/d_%d.png" % k)
		k += 1
	quit()
