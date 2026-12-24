extends SceneTree
## Prove delle parti comuni del bioma C (grotta): l'Eco, i cristalli, i rumori, le stalattiti e i tre nemici.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_grotta.gd

const U := 29.0
var falliti := 0
var liv: Node2D
var nives: CharacterBody2D
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://tests/sala_grotta.gd").new()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	nives.set_physics_process(false)

	# --- l'Eco si ricompone e spara ---
	Partita.inizia_livello("prova", 5, ["eco"])
	for i in 3:
		Partita.scopri_segreto("p%d" % i, "rosa")
	_verifica("tre pezzi ricompongono l'Eco", Partita.possiede("eco") and Partita.arma == "eco", Partita.armi_possedute)
	var cristallo = _nuovo("res://scripts/grotta/cristallo.gd", Vector2(4, 0))
	var falsa = liv._falsa(2, 0, 3, 3)
	nives.global_position = Vector2(0, -2)
	nives.mira = Vector2.RIGHT
	Partita.livelli_armi["eco"] = 2  # la risonanza oltre le pareti arriva al livello II
	nives._spara()
	await _attendi(40)
	_verifica("l'Eco rivela la parete falsa", not is_instance_valid(falsa) or falsa._rivelata, falsa)
	_verifica("l'Eco attraversa la parete e accende il cristallo", cristallo.acceso > 0.0 and cristallo.is_in_group("luce"), cristallo.acceso)
	_verifica("il cristallo che suona è un rumore", Rumori.recente(cristallo.global_position, 10.0, 1.0) != null, Rumori.ultimo)
	await _attendi(60 * 10)
	_verifica("dopo qualche secondo il cristallo si spegne", cristallo.acceso <= 0.0 and not cristallo.is_in_group("luce"), cristallo.acceso)
	liv._rett(1.5, 0, 7, 5, "sale")
	cristallo = _nuovo("res://scripts/grotta/cristallo.gd", Vector2(5.5, 0))
	await _attendi(2)
	nives._spara()
	await _attendi(40)
	_verifica("l'Eco si spegne in una parete spessa", cristallo.acceso <= 0.0, cristallo.acceso)

	# --- il grillo salta verso il rumore, non verso Nives ---
	nives.global_position = Vector2(20 * U, -2)
	var grillo = liv._cavernicolo("grillo", Vector2(23, 0))
	await _attendi(90)
	var x0: float = grillo.global_position.x
	_verifica("in silenzio il grillo non salta", grillo.stato() in ["ascolta", "cammina"], grillo.stato())
	Rumori.fai(Vector2(28 * U, -10))
	await _attendi(90)
	_verifica("il grillo salta verso il rumore, lontano da Nives", grillo.global_position.x > x0 + 3 * U and absf(grillo.global_position.y) < 2.0, [x0 / U, grillo.global_position / U])
	grillo.colpisci(9)
	await _attendi(60)
	_verifica("il grillo si abbatte", not is_instance_valid(grillo), grillo)

	# --- la nottola ---
	nives.global_position = Vector2(20 * U, -2)
	var nottola = liv._cavernicolo("nottola", Vector2(26, 9))
	await _attendi(60)
	_verifica("la nottola dorme se c'è silenzio", nottola.stato() == "dorme", nottola.stato())
	Rumori.fai(nives.global_position)
	Rumori.fai(Vector2(24 * U, -3 * U))
	var visti := {}
	var energia: float = Partita.energia
	for i in 200:
		await physics_frame
		visti[nottola.stato()] = true
	_verifica("un rumore la sveglia e la fa scendere in picchiata", visti.has("sveglia") and visti.has("picchiata") and visti.has("vola"), visti.keys())
	_verifica("chi resta fermo sotto la picchiata è colpito", Partita.energia < energia, Partita.energia)
	nottola.colpisci(5)

	# --- la chiocciola ---
	nives.global_position = Vector2(34 * U, -2)
	Partita.energia = 50.0
	var chioc = liv._cavernicolo("chiocciola", Vector2(39, 0))
	visti = {}
	var scintille := 0
	for i in 60 * 4:
		await physics_frame
		visti[chioc.stato()] = true
		scintille = maxi(scintille, get_nodes_in_group("proiettile_nemico").size())
	_verifica("la chiocciola fa luce e sputa scintille", chioc.is_in_group("luce") and visti.has("sputa") and scintille > 0, [visti.keys(), scintille])
	chioc._anima("chiusa")
	chioc._attesa = 1.0
	var v: int = chioc.vita
	chioc.colpisci(2)
	_verifica("chiusa, para i colpi", chioc.vita == v, chioc.vita)
	chioc.urto(2)
	_verifica("chiusa, il colpo a terra la ferisce", chioc.vita == v - 2, chioc.vita)
	chioc.queue_free()

	# --- la stalattite ---
	nives.global_position = Vector2(48 * U, -2)
	nives.velocity = Vector2.ZERO
	nives._invulnerabile = 0.0
	Partita.energia = 50.0
	var stal = _nuovo("res://scripts/grotta/stalattite.gd", Vector2(48, 9))
	await _attendi(20)
	_verifica("sotto la stalattite: trema e avverte", stal.stato == "trema", stal.stato)
	await _attendi(80)
	_verifica("poi cade e ferisce", Partita.energia < 50.0 and stal.stato in ["rotta", "caduta"], [Partita.energia, stal.stato])

	# --- le mine esplodono anche accanto a un boss senza "attivo" ---
	nives._lascia_mina(Vector2(0, -8))
	await _attendi(60 * 3)
	_verifica("la mina esplode", nives._mine.all(func(m): return not is_instance_valid(m)) and Rumori.recente(nives.global_position, 60.0, 3.0) != null, null)

	print("RISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "NO", falliti])
	quit(1 if falliti else 0)


func _nuovo(script: String, pos: Vector2) -> Node2D:
	var n: Node2D = load(script).new()
	n.position = Vector2(pos.x * U, -pos.y * U)
	liv.add_child(n)
	return n


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, dato = null) -> void:
	if not ok:
		falliti += 1
	print(("  ok   " if ok else "  NO   ") + nome + ("" if ok else "   -> " + str(dato)))
