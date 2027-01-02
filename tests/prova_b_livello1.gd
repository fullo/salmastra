extends SceneTree
## Prove del livello 1 del bioma B («I Tornanti») e della Testuggine della Frana.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_b_livello1.gd

const U := 29.0
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	var liv = load("res://scenes/b_livello1.tscn").instantiate()
	root.add_child(liv)
	await _attendi(5)
	var nives = liv.nives

	# --- struttura e regole ---
	_verifica("il livello ha almeno 5 segreti", Partita.segreti_totali >= 5, Partita.segreti_totali)
	_verifica("nel livello si assembla la Valanga", Partita.armi_da_assemblare == ["valanga"], Partita.armi_da_assemblare)
	var segreti: Array = liv.get_children().filter(func(n): return n.is_in_group("segreto"))
	segreti.sort_custom(func(a, b): return a.position.x < b.position.x)
	for i in 3:
		Partita.scopri_segreto(segreti[i].id, segreti[i].premio)
	_verifica("tre segreti ricompongono la Valanga", Partita.possiede("valanga") and Partita.arma == "valanga", Partita.armi_possedute)
	var creature: Array = liv.get_children().filter(func(n): return n.is_in_group("creatura_montagna"))
	var specie := {}
	for c in creature:
		specie[c.specie] = true
	_verifica("ci sono i tre nemici comuni del bioma", specie.size() == 3, specie.keys())
	var lanterne: int = liv.get_children().filter(func(n): return n.get_script() == load("res://scripts/salvataggio.gd")).size()
	_verifica("ci sono almeno 5 lanterne", lanterne >= 5, lanterne)
	# ogni segreto sta su un appoggio (non nel vuoto): sotto c'è terreno entro mezza unità
	var sospesi := []
	for s in segreti:
		var q := PhysicsRayQueryParameters2D.create(s.global_position + Vector2(0, -10), s.global_position + Vector2(0, 0.6 * U), 1)
		q.hit_from_inside = true
		if liv.get_world_2d().direct_space_state.intersect_ray(q).is_empty():
			sospesi.append(s.id)
	_verifica("tutti i segreti sono appoggiati", sospesi.is_empty(), sospesi)

	# --- la lastra del ghiaione cede sotto i piedi ---
	for c in creature:
		c.process_mode = Node.PROCESS_MODE_DISABLED
	nives.global_position = Vector2(205.5 * U, -8.2 * U)
	nives.velocity = Vector2.ZERO
	await _attendi(70)
	_verifica("la lastra di ghiaione cede e si cade", nives.global_position.y > -6.0 * U, nives.global_position / U)

	# --- i sassi dal costone: l'ombra resta fino all'impatto e all'ultimo è larga quanto il sasso ---
	var costone = get_nodes_in_group("costone")[0]
	nives.global_position = Vector2(218.0 * U, -8.2 * U)
	nives.velocity = Vector2.ZERO
	var ombra_max := 0.0
	var ombra_in_volo := true
	var caduti := 0
	for i in 60 * 5:
		await physics_frame
		if is_instance_valid(costone._sasso) and not costone._sasso.is_queued_for_deletion():
			ombra_max = maxf(ombra_max, costone.ombra())
			ombra_in_volo = ombra_in_volo and costone.ombra() >= 0.5
			caduti = 1
	_verifica("l'ombra del sasso resta finché cade e arriva alla sua larghezza", caduti == 1 and ombra_in_volo and ombra_max > 0.93, [caduti, ombra_in_volo, ombra_max])
	_verifica("l'ombra segue il pendio", absf(costone._pendio) > 0.2, costone._pendio)

	# --- la Testuggine ---
	Partita.nuova_partita()
	Partita.armi_possedute = ["rosa", "dischi"]
	Partita.arma = "rosa"
	nives.global_position = Vector2((liv.ARENA_X0 + 3.0) * U, -(liv.ARENA_Y0 + 0.6) * U)
	nives.velocity = Vector2.ZERO
	nives.punto_ripartenza = nives.global_position
	await _attendi(20)
	_verifica("entrando nell'arena si sveglia la Testuggine", liv.combattimento and is_instance_valid(liv.boss) and liv.boss.stato != "dorme", liv.boss.stato if liv.boss else null)
	var boss = liv.boss
	nives.set_physics_process(false)
	nives.global_position = Vector2((liv.ARENA_X0 + 1.8) * U, -(liv.ARENA_Y0 + 4.4) * U)  # sul cornicione
	var visti := {}
	var massi := false
	for i in 60 * 14:
		await physics_frame
		visti[boss.stato] = true
		if get_nodes_in_group("masso").size() > 0:
			massi = true
		if boss.stato == "ribaltata":
			break
	_verifica("scuote il guscio e fa rotolare massi", massi, visti.keys())
	_verifica("sputa la ghiaia", visti.has("ghiaia"), visti.keys())
	_verifica("scende a macina e contro la parete si ribalta", boss.stato == "ribaltata", visti.keys())
	var dall_urto := get_nodes_in_group("costone").filter(func(c): return c.una_volta)
	_verifica("l'urto fa cadere due sassi con la loro ombra", dall_urto.size() == 2, dall_urto.size())
	var ombra_urto := 0.0
	for i in 60 * 3:
		await physics_frame
		for c in get_nodes_in_group("costone"):
			if c.una_volta:
				ombra_urto = maxf(ombra_urto, c.ombra())
	_verifica("i due sassi toccano terra larghi quanto l'ombra e poi spariscono", ombra_urto > 0.93 and get_nodes_in_group("costone").filter(func(c): return c.una_volta).is_empty(), ombra_urto)
	var energia_prima: float = Partita.energia
	_verifica("sul cornicione la macina non arriva", Partita.energia >= energia_prima and Partita.vite == 3, [Partita.energia, Partita.vite])
	var v0: int = boss.vita
	boss.colpo("cuore", 1)
	_verifica("ribaltata, il cuore prende danno", boss.vita == v0 - 1, [v0, boss.vita])
	for i in 40:
		boss.colpo("cuore", 1)
	_verifica("a ogni ribaltata il cuore regge al più 20", boss.vita == v0 - 20, [v0, boss.vita])
	v0 = boss.vita
	boss.colpo("guscio", 5)
	_verifica("il guscio para", boss.vita == v0, boss.vita)
	# a terra, senza riparo, la macina travolge anche a sfera
	var scivola := {}  # si sposta solo rotolando: in ogni altra posa sembrerebbe scivolare
	var prima: float = boss.global_position.x
	for i in 60 * 10:
		await physics_frame
		if absf(boss.global_position.x - prima) > 0.1 and boss._sprite.animation != "rotola" and boss.stato != "rialza":
			scivola[boss._sprite.animation] = true
		if boss._sprite.animation == "chiusura":
			scivola["zampa alzata"] = true
		prima = boss.global_position.x
		if boss.stato == "attesa":
			break
	_verifica("risale rotolando, mai scivolando con una zampa alzata", scivola.is_empty(), scivola.keys())
	_verifica("si rimette in piedi e torna su", boss.stato == "attesa", boss.stato)
	v0 = boss.vita
	boss.colpo("testa", 3)
	_verifica("in attesa la testa prende un terzo del danno", boss.vita == v0 - 1, [v0, boss.vita])
	# la volta dopo risale a piedi: la testa resta fuori e le zampe seguono la strada fatta
	boss.global_position.x = boss.x_sinistra + boss.RAGGIO_MACINA + 4.0
	boss._cambia("ribaltata")
	boss._anima("ribaltata")
	var pose := {}
	var testa_ferita := false
	prima = boss.global_position.x
	for i in 60 * 16:
		await physics_frame
		if boss.stato == "risale" and absf(boss.global_position.x - prima) > 0.1:
			pose[boss._sprite.animation] = true
			if not testa_ferita:
				v0 = boss.vita
				boss.colpo("testa", 3)
				testa_ferita = boss.vita == v0 - 1
		prima = boss.global_position.x
		if boss.stato == "attesa":
			break
	_verifica("la seconda volta risale camminando", pose.size() == 1 and pose.has(&"cammina") and boss.stato == "attesa" and is_equal_approx(boss.global_position.x, boss.x_casa), [pose.keys(), boss.stato])
	_verifica("mentre cammina la testa si può colpire", testa_ferita, boss.vita)
	# sconfitta: il livello si chiude
	boss.vita = 1
	boss._cambia("ribaltata")
	boss.colpo("cuore", 1)
	for i in 60 * 5:
		await physics_frame
		if Partita.stato == Partita.Stato.VINTO:
			break
	_verifica("sconfitta la Testuggine il livello è superato", Partita.stato == Partita.Stato.VINTO and liv.vinto, Partita.stato)

	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "NO", falliti])
	quit(1 if falliti > 0 else 0)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, dato = null) -> void:
	if not ok:
		falliti += 1
	print(("  ok   " if ok else "  NO   ") + nome + ("" if ok else "   -> " + str(dato)))
