extends Area2D
## Creature della Cattedrale del Vento (bioma D, livello 3), strisce in assets/d_3_cattedrale/mostri (rivolte a sinistra).
## Rispondono come le altre: colpisci(), urto(), gruppi "bersaglio" e "creatura", tocca_nemico().
##   Libellula: sta sospesa; vista Nives sale (più in fretta dentro una corrente), si ferma un attimo,
##     poi scende in picchiata dritta sul punto in cui Nives si trovava e risale. In picchiata non sterza.
##   Rotolacampo: rotola col vento verso Nives. Vicino si ferma, drizza le spine (preavviso) e scoppia
##     in schegge. Abbattuto prima, si sbriciola senza far danno.
## La posizione della Libellula è il centro del corpo, quella del Rotolacampo il punto d'appoggio.

const U := 29.0
static var _manifesto := {}
static var _cache := {}

const VITA := {"libellula": 4, "rotolacampo": 3}
const PUNTI := {"libellula": 350, "rotolacampo": 250}
const DANNO := {"libellula": 12.0, "rotolacampo": 10.0}
const RIPOSO := {"libellula": "ferma", "rotolacampo": "rotola"}
const QUOTA := 5.0 * U  # quanto sopra Nives sale la Libellula prima della picchiata
const GONFIA := 0.75  # secondi di preavviso prima dello scoppio

@export var specie := "libellula"
var vita_max := 4
var vita := 4
var attivo := true
var ricompare := false
var torna_dopo := 3.0
var premio := ""
var danno_contatto := 12.0
var raggio_azione := 14.0  # unità
var verso := 0.0  # Rotolacampo: verso del vento (0 = verso Nives)

var _sprite: AnimatedSprite2D
var _origine := Vector2.ZERO
var _stato := ""
var _tempo := 0.0
var _attesa := 0.0
var _vel := Vector2.ZERO
var _dir := -1.0
var _t := randf() * 6.0
var _nives: Node2D


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("creatura")
	LuceMostri.accendi(self, specie)
	collision_layer = 4
	collision_mask = 2
	vita_max = Partita.vita_mostro(VITA[specie])
	vita = vita_max
	danno_contatto = DANNO[specie]
	var d: Dictionary = _carica()[specie]
	_sprite = AnimatedSprite2D.new()
	_sprite.speed_scale = Partita.ritmo
	_sprite.sprite_frames = fotogrammi(specie)
	if d["pivot"] == "bottom-center":
		_sprite.position.y = float(d["frame_h"]) * -0.5 + 2.0
	add_child(_sprite)
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(46, 22) if specie == "libellula" else Vector2(34, 32)
	f.shape = r
	f.position.y = 0.0 if specie == "libellula" else -17.0
	add_child(f)
	Sagoma.segui(self)
	_origine = position
	_attesa = randf_range(0.3, 0.9)
	_dir = verso if verso != 0.0 else -1.0
	_anima(RIPOSO[specie])


static func _carica() -> Dictionary:
	if _manifesto.is_empty():
		_manifesto = JSON.parse_string(FileAccess.get_file_as_string("res://assets/d_3_cattedrale/mostri/animazioni.json"))
	return _manifesto


static func fotogrammi(nome: String) -> SpriteFrames:
	if _cache.has(nome):
		return _cache[nome]
	var d: Dictionary = _carica()[nome]
	var sf := SpriteFrames.new()
	for anim in d["animations"]:
		var a: Dictionary = d["animations"][anim]
		var tex: Texture2D = load("res://assets/d_3_cattedrale/mostri/" + a["file"])
		sf.add_animation(anim)
		sf.set_animation_speed(anim, a["fps"])
		sf.set_animation_loop(anim, a["loop"])
		for i in int(a["frames"]):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * d["frame_w"], 0, d["frame_w"], d["frame_h"])
			sf.add_frame(anim, at)
	_cache[nome] = sf
	return Cicli.chiudi(sf)


func stato() -> String:
	return _stato


func _anima(nome: String) -> void:
	_stato = nome
	_tempo = 0.0
	_sprite.play(nome)


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	if not attivo:
		return
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		if _nives == null:
			return
	_t += delta
	_tempo += delta
	_attesa -= delta
	var d := _nives.global_position + Vector2(0, -U) - global_position
	if absf(d.x) > raggio_azione * U or absf(d.y) > 13.0 * U:
		return
	if specie == "libellula":
		_libellula(delta, d)
	else:
		_rotolacampo(delta, d)
	for b in get_overlapping_bodies():
		if Sagoma.tocca(self, b):
			_su_corpo(b)


func _raggio(da: Vector2, a: Vector2) -> Dictionary:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(da, a, 1))


# --- Libellula --------------------------------------------------------------------------

func _in_corrente() -> bool:
	return get_tree().get_nodes_in_group("corrente").any(func(c): return c.viva and c.contiene(global_position))


func _libellula(delta: float, d: Vector2) -> void:
	_sprite.position = Vector2.ZERO
	match _stato:
		"ferma":
			_dir = signf(d.x) if d.x != 0.0 else _dir
			_sprite.position.y = sin(_t * 3.0) * 3.0
			position = position.move_toward(_origine, 3.0 * U * delta)
			if _attesa <= 0.0 and d.length() < 11.0 * U:
				_anima("sale")
				Suoni.suona("falene", -10.0, 1.4)
		"sale":
			_dir = signf(d.x) if d.x != 0.0 else _dir
			var meta := maxf(_nives.global_position.y - QUOTA, _origine.y - 4.0 * U)
			var v := (9.0 if _in_corrente() else 5.0) * U
			var su := global_position.y - meta
			if su > 2.0 and _tempo < 1.2 and _raggio(global_position, global_position + Vector2(0, -20)).is_empty():
				global_position.y -= minf(v * delta, su)
			elif _tempo > 0.5:
				# un attimo ferma, col muso già puntato
				_anima("picchiata")
				_sprite.pause()
				_vel = Vector2.ZERO
		"picchiata":
			if _tempo < 0.35:
				_sprite.position.x = sin(_tempo * 70.0) * 1.5
				return
			if _vel == Vector2.ZERO:
				_vel = d.normalized() * 11.5 * U
				_sprite.play("picchiata")
				Suoni.suona("manta_tuffo", -12.0, 1.8)
			var avanti := global_position + _vel * delta
			if _tempo > 1.25 or not _raggio(global_position, avanti + _vel.normalized() * 14.0).is_empty():
				_attesa = 1.6
				_anima("ferma")
				return
			global_position = avanti
		"colpito":
			if not _sprite.is_playing():
				_anima("ferma")
	_sprite.flip_h = _dir > 0.0


# --- Rotolacampo ------------------------------------------------------------------------

func _rotolacampo(delta: float, d: Vector2) -> void:
	match _stato:
		"rotola", "rimbalza":
			if verso == 0.0 and absf(d.x) > 3.0 * U:
				_dir = signf(d.x)
			_vel.x = move_toward(_vel.x, _dir * 5.0 * U, 14.0 * U * delta)
			_cadi(delta)
			var centro := global_position + Vector2(0, -16)
			if not _raggio(centro, centro + Vector2(signf(_vel.x) * 20.0, 0)).is_empty():
				_dir = -_dir
				_vel.x = -_vel.x * 0.6
			if _stato == "rimbalza" and not _sprite.is_playing():
				_anima("rotola")
			if d.length() < 2.9 * U and _vel.y == 0.0:
				_anima("gonfia")
				Suoni.suona("tintinnio", -8.0, 0.7)
		"gonfia":
			_vel.x = 0.0
			_cadi(delta)
			_sprite.position.x = sin(_tempo * 60.0) * 1.5
			if _tempo > GONFIA:
				_scoppia()
		"colpito":
			_vel.x = 0.0
			_cadi(delta)
			if not _sprite.is_playing():
				_anima("rotola")
	_sprite.flip_h = _vel.x > 0.0
	if position.y > _origine.y + 40.0 * U:
		queue_free()


func _cadi(delta: float) -> void:
	_vel.y += 30.0 * U * delta
	var passo := _vel * delta
	global_position.x += passo.x
	var r := _raggio(global_position + Vector2(0, -20), global_position + Vector2(0, maxf(passo.y, 0.0) + 6.0))
	if _vel.y >= 0.0 and not r.is_empty():
		global_position.y = r["position"].y
		if _vel.y > 7.0 * U and _stato == "rotola":  # ricade: rimbalza una volta
			_vel.y = -_vel.y * 0.45
			_anima("rimbalza")
		else:
			_vel.y = 0.0
	else:
		global_position.y += passo.y


func _scoppia() -> void:
	for i in 6:
		var s := Scheggia.new()
		var ang := lerpf(-0.12, -0.88, i / 5.0) * PI
		s.velocita = Vector2.from_angle(ang) * 8.5 * U
		s.gravita = 14.0 * U
		s.aspetto = "sasso"
		s.durata = 1.6
		s.danno = 10.0
		s.quale = i % 3
		get_parent().add_child(s)
		s.global_position = global_position + Vector2(0, -18)
	Suoni.suona("geode", -8.0, 1.5)
	_abbatti(false)


# --- Contatti e danni ---------------------------------------------------------------------

func _su_corpo(corpo: Node) -> void:
	if attivo and corpo.has_method("tocca_nemico"):
		corpo.tocca_nemico(self)


func colpisci(danno: int) -> void:
	if not attivo:
		return
	vita -= danno
	Suoni.suona("colpo_boss", -12.0, 1.7)
	if vita <= 0:
		_abbatti(true)
	elif _stato == "ferma" or _stato == "rotola":
		_anima("colpito")
	else:
		_sprite.modulate = Color(2.0, 1.9, 1.8)
		create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)


func urto(danno: int) -> void:
	colpisci(danno)


func _abbatti(con_punti: bool) -> void:
	attivo = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	_sprite.position.x = 0.0
	if con_punti:
		if _nives:
			_nives.bersagli_abbattuti += 1
		Partita.punti(Partita.vale(PUNTI[specie]))
		Effetti.testo(get_parent(), global_position + Vector2(0, -20), str(Partita.vale(PUNTI[specie])))
		Suoni.suona("abbattuto")
		if premio != "":
			var p: Node2D = load("res://scripts/premio.gd").new()
			p.tipo = premio
			p.position = position + Vector2(0, -16)
			get_parent().add_child.call_deferred(p)
			p.lancia.call_deferred()
			premio = ""
	_anima("distruzione")
	await _sprite.animation_finished
	visible = false
	if not ricompare:
		queue_free()
		return
	await get_tree().create_timer(torna_dopo).timeout
	vita = vita_max
	position = _origine
	_vel = Vector2.ZERO
	attivo = true
	visible = true
	monitoring = true
	monitorable = true
	_attesa = 0.6
	_anima(RIPOSO[specie])


## Scheggia del Rotolacampo: un proiettile nemico col disegno della sua tavola.
class Scheggia extends "res://scripts/proiettile_nemico.gd":
	var quale := 0

	func _ready() -> void:
		super._ready()
		_sprite.visible = false
		var s := Sprite2D.new()
		s.texture = load("res://assets/d_3_cattedrale/mostri/rotolacampo/scheggia_%d.png" % quale)
		s.scale = Vector2(1.4, 1.4)
		add_child(s)

	func _process(delta: float) -> void:
		delta = Partita.passo(delta)
		rotation += delta * 14.0
