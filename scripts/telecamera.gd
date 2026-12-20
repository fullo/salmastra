extends Camera3D
## Telecamera laterale: segue Nives con un po' di anticipo e si allontana con la velocità,
## così rotolando forte si vede in tempo dove atterrare.

var bersaglio: Node3D
var distanza_base := 13.0
var distanza_extra := 7.0
var anticipo := 2.5
var morbidezza := 5.0
var _anticipo_attuale := 0.0
var _distanza := 13.0


func _ready() -> void:
	fov = 55.0
	current = true
	if bersaglio:
		global_position = bersaglio.global_position + Vector3(0, 2, distanza_base)


func _physics_process(delta: float) -> void:
	if bersaglio == null:
		return
	var v: Vector3 = bersaglio.velocity
	var verso: float = bersaglio.verso
	_anticipo_attuale = lerpf(_anticipo_attuale, verso * anticipo + v.x * 0.15, delta * 2.0)
	var veloce := clampf((absf(v.x) - 8.0) / 14.0, 0.0, 1.0)
	_distanza = lerpf(_distanza, distanza_base + distanza_extra * veloce, delta * 1.5)
	var meta: Vector3 = bersaglio.global_position + Vector3(_anticipo_attuale, 3.2, _distanza)
	global_position = global_position.lerp(meta, clampf(delta * morbidezza, 0.0, 1.0))
	h_offset = 0.0
	v_offset = 0.0
	if Effetti.scossa > 0.0:
		h_offset = randf_range(-1, 1) * Effetti.scossa * 0.4
		v_offset = randf_range(-1, 1) * Effetti.scossa * 0.4
		Effetti.scossa = maxf(Effetti.scossa - delta * 2.0, 0.0)
	look_at(global_position + Vector3(0, -0.13, -1), Vector3.UP)  # leggermente dall'alto, per vedere il suolo
