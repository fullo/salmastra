extends Area2D
## Proiettile delle creature: cristalli del Cannoniere, dardi e onde di sale della Corazza,
## mortai del Paguro. Colpisce Nives anche in forma raccolta (l'immunità vale solo al contatto).
## Il Lampo del faro li cancella.

const U := 29.0
static var _fotogrammi := {}

var aspetto := "cristallo"  # cristallo, dardo, onda, mortaio, sasso (Gracchio dei sassi, bioma B), scintilla (Chiocciola lucerna, bioma C), bullone (Piccione d'ottone, bioma E)
var velocita := Vector2(-10 * U, 0)
var gravita := 0.0
var durata := 3.0
var danno := 12.0
var raso_terra := false  # l'onda scorre sul terreno e si ferma solo contro i muri
var masso := false  # il sasso grande dei costoni: largo quanto l'ombra che lo annuncia
var _sprite: AnimatedSprite2D


func _ready() -> void:
	add_to_group("proiettile_nemico")
	collision_layer = 0
	collision_mask = 2 if raso_terra else 1 | 2
	var f := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 9.0 if aspetto == "onda" or masso else 5.0
	f.shape = c
	add_child(f)
	body_entered.connect(_su_corpo)
	if aspetto == "scintilla":
		draw.connect(_disegna_scintilla)
		add_to_group("luce")
		set_meta("raggio", 26.0)
		set_meta("intensita", 0.7)
		return
	if aspetto == "bullone":
		var b := Sprite2D.new()
		b.texture = load("res://assets/e_1_citta/nemici/bullone.png")
		add_child(b)
		create_tween().set_loops().tween_property(b, "rotation", TAU, 0.6).from(0.0)
		return
	if masso:
		var m := Sprite2D.new()
		m.texture = load("res://assets/b_1_montagna/oggetti/masso_piccolo_1.png")
		add_child(m)
		create_tween().set_loops().tween_property(m, "rotation", TAU, 1.6).from(0.0)
		return  # cade in silenzio: il preavviso è l'ombra a terra
	_sprite = AnimatedSprite2D.new()
	_sprite.speed_scale = Partita.ritmo
	_sprite.sprite_frames = _frames() if aspetto != "sasso" else load("res://scripts/montagna/creatura_montagna.gd").fotogrammi("sasso")
	add_child(_sprite)
	match aspetto:
		"cristallo":
			_sprite.play("cristallo")
			_sprite.flip_h = velocita.x > 0.0
		"dardo":
			_sprite.play("dardo")
			_sprite.scale = Vector2(0.6, 0.6)
			_sprite.rotation = velocita.angle() + PI
		"onda":
			_sprite.play("onda")
			_sprite.position.y = -14
			f.position.y = -9
			_sprite.flip_h = velocita.x > 0.0
		"mortaio":
			_sprite.play("cristallo_grande")
			_sprite.scale = Vector2(0.7, 0.7)
		"sasso":
			_sprite.play("intero")
			return  # il sasso cade in silenzio: il preavviso è l'ombra a terra
	Suoni.suona("sparo_nemico", -6.0)


static func _frames() -> SpriteFrames:
	if not _fotogrammi.is_empty():
		return _fotogrammi["sf"]
	var sf := SpriteFrames.new()
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/a_1_salina/mostri/animazioni.json"))
	var fonti := {"cristallo": ["cannoniere", "proiettile"], "dardo": ["effetti", "dardo"], "onda": ["effetti", "onda"],
		"cristallo_grande": ["effetti", "cristallo_grande"]}
	for nome in fonti:
		var d: Dictionary = man[fonti[nome][0]]
		var a: Dictionary = d["animations"][fonti[nome][1]]
		var tex: Texture2D = load("res://assets/a_1_salina/mostri/" + a["file"])
		sf.add_animation(nome)
		sf.set_animation_speed(nome, a["fps"])
		sf.set_animation_loop(nome, true)
		var n := int(a["frames"])
		if nome == "cristallo_grande":
			n = 2  # solo il cristallo intero, non lo scoppio
		for i in n:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * d["frame_w"], 0, d["frame_w"], d["frame_h"])
			sf.add_frame(nome, at)
	_fotogrammi["sf"] = sf
	return sf


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	velocita.y += gravita * delta
	position += velocita * delta
	if aspetto == "dardo" or aspetto == "mortaio":
		_sprite.rotation = velocita.angle() + (PI if aspetto == "dardo" else 0.0)
	durata -= delta
	if raso_terra and _muro_davanti():
		_fine()
	if durata <= 0.0:
		queue_free()


## Scintilla: rubino come gli altri colpi nemici, col cuore chiaro.
func _disegna_scintilla() -> void:
	draw_circle(Vector2.ZERO, 5.0, Color(0.6, 0.1, 0.25))
	draw_circle(Vector2.ZERO, 3.5, Color(1.0, 0.4, 0.4))
	draw_circle(Vector2(-0.5, -0.5), 1.8, Color(1.0, 0.95, 0.8))


func _su_corpo(corpo: Node) -> void:
	if corpo.is_in_group("giocatrice"):
		corpo.ferisci(danno, global_position)
		_fine()
	else:
		_fine()


func _muro_davanti() -> bool:
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -10), global_position + Vector2(signf(velocita.x) * 14.0, -10), 1)
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _fine() -> void:
	if is_queued_for_deletion():
		return
	Effetti.scintille(get_parent(), global_position, Color(0.78, 0.66, 0.5) if masso else Color(1.0, 0.6, 0.85))
	if aspetto == "sasso":
		Suoni.suona("sgretola", -10.0, 1.4)
	if aspetto == "bullone":
		Suoni.suona("bullone", -8.0)
	if aspetto == "mortaio":
		Effetti.esplosione(get_parent(), global_position, Color(1.0, 0.5, 0.8), 0.8)
	queue_free()
