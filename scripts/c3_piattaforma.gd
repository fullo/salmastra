extends StaticBody2D
## Piattaforma di cristallo del Geode: solida solo finché risuona. Spenta è un contorno a puntini
## (si vede dov'è, ma si attraversa); quando il suo diapason suona si forma, poco prima di sparire
## trema (si vede e si sente), poi va in schegge.

const U := 29.0
const PREAVVISO := 1.5  # secondi di tremito prima di sparire
enum { SPENTA, SI_FORMA, SOLIDA, TREMA, SI_ROMPE }

var gruppo := ""
var muta := false  # non c'è un diapason: la fa suonare solo l'Eco
var misura := "grande"  # "grande" (3,5 unità) o "piccola" (2,3)
var _stato := SPENTA
var _resta := 0.0
var _tempo := 0.0
var _t := 0.0
var _tic := 0.0
var _forma: CollisionShape2D
var _sprite: Sprite2D
static var _dati := {}


func _ready() -> void:
	add_to_group("piattaforma_risonante")
	add_to_group("risonante")
	if _dati.is_empty():
		_dati = JSON.parse_string(FileAccess.get_file_as_string("res://assets/c_3_geode/oggetti/oggetti.json"))
	var d: Dictionary = _dati["piattaforme"][misura]
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(d["largo"], 12)
	_forma.shape = r
	_forma.position.y = 6
	_forma.one_way_collision = true
	_forma.one_way_collision_margin = 6.0
	_forma.disabled = true
	add_child(_forma)
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/c_3_geode/oggetti/piattaforma_%s.png" % misura)
	_sprite.region_enabled = true
	_sprite.centered = false
	_sprite.position = Vector2(-_largo() * 0.5, -float(d["piano"]))
	add_child(_sprite)
	_t = randf() * 5.0
	_posa(SPENTA)


func _largo() -> int:
	return int(_sprite.texture.get_width() / 5.0)


func _posa(s: int) -> void:
	_stato = s
	_tempo = 0.0
	_sprite.region_rect = Rect2(s * _largo(), 0, _largo(), _sprite.texture.get_height())


func solida() -> bool:
	return not _forma.disabled


func risuona(quanto := 4.0) -> void:
	_resta = maxf(_resta, quanto if quanto > 0.0 else 4.0)
	if _stato == SPENTA or _stato == SI_ROMPE:
		_posa(SI_FORMA)
		_forma.set_deferred("disabled", false)
	elif _stato == TREMA and _resta > PREAVVISO:
		_posa(SOLIDA)


func _physics_process(delta: float) -> void:
	_t += delta
	_tempo += delta
	_resta = maxf(_resta - delta, 0.0)
	_sprite.offset = Vector2.ZERO
	_sprite.modulate = Color.WHITE
	match _stato:
		SPENTA:
			_sprite.modulate.a = 0.55 + 0.25 * sin(_t * 2.0)
			if muta and Partita.porta("eco") and Partita.livello_arma("eco") >= 2:
				# nessun diapason qui: a chi ha l'Eco i cristalli si fanno notare, gli altri vedono solo dei cristalli spenti
				_sprite.modulate = Color(1.35, 1.25, 1.5, 1.0) if fmod(_t, 2.6) < 0.35 else Color(1, 1, 1, 0.9)
		SI_FORMA:
			if _tempo > 0.14:
				_posa(SOLIDA)
		SOLIDA:
			if _resta <= PREAVVISO:
				_posa(TREMA)
				_tic = 0.0
		TREMA:
			_sprite.offset.x = roundf(sin(_t * 55.0) * 1.2)
			_tic -= delta
			if _tic <= 0.0:
				_tic = 0.35
				Suoni.suona("tintinnio", -16.0, 1.5)
			if _resta <= 0.0:
				_posa(SI_ROMPE)
				_forma.set_deferred("disabled", true)
				Suoni.suona("geode", -12.0, 1.3)
		SI_ROMPE:
			_sprite.offset.y = roundf(40.0 * _tempo * _tempo * 6.0)
			_sprite.modulate.a = 1.0 - _tempo / 0.35
			if _tempo > 0.35:
				_posa(SPENTA)
