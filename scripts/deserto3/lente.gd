extends Area2D
## Lente di vetro incastonata nella pietra: raccoglie il sole del tramonto e brucia.
##   a cicli     si carica (arancio, con una traccia sottile), poi il raggio spazza il suolo da `da` ad `a`
##               (punti del livello, in pixel). Le lastre di roccia fanno da riparo.
##   a_colpo     resta spenta finché non la si colpisce; allora brucia una volta verso `a`, e il vetro
##               incrinato che incontra si spacca.

const U := 29.0
const RIPOSO := 1.5
const CARICA := 0.9
const DANNO := 14.0

var da := Vector2.ZERO
var a := Vector2.ZERO
var a_colpo := false
var brucia := 2.2
var fase := 0.0

var _t := 0.0
var _acceso := -1.0  # solo a_colpo: secondi da quando è stata colpita
var _stato := 0  # 0 spenta, 1 carica, 2 brucia
var _punta := Vector2.ZERO  # dove arriva il raggio
var _nives: Node2D
var _tex: Texture2D
var _brace: Texture2D


func _ready() -> void:
	add_to_group("lente")
	_tex = load("res://assets/d_3_cattedrale/oggetti/lente.png")
	_brace = load("res://assets/d_3_cattedrale/oggetti/brace.png")
	_t = fase
	collision_mask = 0
	collision_layer = 0
	if a_colpo:
		collision_layer = 4
		add_to_group("bersaglio")
		var f := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 25.0
		f.shape = c
		add_child(f)
	z_index = 1


func colpisci(_danno: int) -> void:
	if _acceso < 0.0:
		_acceso = 0.0
		Suoni.suona("lente", -4.0, 1.2)


func urto(danno: int) -> void:
	colpisci(danno)


func sta_bruciando() -> bool:
	return _stato == 2


func _physics_process(delta: float) -> void:
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		return
	_t += delta
	var prima := _stato
	var k := 1.0
	if a_colpo:
		if _acceso >= 0.0:
			_acceso += delta
		_stato = 0 if _acceso < 0.0 else (1 if _acceso < 0.35 else 2)
		if _acceso > 1.2:
			_acceso = -1.0
	else:
		var c := fmod(_t, RIPOSO + CARICA + brucia)
		_stato = 0 if c < RIPOSO else (1 if c < RIPOSO + CARICA else 2)
		k = clampf((c - RIPOSO - CARICA) / brucia, 0.0, 1.0)
	var vicina := absf(_nives.global_position.x - global_position.x) < 14.0 * U
	visible = vicina
	if _stato > 0:
		_mira(da.lerp(a, k) if not a_colpo else a)
	if vicina and _stato == 2:
		if prima != 2:
			Suoni.suona("raggio", -6.0, 1.3)
		_scotta()
	if vicina:
		queue_redraw()


func _mira(meta: Vector2) -> void:
	var dir := (meta - global_position).normalized()
	var q := PhysicsRayQueryParameters2D.create(global_position + dir * 24.0, meta + dir * 12.0, 1)
	var r := get_world_2d().direct_space_state.intersect_ray(q)
	_punta = meta if r.is_empty() else r["position"]
	if a_colpo and _stato == 2 and not r.is_empty() and r["collider"].is_in_group("fragile"):
		_nives.sfonda(r["collider"])
		Suoni.suona("sgretola")


func _scotta() -> void:
	for alto in [10.0, 30.0, 48.0]:
		if _nives.accovacciata and alto > 34.0 or _nives.raccolta and alto > 30.0:
			continue
		var p := _nives.global_position - Vector2(0, alto)
		if Geometry2D.get_closest_point_to_segment(p, global_position, _punta).distance_to(p) < 11.0:
			_nives.ferisci(DANNO, _punta)
			return


func _draw() -> void:
	var fw := _tex.get_width() / 3.0
	var fh := float(_tex.get_height())
	if _stato > 0:
		var p := to_local(_punta)
		if _stato == 1:
			draw_dashed_line(Vector2.ZERO, p, Color(1.0, 0.75, 0.4, 0.55), 1.0, 6.0)
		else:
			var l := 5.0 + sin(_t * 40.0)
			draw_line(Vector2.ZERO, p, Color(1.0, 0.5, 0.15, 0.45), l * 2.4)
			draw_line(Vector2.ZERO, p, Color(1.0, 0.78, 0.35, 0.9), l)
			draw_line(Vector2.ZERO, p, Color(1.0, 0.98, 0.85), 2.0)
		var bw := _brace.get_width() / 3.0
		var posa := 0 if _stato == 1 else 1 + int(_t * 10.0) % 2
		draw_texture_rect_region(_brace, Rect2(p.x - bw * 0.5, p.y - _brace.get_height() + 9.0, bw, _brace.get_height()), Rect2(posa * bw, 0, bw, _brace.get_height()))
	draw_texture_rect_region(_tex, Rect2(-fw * 0.5, -fh * 0.5, fw, fh), Rect2(_stato * fw, 0, fw, fh))
