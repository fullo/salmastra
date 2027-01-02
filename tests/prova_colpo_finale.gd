extends SceneTree
## Il colpo finale al Paguro dato con una mina, su tutti e due i lati dell'arena, senza usare la posizione esatta:
## Nives va dove l'ombra guida mostra la mossa e la ripete coi tasti. Con lo schermo lascia le foto in /tmp/finale_*.png.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_colpo_finale.gd
##   LINGUA=en TOCCO=1 xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 -s tests/prova_colpo_finale.gd

const U := 29.0
var falliti := 0


func _initialize() -> void:
	await process_frame  # prima le parti comuni (Partita, Comandi) non ci sono
	if OS.get_environment("LINGUA") != "":
		TranslationServer.set_locale(OS.get_environment("LINGUA"))
	for lato in [1.0, -1.0]:
		await _prova(lato)
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _prova(lato: float) -> void:
	var nome := "destra" if lato > 0.0 else "sinistra"
	var partita: Node = root.get_node("/root/Partita")
	if OS.get_environment("TOCCO") != "":
		root.get_node("/root/Comandi").tocco = true
	partita.nuova_partita()
	var liv: Node2D = load("res://scenes/stage_boss_a.tscn").instantiate()
	liv.fase_boss = 3
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	var nives: CharacterBody2D = liv.nives
	nives._invulnerabile = 9999.0
	nives.global_position = Vector2((liv.ARENA_X0 + 10.5) * U, -23.1 * U)
	await _attendi(5)
	var b: Node2D = liv.boss
	for i in 900:
		if b.stato == "aggrappato":
			break
		await physics_frame
	b._lato = lato
	b._dir = -lato
	b.position = b._cornicione(lato)
	b.vita = 1
	b.lente_aperta = true
	b.ferisci(5, "lente")
	for i in 300:
		if b.stato == "appiglio":
			break
		await physics_frame
	await _attendi(60)
	_verifica(nome + ": dopo un secondo nessun aiuto", b._guida == null, b._t)
	await _foto(nome + "_1")
	var energia: float = partita.energia
	await _attendi(200)
	_verifica(nome + ": dopo quattro secondi arriva l'aiuto", b._guida != null, b._t)
	# Nives va dal centro verso l'ombra e ripete la mossa
	nives.global_position.x = b._guida.position.x - lato * 4.0 * U
	await _attendi(60)
	for i in 400:  # l'attimo in cui l'ombra posa la mina
		if b._guida._forza >= 1.0 and absf(fmod(b._guida._t, 3.15) - 1.4) < 0.05:
			break
		await physics_frame
	await _foto(nome + "_2")
	var verso := "destra" if lato > 0.0 else "sinistra"
	Input.action_press(verso)
	for i in 200:
		if (b._guida.position.x - nives.global_position.x) * lato < 0.5 * U:
			break
		if nives.is_on_wall() and nives.is_on_floor():  # il pilastro in mezzo si scavalca
			Input.action_press("salto")
		elif nives.velocity.y > 0.0:
			Input.action_release("salto")
		await physics_frame
	Input.action_release("salto")
	Input.action_release(verso)
	await _attendi(20)
	Input.action_press("giu")
	await _attendi(10)
	Input.action_press("sparo")
	await _attendi(3)
	Input.action_release("sparo")
	await _attendi(3)
	Input.action_release("giu")
	_verifica(nome + ": la mina non basta posarla, deve esplodere", not b._vinto, b.stato)
	await _attendi(150)
	_verifica(nome + ": la mina posata dove mostra l'ombra sconfigge il paguro", b._vinto, b.stato)
	_verifica(nome + ": la mina non ferisce Nives", partita.energia == energia, partita.energia)
	_verifica(nome + ": imparata la mossa, l'ombra se ne va", not is_instance_valid(b._guida), b._guida)
	liv.queue_free()
	await _attendi(5)


func _foto(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("/tmp/finale_%s%s.png" % [nome, OS.get_environment("LINGUA")])


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
