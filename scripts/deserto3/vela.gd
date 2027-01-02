extends Area2D
## Vela girevole di vetro: colpita, gira e manda il vento da un'altra parte. Le correnti del suo gruppo
## soffiano solo quando la vela è dalla loro parte (0 = distesa, 1 = ritta). Le vele dello stesso gruppo
## girano insieme. Una raffica continua di colpi conta come un colpo solo.
## Un filo di puntini va dalla vela alla bocca che sta soffiando.

const U := 29.0
const PAUSA := 0.35  # senza colpi per questo tempo, il prossimo colpo la gira di nuovo

var gruppo := "a"
var lato := 0

var _posa := 0.0  # 0..4
var _silenzio := 1.0
var _t := 0.0
var _tex: Texture2D


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("vela")
	collision_layer = 4
	collision_mask = 0
	_tex = load("res://assets/d_3_cattedrale/oggetti/vela.png")
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(46, 62)
	f.shape = r
	f.position.y = -33
	add_child(f)


func _process(delta: float) -> void:
	_t += delta
	_silenzio += delta
	_posa = move_toward(_posa, lato * 4.0, delta * 14.0)
	Vista.ridisegna(self)


func colpisci(_danno: int) -> void:
	var gira := _silenzio >= PAUSA
	for v in get_tree().get_nodes_in_group("vela"):
		if v.gruppo == gruppo:
			v._silenzio = 0.0
			if gira:
				v.lato = 1 - v.lato
	if not gira:
		return
	Suoni.suona("vela", -2.0, 1.2)
	for c in get_tree().get_nodes_in_group("corrente"):
		if c.gruppo == gruppo:
			c.accesa = c.lato == lato


func urto(danno: int) -> void:
	colpisci(danno)


func _draw() -> void:
	var fw := _tex.get_width() / 5.0
	var fh := float(_tex.get_height())
	draw_texture_rect_region(_tex, Rect2(-fw * 0.5, 9.0 - fh, fw, fh), Rect2(roundf(_posa) * fw, 0, fw, fh))
	for c in get_tree().get_nodes_in_group("corrente"):
		if c.gruppo != gruppo or c.lato != lato or c.global_position.distance_to(global_position) > 13.0 * U:
			continue
		var da := Vector2(0, -34)
		var a: Vector2 = to_local(c.global_position) + Vector2(0, -14)
		var n := int(da.distance_to(a) / 14.0)
		for i in n:
			var k := (i + fmod(_t * 1.6, 1.0)) / n
			var p := da.lerp(a, k) - Vector2(0, sin(k * PI) * 26.0)
			draw_rect(Rect2(p.round() - Vector2(1, 1), Vector2(3, 3)), Color(1.0, 0.88, 0.55, 0.8 * sin(k * PI)))
