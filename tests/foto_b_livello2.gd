extends SceneTree
## Foto di punti del livello 2 della montagna in /tmp/b2_*.jpg (serve xvfb):
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_b_livello2.gd [x,y x,y ...]
func _initialize():
	var liv = load("res://scenes/b_livello2.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	var punti := []
	for a in OS.get_cmdline_user_args():
		var p = a.split(",")
		punti.append(Vector2(float(p[0]), float(p[1])))
	if punti.is_empty():
		punti = [Vector2(-7, 0), Vector2(24, 5), Vector2(42, 10), Vector2(56, 15), Vector2(80, 18), Vector2(105, 20), Vector2(130, 6), Vector2(150, 4), Vector2(172, 6), Vector2(195, 12), Vector2(218, 12), Vector2(240, 12), Vector2(268, 9), Vector2(300, 14), Vector2(325, 8), Vector2(350, 4), Vector2(375, 13), Vector2(405, 13)]
	var k := 0
	for p in punti:
		liv.nives.global_position = Vector2(p.x * 29, -p.y * 29 - 2)
		liv.nives.velocity = Vector2.ZERO
		liv.nives.punto_ripartenza = liv.nives.global_position
		liv.camera.global_position = liv.nives.global_position
		liv.camera.reset_smoothing()
		for i in 45: await physics_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		img.save_jpg("/tmp/b2_%02d.jpg" % k, 0.85)
		k += 1
	quit()
