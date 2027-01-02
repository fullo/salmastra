extends SceneTree
## Foto del Cervo Volante di Quarzo nei suoi stati, in /tmp/cervo_*.jpg (serve xvfb).
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_cervo.gd
const U := 29.0

func _initialize():
	var liv = load("res://scenes/c_livello3.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	root.get_node("/root/Partita").energia = 5000.0
	liv.nives.global_position = Vector2(502.5 * U, 0.9 * U)
	liv.camera.global_position = liv.nives.global_position
	for i in 45: await physics_frame
	_foto(0)
	for i in 100: await physics_frame
	var b = liv.boss
	_foto(1)
	liv.nives.global_position = Vector2(508 * U, 0.9 * U)
	b.global_position.x = 514 * U
	b._dir = -1.0
	b._cambia("mira")
	for i in 45: await physics_frame
	_foto(2)
	liv.nives.global_position = Vector2(515 * U, 0.9 * U)
	for i in 40: await physics_frame
	_foto(3)
	for i in 70: await physics_frame
	liv.nives.global_position = Vector2(508 * U, 0.9 * U)
	for i in 30: await physics_frame
	_foto(4)
	b._cambia("volo")
	b._apri(true)
	b.global_position.x = 512 * U
	for i in 90: await physics_frame
	_foto(5)
	for i in 70: await physics_frame
	b._cambia("schegge")
	b._lanci = 0
	b._apri(true)
	for i in 85: await physics_frame
	_foto(6)
	b.vita = 1
	b.ferisci(3, "geode")
	for i in 110: await physics_frame
	_foto(7)
	quit()


func _foto(k: int) -> void:
	root.get_viewport().get_texture().get_image().save_jpg("/tmp/cervo_%02d.jpg" % k, 0.9)
