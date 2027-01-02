extends SceneTree
## Foto di punti del livello 1 in /tmp/liv_*.jpg (serve xvfb):
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_livello.gd [x,y x,y ...]
func _initialize():
	var liv = load(OS.get_environment("SCENA") if OS.get_environment("SCENA") != "" else "res://scenes/livello1.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	var punti := []
	for a in OS.get_cmdline_user_args():
		var p = a.split(",")
		punti.append(Vector2(float(p[0]), float(p[1])))
	if punti.is_empty():
		punti = [Vector2(-7, 0), Vector2(40, 3), Vector2(170, 2), Vector2(230, 6), Vector2(245.5, -25), Vector2(305, -3), Vector2(360, -12), Vector2(400, -14), Vector2(500, -12), Vector2(600, -10), Vector2(676, 3), Vector2(700, 23)]
	var k := 0
	for p in punti:
		if OS.get_environment("FERMA") != "":
			liv.nives.process_mode = Node.PROCESS_MODE_DISABLED
		liv.nives.global_position = Vector2(p.x * 29, -p.y * 29 - 2)
		liv.nives.velocity = Vector2.ZERO
		liv.nives.punto_ripartenza = liv.nives.global_position
		liv.camera.global_position = liv.nives.global_position
		liv.camera.reset_smoothing()
		for i in 45: await physics_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		img.save_jpg("/tmp/liv_%02d.jpg" % k, 0.85)
		k += 1
	quit()
