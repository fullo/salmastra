extends SceneTree
## Clip ravvicinata del manutentore che scorre sulla fune (fotogrammi in /tmp/clip_man/).
func _initialize():
	var liv = load("res://scenes/b_livello2.tscn").instantiate()
	root.add_child(liv)
	for i in 10: await physics_frame
	var m: Node2D = null
	for c in get_nodes_in_group("creatura"):
		if c.specie == "manutentore" and absf(c.global_position.x / 29.0 - 380) < 15:
			m = c
	liv.nives.global_position = Vector2(372 * 29, -60 * 29)
	liv.nives.set_physics_process(false)
	var cam := Camera2D.new()
	cam.zoom = Vector2(3, 3)
	liv.add_child(cam)
	cam.make_current()
	DirAccess.make_dir_recursive_absolute("/tmp/clip_man")
	for k in 420:
		cam.global_position = m.global_position + Vector2(0, 20)
		await physics_frame
		root.get_viewport().get_texture().get_image().save_png("/tmp/clip_man/f%03d.png" % k)
	quit()
