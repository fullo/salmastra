extends SceneTree
## Foto dei menu in /tmp/menu_*.jpg:
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_menu.gd

func _scatta(nome: String) -> void:
	for i in 30: await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	img.save_jpg("/tmp/menu_%s.jpg" % nome, 0.9)


func _initialize():
	await process_frame
	var gioco = load("res://scenes/main.tscn").instantiate()
	root.add_child(gioco)
	await _scatta("primo_avvio")
	gioco.menu.apri("titolo", {"salvata": "La Gola Buia"})
	await _scatta("titolo")
	gioco.menu._entra("ricomincia")
	await _scatta("ricomincia")
	gioco.menu._torna()
	gioco.menu._entra("opzioni")
	await _scatta("opzioni")
	gioco.menu._torna()
	gioco.menu.apri("titolo", {"salvata": "Il Cimitero delle Macchine (difficile)", "modalita": true, "finite": ["normale"]})
	await _scatta("titolo_modalita")
	gioco.menu.scegli_modalita("nuova")
	await _scatta("modalita_difficile")
	gioco.menu._indica(2)
	await _scatta("modalita_inferno")
	gioco.menu._torna()
	gioco._nuova_partita()
	for i in 60: await physics_frame
	Input.action_press("pausa")
	await process_frame
	Input.action_release("pausa")
	await _scatta("pausa")
	gioco._riprendi()
	for i in 10: await physics_frame
	root.get_node("Partita").vite = 1
	root.get_node("Partita").danno(999)
	await _scatta("fine")
	quit()
