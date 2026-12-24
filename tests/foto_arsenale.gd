extends SceneTree
## Foto delle schermate delle armi in /tmp/ars_*.png:
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_arsenale.gd

func _scatta(nome: String) -> void:
	for i in 60: await process_frame
	root.get_viewport().get_texture().get_image().save_png("/tmp/ars_%s.png" % nome)
func _initialize():
	await process_frame
	var P = root.get_node("Partita")
	var gioco = load("res://scenes/main.tscn").instantiate()
	root.add_child(gioco)
	gioco._nuova_partita()
	for i in 60: await physics_frame
	for a in ["fascio", "valanga", "eco"]:
		P.armi_possedute.append(a); P.arma = a
	P.livelli_armi["rosa"] = 3
	await _scatta("metti_via")
	gioco.menu._via = "fascio"; gioco.menu._entra("conferma_via")
	await _scatta("conferma")
	gioco._riprendi(); P.metti_via("fascio")
	gioco._vai_allo_stage(12)
	for a in ["folgore", "calamita"]:
		P.armi_possedute.append(a); P.metti_via(a)
	P.arsenale_da_rifare = true
	await _scatta("arsenale")
	quit()
