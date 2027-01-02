extends SceneTree
## Il velo d'ombra davanti ai boss (docs/gameplay/velo-d-ombra.md), in tutte le tappe o solo in STAGE=<scena>:
##   STAGE=b_livello1 godot --headless --path . --fixed-fps 60 -s tests/prova_velo.gd
## Senza la Torcia non si passa nemmeno saltando e col salto dal muro; l'Eco non lo apre; la Torcia sì, e il boss si sveglia.

const U := 29.0
var falliti := 0
var liv: Node2D
var nives: CharacterBody2D
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	await process_frame
	var solo := OS.get_environment("STAGE")
	for eco in load("res://scripts/gioco.gd").ECOSISTEMI:
		for scena in eco:
			if solo == "" or scena.get_file().get_basename() in solo.split(","):
				await _prova(scena)
	if solo == "" or "livello1" in solo.split(","):
		await _prova_ritorno()
	print("PROVA VELO: %s" % ("tutto bene" if falliti == 0 else "%d falliti" % falliti))
	quit(falliti)


func _prova(scena: String) -> void:
	var nome := scena.get_file().get_basename()
	await _carica(scena)
	for n in get_nodes_in_group("vaso_obbligatorio"):  # il passaggio d'arma, subito prima, ha la sua prova
		n.queue_free()
	var veli := get_nodes_in_group("velo")
	_verifica("%s: c'è un velo" % nome, veli.size() == 1, veli.size())
	var velo: Node2D = veli[0]
	var soglia: float = velo.global_position.x
	var a_terra := velo.global_position + Vector2(-5.0 * U, -3.0 * U)
	# senza la Torcia: corsa e salti, anche contro il velo
	await _metti(a_terra)
	var lontano := 0.0
	for i in 300:
		Input.action_press("destra")
		if i % 24 == 0:
			Input.action_press("salto")
		elif i % 24 == 14:
			Input.action_release("salto")
		await physics_frame
		lontano = maxf(lontano, nives.global_position.x)
	_lascia()
	_verifica("%s: senza Torcia non si passa" % nome, lontano < soglia and not liv.combattimento, (lontano - soglia) / U)
	_verifica("%s: l'avviso dice dei pezzi" % nome, "Torcia" in liv.hud._suggerimento or "Torch" in liv.hud._suggerimento, liv.hud._suggerimento)
	# l'Eco
	await _metti(a_terra)
	await _spara("eco", 60)
	_verifica("%s: l'Eco non basta" % nome, not velo.aperto, "aperto")
	# la Torcia al livello I, sparando diritto
	await _metti(a_terra)
	await _spara("fascio", 60)
	_verifica("%s: la Torcia lo apre" % nome, not is_instance_valid(velo) or velo.aperto, "chiuso")
	_verifica("%s: resta aperto nel salvataggio" % nome, Partita.istantanea()["presi_livello"].has("velo"), Partita.presi_livello)
	await _attendi(50)
	for i in 240:
		Input.action_press("destra")
		await physics_frame
		if liv.combattimento:
			break
	_lascia()
	_verifica("%s: il boss si sveglia" % nome, liv.combattimento, nives.global_position.x / U)


## Chi arriva alla torre senza la Torcia torna alla rupe dalla galleria, e da lì trova abbastanza segreti.
func _prova_ritorno() -> void:
	await _carica("res://scenes/livello1.tscn")
	var g: Node2D = liv.get_children().filter(func(n): return n.get("se_manca") == "fascio")[0]
	await _metti(g.global_position + Vector2(-2.0 * U, -1.0 * U))
	_verifica("senza Torcia la galleria del ritorno si vede", g.visible, "nascosta")
	for i in 150:
		Input.action_press("rotola")
		if i > 10:
			Input.action_press("destra")
		await physics_frame
		if nives.global_position.x < 400.0 * U:
			break
	_lascia()
	await _attendi(20)
	_verifica("la galleria riporta alla rupe", absf(nives.global_position.x / U - 296.0) < 6.0, nives.global_position.x / U)
	var davanti := liv.get_children().filter(func(n): return n.is_in_group("segreto") and not n.sempre_premio and n.position.x > 296.0 * U)
	_verifica("dalla rupe in poi i segreti bastano per la Torcia", davanti.size() >= Partita.PEZZI_ARMI["fascio"], davanti.size())
	Partita.armi_possedute.append("fascio")
	await _attendi(3)
	_verifica("con la Torcia la galleria sparisce", not g.visible, "si vede")


func _carica(scena: String) -> void:
	if liv:
		liv.queue_free()
		await process_frame
	Partita.nuova_partita()
	liv = load(scena).instantiate()
	root.add_child(liv)
	nives = liv.nives
	await _attendi(5)
	for c in get_nodes_in_group("creatura"):
		c.queue_free()
	Partita.vite = 99


func _metti(p: Vector2) -> void:
	_lascia()
	nives.global_position = p
	nives.velocity = Vector2.ZERO
	for i in 90:
		await physics_frame
		if nives.is_on_floor() and i > 5:
			break
	Input.action_press("destra")
	await _attendi(4)
	_lascia()
	await _attendi(10)


func _spara(arma: String, passi: int) -> void:
	if not Partita.possiede(arma):
		Partita.armi_possedute.append(arma)
	Partita.arma = arma
	# ci si avvicina finché il velo è a tiro dell'Eco
	for i in 45:
		Input.action_press("destra")
		await physics_frame
		if get_nodes_in_group("velo").is_empty() or nives.global_position.x > get_nodes_in_group("velo")[0].global_position.x - 3.0 * U:
			break
	Input.action_release("destra")
	Input.action_press("sparo")
	await _attendi(passi)
	_lascia()


func _lascia() -> void:
	for a in ["destra", "salto", "sparo", "rotola"]:
		Input.action_release(a)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(cosa: String, vero: bool, visto: Variant) -> void:
	if vero:
		print("  ok  ", cosa)
	else:
		falliti += 1
		print("FALLITO  ", cosa, "  (", visto, ")")
