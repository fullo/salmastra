extends SceneTree
## Foto di punti del livello 3 in /tmp/l3_*.jpg (serve xvfb). Un punto con ",b" è fotografato in piena bufera:
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_livello3.gd [x,y[,b] ...]
func _initialize():
	var liv = load("res://scenes/livello3.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	var punti := []
	for a in OS.get_cmdline_user_args():
		punti.append(a.split(","))
	if punti.is_empty():
		for p in ["-7,0", "15,0,b", "90,-2", "180,3", "230,-2", "245,8,b", "304,-2", "360,0", "404,-2,b", "500,-2", "535,9", "570,14"]:
			punti.append(p.split(","))
	var k := 0
	for p in punti:
		var bufera: Node = liv.bufera
		bufera.set("_t", 18.0 if p.size() > 2 else 0.0)
		bufera.intensita = 1.0 if p.size() > 2 else 0.0
		liv.nives.global_position = Vector2(float(p[0]) * 29, -float(p[1]) * 29 - 2)
		liv.nives.velocity = Vector2.ZERO
		liv.nives.punto_ripartenza = liv.nives.global_position
		liv.camera.global_position = liv.nives.global_position
		liv.camera.reset_smoothing()
		for i in 45: await physics_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		img.save_jpg("/tmp/l3_%02d.jpg" % k, 0.85)
		k += 1
	quit()
