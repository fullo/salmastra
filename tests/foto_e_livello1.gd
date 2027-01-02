extends SceneTree
## Foto di punti del livello 1 del bioma E in /tmp/e1_*.jpg (serve xvfb).
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_e_livello1.gd [-- x,y ...]
func _initialize():
	var liv = load("res://scenes/e_livello1.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	var punti := []
	for a in OS.get_cmdline_user_args():
		punti.append(a.split(","))
	if punti.is_empty():
		for p in ["-8,0","22,2.5","46,0","59,2.6","55,-1.2","89,3.4","113,3.4","132,3.4","152,3.4","167,6","170,2.2","199,2","218,3.6","233,4.2","250,4","270,9.6","277,10.6","295,6.6","304,3.4","311,12.6","326,12.6","347,9","362,10.6","376,10.4"]:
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
		root.get_viewport().get_texture().get_image().save_png("/tmp/e1_%02d.png" % k)
		k += 1
	quit()
