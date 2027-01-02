extends SceneTree
## Nei quindici livelli ogni mostro comune ha la luce prevista da LuceMostri, anche dopo un colpo subito,
## e i boss no.  LIVELLO=<tappa> per una sola.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_luce_mostri.gd
var errori := 0


func _initialize() -> void:
	var tappe := []
	for b in ["", "b_", "c_", "d_", "e_"]:
		for n in 3:
			tappe.append("%slivello%d" % [b, n + 1])
	if OS.get_environment("LIVELLO") != "":
		tappe = [OS.get_environment("LIVELLO")]
	var specie := {}
	for t in tappe:
		var liv = load("res://scenes/%s.tscn" % t).instantiate()
		root.add_child(liv)
		for i in 10: await physics_frame
		var colpito := false
		for c in get_nodes_in_group("creatura"):
			specie[c.specie] = c.modulate.r
			_controlla(c, t)
			if not colpito and c.attivo and c.vita > 2:
				colpito = true
				c.colpisci(1)
				for i in 15: await physics_frame
				if is_instance_valid(c):
					_controlla(c, t + " dopo il colpo")
		_verifica(not get_nodes_in_group("creatura").is_empty(), t + ": ci sono mostri")
		liv.queue_free()
		await process_frame
		await process_frame
	if tappe.size() > 1:
		for s in LuceMostri.COM_ERANO:
			_verifica(specie.has(s), "%s: in elenco e presente nei livelli" % s)
	print("PROVA LUCE MOSTRI: %s (%d specie)" % ["tutto a posto" if errori == 0 else "%d errori" % errori, specie.size()])
	quit(1 if errori else 0)


func _controlla(c: Node2D, dove: String) -> void:
	var k := LuceMostri.di(c.specie)
	_verifica(is_equal_approx(c.modulate.r, k) and is_equal_approx(c.modulate.g, k) and is_equal_approx(c.modulate.b, k),
		"%s: %s ha luce %.2f" % [dove, c.specie, k])


func _verifica(vero: bool, cosa: String) -> void:
	if not vero:
		errori += 1
		print("  NO  ", cosa)
