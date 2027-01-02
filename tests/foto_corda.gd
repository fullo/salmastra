extends SceneTree
## Foto del salto del Paguro da un cornicione all'altro, in /tmp/corda_*.jpg (serve xvfb).
const U := 29.0
var k := 0


func _initialize():
	var liv = load("res://scenes/stage_boss_a.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	liv.nives._invulnerabile = 9999.0
	liv.fase_boss = 3
	liv.nives.global_position = Vector2(722 * U, -23.1 * U)
	for i in 60: await physics_frame
	var b = liv.boss
	for i in 400:
		if b.stato == "aggrappato": break
		await physics_frame
	b.stato = "fragile"; b._attesa = 0.0
	for f in [15, 40, 70, 100, 130]:
		while b.get("_t") * 60.0 < 1 and false: pass
		for i in 25: await physics_frame
		await _foto()
	for i in 60: await physics_frame
	await _foto()
	quit()


func _foto() -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_jpg("/tmp/corda_%02d.jpg" % k, 0.85)
	k += 1
