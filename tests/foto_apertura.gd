extends SceneTree
## Foto del titolo, della scena d'apertura, della mappa e degli scoppi in /tmp/ap_*.png (serve xvfb):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_apertura.gd

func _scatta(nome: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("/tmp/ap_%s.png" % nome)


func _aspetta(secondi: float) -> void:
	for i in int(secondi * 60): await process_frame


func _initialize():
	await process_frame
	var gioco = load("res://scenes/main.tscn").instantiate()
	root.add_child(gioco)
	gioco.menu.apri("titolo", {"salvata": "La Gola Buia", "finite": []})
	await _aspetta(1.5)
	await _scatta("titolo_1")
	await _aspetta(0.6)
	await _scatta("titolo_2")
	for p in ["opzioni", "ricomincia", "enciclopedia"]:
		gioco.menu._entra(p)
		await _aspetta(0.3)
		await _scatta(p)
		gioco.menu._torna()
	var ap = load("res://scripts/apertura.gd").new()
	root.add_child(ap)
	for i in 5:
		await _aspetta(4.0)
		await _scatta("quadro_%d" % (i + 1))
		ap.avanti()
	ap.queue_free()
	for a in [1, 4, 11, 19]:
		var m = load("res://scripts/mappa.gd").new()
		m.a = a
		root.add_child(m)
		await _aspetta(1.5 if a == 4 else 3.0)
		await _scatta("mappa_%d" % a)
		m.queue_free()
	gioco._nuova_partita()
	await _aspetta(1.0)
	var liv = gioco.livello
	var tipi := [["", Color(1, 0.6, 0.3), 0.6], ["", Color(0.8, 0.6, 1), 0.6], ["", Color(0.95, 0.92, 0.96), 0.7], ["macchina", Color(1, 0.7, 0.35), 0.5], ["", Color(1, 0.7, 0.25), 1.3], ["", Color(0.75, 0.5, 0.35), 0.7], ["boss_grande", Color(1, 0.7, 0.4), 1.3]]
	for i in tipi.size():
		Effetti.esplosione(liv, liv.nives.global_position + Vector2(-190 + i * 72, -70), tipi[i][1], tipi[i][2], tipi[i][0])
	for i in 4:
		await _aspetta(0.1)
		await _scatta("scoppi_%d" % (i + 1))
	quit()
