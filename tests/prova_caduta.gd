extends SceneTree
## Prova della vita persa, del contatto coi mostri e della Rosa che cresce:
##   godot --headless --path . --fixed-fps 60 -s tests/prova_caduta.gd
## Con FOTO=1 (e xvfb-run, --rendering-driver opengl3) salva le foto in /tmp/caduta_*.png.

const U := 29.0
var gioco
var Partita
var fallite := 0


func _verifica(nome: String, ok: bool, dettaglio = "") -> void:
	print(("  OK  " if ok else "  NO  ") + nome + ("" if ok else "  -> " + str(dettaglio)))
	if not ok:
		fallite += 1


func _attendi(n: int) -> void:
	for i in n: await physics_frame


func _foto(nome: String) -> void:
	if OS.get_environment("FOTO") == "":
		return
	await process_frame
	var img: Image = root.get_texture().get_image()
	img.resize(1280, 720, Image.INTERPOLATE_NEAREST)
	img.save_png("/tmp/caduta_%s.png" % nome)


func _tasto(azione: String) -> void:
	Input.action_press(azione)
	await process_frame
	await process_frame
	Input.action_release(azione)


func _schegge() -> int:
	return gioco.livello.get_children().filter(func(n): return n is Area2D and n.get("direzione") != null and n.get("durata") != null).size()


func _initialize():
	await process_frame
	Partita = root.get_node("Partita")
	gioco = load("res://scenes/main.tscn").instantiate()
	root.add_child(gioco)
	await _attendi(5)
	gioco._nuova_partita()
	await _attendi(30)
	await _scrigno()
	await _caduta()
	await _vuoto()
	await _contatto()
	await _rosa()
	await _ultima_vita()
	print("RISULTATO: %s (%d prove fallite)" % ["OK" if fallite == 0 else "FALLITO", fallite])
	quit(1 if fallite else 0)


## Lo scrigno nella parete di partenza: compare solo sparando alla parete all'altezza di un salto.
func _scrigno() -> void:
	var nives = gioco.nives
	var s = gioco.livello.get_children().filter(func(n): return n.is_in_group("segreto") and n.id == "parete_di_partenza")[0]
	nives.global_position = Vector2(-9 * U, -0.1 * U)
	await _attendi(20)
	Input.action_press("sinistra")
	await _attendi(4)
	Input.action_release("sinistra")
	Input.action_press("sparo")
	await _attendi(60)
	_verifica("sparando da terra non compare niente", not s.visible, s.visible)
	Input.action_press("sinistra")
	await _attendi(40)
	Input.action_release("sinistra")
	_verifica("e passandoci sopra non si prende", not s.aperto, s.aperto)
	Input.action_release("sparo")
	nives.global_position = Vector2(-7 * U, -0.1 * U)
	await _attendi(30)
	nives.verso = -1
	for k in 2:
		Input.action_press("salto")
		Input.action_press("sparo")
		await _attendi(40)
		Input.action_release("salto")
		await _attendi(25)
	Input.action_release("sparo")
	_verifica("sparando in salto lo scrigno compare", s.visible and not s.aperto, [s.visible, s.aperto])
	await _attendi(40)
	await _foto("scrigno")
	Input.action_press("sinistra")
	await _attendi(45)
	Input.action_release("sinistra")
	await _attendi(80)
	_verifica("dà il potenziamento della Rosa, non un pezzo della Torcia", s.aperto and Partita.livello_arma("rosa") == 2 and Partita.pezzi["fascio"] == 0 and Partita.segreti_livello.has("parete_di_partenza"), [s.aperto, Partita.livelli_armi, Partita.pezzi])
	Partita.livelli_armi["rosa"] = 1


func _caduta() -> void:
	var nives = gioco.nives
	nives.global_position = Vector2(5 * U, -0.1 * U)
	await _attendi(20)
	nives.ferisci(500.0, nives.global_position + Vector2(20, 0))
	_verifica("la vita si perde subito e il gioco si ferma", Partita.vite == 2 and Partita.stato == Partita.Stato.CADUTA and paused and Partita.energia == 0.0, [Partita.vite, Partita.stato, paused])
	_verifica("durante la caduta non si perdono altre vite", not Partita.danno(500.0) and not Partita.precipita() and Partita.vite == 2, Partita.vite)
	var pose := {}
	for i in 68:
		await physics_frame
		pose[nives._sprite.frame] = true
		if i in [4, 24, 45, 60]:
			await _foto("posa_%d" % i)
	_verifica("quando restano altre vite Nives cade in ginocchio", nives._sprite.animation == "caduta" and nives._sprite.frame == 11 and pose.size() == 12, [nives._sprite.animation, pose.keys()])
	_verifica("resta dov'è caduta, a terra", nives.global_position.x < 5 * U and nives.global_position.x > 1 * U and absf(nives.global_position.y) < 4.0, nives.global_position / U)
	await _attendi(30)
	_verifica("compare la schermata", gioco._strato.visible and gioco._titolo.text == "NIVES È CADUTA" and gioco._quadro.visible, gioco._titolo.text)
	await _foto("schermata")
	await _attendi(200)
	_verifica("la schermata aspetta chi gioca", Partita.stato == Partita.Stato.CADUTA and paused, Partita.stato)
	await _tasto("salto")
	await _attendi(6)
	_verifica("si riparte dalla lanterna con l'energia piena", nives.global_position.distance_to(nives.punto_ripartenza) < 10.0 and Partita.in_gioco() and not paused and Partita.energia == Partita.ENERGIA_MAX, [nives.global_position / U, Partita.stato, paused])
	_verifica("in piedi, ferma, col tasto che non la fa saltare", nives._sprite.animation != "caduta" and absf(nives.velocity.y) < 60.0, [nives._sprite.animation, nives.velocity])
	_verifica("la telecamera è già su Nives", gioco.livello.camera.global_position.distance_to(nives.global_position) < 120.0, gioco.livello.camera.global_position)
	await _foto("ripartenza")
	nives._invulnerabile = 0.0
	# in forma raccolta
	Input.action_press("rotola")
	await _attendi(20)
	Partita.danno(500.0)
	Input.action_release("rotola")
	await _attendi(80)
	_verifica("anche dalla forma raccolta finisce in ginocchio", nives._sprite.animation == "caduta" and nives._sprite.frame == 11, nives._sprite.frame)
	await _attendi(100)
	await _tasto("sparo")
	await _attendi(6)
	_verifica("e si rialza in piedi", not nives.raccolta and Partita.in_gioco() and not paused, nives.raccolta)


func _vuoto() -> void:
	Partita.vite = 3
	Partita.precipita()
	await _attendi(20)
	_verifica("nel vuoto continua a cadere", gioco.nives.global_position.y > 1.0 * U, gioco.nives.global_position)
	await _attendi(80)
	_verifica("la schermata dice che è precipitata", gioco._testo.text.contains("precipitata") and gioco._quadro.visible, gioco._testo.text)
	await _tasto("salto")
	await _attendi(6)
	_verifica("dal vuoto alla lanterna", gioco.nives.global_position.distance_to(gioco.nives.punto_ripartenza) < 10.0 and Partita.vite == 2, Partita.vite)


func _contatto() -> void:
	var nives = gioco.nives
	for specie in ["rondine", "scarabeo", "verme"]:
		var m = load("res://scripts/mostro.gd").new()
		m.specie = specie
		m.position = Vector2(0, -400)
		gioco.livello.add_child(m)
		for boss in [false, true]:
			Partita.energia = Partita.ENERGIA_MAX
			nives._invulnerabile = 0.0
			gioco.livello.hud.boss = m if boss else null
			nives.tocca_nemico(m)
			_verifica("%s%s: il contatto toglie una casella intera" % [specie, " durante un boss" if boss else ""], is_equal_approx(Partita.energia, Partita.ENERGIA_MAX * 0.8), Partita.energia)
		gioco.livello.hud.boss = null
		if specie == "scarabeo":
			m.sentinella = true
			Partita.energia = Partita.ENERGIA_MAX
			nives._invulnerabile = 0.0
			nives.tocca_nemico(m)
			_verifica("la Sentinella, che è un boss, resta com'era", is_equal_approx(Partita.energia, Partita.ENERGIA_MAX - m.danno_contatto), Partita.energia)
			m.sentinella = false
		m.queue_free()
	Partita.energia = Partita.ENERGIA_MAX
	await _attendi(60)


func _rosa() -> void:
	var nives = gioco.nives
	Partita.arma = "rosa"
	nives.global_position = nives.punto_ripartenza
	await _attendi(60)
	var attesi := {"res://scenes/livello1.tscn": [1, 2, 3, 4, 4], "res://scenes/stage_boss_a.tscn": [1, 2, 3, 4, 4], "res://scenes/b_livello1.tscn": [3, 3, 3, 4, 5], "res://scenes/e_livello3.tscn": [3, 3, 3, 4, 5]}
	var vero: String = Partita.livello_corrente
	for scena in attesi:
		Partita.livello_corrente = scena
		var visti := []
		for l in [1, 2, 3, 4, 5]:
			Partita.livelli_armi["rosa"] = l
			await _attendi(50)
			nives._spara()
			visti.append(_schegge())
		_verifica("Rosa in %s: %s colpi" % [scena.get_file(), attesi[scena]], visti == attesi[scena], visti)
	Partita.livello_corrente = vero
	for i in 9:
		for a in ["rosa", "dischi"]:
			Partita.arma = a
			Partita.potenzia(a)
	_verifica("la Rosa ha cinque livelli, le altre armi tre", Partita.livelli_armi["rosa"] == 5 and Partita.livelli_armi["dischi"] == 3, Partita.livelli_armi)
	# l'ancora del Paguro rimasta a terra dopo una caduta: colpirla chiudeva il gioco
	var parte: Area2D = load("res://scripts/paguro.gd").Parte.new()
	var boss_sparito := Node.new()
	parte.boss = boss_sparito
	boss_sparito.free()
	parte.colpisci(1)
	parte.urto(1)
	parte.free()
	_verifica("un pezzo di un boss sparito si può colpire senza danni", true, "")
	var salvata: Dictionary = Partita.istantanea()
	Partita.ripristina(salvata)
	_verifica("riprendendo la partita la Rosa resta com'era", Partita.livelli_armi["rosa"] == 5, Partita.livelli_armi)
	salvata.erase("rosa_a_cinque")
	salvata["livelli_armi"]["rosa"] = 2
	Partita.ripristina(salvata)
	_verifica("una partita salvata prima della 0.8.3 tiene i suoi tre colpi", Partita.livelli_armi["rosa"] == 3, Partita.livelli_armi)
	Partita.arma = "rosa"
	Partita.livelli_armi["rosa"] = 1


func _ultima_vita() -> void:
	Partita.vite = 1
	Partita.danno(500.0)
	_verifica("anche all'ultima vita prima si accascia", Partita.stato == Partita.Stato.CADUTA and gioco.menu.pagina == "", Partita.stato)
	await _attendi(160)
	_verifica("poi la partita è finita", Partita.stato == Partita.Stato.FINE and gioco.menu.pagina == "fine", gioco.menu.pagina)
	await _foto("fine")
	await _attendi(30)
	gioco.menu._conferma()
	await _attendi(6)
	_verifica("e si può continuare", Partita.in_gioco() and Partita.vite == 3 and gioco.nives._sprite.animation != "caduta", Partita.vite)
