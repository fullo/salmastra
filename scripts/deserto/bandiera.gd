extends Sprite2D
## Bandiera di stoffa: annuncia le raffiche. Floscia nella calma, si alza nell'avviso (e mostra da che
## parte soffierà), tesa durante il soffio.

var _t := randf() * 3.0


func _ready() -> void:
	texture = load("res://assets/d_1_deserto/oggetti/bandiera.png")
	hframes = 4
	z_index = -2
	add_to_group("bandiera")


func _process(delta: float) -> void:
	_t += delta
	var r := get_tree().get_first_node_in_group("raffiche")
	var posa := 0
	if r and r.soffia_in(global_position.x):
		if r.intensita > 0.3:
			posa = 2 + int(_t * 9.0) % 2
		elif r.avviso > 0.0:
			posa = 1 + int(_t * 6.0) % 2
		if posa > 0:
			flip_h = r.verso > 0.0  # nella tavola la stoffa va a sinistra
	frame = posa
	# il palo sta a destra nella posa: l'origine è alla sua base
	offset = Vector2(20.0 if flip_h else -20.0, -texture.get_height() * 0.5 + 2.0)
