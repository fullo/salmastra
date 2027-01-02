extends AnimatableBody2D
## Piattaforma appesa al carroponte (bioma E, livello 3).
##   corsa      spostamento in unità (Y in alto): va e torna con una sosta ai due capi
##   cede       la catena si spezza dopo mezzo secondo di peso; la piattaforma torna dopo tre secondi
## La posizione è il centro della superficie su cui si sta in piedi.

const U := 29.0
const TEX := "res://assets/e_3_cantiere/oggetti/"
const REGGE := 0.65

var corsa := Vector2.ZERO
var velocita := 3.2
var sosta := 0.7
var fase := 0.0  # secondi di ritardo
var cede := false
var mezza := 50.0  # mezza larghezza utile

var _k := 0.0
var _dir := 1.0
var _attesa := 0.0
var _casa := Vector2.ZERO
var _peso := 0.0
var _giu := 0.0
var _forma: CollisionShape2D
var _pose: Array = []
var _catena: Texture2D


func _ready() -> void:
	add_to_group("appesa")
	sync_to_physics = false
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(mezza * 2.0, 10)
	_forma.shape = r
	_forma.position.y = 5
	_forma.one_way_collision = true
	_forma.one_way_collision_margin = 6.0
	add_child(_forma)
	_casa = position
	_attesa = sosta + fase
	_pose = [load(TEX + "appesa.png"), load(TEX + "appesa_rotta.png")]
	_catena = load(TEX + "catena.png")


func _physics_process(delta: float) -> void:
	Vista.ridisegna(self, 900.0)
	if cede:
		_reggi(delta)
		return
	if corsa == Vector2.ZERO:
		return
	if _attesa > 0.0:
		_attesa -= delta
		return
	_k = clampf(_k + _dir * velocita / corsa.length() * delta, 0.0, 1.0)
	if _k == 0.0 or _k == 1.0:
		_dir = -_dir
		_attesa = sosta
	position = _casa + Vector2(corsa.x, -corsa.y) * U * smoothstep(0.0, 1.0, _k)


func _reggi(delta: float) -> void:
	if _giu > 0.0:
		_giu += delta
		position.y += (4.0 + 26.0 * _giu) * U * delta * 0.6 if _giu < 1.4 else 0.0
		_forma.disabled = _giu > 0.12
		if _giu > 3.4:
			_giu = 0.0
			_peso = 0.0
			position = _casa
			_forma.disabled = false
		return
	var n := get_tree().get_first_node_in_group("giocatrice") as CharacterBody2D
	if n == null:
		return
	var d := n.global_position - global_position
	if absf(d.x) < mezza + 8.0 and absf(d.y) < 6.0 and n.is_on_floor():
		if _peso == 0.0:
			Suoni.suona("filo", -6.0)
		_peso += delta
	else:
		_peso = maxf(_peso - delta * 0.5, 0.0)
	if _peso > REGGE:
		_giu = delta
		Suoni.suona("sgretola", -6.0)


func _draw() -> void:
	if _giu > 1.4:
		return
	var rotta := _peso > REGGE * 0.45 or _giu > 0.0
	var tex: Texture2D = _pose[1 if rotta else 0]
	var h := float(tex.get_height())
	var sx := roundf(sin(_peso * 60.0) * 1.5) if _peso > 0.05 and _giu == 0.0 else 0.0
	# la superficie disegnata sta circa 15 pixel sopra il fondo dell'immagine
	var y := 15.0 - h
	draw_texture(tex, Vector2(roundf(-tex.get_width() * 0.5) + sx, y))
	if _giu == 0.0:
		var mh := float(_catena.get_height())
		for i in 14:
			draw_texture(_catena, Vector2(roundf(-_catena.get_width() * 0.5) + sx, y - (i + 1) * (mh - 2.0)))
