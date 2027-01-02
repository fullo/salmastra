extends Area2D
## Creature della flotta nella tempesta (livello 3), animate con le strisce di assets/a_3_tempesta/mostri
## (rivolte a sinistra). Rispondono come quelle del livello 1: colpisci(), urto(), gruppi
## "bersaglio" e "creatura", contatto con Nives tramite tocca_nemico().
##   Velaio: granchio di sale con un brandello di vela. Con la calma cammina; con la bufera apre
##     la vela e corre nel verso del vento, più veloce e più pericoloso.
##   Razza di sabbia: plana ondeggiando attorno al suo posto; quando Nives è vicina scende in
##     picchiata, poi torna alla sua quota. Con la bufera si lascia portare dal vento e attacca più spesso.
##   Medusa di polvere: va alla deriva col vento salendo e scendendo piano; toccata o colpita
##     scoppia e ferisce chi è vicino, creature comprese.

const U := 29.0
static var _manifesto := {}
static var _cache := {}

@export var specie := "velaio"
var vita_max := 4
var vita := 4
var attivo := true
var ricompare := false
var premio := ""
var danno_contatto := 14.0
var raggio_azione := 14.0  # in unità
var boss: Node = null  # meduse lasciate dalla Manta
var vel := Vector2.ZERO  # meduse che cadono dalla Manta
var deriva_max := 10.0  # in unità: quanto la medusa si allontana dal suo posto

var _sprite: AnimatedSprite2D
var _forma: CollisionShape2D
var _origine := Vector2.ZERO
var _quota := 0.0  # altezza di partenza della razza
var _t := 0.0
var _dir := -1.0
var _stato := ""
var _attesa := 0.0
var _ricarica := 0.0
var _nives: Node2D
var _bufera: Node
var _vel_picchiata := Vector2.ZERO

const VITA := {"velaio": 4, "razza": 2, "medusa": 1}
const PUNTI := {"velaio": 250, "razza": 200, "medusa": 150}
const DANNO := {"velaio": 14.0, "razza": 10.0, "medusa": 16.0}
const RIPOSO := {"velaio": "camminata", "razza": "volo", "medusa": "deriva"}
const SOPRA_SUOLO := 2.5  # in unità: la razza plana almeno così alta sul terreno
const MEZZA_RAZZA := Vector2(16, 10)
const FINE := {"velaio": "distruzione", "razza": "distruzione", "medusa": "scoppio"}


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("creatura")
	LuceMostri.accendi(self, specie)
	collision_layer = 4
	collision_mask = 2
	var d: Dictionary = _carica()[specie]
	vita_max = Partita.vita_mostro(VITA[specie])
	vita = vita_max
	danno_contatto = DANNO[specie]
	_sprite = AnimatedSprite2D.new()
	_sprite.speed_scale = Partita.ritmo
	_sprite.sprite_frames = _fotogrammi(specie)
	add_child(_sprite)
	Passo.lega(_sprite, specie)
	var a_terra: bool = d["pivot"] == "bottom-center"
	_sprite.position.y = -float(d["frame_h"]) * 0.5 if a_terra else 0.0
	if specie == "medusa":
		_sprite.position.y = 12.0  # nella tavola di Francesco la campana sta in alto: tentacoli lunghi
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	match specie:
		"velaio": r.size = Vector2(30, 22)
		"razza": r.size = Vector2(30, 12)
		"medusa": r.size = Vector2(24, 20)
	_forma.shape = r
	_forma.position.y = -r.size.y * 0.5 if a_terra else -4.0 if specie == "medusa" else 0.0
	add_child(_forma)
	Sagoma.segui(self)
	_origine = position
	_quota = position.y
	_t = randf() * 6.0
	_anima(RIPOSO[specie])


static func _carica() -> Dictionary:
	if _manifesto.is_empty():
		_manifesto = JSON.parse_string(FileAccess.get_file_as_string("res://assets/a_3_tempesta/mostri/animazioni.json"))
	return _manifesto


static func _fotogrammi(nome: String) -> SpriteFrames:
	if _cache.has(nome):
		return _cache[nome]
	var d: Dictionary = _carica()[nome]
	var sf := SpriteFrames.new()
	for anim in d["animations"]:
		var a: Dictionary = d["animations"][anim]
		var tex: Texture2D = load("res://assets/a_3_tempesta/mostri/" + a["file"])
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


## Vento della bufera in pixel/s² (0 se non c'è bufera nel livello).
func _vento() -> float:
	if _bufera == null or not is_instance_valid(_bufera):
		_bufera = get_tree().get_first_node_in_group("bufera")
		if _bufera == null:
			return 0.0
	if _bufera.al_riparo(global_position):
		return 0.0
	return _bufera.verso * _bufera.FORZA * _bufera.intensita + _bufera.spinta_extra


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
	_ricarica -= delta
	var lontano := absf(_nives.global_position.x - global_position.x) > raggio_azione * U or absf(_nives.global_position.y - global_position.y) > 10.0 * U
	if lontano and boss == null:
		return
	match specie:
		"velaio": _velaio(delta)
		"razza": _razza(delta)
		"medusa": _medusa(delta)
	_sprite.flip_h = _dir > 0.0
	for b in get_overlapping_bodies():
		if Sagoma.tocca(self, b):
			_su_corpo(b)


# --- Velaio ------------------------------------------------------------------------

func _velaio(delta: float) -> void:
	var v := _vento()
	if _stato == "colpito":
		if not _sprite.is_playing():
			_anima("camminata")
		return
	if absf(v) > 4.0 * U:
		# vela aperta: corre col vento
		if _stato != "vela":
			_anima("vela")
			Suoni.suona("vela", -8.0)
		_dir = signf(v)
		_cammina(2.2 * U + absf(v) * 0.6, delta, false)
	else:
		if _stato != "camminata":
			_anima("camminata")
		# con la calma va incontro a Nives, ma senza allontanarsi troppo dal suo posto
		if _attesa <= 0.0:
			_attesa = 1.2
			var verso_nives := signf(_nives.global_position.x - global_position.x)
			if absf(global_position.x - _origine.x) < 8.0 * U or verso_nives == signf(_origine.x - global_position.x):
				_dir = verso_nives if verso_nives != 0.0 else _dir
		_cammina(1.6 * U, delta, true)


func _cammina(velocita: float, delta: float, gira: bool) -> void:
	var spazio := get_world_2d().direct_space_state
	var davanti := global_position + Vector2(_dir * 16.0, -6.0)
	var suolo := PhysicsRayQueryParameters2D.create(davanti, davanti + Vector2(0, 22), 1)
	var muro := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -12), global_position + Vector2(_dir * 22.0, -12), 1)
	if spazio.intersect_ray(suolo).is_empty() or not spazio.intersect_ray(muro).is_empty():
		if gira:
			_dir = -_dir
		return
	position.x += _dir * velocita * delta


# --- Razza di sabbia --------------------------------------------------------------------

func _razza(delta: float) -> void:
	var v := _vento()
	match _stato:
		"volo":
			# planata a otto attorno al suo posto, spostata dal vento
			_origine.x += v * 0.12 * delta
			_origine.x = clampf(_origine.x, position.x - 12.0 * U, position.x + 12.0 * U)
			_origine.y = _quota
			# dove il terreno sale (rampe, ponti) la quota sale con lui
			var sotto := Volo.suolo(self, global_position, global_position + Vector2(0, (SOPRA_SUOLO + 1.5) * U))
			if not sotto.is_empty():
				_origine.y = minf(_quota, position.y + sotto["position"].y - global_position.y - SOPRA_SUOLO * U)
			var meta := _origine + Vector2(sin(_t * 0.9) * 3.5 * U, sin(_t * 1.8) * 0.9 * U)
			var passo := meta - position
			if absf(passo.x) > 0.5:
				_dir = signf(passo.x)
			passo = passo.limit_length(6.0 * U * delta)
			var libero := Volo.passo(self, passo, MEZZA_RAZZA)
			position += libero
			if passo.x != 0.0 and libero.x == 0.0:
				# un muro: il giro si sposta dalla parte libera
				_origine.x -= signf(passo.x) * 3.0 * U * delta
			var d := _nives.global_position + Vector2(0, -0.8 * U) - global_position
			var pronta := _ricarica <= 0.0 and d.length() < 8.0 * U and d.y > -1.0 * U
			if pronta:
				_anima("picchiata")
				_dir = signf(d.x) if d.x != 0.0 else _dir
				_vel_picchiata = d.normalized() * (9.0 * U + absf(v) * 0.4)
				_attesa = 0.9
				Suoni.suona("stormo", -10.0, 0.7)
		"picchiata":
			var tuffo := Volo.passo(self, _vel_picchiata * delta, MEZZA_RAZZA)
			position += tuffo
			if tuffo.y == 0.0:
				_vel_picchiata.y = minf(_vel_picchiata.y, 0.0)  # sfiora il suolo e risale
			_vel_picchiata.y -= 9.0 * U * delta  # risale alla fine della picchiata
			if _attesa <= 0.0:
				_anima("volo")
				_ricarica = 1.4 if absf(v) > 4.0 * U else 2.6
				_origine.x = position.x
		"colpita":
			if not _sprite.is_playing():
				_anima("volo")


# --- Medusa di polvere -------------------------------------------------------------------

func _medusa(delta: float) -> void:
	var v := _vento()
	if vel != Vector2.ZERO:
		# lasciata cadere dalla Manta: frena e poi va alla deriva
		position += vel * delta
		vel = vel.move_toward(Vector2.ZERO, 6.0 * U * delta)
		_origine = position
		return
	var deriva := v * 0.08
	if absf(deriva) < 0.1 * U:
		# con la calma torna piano verso il suo posto
		deriva = clampf(_origine.x - position.x, -0.8 * U, 0.8 * U)
	position.x += deriva * delta
	position.x = clampf(position.x, _origine.x - deriva_max * U, _origine.x + deriva_max * U)
	position.y = _origine.y + sin(_t * 1.4) * 0.8 * U


# --- Contatti e danni --------------------------------------------------------------------

func _su_corpo(corpo: Node) -> void:
	if not attivo or not corpo.has_method("tocca_nemico"):
		return
	corpo.tocca_nemico(self)
	if specie == "medusa" and attivo:
		_abbatti()


func colpisci(danno: int) -> void:
	if not attivo:
		return
	vita -= danno
	Suoni.suona("colpo_boss", -12.0, 1.6)
	_lampeggia()
	if vita <= 0:
		_abbatti()
		return
	match specie:
		"velaio":
			_anima("colpito")
		"razza":
			if _stato != "picchiata":
				_anima("colpita")


func urto(danno: int) -> void:
	colpisci(danno)


func _lampeggia() -> void:
	_sprite.modulate = Color(2.2, 2.0, 2.0)
	var tw := create_tween()
	tw.tween_property(_sprite, "modulate", Color.WHITE, 0.12)


func _abbatti() -> void:
	attivo = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if _nives:
		_nives.bersagli_abbattuti += 1
	Partita.punti(Partita.vale(PUNTI[specie]))
	Effetti.testo(get_parent(), global_position + Vector2(0, -20), str(Partita.vale(PUNTI[specie])))
	if specie == "medusa":
		Suoni.suona("medusa", -2.0)
		# lo scoppio ferisce le creature vicine e Nives, se non è raccolta
		for c in get_tree().get_nodes_in_group("creatura"):
			if c != self and c.attivo and c.global_position.distance_to(global_position) < 2.0 * U:
				c.colpisci(4)
		if _nives and _nives.global_position.distance_to(global_position + Vector2(0, 1.0 * U)) < 1.8 * U and not _nives.raccolta:
			_nives.ferisci(danno_contatto, global_position)
	else:
		Suoni.suona("abbattuto")
	if premio != "":
		var p: Node2D = load("res://scripts/premio.gd").new()
		p.tipo = premio
		p.position = position + Vector2(0, -16)
		get_parent().add_child.call_deferred(p)
		p.lancia.call_deferred()
		premio = ""
	_sprite.modulate = Color.WHITE
	_anima(FINE[specie])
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
