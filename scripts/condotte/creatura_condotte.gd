extends Area2D
## Creature delle Condotte (bioma E, livello 2). Stessa interfaccia delle altre: gruppi "bersaglio" e
## "creatura", colpisci(), urto(), attivo, specie, danno_contatto.
##   Anguilla di tubo: sbuca dalla sua bocca, striscia verso Nives, si ferma e arriccia la coda: la lampadina
##     si accende (preavviso) e una scintilla corre a terra. Si salta.
##   Patella corazzata: su suoli, muri e volte (`posa`: rotazione). Chiusa para i colpi; trema (preavviso), si
##     apre, prende la mira e spara dove Nives era; poi resta aperta un momento.
## L'origine è il punto d'appoggio.

const U := 29.0
const VITA := {"anguilla": 4, "patella": 4}
const PUNTI := {"anguilla": 300, "patella": 300}
const DANNO := {"anguilla": 12.0, "patella": 10.0}

@export var specie := "anguilla"
var vita := 1
var vita_max := 1
var attivo := true
var leggero := false
var danno_contatto := 10.0
var premio := ""
var x_min := -INF  # dove può andare (pixel)
var x_max := INF
var verso := -1.0  # anguilla: da che parte guarda la bocca del tubo
var posa := 0.0  # patella: 0 a terra, PI sulla volta, PI/2 sul lato destro di un muro, -PI/2 sul sinistro
var stato := ""
var _t := 0.0
var _mira := Vector2.LEFT
var _sprite: AnimatedSprite2D
var _forma: CollisionShape2D
var _nives: CharacterBody2D


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("creatura")
	LuceMostri.accendi(self, specie)
	collision_layer = 4
	collision_mask = 2
	vita_max = Partita.vita_mostro(VITA[specie])
	vita = vita_max
	danno_contatto = DANNO[specie]
	leggero = specie == "anguilla"
	Sagoma.segui(self)
	if specie == "anguilla":
		var t := Sprite2D.new()  # la bocca da cui sbuca: resta anche quando l'anguilla se n'è andata
		t.texture = Condotte.tex("tubo_sx")
		t.flip_h = verso > 0.0
		t.position = position + Vector2(-verso * 20.0, -23)
		t.z_index = 1
		get_parent().add_child.call_deferred(t)
		_sprite = Condotte.sprite(self, "anguilla", "esce", 2.0)
		_sprite.speed_scale = Partita.ritmo
		_forma = Condotte.forma(self, Vector2(66, 26), Vector2(0, -14))
		_sprite.visible = false
		stato = "nel_tubo"
	else:
		rotation = posa
		_sprite = Condotte.sprite(self, "patella", "chiusa", 1.0)
		_sprite.speed_scale = Partita.ritmo
		_forma = Condotte.forma(self, Vector2(48, 32), Vector2(0, -16))
		_stato("chiusa")
		_t = randf() * 0.8


func _stato(s: String) -> void:
	stato = s
	_t = 0.0
	if _sprite.sprite_frames.has_animation(s):
		_sprite.play(s)


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	if not attivo:
		return
	_t += delta
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		if _nives == null:
			return
	if specie == "anguilla":
		_anguilla(delta)
	else:
		_patella()
	if attivo:
		for b in get_overlapping_bodies():
			if Sagoma.tocca(self, b):
				_su_corpo(b)


func _dist() -> Vector2:
	return _nives.global_position - global_position


# --- Anguilla di tubo ----------------------------------------------------------------

func _anguilla(delta: float) -> void:
	var d := _dist()
	match stato:
		"nel_tubo":
			if absf(d.x) < 9.0 * U and absf(d.y) < 4.0 * U and d.x * verso > 0.0:
				_stato("esce")
				_sprite.visible = true
				position.x += verso * 50.0
				Suoni.suona("sibilo", -10.0, 0.8)
		"esce":
			if _t > 0.65:
				_stato("striscia")
		"striscia":
			if absf(d.x) > 0.6 * U:
				verso = signf(d.x)
			if absf(d.x) > 3.4 * U:
				position.x = clampf(position.x + verso * 3.2 * U * delta, x_min, x_max)
			if _t > 0.9 and absf(d.x) < 8.5 * U and absf(d.y) < 4.0 * U:
				_stato("carica")
				Suoni.suona("crepitio", -10.0, 1.3)
		"carica":
			if _t > 0.8:
				_stato("scarica")
				_scintilla()
		"scarica":
			if _t > 0.5:
				_stato("striscia")
				_t = -0.7  # un respiro prima della prossima scintilla
	_sprite.flip_h = verso > 0.0


func _scintilla() -> void:
	Suoni.suona("folgore", -10.0, 1.3)
	var s := Scintilla.new()
	s.verso = verso
	s.x_min = x_min - 1.5 * U
	s.x_max = x_max + 1.5 * U
	s.position = position + Vector2(verso * 34.0, 0)
	get_parent().add_child(s)


# --- Patella corazzata -----------------------------------------------------------------

func _patella() -> void:
	var d := _dist() + Vector2(0, -26)
	if stato != "spara":
		_sprite.flip_h = d.rotated(-posa).x > 0.0
	match stato:
		"chiusa":
			if _t > 1.5 and d.length() < 10.5 * U:
				_stato("trema")
				Suoni.suona("tintinnio", -14.0, 0.6)
		"trema":
			if _t > 0.55:
				_stato("apre")
		"apre":
			if _t > 0.35:
				_stato("mira")
		"mira":
			if _t < 0.2:
				_mira = (d - _bocca()).normalized()
			if _t > 0.5:
				_stato("spara")
				_palla()
		"spara":
			if _t > 0.35:
				_stato("aperta")
		"aperta":
			if _t > 1.5:
				_stato("chiusa")


func _bocca() -> Vector2:
	return Vector2(24.0 if _sprite.flip_h else -24.0, -30).rotated(posa)


func _palla() -> void:
	Suoni.suona("sparo_nemico", -7.0, 0.8)
	var p := Palla.new()
	p.velocita = _mira * 7.5 * U
	p.position = position + _bocca()
	get_parent().add_child(p)


# --- Contatti e danni ------------------------------------------------------------------

func _su_corpo(corpo: Node) -> void:
	if attivo and stato != "nel_tubo" and corpo.has_method("tocca_nemico"):
		corpo.tocca_nemico(self)


func guscio_chiuso() -> bool:
	return attivo and stato in ["chiusa", "trema"]


func colpisci(danno: int) -> void:
	if not attivo or stato == "nel_tubo":
		return
	if guscio_chiuso() and not DatiArmi.trapassa:
		Suoni.suona("parata", -14.0)
		return
	vita -= danno
	Suoni.suona("colpo_boss", -12.0, 1.6)
	_sprite.modulate = Color(2.0, 1.9, 1.8)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)
	if vita <= 0:
		_abbatti()


func urto(danno: int) -> void:
	if stato in ["chiusa", "trema"]:  # una mina o un colpo a terra la scoperchiano
		_stato("aperta")
	colpisci(danno)


func _abbatti() -> void:
	attivo = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	_nives = get_tree().get_first_node_in_group("giocatrice")
	if _nives:
		_nives.bersagli_abbattuti += 1
	Partita.punti(Partita.vale(PUNTI[specie]))
	var centro := global_position + Vector2(0, -18).rotated(posa)
	Effetti.testo(get_parent(), centro + Vector2(0, -18), str(Partita.vale(PUNTI[specie])))
	Effetti.esplosione(get_parent(), centro, Color(1.0, 0.7, 0.35), 0.5, "macchina")
	Suoni.suona("abbattuto")
	if premio != "":
		var p: Node2D = load("res://scripts/premio.gd").new()
		p.tipo = premio
		p.position = position + Vector2(0, -16)
		get_parent().add_child.call_deferred(p)
		p.lancia.call_deferred()
	_sprite.play("distruzione")
	var t := create_tween()
	t.tween_interval(0.8)
	t.tween_property(self, "modulate:a", 0.0, 0.5)
	t.tween_callback(queue_free)


## Scintilla che corre sul pavimento. Si salta.
class Scintilla extends Area2D:
	var verso := 1.0
	var x_min := -INF
	var x_max := INF
	var _eta := 0.0

	func _ready() -> void:
		add_to_group("proiettile_nemico")
		collision_layer = 0
		collision_mask = 2
		z_index = 2
		Condotte.forma(self, Vector2(24, 18), Vector2(0, -9))
		var s := Condotte.sprite(self, "scintilla", "scintilla", 1.0)
		s.speed_scale = Partita.ritmo
		s.sprite_frames.set_animation_loop("scintilla", true)
		s.play("scintilla")

	func _physics_process(delta: float) -> void:
		delta = Partita.passo(delta)
		_eta += delta
		position.x += verso * 6.5 * U * delta
		if _eta > 2.6 or position.x < x_min or position.x > x_max:
			queue_free()
			return
		for b in get_overlapping_bodies():
			if b.is_in_group("giocatrice"):
				b.ferisci(11.0, global_position)


## Palla rovente della patella e del Siluro: dritta, oppure ad arco se ha un peso.
class Palla extends Area2D:
	var velocita := Vector2.ZERO
	var peso := 0.0
	var danno := 11.0
	var _eta := 0.0
	var _sprite: AnimatedSprite2D

	func _ready() -> void:
		add_to_group("proiettile_nemico")
		collision_layer = 0
		collision_mask = 1 | 2
		z_index = 2
		Condotte.forma(self, Vector2(10, 10), Vector2.ZERO)
		_sprite = Condotte.sprite(self, "palla", "palla")
		_sprite.speed_scale = Partita.ritmo
		_sprite.offset = Vector2(-8, -8)
		body_entered.connect(_su)

	func _physics_process(delta: float) -> void:
		delta = Partita.passo(delta)
		_eta += delta
		velocita.y += peso * delta
		position += velocita * delta
		_sprite.scale = Vector2.ONE * (1.0 + 0.12 * sin(_eta * 30.0))
		if _eta > 4.0:
			queue_free()

	func _su(corpo: Node) -> void:
		if corpo.is_in_group("giocatrice"):
			corpo.ferisci(danno, global_position)
		elif _eta < 0.1:
			return
		Effetti.scintille(get_parent(), global_position, Color(1.0, 0.55, 0.25))
		queue_free()
