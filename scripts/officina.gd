extends Area2D
## Officina nascosta (Francesco, 2026-12-24): un banco da lavoro dove Nives ricompone l'arsenale fra tutte le armi
## trovate, quante volte vuole. Mai nel primo livello di un bioma. Vedi docs/gameplay/arsenale.md.
## Si crea con LivelloBase._officina(). È composta con oggetti delle tavole già in gioco.

const U := 29.0
const CASSA := preload("res://assets/e_1_citta/oggetti/cassa_campo.png")
const MAPPA := preload("res://assets/e_1_citta/oggetti/mappa.png")
const PICCONE := preload("res://assets/c_1_grotta/oggetti/piccone.png")
const LANTERNA := preload("res://assets/c_1_grotta/oggetti/lanterna.png")
const ARMA := preload("res://assets/c_1_grotta/oggetti/eco_arma.png")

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


func _physics_process(delta: float) -> void:
	_t += delta
	Vista.ridisegna(self)
	if not Partita.in_gioco():
		return
	for b in get_overlapping_bodies():
		if b.is_in_group("giocatrice"):
			_accogli(b)


func _accogli(nives: Node2D) -> void:
	if not trovata:
		trovata = true
		add_to_group("luce")  # solo ora: prima, al buio, il chiarore la tradirebbe
		set_meta("raggio", 70.0)
		set_meta("intensita", 0.9)
		Suoni.suona("segreto")
		Effetti.testo(get_parent(), global_position + Vector2(0, -52), "Officina nascosta!", Color(1.0, 0.92, 0.6))
	var serve: bool = Partita.armi_fra_cui_scegliere().size() > Partita.ARMI_MAX
	var hud: Variant = get_parent().get("hud")
	if hud:
		hud.suggerisci("Officina: premi Su per cambiare le armi che porti." if serve else "Officina: qui si cambiano le armi, ma per ora le porti già tutte con te.", 0.2)
	if serve and nives.is_on_floor() and not nives.raccolta and Input.is_action_just_pressed("su"):
		Partita.arsenale_da_rifare = true  # la schermata la apre gioco.gd


func _draw() -> void:
	var k := 0.85 + 0.15 * sin(_t * 9.0)
	draw_circle(Vector2(44, -36), 26.0 * k, Color(1.0, 0.75, 0.35, 0.12))
	draw_texture_rect_region(LANTERNA, Rect2(28, -56, 28, 56), Rect2(28 * (1 + int(_t * 6.0) % 3), 0, 28, 56))
	draw_texture(PICCONE, Vector2(-54, -24))
	draw_texture(CASSA, Vector2(-34, -32))
	draw_texture(CASSA, Vector2(-1, -32))
	draw_texture(MAPPA, Vector2(-36, -48))
	draw_texture(ARMA, Vector2(-14, -52))
