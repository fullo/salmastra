extends Area2D
## Segreto: un modulo d'arma nascosto (lo si trova rotolando, con le mine o guardando bene).
## Raccogliendolo l'arma indicata sale di un livello (fino a III) e diventa quella in mano,
## e il segreto si conta in Partita.segreti_trovati. Se Partita offre premio_segreto(nome, arma)
## (il sistema comune: pezzo d'arma mancante, altrimenti potenziamento), si usa quello.
## Ogni segreto è nel gruppo "segreto" con un nome stabile (es. "l3_coffa"): il sistema comune
## dei segreti potrà ritrovarli e collegarli da lì.

const U := 29.0
const COLORI := {"rosa": Color(1.0, 0.55, 0.35), "fascio": Color(1.0, 0.92, 0.55), "dischi": Color(0.45, 0.9, 0.75)}

var nome_segreto := ""
var arma := "rosa"  # rosa, fascio, dischi
var preso := false
var _t := 0.0


func _ready() -> void:
	add_to_group("segreto")
	collision_layer = 0
	collision_mask = 2
	var f := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 14.0
	f.shape = c
	add_child(f)
	body_entered.connect(_su_corpo)
	add_to_group("luce")
	set_meta("raggio", 34.0)
	set_meta("intensita", 0.7)


func _su_corpo(b: Node) -> void:
	if preso or not b.is_in_group("giocatrice"):
		return
	preso = true
	# il sistema comune dei segreti (pezzo d'arma mancante, se c'è, altrimenti potenziamento)
	# prende il posto della regola semplice qui sotto quando Partita lo offre
	if Partita.has_method("premio_segreto"):
		Partita.premio_segreto(nome_segreto, arma)
	else:
		Partita.livelli_armi[arma] = mini(Partita.livelli_armi[arma] + 1, 3)
		Partita.arma = arma
		Partita.segreti_trovati += 1
	Partita.punti(1000)
	Partita.cambiato.emit()
	Suoni.suona("segreto" if ResourceLoader.exists("res://assets/suoni/segreto.wav") else "premio")
	Effetti.scintille(get_parent(), global_position, COLORI[arma])
	Effetti.testo(get_parent(), global_position + Vector2(0, -30), "Segreto!  " + Partita.NOMI_ARMI[arma] + " " + "I".repeat(Partita.livelli_armi[arma]), COLORI[arma])
	remove_from_group("luce")
	visible = false
	set_deferred("monitoring", false)


func _process(delta: float) -> void:
	_t += delta
	position.y += sin(_t * 3.0) * 0.15
	queue_redraw()


func _draw() -> void:
	var c: Color = COLORI[arma]
	var k := 1.0 + 0.12 * sin(_t * 5.0)
	draw_circle(Vector2.ZERO, 16.0 * k, Color(c.r, c.g, c.b, 0.18))
	# modulo: un rombo di bronzo con il cristallo del colore dell'arma
	var r := 9.0
	var rombo := PackedVector2Array([Vector2(0, -r - 2), Vector2(r, 0), Vector2(0, r + 2), Vector2(-r, 0)])
	draw_colored_polygon(rombo, Color(0.55, 0.36, 0.22))
	var dentro := PackedVector2Array([Vector2(0, -r + 2), Vector2(r - 4, 0), Vector2(0, r - 2), Vector2(-r + 4, 0)])
	draw_colored_polygon(dentro, c)
	draw_line(Vector2(-2, -3), Vector2(1, -5), Color(1, 1, 1, 0.9), 1.0)
	var chiuso := rombo.duplicate()
	chiuso.append(rombo[0])
	draw_polyline(chiuso, Color(0.16, 0.09, 0.1), 1.5)
