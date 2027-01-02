extends SceneTree
## Foto di punti del livello 2 del deserto di vetro in /tmp/d2_*.jpg (serve xvfb):
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_d_livello2.gd [x,y x,y ...]
func _initialize():
	var liv = load("res://scenes/d_livello2.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	root.get_node("/root/Partita").process_mode = Node.PROCESS_MODE_DISABLED
	var punti := []
	for a in OS.get_cmdline_user_args():
		var p = a.split(",")
		punti.append(Vector2(float(p[0]), float(p[1])))
	if punti.is_empty():
		punti = [Vector2(-9, 0), Vector2(9, 0), Vector2(27, 2.4), Vector2(35, 2.4), Vector2(54, 2.4), Vector2(68, 8), Vector2(77, 3.6), Vector2(90, 3.6), Vector2(99, 12.2), Vector2(113, 1), Vector2(137, 5), Vector2(132, -3.2), Vector2(153, 7), Vector2(166, 7), Vector2(177, 19.6), Vector2(188, 17.2), Vector2(200, 14.4), Vector2(219, 11.5), Vector2(241, 8), Vector2(255, 8), Vector2(271, 8), Vector2(279, 8), Vector2(289, 12.2), Vector2(311, 14.6), Vector2(320, 15), Vector2(425, 0), Vector2(340, 15)]
	var k := 0
	for p in punti:
		liv.nives.global_position = Vector2(p.x * 29, -p.y * 29 - 2)
		liv.nives.velocity = Vector2.ZERO
		liv.nives.punto_ripartenza = liv.nives.global_position
		liv.camera.global_position = liv.nives.global_position
		liv.camera.reset_smoothing()
		for i in 45: await physics_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		img.save_jpg("/tmp/d2_%02d.jpg" % k, 0.85)
		k += 1
	quit()
