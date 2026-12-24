extends SceneTree
## Foto dell'Enciclopedia in /tmp/enc_*.jpg: menu, armi, un mostro a ogni passo della scheda e, in fogli da nove,
## tutte le schede complete.
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_enciclopedia.gd

const Bestiario := preload("res://scripts/schede/bestiario.gd")


func _scatta(nome := "") -> Image:
	for i in 14: await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	if nome != "":
		img.save_jpg("/tmp/enc_%s.jpg" % nome, 0.9)
	return img


func _initialize():
	await process_frame
	var Schede: Node = root.get_node("Schede")
	var gioco = load("res://scenes/main.tscn").instantiate()
	root.add_child(gioco)
	Schede.armi = {"rosa": 5, "dischi": 1, "fascio": 3}
	Schede.uccisi = {"scarabeo": 12, "falena": 4, "manta": 1}
	_uccidi(Schede, "scarabeo", 99)
	_uccidi(Schede, "falena", 9)
	gioco.menu.apri("titolo", {"salvata": "La Gola Buia"})
	await _scatta("titolo")
	gioco._nuova_partita()
	for i in 40: await physics_frame
	Schede._coda.append("Enciclopedia: scheda completa, Scarabeo di sale")
	await _scatta("avviso")
	Input.action_press("pausa")
	await process_frame
	Input.action_release("pausa")
	await _scatta("pausa")
	gioco.menu._entra("enciclopedia")
	var e = gioco.menu._enciclopedia
	await _scatta("arma_rosa")
	e.muovi(1)
	await _scatta("arma_fascio")
	e.muovi(3)
	await _scatta("arma_ignota")
	e.cambia_sezione(1)
	await _scatta("mostro_completo")
	e.muovi(1)
	await _scatta("mostro_aperto")
	e.muovi(1)
	await _scatta("mostro_ignoto")
	for v in Bestiario.VOCI:
		Schede.uccisi[v["id"]] = 1
		if not v.has("boss"):
			_uccidi(Schede, v["id"], 99)
	var foglio := Image.create(1920, 1380, false, Image.FORMAT_RGB8)
	for n in Bestiario.VOCI.size():
		var v: Dictionary = Bestiario.VOCI[n]
		e._apri_sezione(v["stage"] / 4 + 1)
		e._scegli(e._voci.find(v))
		var img: Image = await _scatta()
		img = img.get_region(Rect2i(400, 100, 880, 600))
		img.resize(640, 436, Image.INTERPOLATE_BILINEAR)
		img.convert(Image.FORMAT_RGB8)
		foglio.blit_rect(img, Rect2i(0, 0, 640, 436), Vector2i(n % 3 * 640, n % 9 / 3 * 460))
		if n % 9 == 8 or n == Bestiario.VOCI.size() - 1:
			foglio.save_jpg("/tmp/enc_foglio_%d.jpg" % (n / 9), 0.9)
			foglio.fill(Color.BLACK)
	quit()


## I primi `quanti` esemplari di una specie risultano uccisi.
func _uccidi(schede: Node, id: String, quanti: int) -> void:
	schede.esemplari[id] = []
	for stage in Bestiario.ESEMPLARI[id]:
		for i in Bestiario.ESEMPLARI[id][stage]:
			if schede.esemplari[id].size() < quanti:
				schede.esemplari[id].append(stage * schede.PASSO_STAGE + i)
