extends Node
## Bufera del livello 3: la grande tempesta di sabbia, a cicli più serrati delle dune del livello 1.
## 12 secondi di calma, 3 di avviso, 12 di bufera; il vento cambia verso a ogni ciclo e spinge
## Nives anche in aria. Durante la bufera un velo di sabbia copre lo schermo e lascia solo
## l'alone della lanterna di Nives, il cono della Torcia e le luci del livello (fanali accesi).
## Dentro i ripari (stive, murate alte) il vento non soffia.
## Le creature leggono la bufera dal gruppo "bufera" (intensita, verso).

const U := 29.0
const CALMA := 12.0
const AVVISO := 3.0
const DURATA := 12.0
const FORZA := 10.0 * U  # accelerazione del vento, pixel/s²

var livello: Node  # LivelloBase
var x0 := -INF  # tratto in cui soffia (pixel)
var x1 := INF
var ripari: Array[Rect2] = []  # in pixel
var calma_in_aria: Array[Vector2] = []  # tratti (x0, x1 in pixel) sopra il vuoto: chi è in aria non viene spinto
var attiva := false  # bufera forzata (per esempio durante il boss)
var spinta_extra := 0.0  # vento aggiunto dal boss, pixel/s²
var verso := 1.0  # -1 verso sinistra, +1 verso destra
var intensita := 0.0  # 0..1
var velo_max := 0.86
var _t := 0.0
var _avvisato := false
var _velo: ColorRect
var _mat: ShaderMaterial
var _sabbia: CPUParticles2D
var _forza_velo := 0.0


func _ready() -> void:
	add_to_group("bufera")
	var strato := CanvasLayer.new()
	strato.layer = 4
	add_child(strato)
	_sabbia = CPUParticles2D.new()
	_sabbia.position = Vector2(320, 180)
	_sabbia.amount = 260
	_sabbia.lifetime = 0.9
	_sabbia.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sabbia.emission_rect_extents = Vector2(420, 200)
	_sabbia.spread = 6.0
	_sabbia.gravity = Vector2.ZERO
	_sabbia.initial_velocity_min = 700.0
	_sabbia.initial_velocity_max = 1050.0
	_sabbia.scale_amount_min = 1.0
	_sabbia.scale_amount_max = 3.0
	_sabbia.color = Color(0.95, 0.78, 0.55, 0.75)
	_sabbia.color_ramp = Cicli.dissolvenza()
	_sabbia.emitting = false
	strato.add_child(_sabbia)
	# il velo usa lo shader del buio delle miniere, con il colore della sabbia
	_velo = ColorRect.new()
	_velo.size = Vector2(640, 360)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/buio.gdshader")
	_mat.set_shader_parameter("colore", Color(0.66, 0.45, 0.28, 1.0))
	_velo.material = _mat
	strato.add_child(_velo)


func in_zona() -> bool:
	var n: Node2D = livello.nives
	return attiva or (n.global_position.x > x0 and n.global_position.x < x1)


func al_riparo(p: Vector2) -> bool:
	for r in ripari:
		if r.has_point(p):
			return true
	return false


## Secondi alla prossima bufera (0 se è in corso): per le prove e per l'interfaccia.
func _in_aria_sul_vuoto(n: Node2D) -> bool:
	if not n.has_method("is_on_floor") or n.is_on_floor():
		return false
	for t in calma_in_aria:
		if n.global_position.x > t.x and n.global_position.x < t.y:
			return true
	return false


func fase_ciclo() -> float:
	return fmod(_t, CALMA + AVVISO + DURATA)


func _process(delta: float) -> void:
	var n: Node2D = livello.nives
	var meta := 0.0
	if in_zona():
		_t += delta
		var ciclo := fase_ciclo()
		if ciclo > CALMA and ciclo < CALMA + AVVISO:
			meta = 0.25
			if not _avvisato:
				_avvisato = true
				verso = -verso
				if livello.hud:
					livello.hud.avviso(tr("Arriva la bufera!  Vento ") + tr("verso destra  >>>" if verso > 0 else "verso sinistra  <<<"), 2.5)
				Suoni.suona("raffica")
		elif ciclo >= CALMA + AVVISO:
			meta = 1.0
		else:
			_avvisato = false
		if attiva:
			meta = maxf(meta, 0.55)
	intensita = move_toward(intensita, meta, delta * 0.8)
	var vento := verso * FORZA * intensita + spinta_extra
	if al_riparo(n.global_position) or _in_aria_sul_vuoto(n):
		vento = 0.0
	n.vento = vento
	_sabbia.emitting = intensita > 0.3 or absf(spinta_extra) > 0.0
	_sabbia.direction = Vector2(signf(vento) if vento != 0.0 else verso, 0.05)
	if livello.sfondo and livello.sfondo.has_method("polvere"):
		livello.sfondo.polvere(intensita)
	Suoni.vento(maxf(intensita, minf(absf(spinta_extra) / FORZA, 1.0)))
	_aggiorna_velo(delta, n)


func _aggiorna_velo(delta: float, n: Node2D) -> void:
	var meta := velo_max * smoothstep(0.35, 1.0, intensita)
	if al_riparo(n.global_position):
		meta *= 0.4
	_forza_velo = move_toward(_forza_velo, meta, delta * 1.2)
	_velo.visible = _forza_velo > 0.01
	if not _velo.visible:
		return
	var tr := get_viewport().get_canvas_transform()
	_mat.set_shader_parameter("forza", _forza_velo)
	_mat.set_shader_parameter("centro", tr * (n.global_position + Vector2(0, -30)))
	_mat.set_shader_parameter("raggio", 70.0 + 40.0 * Partita.lanterna / Partita.lanterna_max)
	var f: Node2D = n.get("_fascio")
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


func velo() -> float:
	return _forza_velo


func in_tempesta() -> bool:
	return intensita > 0.6
