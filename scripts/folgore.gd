extends Node2D
## Folgore (arma del bioma D): un arco elettrico corto. Scatta sul bersaglio più vicino nella direzione di
## mira, poi salta da un nemico all'altro: 2 salti al livello I, 3 al II, 4 al III. Non lo fermano le sfere di vetro degli
## stercorari (gruppo "scudo"). Riaccende le folgoriti spente (gruppo "folgorite", metodo accendi()) e
## incrina le pareti false. Senza bersagli l'arco si perde nell'aria.

const U := 29.0
const MEZZO_CONO := 0.62  # radianti ai lati della mira
const DURATA := 0.17

var livello := 1
var toccati: Array = []  # chi è stato raggiunto, per le prove
var _punti := PackedVector2Array()
var _t := 0.0
var _arco: Texture2D
var _impatto: Texture2D


func _ready() -> void:
	add_to_group("colpo_folgore")
	z_index = 2
	_arco = load("res://assets/d_1_deserto/oggetti/arco.png")
	_impatto = load("res://assets/d_1_deserto/oggetti/arco_impatto.png")


func portata() -> float:
	return (5.4 + 0.6 * livello) * U


## Il primo bersaglio più un salto per ognuno degli altri.
func bersagli() -> int:
	return 2 + livello


func scocca(da: Vector2, dir: Vector2) -> void:
	_punti = PackedVector2Array([da])
	var qui := da
	var danno := 3 + livello
	for i in bersagli():
		var b := _prossimo(qui, dir if i == 0 else Vector2.ZERO, portata() if i == 0 else 4.5 * U)
		if b == null:
			break
		toccati.append(b)
		qui = centro(b)
		_punti.append(qui)
		if b.has_method("accendi"):
			b.accendi()
		else:
			DatiArmi.colpisci(b, maxi(danno - i, 1), "folgore")
	if toccati.is_empty():
		_a_vuoto(da, dir)
	queue_redraw()


## Il centro del corpo di un bersaglio: molti hanno l'origine ai piedi.
static func centro(b: Node2D) -> Vector2:
	for f in b.get_children():
		if f is CollisionShape2D:
			return f.global_position
	return b.global_position


func _prossimo(da: Vector2, dir: Vector2, entro: float) -> Node2D:
	var meglio: Node2D = null
	var minima := entro
	for b: Node2D in get_tree().get_nodes_in_group("bersaglio") + get_tree().get_nodes_in_group("folgorite"):
		if b in toccati or b.is_in_group("scudo") or b.is_queued_for_deletion():
			continue
		if b is Area2D and not b.monitorable or b.get("attivo") == false and not b.is_in_group("boss_pezzo") and not b.is_in_group("risonante"):
			continue
		if b.has_method("accendi") and b.accesa_ora:
			continue
		var d := centro(b) - da
		if d.length() >= minima or dir != Vector2.ZERO and d.length() > 0.8 * U and absf(dir.angle_to(d)) > MEZZO_CONO:
			continue
		if not _raggio(da, centro(b)).is_empty():
			continue
		minima = d.length()
		meglio = b
	return meglio


func _raggio(da: Vector2, a: Vector2) -> Dictionary:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(da, a, 1))


func _a_vuoto(da: Vector2, dir: Vector2) -> void:
	var fine := da + dir * portata() * 0.8
	var urto := _raggio(da, fine)
	if not urto.is_empty():
		fine = urto["position"]
		if urto["collider"].has_method("incrina"):
			urto["collider"].incrina(3)
	_punti.append(fine)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _t > DURATA:
		queue_free()


func _draw() -> void:
	var w := _arco.get_width() / 4.0
	var h := float(_arco.get_height())
	for i in _punti.size() - 1:
		var d := _punti[i + 1] - _punti[i]
		if d.length() < 2.0:
			continue
		# l'arco si allunga fra i due punti e cambia forma a ogni fotogramma
		var posa := 1 + (int(_t * 30.0) + i) % 2
		draw_set_transform(to_local(_punti[i]), d.angle(), Vector2(1.0, (0.7 + 0.15 * livello) * (1.0 if (int(_t * 30.0) + i) % 4 < 2 else -1.0)))
		draw_texture_rect_region(_arco, Rect2(-4, -h * 0.5, d.length() + 8, h), Rect2(posa * w + (13 if posa == 1 else 5), 0, w - (26 if posa == 1 else 10), h))
		draw_set_transform(to_local(_punti[i + 1]))
		var wi := _impatto.get_width() / 3.0
		draw_texture_rect_region(_impatto, Rect2(-wi * 0.5, -_impatto.get_height() * 0.5, wi, _impatto.get_height()), Rect2(mini(1 + int(_t / DURATA * 2.0), 2) * wi, 0, wi, _impatto.get_height()))
	draw_set_transform(Vector2.ZERO)
