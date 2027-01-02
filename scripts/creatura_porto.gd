extends Area2D
## Creature nuove del porto arenato (livello 2), con le strisce di assets/a_2_porto.
## Stessa interfaccia delle creature del livello 1 (mostro.gd): gruppi "bersaglio" e "creatura",
## colpisci(), urto(), attivo, specie, danno_contatto.
##   Tessitore: ragno di sale appeso a un filo sotto travi e gru. Quando Nives passa sotto,
##     cala di colpo fino alla sua testa, morde e risale piano. Si colpisce sempre.
##   Geode: un sasso di sale sul terreno. Chiuso para tutto; quando Nives è vicina si apre
##     e spara un ventaglio di cristalli. Si colpisce solo aperto; il colpo a terra o una
##     mina lo spaccano anche chiuso.

const U := 29.0
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
static var _manifesto := {}
static var _cache := {}

@export var specie := "tessitore"
var vita := 3
var vita_max := 3
var attivo := true
var danno_contatto := 12.0
var premio := ""
var boss: Node = null  # come le creature del livello 1: nessun boss le guida
var filo_riposo := 1.5  # tessitore: lunghezza del filo a riposo (unità)
var filo_max := 8.0  # tessitore: fin dove può calare (unità)

var _sprite: AnimatedSprite2D
var _forma: CollisionShape2D
var _stato := ""
var _attesa := 0.0
var _ricarica := 0.0
var _t := 0.0
var _filo := 0.0  # in pixel
var _nives: Node2D

const VITA := {"tessitore": 3, "geode": 6}
const PUNTI := {"tessitore": 200, "geode": 300}
const DANNO := {"tessitore": 12.0, "geode": 10.0}


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("creatura")
	LuceMostri.accendi(self, specie)
	collision_layer = 4
	collision_mask = 2
	vita_max = Partita.vita_mostro(VITA[specie])
	vita = vita_max
	danno_contatto = DANNO[specie]
	_sprite = AnimatedSprite2D.new()
	_sprite.speed_scale = Partita.ritmo
	_sprite.sprite_frames = fotogrammi(specie)
	add_child(_sprite)
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	add_child(_forma)
	_forma.shape = r
	Sagoma.segui(self)
	_t = randf() * 4.0
	if specie == "tessitore":
		r.size = Vector2(24, 22)
		_filo = filo_riposo * U
		_anima("appeso")
	else:
		r.size = Vector2(32, 20)
		var h: float = _carica()["geode"]["frame_h"]
		_sprite.position.y = -h * 0.5
		_forma.position.y = -10
		_anima("chiusa")
		_attesa = randf_range(0.5, 1.5)


static func _carica() -> Dictionary:
	if _manifesto.is_empty():
		_manifesto = JSON.parse_string(FileAccess.get_file_as_string("res://assets/a_2_porto/animazioni.json"))
	return _manifesto


## Fotogrammi di una voce del manifesto del porto (anche per gli oggetti e il boss).
static func fotogrammi(nome: String) -> SpriteFrames:
	if _cache.has(nome):
		return _cache[nome]
	var d: Dictionary = _carica()[nome]
	var sf := SpriteFrames.new()
	for anim in d["animations"]:
		var a: Dictionary = d["animations"][anim]
		var tex: Texture2D = load("res://assets/a_2_porto/" + a["file"])
		var fw: int = a.get("frame_w", d["frame_w"])
		var fh: int = a.get("frame_h", d["frame_h"])
		sf.add_animation(anim)
		sf.set_animation_speed(anim, a["fps"])
		sf.set_animation_loop(anim, a["loop"])
		for i in int(a["frames"]):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * fw, 0, fw, fh)
			sf.add_frame(anim, at)
	_cache[nome] = sf
	return sf


func _anima(nome: String) -> void:
	_stato = nome
	_sprite.play(nome)


func _finita() -> bool:
	return not _sprite.is_playing()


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
	if specie == "tessitore":
		_tessitore(delta)
	else:
		_geode(delta)
	for b in get_overlapping_bodies():
		if Sagoma.tocca(self, b):
			_su_corpo(b)


# --- Tessitore ------------------------------------------------------------------

func _tessitore(delta: float) -> void:
	var d := _nives.global_position - global_position
	match _stato:
		"appeso":
			_filo = move_toward(_filo, filo_riposo * U, 1.5 * U * delta)
			if _ricarica <= 0.0 and absf(d.x) < 1.8 * U and d.y > 0.0 and d.y < (filo_max + 2.0) * U:
				_anima("cala")
				Suoni.suona("filo", -6.0)
		"cala":
			# scende in fretta fino all'altezza della testa di Nives
			var meta := clampf(d.y - 1.5 * U, filo_riposo * U, filo_max * U)
			_filo = move_toward(_filo, meta, 16.0 * U * delta)
			if absf(_filo - meta) < 2.0:
				_anima("morso")
				Suoni.suona("tessitore", -4.0)
		"morso":
			if _finita():
				_stato = "sale"
				_sprite.play("appeso")
		"sale", "colpito":
			if _stato == "colpito" and not _finita():
				pass
			else:
				_filo = move_toward(_filo, filo_riposo * U, 2.5 * U * delta)
				if _filo <= filo_riposo * U + 1.0:
					_stato = "appeso"
					_sprite.play("appeso")
					_ricarica = 1.4
	var ondeggia := sin(_t * 1.6) * 3.0 if _stato == "appeso" else 0.0
	_sprite.position = Vector2(ondeggia, _filo)
	_forma.position = _sprite.position
	Vista.ridisegna(self, 900.0)


func _draw() -> void:
	if specie != "tessitore" or not visible:
		return
	var fine := _sprite.position + Vector2(0, -10) if _sprite else Vector2(0, _filo)
	draw_line(Vector2.ZERO, fine, Color(0.92, 0.88, 0.95, 0.75), 1.0)
	draw_circle(Vector2.ZERO, 2.0, Color(0.3, 0.2, 0.25))


# --- Geode -----------------------------------------------------------------------

func _geode(_delta: float) -> void:
	var d := _nives.global_position + Vector2(0, -1.0 * U) - global_position
	match _stato:
		"chiusa", "parata":
			if _stato == "parata" and _finita():
				_anima("chiusa")
			if _attesa <= 0.0 and d.length() < 11.0 * U:
				_anima("apertura")
				Suoni.suona("geode", -4.0)
		"apertura":
			if _finita():
				_stato = "aperta"
				_sprite.play("sparo")
				_attesa = 1.3
				_spara(d)
		"aperta", "colpito":
			if _finita() and (_stato == "colpito" or _sprite.animation == "sparo"):
				_anima("aperta")
			if _attesa <= 0.0:
				_anima("chiusura")
		"chiusura":
			if _finita():
				_anima("chiusa")
				_attesa = 2.2


func _spara(d: Vector2) -> void:
	var dir := d.normalized()
	if dir.y > -0.2:
		dir = (dir + Vector2(0, -0.35)).normalized()  # un po' verso l'alto: i cristalli ricadono
	for i in 5:
		var p := ProiettileNemico.new()
		p.aspetto = "cristallo"
		p.velocita = dir.rotated(deg_to_rad((i - 2) * 14.0)) * 8.0 * U
		p.gravita = 6.0 * U
		p.danno = 10.0
		p.position = position + Vector2(0, -24)
		get_parent().add_child(p)
	Suoni.suona("sparo_nemico", -6.0)


# --- Contatti e danni ------------------------------------------------------------

func _su_corpo(corpo: Node) -> void:
	if attivo and corpo.has_method("tocca_nemico"):
		corpo.tocca_nemico(self)


func aperto() -> bool:
	return specie != "geode" or _stato in ["apertura", "aperta", "colpito"]


func guscio_chiuso() -> bool:
	return attivo and not aperto()


func colpisci(danno: int) -> void:
	if not attivo:
		return
	if not aperto() and not DatiArmi.trapassa:
		Suoni.suona("parata", -6.0)
		if _stato == "chiusa":
			_anima("parata")
		return
	_ferisci(danno)


## Colpo a terra e mine: spaccano anche il geode chiuso.
func urto(danno: int) -> void:
	if attivo:
		_ferisci(danno)


func _ferisci(danno: int) -> void:
	vita -= danno
	Suoni.suona("colpo_boss", -12.0, 1.6)
	_sprite.modulate = Color(2.2, 2.0, 2.0)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)
	if vita <= 0:
		_abbatti()
		return
	if specie == "tessitore":
		_anima("colpito")
	elif _stato != "chiusa":
		_anima("colpito")


func _abbatti() -> void:
	attivo = false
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
		premio = ""
	_anima("distruzione")
	await _sprite.animation_finished
	queue_free()
