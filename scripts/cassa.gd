extends Area2D
## Cassa di potenziamento: un baule di bordo recuperato dai relitti, sospeso
## a un piccolo galleggiante d'aria come le boe di segnalazione di Salmastra.
## Si apre con tre colpi (o rotolandoci contro) e lascia il suo premio.

const Premio := preload("res://scripts/premio.gd")

@export var contenuto := "rosa"
var vita := 3
var attivo := true
var _t := 0.0
var _lampo := 0.0


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("cassa")
	collision_layer = 4
	collision_mask = 2
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(22, 18)
	f.shape = r
	add_child(f)
	body_entered.connect(_su_corpo)
	_t = randf() * 4.0


func _process(delta: float) -> void:
	_t += delta
	_lampo = maxf(_lampo - delta, 0.0)
	queue_redraw()


func _su_corpo(corpo: Node) -> void:
	if attivo and corpo.is_in_group("giocatrice") and corpo.raccolta:
		colpisci(vita)


func colpisci(danno: int) -> void:
	if not attivo:
		return
	vita -= danno
	_lampo = 0.08
	Suoni.suona("tintinnio")
	if vita <= 0:
		_apri()


func _apri() -> void:
	attivo = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	Partita.punti(100)
	Suoni.suona("cassa")
	Effetti.esplosione(get_parent(), global_position, Color(0.6, 0.45, 0.3), 0.6)
	var p := Premio.new()
	p.tipo = contenuto
	p.position = position
	get_parent().add_child.call_deferred(p)
	p.lancia.call_deferred()
	queue_free()


func _draw() -> void:
	var oy := roundf(sin(_t * 2.2) * 2.0)
	draw_set_transform(Vector2(0, oy))
	var bordo := Color(0.16, 0.08, 0.08)
	var legno := Color(0.55, 0.36, 0.24)
	var legno_s := Color(0.38, 0.24, 0.16)
	var rame := Color(0.36, 0.66, 0.56)
	var rame_c := Color(0.6, 0.85, 0.72)
	if _lampo > 0.0:
		legno = Color(1, 0.95, 0.85)
		legno_s = legno
	# galleggiante di tela sopra la cassa
	draw_circle(Vector2(0, -19), 7.0, bordo)
	draw_circle(Vector2(0, -19), 5.5, Color(0.86, 0.78, 0.66))
	draw_rect(Rect2(-3, -23, 2, 3), Color(1, 0.96, 0.9))
	draw_line(Vector2(-5, -14), Vector2(-9, -9), bordo, 1.0)
	draw_line(Vector2(5, -14), Vector2(9, -9), bordo, 1.0)
	# baule
	draw_rect(Rect2(-12, -9, 24, 19), bordo)
	draw_rect(Rect2(-11, -8, 22, 17), legno)
	draw_rect(Rect2(-11, -2, 22, 2), legno_s)
	draw_rect(Rect2(-11, 5, 22, 2), legno_s)
	# rinforzi di rame con il verderame
	draw_rect(Rect2(-11, -8, 3, 17), rame)
	draw_rect(Rect2(8, -8, 3, 17), rame)
	draw_rect(Rect2(-11, -8, 3, 2), rame_c)
	draw_rect(Rect2(8, -8, 3, 2), rame_c)
	# serratura che lascia intravedere il colore del premio
	var c: Color = Premio.COLORI.get(contenuto, Color.WHITE)
	draw_rect(Rect2(-3, -4, 6, 6), bordo)
	draw_rect(Rect2(-2, -3, 4, 4), c.lerp(Color.WHITE, 0.3 + 0.3 * sin(_t * 5.0)))
