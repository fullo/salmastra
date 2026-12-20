extends SceneTree
## Scatta 5 foto della zona di prova in /tmp (serve una scheda video o xvfb):
##   godot --path . --fixed-fps 60 -s tests/foto.gd
func _initialize():
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10: await process_frame
	var n = main.nives
	var punti = [Vector3(2,0.05,0), Vector3(44,-5.95,0), Vector3(66,-3,0), Vector3(95,4,0), Vector3(118,-3.15,0)]
	var k = 0
	for p in punti:
		n.global_position = p
		n.velocity = Vector3.ZERO
		if k == 1: Input.action_press("rotola"); Input.action_press("sparo")
		if k == 2: Input.action_release("rotola")
		if k == 4: Input.action_press("sparo"); Input.action_press("su"); Input.action_press("destra")
		for i in 90: await physics_frame
		print(k, " ", n.global_position, " cam ", root.get_viewport().get_camera_3d().global_position)
		var img: Image = root.get_viewport().get_texture().get_image()
		img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
		img.save_jpg("/tmp/foto_%d.jpg" % k, 0.9)
		k += 1
	quit()
