extends SceneTree
## Foto di punti del livello 1 del bioma B in /tmp/b1_*.jpg (serve xvfb). Un punto con ",b" è fotografato in piena bufera:
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_b_livello1.gd [x,y[,b] ...]
func _initialize():
	var liv = load("res://scenes/b_livello1.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	var punti := []
	for a in OS.get_cmdline_user_args():
		punti.append(a.split(","))
	if punti.is_empty():
		for p in ["-7,0", "40,4", "80,5", "125,4", "150,16", "205,8", "228,12", "298,17", "340,22", "384,18", "402,23", "420,25"]:
			punti.append(p.split(","))
	var k := 0
	for p in punti:
		liv.nives.global_position = Vector2(float(p[0]) * 29, -float(p[1]) * 29 - 2)
		liv.nives.velocity = Vector2.ZERO
		liv.nives.punto_ripartenza = liv.nives.global_position
		liv.camera.global_position = liv.nives.global_position
		liv.camera.reset_smoothing()
		for i in 45: await physics_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		img.save_jpg("/tmp/b1_%02d.jpg" % k, 0.85)
		k += 1
	quit()

