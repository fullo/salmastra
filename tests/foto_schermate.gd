extends SceneTree
## Foto delle schermate (titolo, gioco con interfaccia, pausa) in /tmp/schermata_*.jpg:
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_schermate.gd

func _scatta(nome: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	img.save_jpg("/tmp/schermata_%s.jpg" % nome, 0.9)


func _premi(azione: String) -> void:
	Input.action_press(azione)
	for i in 3: await process_frame
	Input.action_release(azione)


func _initialize():
	var gioco = load("res://scenes/main.tscn").instantiate()
	root.add_child(gioco)
	for i in 40: await process_frame
	_scatta("titolo")
	await _premi("salto")
	for i in 60: await physics_frame
	var liv = gioco.livello
	liv._cassa(Vector2(-4, 1.5), "fascio")
	Input.action_press("sparo")
	for i in 20: await physics_frame
	Input.action_release("sparo")
	for i in 20: await physics_frame
	_scatta("gioco")
	for i in 30: await process_frame
	await _premi("pausa")
	for i in 30: await process_frame
	_scatta("pausa")
	quit()
