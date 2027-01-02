extends SceneTree
## Foto dello scontro col Paguro in /tmp/boss_*.jpg (serve xvfb):
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_boss.gd
const U := 29.0
var liv: Node2D
var k := 0


func _initialize():
	liv = load("res://scenes/stage_boss_a.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	liv.nives._invulnerabile = 9999.0
	_metti(718.0)
	for i in 100: await physics_frame
	var b = liv.boss
	await _foto()  # ingresso
	b._mossa = 1; b._attesa = 0.0
	for i in 40: await physics_frame
	await _foto()  # mortai
	for i in 200: await physics_frame
	b.vita = 1; b.lente_aperta = true; b.ferisci(5, "lente")
	for i in 150: await physics_frame
	await _foto()  # fase 2
	b._mossa = 1; b._attesa = 0.0
	for i in 70: await physics_frame
	await _foto()  # falene
	for i in 200: await physics_frame
	b.vita = 1; b.ferisci(5, "ancora")
	for i in 30: await physics_frame
	await _foto()  # guscio rotto
	for i in 200: await physics_frame
	_metti(727.0)
	b._mossa = 0; b._attesa = 0.0
	for i in 150: await physics_frame
	await _foto()  # raggio
	quit()


func _metti(x: float) -> void:
	liv.nives.global_position = Vector2(x * U, -23.1 * U)
	liv.nives.velocity = Vector2.ZERO


func _foto() -> void:
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_jpg("/tmp/boss_%02d.jpg" % k, 0.85)
	k += 1
