extends Node
## Radice del gioco sui telefoni (project.godot: run/main_scene.mobile). Il gioco resta a 640x360, ingrandito a
## pixel interi in un riquadro al centro; i comandi da toccare si disegnano sopra, su tutto lo schermo, così sui
## telefoni lunghi occupano anche le strisce ai lati. Si prova anche sul computer: godot --path . scenes/telefono.tscn

const ComandiSchermo := preload("res://scripts/tocco/comandi_schermo.gd")
const MISURA := Vector2(640, 360)

var gioco: Node
var comandi: ComandiSchermo
var k := 1  # pixel dello schermo per ogni pixel del gioco
var _riquadro: SubViewportContainer
var _vista: SubViewport
var _sopra: SubViewportContainer
var _nitido := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Comandi.tocco = true
	Comandi.telefono = self
	var finestra := get_tree().root
	finestra.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	RenderingServer.set_default_clear_color(Color.BLACK)
	# sugli schermi veloci non serve disegnare più fotogrammi di quanti ne calcola il gioco: consuma solo batteria
	if DisplayServer.screen_get_refresh_rate() > 61.0:
		Engine.max_fps = 60

	_riquadro = _contenitore()
	_vista = _riquadro.get_child(0)
	_vista.snap_2d_transforms_to_pixel = true
	gioco = load("res://scenes/main.tscn").instantiate()
	_vista.add_child(gioco)

	_sopra = _contenitore()
	_sopra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strato: SubViewport = _sopra.get_child(0)
	strato.transparent_bg = true
	strato.gui_disable_input = true
	comandi = ComandiSchermo.new()
	comandi.gioco = gioco
	strato.add_child(comandi)
	finestra.size_changed.connect(_disponi)
	_disponi()


func _contenitore() -> SubViewportContainer:
	var c := SubViewportContainer.new()
	c.stretch = true
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var v := SubViewport.new()
	v.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	c.add_child(v)
	add_child(c)
	return c


func _disponi() -> void:
	var schermo := Vector2(get_tree().root.size)
	k = maxi(1, int(minf(schermo.x / MISURA.x, schermo.y / MISURA.y)))
	_riquadro.stretch_shrink = 1 if _nitido else k
	_riquadro.size = MISURA * k
	_riquadro.position = ((schermo - MISURA * k) * 0.5).floor()
	_sopra.stretch_shrink = k
	var s := (schermo / k).ceil()
	_sopra.size = s * k
	# la parte di schermo libera da fotocamera e angoli arrotondati
	var libero := Rect2(Vector2.ZERO, schermo)
	if OS.has_feature("mobile"):
		var r := Rect2(DisplayServer.get_display_safe_area())
		if r.has_area():
			libero = libero.intersection(r)
	comandi.disponi(s, Rect2(libero.position / k, libero.size / k), _riduzione())


## Sui tablet i pulsanti non devono crescere con lo schermo: le dita sono sempre le stesse.
func _riduzione() -> float:
	if not OS.has_feature("mobile"):
		return 1.0
	var mm := k * 25.4 / maxf(DisplayServer.screen_get_dpi(), 72.0)  # millimetri per pixel del gioco
	return clampf(0.24 / mm, 0.5, 1.0)


## Per le scene che scorrono piano (l'apertura): stesso riquadro, ma disegnato a tutta risoluzione.
func nitido(si: bool) -> void:
	_nitido = si
	_vista.size_2d_override = Vector2i(MISURA) if si else Vector2i.ZERO
	_vista.size_2d_override_stretch = si
	_vista.snap_2d_transforms_to_pixel = not si
	_vista.oversampling = not si
	_disponi()


func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch or ev is InputEventScreenDrag:
		if comandi.dito(ev, ev.position / k):
			get_viewport().set_input_as_handled()
	elif ev is InputEventJoypadButton or (ev is InputEventJoypadMotion and absf(ev.axis_value) > 0.5):
		comandi.col_joypad = true


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_WM_GO_BACK_REQUEST and comandi:
		comandi.indietro()
	elif cosa in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and comandi:
		comandi.lascia_tutto()
