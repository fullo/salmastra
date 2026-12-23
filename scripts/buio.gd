extends CanvasLayer
## Buio delle miniere: un velo scuro con l'alone della lanterna e il cono del Fascio.
## Le zone buie sono rettangoli (in pixel); entrandoci il buio cala in mezzo secondo.

var nives: Node2D
var zone: Array[Rect2] = []
var massimo := 1.0  # quanto si fa scuro: meno di 1 lascia intravedere la sala
var _forza := 0.0
var _rett: ColorRect
var _mat: ShaderMaterial


func _ready() -> void:
	layer = 4
	_rett = ColorRect.new()
	_rett.size = Vector2(640, 360)
	_rett.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/buio.gdshader")
	_rett.material = _mat
	add_child(_rett)


func al_buio() -> bool:
	for z in zone:
		if z.has_point(nives.global_position):
			return true
	return false


func _process(delta: float) -> void:
	if nives == null:
		return
	_forza = move_toward(_forza, massimo if al_buio() else 0.0, delta * 2.0)
	visible = _forza > 0.0
	if not visible:
		return
	var tr := get_viewport().get_canvas_transform()
	var c: Vector2 = tr * (nives.global_position + Vector2(0, -30))
	_mat.set_shader_parameter("forza", _forza)
	_mat.set_shader_parameter("centro", c)
	# l'alone si restringe quando la lanterna è scarica
	_mat.set_shader_parameter("raggio", 55.0 + 45.0 * Partita.lanterna / Partita.lanterna_max)
	var f: Node2D = nives.get("_fascio")
	var acceso := f != null and f.visible
	_mat.set_shader_parameter("fascio_on", 1.0 if acceso else 0.0)
	if acceso:
		_mat.set_shader_parameter("centro", tr * f.global_position)
		_mat.set_shader_parameter("fascio_dir", Vector2.RIGHT.rotated(f.angolo))
		_mat.set_shader_parameter("fascio_lung", f.lunghezza)
	var luci: Array[Vector4] = []
	for l in get_tree().get_nodes_in_group("luce"):
		if luci.size() >= 8:
			break
		var p: Vector2 = tr * l.global_position
		if p.x > -100 and p.x < 740 and p.y > -100 and p.y < 460:
			luci.append(Vector4(p.x, p.y, l.get_meta("raggio", 50.0), l.get_meta("intensita", 0.8)))
	while luci.size() < 8:
		luci.append(Vector4(0, 0, 0, 0))
	_mat.set_shader_parameter("luci", luci)
