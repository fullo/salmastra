extends StaticBody2D
## Velo d'ombra davanti all'arena di ogni boss (Francesco, 2027-01-02: la Torcia è «necessaria sempre» per raggiungere i
## boss). Chiude la strada finché la Torcia non accende la lanterna che gli pende davanti; poi si dissolve e, nella
## stessa tappa, non torna più. L'Eco non basta. Si crea con LivelloBase._velo(). Vedi docs/gameplay/velo-d-ombra.md.

const U := 29.0
const LARGO := 1.0  # in unità
const ALTO := 30.0  # oltre il doppio salto, e oltre quanto si vede
const QUANTO_SI_VEDE := 15.0
const SCIOGLIERSI := 0.7  # secondi
const ID := "velo"  # in Partita.presi_livello: già aperto
const AVVISO := 5.0  # unità: da qui il velo dice che cosa manca

var scende := 0.0  # in unità: quanto continua sotto il punto da cui si tira, dove il pavimento dell'arena è più basso
var lanterna: Node2D
var aperto := false
var _t := 0.0
var _avvisato := false
var _nives: Node2D


func _ready() -> void:
	add_to_group("velo")
	collision_layer = 1
	collision_mask = 0
	z_index = 1
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(LARGO, ALTO + scende) * U
	f.shape = r
	f.position = Vector2(0, (scende - ALTO) * 0.5 * U)
	add_child(f)
	lanterna = preload("res://scripts/lanterna_del_velo.gd").new()
	lanterna.velo = self
	lanterna.position = position + Vector2(-(LARGO * 0.5 + 0.55) * U, -1.15 * U)  # ad altezza di tiro
	get_parent().add_child.call_deferred(lanterna)


func _physics_process(delta: float) -> void:
	_t += delta
	if aperto:
		return
	if Partita.presi_livello.has(ID):  # partita ripresa: era già aperto
		aperto = true
		lanterna._illumina()
		queue_free()
		return
	Vista.ridisegna(self, 500.0)
	if not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		return
	var d := global_position - _nives.global_position
	var vicina := d.x > -1.0 * U and d.x < AVVISO * U and absf(d.y) < 4.0 * U
	if vicina and not _avvisato:
		_avvisato = true
		_di_che_cosa_manca()
	elif d.x > 2.0 * AVVISO * U:
		_avvisato = false


func _di_che_cosa_manca() -> void:
	var hud: Variant = get_parent().get("hud")
	if hud == null:
		return
	if Partita.porta("fascio"):
		hud.suggerisci("Un velo d'ombra chiude la strada: tieni premuto I e accendi la sua lanterna con la Torcia.")
	else:
		hud.suggerisci(tr("Solo la luce della Torcia scioglie questo velo. Ne hai %d pezzi su %d: gli altri sono nei segreti, alle tue spalle.") % [
			Partita.pezzi.get("fascio", 0), Partita.PEZZI_ARMI["fascio"]], 9.0)


func apri() -> void:
	if aperto:
		return
	aperto = true
	collision_layer = 0
	Partita.presi_livello[ID] = true
	Partita.da_salvare.emit()
	Suoni.suona("segreto")
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, SCIOGLIERSI)
	tw.tween_callback(queue_free)


## Fili d'ombra che ondeggiano, più fitti in mezzo: niente blocchi, perché è fatto di buio e non di pietra.
func _draw() -> void:
	var alto := QUANTO_SI_VEDE * U
	var giu := scende * U
	draw_rect(Rect2(-13, -alto, 26, alto + giu), Color(0.05, 0.02, 0.06, 0.72))
	for i in 9:
		var x := (i - 4) * 4.0
		var punti := PackedVector2Array()
		for k in 31:
			var y := giu - (alto + giu) * k / 30.0
			punti.append(Vector2(x + sin(_t * 1.3 + k * 0.55 + i * 1.7) * 4.0, y).round())
		draw_polyline(punti, Color(0.1, 0.03, 0.12, 0.85 - absf(x) * 0.02), 5.0)
	# braci viola che salgono: dicono da lontano che lì c'è qualcosa
	for i in 14:
		var s := fmod(_t * 0.13 + i * 0.371, 1.0)
		var a := sin(s * PI) * 0.8
		draw_rect(Rect2(Vector2(sin(i * 2.3 + _t) * 15.0, -s * alto * 0.7).round(), Vector2(2, 2)), Color(0.78, 0.5, 0.86, a))
