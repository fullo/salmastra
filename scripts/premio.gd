extends Area2D
## Premi raccolti da Nives toccandoli: potenziamenti delle armi, energia, cariche del Lampo,
## vite, cristalli di sale (punti), frammenti della lente e olio per la lanterna.
## Disegnati in pixel art direttamente nel codice.

const U := 29.0

@export var tipo := "punti"
var _t := 0.0
var _vel := Vector2.ZERO
var _in_volo := false
var _quota := 0.0
var _chiave := ""
var _potenziata := ""  # l'arma che ha ricevuto il potenziamento (quella in mano, se Nives non ha con sé questa)
var certo := false  # potenzia la sua arma anche se Nives ne ha in mano un'altra
var almeno := 0  # porta l'arma almeno a questo livello
var segue: Node2D  # premio delle lanterne segrete: vola da Nives, ovunque sia

const COLORI := {
	"rosa": Color(1.0, 0.55, 0.35), "fascio": Color(1.0, 0.92, 0.55), "dischi": Color(0.95, 0.65, 0.3),
	"valanga": Color(0.85, 0.72, 0.6), "eco": Color(0.86, 0.7, 1.0), "folgore": Color(1.0, 0.86, 0.5), "calamita": Color(0.86, 0.6, 0.42),
	"energia": Color(0.55, 0.8, 1.0), "lampo": Color(1.0, 0.98, 0.85), "vita": Color(1.0, 0.78, 0.3),
	"punti": Color(0.8, 0.65, 1.0), "lente": Color(0.7, 0.95, 1.0), "lanterna": Color(1.0, 0.7, 0.3), "mine": Color(1.0, 0.6, 0.4),
}
const BORDO := Color(0.16, 0.08, 0.1)
const PUNTI := {"punti": 500, "lente": 2000, "vita": 1000}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	add_to_group("premio")
	_chiave = Partita.chiave_preso(tipo, position)
	var f := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 12.0
	f.shape = c
	add_child(f)
	body_entered.connect(_su_corpo)
	z_index = 1


## Uscita da una cassa: un piccolo balzo, poi resta sospeso dove si ferma.
func lancia() -> void:
	_vel = Vector2(randf_range(-1.5, 1.5) * U, -7.0 * U)
	_in_volo = true
	_quota = position.y


func _physics_process(delta: float) -> void:
	_t += delta
	if is_instance_valid(segue):
		# parte piano e accelera, attraversando il terreno
		var meta := segue.global_position + Vector2(0, -28)
		global_position = global_position.move_toward(meta, minf(3.0 + 14.0 * _t, 24.0) * U * delta)
		if _t < 0.4:
			queue_redraw()
			return
	if _in_volo:
		_vel.y += 30.0 * U * delta
		position += _vel * delta
		if _vel.y > 0.0 and position.y >= _quota - 0.4 * U:
			_in_volo = false
	queue_redraw()
	for b in get_overlapping_bodies():
		_su_corpo(b)


func _su_corpo(corpo: Node) -> void:
	if not corpo.is_in_group("giocatrice") or is_queued_for_deletion():
		return
	match tipo:
		"rosa", "fascio", "dischi", "valanga", "eco", "folgore", "calamita":
			_potenziata = Partita.potenzia(tipo, certo, almeno)
		"energia":
			Partita.cura(25.0)
		"lampo":
			Partita.lampi = mini(Partita.lampi + 1, 5)
		"vita":
			Partita.vite += 1
		"lente":
			Partita.frammenti_lente += 1
			if Partita.frammenti_lente == 5:
				# lente ricomposta: la lanterna diventa più capiente e più luminosa
				Partita.lanterna_max += 50.0
				Partita.lanterna = Partita.lanterna_max
		"lanterna":
			Partita.lanterna_max += 25.0
			Partita.lanterna = Partita.lanterna_max
		"mine":
			corpo.mine_max += 2
	if tipo != "mine":  # le mine in più non si conservano: se si ricarica, il premio torna
		Partita.presi_livello[_chiave] = true
	Partita.punti(PUNTI.get(tipo, 100))
	Suoni.suona("premio")
	Effetti.scintille(get_parent(), global_position, COLORI.get(tipo, Color.WHITE))
	Effetti.testo(get_parent(), global_position + Vector2(0, -12), _nome())
	queue_free()


func _nome() -> String:
	match tipo:
		"rosa", "fascio", "dischi", "valanga", "eco", "folgore", "calamita":
			var vale: int = Partita.livello_arma(_potenziata)
			return Partita.NOMI_ARMI[_potenziata] + " " + Partita.ROMANI[vale] + (": il V si apre in montagna" if vale < Partita.livelli_armi[_potenziata] else "")
		"energia": return "Energia"
		"lampo": return "Lampo +1"
		"vita": return "Vita +1"
		"lente": return "Frammento di lente %d/5" % Partita.frammenti_lente
		"lanterna": return "Lanterna più capiente"
		"mine": return "Mine a scaglia: due in più"
	return "+%d" % PUNTI.get(tipo, 100)


func _px(x: int, y: int, w: int, h: int, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)


## La gemma di un'arma, centrata nell'origine del disegno di `c` (la usa anche la schermata dell'arsenale).
static func gemma(c: CanvasItem, tipo: String) -> void:
	var col: Color = COLORI[tipo]
	# gemma tagliata con il segno dell'arma
	var fuori := PackedVector2Array([Vector2(0, -10), Vector2(8, -3), Vector2(8, 3), Vector2(0, 10), Vector2(-8, 3), Vector2(-8, -3)])
	c.draw_colored_polygon(fuori, BORDO)
	var dentro := PackedVector2Array([Vector2(0, -8), Vector2(6, -2), Vector2(6, 2), Vector2(0, 8), Vector2(-6, 2), Vector2(-6, -2)])
	c.draw_colored_polygon(dentro, col)
	c.draw_colored_polygon(PackedVector2Array([Vector2(0, -8), Vector2(6, -2), Vector2(0, 0), Vector2(-6, -2)]), col.lightened(0.5))
	if tipo == "rosa":
		for d in [Vector2(-3, 1), Vector2(0, 3), Vector2(3, 1)]:
			c.draw_rect(Rect2(int(d.x) - 1, int(d.y) - 1, 2, 2), BORDO)
	elif tipo == "fascio":
		c.draw_rect(Rect2(-1, -3, 2, 8), BORDO)
	elif tipo == "folgore":
		c.draw_polyline(PackedVector2Array([Vector2(2, -5), Vector2(-2, 0), Vector2(2, 1), Vector2(-1, 6)]), BORDO, 1.5)
	elif tipo == "calamita":
		c.draw_arc(Vector2(0, -1), 3.5, PI, TAU, 8, BORDO, 2.0)
		c.draw_rect(Rect2(-4, -1, 2, 5), BORDO)
		c.draw_rect(Rect2(3, -1, 2, 5), BORDO)
	elif tipo == "eco":
		for k in 2:
			c.draw_arc(Vector2(-3, 1), 3.0 + k * 3.0, -PI * 0.35, PI * 0.35, 6, BORDO, 1.5)
	else:
		c.draw_arc(Vector2(0, 2), 3.0, 0, TAU, 8, BORDO, 1.5)


func _draw() -> void:
	var oy := roundf(sin(_t * 3.0) * 2.0)
	draw_set_transform(Vector2(0, oy))
	var c: Color = COLORI.get(tipo, Color.WHITE)
	var bordo := BORDO
	var scuro := c.darkened(0.45)
	var chiaro := c.lightened(0.5)
	# alone che pulsa
	var a := 0.18 + 0.08 * sin(_t * 6.0)
	draw_circle(Vector2.ZERO, 13.0, Color(c.r, c.g, c.b, a))
	match tipo:
		"rosa", "fascio", "dischi", "valanga", "eco", "folgore", "calamita":
			gemma(self, tipo)
		"energia":
			# borraccia d'acqua dolce
			_px(-5, -6, 10, 14, bordo)
			_px(-4, -5, 8, 12, c)
			_px(-4, -5, 3, 12, chiaro)
			_px(-2, -10, 4, 5, bordo)
			_px(-1, -9, 2, 3, Color(0.6, 0.42, 0.3))
			_px(-4, 1, 8, 2, scuro)
		"lampo":
			# piccola lente del faro con i raggi
			draw_circle(Vector2.ZERO, 7.0, bordo)
			draw_circle(Vector2.ZERO, 5.5, c)
			draw_arc(Vector2.ZERO, 3.0, 0, TAU, 10, Color(0.85, 0.7, 0.4), 1.0)
			for i in 8:
				var d := Vector2.RIGHT.rotated(i * TAU / 8.0 + _t)
				draw_line(d * 8.0, d * 11.0, chiaro, 1.5)
		"vita":
			# scaglia d'oro della corazza
			var s := PackedVector2Array([Vector2(-8, -6), Vector2(8, -6), Vector2(6, 4), Vector2(0, 10), Vector2(-6, 4)])
			draw_colored_polygon(s, bordo)
			draw_colored_polygon(PackedVector2Array([Vector2(-6, -4), Vector2(6, -4), Vector2(4, 3), Vector2(0, 7), Vector2(-4, 3)]), c)
			_px(-4, -3, 3, 6, chiaro)
			_px(-1, -6, 2, 12, scuro)
		"punti":
			# cristallo di sale viola
			draw_colored_polygon(PackedVector2Array([Vector2(-3, -10), Vector2(3, -10), Vector2(5, 6), Vector2(-5, 6)]), bordo)
			draw_colored_polygon(PackedVector2Array([Vector2(-2, -8), Vector2(2, -8), Vector2(3, 5), Vector2(-3, 5)]), c)
			_px(-2, -8, 2, 12, chiaro)
			draw_colored_polygon(PackedVector2Array([Vector2(-8, -2), Vector2(-5, -4), Vector2(-3, 6), Vector2(-7, 6)]), scuro)
		"lente":
			# frammento curvo della grande lente, che brilla
			var f := PackedVector2Array([Vector2(-8, -8), Vector2(4, -10), Vector2(9, 4), Vector2(-2, 9)])
			draw_colored_polygon(f, bordo)
			draw_colored_polygon(PackedVector2Array([Vector2(-6, -6), Vector2(3, -8), Vector2(7, 3), Vector2(-2, 7)]), c)
			draw_line(Vector2(-4, -4), Vector2(5, 2), chiaro, 1.5)
			draw_line(Vector2(-3, 1), Vector2(1, 4), chiaro, 1.0)
			var b := 0.5 + 0.5 * sin(_t * 8.0)
			draw_circle(Vector2(3, -6), 1.5 + b, Color(1, 1, 1, 0.8))
		"mine":
			# mina a scaglia con la miccia accesa
			draw_circle(Vector2(0, 2), 7.0, bordo)
			draw_circle(Vector2(0, 2), 5.5, c)
			_px(-4, -1, 3, 3, chiaro)
			_px(-1, -8, 2, 4, bordo)
			draw_circle(Vector2(1, -9), 1.5 + 0.8 * sin(_t * 14.0), Color(1, 0.95, 0.6))
		"lanterna":
			# ampolla d'olio
			_px(-6, -2, 12, 10, bordo)
			_px(-5, -1, 10, 8, c)
			_px(-5, 3, 10, 4, scuro)
			_px(-3, -1, 2, 4, chiaro)
			_px(-2, -8, 4, 6, bordo)
			_px(-1, -7, 2, 5, Color(0.8, 0.7, 0.55))
