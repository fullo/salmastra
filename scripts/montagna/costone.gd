extends Node2D
## Sassi che cadono a tempo da un costone: un'ombra a terra li annuncia, si allarga mentre il sasso scende
## e all'impatto è larga quanto lui.

const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
var livello: Node
var periodo := 2.6
var scarto := 0.0
var una_volta := false  # un sasso solo, subito (l'urto della Testuggine): dopo l'impatto sparisce
var _t := 0.0
var _suolo_y := 0.0
var _pendio := 0.0  # inclinazione del terreno sotto il costone: l'ombra ci si appoggia
var _sasso: Node2D
var _lanciato := false
const AVVISO := 1.1
const RAGGIO := 12.0  # mezza larghezza del sasso


func _ready() -> void:
	add_to_group("costone")
	_t = scarto
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 30 * 29.0), 1)
	await get_tree().physics_frame
	var r := get_world_2d().direct_space_state.intersect_ray(q)
	_suolo_y = (r["position"].y - global_position.y) if not r.is_empty() else 8.0 * 29.0
	if not r.is_empty():
		_pendio = (r["normal"] as Vector2).angle() + PI * 0.5


func _physics_process(delta: float) -> void:
	if una_volta and _lanciato:
		if not is_instance_valid(_sasso) or _sasso.is_queued_for_deletion():
			queue_free()
		queue_redraw()
		return
	var n: Node2D = get_tree().get_first_node_in_group("giocatrice")
	if n == null or not una_volta and absf(n.global_position.x - global_position.x) > 16 * 29.0:
		return
	_t += delta
	if _t >= periodo:
		_t = 0.0
		var p := ProiettileNemico.new()
		p.aspetto = "sasso"
		p.masso = true
		p.velocita = Vector2(0, 1.0 * 29.0)
		p.gravita = 22.0 * 29.0
		p.danno = 10.0
		p.position = livello.to_local(global_position)
		livello.add_child(p)
		_sasso = p
		_lanciato = true
	Vista.ridisegna(self, 600.0)


func _draw() -> void:
	var k := ombra()
	if k > 0.0:
		draw_set_transform(Vector2(0, _suolo_y + 1), _pendio, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, RAGGIO * (0.5 + 0.5 * k), Color(0.1, 0.04, 0.1, 0.3 + 0.4 * k))
		draw_set_transform(Vector2.ZERO)


## Da 0 (niente ombra) a 1 (il sasso tocca terra): metà nel preavviso, metà durante la caduta.
func ombra() -> float:
	if is_instance_valid(_sasso) and not _sasso.is_queued_for_deletion():
		return 0.5 + 0.5 * clampf((_sasso.global_position.y - global_position.y) / (_suolo_y - RAGGIO), 0.0, 1.0)
	return 0.5 * clampf((_t - (periodo - AVVISO)) / AVVISO, 0.0, 1.0)
