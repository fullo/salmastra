extends Node2D
## Corrente d'aria della Cattedrale del Vento (bioma D, livello 3): sale da una bocca di sabbia e solleva
## Nives finché sta in piedi; in cima la tiene sospesa, e da lì si può ancora saltare. La sfera pesa:
## in forma raccolta la corrente non la regge, e ci si cade attraverso.
## La posizione è il centro della bocca, a livello del suolo.
##   continua            soffia sempre
##   respiro > 0         soffia per `soffia` secondi e tace per `respiro`; prima di ripartire la sabbia ribolle
##   gruppo di una vela  soffia solo quando la vela del gruppo è girata dalla sua parte (`lato`)
##   comandata           la accende e la spegne qualcun altro (l'arena della Mantide)

const U := 29.0
const PREAVVISO := 0.7
const SPINTA := 95.0 * U  # accelerazione, gravità compresa
const TEX := "res://assets/d_3_cattedrale/oggetti/"

var altezza := 8.0 * U
var larghezza := 2.7 * U
var forza := 9.5 * U  # velocità di salita
var soffia := 2.6
var respiro := 0.0
var fase := 0.0
var gruppo := ""
var lato := 0
var comandata := false
var accesa := true  # cosa le è stato chiesto; `viva` dice se soffia davvero
var viva := false

var _t := 0.0
var _da := 0.0  # da quanto è in preavviso
var _k := 0.0  # quanto si vede, da 0 a 1
var _nives: Node2D
var _bocca: Texture2D
var _vortice: Texture2D


func _ready() -> void:
	add_to_group("corrente")
	_bocca = load(TEX + "bocca.png")
	_vortice = load(TEX + "vortice.png")
	_t = fase
	if comandata:
		accesa = false
	elif gruppo != "":
		accesa = lato == 0
	viva = accesa and respiro <= 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	if respiro > 0.0:
		var c := fmod(_t, soffia + respiro)
		viva = c < soffia
		_da = clampf(c - (soffia + respiro - PREAVVISO), 0.0, PREAVVISO)
	elif accesa:
		_da += delta
		viva = viva or _da >= PREAVVISO
	else:
		_da = 0.0
		viva = false
	_k = move_toward(_k, 1.0 if viva else 0.0, delta * 5.0)
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
	if viva and _nives and contiene(_nives.global_position) and not _nives.raccolta:
		_solleva(delta)
	var vicina := _nives != null and absf(_nives.global_position.x - global_position.x) < 14.0 * U
	visible = vicina
	if vicina:
		queue_redraw()


## Il punto (di solito i piedi) è dentro la colonna d'aria?
func contiene(p: Vector2) -> bool:
	var d := p - global_position
	return absf(d.x) < larghezza * 0.5 and d.y < 6.0 and d.y > -altezza


func _solleva(delta: float) -> void:
	var resta := altezza + (_nives.global_position.y - global_position.y)
	# vicino alla cima la spinta cala fino a reggere soltanto
	var meta: float = -forza * clampf(resta / (1.6 * U) - 0.35, -0.15, 1.0) - _nives.gravita * delta
	if _nives.velocity.y > meta:
		_nives.velocity.y = maxf(_nives.velocity.y - SPINTA * delta, meta)
	_nives.balzo_disponibile = true


func _draw() -> void:
	var fw := _bocca.get_width() / 4.0
	var fh := float(_bocca.get_height())
	if _k > 0.0:
		_disegna_aria()
		var vw := _vortice.get_width() / 4.0
		var vh := float(_vortice.get_height())
		draw_texture_rect_region(_vortice, Rect2(-vw * 0.5, -vh * _k + 2.0, vw, vh * _k), Rect2(int(_t * 12.0) % 4 * vw, 0, vw, vh), Color(1, 1, 1, 0.75 * _k))
	var posa := 0
	if viva:
		posa = 2
	elif _da > 0.0:
		posa = 1 if _da < PREAVVISO * 0.65 else 2
	draw_texture_rect_region(_bocca, Rect2(-fw * 0.5, 12.0 - fh, fw, fh), Rect2(posa * fw, 0, fw, fh))


## Anelli di sabbia che salgono, più radi verso la cima: si vede fin dove porta la corrente.
func _disegna_aria() -> void:
	var m := larghezza * 0.5
	draw_rect(Rect2(-m, -altezza, larghezza, altezza), Color(1.0, 0.85, 0.6, 0.07 * _k))
	var n := int(altezza / 26.0)
	for i in n:
		var q := fposmod(float(i) / n + _t * forza * 0.8 / altezza, 1.0)
		var y := -q * altezza
		var a := _k * 0.75 * minf(1.0, (1.0 - q) * 4.0)
		var r := m * (0.55 + 0.4 * absf(sin(i * 2.4 + _t * 2.0)))
		var x := sin(i * 1.7 + _t * 5.0) * m * 0.2
		var pts := PackedVector2Array()
		for j in 9:
			var ang := lerpf(0.15, 0.85, j / 8.0) * PI
			pts.append((Vector2(x - cos(ang) * r, y + sin(ang) * 6.0)).round())
		draw_polyline(pts, Color(0.98, 0.84, 0.56, a), 2.0)
		draw_rect(Rect2(roundf(sin(i * 5.1) * m * 0.9), roundf(y - 9.0), 2, 7), Color(1.0, 0.93, 0.75, a * 0.7))
