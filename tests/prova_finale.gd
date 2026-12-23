extends SceneTree
## Prova della scena finale: godot --headless --path . --fixed-fps 60 -s tests/prova_finale.gd
var esito := 0
var finiti := 0


func _initialize():
	var partita = root.get_node("Partita")
	partita.stato = partita.Stato.VINTO
	await process_frame  # i comandi si registrano al primo fotogramma
	Input.action_press("salto")  # chi arriva dalla lotta può avere ancora il dito sul tasto
	var f := await _nuova()
	await _passa(90)
	_controlla("il tasto risulta davvero premuto", Input.is_action_pressed("salto"))
	_controlla("il tasto già premuto all'inizio non salta la scena", f.t < 3.0)
	_controlla("la scena comincia dalla draga", f._attivi.has(0))
	Input.action_release("salto")
	await _passa(5)
	Input.action_press("salto")
	await _passa(20)
	Input.action_release("salto")
	await _passa(5)
	_controlla("un tocco breve non salta", f.t < 5.0)
	_controlla("un tocco breve mostra come si salta", f._aiuto.modulate.a > 0.5)
	# ogni quadro, in ogni decimo di secondo, senza lasciare in vita quelli passati
	var troppi := 0
	var vuoti := 0
	var s := 0.0
	while s < f.durata_totale():
		f.vai_a(s)
		troppi = maxi(troppi, f._attivi.size())
		vuoti += int(f._attivi.is_empty())
		s += 0.1
	_controlla("mai più di due quadri insieme", troppi == 2)
	_controlla("mai un istante senza quadro", vuoti == 0)
	_controlla("la storia dura circa due minuti", absf(f.inizio_di("titoli") - 115.0) < 10.0)
	_controlla("tutte le voci scorrono via prima del saluto", (f.durata_titoli - f.SALUTO - 4.0) * f.VELOCITA_TITOLI >= f._altezza_titoli() - 46.0)
	f.vai_a(20.0)
	Input.action_press("salto")
	await _passa(75)
	_controlla("tenendo premuto si va ai titoli", f.t >= f.inizio_di("titoli") and not f.concluso)
	await _passa(90)
	_controlla("lo stesso tasto, ancora giù, non salta anche i titoli", not f.concluso)
	Input.action_release("salto")
	await _passa(5)
	Input.action_press("salto")
	await _passa(75)
	Input.action_release("salto")
	_controlla("tenendolo di nuovo si finisce", f.concluso and finiti == 1)
	f.queue_free()
	f = await _nuova()
	f.vai_a(f.durata_totale() - 0.2)
	await _passa(60)
	_controlla("alla fine dei titoli emette «finito» una volta sola", finiti == 2)
	_controlla("lo stato della partita non cambia", partita.stato == partita.Stato.VINTO)
	f.queue_free()
	print("FINALE: ", "tutto bene" if esito == 0 else "%d prove fallite" % esito)
	quit(esito)


func _nuova() -> Node2D:
	var f: Node2D = load("res://scenes/finale.tscn").instantiate()
	f.finito.connect(func(): finiti += 1)
	root.add_child(f)
	await process_frame
	return f


func _passa(n: int) -> void:
	for i in n:
		await process_frame


func _controlla(cosa: String, vero: bool) -> void:
	print("ok   " if vero else "NO   ", cosa)
	esito += int(not vero)
