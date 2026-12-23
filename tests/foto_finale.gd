extends SceneTree
## Foto della scena finale in /tmp/finale_*.png, una per istante chiave (serve xvfb):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/foto_finale.gd
## Con SOLO=nome fotografa un solo quadro; con PASSO=0.5 lo fotografa a intervalli regolari.
const ISTANTI := {
	"draga": [0.7, 2.6, 5.3, 7.2, 10.8], "bocca": [1.3, 1.7, 3.3, 6.5, 9.2], "rivolo": [2.0, 5.5, 8.8],
	"mano": [1.4, 2.7, 4.6, 6.4], "citta": [1.5, 3.4, 5.5], "deserto": [1.5, 3.4, 5.5], "grotta": [1.5, 3.4, 5.5],
	"montagna": [1.5, 3.4, 5.5], "salina": [0.9, 4.0, 6.8, 10.5, 14.8, 18.5, 22.5], "germoglio": [1.0, 2.0, 5.5],
	"riposo": [1.5, 3.4, 4.0, 6.5, 14.0], "titoli": [1.5, 9.0, 24.0, 40.0, 54.0, -4.0],
}


func _initialize():
	var solo := OS.get_environment("SOLO")
	var fin: Node2D = load("res://scenes/finale.tscn").instantiate()
	root.add_child(fin)
	await process_frame
	for nome in ISTANTI:
		if solo != "" and nome != solo:
			continue
		var quando: Array = ISTANTI[nome]
		if OS.get_environment("PASSO") != "":
			quando = []
			var s := 0.05
			while s < fin.durata_di(nome):
				quando.append(s)
				s += float(OS.get_environment("PASSO"))
		for s in quando:
			if s < 0.0:
				s += fin.durata_di(nome)
			# qualche fotogramma prima, perché suoni e particelle partano davvero
			fin.vai_a(fin.inizio_di(nome) + s - 0.1)
			for i in 6:
				await process_frame
			root.get_viewport().get_texture().get_image().save_png("/tmp/finale_%02d_%s_%05.2f.png" % [ISTANTI.keys().find(nome), nome, s])
	quit()
