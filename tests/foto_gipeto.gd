extends SceneTree
## Foto dello scontro col Gipeto delle Frane in /tmp/gipeto_*.jpg (serve xvfb):
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_gipeto.gd
const U := 29.0
var liv: Node2D
var k := 0


func _initialize():
	liv = load("res://scenes/stage_boss_b.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 10: await physics_frame
	await _foto()  # sentiero
	liv.nives._invulnerabile = 9999.0
	_metti(710.0, 30.1)
	for i in 120: await physics_frame
	var b = liv.boss
	await _foto()  # sul nido
	b._mossa = 0; b._attesa = 0.0
	for i in 90: await physics_frame
	await _foto()  # grido
	for i in 110: await physics_frame
	await _foto()  # masso sul ripiano
	for i in 90: await physics_frame
	await _foto()  # masso che rotola
	for i in 200: await physics_frame
	b._mossa = 1; b._attesa = 0.0
	for i in 60: await physics_frame
	await _foto()  # mira
	for i in 45: await physics_frame
	await _foto()  # piantato
	b.vita = 1; b.cristallo_aperto = true; b.ferisci(5, "cristallo")
	for i in 150: await physics_frame
	await _foto()  # in volo
	b._mossa = 0; b._attesa = 0.0
	for i in 75: await physics_frame
	await _foto()  # ventaglio
	for i in 200: await physics_frame
	b._mossa = 1; b._attesa = 0.0
	for i in 110: await physics_frame
	await _foto()  # raffica
	for i in 200: await physics_frame
	b.vita = 1; b.cristallo_aperto = true; b._ultimo_colpo = {}; b.ferisci(5, "cristallo")
	for i in 120: await physics_frame
	await _foto()  # a terra con l'ala rotta
	b._mossa = 1; b._attesa = 0.0
	for i in 40: await physics_frame
	await _foto()  # martello
	for i in 150: await physics_frame
	b._mossa = 3; b._attesa = 0.0
	for i in 50: await physics_frame
	await _foto()  # frana
	for i in 150: await physics_frame
	b.vita = 1; b.cristallo_aperto = true; b._ultimo_colpo = {}; b.ferisci(5, "cristallo")
	for i in 60: await physics_frame
	await _foto()  # sfinito
	quit()


func _metti(x: float, y: float) -> void:
	liv.nives.global_position = Vector2(x * U, -y * U)
	liv.nives.velocity = Vector2.ZERO


func _foto() -> void:
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.save_jpg("/tmp/gipeto_%02d.jpg" % k, 0.85)
	k += 1
