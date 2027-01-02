extends Area2D
## Masso che rotola giù per i pendii della montagna (frane del livello e massi della Testuggine).
## Segue il terreno con un raggio verso il basso: in discesa accelera, in salita rallenta e si
## ferma; contro un muro o oltre un orlo si sgretola. Ferisce Nives anche a sfera (è un pericolo,
## non un nemico da travolgere): si salta, oppure lo si spacca a colpi (i piccoli con pochi colpi).

const U := 29.0
const TEX := {"grande": "masso_grande_1", "medio": "masso_medio_1", "piccolo": "masso_piccolo_1"}
const RAGGIO := {"grande": 0.75, "medio": 0.55, "piccolo": 0.38}
const VITA := {"grande": 10, "medio": 5, "piccolo": 2}

var misura := "medio"
var velocita := -4.0 * U  # orizzontale, in pixel al secondo (negativa: verso sinistra)
var danno := 14.0
var durata := 9.0
var cade := true  # parte in aria (cade da un mucchio o dal guscio)
var vita := 5
var _vy := 0.0
var _sprite: Sprite2D
var _r := 0.0
var _finito := false


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("proiettile_nemico")  # il Lampo del faro li cancella
	add_to_group("masso")
	collision_layer = 4
	collision_mask = 2
	_r = RAGGIO[misura] * U
	vita = VITA[misura]
	var f := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = _r * 0.85
	f.shape = c
	f.position.y = -_r
	add_child(f)
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/b_1_montagna/oggetti/%s.png" % TEX[misura])
	var lato := float(maxi(_sprite.texture.get_width(), _sprite.texture.get_height()))
	_sprite.scale = Vector2.ONE * (2.0 * _r / lato)
	_sprite.position.y = -_r
	add_child(_sprite)
	body_entered.connect(_su_corpo)


func _suolo(da_y: float, fino: float) -> Variant:
	var q := PhysicsRayQueryParameters2D.create(Vector2(global_position.x, da_y - 0.6 * U), Vector2(global_position.x, da_y + fino), 1)
	var r := get_world_2d().direct_space_state.intersect_ray(q)
	return r if not r.is_empty() else null


func _muro(lato: float) -> bool:
	var y := global_position.y - _r
	var q := PhysicsRayQueryParameters2D.create(Vector2(global_position.x, y), Vector2(global_position.x + lato * (_r + 3.0), y), 1)
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _physics_process(delta: float) -> void:
	if _finito:
		return
	durata -= delta
	var s = _suolo(global_position.y, maxf(_vy * delta, 0.0) + 3.0)
	if s == null:
		_vy = minf(_vy + 30.0 * U * delta, 20.0 * U)
		global_position.y += _vy * delta
	else:
		if _vy > 8.0 * U:
			Effetti.scuoti(0.12)
			Suoni.suona("sgretola", -14.0, 0.7)
		_vy = 0.0
		global_position.y = s["position"].y
		var n: Vector2 = s["normal"]
		velocita += n.x * 20.0 * U * delta  # il pendio lo spinge a valle
		if absf(n.x) < 0.05:
			velocita = move_toward(velocita, 0.0, 1.5 * U * delta)
		velocita = clampf(velocita, -12.0 * U, 12.0 * U)
	if absf(velocita) > 1.0 and _muro(signf(velocita)):
		_sgretola()
		return
	global_position.x += velocita * delta
	_sprite.rotation += velocita * delta / _r
	if durata <= 0.0 or (s != null and absf(velocita) < 0.3 * U) or global_position.y > 60.0 * U:
		_sgretola()
	for b in get_overlapping_bodies():
		_su_corpo(b)


func _su_corpo(corpo: Node) -> void:
	if not _finito and corpo.is_in_group("giocatrice"):
		corpo.ferisci(danno, global_position + Vector2(0, -_r))


func colpisci(d: int) -> void:
	vita -= d
	_sprite.modulate = Color(2.0, 1.9, 1.9)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.1)
	if vita <= 0:
		Partita.punti(50)
		_sgretola()


func urto(d: int) -> void:
	colpisci(d)


func _sgretola() -> void:
	if _finito:
		return
	_finito = true
	Effetti.scintille(get_parent(), global_position + Vector2(0, -_r), Color(0.78, 0.66, 0.5))
	Suoni.suona("sgretola", -10.0)
	queue_free()
