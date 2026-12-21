extends SceneTree
## Prove della Valanga (arma del bioma B) e della sequenza degli stage.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_valanga.gd

const U := 29.0
const Valanga := preload("res://scripts/valanga.gd")
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	var liv = load("res://scenes/palestra.tscn").instantiate()
	root.add_child(liv)
	await _attendi(5)
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.process_mode = Node.PROCESS_MODE_DISABLED
	_verifica("la Valanga è un'arma in 3 pezzi", "valanga" in Partita.ARMI and Partita.PEZZI_ARMI.get("valanga") == 3 and Partita.NOMI_ARMI.has("valanga"), Partita.PEZZI_ARMI)
	Partita.nuova_partita()
	_verifica("non si parte con la Valanga", not Partita.possiede("valanga") and Partita.livelli_armi.has("valanga"), Partita.armi_possedute)
	var Gioco = load("res://scripts/gioco.gd")
	_verifica("la sequenza ha il bioma B dopo lo stage del boss A", Gioco.ECOSISTEMI.size() >= 2 and Gioco.ECOSISTEMI[1][0] == "res://scenes/b_livello1.tscn" and Gioco.ECOSISTEMI[1][3] == "res://scenes/stage_boss_b.tscn", Gioco.ECOSISTEMI)
	var seq: Array = Gioco.sequenza()
	_verifica("la sequenza carica solo le scene presenti", seq.all(func(s): return ResourceLoader.exists(s)) and seq.find("res://scenes/stage_boss_a.tscn") == 3, seq)


	# in piano: cade a terra e rotola senza fermarsi subito
	var v := Valanga.new()
	v.direzione = Vector2.RIGHT
	liv.add_child(v)
	v.global_position = Vector2(-6 * U, -1.2 * U)
	await _attendi(40)
	_verifica("lanciata in orizzontale cade a terra", is_instance_valid(v) and v.is_on_floor(), v.global_position / U if is_instance_valid(v) else null)
	var x0: float = v.global_position.x
	await _attendi(20)
	_verifica("in piano continua a rotolare", is_instance_valid(v) and v.global_position.x > x0 + 1.0 * U, (v.global_position.x - x0) / U if is_instance_valid(v) else null)
	if is_instance_valid(v):
		v.queue_free()

	# in discesa accelera (la duna della palestra scende da x 20 a x 34)
	var g := Valanga.new()
	g.direzione = Vector2.RIGHT
	liv.add_child(g)
	g.global_position = Vector2(21 * U, -1.0 * U)
	await _attendi(25)
	var v1: float = g.velocity.x
	await _attendi(25)
	var v2: float = g.velocity.x if is_instance_valid(g) else 0.0
	_verifica("in discesa accelera", v2 > v1 + 1.0 * U and v2 > 8.0 * U, [v1 / U, v2 / U])
	if is_instance_valid(g):
		g.queue_free()

	# in salita rallenta e torna indietro verso valle
	var s := Valanga.new()
	s.direzione = Vector2.LEFT
	liv.add_child(s)
	s.global_position = Vector2(32 * U, 5.0 * U)
	await _attendi(90)
	_verifica("lanciata in salita finisce per tornare verso valle", is_instance_valid(s) and s.velocity.x > 0.0, s.velocity / U if is_instance_valid(s) else null)
	if is_instance_valid(s):
		s.queue_free()

	# travolge: colpisce più nemici in fila, senza fermarsi al primo
	var bersagli := []
	for i in 3:
		var b := _Bersaglio.new()
		liv.add_child(b)
		b.global_position = Vector2((27 + i * 2) * U, ((27 + i * 2 - 20) * 6.0 / 14.0 - 0.6) * U)
		bersagli.append(b)
	var t := Valanga.new()
	t.direzione = Vector2.RIGHT
	liv.add_child(t)
	t.global_position = Vector2(21 * U, -1.0 * U)
	await _attendi(120)
	var presi: int = bersagli.filter(func(b): return b.colpi > 0).size()
	_verifica("travolge più nemici in fila", presi == 3, bersagli.map(func(b): return b.colpi))

	# Nives la spara
	Partita.armi_possedute.append("valanga")
	Partita.arma = "valanga"
	var nives = liv.nives
	nives.global_position = Vector2(-8 * U, 0)
	nives.mira = Vector2.RIGHT
	nives.call("_spara")
	await _attendi(2)
	_verifica("Nives spara la Valanga", get_nodes_in_group("colpo_valanga").size() >= 1, get_nodes_in_group("colpo_valanga").size())

	print("\nVALANGA: %s" % ("TUTTE VERDI" if falliti == 0 else "%d FALLITE" % falliti))
	quit(1 if falliti > 0 else 0)


class _Bersaglio extends Area2D:
	var colpi := 0
	func _ready() -> void:
		add_to_group("bersaglio")
		collision_layer = 4
		var f := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(16, 40)
		f.shape = r
		add_child(f)
	func colpisci(_d: int) -> void:
		colpi += 1


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, dato = null) -> void:
	if not ok:
		falliti += 1
	print(("  ok   " if ok else "  NO   ") + nome + ("" if ok else "   -> " + str(dato)))
