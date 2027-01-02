extends SceneTree
## Il livello al contrario: corre a sinistra, salta se è ferma o senza terra. Segna dove non passa.
const U := 29.0
var n
func _initialize():
	var l := OS.get_cmdline_user_args()[0]
	var d = JSON.parse_string(FileAccess.get_file_as_string("/tmp/mappa/%s.json" % l))
	var liv = load("res://scenes/%s.tscn" % l).instantiate()
	root.add_child(liv)
	for i in 6: await physics_frame
	for c in get_nodes_in_group("creatura"): c.queue_free()
	var P = root.get_node("Partita")
	n = liv.nives
	var ax: float = d.fine.ARENA_X0
	var vai := func(x, y):
		n.global_position = Vector2(x * U, -(y + 1.3) * U); n.velocity = Vector2.ZERO
		var cam = root.get_viewport().get_camera_2d()
	var ref := [0.0]
	var suolo := func(x):  # il pavimento praticabile più a destra, a sinistra di x
		var m = null
		for s in d.suoli:
			if s[0] <= x and s[2] >= 2.2 and absf(s[1] - ref[0]) < 9 and (m == null or s[0] > m[0] or (s[0] == m[0] and absf(s[1] - ref[0]) < absf(m[1] - ref[0]))): m = s
		return m
	ref[0] = -34.0 if l[0] == 'b' else -1.0
	vai.call(ax - 3, suolo.call(ax - 3)[1])
	await physics_frame
	var minx := ax; var fermo := 0; var t := 0; var blocchi := []; var salto := 0; var tent := 0
	Input.action_press("sinistra")
	while minx > 2 and t < 60 * 400 and blocchi.size() < 30:
		await physics_frame
		t += 1
		P.energia = P.ENERGIA_MAX; P.vite = 9; n._invulnerabile = 1.0; P.tempo = 800.0
		var x: float = n.global_position.x / U
		var y: float = -n.global_position.y / U
		if x < minx - 0.05: minx = x; fermo = 0
		else: fermo += 1
		if n.is_on_floor() and absf(y - 1.0 - ref[0]) < 7: ref[0] = y - 1.0
		salto -= 1
		if salto == 12: Input.action_release("salto")
		if salto <= 0:
			if n.is_on_floor() and (absf(n.velocity.x) < 2 * U or not n.test_move(n.global_transform.translated(Vector2(-0.9 * U, -2)), Vector2(0, 1.6 * U))):
				Input.action_press("salto"); salto = 34
			elif not n.is_on_floor() and n.velocity.y > 0.5 * U:
				Input.action_press("salto"); salto = 40
		if fermo > 60 * 14 or P.stato == 5 and fermo > 300 or x > minx + 60:
			blocchi.append([snappedf(minx, 0.1), snappedf(y, 0.1)])
			var s = suolo.call(minx - 3)
			if s == null: break
			minx = s[0]; fermo = 0
			vai.call(s[0], s[1])
	print(l, " arrivata a x ", snappedf(minx, 0.1), " in s ", t / 60, " bloccata a ", blocchi)
	quit()
