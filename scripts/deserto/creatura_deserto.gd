extends Area2D
## Nemici comuni del bioma D (il deserto di vetro), usati da tutti i livelli del bioma.
## Sprite in assets/d_1_deserto/nemici (manifesto animazioni.json, strisce rivolte a sinistra).
## Stessa interfaccia delle altre creature: gruppi "bersaglio" e "creatura", colpisci(), urto(),
## attivo, specie, danno_contatto, premio.
##   Stercorario: spinge una sfera di vetro che gli fa da scudo. Quando vede Nives davanti si impunta
##     (preavviso) e gliela calcia contro; il vento poi la porta dove vuole (vedi sfera_vetro.gd). Da dietro,
##     dall'alto o senza sfera è indifeso. Mine e colpo a terra spaccano la sfera; Nives raccolta ci rimbalza.
##   Locusta di vetro: sta ferma, si raccoglie (preavviso) e salta addosso a Nives. Durante le raffiche si
##     alza in volo e si lascia portare dal vento. Con col_vento = true compare solo con una raffica.
##   Geco specchio: immobile si confonde col vetro. Quando Nives è vicina si illumina, apre la bocca
##     (preavviso) e colpisce con la lingua da lontano; Nives a sfera gliela respinge e lo stordisce.

const U := 29.0
const CARTELLA := "res://assets/d_1_deserto/nemici/"
const SferaVetro := preload("res://scripts/deserto/sfera_vetro.gd")
static var _manifesto := {}
static var _cache := {}

@export var specie := "locusta"
var vita := 4
var vita_max := 4
var attivo := true
var danno_contatto := 12.0
var premio := ""
var verso := -1  # -1 guarda a sinistra (come le tavole), 1 a destra
var raggio_pascolo := 3.0  # stercorario: quanto si allontana dal punto di partenza (unità)
var col_vento := false  # locusta: arriva solo portata da una raffica

var _sprite: AnimatedSprite2D
var _forma: CollisionShape2D
var _scudo: Scudo
var _stato := ""
var _attesa := 0.0
var _ricarica := 0.0
var _t := 0.0
var _vel := Vector2.ZERO
var _origine := Vector2.ZERO
var _nives: Node2D
var _raffiche: Node
var _lingua := 0.0  # lunghezza della lingua, in pixel
var _presa := false  # la lingua ha già colpito in questo assalto

const VITA := {"stercorario": 5, "locusta": 3, "geco": 4}
const PUNTI := {"stercorario": 250, "locusta": 200, "geco": 250}
const DANNO := {"stercorario": 12.0, "locusta": 10.0, "geco": 10.0}
const FORMA := {"stercorario": Vector2(34, 24), "locusta": Vector2(38, 22), "geco": Vector2(40, 20)}
const LINGUA_MAX := 4.3 * U
const BOCCA := Vector2(18, -15)  # del geco, davanti all'origine
const DAVANTI := 16.0  # la sfera dello stercorario sta così avanti; lui altrettanto indietro


## La sfera spinta dallo stercorario: para i colpi finché non si spacca.
class Scudo extends Area2D:
	var padrone: Node2D
	var attivo := false  # le mine non scoppiano da sole contro il vetro
	var danno_contatto := 10.0
	var crepe := 0

	func _ready() -> void:
		add_to_group("bersaglio")
		add_to_group("scudo")
		collision_layer = 4
		collision_mask = 2
		var f := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 16.0
		f.shape = c
		add_child(f)

	func _physics_process(_d: float) -> void:
		for b in get_overlapping_bodies():
			if b.has_method("tocca_nemico"):
				b.tocca_nemico(self)

	func guscio_chiuso() -> bool:
		return true

	func para_la_sfera() -> bool:
		return padrone.ha_sfera()

	func colpisci(d: int) -> void:
		if DatiArmi.trapassa:
			padrone.colpisci(d)
			return
		crepe += d
		Suoni.suona("parata", -10.0, 1.5)
		Effetti.scintille(padrone.get_parent(), global_position, Color(1.0, 0.8, 0.5))
		if crepe >= 14:
			padrone.perde_sfera()

	func urto(_d: int) -> void:
		padrone.perde_sfera()


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("creatura")
	LuceMostri.accendi(self, specie)
	add_to_group("creatura_deserto")
	collision_layer = 4
	collision_mask = 2
	vita_max = Partita.vita_mostro(VITA[specie])
	vita = vita_max
	danno_contatto = DANNO[specie]
	_origine = position
	_sprite = AnimatedSprite2D.new()
	_sprite.speed_scale = Partita.ritmo
	_sprite.sprite_frames = fotogrammi(specie)
	_sprite.offset.y = -float(_carica()[specie]["frame_h"]) * 0.5 + 1.0  # ruota sui piedi
	add_child(_sprite)
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = FORMA[specie]
	_forma.shape = r
	_forma.position.y = -r.size.y * 0.5
	add_child(_forma)
	Sagoma.segui(self)
	_t = randf() * 4.0
	match specie:
		"stercorario":
			_scudo = Scudo.new()
			_scudo.padrone = self
			add_child(_scudo)
			_anima("spinge")
			_ricarica = 0.6
		"locusta":
			_anima("ferma")
			if col_vento:
				_nascondi(true)
		"geco":
			_anima("nascosto")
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


func ha_sfera() -> bool:
	return is_instance_valid(_scudo) and not _scudo.is_queued_for_deletion()


func _anima(nome: String) -> void:
	_stato = nome
	_sprite.play(nome)


func _finita() -> bool:
	return not _sprite.is_playing()


func _gira() -> void:
	_sprite.flip_h = verso > 0
	if specie == "stercorario":
		var con_sfera := ha_sfera()
		if con_sfera:
			_scudo.position = Vector2(verso * DAVANTI, -17)
		_forma.position.x = -verso * DAVANTI if con_sfera else 0.0


func _verso_nives() -> void:
	verso = 1 if _nives.global_position.x > global_position.x else -1
	_gira()


func _nascondi(si: bool) -> void:
	visible = not si
	set_deferred("monitorable", not si)
	set_deferred("monitoring", not si)
	if si:
		_stato = "attesa"


func _vento() -> float:
	return _raffiche.vento_in(global_position) if _raffiche else 0.0


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_t += delta
	_attesa -= delta
	_ricarica -= delta
	if not attivo:
		return
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		_raffiche = get_tree().get_first_node_in_group("raffiche")
		if _nives == null:
			return
	# fuori schermo dorme, così i livelli lunghi restano leggeri
	if absf(_nives.global_position.x - global_position.x) > 26.0 * U:
		return
	match specie:
		"stercorario":
			_stercorario(delta)
		"locusta":
			_locusta(delta)
		"geco":
			_geco(delta)
	if monitoring and _stato != "attesa" and _stato != "nascosto":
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
	var largo := (1.3 if ha_sfera() else 0.9) * U
	if not _raggio(Vector2(global_position.x, y - 0.75 * U), Vector2(global_position.x + lato * largo, y - 0.75 * U)).is_empty():
		return false
	var nx := global_position.x + dx
	var s := _raggio(Vector2(nx + lato * largo * 0.7, y - 0.9 * U), Vector2(nx + lato * largo * 0.7, y + 1.2 * U))
	var qui := _raggio(Vector2(nx, y - 0.9 * U), Vector2(nx, y + 1.2 * U))
	if s.is_empty() or qui.is_empty():
		return false
	global_position = Vector2(nx, qui["position"].y)
	var n: Vector2 = qui["normal"]
	_sprite.rotation = lerp_angle(_sprite.rotation, atan2(n.x, -n.y), 0.2)
	return true


## Il corpo avanza solo in una parte dei fotogrammi del passo, così le zampe non strisciano.
func _pascola(delta: float, velocita: float) -> void:
	var peso := 1.7 if _sprite.frame % 3 != 0 else 0.3
	var fuori := (global_position.x - _origine.x) * verso > raggio_pascolo * U
	if fuori or not _passo(verso * velocita * peso * U * delta):
		verso = -verso
		_gira()


func _cade_o_poggia(delta: float) -> bool:
	if not _raggio(global_position + Vector2(0, -12), global_position + Vector2(0, 5)).is_empty():
		return false
	_vola(Vector2(0, _vel.y), delta)
	return true


## Moto balistico: ritorna true quando atterra.
func _vola(v: Vector2, delta: float, gravita := 30.0) -> bool:
	_vel = v
	_vel.y = minf(_vel.y + gravita * U * delta, 20.0 * U)
	var passo := _vel * delta
	if _vel.x != 0.0 and not _raggio(global_position + Vector2(0, -16), global_position + Vector2(signf(_vel.x) * 20.0 + passo.x, -16)).is_empty():
		passo.x = 0.0
		_vel.x = 0.0
	if _vel.y < 0.0 and not _raggio(global_position + Vector2(0, -20), global_position + Vector2(0, -30 + passo.y)).is_empty():
		_vel.y = 0.0
		passo.y = 0.0
	if _vel.y > 0.0:
		var s := _raggio(global_position + Vector2(passo.x, -14), global_position + passo + Vector2(0, 2))
		if not s.is_empty():
			global_position = Vector2(global_position.x + passo.x, s["position"].y)
			_vel = Vector2.ZERO
			return true
	global_position += passo
	if global_position.y > _origine.y + 30.0 * U:
		queue_free()
	return false


# --- Stercorario ------------------------------------------------------------------------

func _stercorario(delta: float) -> void:
	if _cade_o_poggia(delta):
		return
	var d := _nives.global_position - global_position
	match _stato:
		"spinge":
			_pascola(delta, 1.1)
			if _ricarica <= 0.0 and absf(d.x) < 9.0 * U and absf(d.y) < 3.0 * U:
				if d.x * verso > 1.2 * U:
					_anima("calcio")
					_sprite.pause()
					_attesa = 0.6
					Suoni.suona("sgretola", -14.0, 1.6)
				elif d.x * verso < -1.5 * U:
					_ricarica = 1.1  # si gira piano: è il momento di prenderlo alle spalle
					_verso_nives()
		"calcio":
			# si impunta e trema, poi alza la sfera e la scaglia
			if _attesa > 0.0:
				_sprite.frame = int(_t * 8.0) % 2
				_sprite.position.x = roundf(sin(_t * 50.0))
			elif ha_sfera():
				_sprite.position.x = 0.0
				_sprite.frame = 3
				_calcia()
				_attesa = -0.01
			elif _attesa < -0.25:
				_senza_sfera()
		"cammina":
			_pascola(delta, 1.6)
		"colpito":
			if _finita():
				_anima("spinge" if ha_sfera() else "cammina")


func _calcia() -> void:
	var s := SferaVetro.new()
	s.padrone = self
	s.position = position + _scudo.position + Vector2(verso * 4.0, -6.0)
	s.velocity = Vector2(verso * 8.5 * U, -3.0 * U)
	get_parent().add_child(s)
	Suoni.suona("colpo_a_terra", -10.0, 1.5)
	_scudo.queue_free()


## La sfera non c'è più: lo sprite (con la sfera disegnata) torna al solo scarabeo, nello stesso posto.
func _senza_sfera() -> void:
	position.x -= verso * DAVANTI
	_anima("cammina")
	_gira()


func perde_sfera() -> void:
	if not ha_sfera():
		return
	SferaVetro.spacca(get_parent(), _scudo.global_position)
	_scudo.queue_free()
	_sprite.position.x = 0.0
	_senza_sfera()


# --- Locusta di vetro ---------------------------------------------------------------------

func _locusta(delta: float) -> void:
	var d := _nives.global_position - global_position
	var v := _vento()
	if _stato in ["ferma", "carica", "colpito"] and _cade_o_poggia(delta):
		return
	match _stato:
		"attesa":
			# entra dal lato da cui soffia il vento, poco sopra la testa di Nives
			if _raffiche and _raffiche.intensita > 0.5 and absf(_nives.global_position.x - _origine.x) < 9.0 * U and _raffiche.zona_in(_origine.x) >= 0:
				_nascondi(false)
				verso = int(_raffiche.verso)
				global_position = _nives.global_position + Vector2(-verso * 12.0 * U, -3.4 * U)
				_decolla()
		"ferma":
			if absf(d.x) < 11.0 * U:
				_verso_nives()
			if absf(v) > 0.4 * _raffiche.FORZA if _raffiche else false:
				verso = 1 if v > 0.0 else -1
				_decolla()
			elif _ricarica <= 0.0 and absf(d.x) < 7.5 * U and absf(d.y) < 4.0 * U:
				_anima("carica")
				_attesa = 0.45
				Suoni.suona("locusta", -10.0)
		"carica":
			if _attesa <= 0.0:
				_sprite.rotation = 0.0
				_anima("salta")
				_sprite.pause()
				_vel = Vector2(clampf(d.x / 0.75, -7.0 * U, 7.0 * U), -10.5 * U)
		"salta":
			# le pose seguono l'arco; il vento la sposta mentre è in aria
			_sprite.frame = 1 if _vel.y < -4.0 * U else (0 if _vel.y < 2.0 * U else 3)
			if _vola(_vel + Vector2(v * 0.5 * delta, 0), delta):
				_posa()
		"vola":
			var forte: bool = absf(v) > 0.2 * _raffiche.FORZA
			if forte:
				_attesa = 0.5
			# si abbassa verso la testa di Nives, ma non insegue all'indietro
			var alto := _nives.global_position.y - 1.0 * U + sin(_t * 5.0) * 0.5 * U
			_vel.x = lerpf(_vel.x, verso * (6.5 if forte else 3.0) * U, delta * 3.0)
			_vel.y = lerpf(_vel.y, clampf((alto - global_position.y) * 1.6, -3.0 * U, 2.6 * U), delta * 4.0)
			if not _raggio(global_position + Vector2(0, -14), global_position + Vector2(verso * 26.0, -14)).is_empty():
				_attesa = 0.0
			elif _vel.y > 0.0 and not _raggio(global_position + Vector2(0, -10), global_position + Vector2(0, 8)).is_empty():
				_vel.y = -1.5 * U
			global_position += _vel * delta
			if _attesa <= 0.0:
				_anima("plana")
			elif absf(d.x) > 16.0 * U and d.x * verso < 0.0:
				if col_vento:
					position = _origine
					_nascondi(true)
				else:
					_anima("plana")
		"plana":
			if _vola(Vector2(move_toward(_vel.x, 0.0, 4.0 * U * delta), minf(_vel.y, 5.0 * U)), delta, 12.0):
				_posa()
		"colpito":
			if _finita():
				_anima("ferma")


func _decolla() -> void:
	_gira()
	_anima("vola")
	_vel = Vector2(verso * 5.0 * U, -3.0 * U)
	_attesa = 0.8
	Suoni.suona("locusta", -8.0, 0.8)


func _posa() -> void:
	_anima("ferma")
	_ricarica = 1.2
	_origine.y = global_position.y


# --- Geco specchio ---------------------------------------------------------------------------

func _geco(delta: float) -> void:
	if _cade_o_poggia(delta):
		return
	var d := _nives.global_position - global_position
	var a_tiro := absf(d.x) < LINGUA_MAX + 0.6 * U and absf(d.y) < 2.2 * U
	match _stato:
		"nascosto":
			_sprite.self_modulate = Color(1.15, 0.95, 0.95, 0.8)
			if a_tiro:
				_verso_nives()
				_sprite.self_modulate = Color.WHITE
				_anima("rivelato")
				Suoni.suona("geco", -10.0)
		"rivelato":
			if _finita():
				_assalto()
		"lingua":
			_lingua_scatta(delta, d)
		"cammina":
			if absf(d.x) > 0.8 * U:
				_verso_nives()
				_passo(verso * 1.8 * U * delta)
			if _ricarica <= 0.0 and a_tiro:
				_verso_nives()
				_assalto()
			elif absf(d.x) > 10.0 * U:
				_anima("nascosto")
		"stordito":
			if _attesa <= 0.0:
				_anima("cammina")
				_ricarica = 0.5
		"colpito":
			if _finita():
				_anima("cammina")
	queue_redraw()


func _assalto() -> void:
	_anima("lingua")
	_sprite.pause()
	_sprite.frame = 0
	_attesa = 0.5
	_lingua = 0.0
	_presa = false


## Mezzo secondo a bocca aperta, poi la lingua scatta, resta tesa un attimo e rientra.
func _lingua_scatta(delta: float, d: Vector2) -> void:
	if _attesa > 0.0:
		return
	if _sprite.frame == 0:
		_sprite.frame = 4
		Suoni.suona("lingua", -6.0)
	var t := -_attesa
	_lingua = LINGUA_MAX * clampf(t / 0.14, 0.0, 1.0) if t < 0.26 else maxf(_lingua - 22.0 * U * delta, 0.0)
	if not _presa and _lingua > 0.0 and t < 0.3:
		var da := global_position + Vector2(BOCCA.x * verso, BOCCA.y)
		var x := (_nives.global_position.x - da.x) * verso
		var alta := 32.0 if _nives.raccolta or _nives.accovacciata else 56.0
		if x > -8.0 and x < _lingua + 10.0 and da.y < _nives.global_position.y and da.y > _nives.global_position.y - alta:
			_presa = true
			if _nives.raccolta:
				Suoni.suona("parata", -6.0)  # le scaglie la respingono: resta stordito
				_lingua = 0.0
				_stordisci()
				return
			_nives.ferisci(12.0, global_position)
	if t > 0.26 and _lingua <= 0.0:
		_anima("cammina")
		_ricarica = 1.3


func _stordisci() -> void:
	_stato = "stordito"
	_sprite.play("colpito")
	_attesa = 1.6


func _draw() -> void:
	if specie != "geco" or _lingua <= 2.0:
		return
	var da := Vector2(BOCCA.x * verso, BOCCA.y)
	var a := da + Vector2(verso * _lingua, 0)
	draw_line(da, a, Color(0.36, 0.12, 0.2), 5.0)
	draw_line(da, a, Color(0.93, 0.5, 0.56), 3.0)
	draw_circle(a, 5.0, Color(0.36, 0.12, 0.2))
	draw_circle(a, 3.8, Color(1.0, 0.62, 0.64))


# --- Contatti e danni --------------------------------------------------------------------------

func _su_corpo(corpo: Node) -> void:
	if attivo and corpo.has_method("tocca_nemico"):
		corpo.tocca_nemico(self)


func colpisci(danno: int) -> void:
	if attivo and _stato != "attesa":
		_ferisci(danno)


## Nives a sfera rimbalza sul vetro che lui spinge; alle spalle invece è scoperto.
func para_la_sfera() -> bool:
	return specie == "stercorario" and ha_sfera() and _nives != null \
			and (_nives.global_position.x - global_position.x) * verso > 0.0


## Colpo a terra, mine e sfere di vetro.
func urto(danno: int) -> void:
	perde_sfera()
	colpisci(danno)


func _ferisci(danno: int) -> void:
	vita -= danno
	Suoni.suona("colpo_boss", -12.0, 1.6)
	if vita <= 0:
		_abbatti()
		return
	# chi sta attaccando o è in aria non si interrompe: lampeggia soltanto
	if _stato in ["ferma", "cammina"] and specie != "stercorario" or _stato == "nascosto" or specie == "stercorario" and _stato == "cammina":
		_sprite.self_modulate = Color.WHITE
		_anima("colpito")
	else:
		_sprite.modulate = Color(2.0, 1.9, 1.8)
		create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)


func _abbatti() -> void:
	perde_sfera()
	attivo = false
	_lingua = 0.0
	queue_redraw()
	remove_from_group("bersaglio")
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if _nives:
		_nives.bersagli_abbattuti += 1
	Partita.punti(Partita.vale(PUNTI[specie]))
	Effetti.testo(get_parent(), global_position + Vector2(0, -40), str(Partita.vale(PUNTI[specie])))
	Suoni.suona("vetro_rotto", -4.0, 1.2)
	if premio != "":
		var p: Node2D = load("res://scripts/premio.gd").new()
		p.tipo = premio
		p.position = position + Vector2(0, -30)
		get_parent().add_child.call_deferred(p)
		p.lancia.call_deferred()
	_sprite.self_modulate = Color.WHITE
	_sprite.position.x = 0.0
	_anima("distruzione")
	await _sprite.animation_finished
	queue_free()
