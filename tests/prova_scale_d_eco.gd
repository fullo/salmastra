extends SceneTree
## Prove dei segreti dell'Eco (LivelloBase._scala_d_eco) nel deserto e nella città, e delle lanterne accese dall'Eco.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_scale_d_eco.gd

const U := 29.0
const SCALE := [["d_livello1", "d1_scala_d_eco", Vector2(188.6, 1)], ["d_livello2", "scala_d_eco", Vector2(216.6, 11.5)],
	["e_livello1", "e1_scala_d_eco", Vector2(108.6, 3.4)], ["e_livello3", "e3_scala_d_eco", Vector2(89.6, 3)],
	# quelle per chi ricomincia
	["livello1", "r_scala_della_pianura", Vector2(138, -3)], ["livello3", "r_scala_dell_ammiraglia", Vector2(486, -2)], ["b_livello1", "r_scala_del_pianoro", Vector2(155, 21)],
	["b_livello2", "r_scala_del_pilone", Vector2(353, -0.4), -1.0], ["b_livello3", "r_scala_delle_lastre", Vector2(245.2, 0), 1.0, 10.0]]
var falliti := 0
var liv
var nives
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	await process_frame
	var solo := OS.get_cmdline_user_args()
	for s in SCALE:
		if not solo.is_empty() and not s[0] in solo:
			continue
		await _scala(s[0], s[1], s[2], s[3] if s.size() > 3 else 1.0, s[4] if s.size() > 4 else 12.0)
	await _lanterne()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _apri(scena: String) -> void:
	liv = load("res://scenes/%s.tscn" % scena).instantiate()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	for c in get_nodes_in_group("creatura"):
		c.queue_free()
	Partita.armi_possedute = ["rosa", "eco"]
	Partita.arma = "eco"


func _scala(scena: String, id: String, p: Vector2, verso: float, largo: float) -> void:
	print("\n", scena)
	await _apri(scena)
	var gradini := []
	for g in get_nodes_in_group("piattaforma_risonante"):
		if g.global_position.distance_to(Vector2(p.x, -p.y - 4.6) * U) < 4.0 * U:
			gradini.append(g)
	gradini.sort_custom(func(a, b): return a.position.y > b.position.y)
	_verifica("tre gradini, spenti", gradini.size() == 3 and gradini.all(func(g): return not g.solida()), gradini.size())
	# lo spazio attorno è libero: niente muri da cui saltare, niente appoggi per aggirare la scala
	var q := PhysicsShapeQueryParameters2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(largo, 8.2) * U
	q.shape = r
	q.transform = Transform2D(0.0, Vector2(p.x, -p.y - 4.3) * U)
	q.collision_mask = 1
	var solidi: Array = liv.get_world_2d().direct_space_state.intersect_shape(q, 8).filter(func(x): return not x["collider"].is_in_group("piattaforma_risonante"))
	_verifica("attorno alla scala non c'è altro di solido", solidi.is_empty(), solidi.map(func(x): return x["collider"].global_position / U))

	# senza Eco: il doppio salto migliore non arriva alla mensola
	await _porta(p + Vector2(1.6, 0))
	var y0: float = nives.global_position.y
	Input.action_press("salto")
	await _attendi(22)
	Input.action_release("salto")
	await _attendi(2)
	Input.action_press("salto")
	var alto := 0.0
	for i in 60:
		await physics_frame
		alto = maxf(alto, (y0 - nives.global_position.y) / U)
	Input.action_release("salto")
	_verifica("il doppio salto non basta", alto < 8.0, alto)

	# l'Eco al livello I non basta, dal II sì
	for liv_eco in [1, 2]:
		Partita.livelli_armi["eco"] = liv_eco
		await _porta(p)
		await _suona()
		_verifica("Eco livello %d, gradini solidi: %s" % [liv_eco, liv_eco == 2], gradini.all(func(g): return g.solida()) == (liv_eco == 2), gradini.map(func(g): return g.solida()))
	# la salita vera, coi comandi
	Partita.segreti_livello.erase(id)
	for g in gradini:
		g.risuona(6.0)
	var mete := gradini.map(func(g): return g.global_position)
	mete.append(Vector2(p.x + 1.9 * verso, -p.y - 9.1) * U)
	await _porta(p + Vector2(-1.3, 0))
	var saliti := 0
	for m in mete:
		if not await _sali(m):
			break
		saliti += 1
	_verifica("si sale fino alla mensola", saliti == 4, saliti)
	await _attendi(90)
	_verifica("il segreto è preso", Partita.segreti_livello.has(id), Partita.segreti_livello)
	liv.queue_free()
	await _attendi(5)


func _sali(m: Vector2) -> bool:
	Input.action_press("salto")
	for i in 70:
		await physics_frame
		var dx: float = m.x - nives.global_position.x
		Input.action_release("destra")
		Input.action_release("sinistra")
		if absf(dx) > 6.0:
			Input.action_press("destra" if dx > 0 else "sinistra")
		if i == 24:
			Input.action_release("salto")
		if i > 12 and nives.is_on_floor():
			break
	for a in ["salto", "destra", "sinistra"]:
		Input.action_release(a)
	await _attendi(4)
	return nives.is_on_floor() and absf(nives.global_position.y - m.y) < 1.4 * U


## L'Eco accende le lanterne segrete, ma solo entro la sua gittata; quelle murate prima vanno liberate.
func _lanterne() -> void:
	print("\nlanterne")
	await _apri("palestra")
	Partita.livelli_armi["eco"] = 1
	var vicina = liv._lanterna(Vector2(-2, 5), "vicina", "lampo")
	var lontana = liv._lanterna(Vector2(-8, 10.5), "lontana", "lampo")
	var murata = liv._lanterna_nel_blocco(Vector2(3, 0.75), "murata", "energia", "fragile", 1.5, "terra")
	await _porta(Vector2(-2, 0))
	await _suona()
	_verifica("vicina: l'Eco la accende", vicina.accesa, vicina.accesa)
	await _porta(Vector2(-8, 0))
	await _suona()
	_verifica("oltre la gittata: resta spenta", not lontana.accesa, lontana.accesa)
	nives.verso = 1
	await _porta(Vector2(0, 0))
	Input.action_press("sparo")
	await _attendi(4)
	_verifica("murata: il primo colpo non la accende", not murata.accesa, murata.accesa)
	Input.action_release("sparo")
	liv.queue_free()
	await _attendi(5)


func _porta(p: Vector2) -> void:
	nives.global_position = Vector2(p.x, -p.y) * U - Vector2(0, 30)
	nives.velocity = Vector2.ZERO
	await _attendi(30)


func _suona() -> void:
	Input.action_press("su")
	await _attendi(2)
	Input.action_press("sparo")
	await _attendi(50)
	Input.action_release("sparo")
	Input.action_release("su")
	await _attendi(4)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
