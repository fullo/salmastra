extends StaticBody2D
## Nastro trasportatore del Cantiere (bioma E, livello 3): porta con sé chi ci sta sopra, Nives e nemici.
## La posizione è il bordo sinistro della superficie.
##   velocita   unità al secondo, positiva verso destra

const U := 29.0
const TEX := "res://assets/e_3_cantiere/terreno/"
const ALTO := 50.0  # spessore del nastro disegnato, e della collisione

var larghezza := 6.0 * U
var velocita := 3.0
var passaggio := false  # si può attraversare da sotto (nastri sospesi)

var _t := 0.0
var _pezzi: Array = []


func _ready() -> void:
	add_to_group("nastro")
	for i in 4:
		_pezzi.append(load(TEX + "nastro_%d.png" % i))
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(larghezza, 14.0 if passaggio else ALTO)
	f.shape = r
	f.position = Vector2(larghezza * 0.5, r.size.y * 0.5)
	f.one_way_collision = passaggio
	f.one_way_collision_margin = 6.0
	add_child(f)
	constant_linear_velocity = Vector2(velocita * U, 0)


func _physics_process(delta: float) -> void:
	_t += velocita * U * delta
	Vista.ridisegna(self, 900.0)


func _draw() -> void:
	var x := 0.0
	var w0 := float(_pezzi[0].get_width())
	var w3 := float(_pezzi[3].get_width())
	var medio := larghezza - w0 - w3 + 6.0  # le due estremità sporgono di tre pixel
	draw_texture(_pezzi[0], Vector2(-3, -2))
	x = w0 - 3.0
	var i := 0
	while medio > 0.5:
		var tex: Texture2D = _pezzi[1 + i % 2]
		var w := minf(medio, tex.get_width())
		draw_texture_rect_region(tex, Rect2(x, -2, w, tex.get_height()), Rect2(0, 0, w, tex.get_height()))
		x += w
		medio -= w
		i += 1
	draw_texture(_pezzi[3], Vector2(larghezza + 3.0 - w3, -2))
	# le piastre che scorrono: i giunti scuri e un filo di luce, sopra in un verso e sotto nell'altro
	var passo := 14.0
	var q := fposmod(_t, passo)
	var p := q + 12.0
	while p < larghezza - 12.0:
		var sx := roundf(p)
		draw_line(Vector2(sx, 0), Vector2(sx - 5, 13), Color(0.15, 0.09, 0.12), 2.0)
		draw_line(Vector2(sx + 2, 0), Vector2(sx - 3, 13), Color(0.66, 0.55, 0.52, 0.55), 1.0)
		draw_line(Vector2(larghezza - sx, 42), Vector2(larghezza - sx, 47), Color(0.15, 0.09, 0.12), 2.0)
		p += passo
	# frecce ambra: il verso si legge da lontano
	var dir := signf(velocita)
	if dir != 0.0:
		var a := q / passo
		var fx := 24.0
		while fx < larghezza - 20.0:
			var c := Vector2(roundf(fx + _t - floorf(_t / 56.0) * 56.0), 6)
			if c.x < larghezza - 16.0 and c.x > 16.0:
				draw_colored_polygon(PackedVector2Array([c + Vector2(-4 * dir, -4), c + Vector2(4 * dir, 0), c + Vector2(-4 * dir, 4)]), Color(0.98, 0.72, 0.32, 0.75 + 0.2 * a))
			fx += 56.0
