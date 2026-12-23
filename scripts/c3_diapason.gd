extends Area2D
## Diapason di cristallo del Geode: colpito da un'arma qualsiasi (o da un colpo a terra, una mina, un
## raggio deviato dagli specchi, l'onda di una Campana, l'Eco) risuona, e finché risuona le piattaforme
## del suo gruppo sono solide. L'arco sopra il cristallo mostra quanto tempo resta.

const U := 29.0

var gruppo := ""
var durata := 6.0
var attivo := true  # come le creature: i colpi lo vedono come bersaglio
var _resta := 0.0
var _t := 0.0
var _silenzio := 0.0
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("risonante")
	add_to_group("diapason")
	collision_layer = 4
	collision_mask = 0
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(34, 70)
	f.shape = r
	f.position.y = -40
	add_child(f)
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/c3/oggetti/diapason.png")
	_sprite.region_enabled = true
	_sprite.region_rect = Rect2(Vector2.ZERO, _misura())
	_sprite.offset.y = -_misura().y * 0.5 + 1.0
	add_child(_sprite)


func _misura() -> Vector2:
	var t := _sprite.texture
	return Vector2(int(t.get_width() / 3.0), t.get_height())


func _physics_process(delta: float) -> void:
	_t += delta
	_silenzio -= delta
	_resta = maxf(_resta - delta, 0.0)
	var posa := 0
	if _resta > 0.0:
		posa = 2 if int(_t * 10.0) % 2 == 0 else 1
	_sprite.region_rect.position.x = posa * _misura().x
	# spento è di cristallo scuro: schiarito, si stacca dal fondale
	_sprite.modulate = Color.WHITE if posa > 0 else Color(2.1, 1.85, 2.3)
	queue_redraw()


func suona_ora() -> bool:
	return _resta > 0.0


func colpisci(_danno: int) -> void:
	risuona()


func urto(_danno: int) -> void:
	risuona()


func risuona(_quanto := 0.0) -> void:
	_resta = durata
	if _silenzio <= 0.0:
		_silenzio = 0.5
		Suoni.suona("tintinnio", 0.0, 0.7)
		rumore(global_position)
		Effetti.scintille(get_parent(), global_position + Vector2(0, -56), Color(0.9, 0.75, 1.0))
	for p in get_tree().get_nodes_in_group("piattaforma_risonante"):
		if p.gruppo == gruppo and gruppo != "":
			p.risuona(durata)


## I grilli ciechi della grotta saltano verso l'ultimo rumore (scripts/grotta/rumori.gd, livello 1).
static func rumore(p: Vector2) -> void:
	if ResourceLoader.exists("res://scripts/grotta/rumori.gd"):
		load("res://scripts/grotta/rumori.gd").fai(p)


func _draw() -> void:
	if _resta > 0.0:
		var k := _resta / durata
		var c := Color(1.0, 0.8, 0.45, 0.9) if _resta > 1.6 else Color(1.0, 0.45, 0.4, 0.9)
		draw_arc(Vector2(0, -98), 8.0, -PI * 0.5, -PI * 0.5 + TAU * k, 24, c, 3.0)
	else:
		# spento: un alone che chiama lo sguardo
		var k := maxf(0.0, sin(_t * 2.0))
		draw_circle(Vector2(0, -56), 24.0 + 4.0 * k, Color(0.85, 0.65, 1.0, 0.1 + 0.1 * k))
