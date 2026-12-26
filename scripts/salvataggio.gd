extends Area2D
## Punto di salvataggio: una piccola lanterna su un palo. Passandoci si accende.

var acceso := false
var _t := 0.0
var _t_acceso := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var f := CollisionShape2D.new()
	var b := RectangleShape2D.new()
	# alta dieci unità: si accende anche passandoci sopra in salto, con lo slancio
	b.size = Vector2(40, 290)
	f.shape = b
	f.position.y = -145
	add_child(f)
	body_entered.connect(_su_corpo)
	add_to_group("luce")
	set_meta("raggio", 30.0)
	set_meta("intensita", 0.6)


func _process(delta: float) -> void:
	_t += delta
	if acceso:
		_t_acceso += delta
		Vista.ridisegna(self)


func _draw() -> void:
	# la lanterna su palo disegnata da Francesco: spenta, scintilla, accesa (due pose che tremolano)
	var posa := 0
	if acceso:
		posa = 1 if _t_acceso < 0.15 else (2 + int(_t * 6.0) % 2)
	Scenario.disegna(self, "lanterna", posa, Vector2(8, 1))
	if acceso:
		var f := 0.85 + 0.15 * sin(_t * 9.0)
		draw_circle(Vector2(14, -34), 16 * f, Color(1.0, 0.7, 0.3, 0.14))


func _su_corpo(corpo: Node) -> void:
	if corpo.is_in_group("giocatrice"):
		corpo.punto_ripartenza = global_position + Vector2(0, -2)
		if not acceso:
			acceso = true
			set_meta("raggio", 70.0)
			set_meta("intensita", 1.0)
			Partita.cura(Partita.ENERGIA_MAX)
			Suoni.suona("lanterna")
			Effetti.testo(get_parent(), global_position + Vector2(0, -70), "Lanterna accesa", Color(1.0, 0.85, 0.5))
			queue_redraw()
		Partita.da_salvare.emit()
