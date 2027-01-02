extends Area2D
## Creature del Geode (bioma C, livello 3), con le strisce di assets/c_3_geode/mostri (rivolte a sinistra).
## Rispondono come le altre: colpisci(), urto(), gruppi "bersaglio" e "creatura", tocca_nemico().
##   Lepisma: corre su suolo, pareti e volte. Vista Nives si ferma e inarca il dorso a specchio: finché
##     è inarcata rimanda i colpi. Mentre corre è vulnerabile; colpita sotto una volta cade sul dorso e
##     resta rovesciata (danno doppio). Un colpo a terra o una mina la rovesciano sempre.
##     Dalla volta si lascia cadere su chi le passa sotto, dopo un breve tremito.
##   Campana: appesa alla volta. Vede Nives, oscilla, poi suona: manda un'onda ad anello verso di lei e
##     fa risuonare i cristalli vicini. Anche distrutta suona un'ultima volta.

const U := 29.0
const Onda := preload("res://scripts/c3_onda.gd")
static var _manifesto := {}
static var _cache := {}

const VITA := {"lepisma": 5, "campana": 7}
const PUNTI := {"lepisma": 300, "campana": 400}
const DANNO := {"lepisma": 13.0, "campana": 10.0}
const RIPOSO := {"lepisma": "corsa", "campana": "attesa"}
const NORMALI := {"suolo": Vector2.UP, "volta": Vector2.DOWN, "parete_sx": Vector2.RIGHT, "parete_dx": Vector2.LEFT}
const PASSO := 3.2 * U
const ARCO := 0.4   # secondi per inarcarsi
const SPECCHIO := 1.3  # secondi col dorso a specchio
const RAGGIO_SUONO := 8.0 * U  # entro cui la Campana fa risuonare i cristalli

@export var specie := "lepisma"
var superficie := "suolo"  # Lepisma: suolo, volta, parete_sx (parete a sinistra), parete_dx
var vita_max := 4
var vita := 4
var attivo := true
var ricompare := false
var torna_dopo := 3.0
var premio := ""
var danno_contatto := 13.0
var raggio_azione := 14.0  # unità

var _sprite: AnimatedSprite2D
var _forma: CollisionShape2D
var _origine := Vector2.ZERO
var _superficie0 := ""
var _n := Vector2.UP  # normale della superficie su cui sta
var _dir := -1.0  # verso, lungo la superficie (nel disegno: -1 a sinistra)
var _stato := ""
var _tempo := 0.0
var _attesa := 0.0
var _vy := 0.0
var _rimando := 0.0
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
	_sprite.position.y = float(d["frame_h"]) * (0.5 if d["pivot"] == "top-center" else -0.5)
	add_child(_sprite)
	Passo.lega(_sprite, specie)
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(46, 20) if specie == "lepisma" else Vector2(36, 48)
	_forma.shape = r
	_forma.position.y = -12.0 if specie == "lepisma" else 34.0
	if specie == "campana":
		_sprite.position.x = 18.0  # nella tavola la campana sta a sinistra del centro: qui torna sotto il suo appiglio
	add_child(_forma)
	Sagoma.segui(self)
	_origine = position
	_superficie0 = superficie
	_attesa = randf_range(0.3, 1.0)
	if specie == "lepisma":
		_gira_su(NORMALI[superficie])
	_anima(RIPOSO[specie])


static func _carica() -> Dictionary:
	if _manifesto.is_empty():
		_manifesto = JSON.parse_string(FileAccess.get_file_as_string("res://assets/c_3_geode/mostri/animazioni.json"))
	return _manifesto


static func fotogrammi(nome: String) -> SpriteFrames:
	if _cache.has(nome):
		return _cache[nome]
	var d: Dictionary = _carica()[nome]
	var sf := SpriteFrames.new()
	for anim in d["animations"]:
		var a: Dictionary = d["animations"][anim]
		var tex: Texture2D = load("res://assets/c_3_geode/mostri/" + a["file"])
		sf.add_animation(anim)
		sf.set_animation_speed(anim, a["fps"])
		sf.set_animation_loop(anim, a["loop"])
		for i in int(a["frames"]):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * d["frame_w"], 0, d["frame_w"], d["frame_h"])
			sf.add_frame(anim, at)
	_cache[nome] = sf
	return sf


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
	_tempo += delta
	_attesa -= delta
	_rimando -= delta
	var d := _nives.global_position + Vector2(0, -U) - global_position
	if absf(d.x) > raggio_azione * U or absf(d.y) > 13.0 * U:
		if _stato != "cade":
			return
	if specie == "lepisma":
		_lepisma(delta, d)
	else:
		_campana(d)
	for b in get_overlapping_bodies():
		if Sagoma.tocca(self, b):
			_su_corpo(b)


# --- Lepisma ----------------------------------------------------------------------------

func _gira_su(n: Vector2) -> void:
	_n = n
	rotation = n.angle() + PI * 0.5


func _raggio(da: Vector2, a: Vector2) -> Dictionary:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(da, a, 1))


func _lepisma(delta: float, d: Vector2) -> void:
	_sprite.offset.x = 0.0
	match _stato:
		"corsa":
			_corri(delta)
			var sotto_volta := _n.y > 0.7
			if sotto_volta and absf(d.x) < 1.3 * U and d.y > 0.0 and d.y < 9.0 * U and _raggio(global_position + _n * 6.0, _nives.global_position + Vector2(0, -U)).is_empty():
				_stato = "trema"
				_tempo = 0.0
				_sprite.pause()
				Suoni.suona("zampe", -8.0, 1.5)
			elif _attesa <= 0.0 and d.length() < 8.0 * U:
				var lato := signf(d.dot(Vector2.RIGHT.rotated(rotation)))
				if lato != 0.0:
					_dir = lato
				_anima("arco")
				Suoni.suona("tintinnio", -14.0, 1.3)
		"arco", "riflesso":
			if _stato == "riflesso" and not _sprite.is_playing():
				var passato := _tempo
				_anima("arco")
				_sprite.frame = 3
				_tempo = passato
			if _tempo > ARCO + SPECCHIO:
				_attesa = 2.0
				_anima("corsa")
		"trema":
			_sprite.offset.x = sin(_tempo * 70.0) * 1.5
			if _tempo > 0.4:
				_cadi("corsa")
		"cade":
			_vy = minf(_vy + 34.0 * U * delta, 20.0 * U)
			var r := _raggio(global_position + Vector2(0, -8), global_position + Vector2(0, _vy * delta + 2.0))
			if r.is_empty():
				global_position.y += _vy * delta
				if global_position.y > get_parent().to_global(_origine).y + 40.0 * U:
					queue_free()
				return
			global_position = r["position"]
			_gira_su(r["normal"])
			Suoni.suona("tintinnio", -10.0, 0.9)
			_attesa = 1.2
			_anima(_dopo_caduta)
		"rovesciata":
			if _tempo > 2.6:
				_attesa = 0.8
				_anima("corsa")
		"colpito":
			if not _sprite.is_playing():
				_anima("corsa")
	_sprite.flip_h = _dir > 0.0


var _dopo_caduta := "corsa"

func _cadi(poi: String) -> void:
	_dopo_caduta = poi
	_vy = 0.0
	global_position += _n * 14.0
	_gira_su(Vector2.UP)
	_sprite.play("rovesciata" if poi == "rovesciata" else "corsa")
	_stato = "cade"
	_tempo = 0.0


func _corri(delta: float) -> void:
	var lungo := Vector2.RIGHT.rotated(rotation) * _dir
	var avanti := global_position + lungo * 24.0
	# davanti: niente più superficie, o una parete
	if _raggio(avanti + _n * 10.0, avanti - _n * 16.0).is_empty() or not _raggio(global_position + _n * 10.0, avanti + _n * 10.0).is_empty():
		_dir = -_dir
		return
	global_position += lungo * PASSO * delta
	var r := _raggio(global_position + _n * 12.0, global_position - _n * 14.0)
	if not r.is_empty():
		global_position = r["position"]
		if absf(r["normal"].angle_to(_n)) > 0.02 and r["normal"].dot(_n) > 0.6:
			_gira_su(r["normal"])


## Il dorso è a specchio: i colpi tornano indietro.
func riflette() -> bool:
	return specie == "lepisma" and _stato in ["arco", "riflesso"] and _tempo > ARCO * 0.5


func _rimanda() -> void:
	if _rimando > 0.0:
		return
	_rimando = 0.45
	var passato := _tempo
	_anima("riflesso")
	_tempo = passato
	Suoni.suona("prisma", -6.0, 1.4)
	var p: Area2D = load("res://scripts/proiettile_nemico.gd").new()
	var da := global_position + _n * 24.0
	p.velocita = (_nives.global_position + Vector2(0, -U) - da).normalized() * 9.0 * U
	p.danno = 10.0
	get_parent().add_child(p)
	p.global_position = da


# --- Campana ----------------------------------------------------------------------------

func _campana(d: Vector2) -> void:
	match _stato:
		"attesa":
			if _attesa <= 0.0 and d.length() < 12.0 * U:
				_anima("sveglia")
				Suoni.suona("cancello", -18.0, 1.6)
		"sveglia":
			if not _sprite.is_playing():
				_anima("suona")
				_suona()
				_lancia_onda(d)
		"suona":
			if _tempo > 0.9:
				_attesa = 1.5
				_anima("attesa")
		"colpito":
			if not _sprite.is_playing():
				_attesa = maxf(_attesa, 0.5)
				_anima("attesa")


## Il rintocco: i cristalli vicini risuonano.
func _suona() -> void:
	Suoni.suona("fanale", -2.0, 0.8)
	var qui := global_position + Vector2(0, U)
	Rumori.fai(qui)
	for r in get_tree().get_nodes_in_group("risonante"):
		if r.global_position.distance_to(qui) < RAGGIO_SUONO:
			r.risuona(5.0)


func _lancia_onda(d: Vector2) -> void:
	var o := Onda.new()
	o.velocita = (d - Vector2(0, 40)).normalized() * 6.5 * U
	get_parent().add_child(o)
	o.global_position = global_position + Vector2(0, 40)


# --- Contatti e danni ---------------------------------------------------------------------

func _su_corpo(corpo: Node) -> void:
	if not attivo or not corpo.has_method("tocca_nemico"):
		return
	if _stato == "rovesciata" and not corpo.raccolta:
		return  # sul dorso non fa male
	corpo.tocca_nemico(self)


func guscio_chiuso() -> bool:
	return attivo and riflette()


func colpisci(danno: int) -> void:
	if not attivo:
		return
	if riflette() and danno < 10 and not DatiArmi.trapassa:  # la sfera di Nives (danno 10) travolge anche lo specchio
		_rimanda()
		return
	vita -= danno * (2 if _stato == "rovesciata" else 1)
	Suoni.suona("colpo_boss", -12.0, 1.7)
	_sprite.modulate = Color(2.0, 1.9, 2.2)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)
	if vita <= 0:
		_abbatti()
	elif specie == "lepisma" and _n.y > 0.7 and _stato != "cade":
		_cadi("rovesciata")
	elif specie == "campana" and _stato == "attesa":
		_anima("colpito")


func urto(danno: int) -> void:
	if not attivo:
		return
	if specie == "lepisma" and _stato != "cade":
		vita -= 1
		if vita <= 0:
			_abbatti()
		elif _n.y > -0.7:
			_cadi("rovesciata")
		else:
			_anima("rovesciata")
		return
	colpisci(danno)


func _abbatti() -> void:
	attivo = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if specie == "campana":
		_suona()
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
	if specie == "lepisma":
		_gira_su(NORMALI[_superficie0])
	attivo = true
	visible = true
	monitoring = true
	monitorable = true
	_attesa = 0.6
	_anima(RIPOSO[specie])
