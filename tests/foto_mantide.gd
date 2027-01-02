extends SceneTree
## Foto della Mantide di Vetro nei suoi stati, in /tmp/mantide_*.jpg (serve xvfb).
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_mantide.gd
const U := 29.0
var liv: Node2D
var k := 0

func _initialize():
	liv = load("res://scenes/d_livello3.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(10)
	root.get_node("/root/Partita").energia = 5000.0
	liv.nives.global_position = Vector2(502.5 * U, 0.9 * U)
	liv.camera.global_position = liv.nives.global_position
	await _attendi(140)
	var b = liv.boss
	_foto()
	for q in [["fendente", 30], ["fendente", 50], ["lame", 30], ["lame", 62], ["raffica", 36], ["raffica", 125], ["salto", 80]]:
		for n in root.get_tree().get_nodes_in_group("boss_pezzo"):
			n.queue_free()
		b._riprendi(100.0)
		b.global_position = Vector2(516 * U, b.suolo)
		b._dir = -1.0
		liv.nives.global_position = Vector2((512.5 if q[0] == "fendente" else 507) * U, 0.9 * U)
		b._colpito = false
		b._lanci = 0
		b._alte = [true, false, true]
		b._da = b.global_position
		b._a = Vector2(506.5 * U, b.suolo)
		b._cambia(q[0])
		b._apri(q[0] in ["raffica", "salto"])
		await _attendi(q[1])
		_foto()
	b.global_position.y = b.suolo
	b._cede()
	await _attendi(70)
	_foto()
	quit()


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _foto() -> void:
	root.get_viewport().get_texture().get_image().save_jpg("/tmp/mantide_%02d.jpg" % k, 0.9)
	k += 1
