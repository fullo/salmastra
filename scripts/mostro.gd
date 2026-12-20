extends Area2D
## Creature della Salina, animate con le strisce di assets/mostri (rivolte a sinistra).
## Per ora hanno un comportamento minimo, giusto per vederle muoversi nella zona di prova:
## si abbattono sparando, rotolandoci contro o con mine e colpo a terra, e ricompaiono dopo 3 secondi.
## Toccarle in piedi fa male.

const U := 29.0
static var _manifesto := {}
static var _cache := {}

@export var specie := "scarabeo"
var vita_max := 4
var vita := 4
var attivo := true
var sospeso := false  # compatibilità con i vecchi bersagli
var ricompare := false  # solo nella zona di prova
var premio := ""  # premio lasciato quando viene abbattuto
var danno_contatto := 15.0
var _sprite: AnimatedSprite2D
var _dati: Dictionary
var _origine := Vector2.ZERO
var _t := 0.0
var _dir := -1.0
var _stato := ""
var _attesa := 0.0

const VITA := {"scarabeo": 4, "falena": 2, "cannoniere": 6, "verme": 8, "rondine": 1, "corazza": 10}
const RIPOSO := {"scarabeo": "camminata", "falena": "volo", "cannoniere": "attesa", "verme": "preavviso", "rondine": "volo", "corazza": "camminata"}
const COLPITO := {"scarabeo": "colpito", "falena": "colpita", "cannoniere": "colpito", "verme": "colpito", "corazza": "parata"}
const PUNTI := {"scarabeo": 100, "falena": 150, "cannoniere": 400, "verme": 600, "rondine": 50, "corazza": 800}
const DANNO := {"scarabeo": 12.0, "falena": 10.0, "cannoniere": 15.0, "verme": 25.0, "rondine": 8.0, "corazza": 20.0}
const FINE := {"scarabeo": "distruzione", "falena": "scoppio", "cannoniere": "distruzione", "verme": "distruzione", "rondine": "distruzione", "corazza": "scudo_strappato"}


func _ready() -> void:
	add_to_group("bersaglio")
	collision_layer = 4
	collision_mask = 2
	_dati = _carica()[specie]
	vita_max = VITA.get(specie, 4)
	vita = vita_max
	danno_contatto = DANNO.get(specie, 15.0)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = _fotogrammi(specie)
	add_child(_sprite)
	var w: float = _dati["frame_w"]
	var h: float = _dati["frame_h"]
	var a_terra: bool = _dati["pivot"] == "bottom-center"
	_sprite.position.y = -h * 0.5 if a_terra else 0.0
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(w * 0.6, h * 0.7)
	f.shape = r
	f.position.y = -h * 0.35 if a_terra else 0.0
	add_child(f)
	body_entered.connect(_su_corpo)
	_origine = position
	_t = randf() * 6.0
	_anima(RIPOSO[specie])


static func _carica() -> Dictionary:
	if _manifesto.is_empty():
		_manifesto = JSON.parse_string(FileAccess.get_file_as_string("res://assets/mostri/animazioni.json"))
	return _manifesto


static func _fotogrammi(nome: String) -> SpriteFrames:
	if _cache.has(nome):
		return _cache[nome]
	var d: Dictionary = _carica()[nome]
	var sf := SpriteFrames.new()
	for anim in d["animations"]:
		var a: Dictionary = d["animations"][anim]
		var tex: Texture2D = load("res://assets/mostri/" + a["file"])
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


func _anima(nome: String) -> void:
	_stato = nome
	_sprite.play(nome)


func _physics_process(delta: float) -> void:
	_t += delta
	if not attivo:
		return
	match specie:
		"scarabeo", "corazza":
			# avanti e indietro di poco intorno al punto di partenza
			if _stato == RIPOSO[specie]:
				var vel := 0.9 * U if specie == "scarabeo" else 0.6 * U
				position.x += _dir * vel * delta
				if absf(position.x - _origine.x) > 1.5 * U:
					_dir = -_dir
					position.x = _origine.x + signf(position.x - _origine.x) * 1.5 * U
		"falena":
			position = _origine + Vector2(sin(_t * 0.9) * 1.2 * U, sin(_t * 2.0) * 0.3 * U)
			_dir = signf(cos(_t * 0.9)) if cos(_t * 0.9) != 0.0 else _dir
		"rondine":
			position = _origine + Vector2(sin(_t * 1.3) * 3.0 * U, sin(_t * 2.6) * 0.6 * U)
			_dir = signf(cos(_t * 1.3)) if cos(_t * 1.3) != 0.0 else _dir
		"verme":
			# ciclo: preavviso, uscita, morso, rientro, pausa
			if not _sprite.is_playing():
				var prossimo := {"preavviso": "uscita", "uscita": "morso", "morso": "rientro", "rientro": ""}
				var p: String = prossimo.get(_stato, "")
				if p == "":
					_attesa = 1.5
					_stato = "pausa"
					_sprite.visible = false
				else:
					_anima(p)
			if _stato == "pausa":
				_attesa -= delta
				if _attesa <= 0.0:
					_sprite.visible = true
					_anima("preavviso")
		"cannoniere":
			if not _sprite.is_playing() or _stato == "attesa":
				if _stato == "attesa" and fmod(_t, 4.0) < delta:
					_anima("raffica")
				elif _stato != "attesa" and not _sprite.is_playing():
					_anima("attesa")
	_sprite.flip_h = _dir > 0.0
	if _stato in COLPITO.values() and not _sprite.is_playing():
		_anima(RIPOSO[specie])
	for b in get_overlapping_bodies():
		_su_corpo(b)


func _su_corpo(corpo: Node) -> void:
	if attivo and corpo.has_method("tocca_nemico"):
		if specie == "verme" and _stato in ["preavviso", "pausa"]:
			return  # sotto la sabbia non morde
		corpo.tocca_nemico(self)


func colpisci(danno: int) -> void:
	if not attivo:
		return
	vita -= danno
	if vita <= 0:
		_abbatti()
	elif COLPITO.has(specie) and specie != "verme":
		_anima(COLPITO[specie])


func _abbatti() -> void:
	attivo = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	var nives := get_tree().get_first_node_in_group("giocatrice")
	if nives:
		nives.bersagli_abbattuti += 1
	Partita.punti(PUNTI.get(specie, 100))
	Effetti.testo(get_parent(), global_position + Vector2(0, -20), str(PUNTI.get(specie, 100)))
	Suoni.suona("abbattuto")
	if premio != "":
		var p: Node2D = load("res://scripts/premio.gd").new()
		p.tipo = premio
		p.position = position + Vector2(0, -16)
		get_parent().add_child.call_deferred(p)
		p.lancia.call_deferred()
		premio = ""
	_sprite.visible = true
	_anima(FINE[specie])
	await _sprite.animation_finished
	visible = false
	if not ricompare:
		queue_free()
		return
	await get_tree().create_timer(3.0).timeout
	vita = vita_max
	attivo = true
	visible = true
	monitoring = true
	monitorable = true
	_anima(RIPOSO[specie])
