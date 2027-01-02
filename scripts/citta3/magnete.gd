extends Node2D
## Magnete del Cantiere (bioma E, livello 3): da acceso solleva la sfera di Nives, che è di metallo, e la
## porta con sé lungo il binario. In piedi non la prende. Si lascia la presa aprendosi (si può ancora
## saltare) o con un colpo a terra; se il magnete si spegne, la sfera cade.
## La posizione è la faccia di sotto del magnete, dove si attacca la sfera, all'inizio della corsa.
##   corsa           spostamento in unità (Y in alto) fino all'altro capo; il magnete fa avanti e indietro
##   aspetta_carico  parte solo con la sfera attaccata e poi torna da solo: non si resta mai a piedi
##   acceso_per > 0  si accende e si spegne a tempo, con un ronzio di preavviso

const U := 29.0
const TEX := "res://assets/e_3_cantiere/oggetti/"
const PREAVVISO := 0.7
const TIRA := 15.0 * U  # velocità con cui la sfera sale

var corsa := Vector2.ZERO
var velocita := 4.5
var sosta := 0.8
var aspetta_carico := false
var acceso_per := 0.0
var spento_per := 1.6
var fase := 0.0
var portata := 6.0 * U  # fin dove sente la sfera, verso il basso
var largo := 1.7 * U  # mezza larghezza del campo in basso
var catena := 14.0 * U  # quanto è lunga la catena disegnata: esce sempre dall'alto dello schermo
var binario := INF  # quota (unità) della trave a cui è appeso, se si vede: la catena finisce lì

var acceso := true
var tiene := false
var _t := 0.0
var _k := 0.0  # a che punto della corsa: 0 inizio, 1 fine
var _dir := 1.0
var _attesa := 0.0
var _casa := Vector2.ZERO
var _luce := 0.0
var _pausa_presa := 0.0  # dopo un rilascio non riprende subito
var _presa := false
var _nives: CharacterBody2D
var _pose: Array = []
var _maglia: Texture2D


func _ready() -> void:
	add_to_group("magnete")
	_casa = position
	_t = fase
	_attesa = sosta
	for i in 2:
		_pose.append(load(TEX + "magnete_%d.png" % i))
	_maglia = load(TEX + "catena.png")


func _physics_process(delta: float) -> void:
	_t += delta
	_pausa_presa -= delta
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		if _nives == null:
			return
	if acceso_per > 0.0:
		acceso = fmod(_t, acceso_per + spento_per) < acceso_per
	_muovi(delta)
	_luce = move_toward(_luce, 1.0 if acceso else 0.0, delta * 6.0)
	_prendi(delta)
	visible = absf(_nives.global_position.x - global_position.x) < 16.0 * U
	if visible:
		queue_redraw()


func _muovi(delta: float) -> void:
	if corsa == Vector2.ZERO:
		return
	if aspetta_carico:
		_dir = 1.0 if tiene else -1.0
		if tiene and _attesa > 0.0:
			_attesa -= delta
			return
		if not tiene:
			_attesa = 0.25
	elif _attesa > 0.0:
		_attesa -= delta
		return
	_k = clampf(_k + _dir * velocita / corsa.length() * delta, 0.0, 1.0)
	if not aspetta_carico and (_k == 0.0 or _k == 1.0):
		_dir = -_dir
		_attesa = sosta
	position = _casa + Vector2(corsa.x, -corsa.y) * U * _k


## Quanto manca alla sfera per essere attaccata: il centro della sfera sta 16 pixel sopra i piedi.
func _distanza() -> Vector2:
	return global_position - (_nives.global_position + Vector2(0, -32.0))


func _nel_campo(d: Vector2) -> bool:
	if d.y > 24.0 or -d.y > portata:
		return false
	# un cono: stretto vicino al magnete, più largo in basso
	return absf(d.x) < lerpf(largo * 0.75, largo, clampf(-d.y / portata, 0.0, 1.0))


func _prendi(delta: float) -> void:
	tiene = false
	if not acceso or not _nives.raccolta or _nives.colpo_a_terra or _pausa_presa > 0.0:
		if _presa:
			_presa = false
			_pausa_presa = 0.25
			if not _nives.raccolta:
				# aprendosi si porta via la velocità del magnete e può ancora saltare
				_nives.velocity = Vector2(clampf(_nives.velocity.x, -7.5 * U, 7.5 * U), 0.0)
		return
	var d := _distanza()
	if not _nel_campo(d) or (not _presa and _muro_in_mezzo()):
		_presa = false
		return
	if not _presa:
		_presa = true
		Suoni.suona("magnete", -6.0)
	if _nives.is_on_floor():
		# a terra la sfera tiene solo la velocità lungo il suolo: prima bisogna staccarla
		_nives.move_and_collide(Vector2(0, -_nives.floor_snap_length - 2.0))
	var passo := d.limit_length(TIRA * delta)
	_nives.velocity = passo / delta - Vector2(0, _nives.gravita * delta)
	_nives.balzo_disponibile = true
	if d.length() < 6.0:
		tiene = true


func _muro_in_mezzo() -> bool:
	var q := PhysicsRayQueryParameters2D.create(_nives.global_position + Vector2(0, -20), global_position + Vector2(0, 4), 1, [_nives.get_rid()])
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _draw() -> void:
	var tex: Texture2D = _pose[1 if acceso else 0]
	var w := float(tex.get_width())
	var h := float(tex.get_height())
	var avviso := acceso_per > 0.0 and not acceso and fmod(_t, acceso_per + spento_per) > acceso_per + spento_per - PREAVVISO
	var sx := roundf(sin(_t * 60.0) * 1.2) if avviso else 0.0
	# la catena fino al binario
	var y := -h
	var mh := float(_maglia.get_height())
	var fine := maxf(-h - catena, -binario * U - global_position.y)
	while y > fine:
		draw_texture(_maglia, Vector2(roundf(-_maglia.get_width() * 0.5) + sx, y - mh + 2.0))
		y -= mh - 2.0
	draw_texture(tex, Vector2(roundf(-w * 0.5) + sx, -h))
	if _luce > 0.0 or avviso:
		var forza := _luce if not avviso else 0.35
		# il campo: archi che si stringono verso l'alto, fin dove il magnete sente la sfera
		for i in 5:
			var q := fposmod(i / 5.0 - _t * 0.9, 1.0)
			var r := lerpf(largo * 0.75, largo, q)
			var yy := q * portata + 4.0
			var pts := PackedVector2Array()
			for j in 9:
				var u := j / 8.0 * 2.0 - 1.0
				pts.append(Vector2(u * r, yy - (1.0 - u * u) * 9.0).round())
			draw_polyline(pts, Color(1.0, 0.82, 0.4, 0.55 * forza * (1.0 - q * 0.8)), 2.0)
	if tiene:
		for i in 3:
			var a := randf_range(-20.0, 20.0)
			draw_line(Vector2(a, 0), Vector2(a + randf_range(-5, 5), randf_range(4, 10)), Color(1.0, 0.93, 0.65), 1.0)
