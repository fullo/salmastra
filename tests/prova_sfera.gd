extends SceneTree
## Il tempo della forma raccolta: 15 secondi, 5 per ricaricarla, una casella di energia al secondo oltre il tempo,
## Nives rialzata a forza quando ne resta una; sotto una volta bassa si rialza appena c'è posto.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_sfera.gd

const U := 29.0
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	var livello: Node = load("res://scenes/palestra.tscn").instantiate()
	root.add_child(livello)
	await _attendi(5)
	nives = livello.nives
	for c in get_nodes_in_group("creatura"):
		c.queue_free()
	var casella: float = Partita.CASELLA
	await _metti(Vector2(-10, 0.05))
	Input.action_press("rotola")
	await _attendi(14 * 60)
	_verifica("per 14 secondi non succede nulla", nives.raccolta and Partita.energia == Partita.ENERGIA_MAX, Partita.energia)
	await _attendi(90)
	_verifica("oltre i 15 perde una casella", nives.raccolta and is_equal_approx(Partita.energia, Partita.ENERGIA_MAX - casella), Partita.energia)
	await _attendi(180)
	_verifica("poi una al secondo, fino all'ultima", nives.raccolta and is_equal_approx(Partita.energia, casella), Partita.energia)
	var vite: int = Partita.vite
	await _attendi(60)
	_verifica("con una casella sola è rialzata a forza", not nives.raccolta and nives.sfera_bloccata, nives.raccolta)
	_verifica("lo sforzo non toglie vite", Partita.vite == vite and is_equal_approx(Partita.energia, casella), Partita.energia)
	await _attendi(4 * 60)
	Input.action_release("rotola"); await _attendi(2)
	Input.action_press("rotola"); await _attendi(5)
	_verifica("prima di 5 secondi non si raccoglie", not nives.raccolta, nives.sfera_resta)
	Input.action_release("rotola"); await _attendi(60)
	Input.action_press("rotola"); await _attendi(5)
	_verifica("ricaricata, si raccoglie di nuovo", nives.raccolta and nives.sfera_resta > 14.5, nives.sfera_resta)
	# ricarica in proporzione: 6 secondi a sfera tornano in 2
	await _attendi(355)
	Input.action_release("rotola"); await _attendi(60)
	var a_meta: float = nives.sfera_resta
	await _attendi(66)
	_verifica("6 secondi a sfera si recuperano in 2", a_meta < 14.0 and nives.sfera_resta >= 15.0, [a_meta, nives.sfera_resta])
	# nel cunicolo della palestra
	Input.action_press("rotola"); await _attendi(3)
	nives.global_position = Vector2(46, 5.9) * U
	Partita.energia = casella + 5.0
	nives.velocity = Vector2.ZERO
	nives.velocita_rotola = 0.0
	nives.sfera_resta = 0.5
	await _attendi(200)
	_verifica("nel cunicolo resta raccolta, viva, con una casella", nives.raccolta and nives.sfera_bloccata and is_equal_approx(Partita.energia, casella), [nives.raccolta, Partita.energia])
	Input.action_press("destra")
	var uscita := false
	for i in 400:
		await physics_frame
		if not nives.raccolta:
			uscita = true
			break
	_verifica("si muove ancora, e all'uscita si rialza", uscita, nives.global_position / U)
	Input.action_release("destra")
	# vita persa: la corazza torna carica
	nives.riparti(); await _attendi(2)
	_verifica("ripartendo dalla lanterna la corazza è carica", not nives.sfera_bloccata and nives.sfera_resta >= 15.0, nives.sfera_resta)
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _metti(p: Vector2) -> void:
	for a in ["destra", "sinistra", "rotola"]:
		Input.action_release(a)
	Partita.energia = Partita.ENERGIA_MAX
	nives.global_position = Vector2(p.x, -p.y) * U
	nives.velocity = Vector2.ZERO
	nives.velocita_rotola = 0.0
	await _attendi(20)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(cosa: String, ok: bool, valore: Variant) -> void:
	print("%s  %s  (%s)" % ["ok " if ok else "NO ", cosa, valore])
	if not ok:
		falliti += 1
