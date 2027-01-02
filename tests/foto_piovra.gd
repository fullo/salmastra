extends SceneTree
## Foto dello scontro con la Piovra di Ruggine in /tmp/piovra_*.png (serve xvfb):
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_piovra.gd
const U := 29.0
var liv: Node2D
var b: Node2D
var k := 0


func _initialize():
	liv = load("res://scenes/stage_boss_e.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _passa(30)
	_metti(690.0)
	await _passa(60)
	await _foto("varco")
	liv.nives._invulnerabile = 99999.0
	_metti(706.0)
	await _passa(50)
	b = liv.boss
	await _foto("ingresso")
	for m in [["maglio", "alza", 50], ["maglio", "piantato", 40], ["ancora", "tira", 45], ["sega", "affila", 45], ["sega", "sega", 14],
			["sega_alta", "sega", 14], ["benna", "scava", 45], ["benna", "lancia", 50], ["gancio", "mira_gancio", 50], ["gancio", "piantato", 40]]:
		_mossa(m[0])
		_metti(706.0)
		await _fino(m[1], m[2])
		await _foto(m[0] + "_" + m[1])
	_abbatti()
	await _passa(50)
	await _foto("crolla")
	await _fino("cabina", 52)
	await _foto("cabina")
	_metti(706.0)
	await _fino("rincorsa", 45)
	await _foto("rincorsa")
	await _fino("carica", 20)
	await _foto("carica")
	await _fino("urto", 6)
	await _foto("urto")
	_mossa("salto")
	await _fino("salto", 20)
	await _foto("salto")
	await _fino("atterra", 25)
	await _foto("onde")
	_mossa("ingranaggi")
	await _fino("lancia_ruote", 70)
	await _foto("ruote")
	b.crepe = 2
	b._incrina()
	await _passa(60)
	await _foto("squarciata")
	_abbatti()
	await _passa(50)
	await _foto("esce")
	await _fino("appesa", 20)
	await _foto("appesa")
	await _fino("olio", 60)
	await _foto("olio")
	await _passa(100)
	await _foto("fuoco")
	await _fino("mira_tonfo", 55)
	await _foto("mira_tonfo")
	await _fino("tonfo", 20)
	await _foto("tonfo")
	await _fino("stanca", 80)
	await _foto("stanca")
	_abbatti()
	await _passa(40)
	await _foto("colpita")
	await _fino("aggrappata", 40)
	await _foto("aggrappata")
	await _passa(90)
	await _foto("ruota")
	quit()


func _mossa(nome: String) -> void:
	for n in get_nodes_in_group("proiettile_nemico"):
		n.queue_free()
	b.cristallo_aperto = false
	b._togli_segno()
	b._togli_braccio()
	b.position.y = b.suolo()
	b._mossa = b.MOSSE[b.fase].find(nome)
	b.call("_nuova_mossa%d" % b.fase)


func _abbatti() -> void:
	b.vita = 1
	b.cristallo_aperto = true
	b.stato = "piantato"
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
	root.get_viewport().get_texture().get_image().save_png("/tmp/piovra_%02d_%s.png" % [k, nome])
	k += 1
