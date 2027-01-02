extends SceneTree
## Foto di punti del livello 2 della città riemersa in /tmp/e2_*.jpg (serve xvfb):
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_e_livello2.gd [x,y x,y ...]
## Con l'argomento "boss" fotografa invece lo scontro col Siluro, una volta per stato.
func _initialize():
	var liv = load("res://scenes/e_livello2.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	root.get_node("/root/Partita").process_mode = Node.PROCESS_MODE_DISABLED
	if "boss" in OS.get_cmdline_user_args():
		await _boss(liv)
		quit()
		return
	var punti := []
	for a in OS.get_cmdline_user_args():
		var p = a.split(",")
		punti.append(Vector2(float(p[0]), float(p[1])))
	if punti.is_empty():
		punti = [Vector2(-6, 0), Vector2(10, 0), Vector2(24, 5.4), Vector2(43, 5.4), Vector2(54, 5.4), Vector2(45, -0.2), Vector2(76, 5.4), Vector2(99, 8), Vector2(103, 16.6), Vector2(117, 9.4), Vector2(133, 13.2), Vector2(143, 19.4), Vector2(158, 6), Vector2(167, 16), Vector2(187, 11), Vector2(188, 2), Vector2(202, 14.6), Vector2(221, 7), Vector2(232, 7), Vector2(241, 17), Vector2(254, 17), Vector2(267, 13), Vector2(280, 7.6), Vector2(288, 13), Vector2(314, 15), Vector2(420, 0)]
	var k := 0
	for p in punti:
		liv.nives.global_position = Vector2(p.x * 29, -p.y * 29 - 2)
		liv.nives.velocity = Vector2.ZERO
		liv.nives.punto_ripartenza = liv.nives.global_position
		liv.camera.global_position = liv.nives.global_position
		liv.camera.reset_smoothing()
		for i in 45: await physics_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		img.save_jpg("/tmp/e2_%02d.jpg" % k, 0.85)
		k += 1
	quit()


func _boss(liv) -> void:
	liv.nives.global_position = Vector2(326 * 29, -15 * 29 - 2)
	liv.camera.reset_smoothing()
	var k := 0
	var prima := ""
	for i in 60 * 40:
		await physics_frame
		liv.nives._invulnerabile = 9.0
		if not is_instance_valid(liv.boss) or liv.boss._t < liv.boss._durata * 0.55:
			continue
		var ora: String = "%d%s" % [liv.boss._mosse, liv.boss.stato]
		if ora == prima or liv.boss.stato in ["dorme", "pausa"]:
			continue
		prima = ora
		liv.nives.visible = true
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_jpg("/tmp/e2_%02d.jpg" % k, 0.85)
		k += 1
		if k == 24:
			return
