extends SceneTree
## Foto di punti del livello 2 in /tmp/liv2_*.jpg (serve xvfb):
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_livello.gd [x,y x,y ...]
func _initialize():
	var liv = load("res://scenes/livello2.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	var punti := []
	for a in OS.get_cmdline_user_args():
		var p = a.split(",")
		punti.append(Vector2(float(p[0]), float(p[1])))
	if punti.is_empty():
		punti = [Vector2(-7, 0), Vector2(18, 0.5), Vector2(42, 4), Vector2(64, 4), Vector2(80, 16), Vector2(110, 1), Vector2(150, -4), Vector2(190, -7), Vector2(256, -5), Vector2(266, 4.5), Vector2(310, 0), Vector2(345, 4.5), Vector2(358, 0), Vector2(386, 0), Vector2(410, -6)]
	var k := 0
	for p in punti:
		liv.nives.global_position = Vector2(p.x * 29, -p.y * 29 - 2)
		liv.nives.velocity = Vector2.ZERO
		liv.nives.punto_ripartenza = liv.nives.global_position
		liv.camera.global_position = liv.nives.global_position
		liv.camera.reset_smoothing()
		for i in 45: await physics_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		img.save_jpg("/tmp/liv2_%02d.jpg" % k, 0.85)
		k += 1
	quit()
