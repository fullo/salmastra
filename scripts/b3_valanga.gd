extends Node2D
## La valanga di sale della Cresta Bianca. Parte quando Nives passa x_inizio e la insegue giù
## per il lungo pendio, seguendo il terreno; accelera fino a una velocità che di corsa non si
## regge, ma raccolta a sfera in discesa sì. Chi viene raggiunto perde una vita e riparte
## dall'ultima lanterna (prima della valanga). Si ferma e si sfalda contro lo sperone in x_fine.
## Disegno: fronte e corpo dalle strisce di assets/b_3_cresta/valanga (provvisorie, finché non arriva la
## tavola di Francesco), più massi che rotolano davanti.

signal raggiunta
signal fermata

const U := 29.0
const V_INIZIO := 7.0 * U
const V_MAX := 12.5 * U
const ACCEL := 2.2 * U

var x_inizio := 0.0  # pixel
var x_fine := 0.0
var partenza := 0.0  # pixel: dove compare il fronte quando parte (dietro Nives)
var attiva := false
var finita := false
var x := 0.0
var y := 0.0
var v := 0.0

var _fronte: AnimatedSprite2D
var _corpo: Node2D
var _t := 0.0
var _massi: Array = []
var _nives: Node2D


func _ready() -> void:
	add_to_group("valanga")
	z_index = 3
	var sf := SpriteFrames.new()
	var tex: Texture2D = load("res://assets/b_3_cresta/valanga/fronte.png")
	sf.set_animation_speed("default", 12.0)
	for i in 4:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * 128, 0, 128, 128)
		sf.add_frame("default", at)
	_fronte = AnimatedSprite2D.new()
	_fronte.sprite_frames = Cicli.chiudi(sf)
	_fronte.offset = Vector2(-64, -64 + 10)
	_fronte.play("default")
	_corpo = Corpo.new()
	_corpo.valanga = self
	add_child(_corpo)
	add_child(_fronte)
	visible = false


func azzera() -> void:
	attiva = false
	finita = false
	visible = false
	for m in _massi:
		if is_instance_valid(m):
			m.queue_free()
	_massi.clear()


func parti() -> void:
	attiva = true
	visible = true
	x = partenza
	y = _suolo(x)
	v = V_INIZIO
	Suoni.suona("schianto", 0.0, 0.6)
	Suoni.suona("sabbia", 0.0, 0.5)
	Effetti.scuoti(0.8)


func _suolo(px: float) -> float:
	var spazio := get_world_2d().direct_space_state
	var da := Vector2(px, y - 12.0 * U if y != 0.0 else -60.0 * U)
	var q := PhysicsRayQueryParameters2D.create(da, da + Vector2(0, 80.0 * U), 1)
	var r := spazio.intersect_ray(q)
	return r["position"].y if not r.is_empty() else y


func _physics_process(delta: float) -> void:
	_t += delta
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		if _nives == null:
			return
	if finita:
		return
	if not attiva:
		if _nives.global_position.x >= x_fine:
			finita = true  # Nives è già oltre (partita ripresa da una lanterna più avanti): tornando indietro la neve è caduta
			return
		if Partita.in_gioco() and _nives.global_position.x > x_inizio and _nives.global_position.x < x_fine:
			parti()
		return
	v = minf(v + ACCEL * delta, V_MAX)
	x += v * delta
	y = lerpf(y, _suolo(x), clampf(delta * 10.0, 0.0, 1.0))
	_fronte.global_position = Vector2(x, y)
	# massi che rotolano davanti al fronte
	if int(_t * 3.0) != int((_t - delta) * 3.0):
		_masso()
	for m in _massi:
		if is_instance_valid(m):
			m.position.x += (v + 1.5 * U) * delta
			m.position.y = lerpf(m.position.y, _suolo(m.position.x) - 12.0, clampf(delta * 12.0, 0.0, 1.0))
			m.rotation += delta * 9.0
			if m.position.x > x + 3.0 * U or m.position.x > x_fine:
				m.queue_free()
	_massi = _massi.filter(func(m): return is_instance_valid(m))
	Effetti.scossa = maxf(Effetti.scossa, 0.12)
	# raggiunta?
	if _nives.global_position.x < x + 0.6 * U and absf(_nives.global_position.y - y) < 6.0 * U:
		attiva = false
		raggiunta.emit()
		Suoni.suona("caduta")
		Partita.precipita()
		return
	if x >= x_fine:
		attiva = false
		finita = true
		Suoni.suona("schianto", 0.0, 0.5)
		Effetti.scuoti(1.0)
		for i in 10:
			Effetti.polvere(get_parent(), Vector2(x - i * 12.0, y))
		create_tween().tween_property(self, "modulate:a", 0.0, 1.2)
		fermata.emit()


func _masso() -> void:
	var s := Sprite2D.new()
	s.texture = load("res://assets/b_3_cresta/valanga/masso.png")
	s.scale = Vector2.ONE * randf_range(0.6, 1.1)
	s.position = Vector2(x + 0.5 * U, y - 12.0)
	add_child(s)
	_massi.append(s)


## Il corpo della valanga, dietro il fronte fino al bordo sinistro dello schermo.
class Corpo extends Node2D:
	var valanga: Node
	var tex: Texture2D = load("res://assets/b_3_cresta/valanga/corpo.png")  # tenuta: caricata in _draw si disegna bianca

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if not valanga.visible:
			return
		var f := int(valanga._t * 10.0) % 4
		var x: float = valanga.x - 60.0
		for i in 10:
			var px := x - 120.0 * (i + 1)
			var py: float = valanga._suolo(px + 60.0)
			draw_texture_rect_region(tex, Rect2(px, py - 118.0, 128, 128), Rect2(((f + i) % 4) * 128, 0, 128, 128))
			draw_rect(Rect2(px, py + 8.0, 128, 200), Color(0.86, 0.87, 0.94))
