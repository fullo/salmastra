extends Area2D
## Creature della Cresta Bianca (bioma B, livello 3), animate con le strisce di assets/b_3_cresta/mostri
## (rivolte a sinistra). Rispondono come le altre: colpisci(), urto(), gruppi "bersaglio" e
## "creatura", contatto con Nives tramite tocca_nemico().
##   Slittone: scarabeo-slitta. In piano cammina piano; su un pendio ritira le zampe e scivola
##     giù a testa bassa, veloce: mentre scivola il guscio para i colpi (si salta, o si aspetta
##     che si fermi in fondo). Raccolta a sfera Nives lo travolge comunque.
##   Mantice: rospo delle cornici. Gonfia il sacco (si vede e si sente) e soffia un cono di vento
##     gelato che spinge Nives via, giù dalle lastre scivolose e dalle cornici. Non ferisce col soffio.
##   Pendente: ghiacciolo vivo appeso sotto le volte. Quando Nives ci passa sotto si sveglia, trema
##     e cade di punta; a terra si spezza (ferisce chi è vicino) e quel che resta striscia verso di lei.

const U := 29.0
static var _manifesto := {}
static var _cache := {}

@export var specie := "slittone"
var vita_max := 4
var vita := 4
var attivo := true
var ricompare := false
var premio := ""
var danno_contatto := 14.0
var raggio_azione := 15.0  # in unità
var verso_soffio := -1.0  # Mantice: verso cui soffia (le immagini guardano a sinistra)

var _sprite: AnimatedSprite2D
var _forma: CollisionShape2D
var _origine := Vector2.ZERO
var _t := 0.0
var _dir := -1.0
var _stato := ""
var _attesa := 0.0
var _vy := 0.0
var _nives: Node2D
var _soffio: AnimatedSprite2D
var soffiando := false  # Mantice: il cono di vento è attivo

const VITA := {"slittone": 4, "mantice": 3, "pendente": 2}
const PUNTI := {"slittone": 300, "mantice": 350, "pendente": 200}
const DANNO := {"slittone": 16.0, "mantice": 12.0, "pendente": 18.0}
const PESI_SLITTONE := [0.8, 1.6, 1.0, 0.9, 1.0, 0.7]
const PESI_PENDENTE := [1.0, 1.3, 1.3, 0.8, 0.8, 0.8]
const RIPOSO := {"slittone": "camminata", "mantice": "attesa", "pendente": "appeso"}
const SOFFIO_LUNGO := 6.5  # unità
const SOFFIO_FORZA := 24.0 * U  # vento sul corpo di Nives (pixel/s², come la bufera)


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
	_sprite.sprite_frames = _fotogrammi(specie)
	add_child(_sprite)
	match d["pivot"]:
		"bottom-center": _sprite.position.y = -float(d["frame_h"]) * 0.5
		"top-center": _sprite.position.y = float(d["frame_h"]) * 0.5
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	match specie:
		"slittone": r.size = Vector2(40, 18)
		"mantice": r.size = Vector2(34, 28)
		"pendente": r.size = Vector2(14, 36)
	_forma.shape = r
	_forma.position.y = r.size.y * 0.5 + 2.0 if specie == "pendente" else -r.size.y * 0.5
	add_child(_forma)
	Sagoma.segui(self)
	_origine = position
	_t = randf() * 6.0
	_attesa = randf_range(0.5, 1.5)
	if specie == "mantice":
		_soffio = AnimatedSprite2D.new()
		_soffio.speed_scale = Partita.ritmo
		_soffio.sprite_frames = _fotogrammi("soffio")
		_soffio.visible = false
		_soffio.position = Vector2(-SOFFIO_LUNGO * U * 0.5 - 6.0, -18.0)
		_soffio.scale = Vector2(SOFFIO_LUNGO * U / float(_carica()["soffio"]["frame_w"]), 1.0)
		_soffio.z_index = 2
		add_child(_soffio)
		_dir = verso_soffio
	_anima(RIPOSO[specie])


static func _carica() -> Dictionary:
	if _manifesto.is_empty():
		_manifesto = JSON.parse_string(FileAccess.get_file_as_string("res://assets/b_3_cresta/mostri/animazioni.json"))
	return _manifesto


static func _fotogrammi(nome: String) -> SpriteFrames:
	if _cache.has(nome):
		return _cache[nome]
	var d: Dictionary = _carica()[nome]
	var sf := SpriteFrames.new()
	for anim in d["animations"]:
		var a: Dictionary = d["animations"][anim]
		var tex: Texture2D = load("res://assets/b_3_cresta/mostri/" + a["file"])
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


func _anima(nome: String) -> void:
	_stato = nome
	_sprite.play(nome)


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_t += delta
	if not attivo:
		return
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		if _nives == null:
			return
	_attesa -= delta
	var lontano := absf(_nives.global_position.x - global_position.x) > raggio_azione * U or absf(_nives.global_position.y - global_position.y) > 11.0 * U
	if lontano and _stato != "caduta" and _stato != "scivolata":
		soffiando = false
		if _soffio:
			_soffio.visible = false
		return
	match specie:
		"slittone": _slittone(delta)
		"mantice": _mantice(delta)
		"pendente": _pendente(delta)
	_sprite.flip_h = _dir > 0.0
	for b in get_overlapping_bodies():
		if Sagoma.tocca(self, b):
			_su_corpo(b)


# --- Terreno sotto i piedi ---------------------------------------------------------

## Il suolo sotto (o davanti): [punto, normale] oppure [] se c'è il vuoto.
func _suolo(dx: float, sopra := 14.0, sotto := 40.0) -> Array:
	var spazio := get_world_2d().direct_space_state
	var da := global_position + Vector2(dx, -sopra)
	var q := PhysicsRayQueryParameters2D.create(da, da + Vector2(0, sopra + sotto), 1)
	var r := spazio.intersect_ray(q)
	if r.is_empty():
		return []
	return [r["position"], r["normal"]]


# --- Slittone ----------------------------------------------------------------------

func _slittone(delta: float) -> void:
	if _stato == "colpito":
		if not _sprite.is_playing():
			_anima("camminata")
		return
	var s := _suolo(0.0)
	if s.is_empty():
		# nel vuoto: cade
		_vy = minf(_vy + 34.0 * U * delta, 24.0 * U)
		position.y += _vy * delta
		if position.y > _origine.y + 40.0 * U:
			queue_free()
		return
	_vy = 0.0
	var n: Vector2 = s[1]
	global_position.y = s[0].y
	var pendio := absf(n.x) > 0.12
	if pendio:
		# scivola giù dal pendio a testa bassa
		if _stato != "scivolata":
			_anima("scivolata")
			Suoni.suona("sabbia", -10.0, 1.4)
		_dir = signf(n.x)
		var v := 9.0 * U
		var avanti := _suolo(_dir * 20.0)
		if avanti.is_empty() and not _muro(_dir):
			# in fondo al pendio c'è un salto: si ferma sul bordo
			_anima("camminata")
			_dir = -_dir
			return
		if _muro(_dir):
			_anima("camminata")
			_dir = -_dir
			return
		position.x += _dir * v * delta
		var dopo := _suolo(0.0)
		if not dopo.is_empty():
			global_position.y = dopo[0].y
		return
	if _stato != "camminata":
		_anima("camminata")
	if _attesa <= 0.0:
		_attesa = 1.4
		var verso_nives := signf(_nives.global_position.x - global_position.x)
		if absf(global_position.x - _origine.x) < 7.0 * U or verso_nives == signf(_origine.x - global_position.x):
			_dir = verso_nives if verso_nives != 0.0 else _dir
	var davanti := _suolo(_dir * 18.0)
	if davanti.is_empty() or _muro(_dir) or davanti[0].y < global_position.y - 10.0:
		_dir = -_dir
		return
	# la camminata della tavola muove le zampe quasi sul posto: passo lento, e il corpo
	# avanza soprattutto nel fotogramma con meno zampe a terra (così i piedi non strisciano)
	position.x += _dir * 0.8 * U * PESI_SLITTONE[_sprite.frame % 6] * delta


func _muro(dir: float) -> bool:
	var spazio := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -10), global_position + Vector2(dir * 24.0, -10), 1)
	return not spazio.intersect_ray(q).is_empty()


func scivola() -> bool:
	return specie == "slittone" and _stato == "scivolata"


# --- Mantice ----------------------------------------------------------------------

func _mantice(_delta: float) -> void:
	_dir = verso_soffio
	match _stato:
		"attesa":
			soffiando = false
			if _attesa <= 0.0:
				_anima("gonfia")
				Suoni.suona("carica", -10.0, 0.7)
				_attesa = 1.0
		"gonfia":
			if _attesa <= 0.0:
				_anima("soffia")
				Suoni.suona("soffione", -4.0, 0.8)
				_attesa = 1.6
				soffiando = true
				_soffio.visible = true
				_soffio.play("soffio")
		"soffia":
			if _attesa <= 0.0:
				soffiando = false
				_soffio.visible = false
				_anima("attesa")
				_attesa = 1.6
		"colpito":
			if not _sprite.is_playing():
				_anima("attesa")
				_attesa = 0.8
	if _soffio:
		_soffio.position.x = verso_soffio * (SOFFIO_LUNGO * U * 0.5 + 6.0)
		_soffio.flip_h = verso_soffio > 0.0


## Vento del soffio su un punto del mondo (pixel/s²), 0 fuori dal cono.
func vento_su(p: Vector2) -> float:
	if not attivo or not soffiando:
		return 0.0
	var d := p - global_position
	var lungo := d.x * verso_soffio
	if lungo < 0.0 or lungo > SOFFIO_LUNGO * U:
		return 0.0
	if d.y > 0.6 * U or d.y < -(1.6 + lungo / U * 0.25) * U:
		return 0.0
	return verso_soffio * SOFFIO_FORZA


# --- Pendente ----------------------------------------------------------------------

func _pendente(delta: float) -> void:
	var d := _nives.global_position - global_position
	match _stato:
		"appeso":
			if absf(d.x) < 1.6 * U and d.y > 0.0 and d.y < 9.0 * U:
				_anima("sveglia")
				Suoni.suona("tintinnio", -6.0, 0.8)
				_attesa = 0.4
		"sveglia":
			_sprite.offset.x = sin(_t * 70.0) * 1.0
			if _attesa <= 0.0:
				_sprite.offset.x = 0.0
				_anima("caduta")
				_vy = 2.0 * U
		"caduta":
			_vy = minf(_vy + 40.0 * U * delta, 26.0 * U)
			var passo := _vy * delta
			var spazio := get_world_2d().direct_space_state
			var punta := global_position + Vector2(0, 40)
			var q := PhysicsRayQueryParameters2D.create(punta, punta + Vector2(0, passo + 2.0), 1)
			var r := spazio.intersect_ray(q)
			if r.is_empty():
				position.y += passo
				if position.y > _origine.y + 30.0 * U:
					queue_free()
				return
			# a terra: si spezza
			global_position.y = r["position"].y
			Suoni.suona("sgretola", -6.0, 1.5)
			Effetti.scintille(get_parent(), global_position + Vector2(0, -4), Color(0.9, 0.95, 1.0))
			if _nives.global_position.distance_to(global_position) < 1.3 * U and not _nives.raccolta:
				_nives.ferisci(danno_contatto, global_position)
			vita = mini(vita, 1)
			_forma.position.y = -6.0
			(_forma.shape as RectangleShape2D).size = Vector2(26, 12)
			_sprite.position.y = -float(_carica()["pendente"]["frame_h"]) * 0.5
			_anima("cammina")
		"cammina":
			# i piedi seguono la neve, anche in pendenza; se il suolo manca, cade
			var sotto := _suolo(0.0)
			if sotto.is_empty():
				_vy = minf(_vy + 34.0 * U * delta, 24.0 * U)
				position.y += _vy * delta
				if position.y > _origine.y + 40.0 * U:
					queue_free()
				return
			_vy = 0.0
			global_position.y = sotto[0].y
			if _attesa <= 0.0:
				_attesa = 0.8
				_dir = signf(d.x) if d.x != 0.0 else _dir
			var avanti := _suolo(_dir * 14.0)
			if avanti.is_empty() or _muro(_dir):
				_dir = -_dir
				return
			position.x += _dir * 0.6 * U * PESI_PENDENTE[_sprite.frame % 6] * delta
			var dopo := _suolo(0.0)
			if not dopo.is_empty():
				global_position.y = dopo[0].y
		"colpito":
			if not _sprite.is_playing():
				_anima("cammina")


# --- Contatti e danni --------------------------------------------------------------------

func _su_corpo(corpo: Node) -> void:
	if not attivo or not corpo.has_method("tocca_nemico"):
		return
	if specie == "pendente" and (_stato == "appeso" or _stato == "sveglia"):
		return  # appeso in alto non si tocca
	corpo.tocca_nemico(self)


func guscio_chiuso() -> bool:
	return attivo and scivola()


func colpisci(danno: int) -> void:
	if not attivo:
		return
	if scivola() and not DatiArmi.trapassa:
		# il guscio para i colpi mentre scivola (la sfera di Nives lo travolge lo stesso: vedi tocca_nemico)
		if danno < 10:
			Suoni.suona("parata", -10.0, 1.4)
			return
	vita -= danno
	Suoni.suona("colpo_boss", -12.0, 1.6)
	_lampeggia()
	if vita <= 0:
		_abbatti()
		return
	if specie == "slittone" and not scivola():
		_anima("colpito")
	elif specie == "mantice" and _stato == "attesa":
		_anima("colpito")


func urto(danno: int) -> void:
	colpisci(maxi(danno, 10) if specie == "slittone" else danno)


func _lampeggia() -> void:
	_sprite.modulate = Color(2.2, 2.0, 2.0)
	var tw := create_tween()
	tw.tween_property(_sprite, "modulate", Color.WHITE, 0.12)


func _abbatti() -> void:
	attivo = false
	soffiando = false
	if _soffio:
		_soffio.visible = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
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
	_sprite.modulate = Color.WHITE
	_anima("distruzione")
	await _sprite.animation_finished
	visible = false
	if not ricompare:
		queue_free()
		return
	await get_tree().create_timer(3.0).timeout
	vita = vita_max
	position = _origine
	attivo = true
	visible = true
	monitoring = true
	monitorable = true
	_anima(RIPOSO[specie])
