extends Area2D
## Specchio di cristallo: un colpo che lo raggiunge ne esce come raggio verso `uscita` (un punto del
## livello, in pixel). Il raggio fa suonare i diapason, ferisce le creature e prosegue sugli altri specchi.

const U := 29.0
const LUNGO := 24.0 * U

var posa := 0  # 0, 1, 2: le tre inclinazioni della tavola
var uscita := Vector2.ZERO
var capovolto := false  # appeso alla volta
var attivo := true
var _ricarica := 0.0
var _luce := 0.0
var _fine := Vector2.ZERO
var _t := 0.0


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("specchio")
	collision_layer = 4
	collision_mask = 0
	z_index = 1
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(38, 62)
	f.shape = r
	f.position = centro()
	add_child(f)
	var s := Sprite2D.new()
	s.texture = load("res://assets/c_3_geode/oggetti/specchio.png")
	var w := int(s.texture.get_width() / 3.0)
	s.region_enabled = true
	s.region_rect = Rect2(posa * w, 0, w, s.texture.get_height())
	s.offset.y = (0.5 if capovolto else -0.5) * s.texture.get_height()
	s.flip_v = capovolto
	add_child(s)


func centro() -> Vector2:
	return Vector2(0, 46 if capovolto else -46)


func _process(delta: float) -> void:
	_t += delta
	_ricarica -= delta
	_luce = maxf(_luce - delta, 0.0)
	if _luce > 0.0:
		queue_redraw()  # il raggio arriva lontano
	else:
		Vista.ridisegna(self)


func colpisci(_danno: int) -> void:
	rifletti(0)


func urto(_danno: int) -> void:
	pass  # un colpo a terra non è luce: lo specchio non lo devia


func rifletti(giro: int) -> void:
	if _ricarica > 0.0 or giro > 4:
		return
	_ricarica = 0.12
	_luce = 0.16
	Suoni.suona("prisma", -10.0, 1.2)
	var da := global_position + centro()
	var dir := (uscita - da).normalized()
	var q := PhysicsRayQueryParameters2D.create(da, da + dir * LUNGO, 1 | 4, [get_rid()])
	q.collide_with_areas = true
	var urto_raggio := get_world_2d().direct_space_state.intersect_ray(q)
	_fine = to_local(da + dir * LUNGO)
	if urto_raggio.is_empty():
		return
	_fine = to_local(urto_raggio["position"])
	var c: Object = urto_raggio["collider"]
	if c.has_method("rifletti"):
		c.rifletti(giro + 1)
	elif c.has_method("colpisci"):
		c.colpisci(2)
	elif c.has_method("incrina"):
		c.incrina(2)


func _draw() -> void:
	if _luce > 0.0:
		var a := _luce / 0.16
		draw_line(centro(), _fine, Color(1.0, 0.6, 0.25, 0.5 * a), 7.0)
		draw_line(centro(), _fine, Color(1.0, 0.95, 0.8, a), 3.0)
		draw_circle(_fine, 6.0 * a, Color(1.0, 0.85, 0.6, a))
	else:
		# un filo di puntini mostra dove manda la luce
		var da := centro()
		var dir := (to_local(uscita) - da).normalized()
		for i in 5:
			var k := fmod(_t * 0.6 + i * 0.2, 1.0)
			draw_rect(Rect2((da + dir * (30.0 + k * 70.0)).round(), Vector2(2, 2)), Color(1.0, 0.85, 0.6, 0.55 * (1.0 - k)))
