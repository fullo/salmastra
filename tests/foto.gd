extends SceneTree
## Scatta 5 foto della zona di prova in /tmp (serve una scheda video o xvfb):
##   godot --path . --fixed-fps 60 -s tests/foto.gd
func _initialize():
	var main = load("res://scenes/palestra.tscn").instantiate()
	root.add_child(main)
	for i in 10: await physics_frame
	var n = main.nives
	var punti = [Vector2(3, 0.05), Vector2(44, -5.95), Vector2(66, -3), Vector2(95, 4), Vector2(118, -3.15)]
	var k = 0
	for p in punti:
		n.global_position = Vector2(p.x * 29, -p.y * 29)
		n.velocity = Vector2.ZERO
		Input.action_release("sparo"); Input.action_release("su"); Input.action_release("destra")
		if k == 0: Input.action_press("sparo")
		if k == 1: Input.action_press("rotola")
		if k == 2: Input.action_release("rotola")
		if k == 4: Input.action_press("sparo"); Input.action_press("su"); Input.action_press("destra")
		for i in 50: await physics_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
		img.save_jpg("/tmp/foto_%d.jpg" % k, 0.9)
		k += 1
	quit()
