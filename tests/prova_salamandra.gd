extends SceneTree
## Prove della Salamandra di Brina (boss del livello 3 del bioma B): l'arena si chiude, il sacco è
## l'unico punto debole e solo quando è acceso, il fiato ferisce solo da vicino, la coda fa cadere
## blocchi sui punti segnati, la parete, la sconfitta apre la discesa finale e il livello finisce.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_salamandra.gd

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/b_livello3.tscn").instantiate()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.process_mode = Node.PROCESS_MODE_DISABLED
	await _entra()
	var b: Node2D = liv.boss
	_verifica("sulla sella comincia lo scontro", b != null and liv.combattimento, liv.combattimento)
	await _attendi(150)
	_verifica("la Salamandra scende sulla sella", b.stato == "cammina" and absf(b.global_position.y - b.suolo) < 2.0, [b.stato, b.global_position.y - b.suolo])
	# il sacco spento para i colpi
	var v0: int = b.vita
	b.ferisci(5, "sacco")
	b.ferisci(5, "corpo")
	_verifica("col sacco spento i colpi non contano", b.vita == v0, b.vita)
	# fiato: il sacco si accende e prende danno; il soffio ferisce da vicino ma non da lontano
	await _davanti(3.0)
	b._inizia_fiato()
	await _attendi(10)
	_verifica("prendendo fiato il sacco si accende", b.sacco_acceso, b.sacco_acceso)
	b.ferisci(5, "sacco")
	_verifica("il sacco acceso prende danno", b.vita == v0 - 5, b.vita)
	var e0: float = Partita.energia
	await _attendi(90)
	_verifica("il fiato ferisce Nives da vicino", Partita.energia < e0 or Partita.vite < 3, Partita.energia)
	await _attendi(120)
	await _davanti(9.0)
	b._inizia_fiato()
	e0 = Partita.energia
	await _attendi(140)
	_verifica("lontano dalla bocca il fiato non arriva", Partita.energia == e0, [Partita.energia, e0])
	await _attendi(120)
	# coda: tre segni a terra e poi i blocchi
	b._inizia_coda()
	await _attendi(40)
	_verifica("la coda segna tre punti dove cadranno i blocchi", b._segni.size() >= 3, b._segni.size())
	await _attendi(120)
	_verifica("i blocchi sono caduti", b._segni.is_empty(), b._segni.size())
	await _attendi(60)
	# parete: sale sulla cresta, il sacco si accende e sputa schegge
	b._inizia_parete()
	var sputi := 0
	var acceso := false
	for i in 400:
		await physics_frame
		acceso = acceso or b.sacco_acceso
		sputi = maxi(sputi, root.get_tree().get_nodes_in_group("proiettile_nemico").size())
		if b.stato == "cammina":
			break
	_verifica("sulla parete il sacco si accende", acceso, acceso)
	_verifica("dalla parete sputa schegge", sputi > 0, sputi)
	_verifica("poi torna giù sulla sella", b.stato == "cammina" and absf(b.global_position.y - b.suolo) < 2.0, b.stato)
	await _figura_e_colpi(b)
	# furia sotto metà vita
	b.vita = b.VITA / 2 + 2
	b._accendi(true)
	b.ferisci(5, "sacco")
	_verifica("sotto metà vita si infuria", b.furia, b.furia)
	# finite le vite durante lo scontro, l'arena torna com'era
	Partita.vite = 1
	Partita.danno(500.0)
	await _attendi(10)
	Partita.continua()
	paused = false
	nives.riparti()
	_verifica("finite le vite lo scontro ricomincia da capo", not liv.combattimento and not is_instance_valid(b), liv.combattimento)
	await _entra()
	b = liv.boss
	await _attendi(120)
	# sconfitta
	b.vita = 3
	b._accendi(true)
	b.ferisci(5, "sacco")
	_verifica("con il sacco colpito a fondo la Salamandra cede", b.stato == "sconfitta", b.stato)
	await _attendi(220)
	_verifica("la Salamandra è sconfitta", liv.vinto, liv.vinto)
	await _attendi(90)
	_verifica("la cresta di destra si apre", not is_instance_valid(liv._cresta_destra), is_instance_valid(liv._cresta_destra))
	Input.action_press("destra")
	for i in 600:
		await physics_frame
		if Partita.stato == Partita.Stato.VINTO:
			break
	Input.action_release("destra")
	_verifica("giù per la discesa finale il livello è superato", Partita.stato == Partita.Stato.VINTO, P())
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


## Il disegno e le zone colpibili coincidono: le zampe toccano neve e parete, i colpi non attraversano il corpo
## e, a sacco acceso, un colpo mirato dal davanti (o in diagonale quando è sulla parete) fa danno.
func _figura_e_colpi(b: Node2D) -> void:
	var spr: AnimatedSprite2D = b._sprite
	for a in ["cammina", "carica", "soffio", "coda"]:
		var sollevate := 0
		for i in spr.sprite_frames.get_frame_count(a):
			var img: Image = spr.sprite_frames.get_frame_texture(a, i).get_image()
			# la zampa davanti e quella di dietro, le due sempre posate
			for fascia in [[75, 125], [135, 190]]:
				var fondo := 0
				for x in range(fascia[0], fascia[1]):
					for y in range(img.get_height() - 1, fondo, -1):
						if img.get_pixel(x, y).a > 0.5:
							fondo = y
							break
				if fondo + spr.offset.y < -1.0:
					sollevate += 1
		_verifica("%s: le zampe posate toccano terra" % a, sollevate == 0, sollevate)
	b.set_physics_process(false)
	nives.set_physics_process(false)
	nives.global_position = Vector2(b.x_sinistra + 30.0, b.suolo - 200.0)
	b.global_position = Vector2((b.x_sinistra + b.x_destra) * 0.5, b.suolo)
	var spazio := b.get_world_2d().direct_space_state
	for dir in [-1.0, 1.0]:
		for a in ["cammina", "soffio", "coda"]:
			b._dir = dir
			b._pezzi.scale.x = -dir
			b._accendi(false)
			spr.play(a)
			spr.pause()
			spr.frame = 0
			b._aggiorna_sagome()
			await _attendi(3)
			var img: Image = spr.sprite_frames.get_frame_texture(a, 0).get_image()
			var pieni := 0
			var presi := 0
			for y in range(0, 140, 5):
				for x in range(20 if a != "soffio" else 82, img.get_width(), 5):
					if img.get_pixel(x, y).a < 0.5:
						continue
					pieni += 1
					var q := PhysicsShapeQueryParameters2D.new()
					var c := CircleShape2D.new()
					c.radius = 4.0
					q.shape = c
					q.transform = Transform2D(0.0, spr.to_global(Vector2(x, y) + spr.offset))
					q.collision_mask = 4
					q.collide_with_areas = true
					q.collide_with_bodies = false
					if not spazio.intersect_shape(q, 1).is_empty():
						presi += 1
			_verifica("%s verso %d: i colpi non attraversano il corpo" % [a, int(dir)], presi >= pieni * 0.93, "%d/%d" % [presi, pieni])
	b.set_physics_process(true)
	nives.set_physics_process(true)
	# il fiato, da in piedi e sparando dritto
	b._cambia("cammina")
	b._a.x = 9.0
	b.vita = b.vita_max  # qui non deve infuriarsi
	await _davanti(7.5)
	b._inizia_fiato()
	await _spara(b, [], "sparando dritto dal davanti il sacco prende danno")
	# la parete, mirando in diagonale
	while b.stato == "fiato":
		await physics_frame
	for a_destra in [true, false]:
		b._cambia("cammina")
		b._a.x = 9.0
		b.global_position.x = b.x_destra - 120.0 if a_destra else b.x_sinistra + 120.0
		nives.global_position = Vector2(b.x_destra - 7.0 * U if a_destra else b.x_sinistra + 7.0 * U, b.suolo - 2)
		b._inizia_parete()
		while not b.sacco_acceso:
			await physics_frame
		nives.global_position = Vector2(b.x_destra - 7.0 * U if a_destra else b.x_sinistra + 7.0 * U, b.suolo - 2)
		_verifica("sulla parete le zampe toccano il muro", absf(b.global_position.x - (b.x_destra if a_destra else b.x_sinistra)) < 1.0, b.global_position.x)
		await _spara(b, ["mira_ferma", "su", "destra" if a_destra else "sinistra"], "sulla parete un colpo in diagonale arriva al sacco")
		while b.stato == "parete":
			await physics_frame
	Partita.energia = 50.0


func _spara(b: Node2D, tasti: Array, nome: String) -> void:
	var verso := "destra" if b.global_position.x > nives.global_position.x else "sinistra"
	Input.action_press(verso)
	await _attendi(2)
	Input.action_release(verso)
	var v: int = b.vita
	for a in tasti + ["sparo"]:
		Input.action_press(a)
	await _attendi(60)
	for a in tasti + ["sparo"]:
		Input.action_release(a)
	_verifica(nome, b.vita < v, v - b.vita)


func _entra() -> void:
	Partita.nuova_partita()
	nives.global_position = Vector2(545 * U, -33.9 * U)
	nives.velocity = Vector2.ZERO
	nives.punto_ripartenza = nives.global_position
	await _attendi(4)
	Input.action_press("destra")
	for i in 200:
		await physics_frame
		if liv.combattimento:
			break
	Input.action_release("destra")


## Mette Nives a d unità davanti alla bocca della Salamandra.
func _davanti(d: float) -> void:
	var b: Node2D = liv.boss
	var x: float = clampf(b.bocca().x + b.get("_dir") * d * U, b.x_sinistra + U, b.x_destra - U)
	nives.global_position = Vector2(x, b.suolo - 2)
	nives.velocity = Vector2.ZERO
	nives.set("_invulnerabile", 0.0)
	Partita.energia = 100.0  # più del massimo: qui si provano le mosse, non la resistenza
	await _attendi(2)


func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame
	while root.get_node("Partita").stato == 5:  # CADUTA: Nives si accascia, poi riparte dalla lanterna
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
