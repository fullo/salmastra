extends SceneTree
## Foto di punti del livello 3 del bioma E in /tmp/e3_*.jpg (serve xvfb).
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_e_livello3.gd [x,y ...]
func _initialize():
	var liv = load("res://scenes/e_livello3.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	var punti := []
	for a in OS.get_cmdline_user_args():
		punti.append(a.split(","))
	if punti.is_empty():
		for p in ["-3,0","19,0","38,0","50,0","64,1","88,3","112,3","130,3","147,3","158,3","170,8","186,3","207,3","222,9","235,4","245,8","268,9","288,7.4","302,13","330,6","345,6","358,6","374,6.4","386,6","394,6","406,0","420,6","440,14","448,14","456,23","440,33","477,23","497,21","530,-1"]:
			punti.append(p.split(","))
	var k := 0
	for p in punti:
		liv.nives.global_position = Vector2(float(p[0]) * 29, -float(p[1]) * 29 - 2)
		liv.nives.velocity = Vector2.ZERO
		liv.nives.punto_ripartenza = liv.nives.global_position
		liv.camera.global_position = liv.nives.global_position
		liv.camera.reset_smoothing()
		for i in 45: await physics_frame
		root.get_node("/root/Partita").energia = 50.0
		root.get_viewport().get_texture().get_image().save_jpg("/tmp/e3_%02d.jpg" % k, 0.85)
		k += 1
	quit()
