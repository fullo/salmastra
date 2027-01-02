extends Area2D
## Officina nascosta (Francesco, 2026-12-24): un banco da lavoro dove Nives ricompone l'arsenale fra tutte le armi
## trovate, quante volte vuole. Mai nel primo livello di un bioma. Vedi docs/gameplay/arsenale.md.
## Nei primi due biomi è invece in vista all'inizio di ogni livello (`in_vista`, Francesco, 2027-01-02): resta spenta e muta
## finché Nives porta già tutte le sue armi, e si accende quando c'è qualcosa da scegliere, di solito ricominciando.
## Si crea con LivelloBase._officina(). È composta con oggetti delle tavole già in gioco.

const U := 29.0
const CASSA := preload("res://assets/e_1_citta/oggetti/cassa_campo.png")
const MAPPA := preload("res://assets/e_1_citta/oggetti/mappa.png")
const PICCONE := preload("res://assets/c_1_grotta/oggetti/piccone.png")
const LANTERNA := preload("res://assets/c_1_grotta/oggetti/lanterna.png")
const ARMA := preload("res://assets/c_1_grotta/oggetti/eco_arma.png")

var in_vista := false
var trovata := false
var _t := 0.0


func _ready() -> void:
	add_to_group("officina")
	collision_layer = 0
	collision_mask = 2
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(84, 50)
	f.shape = r
	f.position.y = -25
	add_child(f)
	z_index = -1


func spenta() -> bool:
	return in_vista and not _serve()


func _serve() -> bool:
	return Partita.armi_fra_cui_scegliere().size() > Partita.ARMI_MAX


func _physics_process(delta: float) -> void:
	_t += delta
	Vista.ridisegna(self)
	if not Partita.in_gioco() or spenta():
		return
	if in_vista and not is_in_group("luce"):
		_illumina()
	for b in get_overlapping_bodies():
		if b.is_in_group("giocatrice"):
			_accogli(b)


func _accogli(nives: Node2D) -> void:
	if not trovata:
		trovata = true
		if not in_vista:
			_illumina()  # solo ora: prima, al buio, il chiarore la tradirebbe
			Suoni.suona("segreto")
			Effetti.testo(get_parent(), global_position + Vector2(0, -52), "Officina nascosta!", Color(1.0, 0.92, 0.6))
	var serve := _serve()
	var hud: Variant = get_parent().get("hud")
	if hud:
		hud.suggerisci("Officina: premi Su per cambiare le armi che porti." if serve else "Officina: qui si cambiano le armi, ma per ora le porti già tutte con te.", 0.2)
	if serve and nives.is_on_floor() and not nives.raccolta and Input.is_action_just_pressed("su"):
		Partita.arsenale_da_rifare = true  # la schermata la apre gioco.gd


func _illumina() -> void:
	add_to_group("luce")
	set_meta("raggio", 70.0)
	set_meta("intensita", 0.9)


func _draw() -> void:
	if spenta():  # le casse chiuse e la lanterna senza fiamma: niente attrezzi, niente armi sul banco
		var buio := Color(0.62, 0.58, 0.66)
		draw_texture_rect_region(LANTERNA, Rect2(28, -56, 28, 56), Rect2(0, 0, 28, 56), buio)
		draw_texture(CASSA, Vector2(-34, -32), buio)
		draw_texture(CASSA, Vector2(-1, -32), buio)
		return
	var k := 0.85 + 0.15 * sin(_t * 9.0)
	draw_circle(Vector2(44, -36), 26.0 * k, Color(1.0, 0.75, 0.35, 0.12))
	draw_texture_rect_region(LANTERNA, Rect2(28, -56, 28, 56), Rect2(28 * (1 + int(_t * 6.0) % 3), 0, 28, 56))
	draw_texture(PICCONE, Vector2(-54, -24))
	draw_texture(CASSA, Vector2(-34, -32))
	draw_texture(CASSA, Vector2(-1, -32))
	draw_texture(MAPPA, Vector2(-36, -48))
	draw_texture(ARMA, Vector2(-14, -52))
