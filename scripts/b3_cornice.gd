extends StaticBody2D
## Cornice di sale gelato sporgente sul vuoto (Cresta Bianca). Regge Nives per poco: appena ci
## sale si incrina (in quattro passi, si vede e si sente), poi si stacca e cade; dopo un po'
## si riforma. Si attraversa senza fermarsi. Disegno provvisorio a codice, finché non arriva
## la tavola delle cornici di Francesco.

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


func _riforma() -> void:
	_caduta = -1.0
	_t = -1.0
	_forma.set_deferred("disabled", false)
	_disegno.position = Vector2.ZERO
	_disegno.modulate.a = 0.0
	create_tween().tween_property(_disegno, "modulate:a", 1.0, 0.5)


class Disegno extends Node2D:
	var cornice: Node

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var w: float = cornice.larghezza * 29.0
		var h := 0.42 * 29.0
		var rng := RandomNumberGenerator.new()
		rng.seed = cornice._seme
		# lastra di sale compatto, bordo superiore irregolare e ghiaccioli sotto
		var su := PackedVector2Array()
		var n := int(w / 6.0)
		for i in n + 1:
			su.append(Vector2(-w * 0.5 + w * i / n, -rng.randf_range(1.0, 4.0)))
		var poli := su.duplicate()
		poli.append(Vector2(w * 0.5 - 3.0, h))
		for i in range(n - 1, 0, -1):
			poli.append(Vector2(-w * 0.5 + w * i / n, h + rng.randf_range(-1.0, 3.0)))
		poli.append(Vector2(-w * 0.5 + 3.0, h))
		draw_colored_polygon(poli, Color(0.16, 0.1, 0.15))
		var dentro := PackedVector2Array()
		for p in poli:
			dentro.append(p * Vector2(0.97, 0.8) + Vector2(0, 0.5))
		draw_colored_polygon(dentro, Color(0.86, 0.87, 0.94))
		draw_polyline(su, Color(1, 1, 1), 2.0)
		for i in int(w / 9.0):
			var x := -w * 0.5 + 5.0 + i * 9.0 + rng.randf_range(-2.0, 2.0)
			var l := rng.randf_range(4.0, 10.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 2, h - 1), Vector2(x + 2, h - 1), Vector2(x, h + l)]), Color(0.78, 0.84, 0.93))
		# le crepe
		var k: int = cornice.passo()
		var c := Color(0.25, 0.18, 0.3)
		for j in k * 2:
			var x0 := -w * 0.5 + w * (0.15 + 0.7 * rng.randf())
			draw_line(Vector2(x0, -2), Vector2(x0 + rng.randf_range(-5, 5), h * 0.6), c, 1.0)
			draw_line(Vector2(x0 + rng.randf_range(-5, 5), h * 0.6), Vector2(x0 + rng.randf_range(-6, 6), h), c, 1.0)
