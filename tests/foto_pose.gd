extends SceneTree
## Foto delle pose di tiro di Nives con i colpi in volo, in /tmp/pose_*.png (serve xvfb):
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_pose.gd
func _initialize():
	var liv = load("res://scenes/livello1.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	var n = liv.nives
	var pose = [["su"], ["mira_ferma", "su", "destra"], ["destra", "su"], ["giu"], ["su", "salto"], ["giu", "salto"], ["destra"], ["giu"]]
	for k in pose.size():
		for a in ["su", "giu", "destra", "salto", "sparo", "mira_ferma"]: Input.action_release(a)
		root.get_node("/root/Partita").arma = "dischi" if k == 7 else "rosa"
		n.global_position = Vector2(-7 * 29, -2)
		n.velocity = Vector2.ZERO
		for i in 40: await physics_frame
		if "salto" in pose[k]:
			Input.action_press("salto")
			for i in 10: await physics_frame
		for a in pose[k]: Input.action_press(a)
		Input.action_press("sparo")
		for i in 22: await physics_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		var c = n.get_global_transform_with_canvas().origin
		img.get_region(Rect2i(clampi(int(c.x) - 80, 0, 480), clampi(int(c.y) - 130, 0, 200), 160, 160)).save_png("/tmp/pose_%d.png" % k)
	quit()
