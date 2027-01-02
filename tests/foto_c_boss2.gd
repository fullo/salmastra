extends SceneTree
## Foto dell'Agarico Vecchio in ogni mossa, in /tmp/c2b_*.jpg (serve xvfb):
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_c_boss2.gd
func _initialize():
	var liv = load("res://scenes/c_livello2.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 5: await physics_frame
	var n = liv.nives
	n.global_position = Vector2(336 * 29, -16.1 * 29)
	var visti := {}
	var k := 0
	for i in 60 * 24:
		root.get_node("/root/Partita").energia = 50.0
		n._invulnerabile = 0.0 if i % 2 else 0.01
		await physics_frame
		var b = liv.boss
		if b == null: continue
		var quando := {"ingresso": 0.8, "cammina": 0.5, "soffio_carica": 0.4, "soffio": 1.2, "ansima": 0.5, "schianto_alza": 0.5, "schianto_giu": 0.12, "pausa": 9.0, "pioggia": 1.15}
		if b._t > quando.get(b.stato, 9.0) and not visti.has(b.stato):
			visti[b.stato] = true
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_jpg("/tmp/c2b_%02d.jpg" % k, 0.88)
			k += 1
			if b.stato == "pioggia": b.vita = 1; b.aperto = true; b.ferisci(2, true, b.position)
		if b._vinto and not visti.has("fine") and b._sprite.frame == 3:
			visti["fine"] = true
			root.get_viewport().get_texture().get_image().save_jpg("/tmp/c2b_%02d.jpg" % k, 0.88)
			break
	quit()
