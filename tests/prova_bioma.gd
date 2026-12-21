extends SceneTree
## Prova della sequenza del primo bioma: dal titolo ai livelli 1, 2, 3 fino allo stage del Paguro.
## Fra uno stage e l'altro restano vite, punteggio, armi, pezzi e segreti già trovati;
## i segreti del livello e il tempo ripartono.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_bioma.gd

var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	var gioco = load("res://scenes/main.tscn").instantiate()
	root.add_child(gioco)
	await _attendi(40)  # la schermata del titolo ignora i tasti per 0,4 s
	var seq: Array = gioco.sequenza()
	_verifica("il bioma A ha quattro stage, il quarto è lo stage del Paguro (dopo vengono quelli della montagna)", seq.size() >= 4 and seq[3].ends_with("stage_boss_a.tscn"), seq)

	# dal titolo si parte
	await _premi("salto")
	_verifica("dal titolo si entra nel livello 1", Partita.stato == Partita.Stato.GIOCO and gioco.livello.scene_file_path == seq[0], gioco.livello.scene_file_path)

	# cadere in un baratro costa una vita e riporta all'ultima lanterna
	var nives = gioco.livello.nives
	var vite: int = Partita.vite
	nives.punto_ripartenza = Vector2(474 * 29.0, 3 * 29.0)
	nives.global_position = Vector2(516 * 29.0, 10 * 29.0)
	nives.velocity = Vector2.ZERO
	await _attendi(150)
	_verifica("caduta nel baratro: una vita in meno e si riparte dalla lanterna", Partita.vite == vite - 1 and nives.global_position.distance_to(nives.punto_ripartenza) < 60.0,
		[vite, Partita.vite, nives.global_position / 29.0])

	for i in range(1, seq.size()):
		# stato da portare avanti: punti, una vita in più, un pezzo e un'arma, un segreto contato
		Partita.punti(1000 * i)
		Partita.vite += 1
		Partita.pezzi["prova%d" % i] = i
		if not "fascio" in Partita.armi_possedute:
			Partita.armi_possedute.append("fascio")
		Partita.segreti_trovati += 1
		Partita.tempo = 100.0
		var prima := {"vite": Partita.vite, "pezzi": Partita.pezzi.duplicate(), "armi": Partita.armi_possedute.duplicate(),
			"segreti": Partita.segreti_trovati, "livelli_armi": Partita.livelli_armi.duplicate()}
		Partita.vinci()
		var punti_vinti: int = Partita.punteggio
		# chi salta subito dopo la porta (prima della schermata) non deve far partire il livello dopo
		for k in 6:
			await _attendi(15)
			await _premi("salto")
		_verifica("stage %d: saltare prima della schermata non cambia livello" % i, gioco.livello.scene_file_path == seq[i - 1], gioco.livello.scene_file_path)
		await _attendi(110)  # la schermata di fine livello arriva dopo 2,5 s
		_verifica("stage %d: schermata di livello superato" % i, paused and Partita.stato == Partita.Stato.VINTO, Partita.stato)
		await _premi("salto")
		await _attendi(10)
		_verifica("stage %d → %d: si carica %s" % [i, i + 1, seq[i].get_file()], gioco.livello.scene_file_path == seq[i] and not paused, gioco.livello.scene_file_path)
		await _attendi(200)
		_verifica("stage %d: dopo 3 s il livello non è in pausa" % (i + 1), not paused and Partita.stato == Partita.Stato.GIOCO, [paused, Partita.stato])
		_verifica("stage %d: vite, punteggio, armi, pezzi e segreti trovati restano" % (i + 1),
			Partita.vite == prima["vite"] and Partita.punteggio == punti_vinti and Partita.armi_possedute == prima["armi"]
			and Partita.pezzi.get("prova%d" % i) == i and Partita.segreti_trovati == prima["segreti"] and Partita.livelli_armi == prima["livelli_armi"],
			[Partita.vite, Partita.punteggio, Partita.armi_possedute, Partita.pezzi, Partita.segreti_trovati])
		_verifica("stage %d: tempo pieno, segreti del livello azzerati" % (i + 1),
			Partita.tempo > 800.0 and Partita.segreti_livello.is_empty() and Partita.livello_corrente == seq[i], [Partita.tempo, Partita.segreti_livello, Partita.livello_corrente])

	# alla fine del bioma si torna al titolo
	Partita.vinci()
	await _attendi(200)
	await _premi("salto")
	await _attendi(10)
	_verifica("dopo il Paguro si torna al titolo", gioco.livello.scene_file_path == seq[0] and Partita.stato == Partita.Stato.TITOLO, [gioco.livello.scene_file_path, Partita.stato])

	print("RISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "FALLITO", falliti])
	quit(1 if falliti else 0)


func _premi(azione: String) -> void:
	Input.action_press(azione)
	await process_frame
	await process_frame
	Input.action_release(azione)
	await process_frame


func _attendi(n: int) -> void:
	for i in n:
		await process_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
