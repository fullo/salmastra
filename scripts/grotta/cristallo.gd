extends Area2D
## Cristallo risonante: spento è quasi invisibile al buio. Colpito da un'arma, o raggiunto dall'Eco, suona
## e fa luce per qualche secondo. Il suono è un rumore: i grilli ciechi ci saltano sopra.

const U := 29.0
const DURATA := 9.0
const LUCE := 125.0

@export var durata := DURATA
var attivo := false  # le mine non esplodono contro un cristallo
var acceso := 0.0  # secondi di luce che restano
var _t := 0.0
var _lampo := 0.0
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("risonante")
	collision_layer = 4
	collision_mask = 0
	z_index = -1
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(28, 34)
	f.shape = r
	f.position.y = -17
	add_child(f)
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/c_1_grotta/oggetti/cristallo.png")
	_sprite.hframes = 4
	_sprite.offset.y = -_sprite.texture.get_height() * 0.5 + 2
	add_child(_sprite)


func colpisci(_danno: int) -> void:
	risuona()


func risuona() -> void:
	var era_acceso := acceso > durata - 0.4
	acceso = durata
	if era_acceso:
		return  # una raffica non fa suonare il cristallo a ogni scheggia
	_lampo = 0.12
	add_to_group("luce")
	Rumori.fai(global_position)
	Suoni.suona("cristallo", -5.0)
	Effetti.scintille(get_parent(), global_position + Vector2(0, -22), Color(0.88, 0.75, 1.0))


func _process(delta: float) -> void:
	_t += delta
	_lampo -= delta
	if acceso <= 0.0:
		return
	acceso -= delta
	# negli ultimi due secondi la luce si restringe e trema: avverte che sta per spegnersi
	var k := clampf(acceso / 2.0, 0.0, 1.0)
	set_meta("raggio", LUCE * (0.35 + 0.65 * k) + 4.0 * sin(_t * 7.0))
	set_meta("intensita", 0.95)
	_sprite.frame = 1 if _lampo > 0.0 else (2 if acceso > 1.2 else 3)
	Vista.ridisegna(self)
	if acceso <= 0.0:
		remove_from_group("luce")
		_sprite.frame = 0


func _draw() -> void:
	if acceso > 0.0:
		draw_circle(Vector2(0, -18), 25.0 + 2.0 * sin(_t * 7.0), Color(0.75, 0.55, 1.0, 0.16 * clampf(acceso, 0.0, 1.0)))
