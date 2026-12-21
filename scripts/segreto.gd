extends Area2D
## Segreto: uno scrigno di bordo nascosto, con un filo di luce che sale (si vede da lontano
## solo se si guarda nel punto giusto). Toccandolo si apre e Partita decide cosa dà:
## un pezzo dell'arma da assemblare, se ne manca ancora uno, altrimenti il premio dello scrigno.

const U := 29.0
const Premio := preload("res://scripts/premio.gd")

@export var id := ""
@export var premio := "rosa"  # premio dello scrigno quando non mancano pezzi di armi
var aperto := false
var _t := 0.0


func _ready() -> void:
	add_to_group("segreto")
	collision_layer = 0
	collision_mask = 2
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(26, 22)
	f.shape = r
	f.position.y = -11
	add_child(f)
	body_entered.connect(_su_corpo)
	z_index = 1
	_t = randf() * 3.0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	for b in get_overlapping_bodies():
		_su_corpo(b)


func _su_corpo(corpo: Node) -> void:
	if aperto or not corpo.is_in_group("giocatrice"):
		return
	aperto = true
	var esito: Dictionary = Partita.scopri_segreto(id, premio)
	Suoni.suona("segreto")
	Effetti.scintille(get_parent(), global_position + Vector2(0, -14), Color(1.0, 0.9, 0.55))
	var n := Partita.segreti_livello.size()
	var testo := "Segreto %d/%d" % [n, Partita.segreti_totali]
	if esito.get("tipo") == "pezzo":
		var nome: String = Partita.NOMI_ARMI[esito["arma"]]
		if esito["completa"]:
			testo += "\n%s assemblato!" % nome
			Suoni.suona("premio")
		else:
			testo += "\nPezzo del %s %d/%d" % [nome, esito["n"], esito["di"]]
	elif esito.get("tipo") == "premio":
		var p := Premio.new()
		p.tipo = esito["premio"]
		p.position = position + Vector2(0, -16)
		get_parent().add_child.call_deferred(p)
		p.lancia.call_deferred()
	Effetti.testo(get_parent(), global_position + Vector2(0, -34), testo, Color(1.0, 0.92, 0.6))


func _draw() -> void:
	var k := 0.5 + 0.5 * sin(_t * 2.4)
	if not aperto:
		# filo di luce che sale: il segnale che qui c'è qualcosa
		for i in 6:
			var a := (0.16 - i * 0.025) * (0.6 + 0.4 * k)
			draw_rect(Rect2(-3 - i, -90, 6 + i * 2, 76), Color(1.0, 0.85, 0.45, a))
	# scrigno: bronzo con verderame e crosta di sale
	var scuro := Color(0.24, 0.15, 0.12)
	draw_rect(Rect2(-12, -14, 24, 14), scuro)
	draw_rect(Rect2(-11, -13, 22, 12), Color(0.55, 0.38, 0.22))
	draw_rect(Rect2(-11, -13, 22, 2), Color(0.42, 0.62, 0.52))
	draw_rect(Rect2(-2, -10, 4, 5), Color(0.95, 0.8, 0.4))
	if aperto:
		draw_rect(Rect2(-12, -22, 24, 6), scuro)
		draw_rect(Rect2(-11, -21, 22, 4), Color(0.45, 0.3, 0.18))
	else:
		draw_rect(Rect2(-12, -19, 24, 6), scuro)
		draw_rect(Rect2(-11, -18, 22, 4), Color(0.62, 0.44, 0.26))
		draw_rect(Rect2(-12, -19, 7, 2), Color(0.93, 0.93, 0.95))  # sale sul coperchio
		draw_rect(Rect2(3, -19, 9, 2), Color(0.93, 0.93, 0.95))
		draw_rect(Rect2(-1, -17, 2, 2), Color(1.0, 0.95, 0.7, 0.6 + 0.4 * k))
