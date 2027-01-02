extends SceneTree
## Foto di punti del livello 3 del bioma C in /tmp/c3_*.jpg (serve xvfb). 
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_c_livello3.gd [x,y[,b] ...]
func _initialize():
	var liv = load("res://scenes/c_livello3.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	var punti := []
	for a in OS.get_cmdline_user_args():
		punti.append(a.split(","))
	if punti.is_empty():
		for p in ["-3,0", "21,0", "45,0", "66,3", "88,3", "112,3", "128,3", "140,-1", "149,3", "174,-4", "196,-4", "214,-4", "230,3", "245,0", "264,0", "292,4", "310,4", "327,4.6", "347,5.2", "385,-2", "408,-2", "431,0.4", "463,1", "494,-1"]:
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
		img.save_jpg("/tmp/c3_%02d.jpg" % k, 0.85)
		k += 1
	quit()
