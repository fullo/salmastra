extends Area2D
## Onda ad anello della Campana viva: avanza e si allarga, attraversa le pareti, ferisce Nives una volta
## e fa risuonare i cristalli che incontra.

const U := 29.0
const DURATA := 1.35
const DANNO := 11.0

var velocita := Vector2.ZERO
var _t := 0.0
var _preso := false
var _sprite: AnimatedSprite2D
var _cerchio := CapsuleShape2D.new()


func _ready() -> void:
	add_to_group("proiettile_nemico")
	collision_layer = 0
	collision_mask = 2
	var f := CollisionShape2D.new()
	f.shape = _cerchio
	add_child(f)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = load("res://scripts/c3_creatura.gd").fotogrammi("onda")
	_sprite.play("onda")
	_sprite.speed_scale = Partita.ritmo * 5.0 / 9.0 / DURATA
	add_child(_sprite)
	rotation = velocita.angle()
	z_index = 2


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_t += delta
	if _t > DURATA:
		if _sprite.animation != "fine":
			_sprite.speed_scale = Partita.ritmo
			_sprite.play("fine")
			set_deferred("monitoring", false)
		elif not _sprite.is_playing():
			queue_free()
		return
	position += velocita * delta
	var k := _t / DURATA
	_cerchio.radius = 6.0 + 6.0 * k
	_cerchio.height = 26.0 + 30.0 * k
	for r in get_tree().get_nodes_in_group("piattaforma_risonante"):
		if r.global_position.distance_to(global_position) < 2.0 * U:
			r.risuona(4.0)
	if not _preso:
		for b in get_overlapping_bodies():
			if b.is_in_group("giocatrice"):
				_preso = true
				b.ferisci(DANNO, global_position)
