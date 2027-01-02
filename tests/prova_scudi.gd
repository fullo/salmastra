extends SceneTree
## Nives a sfera contro chi ha lo scudo: rimbalza via, nessuno dei due perde energia, e nessuno scudo chiude la strada.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_scudi.gd

const U := 29.0
## Tutte le Corazze: [scena, x, quota, partenza, traguardo]
const CORAZZE := [
	["livello1", 642.0, -10.0, 634.0, 648.0],
	["livello2", 275.0, -5.0, 264.5, 279.0],
	["livello2", 386.0, 0.0, 378.0, 392.0],
	["livello3", 88.0, -2.0, 77.0, 98.0],
	["livello3", 228.0, -2.0, 220.0, 236.0],
	["livello3", 289.0, -2.0, 279.0, 299.0],
]
const STERCORARI := [["d_livello1", 80.0, 0.0, 73.0, 87.0]]
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	await _attendi(2)
	for p in CORAZZE + STERCORARI:
		var nome := "%s x %d" % [p[0], p[1]]
		var c: Node = await _prepara(p)
		_verifica(nome + ": il mostro c'è", c != null, c)
		if c == null:
			continue
		await _rimbalza(nome, c)
		await _prepara(p)
		await _scavalca(nome, p)
	await _spalle()
	await _sentinella()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _prepara(p: Array) -> Node:
	_lascia()
	if liv:
		liv.queue_free()
		await _attendi(3)
	Partita.nuova_partita()
	liv = load("res://scenes/%s.tscn" % p[0]).instantiate()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	var trovata: Node = null
	for c in liv.get_children():
		if not c.is_in_group("creatura"):
			continue
		if c.get("specie") in ["corazza", "stercorario"] and absf(c.position.x / U - p[1]) < 1.5 and absf(-c.position.y / U - p[2]) < 1.5:
			trovata = c
		else:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	nives.global_position = Vector2(p[3] * U, -p[2] * U - 20)
	nives.velocity = Vector2.ZERO
	nives.punto_ripartenza = nives.global_position
	await _attendi(10)
	return trovata


func _ha_scudo(c: Node) -> bool:
	return c.con_scudo if c.get("con_scudo") != null else c.ha_sfera()


## A tutta velocità contro lo scudo, tenendo premuto per più rimbalzi di fila.
func _rimbalza(nome: String, c: Node) -> void:
	nives._invulnerabile = 0.0
	var vita: int = c.vita
	var rimbalzi := 0
	var oltre := false
	var lontano := 0.0
	var dal_primo := 0
	var energia: float = Partita.energia
	var ferita := false
	Input.action_press("rotola")
	Input.action_press("destra")
	for i in 420:
		var vx: float = nives.velocity.x
		if rimbalzi > 0 and dal_primo < 25:
			dal_primo += 1  # subito dopo il primo rimbalzo nemmeno l'onda dello scudo la ferisce
			if Partita.energia < energia:
				ferita = true
		else:
			nives._invulnerabile = 1.0
		await physics_frame
		if not is_instance_valid(c) or not c.attivo or not _ha_scudo(c):
			break
		if vx >= 0.0 and nives.velocity.x < -6.0 * U:
			rimbalzi += 1
			if rimbalzi == 1:
				nives._invulnerabile = 0.0
		oltre = oltre or nives.global_position.x > c.global_position.x
		if rimbalzi > 0:
			lontano = maxf(lontano, c.global_position.x - nives.global_position.x)
		if c.get("specie") == "stercorario" and rimbalzi > 0:
			break
	_lascia()
	_verifica(nome + ": la sfera rimbalza", rimbalzi > 0 and not oltre, "%d rimbalzi, fino a %.1f unità" % [rimbalzi, lontano / U])
	_verifica(nome + ": il mostro resta intero, con lo scudo", is_instance_valid(c) and c.attivo and c.vita == vita and _ha_scudo(c), c.vita if is_instance_valid(c) else 0)
	_verifica(nome + ": Nives non perde energia", not ferita, Partita.energia)


## Chi non vuole combattere passa saltando: in piedi, col secondo salto, senza toccare lo scudo.
func _scavalca(nome: String, p: Array) -> void:
	var vite: int = Partita.vite
	var c: Node2D = null
	for m in get_nodes_in_group("creatura"):
		if m.process_mode != Node.PROCESS_MODE_DISABLED and m.get_parent() == liv and not m.is_queued_for_deletion():
			c = m
	Input.action_press("destra")
	var secondo := 0
	for i in 900:
		await physics_frame
		if nives.global_position.x > p[4] * U or Partita.vite < vite:
			break
		var d: float = c.global_position.x - nives.global_position.x if is_instance_valid(c) else -999.0
		if nives.is_on_floor():
			if d > 0.0 and d < 3.2 * U or nives.is_on_wall():
				Input.action_press("salto")
				secondo = 0
		elif nives.velocity.y > -1.0 * U and secondo == 0 and d > -1.5 * U:
			Input.action_release("salto")
			secondo = 1
		elif secondo == 1:
			Input.action_press("salto")
			secondo = 2
		elif nives.velocity.y > 0.0:
			Input.action_release("salto")
	_lascia()
	_verifica(nome + ": saltando si passa oltre", nives.global_position.x > p[4] * U and Partita.vite == vite, [nives.global_position.x / U, Partita.energia])


## Alle spalle dello stercorario il vetro non c'è: la sfera lo travolge ancora. E il colpo a terra strappa lo scudo.
func _spalle() -> void:
	var c: Node = await _prepara(STERCORARI[0])
	c.verso = 1
	c._ricarica = 9.0
	c._gira()
	c.set_physics_process(false)
	nives.global_position.x = c.global_position.x - 4.0 * U
	Input.action_press("rotola")
	Input.action_press("destra")
	await _attendi(60)
	_lascia()
	_verifica("stercorario preso alle spalle: la sfera lo travolge", not is_instance_valid(c) or not c.attivo, c)
	c = await _prepara(CORAZZE[3])
	nives.global_position = c.global_position + Vector2(-0.5 * U, -5.0 * U)
	Input.action_press("rotola")
	await _attendi(2)
	Input.action_press("giu"); await _attendi(2); Input.action_release("giu")
	await _attendi(30)
	_lascia()
	_verifica("il colpo a terra sopra la Corazza le strappa lo scudo", not is_instance_valid(c) or not c.attivo or not c.con_scudo or c._stato == "scudo_strappato", c)


func _sentinella() -> void:
	var c: Node = await _prepara(["livello1", 642.0, -10.0, 634.0])
	c.queue_free()
	var s: Node2D = liv._mostro("corazza", Vector2(642, -10), {"sentinella": true})
	await _attendi(5)
	await _rimbalza("Sentinella", s)


func _lascia() -> void:
	for a in ["destra", "sinistra", "giu", "salto", "rotola"]:
		Input.action_release(a)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
