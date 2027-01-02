extends SceneTree
## Prova della sequenza dei biomi: dal titolo ai livelli 1, 2, 3 e allo stage del Paguro (bioma A),
## poi i tre livelli della montagna e lo stage del Gipeto (bioma B), la grotta (bioma C)
## e il deserto di vetro (bioma D).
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
	_verifica("il bioma A ha quattro stage, il quarto è lo stage del Paguro", seq.size() >= 4 and seq[3].ends_with("stage_boss_a.tscn"), seq)
	var attesi_b := ["b_livello1.tscn", "b_livello2.tscn", "b_livello3.tscn", "stage_boss_b.tscn"]
	_verifica("dopo il Paguro vengono i quattro stage della montagna", seq.size() >= 8 and seq.slice(4, 8).map(func(x): return x.get_file()) == attesi_b, seq)

	var attesi_c := ["c_livello1.tscn", "c_livello2.tscn", "c_livello3.tscn", "stage_boss_c.tscn"].filter(func(x): return ResourceLoader.exists("res://scenes/" + x))
	_verifica("dal Gipeto si passa nella grotta", attesi_c.size() >= 1 and seq.slice(8, 12).map(func(x): return x.get_file()) == attesi_c, seq.slice(8, 12))
	var attesi_d := ["d_livello1.tscn", "d_livello2.tscn", "d_livello3.tscn", "stage_boss_d.tscn"].filter(func(x): return ResourceLoader.exists("res://scenes/" + x))
	_verifica("dalla Talpa si esce nel deserto di vetro", attesi_d.size() >= 1 and seq.slice(12, 16).map(func(x): return x.get_file()) == attesi_d, seq.slice(12))
	var attesi_e := ["e_livello1.tscn", "e_livello2.tscn", "e_livello3.tscn", "stage_boss_e.tscn"].filter(func(x): return ResourceLoader.exists("res://scenes/" + x))
	_verifica("dalla Vipera si passa nella città riemersa", seq.slice(16).map(func(x): return x.get_file()) == attesi_e, seq.slice(16))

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
	await _premi("salto")  # la schermata «Nives è caduta»
	await _attendi(10)
	_verifica("caduta nel baratro: una vita in meno e si riparte dalla lanterna", Partita.vite == vite - 1 and nives.global_position.distance_to(nives.punto_ripartenza) < 60.0,
		[vite, Partita.vite, nives.global_position / 29.0])

	for i in range(1, seq.size()):
		# stato da portare avanti: punti, una vita in più, un pezzo e un'arma, un segreto contato
		Partita.punti(1000 * i)
		Partita.vite += 1
		Partita.pezzi["prova%d" % i] = i
		if not "fascio" in Partita.armi_possedute:
			Partita.armi_possedute.append("fascio")
			Partita.armi_da_assemblare.erase("fascio")
		Partita.segreti_trovati += 1
		# nei Tornanti si trovano due pezzi della Valanga su tre: il terzo si ritrova nel livello dopo
		if seq[i - 1].ends_with("b_livello1.tscn"):
			_verifica("i Tornanti annunciano la Valanga", "valanga" in Partita.armi_da_assemblare, Partita.armi_da_assemblare)
			Partita.scopri_segreto("b1_cumulo", "rosa")
			Partita.scopri_segreto("b1_muretto", "dischi")
			_verifica("due segreti danno due pezzi della Valanga", Partita.pezzi.get("valanga", 0) == 2 and not "valanga" in Partita.armi_possedute, Partita.pezzi)
		Partita.tempo = 100.0
		var prima := {"vite": Partita.vite, "pezzi": Partita.pezzi.duplicate(), "armi": Partita.armi_possedute.duplicate(),
			"segreti": Partita.segreti_trovati, "livelli_armi": Partita.livelli_armi.duplicate()}
		Partita.vinci()
		var punti_vinti: int = Partita.punteggio
		prima["vite"] = Partita.vite  # i punti possono superare la soglia e dare la vita extra
		# chi salta subito dopo la porta (prima della schermata) non deve far partire il livello dopo
		for k in 6:
			await _attendi(15)
			await _premi("salto")
		_verifica("stage %d: saltare prima della schermata non cambia livello" % i, gioco.livello.scene_file_path == seq[i - 1], gioco.livello.scene_file_path)
		await _attendi(110)  # la schermata di fine livello arriva dopo 2,5 s
		_verifica("stage %d: schermata di livello superato" % i, paused and Partita.stato == Partita.Stato.VINTO, Partita.stato)
		await _premi("salto")
		await _attendi(10)
		# dal deserto in poi le armi trovate, Torcia a parte, sono più di quattro: battuto il boss si ricompone l'arsenale
		if seq[i - 1].contains("stage_boss_") and Partita.armi_fra_cui_scegliere().size() > 4:
			await _attendi(60)
			_verifica("stage %d: prima di ripartire si ricompone l'arsenale" % (i + 1), paused and gioco.menu.pagina == "arsenale", gioco.menu.pagina)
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
		if seq[i].ends_with("b_livello2.tscn"):
			_verifica("le Teleferiche: i pezzi della Valanga sono arrivati", Partita.pezzi.get("valanga", 0) == 2 and "valanga" in Partita.armi_da_assemblare, [Partita.pezzi, Partita.armi_da_assemblare])
			var r: Dictionary = Partita.scopri_segreto("prova_b2", "rosa")
			_verifica("le Teleferiche: il primo segreto dà il pezzo mancato e la Valanga è completa",
				r.get("tipo") == "pezzo" and r.get("completa", false) and "valanga" in Partita.armi_possedute, [r, Partita.armi_possedute])
		if i >= 6:
			_verifica("stage %d: la Valanga resta in mano" % (i + 1), "valanga" in Partita.armi_possedute, Partita.armi_possedute)

		if seq[i].ends_with("c_livello1.tscn"):
			_verifica("la Gola Buia annuncia l'Eco", "eco" in Partita.armi_da_assemblare, Partita.armi_da_assemblare)
			for k in 3:
				Partita.scopri_segreto("prova_c%d" % k, "rosa")
			_verifica("tre segreti della grotta ricompongono l'Eco", "eco" in Partita.armi_possedute, Partita.pezzi)
			await _attendi(20)
			_verifica("nella grotta le armi stanno tutte nei quattro posti", not paused and Partita.armi_portate().size() == 4, Partita.armi_portate())
		if seq[i].ends_with("d_livello1.tscn"):
			_verifica("le Dune Lucide annunciano la Folgore", "folgore" in Partita.armi_da_assemblare, Partita.armi_da_assemblare)
			for k in 3:
				Partita.scopri_segreto("prova_d%d" % k, "rosa")
			_verifica("tre segreti del deserto ricompongono la Folgore", "folgore" in Partita.armi_possedute, Partita.pezzi)
			await _metti_via_la_nuova(gioco)

	# alla fine del bioma si torna al titolo
	var col_finale: bool = gioco.livello.get("porta_al_finale") == true and ResourceLoader.exists(gioco.FINALE)
	Partita.vinci()
	if col_finale:
		# dallo stage della Piovra si passa subito alla scena finale; finita quella, al titolo
		await _attendi(10)
		_verifica("sconfitta la Piovra si apre la scena finale", gioco.finale != null and gioco.livello == null, gioco.finale)
		if gioco.finale:
			gioco.finale.emit_signal("finito")
	else:
		await _attendi(200)
		await _premi("salto")
	await _attendi(10)
	_verifica("dopo l'ultimo stage si torna al titolo", gioco.livello.scene_file_path == seq[0] and Partita.stato == Partita.Stato.TITOLO, [gioco.livello.scene_file_path, Partita.stato])

	print("RISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "FALLITO", falliti])
	quit(1 if falliti else 0)


## Alla quinta arma il gioco chiede quale mettere via: si lascia quella appena trovata, già indicata.
func _metti_via_la_nuova(gioco: Node) -> void:
	await _attendi(70)
	_verifica("alla quinta arma si sceglie quale mettere via", paused and gioco.menu.pagina == "metti_via", gioco.menu.pagina)
	await _premi("salto")
	await _attendi(10)
	await _premi("salto")
	await _attendi(10)
	_verifica("fatta la scelta si riprende con quattro armi", not paused and Partita.armi_portate().size() == 4, Partita.armi_portate())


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
