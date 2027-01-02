extends SceneTree
## Foto dello scontro con la Talpa della Stella in /tmp/talpa_*.jpg (serve xvfb):
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_talpa.gd
const U := 29.0
var liv: Node2D
var b: Node2D
var k := 0


func _initialize():
	liv = load("res://scenes/stage_boss_c.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _passa(30)
	await _foto("galleria")
	liv.nives._invulnerabile = 9999.0
	_metti(711.0)
	await _passa(90)
	b = liv.boss
	await _foto("cumulo")
	await _fino("affiora", 30)
	await _foto("affiora")
	await _fino("annusa", 50)
	await _foto("annusa")
	await _fino("zolle", 90)
	await _foto("zolle")
	await _fino("artigli", 5)
	await _foto("artigli")
	_abbatti()
	await _fino("ascolto", 60)
	_metti(709.5)
	Input.action_press("sparo")
	await _passa(12)
	await _foto("ascolto")
	Input.action_release("sparo")
	liv.cristalli[1].risuona()
	await _passa(20)
	await _foto("cristallo")
	await _fino("balzo", 18)
	await _foto("balzo")
	await _fino("confusa", 40)
	await _foto("confusa")
	await _fino("colpo", 50)
	await _foto("colpo")
	_abbatti()
	await _fino("rincorsa", 45)
	await _foto("rincorsa")
	await _fino("carica", 25)
	await _foto("carica")
	await _fino("stordita", 50)
	await _foto("stordita")
	await _fino("abbagliata", 60)
	await _foto("abbagliata")
	_abbatti()
	await _passa(40)
	await _foto("sfinita")
	b._finale()
	await _passa(30)
	await _foto("volo")
	await _passa(40)
	await _foto("muro_aperto")
	await _passa(150)
	await _foto("deserto")
	quit()


func _abbatti() -> void:
	b.vita = 1
	b.stato = "annusa" if b.fase == 1 else b.stato
	b.cristallo_aperto = true
	b._ultimo_colpo = {}
	b.ferisci(5, "cristallo")


func _fino(s: String, poi: int) -> void:
	for i in 1500:
		if b.stato == s:
			break
		await physics_frame
	await _passa(poi)


func _passa(n: int) -> void:
	for i in n: await physics_frame


func _metti(x: float) -> void:
	liv.nives.global_position = Vector2(x * U, -30.1 * U)
	liv.nives.velocity = Vector2.ZERO


func _foto(nome: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("/tmp/talpa_%02d_%s.png" % [k, nome])
	k += 1
