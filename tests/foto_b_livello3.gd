extends SceneTree
## Foto di punti del livello 3 del bioma B in /tmp/b3_*.jpg (serve xvfb). 
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_b_livello3.gd [x,y[,b] ...]
func _initialize():
	var liv = load("res://scenes/b_livello3.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	var punti := []
	for a in OS.get_cmdline_user_args():
		punti.append(a.split(","))
	if punti.is_empty():
		for p in ["-7,0", "40,1", "85,6", "135,1", "180,4", "228,9.6", "270,3", "300,9", "340,-2", "410,-12", "470,-25", "515,-31", "560,-34"]:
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
		img.save_jpg("/tmp/b3_%02d.jpg" % k, 0.85)
		k += 1
	quit()
