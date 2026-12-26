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
	Vista.ridisegna(self)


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
	Partita.presi_livello[Partita.chiave_preso("cassa", position)] = true
	Partita.punti(100)
	Suoni.suona("cassa")
	Effetti.esplosione(get_parent(), global_position, Color(0.6, 0.45, 0.3), 0.6, "colpo_legno")
	var p := Premio.new()
	p.tipo = contenuto
	p.position = position
	get_parent().add_child.call_deferred(p)
	p.lancia.call_deferred()
	# la cassa si spacca e la boa vuota se ne va in alto
	var resti := Node2D.new()
	resti.position = position
	resti.set_script(load("res://scripts/cassa_resti.gd"))
	get_parent().add_child.call_deferred(resti)
	queue_free()


func _draw() -> void:
	# baule appeso alla boa, disegnato da Francesco: due pose che dondolano, lampo bianco quando la si colpisce
	var oy := roundf(sin(_t * 2.2) * 2.0)
	var posa := 2 if _lampo > 0.0 else int(_t * 2.0) % 2
	Scenario.disegna(self, "cassa", posa, Vector2(0, 12 + oy))
	# una gemma sulla serratura lascia intravedere il colore del premio
	var c: Color = Premio.COLORI.get(contenuto, Color.WHITE)
	draw_rect(Rect2(-2, 1 + oy, 4, 4), Color(0.16, 0.08, 0.08))
	draw_rect(Rect2(-1, 2 + oy, 2, 2), c.lerp(Color.WHITE, 0.3 + 0.3 * sin(_t * 5.0)))
