extends Area2D
## Creature del Bosco dei Fulmini (bioma D, livello 2). Stessa interfaccia delle altre: gruppi
## "bersaglio" e "creatura", colpisci(), urto(), attivo, specie, danno_contatto.
##   Istrice: passeggia; vista Nives si ferma, accende gli aculei (preavviso) e ne scaglia tre ad arco,
##     uno corto, uno su di lei, uno lungo. Poi resta spelato per un po': è il momento di avvicinarsi.
##   Lucciola: a coppie (`compagna`) tendono un arco elettrico, a intervalli. Abbattuta una, si spegne.
##   Tarantola: chiusa nel suo tubo para tutto; quando Nives è vicina il coperchio si alza (preavviso),
##     balza fuori e la insegue.
## L'origine è a terra, tranne per la lucciola (il centro del corpo).

const U := 29.0
const VITA := {"istrice": 5, "lucciola": 2, "tarantola": 3}
const PUNTI := {"istrice": 300, "lucciola": 200, "tarantola": 300}
const DANNO := {"istrice": 12.0, "lucciola": 10.0, "tarantola": 12.0}

@export var specie := "istrice"
var vita := 1
var vita_max := 1
var attivo := true
var danno_contatto := 10.0
var premio := ""
var x_min := -INF  # dove può andare (pixel)
var x_max := INF
var compagna: Node2D
var guida := false  # lucciola: la prima della coppia comanda l'arco
var scarto := 0.0
var stato := ""
var verso := -1.0
var _t := 0.0
var _lanciati := false
var _vel := Vector2.ZERO
var _suolo := 0.0
var _casa := Vector2.ZERO
var _onda := randf() * TAU
var _sprite: AnimatedSprite2D
var _tubo: AnimatedSprite2D
var _forma: CollisionShape2D
var _arco: Node2D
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
	_casa = position
	_suolo = position.y
	Sagoma.segui(self)
	match specie:
		"istrice":
			_sprite = Folgoriti.sprite(self, "istrice", "cammina", 2.0)
			Passo.lega(_sprite, "istrice")
			_sprite.speed_scale = Partita.ritmo
			_forma = Folgoriti.forma(self, Vector2(50, 36), Vector2(0, -18))
			_stato("cammina")
		"lucciola":
			_sprite = Folgoriti.sprite(self, "lucciola", "vola")
			_sprite.speed_scale = Partita.ritmo
			_sprite.offset = Vector2(-38, -24)
			_forma = Folgoriti.forma(self, Vector2(32, 28), Vector2(2, 0))
			_stato("vola")
			_t = scarto
		"tarantola":
			_tubo = Folgoriti.sprite(get_parent(), "tubo", "spia", 1.0)
			_tubo.speed_scale = Partita.ritmo
			_tubo.position = position
			_tubo.z_index = -1
			_sprite = Folgoriti.sprite(self, "tarantola", "corre", 2.0)
			Passo.lega(_sprite, "tarantola")
			_sprite.speed_scale = Partita.ritmo
			_sprite.visible = false
			_forma = Folgoriti.forma(self, Vector2(36, 40), Vector2(0, -20))
			stato = "chiusa"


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
	match specie:
		"istrice": _istrice(delta)
		"lucciola": _lucciola(delta)
		"tarantola": _tarantola(delta)
	if attivo:
		for b in get_overlapping_bodies():
			if Sagoma.tocca(self, b):
				_su_corpo(b)


func _dist() -> Vector2:
	return _nives.global_position - global_position


func _cammina(vel: float, delta: float) -> void:
	position.x += verso * vel * delta
	if position.x < x_min:
		position.x = x_min
		verso = 1.0
	elif position.x > x_max:
		position.x = x_max
		verso = -1.0


# --- Istrice ------------------------------------------------------------------------

func _istrice(delta: float) -> void:
	var d := _dist()
	match stato:
		"cammina":
			_cammina(1.4 * U, delta)
			if _t > 0.9 and absf(d.x) < 9.5 * U and absf(d.x) > 1.5 * U and absf(d.y) < 4.5 * U:
				verso = signf(d.x)
				_stato("carica")
				Suoni.suona("crepitio", -12.0, 1.4)
		"carica":
			if _t > 0.8:
				_stato("lancia")
				_lancia(d)
		"lancia":
			if _t > 0.35:
				_stato("nudo")
		"nudo":
			_cammina(2.0 * U if _t > 0.6 else 0.0, delta)
			if _t > 2.4:
				_stato("cammina")
	_sprite.flip_h = verso > 0.0


func _lancia(d: Vector2) -> void:
	Suoni.suona("aculei", -5.0)
	for k: float in [0.62, 1.0, 1.38]:
		var a := Aculeo.new()
		var volo := 0.85 + 0.12 * k
		a.position = position + Vector2(verso * 10.0, -34)
		a.vel = Vector2(clampf(d.x * k / volo, -13.0 * U, 13.0 * U), (d.y + 16.0) / volo - 0.5 * Aculeo.PESO * volo)
		get_parent().add_child(a)


# --- Lucciola -----------------------------------------------------------------------

func _coppia_viva() -> bool:
	return is_instance_valid(compagna) and compagna.attivo


func _lucciola(_delta: float) -> void:
	_onda += _delta * 2.6
	position = _casa + Vector2(sin(_onda * 0.6) * 3.0, sin(_onda) * 4.0)
	if _coppia_viva() and absf(compagna.global_position.x - global_position.x) > 20.0:
		_sprite.flip_h = compagna.global_position.x > global_position.x
	else:
		_sprite.flip_h = _dist().x > 0.0
	if not _coppia_viva():
		_spegni_arco()
		if stato != "vola":
			_stato("vola")
		return
	if not guida:
		if stato != compagna.stato:
			_stato(compagna.stato)
		return
	match stato:
		"vola":
			if _t > 1.7:
				_stato("carica")
				if Folgoriti.vicina(self):
					Suoni.suona("crepitio", -14.0, 1.2)
		"carica":
			if _t > 0.75:
				_stato("arco")
				_arco = Folgoriti.Arco.new()
				get_parent().add_child(_arco)
		"arco":
			if is_instance_valid(_arco):
				_arco.da = global_position
				_arco.a = compagna.global_position
				_ferisci_con_arco()
			if _t > 1.7:
				_spegni_arco()
				_stato("vola")


func _ferisci_con_arco() -> void:
	var p := _nives.global_position
	var alto := 30.0 if _nives.raccolta or _nives.accovacciata else 48.0
	var q := Geometry2D.get_closest_points_between_segments(p + Vector2(0, -8), p + Vector2(0, -alto), _arco.da, _arco.a)
	if q[0].distance_to(q[1]) < 15.0:
		_nives.ferisci(12.0, q[1])


func _spegni_arco() -> void:
	if is_instance_valid(_arco):
		_arco.queue_free()
	_arco = null


# --- Tarantola ----------------------------------------------------------------------

func _tarantola(delta: float) -> void:
	var d := _dist()
	match stato:
		"chiusa":
			if absf(d.x) < 4.6 * U and absf(d.y) < 3.0 * U:
				_stato("spia")
				_tubo.play("spia")
				Suoni.suona("tessitore", -10.0, 1.5)
		"spia":
			if _t > 0.75:
				_stato("balza")
				_tubo.play("aperto")
				_tubo.modulate = Color(0.85, 0.8, 0.84)
				_sprite.visible = true
				_sprite.play("corre")
				(_forma.shape as RectangleShape2D).size = Vector2(44, 24)
				_forma.position.y = -13.0
				verso = signf(d.x) if d.x != 0.0 else -1.0
				position.y = _suolo - 30.0
				_vel = Vector2(clampf(d.x / 0.62, -8.5 * U, 8.5 * U), -8.0 * U)
				Suoni.suona("stridio", -8.0, 1.6)
		"balza":
			_vel.y += 27.0 * U * delta
			position += _vel * delta
			position.x = clampf(position.x, x_min, x_max)
			_sprite.rotation = clampf(_vel.y / (30.0 * U), -0.4, 0.4) * verso
			if position.y >= _suolo:
				position.y = _suolo
				_sprite.rotation = 0.0
				_stato("posa")
		"posa":  # atterrata: un attimo ferma, poi corre
			_sprite.stop()
			if _t > 0.45:
				_stato("corre")
				verso = signf(d.x) if d.x != 0.0 else verso
		"corre":
			_cammina(4.6 * U, delta)
			if absf(d.x) > 2.5 * U and signf(d.x) != verso and _t > 0.7:
				_stato("posa")
	_sprite.flip_h = verso > 0.0


# --- Contatti e danni ------------------------------------------------------------------

func _su_corpo(corpo: Node) -> void:
	if attivo and not stato in ["chiusa", "spia"] and corpo.has_method("tocca_nemico"):
		corpo.tocca_nemico(self)


func guscio_chiuso() -> bool:
	return attivo and stato == "chiusa"


func colpisci(danno: int) -> void:
	if not attivo:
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
	if stato == "chiusa":  # una mina o un colpo a terra rompono il tubo
		stato = "spia"
	colpisci(danno)


func _abbatti() -> void:
	attivo = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	_spegni_arco()
	_nives = get_tree().get_first_node_in_group("giocatrice")
	if _nives:
		_nives.bersagli_abbattuti += 1
	Partita.punti(Partita.vale(PUNTI[specie]))
	var centro := global_position + Vector2(0, 0 if specie == "lucciola" else -18)
	Effetti.testo(get_parent(), centro + Vector2(0, -18), str(Partita.vale(PUNTI[specie])))
	Effetti.esplosione(get_parent(), centro, Color(1.0, 0.75, 0.4), 0.5)
	Suoni.suona("abbattuto")
	if premio != "":
		var p: Node2D = load("res://scripts/premio.gd").new()
		p.tipo = premio
		p.position = position + Vector2(0, -16)
		get_parent().add_child.call_deferred(p)
		p.lancia.call_deferred()
	_sprite.rotation = 0.0
	if _tubo and not _sprite.visible:
		_tubo.play("rotto")
		_tubo.offset.x = -33.0
	else:
		_sprite.play("distruzione")
	var t := create_tween()
	t.tween_interval(0.8)
	t.tween_property(self, "modulate:a", 0.0, 0.5)
	t.tween_callback(queue_free)


## Aculeo acceso: vola ad arco e si spezza contro il terreno.
class Aculeo extends Area2D:
	const PESO := 24.0 * U
	var vel := Vector2.ZERO
	var _eta := 0.0
	var _sprite: AnimatedSprite2D

	func _ready() -> void:
		add_to_group("proiettile_nemico")
		collision_layer = 0
		collision_mask = 1 | 2
		z_index = 2
		Folgoriti.forma(self, Vector2(10, 8), Vector2.ZERO)
		_sprite = Folgoriti.sprite(self, "aculeo", "aculeo")
		_sprite.speed_scale = Partita.ritmo
		_sprite.offset = Vector2(-16, -4)
		body_entered.connect(_su)

	func _physics_process(delta: float) -> void:
		delta = Partita.passo(delta)
		_eta += delta
		vel.y += PESO * delta
		position += vel * delta
		_sprite.rotation = vel.angle() + PI
		if _eta > 4.0:
			queue_free()

	func _su(corpo: Node) -> void:
		if corpo.is_in_group("giocatrice"):
			corpo.ferisci(11.0, global_position)
		elif _eta < 0.08:
			return
		Effetti.scintille(get_parent(), global_position, Color(1.0, 0.75, 0.35))
		queue_free()
