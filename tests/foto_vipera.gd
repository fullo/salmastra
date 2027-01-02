extends SceneTree
## Foto dello scontro con la Vipera Cornuta in /tmp/vipera_*.png (serve xvfb):
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_vipera.gd
const U := 29.0
var liv: Node2D
var b: Node2D
var k := 0


func _initialize():
	liv = load("res://scenes/stage_boss_d.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _passa(30)
	await _foto("varco")
	liv.nives._invulnerabile = 9999.0
	_metti(710.0)
	await _passa(50)
	b = liv.boss
	await _foto("ingresso")
	await _fino("striscia", 25)
	await _foto("striscia")
	await _fino("raccolta", 48)
	await _foto("raccolta")
	await _fino("scatto", 10)
	await _foto("scatto")
	await _fino("conficcata", 20)
	await _foto("conficcata")
	b._mossa = 2
	await _fino("sibila", 22)
	await _foto("onde")
	_abbatti()
	_metti(705.0)
	await _fino("colonna", 40)
	await _foto("colonna")
	await _fino("soffio", 40)
	await _foto("annuncio")
	await _passa(90)
	await _foto("soffio")
	await _fino("scaglie", 110)
	await _foto("scaglie")
	await _fino("soffio", 80)
	b._ferite = 29
	b._ultimo_colpo = {}
	b.ferisci(1, "cristallo")
	await _fino("stordita", 20)
	await _foto("stordita")
	_metti(705.0)
	await _fino("soffio", 120)
	await _foto("riparo_insidiato")
	_abbatti()
	await _passa(40)
	await _foto("muta")
	await _fino("sputo", 50)
	await _foto("gonfia")
	await _passa(60)
	await _foto("sputo")
	await _passa(70)
	await _foto("pozze")
	await _fino("rincorsa", 40)
	await _foto("rincorsa")
	await _fino("striscio", 25)
	await _foto("striscio")
	await _fino("ansima", 30)
	await _foto("ansima")
	_abbatti()
	await _passa(70)
	await _foto("statua")
	b._finale()
	await _passa(30)
	await _foto("in_pezzi")
	for i in 3:
		await _passa(55)
		await _foto("crollo")
	await _passa(150)
	await _foto("citta")
	quit()


func _abbatti() -> void:
	b.vita = 1
	b.cristallo_aperto = true
	b.stato = "colpita"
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
	root.get_viewport().get_texture().get_image().save_png("/tmp/vipera_%02d_%s.png" % [k, nome])
	k += 1
