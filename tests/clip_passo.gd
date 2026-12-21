extends SceneTree
## Clip ravvicinata, a camera ferma, di un nemico che cammina: serve a giudicare se i piedi
## strisciano sul terreno. Fotogrammi PNG in /tmp/passo_<specie>/ (zoom 3x).
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/clip_passo.gd -- scena specie x [fotogrammi]
func _initialize():
	var arg := OS.get_cmdline_user_args()
	var liv = load("res://scenes/%s.tscn" % arg[0]).instantiate()
	var specie: String = arg[1]
	var x := float(arg[2])
	var n: int = int(arg[3]) if arg.size() > 3 else 240
	root.add_child(liv)
	for i in 10: await physics_frame
	var m: Node2D = null
	var migliore := INF
	for c in get_nodes_in_group("creatura"):
		var dist := absf(c.global_position.x / 29.0 - x)
		if c.get("specie") == specie and dist < migliore:
			m = c
			migliore = dist
	if m == null:
		print("nessun ", specie)
		quit()
		return
	liv.nives.global_position = Vector2(m.global_position.x, -80 * 29)
	liv.nives.set_physics_process(false)
	var cam := Camera2D.new()
	cam.zoom = Vector2(3, 3)
	liv.add_child(cam)
	cam.make_current()
	cam.global_position = m.global_position + Vector2(0, -12)
	var cartella := "/tmp/passo_" + specie
	DirAccess.make_dir_recursive_absolute(cartella)
	for k in n:
		await physics_frame
		root.get_viewport().get_texture().get_image().save_png(cartella + "/f%03d.png" % k)
	quit()
