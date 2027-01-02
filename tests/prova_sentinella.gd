extends SceneTree
## Prove della Sentinella di Sale, boss intermedio del livello 1 sul pianerottolo del faro.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_sentinella.gd

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/livello1.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	await _prove()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _prove() -> void:
	Partita.nuova_partita()
	nives._invulnerabile = 999.0
	await _metti(Vector2(684, 23.1))
	_verifica("prima del pianerottolo la Sentinella non c'è", liv.sentinella == null, liv.sentinella)
	await _vai_a(690.0)
	var s: Node2D = liv.sentinella
	_verifica("sul pianerottolo compare la Sentinella", s != null and s.sentinella and s.vita == 100, s)
	_verifica("il passaggio alle spalle si chiude", is_instance_valid(liv._cancello), liv._cancello)
	_verifica("la barra del boss è nell'interfaccia", liv.hud.boss == s, liv.hud.boss)
	await _attendi(30)
	# di fronte lo scudo para
	await _metti(Vector2(s.global_position.x / U - 5.0, 23.1))
	await _attendi(20)
	var v0: int = s.vita
	s.colpisci(5)
	_verifica("di fronte lo scudo para i colpi", s.vita == v0, s.vita)
	# colpo a terra vicino: lo scudo salta e la Sentinella resta stordita
	await _metti(Vector2(s.global_position.x / U - 2.5, 23.1))
	await _colpo_a_terra()
	await _attendi(40)
	_verifica("il colpo a terra le strappa lo scudo", not s.con_scudo, s._stato)
	v0 = s.vita
	s.colpisci(5)
	_verifica("senza scudo si colpisce", s.vita < v0, s.vita)
	for i in 600:
		if s.con_scudo: break
		await physics_frame
	_verifica("dopo qualche secondo lo scudo si ricompone", s.con_scudo, s._stato)
	# a metà energia chiama due scarabei
	var prima := _scarabei()
	s.con_scudo = false
	s.colpisci(s.vita - 25)
	await _attendi(10)
	_verifica("a metà energia arrivano due scarabei", _scarabei() == prima + 2, _scarabei())
	# vita persa: tutto torna com'era
	Partita.vita_persa.emit()
	await _attendi(5)
	_verifica("dopo una vita persa il pianerottolo si riapre", liv.sentinella == null or not is_instance_valid(liv.sentinella) and not is_instance_valid(liv._cancello), liv._cancello)
	await _attendi(70)
	await _metti(Vector2(688, 23.1))
	await _vai_a(690.0)
	s = liv.sentinella
	_verifica("rientrando la Sentinella è di nuovo intera", s != null and s.vita == 100, s.vita if s else 0)
	# abbattuta: la porta della lanterna si apre e il livello è superato
	s.con_scudo = false
	s.colpisci(100)
	await _attendi(120)
	_verifica("abbattuta la Sentinella, la porta si apre", liv.vinto, liv.vinto)
	await _metti(Vector2(709, 23.1))
	await _vai_a(713.5)
	await _attendi(10)
	_verifica("oltre la porta il livello è superato", Partita.stato == Partita.Stato.VINTO, Partita.stato)


func _scarabei() -> int:
	var n := 0
	for c in get_nodes_in_group("creatura"):
		if c.get("specie") == "scarabeo" and c.global_position.y < -20.0 * U:
			n += 1
	return n


func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _metti(p: Vector2) -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)
	await _attendi(2)
	if nives.raccolta and nives.puo_alzarsi():
		nives._alzati()
	nives.global_position = Vector2(p.x * U, -p.y * U)
	nives.velocity = Vector2.ZERO
	nives.velocita_rotola = 0.0
	await _attendi(6)


func _vai_a(x: float) -> void:
	var lato := "destra" if x > P().x else "sinistra"
	Input.action_press(lato)
	for i in 600:
		if (lato == "destra" and P().x >= x) or (lato == "sinistra" and P().x <= x):
			break
		await physics_frame
	Input.action_release(lato)
	await _attendi(10)


func _colpo_a_terra() -> void:
	Input.action_press("rotola")
	await _attendi(4)
	Input.action_press("salto"); await _attendi(3); Input.action_release("salto")
	await _attendi(12)
	Input.action_press("giu"); await _attendi(2); Input.action_release("giu")
	await _attendi(50)
	Input.action_release("rotola")
	await _attendi(4)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
