extends StaticBody2D
## Cornice di sale gelato sporgente sul vuoto (Cresta Bianca). Regge Nives per poco: appena ci
## sale si incrina (in quattro passi, si vede e si sente), poi si stacca e cade; dopo un po'
## si riforma. Si attraversa senza fermarsi. Disegno: la cornice intera e quella incrinata della
## tavola di Francesco (assets/b_3_cresta/terreno, da tools/ritaglia_b3.py).

const U := 29.0
const REGGE := 0.75  # secondi da quando ci sale Nives a quando si stacca
const TORNA := 3.5   # secondi prima che si riformi

var larghezza := 3.0  # in unità
var _forma: CollisionShape2D
var _sopra: Area2D
var _t := -1.0  # tempo dall'inizio della crepa (-1 = intatta)
var _caduta := -1.0
var _disegno: Node2D
var _seme := 0


func _ready() -> void:
	add_to_group("cornice")
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(larghezza * U, 0.42 * U)
	_forma.shape = r
	_forma.position.y = 0.21 * U
	_forma.one_way_collision = true
	_forma.one_way_collision_margin = 6.0
	add_child(_forma)
	_sopra = Area2D.new()
	_sopra.collision_layer = 0
	_sopra.collision_mask = 2
	var f := CollisionShape2D.new()
	var r2 := RectangleShape2D.new()
	r2.size = Vector2(larghezza * U - 4.0, 10.0)
	f.shape = r2
	f.position.y = -4.0
	_sopra.add_child(f)
	add_child(_sopra)
	_disegno = Disegno.new()
	_disegno.cornice = self
	add_child(_disegno)
	_seme = int(absf(position.x)) % 97


func _physics_process(delta: float) -> void:
	if _caduta >= 0.0:
		_caduta += delta
		_disegno.position.y = 0.5 * 34.0 * U * _caduta * _caduta
		_disegno.modulate.a = clampf(1.0 - _caduta / 0.9, 0.0, 1.0)
		if _caduta >= TORNA:
			_riforma()
		return
	if _t < 0.0:
		for b in _sopra.get_overlapping_bodies():
			if b.is_in_group("giocatrice") and b.is_on_floor():
				_t = 0.0
				Suoni.suona("sgretola", -12.0, 1.6)
		return
	var passo_prima := passo()
	_t += delta
	if passo() != passo_prima:
		Suoni.suona("sgretola", -12.0 + passo() * 2.0, 1.6 - passo() * 0.1)
	_disegno.position.x = sin(_t * 60.0) * (0.5 + passo() * 0.4)
	if _t >= REGGE:
		_stacca()


## Quanto è incrinata: 0 intatta .. 3 sta per staccarsi.
func passo() -> int:
	if _t < 0.0:
		return 0
	return mini(int(_t / REGGE * 4.0), 3)


func intatta() -> bool:
	return _t < 0.0 and _caduta < 0.0


func _stacca() -> void:
	_caduta = 0.0
	_t = -1.0
	_forma.set_deferred("disabled", true)
	Suoni.suona("schianto", -8.0, 1.3)
	Effetti.polvere(get_parent(), global_position)
	# zolle di neve che precipitano
	for i in 3:
		var z := Sprite2D.new()
		z.texture = load("res://assets/b_3_cresta/terreno/zolla_%d.png" % i)
		get_parent().add_child(z)
		z.global_position = global_position + Vector2((i - 1) * larghezza * U * 0.3, 4.0)
		var tw := z.create_tween().set_parallel()
		tw.tween_property(z, "position:y", z.position.y + 9.0 * U, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(z, "rotation", randf_range(-3.0, 3.0), 0.9)
		tw.tween_property(z, "modulate:a", 0.0, 0.9)
		tw.chain().tween_callback(z.queue_free)


func _riforma() -> void:
	_caduta = -1.0
	_t = -1.0
	_forma.set_deferred("disabled", false)
	_disegno.position = Vector2.ZERO
	_disegno.modulate.a = 0.0
	create_tween().tween_property(_disegno, "modulate:a", 1.0, 0.5)


class Disegno extends Node2D:
	var cornice: Node
	const INTERA := preload("res://assets/b_3_cresta/terreno/cornice.png")
	const INCRINATA := preload("res://assets/b_3_cresta/terreno/cornice_incrinata.png")
	const ESTREMI := 18.0

	func _process(_d: float) -> void:
		Vista.ridisegna(self, 900.0)

	func _draw() -> void:
		# la cornice di Francesco (intera, poi incrinata), in tre parti: estremità e centro ripetuto
		var w: float = cornice.larghezza * 29.0
		var k: int = cornice.passo()
		var tex: Texture2D = INCRINATA if k >= 1 else INTERA
		var tw := float(tex.get_width())
		var th := float(tex.get_height())
		var y := -2.0
		var e := minf(ESTREMI, w * 0.3)
		draw_texture_rect_region(tex, Rect2(-w * 0.5, y, e, th), Rect2(0, 0, e, th))
		draw_texture_rect_region(tex, Rect2(w * 0.5 - e, y, e, th), Rect2(tw - e, 0, e, th))
		var x := -w * 0.5 + e
		var fine := w * 0.5 - e
		while x < fine:
			var pezzo := minf(tw - 2.0 * ESTREMI, fine - x)
			draw_texture_rect_region(tex, Rect2(x, y, pezzo, th), Rect2(ESTREMI, 0, pezzo, th))
			x += pezzo
		# le crepe che si allargano prima che si stacchi
		var rng := RandomNumberGenerator.new()
		rng.seed = cornice._seme
		var c := Color(0.2, 0.14, 0.24)
		for j in maxi(k - 1, 0) * 2:
			var x0 := -w * 0.5 + w * (0.15 + 0.7 * rng.randf())
			draw_line(Vector2(x0, 0), Vector2(x0 + rng.randf_range(-5, 5), 6), c, 1.0)
			draw_line(Vector2(x0 + rng.randf_range(-5, 5), 6), Vector2(x0 + rng.randf_range(-6, 6), 12), c, 1.0)
