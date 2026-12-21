extends SceneTree
## Clip ravvicinata di un nemico del livello 2 della montagna, per giudicare come si muove.
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/clip_nemico.gd -- specie x [fotogrammi] [nives_dx|-] [ferma]
## Con "ferma" la camera non segue il nemico (si vede se i piedi strisciano sul terreno).
## Fotogrammi PNG in /tmp/clip_<specie>/ (zoom 3x, camera sul nemico). Nives resta ferma e
## invulnerabile a nives_dx unità dal nemico (lontana, se non indicato).
func _initialize():
	var arg := OS.get_cmdline_user_args()
	var specie: String = arg[0] if arg.size() > 0 else "manutentore"
	var x: float = float(arg[1]) if arg.size() > 1 else 380.0
	var n: int = int(arg[2]) if arg.size() > 2 else 420
	var liv = load("res://scenes/b_livello2.tscn").instantiate()
	root.add_child(liv)
	for i in 10: await physics_frame
	var m: Node2D = null
	var migliore := INF
	if specie == "boss":
		# la Cabina Madre: Nives entra nell'arena, la camera sta ferma sull'arena intera
		liv.nives.global_position = Vector2(x * 29.0, -13.1 * 29.0)
		for i in 30: await physics_frame
		m = get_first_node_in_group("boss")
	for c in get_nodes_in_group("creatura"):
		var dist := absf(c.global_position.x / 29.0 - x)
		if c.get("specie") == specie and dist < migliore:
			m = c
			migliore = dist
	if m == null:
		print("nessun ", specie)
		quit()
		return
	if specie == "boss":
		pass
	elif arg.size() > 3 and arg[3] != "-":
		liv.nives.global_position = m.global_position + Vector2(float(arg[3]) * 29.0, -4)
	else:
		liv.nives.global_position = Vector2(m.global_position.x, -80 * 29)
		liv.nives.set_physics_process(false)
	var cam := Camera2D.new()
	cam.zoom = Vector2(1, 1) if specie == "boss" else Vector2(3, 3)
	liv.add_child(cam)
	cam.make_current()
	var cartella := "/tmp/clip_" + specie
	DirAccess.make_dir_recursive_absolute(cartella)
	for k in n:
		liv.nives.set("_invulnerabile", 0.5)
		if specie == "boss":
			cam.global_position = Vector2(409 * 29.0, -17 * 29.0)
		elif is_instance_valid(m) and (k == 0 or arg.size() < 5):
			cam.global_position = m.global_position + Vector2(0, -20 if m.get("specie") == "rocchetto" else 10)
		await physics_frame
		root.get_viewport().get_texture().get_image().save_png(cartella + "/f%03d.png" % k)
	quit()
