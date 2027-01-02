extends SceneTree
## Foto di punti del livello 1 del bioma D in /tmp/d1_*.jpg (serve xvfb).
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_d_livello1.gd [-- x,y ...]
func _initialize():
	var liv = load("res://scenes/d_livello1.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	var punti := []
	for a in OS.get_cmdline_user_args():
		punti.append(a.split(","))
	if punti.is_empty():
		for p in ["-9,0", "20,0", "38,-1.5", "54,-3", "78,0", "104,0", "120,0", "142,2.2", "160,1", "192,1", "211,1.6", "219,2.2", "242,4.2", "249,6.9", "264,6.9", "279,-2", "291,-5", "316,-5", "331,-5", "348,-5", "353,-9", "359,-5", "374,-1.5", "390,-1.2"]:
			punti.append(p.split(","))
	var k := 0
	for p in punti:
		liv.nives.global_position = Vector2(float(p[0]) * 29, -float(p[1]) * 29 - 2)
		liv.nives.velocity = Vector2.ZERO
		liv.nives.punto_ripartenza = liv.nives.global_position
		liv.nives._invulnerabile = 5.0
		liv.camera.global_position = liv.nives.global_position
		liv.camera.reset_smoothing()
		for i in 47: await physics_frame
		liv.nives._invulnerabile = 0.0
		await process_frame
		await process_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/d1_%02d.png" % k)
		k += 1
	quit()
