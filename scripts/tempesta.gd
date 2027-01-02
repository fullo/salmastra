extends Node
## Tempesta di sabbia a cicli: 20 secondi di calma, 3 di avviso, 15 di tempesta.
## Durante la tempesta il vento spinge Nives, la visibilità cala e i piani lontani spariscono.
## Il vento cambia verso a ogni ciclo: una volta contro, una volta alle spalle.
## In piedi si fatica; in forma raccolta la sfera resiste meglio e, col vento alle spalle, accelera.

const U := 29.0
const CALMA := 20.0
const AVVISO := 3.0
const DURATA := 15.0
const FORZA := 9.0 * U  # accelerazione del vento, pixel/s²

var livello: Node  # LivelloBase
var x0 := 0.0  # tratto in cui soffia (pixel)
var x1 := 0.0
var attiva := false  # forzata (per esempio durante il boss)
var verso := -1.0  # -1 contro (verso sinistra), +1 alle spalle
var intensita := 0.0  # 0..1
var velo_max := 0.42  # al chiuso (nella lanterna) la sabbia entra solo dalle finestre: velo leggero
var _t := 12.0
var _velo: ColorRect
var _sabbia: CPUParticles2D
var _avvisato := false


func _ready() -> void:
	var strato := CanvasLayer.new()
	strato.layer = 3
	add_child(strato)
	_velo = ColorRect.new()
	_velo.size = Vector2(640, 360)
	_velo.color = Color(0.85, 0.62, 0.4, 0.0)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strato.add_child(_velo)
	_sabbia = CPUParticles2D.new()
	_sabbia.position = Vector2(320, 180)
	_sabbia.amount = 220
	_sabbia.lifetime = 0.9
	_sabbia.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sabbia.emission_rect_extents = Vector2(420, 200)
	_sabbia.spread = 6.0
	_sabbia.gravity = Vector2.ZERO
	_sabbia.initial_velocity_min = 700.0
	_sabbia.initial_velocity_max = 1000.0
	_sabbia.scale_amount_min = 1.0
	_sabbia.scale_amount_max = 3.0
	_sabbia.color = Color(0.95, 0.78, 0.55, 0.7)
	_sabbia.color_ramp = Cicli.dissolvenza()
	_sabbia.emitting = false
	strato.add_child(_sabbia)


func in_zona() -> bool:
	var n: Node2D = livello.nives
	return attiva or (n.global_position.x > x0 and n.global_position.x < x1)


func _process(delta: float) -> void:
	var n: Node2D = livello.nives
	var meta := 0.0
	if in_zona():
		_t += delta
		var ciclo := fmod(_t, CALMA + AVVISO + DURATA)
		if ciclo > CALMA and ciclo < CALMA + AVVISO:
			meta = 0.25
			if not _avvisato:
				_avvisato = true
				verso = -verso
				livello.hud.avviso(tr("Arriva la tempesta!  Vento ") + tr("alle spalle  >>>" if verso > 0 else "contro  <<<"), 3.0)
				Suoni.suona("vento")
		elif ciclo >= CALMA + AVVISO:
			meta = 1.0
		else:
			_avvisato = false
	intensita = move_toward(intensita, meta, delta * 0.8)
	n.vento = verso * FORZA * intensita
	_velo.color.a = velo_max * intensita
	_velo.visible = intensita > 0.0
	_sabbia.emitting = intensita > 0.3
	_sabbia.direction = Vector2(verso, 0.05)
	livello.sfondo.polvere(intensita * velo_max / 0.42)
	Suoni.vento(intensita)


func in_tempesta() -> bool:
	return intensita > 0.6
