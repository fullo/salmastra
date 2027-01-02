extends SceneTree
## Foto di punti del livello 2 della grotta in /tmp/c2_*.jpg (serve xvfb):
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_c_livello2.gd [x,y x,y ...]
func _initialize():
	var liv = load("res://scenes/c_livello2.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	root.get_node("/root/Partita").process_mode = Node.PROCESS_MODE_DISABLED
	var punti := []
	for a in OS.get_cmdline_user_args():
		var p = a.split(",")
		punti.append(Vector2(float(p[0]), float(p[1])))
	if punti.is_empty():
		punti = [Vector2(-9, 0), Vector2(12, 0), Vector2(27, 5.5), Vector2(40, 5.5), Vector2(55, 6.5), Vector2(66, 2), Vector2(78, 2), Vector2(97, 6), Vector2(113, 2), Vector2(127.4, 6.6), Vector2(141.8, 9.6), Vector2(157, 10), Vector2(168, 16), Vector2(180, 21.5), Vector2(200, 18), Vector2(222, 14), Vector2(240, 9), Vector2(253, 9), Vector2(268, 9), Vector2(279, 9), Vector2(291, 13.2), Vector2(312.6, 15.4), Vector2(322, 16), Vector2(430, 0), Vector2(340, 16)]
	var k := 0
	for p in punti:
		liv.nives.global_position = Vector2(p.x * 29, -p.y * 29 - 2)
		liv.nives.velocity = Vector2.ZERO
		liv.nives.punto_ripartenza = liv.nives.global_position
		liv.camera.global_position = liv.nives.global_position
		liv.camera.reset_smoothing()
		for i in 45: await physics_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		img.save_jpg("/tmp/c2_%02d.jpg" % k, 0.85)
		k += 1
	quit()
