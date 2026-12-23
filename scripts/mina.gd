extends Sprite2D
## Mina a scaglia: esplode dopo 2 secondi o quando un bersaglio la tocca.

const U := 29.0
var miccia := 2.0
var raggio := 2.6 * U
var _esplosa := false


func _ready() -> void:
	texture = load("res://assets/nives/mina.png")
	offset.y = -texture.get_height() * 0.5 + 6


func _physics_process(delta: float) -> void:
	if _esplosa:
		return
	miccia -= delta
	modulate = Color(1.6, 1.2, 0.8) if int(miccia * (14.0 if miccia < 0.6 else 4.0)) % 2 == 0 else Color.WHITE
	var tocca := false
	for b in get_tree().get_nodes_in_group("bersaglio"):
		if b.get("attivo") != false and b.global_position.distance_to(global_position) < 0.9 * U:
			tocca = true
	if miccia <= 0.0 or tocca:
		esplodi()


func esplodi() -> void:
	_esplosa = true
	Rumori.fai(global_position)
	var nives := get_tree().get_first_node_in_group("giocatrice")
	if nives:
		nives.onda_urto(global_position, raggio)
	Effetti.esplosione(get_parent(), global_position, Color(1.0, 0.7, 0.25), 1.3)
	Effetti.scuoti(0.7)
	Suoni.suona("esplosione", -2.0)
	queue_free()
