extends Area2D
## Nemici comuni del bioma C (la grotta), usati da tutti i livelli del bioma.
## Sprite in assets/c_1_grotta/nemici (manifesto animazioni.json, strisce rivolte a sinistra).
## Stessa interfaccia delle altre creature: gruppi "bersaglio" e "creatura", colpisci(), urto(),
## attivo, specie, danno_contatto.
##   Nottola di quarzo: dorme appesa alla volta (position = punto di aggancio). Un rumore vicino, o
##     Nives a pochi passi, la sveglia: apre gli occhi (preavviso) e scende in picchiata, poi vola
##     intorno e ci riprova. Se perde Nives torna ad appendersi.
##   Grillo cieco: ascolta. Salta verso l'ultimo rumore (spari, mine, cristalli, stalattiti), non verso
##     Nives: chi passa in silenzio non lo mette in allarme.
##   Chiocciola lucerna: fa luce anche al buio. Sputa una scintilla dopo averla annunciata; colpita, si
##     chiude nel guscio (para i colpi e brilla di più), poi si riapre.

const U := 29.0
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
const CARTELLA := "res://assets/c_1_grotta/nemici/"
static var _manifesto := {}
static var _cache := {}

@export var specie := "grillo"
var vita := 4
var vita_max := 4
var attivo := true
var danno_contatto := 12.0
var premio := ""
var verso := -1  # -1 guarda a sinistra (come le tavole), 1 a destra
var raggio_pascolo := 2.5  # grillo e chiocciola: quanto si allontanano dal punto di partenza (unità)

var _sprite: AnimatedSprite2D
var _forma: CollisionShape2D
var _stato := ""
var _attesa := 0.0
var _ricarica := 0.0
var _t := 0.0
var _vel := Vector2.ZERO
var _origine := Vector2.ZERO
var _nives: Node2D
var _colpi_presi := 0
var _inseguimento := 0.0

const VITA := {"nottola": 2, "grillo": 4, "chiocciola": 6}
const PUNTI := {"nottola": 150, "grillo": 200, "chiocciola": 250}
const DANNO := {"nottola": 10.0, "grillo": 12.0, "chiocciola": 10.0}
const FORMA := {"nottola": Vector2(26, 18), "grillo": Vector2(36, 22), "chiocciola": Vector2(36, 26)}
const LUCE_CHIOCCIOLA := 62.0


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("creatura")
	LuceMostri.accendi(self, specie)
	add_to_group("creatura_grotta")
	collision_layer = 4
	collision_mask = 2
	vita_max = Partita.vita_mostro(VITA[specie])
	vita = vita_max
	danno_contatto = DANNO[specie]
	_origine = position
	_sprite = AnimatedSprite2D.new()
	_sprite.speed_scale = Partita.ritmo
	_sprite.sprite_frames = fotogrammi(specie)
	add_child(_sprite)
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = FORMA[specie]
	_forma.shape = r
	add_child(_forma)
	Sagoma.segui(self)
	_t = randf() * 4.0
	var h: float = _carica()[specie]["frame_h"]
	if specie == "nottola":
		# lo sprite è centrato: appesa, le zampe toccano il punto di aggancio
		position.y += h * 0.5 - 4.0
		_origine = position
		_anima("dorme")
	else:
		_sprite.position.y = -h * 0.5 + 1.0
		_forma.position.y = -r.size.y * 0.5
		_anima("ascolta" if specie == "grillo" else "cammina")
	if specie == "chiocciola":
		add_to_group("luce")
		_luce(LUCE_CHIOCCIOLA)
		_ricarica = 1.0
	_gira()


static func _carica() -> Dictionary:
	if _manifesto.is_empty():
		_manifesto = JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + "animazioni.json"))
	return _manifesto


static func fotogrammi(nome: String) -> SpriteFrames:
	if _cache.has(nome):
		return _cache[nome]
	var d: Dictionary = _carica()[nome]
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim in d["animations"]:
		var a: Dictionary = d["animations"][anim]
		var tex: Texture2D = load(CARTELLA + a["file"])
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
	_sprite.play(nome)


func _finita() -> bool:
	return not _sprite.is_playing()


func _gira() -> void:
	_sprite.flip_h = verso > 0


func _verso_nives() -> void:
	verso = 1 if _nives.global_position.x > global_position.x else -1
	_gira()


func _luce(raggio: float) -> void:
	set_meta("raggio", raggio)
	set_meta("intensita", 0.85)


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_t += delta
	_attesa -= delta
	_ricarica -= delta
	if not attivo:
		return
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		if _nives == null:
			return
	# fuori schermo dorme, così i livelli lunghi restano leggeri
	if absf(_nives.global_position.x - global_position.x) > 26.0 * U:
		return
	match specie:
		"nottola":
			_nottola(delta)
		"grillo":
			_grillo(delta)
		"chiocciola":
			_chiocciola(delta)
	for b in get_overlapping_bodies():
		if Sagoma.tocca(self, b):
			_su_corpo(b)


# --- Terreno ------------------------------------------------------------------------

func _raggio(da: Vector2, a: Vector2) -> Dictionary:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(da, a, 1))


## Un passo di dx pixel seguendo il terreno; ritorna false davanti a un muro o a un orlo.
func _passo(dx: float) -> bool:
	if dx == 0.0:
		return true
	var lato := signf(dx)
	var y := global_position.y
	if not _raggio(Vector2(global_position.x, y - 0.5 * U), Vector2(global_position.x + lato * 0.9 * U, y - 0.5 * U)).is_empty():
		return false
	var nx := global_position.x + dx
	var s := _raggio(Vector2(nx + lato * 14.0, y - 0.9 * U), Vector2(nx + lato * 14.0, y + 1.2 * U))
	var qui := _raggio(Vector2(nx, y - 0.9 * U), Vector2(nx, y + 1.2 * U))
	if s.is_empty() or qui.is_empty():
		return false
	global_position = Vector2(nx, qui["position"].y)
	return true


## Pascola piano intorno al punto di partenza. Il corpo avanza solo in metà dei fotogrammi del passo,
## così le zampe non strisciano (vedi PESI_PASSO delle creature della montagna).
func _pascola(delta: float, velocita: float) -> void:
	var peso := 1.7 if _sprite.frame % 3 != 0 else 0.3
	var fuori := (global_position.x - _origine.x) * verso > raggio_pascolo * U
	if fuori or not _passo(verso * velocita * peso * U * delta):
		verso = -verso
		_gira()


func _cade_o_poggia(delta: float) -> bool:
	if not _raggio(global_position + Vector2(0, -10), global_position + Vector2(0, 4)).is_empty():
		return false
	_vola(Vector2(0, _vel.y), delta)
	return true


## Moto balistico del grillo: ritorna true quando atterra.
func _vola(v: Vector2, delta: float) -> bool:
	_vel = v
	_vel.y = minf(_vel.y + 30.0 * U * delta, 20.0 * U)
	var passo := _vel * delta
	if _vel.x != 0.0 and not _raggio(global_position + Vector2(0, -14), global_position + Vector2(signf(_vel.x) * 20.0 + passo.x, -14)).is_empty():
		passo.x = 0.0
		_vel.x = 0.0
	if _vel.y < 0.0 and not _raggio(global_position + Vector2(0, -20), global_position + Vector2(0, -30 + passo.y)).is_empty():
		_vel.y = 0.0
		passo.y = 0.0
	if _vel.y > 0.0:
		var s := _raggio(global_position + Vector2(passo.x, -12), global_position + passo + Vector2(0, 2))
		if not s.is_empty():
			global_position = Vector2(global_position.x + passo.x, s["position"].y)
			_vel = Vector2.ZERO
			return true
	global_position += passo
	if global_position.y > _origine.y + 40.0 * U:
		queue_free()
	return false


# --- Nottola di quarzo -----------------------------------------------------------------

func _nottola(delta: float) -> void:
	var meta := _nives.global_position + Vector2(0, -0.9 * U)
	var d := meta - global_position
	match _stato:
		"dorme":
			var vicina := absf(d.x) < 3.2 * U and d.y > -1.0 * U and d.y < 11.0 * U
			if vicina or (Rumori.recente(global_position, 8.0 * U, 0.3) != null and absf(d.x) < 10.0 * U):
				_verso_nives()
				_anima("sveglia")
				_attesa = 0.55
				Suoni.suona("nottola", -8.0)
		"sveglia":
			if _attesa <= 0.0:
				_inizia_picchiata(d)
		"picchiata":
			# segue un poco Nives, ma chi si sposta in tempo la schiva
			_vel = _vel.lerp(d.normalized() * _vel.length(), delta * 0.8)
			_sprite.rotation = clampf(_vel.angle() - (0.0 if verso > 0 else PI), -0.9, 0.9) if absf(_vel.x) > 20.0 else 0.0
			var urto := not _raggio(global_position, global_position + _vel.normalized() * 14.0).is_empty()
			global_position += _vel * delta if not urto else Vector2.ZERO
			if _attesa <= 0.0 or urto:
				_sprite.rotation = 0.0
				_anima("vola")
				_attesa = 1.5
				_inseguimento += 1.0
		"vola":
			# risale verso la sua quota girando intorno a Nives, poi si butta di nuovo
			var giro := Vector2(_nives.global_position.x + sin(_t * 1.6) * 3.5 * U, _origine.y + 0.8 * U)
			if _inseguimento >= 3.0 or absf(d.x) > 13.0 * U:
				giro = _origine
				if global_position.distance_to(_origine) < 6.0:
					position = _origine
					_inseguimento = 0.0
					_ricarica = 0.0
					_anima("dorme")
					return
			_vel = _vel.lerp((giro - global_position).limit_length(4.6 * U), delta * 4.0)
			var avanti := _vel.normalized() * 13.0
			if not _raggio(global_position, global_position + Vector2(avanti.x, 0)).is_empty():
				_vel.x = 0.0
			if not _raggio(global_position, global_position + Vector2(0, avanti.y)).is_empty():
				_vel.y = 0.0
			global_position += _vel * delta
			if absf(_vel.x) > 10.0:
				verso = 1 if _vel.x > 0.0 else -1
				_gira()
			if _attesa <= 0.0 and giro != _origine and d.y > 1.0 * U and absf(d.x) < 7.0 * U:
				_inizia_picchiata(d)
		"colpito":
			if _finita():
				_anima("vola")
				_attesa = 0.7


func _inizia_picchiata(d: Vector2) -> void:
	_verso_nives()
	_anima("picchiata")
	_vel = d.normalized() * 8.5 * U
	_attesa = clampf(d.length() / (8.5 * U) + 0.15, 0.4, 1.2)


# --- Grillo cieco --------------------------------------------------------------------------

func _grillo(delta: float) -> void:
	if _stato != "salto" and _cade_o_poggia(delta):
		return
	match _stato:
		"ascolta", "cammina":
			var r: Variant = Rumori.recente(global_position, 10.0 * U, 0.5)
			if r != null and _ricarica <= 0.0:
				verso = 1 if r.x > global_position.x else -1
				_gira()
				_anima("salto")
				_sprite.pause()  # la prima posa è la rincorsa: il preavviso
				_attesa = 0.42
				_vel = Vector2(clampf((r.x - global_position.x) / 0.72, -7.5 * U, 7.5 * U), -10.5 * U)
				Suoni.suona("grillo", -8.0)
			elif _stato == "cammina":
				_pascola(delta, 0.7)
				if _attesa <= 0.0:
					_anima("ascolta")
					_attesa = 1.6
			elif _attesa <= 0.0:
				_anima("cammina")
				_attesa = 2.2
		"salto":
			if _attesa > 0.0:
				_sprite.position.x = roundf(sin(_t * 50.0))
				return
			_sprite.position.x = 0.0
			# le pose seguono l'arco: stacco, salita, cima, discesa
			_sprite.frame = 1 if _vel.y < -7.0 * U else (2 if _vel.y < -2.0 * U else (3 if _vel.y < 3.0 * U else 4))
			if _vola(_vel, delta):
				_sprite.frame = 5
				_ricarica = 0.8
				_attesa = 1.2
				Suoni.suona("colpo_a_terra", -22.0, 1.8)
				_origine.x = global_position.x
				_anima("ascolta")
		"colpito":
			if _finita():
				_anima("ascolta")
				_attesa = 0.6


# --- Chiocciola lucerna ------------------------------------------------------------------------

func chiuso() -> bool:
	return specie == "chiocciola" and _stato in ["chiusura", "chiusa"]


func _chiocciola(delta: float) -> void:
	if _cade_o_poggia(delta):
		return
	var d := _nives.global_position - global_position
	_luce(LUCE_CHIOCCIOLA * (1.45 if _stato == "chiusa" else 1.0) + 3.0 * sin(_t * 3.0))
	match _stato:
		"cammina":
			_pascola(delta, 0.35)
			if _ricarica <= 0.0 and absf(d.x) < 9.0 * U and absf(d.y) < 2.5 * U:
				_verso_nives()
				_anima("sputa")
				_colpi_presi = 0
				_attesa = 0.55
		"sputa":
			_sprite.frame = 0 if _attesa > 0.2 else 1
			if _attesa <= 0.0:
				_sputa()
				_anima("cammina")
				_ricarica = 2.4
		"chiusura":
			if _finita():
				_anima("chiusa")
				_attesa = 1.6
		"chiusa":
			if _attesa <= 0.0:
				_anima("apertura")
		"apertura":
			if _finita():
				_anima("cammina")
				_colpi_presi = 0
				_ricarica = 0.8
		"colpito":
			if _finita():
				_anima("chiusura" if _colpi_presi >= 2 else "cammina")


func _sputa() -> void:
	var p := ProiettileNemico.new()
	p.aspetto = "scintilla"
	p.velocita = Vector2(verso * 7.0 * U, -3.0 * U)
	p.gravita = 9.0 * U
	p.danno = 10.0
	p.position = position + Vector2(verso * 24.0, -20.0)
	get_parent().add_child(p)
	Suoni.suona("sparo_nemico", -10.0, 1.3)


# --- Contatti e danni --------------------------------------------------------------------------

func _su_corpo(corpo: Node) -> void:
	if attivo and corpo.has_method("tocca_nemico"):
		corpo.tocca_nemico(self)


func guscio_chiuso() -> bool:
	return attivo and chiuso()


func colpisci(danno: int) -> void:
	if not attivo:
		return
	if chiuso() and not DatiArmi.trapassa:
		Suoni.suona("parata", -6.0)
		return
	_ferisci(danno)


## Colpo a terra, mine e stalattiti: feriscono anche la chiocciola chiusa.
func urto(danno: int) -> void:
	if attivo:
		_ferisci(danno)


func _ferisci(danno: int) -> void:
	vita -= danno
	_colpi_presi += 1
	Suoni.suona("colpo_boss", -12.0, 1.6)
	if vita <= 0:
		_abbatti()
		return
	# chi è a mezz'aria o sta sputando non si interrompe: lampeggia soltanto
	if _stato in ["dorme", "sveglia", "vola", "ascolta", "cammina", "apertura"]:
		_anima("colpito")
	else:
		_sprite.modulate = Color(2.0, 1.9, 2.1)
		create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)


func _abbatti() -> void:
	attivo = false
	remove_from_group("luce")
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if _nives:
		_nives.bersagli_abbattuti += 1
	Partita.punti(Partita.vale(PUNTI[specie]))
	Effetti.testo(get_parent(), global_position + _sprite.position + Vector2(0, -20), str(Partita.vale(PUNTI[specie])))
	Suoni.suona("abbattuto")
	if premio != "":
		var p: Node2D = load("res://scripts/premio.gd").new()
		p.tipo = premio
		p.position = position + _sprite.position + Vector2(0, -16)
		get_parent().add_child.call_deferred(p)
		p.lancia.call_deferred()
	_sprite.rotation = 0.0
	_sprite.position.x = 0.0
	_anima("distruzione")
	await _sprite.animation_finished
	queue_free()
