extends Node2D
## Onda dell'Eco (arma del bioma C): un arco corto e largo che cresce mentre avanza. Attraversa i nemici
## e le pareti sottili, rivela le pareti false (gruppo "falsa") e accende le lanterne segrete che raggiunge. I cristalli (gruppo "risonante") al livello I
## suonano solo se l'onda li tocca allo scoperto, come con ogni altra arma; dal livello II risuonano anche
## quelli vicini e quelli dietro una parete (metodo risuona()). Si spegne dopo la sua portata, o prima se entra troppo a fondo nella roccia.

const U := 29.0
const VELOCITA := 15.0 * U
const PORTATE := [6.0 * U, 6.0 * U, 8.0 * U]  # per livello (valori di Francesco)
const LIVELLO_RISONANZA := 2
const ROCCIA_MAX := 1.7 * U  # spessore di parete che riesce ad attraversare

var direzione := Vector2.RIGHT
var livello := 1
var _portata := PORTATE[0]
var _fatti := 0.0
var _nella_roccia := 0.0
var _colpiti := {}
var _onda: Sprite2D


func _ready() -> void:
	add_to_group("colpo_eco")
	_portata = PORTATE[livello - 1]
	rotation = direzione.angle()
	z_index = 2
	_onda = Sprite2D.new()
	_onda.texture = load("res://assets/c_1_grotta/oggetti/eco.png")
	_onda.hframes = 4
	_onda.scale = Vector2.ONE * (0.9 + 0.2 * livello)
	add_child(_onda)


## Mezza larghezza dell'onda, in pixel: raddoppia lungo la corsa.
func _mezza() -> float:
	return (13.0 + 14.0 * _fatti / _portata) * _onda.scale.x


func _physics_process(delta: float) -> void:
	var passo := VELOCITA * delta
	global_position += direzione * passo
	_fatti += passo
	var spazio := get_world_2d().direct_space_state
	var q := PhysicsPointQueryParameters2D.new()
	q.position = global_position
	q.collision_mask = 1
	if not spazio.intersect_point(q, 1).is_empty():
		_nella_roccia += passo
	_tocca(spazio)
	if _fatti >= _portata or _nella_roccia > ROCCIA_MAX:
		_fine()
		return
	_onda.frame = mini(int(4.0 * _fatti / _portata), 3)
	modulate.a = clampf((_portata - _fatti) / (1.2 * U), 0.35, 1.0)


func _tocca(spazio: PhysicsDirectSpaceState2D) -> void:
	var forma := RectangleShape2D.new()
	forma.size = Vector2(16.0, _mezza() * 2.0)
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = forma
	q.transform = Transform2D(rotation, global_position)
	q.collision_mask = 1 | 4 | 32  # 32: i cristalli muti, che tocca solo lei (vaso.gd)
	q.collide_with_areas = true
	for r in spazio.intersect_shape(q, 24):
		var c: Object = r["collider"]
		if _colpiti.has(c.get_instance_id()):
			continue
		if c.is_in_group("risonante") and (livello >= LIVELLO_RISONANZA or _nella_roccia > 0.0 or not c.has_method("colpisci")):
			continue  # dal livello II ci pensa la risonanza, qui sotto
		_colpiti[c.get_instance_id()] = true
		if c.is_in_group("lanterna_segreta"):
			c.accendi()  # come la Torcia, ma solo fin dove arriva l'onda
		elif c.is_in_group("falsa"):
			c.rivela()
		elif c.has_method("colpisci"):
			DatiArmi.colpisci(c, 2 + livello, "eco")
	if livello < LIVELLO_RISONANZA:
		return
	for c in get_tree().get_nodes_in_group("risonante"):
		if not _colpiti.has(c.get_instance_id()) and c.global_position.distance_to(global_position) < _mezza() + 0.9 * U:
			_colpiti[c.get_instance_id()] = true
			c.risuona()


func _fine() -> void:
	var s := Impatto.new()
	s.position = position
	get_parent().add_child(s)
	queue_free()


class Impatto extends Sprite2D:
	var _t := 0.0

	func _ready() -> void:
		texture = load("res://assets/c_1_grotta/oggetti/eco_impatto.png")
		hframes = 3
		scale = Vector2(0.7, 0.7)

	func _process(delta: float) -> void:
		_t += delta
		frame = mini(int(_t * 16.0), 2)
		if _t > 0.19:
			queue_free()
