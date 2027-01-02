extends SceneTree
## Foto dell'Opilione delle Volte in ogni stato, in /tmp/op_*.png (serve xvfb).
func _initialize():
	var liv = load("res://scenes/c_livello1.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 5: await physics_frame
	var n = liv.nives
	n.global_position = Vector2(412 * 29, -4 * 29 - 2)
	liv.camera.global_position = n.global_position
	liv.camera.reset_smoothing()
	var tempi := {"volta": 50, "mira": 45, "piantato": 70, "risale": 30, "scuote": 80, "scende": 50, "passeggia": 100, "sconfitta": 40}
	var fatti := {}
	var prima := ""
	var t := 0
	for i in 60 * 50:
		await physics_frame
		n._invulnerabile = 0.0
		root.get_node("/root/Partita").energia = 50.0
		var b = liv.boss
		if not is_instance_valid(b): continue
		t = t + 1 if b.stato == prima else 0
		prima = b.stato
		if fatti.size() == 7 and b.stato == "piantato":
			b.vita = 1
			b.colpo("cristallo", 5)
		if tempi.has(b.stato) and t == tempi[b.stato] and not fatti.has(b.stato):
			fatti[b.stato] = true
			await process_frame
			root.get_viewport().get_texture().get_image().save_png("/tmp/op_%d_%s.png" % [fatti.size(), b.stato])
		if fatti.has("sconfitta"): break
	quit()
