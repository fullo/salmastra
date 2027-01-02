extends Area2D
## Punte di cristallo sul terreno o sotto la volta: feriscono chi le tocca, anche raccolto a sfera.
## Sono rosse: i cristalli viola con la stessa forma sono innocui (tools/ricolora_punte.py).

var larghezza := 116.0  # pixel
var volta := false
const DANNO := 14.0
var _tex: Texture2D


func _ready() -> void:
	add_to_group("punte")
	_tex = load("res://assets/c_3_geode/oggetti/%s.png" % ("punte_volta" if volta else "punte"))
	collision_layer = 0
	collision_mask = 2
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(larghezza - 14.0, 18)
	f.shape = r
	f.position.y = 13.0 if volta else -13.0
	add_child(f)
	z_index = 1


func _physics_process(_delta: float) -> void:
	for b in get_overlapping_bodies():
		if b.is_in_group("giocatrice"):
			b.ferisci(DANNO, global_position)


func _draw() -> void:
	var w := float(_tex.get_width())
	var h := float(_tex.get_height())
	var x := -larghezza * 0.5
	while x < larghezza * 0.5:
		var pezzo := minf(w, larghezza * 0.5 - x)
		draw_texture_rect_region(_tex, Rect2(x, -4.0 if volta else 5.0 - h, pezzo, h), Rect2(0, 0, pezzo, h))
		x += pezzo
