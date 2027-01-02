extends SceneTree
## Foto di punti del livello 1 del bioma C in /tmp/c1_*.jpg (serve xvfb).
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_c_livello1.gd [-- x,y ...]
func _initialize():
	var liv = load("res://scenes/c_livello1.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	var punti := []
	for a in OS.get_cmdline_user_args():
		punti.append(a.split(","))
	if punti.is_empty():
		for p in ["-7,0", "12,0", "34,-3", "45,0.5", "58,0.5", "76,0.5", "86,3.6", "92,11", "120,-5", "135,-1.5", "163,-1", "190,-1.5", "222,-10", "234,-6.2", "254,-10", "268,-10", "285,-10", "318,-3", "334,0", "362,0", "372,-4", "400,4"]:
			punti.append(p.split(","))
	var k := 0
	for p in punti:
		liv.nives.global_position = Vector2(float(p[0]) * 29, -float(p[1]) * 29 - 2)
		liv.nives.velocity = Vector2.ZERO
		liv.nives.punto_ripartenza = liv.nives.global_position
		liv.nives._invulnerabile = 5.0
		liv.camera.global_position = liv.nives.global_position
		liv.camera.reset_smoothing()
		for c in get_nodes_in_group("risonante"):
			if absf(c.global_position.x - liv.nives.global_position.x) < 200: c.risuona()
		for i in 47: await physics_frame
		liv.nives._invulnerabile = 0.0
		await process_frame
		await process_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/c1_%02d.png" % k)
		k += 1
	quit()
