extends SceneTree
## Ogni lanterna segreta di un livello si può accendere davvero: cerca un punto da cui Nives, in piedi,
## la prende mirando in una delle otto direzioni, ci va, apre il blocco se serve e usa la Torcia.
##   LIVELLO=c_livello1 godot --headless --path . --fixed-fps 60 -s tests/prova_lanterne_livelli.gd

const U := 29.0
const DIREZIONI := [Vector2(0, -1), Vector2(1, -1), Vector2(-1, -1), Vector2(1, 0), Vector2(-1, 0)]
const BOCCA := 38.0  # altezza approssimata del fucile
var falliti := 0
var liv
var nives
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	var nome := OS.get_environment("LIVELLO")
	liv = load("res://scenes/%s.tscn" % nome).instantiate()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	_ferma_creature()
	Partita.armi_possedute.append("fascio")
	Partita.armi_da_assemblare = []
	var lanterne := get_nodes_in_group("lanterna_segreta")
	var con_premio := get_nodes_in_group("lanterna_con_premio")
	_verifica("%s: lanterne nel livello" % nome, lanterne.size() >= 3 and con_premio.size() < lanterne.size(), [lanterne.size(), con_premio.size()])
	_verifica("contano fra i segreti", Partita.segreti_totali == con_premio.size() + (get_nodes_in_group("segreto") + get_nodes_in_group("vaso_segreto")).filter(func(n): return not n.is_in_group("solo_ripartenza")).size(), Partita.segreti_totali)
	var nomi := {}
	for l in con_premio:
		nomi[l.id] = true
	_verifica("nomi tutti diversi", nomi.size() == con_premio.size(), nomi.keys())
	for l in lanterne:
		await _prova(l)
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _prova(l) -> void:
	var nome: String = l.id if l.id != "" else "mostri"
	var murata: bool = l.nascosta()
	var punti := _punti(l)
	var dove := "nessun punto"
	for i in mini(punti.size(), 6):
		var p: Array = punti[i]
		if murata and l.nascosta():
			Partita.arma = "rosa"
			await _spara(p, 200)
		Partita.arma = "fascio"
		Partita.lanterna = Partita.lanterna_max
		await _spara(p, 60)
		if l.accesa:
			dove = "da x %.1f y %.1f, %.1f unità più in alto" % [p[0].x / U, -p[0].y / U, (p[0].y - l.global_position.y) / U]
			break
	_verifica("%s si accende" % nome, l.accesa, dove)
	if not l.accesa or l.mostri.is_empty():
		return
	await _attendi(80)
	var vivi: Array = l._creati.filter(func(c): return is_instance_valid(c))
	_verifica("compaiono i mostri", vivi.size() == l.mostri.size(), vivi.size())
	for c in vivi:
		c.queue_free()
	await _attendi(5)
	_verifica("poi arriva il premio", liv.get_children().any(func(n): return n.is_in_group("premio") and n.segue == nives), l.premio)


## Punti d'appoggio [posizione, direzione] da cui la lanterna è sulla linea di tiro, dal più vicino.
func _punti(l) -> Array:
	var esito := []
	var spazio: PhysicsDirectSpaceState2D = liv.get_world_2d().direct_space_state
	var c: Vector2 = l.global_position
	var x := c.x - 9.0 * U
	while x <= c.x + 9.0 * U:
		for k in [0.5, 2.5, 4.5, 6.5]:
			var q := PhysicsRayQueryParameters2D.create(Vector2(x, c.y + k * U), Vector2(x, c.y + (k + 3.0) * U), 1)
			var r := spazio.intersect_ray(q)
			if r.is_empty() or r["normal"].y > -0.8:
				continue
			var piede: Vector2 = r["position"] + Vector2(0, -2)
			var corpo := PhysicsShapeQueryParameters2D.new()
			corpo.shape = RectangleShape2D.new()
			corpo.shape.size = Vector2(18, 54)
			corpo.transform = Transform2D(0.0, piede + Vector2(0, -29))
			corpo.collision_mask = 1
			if not spazio.intersect_shape(corpo, 1).is_empty():
				continue
			var bocca := piede + Vector2(0, -BOCCA)
			for d in DIREZIONI:
				var v: Vector2 = c - bocca
				if v.dot(d) <= 0.0 or absf(v.cross(d.normalized())) > 12.0:
					continue
				var tiro := PhysicsRayQueryParameters2D.create(bocca, c, 1)
				if is_instance_valid(l.blocco):
					tiro.exclude = [l.blocco.get_rid()]
				if spazio.intersect_ray(tiro).is_empty():
					esito.append([piede, d, v.length()])
		x += 0.25 * U
	esito.sort_custom(func(a, b): return a[2] < b[2])
	# uno per direzione, poi gli altri
	var primi := []
	for d in DIREZIONI:
		for e in esito:
			if e[1] == d:
				primi.append(e)
				break
	return primi + esito


func _spara(p: Array, n: int) -> void:
	nives.global_position = p[0]
	nives.velocity = Vector2.ZERO
	nives._invulnerabile = 10.0
	await _attendi(8)
	Input.action_press("mira_ferma")
	if p[1].x != 0.0:
		Input.action_press("destra" if p[1].x > 0.0 else "sinistra")
	if p[1].y < 0.0:
		Input.action_press("su")
	await _attendi(2)
	Input.action_press("sparo")
	await _attendi(n)
	for a in ["sparo", "su", "destra", "sinistra", "mira_ferma"]:
		Input.action_release(a)
	await _attendi(3)


func _ferma_creature() -> void:
	for c in get_nodes_in_group("creatura"):
		c.process_mode = Node.PROCESS_MODE_DISABLED
		if c is CollisionObject2D:
			c.collision_layer = 0


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
