extends Area2D
## Fanale di segnalazione della flotta: una lanterna di bordo appesa a un albero o a un pennone.
## Si accende sparandoci (una volta per tutte) e da quel momento fa luce nel velo della bufera.

const U := 29.0
const Creatura3 := preload("res://scripts/creatura3.gd")

var acceso := false
var attivo := true  # come le creature: le mine e il Lampo lo leggono
var raggio_luce := 120.0
var corda := 1.0  # in unità: lunghezza della cima a cui è appeso
var _sprite: AnimatedSprite2D
var _t := 0.0


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("fanale")
	collision_layer = 4
	collision_mask = 0
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(16, 22)
	f.shape = r
	add_child(f)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = Creatura3._fotogrammi("fanale")
	_sprite.play("spento")
	add_child(_sprite)
	z_index = -1


func colpisci(_danno: int) -> void:
	if acceso:
		return
	acceso = true
	_sprite.play("acceso")
	add_to_group("luce")
	set_meta("raggio", raggio_luce)
	set_meta("intensita", 0.9)
	Suoni.suona("fanale")
	Partita.punti(500)
	Effetti.testo(get_parent(), global_position + Vector2(0, -24), "500")
	Effetti.scintille(get_parent(), global_position, Color(1.0, 0.85, 0.4))


func urto(danno: int) -> void:
	colpisci(danno)


func _process(delta: float) -> void:
	_t += delta
	# dondola col vento
	rotation = sin(_t * 1.7) * 0.08
	Vista.ridisegna(self)


func _draw() -> void:
	draw_line(Vector2(0, -11), Vector2(0, -11 - corda * U), Color(0.24, 0.16, 0.12), 1.0)
	if acceso:
		var k := 0.85 + 0.15 * sin(_t * 9.0)
		draw_circle(Vector2(0, 2), 22.0 * k, Color(1.0, 0.8, 0.4, 0.14))
		draw_circle(Vector2(0, 2), 12.0 * k, Color(1.0, 0.9, 0.6, 0.2))
