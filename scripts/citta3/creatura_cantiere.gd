extends Area2D
## Creature del Cantiere (bioma E, livello 3), strisce in assets/e_3_cantiere/mostri (rivolte a sinistra).
## Rispondono come le altre: colpisci(), urto(), gruppi "bersaglio" e "creatura", tocca_nemico().
##   Cane tenaglia: sta di guardia seduto; vista Nives si alza, corre e balza. Se il morso va a vuoto le
##     tenaglie restano piantate nel terreno: per un po' non morde e i colpi gli fanno il doppio.
##   Rana pressa: si schiaccia (preavviso, con l'ombra dove cadrà), salta e batte a terra. Poi sfiata
##     ferma: anche qui i colpi valgono il doppio.
## La posizione è il punto d'appoggio.

const U := 29.0
static var _manifesto := {}
static var _cache := {}

const VITA := {"cane": 6, "rana": 9}
const PUNTI := {"cane": 350, "rana": 450}
const DANNO := {"cane": 13.0, "rana": 14.0}
const RIPOSO := {"cane": "siede", "rana": "ferma"}
const MISURA := {"cane": Vector2(52, 34), "rana": Vector2(54, 44)}
const GRAVITA := 34.0 * U
const PIANTATO := 1.5
const SFIATA := 1.4
const CARICA := 0.55
const ONDA := 2.0 * U  # quanto arriva a terra il colpo della Rana

@export var specie := "cane"
var vita_max := 6
var vita := 6
var attivo := true
var leggero := false  # la Calamita attira solo i leggeri: il Cane sì, la Rana no
var ricompare := false
var torna_dopo := 3.0
var premio := ""
var danno_contatto := 13.0
var raggio_azione := 10.0  # unità

var _sprite: AnimatedSprite2D
var _origine := Vector2.ZERO
var _stato := ""
var _tempo := 0.0
var _attesa := 0.0
var _vel := Vector2.ZERO
var _dir := -1.0
var _a_terra := false
var _morso := false  # il balzo ha preso Nives
var _arrivo := 0.0  # dove cade la Rana (x)
var _nives: Node2D


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("creatura")
	LuceMostri.accendi(self, specie)
	collision_layer = 4
	collision_mask = 2
	vita_max = Partita.vita_mostro(VITA[specie])
	vita = vita_max
	leggero = specie == "cane"
	danno_contatto = DANNO[specie]
	var d: Dictionary = _carica()[specie]
	_sprite = AnimatedSprite2D.new()
	_sprite.speed_scale = Partita.ritmo
	_sprite.sprite_frames = fotogrammi(specie)
	_sprite.position.y = float(d["frame_h"]) * -0.5 + 2.0
	add_child(_sprite)
	Passo.lega(_sprite, specie)
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = MISURA[specie]
	f.shape = r
	f.position.y = -r.size.y * 0.5 - 1.0
	add_child(f)
	Sagoma.segui(self)
	_origine = position
	_anima(RIPOSO[specie])


static func _carica() -> Dictionary:
	if _manifesto.is_empty():
		_manifesto = JSON.parse_string(FileAccess.get_file_as_string("res://assets/e_3_cantiere/mostri/animazioni.json"))
	return _manifesto


static func fotogrammi(nome: String) -> SpriteFrames:
	if _cache.has(nome):
		return _cache[nome]
	var d: Dictionary = _carica()[nome]
	var sf := SpriteFrames.new()
	for anim in d["animations"]:
		var a: Dictionary = d["animations"][anim]
		var tex: Texture2D = load("res://assets/e_3_cantiere/mostri/" + a["file"])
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


## Ferma e scoperta: i colpi valgono il doppio e il contatto non ferisce.
func scoperta() -> bool:
	return _stato == "piantato" or _stato == "sfiata"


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
	var d := _nives.global_position - global_position
	if absf(d.x) > 18.0 * U or absf(d.y) > 14.0 * U:
		return
	if specie == "cane":
		_cane(d)
	else:
		_rana(d)
	_cadi(delta)
	if not scoperta():
		for b in get_overlapping_bodies():
			if Sagoma.tocca(self, b):
				_su_corpo(b)
	_sprite.flip_h = _dir > 0.0
	if specie == "rana":
		queue_redraw()


func _raggio(da: Vector2, a: Vector2) -> Dictionary:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(da, a, 1))


func _vista(d: Vector2) -> bool:
	return d.length() < raggio_azione * U and absf(d.y) < 4.5 * U and _raggio(global_position + Vector2(0, -30), _nives.global_position + Vector2(0, -30)).is_empty()


func _guarda(d: Vector2) -> void:
	if absf(d.x) > 6.0:
		_dir = signf(d.x)


func _vuoto_avanti(quanto: float) -> bool:
	var p := global_position + Vector2(_dir * quanto, -12)
	return _raggio(p, p + Vector2(0, 2.2 * U)).is_empty()


func _muro_avanti() -> bool:
	var p := global_position + Vector2(0, -20)
	return not _raggio(p, p + Vector2(_dir * 32.0, 0)).is_empty()


# --- Cane tenaglia ----------------------------------------------------------------------

func _cane(d: Vector2) -> void:
	match _stato:
		"siede":
			_vel.x = 0.0
			_guarda(d)
			if _attesa <= 0.0 and _vista(d):
				_anima("sveglia")
				Suoni.suona("ruggito", -14.0, 1.8)
		"sveglia":
			_vel.x = 0.0
			_guarda(d)
			if _tempo > 0.45:
				_anima("corsa")
		"corsa":
			if absf(d.x) > 1.2 * U:
				_guarda(d)
			_vel.x = _dir * 6.4 * U
			if _a_terra and (_vuoto_avanti(0.9 * U) or _muro_avanti()):
				_vel.x = 0.0  # non si butta nei baratri: aspetta sull'orlo
				_sprite.pause()
			elif not _sprite.is_playing():
				_sprite.play()
			if d.length() > 15.0 * U:
				_attesa = 0.6
				_anima("siede")
			elif _a_terra and absf(d.x) < 4.2 * U and absf(d.y) < 3.0 * U and _tempo > 0.25:
				_anima("balzo")
				_sprite.pause()
				_morso = false
		"balzo":
			if _tempo < 0.32:  # si raccoglie sulle zampe
				_vel.x = 0.0
				_sprite.offset.x = sin(_tempo * 70.0)
				return
			_sprite.offset.x = 0.0
			if not _sprite.is_playing() and _sprite.frame == 0:
				_sprite.play("balzo")
				_vel = Vector2(_dir * 11.0 * U, -7.0 * U)
				_a_terra = false
				Suoni.suona("morso", -8.0, 1.2)
			elif _a_terra and _tempo > 0.45:
				_vel.x = 0.0
				if _morso:
					_attesa = 0.7
					_anima("atterra")
				else:
					_anima("piantato")
					Suoni.suona("tintinnio", -6.0, 0.6)
					Effetti.scintille(get_parent(), global_position + Vector2(_dir * 28.0, -4), Color(1.0, 0.85, 0.6))
		"atterra":
			_vel.x = 0.0
			if _attesa <= 0.0:
				_anima("corsa")
		"piantato":
			_vel.x = 0.0
			_sprite.offset.x = sin(_tempo * 30.0) * 1.2 if _tempo > 0.5 else 0.0
			if _tempo > PIANTATO:
				_sprite.offset.x = 0.0
				_anima("corsa")


# --- Rana pressa ------------------------------------------------------------------------

func _rana(d: Vector2) -> void:
	match _stato:
		"ferma":
			_vel.x = 0.0
			_guarda(d)
			if _attesa <= 0.0 and _vista(d):
				_anima("carica")
				_arrivo = _punto_di_arrivo(d)
				Suoni.suona("gorgoglio", -8.0, 0.8)
		"carica":
			_sprite.offset.x = sin(_tempo * 60.0) * 1.2
			if _tempo > CARICA:
				_sprite.offset.x = 0.0
				_anima("salto")
				var vy := 15.0 * U
				var volo := 2.0 * vy / GRAVITA
				_vel = Vector2((_arrivo - global_position.x) / volo, -vy)
				_a_terra = false
				Suoni.suona("salto", -6.0, 0.6)
		"salto":
			if _a_terra and _tempo > 0.1:
				_vel.x = 0.0
				_anima("schianto")
				Suoni.suona("colpo_a_terra", -6.0, 0.8)
				Effetti.polvere(get_parent(), global_position)
				Effetti.scuoti(0.3)
				if absf(d.x) < ONDA and absf(d.y) < 12.0 and _nives.is_on_floor():
					_nives.ferisci(danno_contatto, global_position)
		"schianto":
			if _tempo > 0.35:
				_anima("sfiata")
				Suoni.suona("soffione", -14.0, 1.6)
		"sfiata":
			if _tempo > SFIATA:
				_attesa = 0.5
				_anima("ferma")


## Cade su Nives, al massimo a sei unità, ma mai oltre un orlo o un muro.
func _punto_di_arrivo(d: Vector2) -> float:
	var x := 0.0
	var meta := clampf(d.x, -6.0 * U, 6.0 * U)
	while absf(x) < absf(meta) - 1.0:
		var p := global_position + Vector2(x + signf(meta) * 40.0, -20)
		if _raggio(p, p + Vector2(0, 40)).is_empty() or not _raggio(p, p + Vector2(signf(meta) * 14.0, 0)).is_empty():
			break
		x += signf(meta) * minf(14.0, absf(meta) - absf(x))
	return global_position.x + x


func _cadi(delta: float) -> void:
	_vel.y += GRAVITA * delta
	var passo := _vel * delta
	if passo.x != 0.0:
		var c := global_position + Vector2(0, -18)
		if _raggio(c, c + Vector2(passo.x + signf(passo.x) * 24.0, 0)).is_empty():
			global_position.x += passo.x
	var r := _raggio(global_position + Vector2(0, -22), global_position + Vector2(0, maxf(passo.y, 0.0) + 5.0))
	_a_terra = _vel.y >= 0.0 and not r.is_empty()
	if _a_terra:
		global_position.y = r["position"].y
		_vel.y = 0.0
		var sotto: Object = r["collider"]
		if sotto is StaticBody2D and sotto.is_in_group("nastro"):
			global_position.x += sotto.constant_linear_velocity.x * delta
	else:
		global_position.y += passo.y
	if position.y > _origine.y + 30.0 * U:
		queue_free()


# --- Contatti e danni ---------------------------------------------------------------------

func _su_corpo(corpo: Node) -> void:
	if attivo and not scoperta() and corpo.has_method("tocca_nemico"):
		if not corpo.raccolta:
			_morso = true
		corpo.tocca_nemico(self)


func colpisci(danno: int) -> void:
	if not attivo:
		return
	vita -= danno * (2 if scoperta() else 1)
	Suoni.suona("colpo_boss", -12.0, 1.5)
	if vita <= 0:
		_abbatti()
	elif _stato in ["siede", "ferma", "corsa"] and _attesa < 0.0:
		_attesa = 0.25  # si incrina, ma una raffica non lo tiene fermo per sempre
		_lampeggia()
		if _stato == "siede":
			_anima("sveglia")
	else:
		_lampeggia()


func _lampeggia() -> void:
	_sprite.modulate = Color(2.0, 1.9, 1.7)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)


func urto(danno: int) -> void:
	colpisci(danno)


func _abbatti() -> void:
	attivo = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	_sprite.offset.x = 0.0
	queue_redraw()
	if _nives:
		_nives.bersagli_abbattuti += 1
	Partita.punti(Partita.vale(PUNTI[specie]))
	Effetti.testo(get_parent(), global_position + Vector2(0, -44), str(Partita.vale(PUNTI[specie])))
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


func _draw() -> void:
	if specie == "rana" and attivo and _stato in ["carica", "salto"]:
		var p := to_local(Vector2(_arrivo, _suolo_sotto()))
		var k := 0.35 + 0.3 * sin(_tempo * 20.0)
		draw_rect(Rect2(p.x - 26.0, p.y - 3.0, 52.0, 3.0), Color(1.0, 0.45, 0.25, k))


func _suolo_sotto() -> float:
	var r := _raggio(Vector2(_arrivo, global_position.y - 20.0), Vector2(_arrivo, global_position.y + 8.0 * U))
	return global_position.y if r.is_empty() else r["position"].y
