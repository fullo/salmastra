extends SceneTree
## Prova delle officine: in vista all'inizio dei livelli dei biomi A e B, spente finché non c'è da scegliere; nascoste nei livelli
## 2 e 3 dei biomi C, D, E; dallo scrigno della
## stessa stanza ci si arriva a piedi, Su apre l'arsenale, e si può rifare.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_officine.gd
## Con FOTO=1 (e un video vero, senza --headless) salva /tmp/officina_*.png.

const U := 29.0
const CON := ["c_livello2", "c_livello3", "d_livello2", "d_livello3", "e_livello2", "e_livello3"]
const IN_VISTA := ["livello1", "livello2", "livello3", "b_livello1", "b_livello2", "b_livello3"]
var falliti := 0
var gioco: Node
var Partita: Node:
	get: return root.get_node("/root/Partita")


func _initialize() -> void:
	await process_frame
	gioco = load("res://scenes/main.tscn").instantiate()
	root.add_child(gioco)
	await _attendi(30)
	gioco._nuova_partita()
	await _attendi(10)
	var seq: Array = gioco.sequenza()
	for i in seq.size():
		var nome: String = seq[i].get_file().get_basename()
		_equipaggia(5)
		gioco._vai_allo_stage(i)
		await _attendi(15)
		var officine := get_nodes_in_group("officina").filter(func(n): return not n.is_queued_for_deletion())
		_verifica("%s: officine" % nome, officine.size() == (1 if nome in CON + IN_VISTA else 0), officine.size())
		if not officine.is_empty():
			await _prova(nome, officine[0])
	print("RISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "FALLITO", falliti])
	quit(1 if falliti else 0)


func _equipaggia(n: int) -> void:
	Partita.armi_possedute = Partita.ARMI.slice(0, n)
	Partita.messe_via = Partita.ARMI.slice(5, n)
	Partita.arma = "rosa"
	Partita.arsenale_da_rifare = false


func _prova(nome: String, o: Node2D) -> void:
	var nives: CharacterBody2D = gioco.nives
	for c in get_nodes_in_group("creatura"):
		c.process_mode = Node.PROCESS_MODE_DISABLED
	nives.set("_invulnerabile", 999.0)
	# dallo scrigno della stanza al banco, camminando
	var scrigni := get_nodes_in_group("segreto").filter(func(s): return not s.is_queued_for_deletion() and absf(s.global_position.y - o.global_position.y) < 5.0)
	scrigni.sort_custom(func(a, b): return absf(a.global_position.x - o.global_position.x) < absf(b.global_position.x - o.global_position.x))
	nives.global_position = (o.global_position + Vector2(-9 * U, -30)) if o.in_vista else scrigni[0].global_position + Vector2(0, -2)
	nives.velocity = Vector2.ZERO
	Partita.armi_da_assemblare = []
	await _attendi(20)
	for k in 400:
		var dx: float = o.global_position.x - nives.global_position.x
		_rilascia()
		# sul vetro si scivola: ci si ferma prima, e se serve si riprova
		if absf(dx + nives.velocity.x * 0.35) < 14.0 or signf(nives.velocity.x) == signf(dx) and absf(nives.velocity.x) * 0.35 > absf(dx):
			await physics_frame
			if absf(dx) < 14.0 and absf(nives.velocity.x) < 5.0:
				break
			continue
		Input.action_press("destra" if dx > 0.0 else "sinistra")
		if nives.is_on_wall() or k % 60 > 50:
			Input.action_press("salto")
		await physics_frame
	_rilascia()
	await _attendi(40)
	_verifica("%s: ci si arriva a piedi" % nome, o.trovata != o.in_vista and nives.is_on_floor() and nives.global_position.distance_to(o.global_position) < 40.0, (nives.global_position - o.global_position).round())
	if OS.has_environment("FOTO"):
		await _attendi(60)
		root.get_viewport().get_texture().get_image().save_png("/tmp/officina_%s.png" % nome)
	await _premi("su")
	await _attendi(15)
	_verifica("%s: con quattro armi non c'è niente da scegliere" % nome, not paused and not gioco.menu.aperto(), gioco.menu.pagina)
	if o.in_vista:
		_verifica("%s: spenta e muta" % nome, o.spenta() and not o.is_in_group("luce") and not "Officina" in str(gioco.livello.hud.get("_suggerimento")), gioco.livello.hud.get("_suggerimento"))
	_equipaggia(7)
	await _attendi(5)
	_verifica("%s: con sei armi è accesa" % nome, not o.spenta() and o.trovata and o.is_in_group("luce"), o.get_groups())
	var altra := "calamita" if nome.begins_with("d_") else "folgore"  # nel deserto la Folgore non si rimette via
	for giro in 2:
		await _premi("su")
		await _attendi(60)
		_verifica("%s: Su apre l'arsenale (%d)" % [nome, giro + 1], paused and gioco.menu.pagina == "arsenale", gioco.menu.pagina)
		if gioco.menu.pagina != "arsenale":
			return
		for a in (["rosa", altra] if giro == 0 else [altra, "rosa"]):
			gioco.menu.indice = gioco.menu.voci.map(func(v): return v[0]).find(a)
			await _premi("conferma")
			await _attendi(4)
		gioco.menu.indice = gioco.menu.voci.size() - 1
		await _premi("conferma")
		await _attendi(20)
		_verifica("%s: cambio fatto (%d)" % [nome, giro + 1], not paused and Partita.porta(altra) == (giro == 0) and Partita.porta("rosa") == (giro == 1) and Partita.armi_portate().size() == 4, Partita.armi_portate())


func _rilascia() -> void:
	for k in ["destra", "sinistra", "salto"]:
		Input.action_release(k)


func _premi(azione: String) -> void:
	Input.action_press(azione)
	await physics_frame
	await physics_frame
	await process_frame
	Input.action_release(azione)
	await physics_frame


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
