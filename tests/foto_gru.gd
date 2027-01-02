extends SceneTree
## Foto della Gru nei suoi stati, in /tmp/gru_*.jpg (serve xvfb).
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_gru.gd
const U := 29.0
var liv: Node2D
var k := 0

func _initialize():
	liv = load("res://scenes/e_livello3.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(10)
	root.get_node("/root/Partita").energia = 5000.0
	liv.nives.global_position = Vector2(542.5 * U, 0.9 * U)
	liv.camera.global_position = liv.nives.global_position
	await _attendi(50)
	_foto()
	await _attendi(100)
	var b = liv.boss
	_foto()
	for q in [["mira", 8], ["piega", 30], ["becca", 6], ["piantata", 40], ["penne", 40], ["penne", 75], ["gancio", 40], ["gancio", 75]]:
		for n in root.get_tree().get_nodes_in_group("boss_pezzo"):
			n.queue_free()
		b._riprendi(100.0)
		b.global_position = Vector2(556 * U, b.suolo)
		b._dir = -1.0
		liv.nives.global_position = Vector2((552.6 if q[0] in ["mira", "piega"] else 548.0) * U, 0.9 * U)
		b._picchi = 0
		b._salve = 1
		b._cambia(q[0])
		b._gancio_fuori = q[0] == "gancio"
		if q[0] == "penne":
			b._segna_penne()
		b._apri(q[0] == "piantata")
		await _attendi(q[1])
		_foto()
	b._cede()
	await _attendi(60)
	_foto()
	await _attendi(200)
	_foto()
	quit()


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _foto() -> void:
	root.get_viewport().get_texture().get_image().save_jpg("/tmp/gru_%02d.jpg" % k, 0.9)
	k += 1
