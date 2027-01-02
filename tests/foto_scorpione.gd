extends SceneTree
## Foto dello scontro con lo Scorpione Parafulmine, una per stato, in /tmp/d2_*.jpg (serve xvfb):
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_scorpione.gd
const U := 29.0
func _initialize():
	var liv = load("res://scenes/d_livello2.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	var Partita = root.get_node("/root/Partita")
	liv.nives.global_position = Vector2(336 * U, -15.1 * U)
	liv.camera.global_position = liv.nives.global_position
	var visti := {}
	var k := 0
	for i in 60 * 40:
		liv.nives._invulnerabile = 0.0 if visti.size() < 2 else 0.05
		Partita.energia = 50.0
		await physics_frame
		if liv.boss == null: continue
		var s: String = liv.boss.stato
		var quando: float = {"mira": 0.7, "bloccato": 0.6, "carica": 0.95, "scarica": 0.45, "pinze_carica": 0.4, "pinze": 0.3, "temporale": 1.68, "ingresso": 0.8}.get(s, 99.0)
		if not visti.has(s) and liv.boss._t > quando:
			visti[s] = true
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_jpg("/tmp/d2_%02d.jpg" % k, 0.9)
			k += 1
		if visti.size() >= 8: break
	liv.boss._sconfitta()
	for i in 45: await physics_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_jpg("/tmp/d2_%02d.jpg" % k, 0.9)
	quit()
