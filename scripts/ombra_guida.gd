extends Node2D
## Un'ombra color ambra di Nives che ripete la mossa da imparare, con i tasti da premere sopra la testa.
## Sta nel punto in cui la mossa serve davvero e sparisce quando la giocatrice l'ha usata.
## Ogni passo: [posa, secondi, spostamento in unità, tasti].

const U := 29.0
const COLORE := Color(1.0, 0.78, 0.42)
const PALLA := preload("res://assets/b_1_montagna/oggetti/valanga_1.png")
const ONDA := preload("res://assets/c_1_grotta/oggetti/eco.png")
const ARCO := preload("res://assets/d_1_deserto/oggetti/arco.png")
const CALAMITA := preload("res://assets/e_1_citta/oggetti/calamita.png")
const PASSI := {
	"rotola": [
		["ferma", 0.7, 0.0, ""],
		["raccolta", 0.25, 0.0, "K"],
		["rotola", 1.9, 10.5, "K + D"],
		["ferma", 0.5, 0.0, ""],
	],
	"ruota": [  # dentro la ruota a sfera: si corre restando sul posto
		["ferma", 0.6, 0.0, ""],
		["raccolta", 0.25, 0.0, "K"],
		["rotola", 2.4, 0.0, "K + D"],
		["ferma", 0.5, 0.0, ""],
	],
	"mina": [
		["ferma", 0.7, 0.0, ""],
		["accovacciata", 0.5, 0.0, "S"],
		["lascia_mina", 0.35, 0.0, "S + J"],
		["corsa", 0.7, -4.5, "A"],
		["ferma", 1.1, 0.0, ""],
	],
	"mina_ferma": [  # la mina posata accanto a un bersaglio, senza allontanarsi: a Nives non fa male
		["ferma", 0.7, 0.0, ""],
		["accovacciata", 0.5, 0.0, "S"],
		["lascia_mina", 0.35, 0.0, "S + J"],
		["ferma", 1.6, 0.0, ""],
	],
	"vento": [
		["ferma", 0.6, 0.0, ""],
		["corsa", 0.45, 3.4, "D"],
		["salto", 0.5, 4.6, "Spazio"],
		["balzo", 0.7, 6.4, "Spazio + D"],
		["ferma", 0.6, 0.0, ""],
	],
	"valanga": [
		["ferma", 0.7, 0.0, ""],
		["spara", 0.45, 0.0, "J"],
		["ferma", 1.9, 0.0, ""],
	],
	"eco": [
		["ferma", 0.7, 0.0, ""],
		["spara", 0.5, 0.0, "J"],
		["ferma", 1.0, 0.0, ""],
	],
	"folgore": [
		["ferma", 0.7, 0.0, ""],
		["spara", 0.5, 0.0, "J"],
		["ferma", 1.0, 0.0, ""],
	],
	"calamita": [
		["ferma", 0.7, 0.0, ""],
		["spara", 0.5, 0.0, "J"],
		["ferma", 1.5, 0.0, ""],
	],
	"suona": [
		["ferma", 0.7, 0.0, ""],
		["spara", 0.8, 0.0, "J"],
		["corsa", 0.8, -5.0, "A"],
		["ferma", 0.9, 0.0, ""],
	],
	"ripara": [
		["ferma", 0.5, 0.0, ""],
		["corsa", 0.7, -4.5, "A"],
		["spara", 1.6, 0.0, "D, poi J"],
		["ferma", 0.4, 0.0, ""],
	],
}

var mossa := "rotola"
var verso := 1.0  # -1: la mina la posa verso sinistra (solo "mina_ferma")
var tinta := Color(COLORE, 0.6)  # più chiara e piena dove lo sfondo ha gli stessi colori
var quando := Callable()  # se c'è, l'ombra compare solo quando restituisce true
var soglia: RefCounted  # soglia_arma.gd: con un'arma nuova, dice anche a parole che cosa fare
var imparata := Callable()  # quando restituisce true l'ombra se ne va

var _misure := {}
var _tex := {}  # le texture vanno tenute: caricate dentro _draw e subito lasciate si disegnano bianche
var _t := 0.0
var _forza := 0.0
var _finita := false


func _ready() -> void:
	z_index = 3
	_misure = JSON.parse_string(FileAccess.get_file_as_string("res://assets/nives/animazioni.json"))


func _process(delta: float) -> void:
	if not _finita and imparata.is_valid() and imparata.call():
		_finita = true
	if soglia and not _finita:
		soglia.guarda(self)
	var nives := get_tree().get_first_node_in_group("giocatrice") as Node2D
	var vicina := nives != null and absf(nives.global_position.x - global_position.x) < 14.0 * U
	if quando.is_valid() and not quando.call():
		vicina = false
	var prima := _forza
	_forza = move_toward(_forza, 1.0 if vicina and not _finita else 0.0, delta * 2.5)
	if _forza <= 0.0:
		_t = 0.0  # la dimostrazione ricomincia da capo quando ci si avvicina
		if _finita:
			queue_free()
	else:
		_t += delta
	if _forza > 0.0 or prima > 0.0:
		queue_redraw()


func _draw() -> void:
	if _forza <= 0.0:
		return
	var passi: Array = PASSI[mossa]
	var durata := 0.0
	for p in passi:
		durata += p[1]
	var t := fmod(_t, durata)
	# l'ombra entra ed esce in dissolvenza a ogni giro
	var alfa := _forza * minf(1.0, minf(t, durata - t) / 0.25)
	var x := 0.0
	for p in passi:
		if t >= p[1]:
			t -= p[1]
			x += p[2] * U
			continue
		if mossa == "mina" and (x < 0.0 or p[0] == "corsa") or mossa == "mina_ferma" and fmod(_t, durata) > durata - 1.6:
			_disegna_mina(alfa)
		if _t_colpo(durata) >= 0.0:
			match mossa:
				"valanga": _disegna_palla(_t_colpo(durata), alfa)
				"eco": _disegna_onda(_t_colpo(durata), alfa)
				"folgore": _disegna_arco(_t_colpo(durata), alfa)
				"calamita": _disegna_calamita(_t_colpo(durata), alfa)
		var su := 0.0
		if p[0] in ["salto", "balzo"]:  # l'arco del doppio salto
			su = sin(t / p[1] * PI * 0.5) * 2.4 * U if p[0] == "salto" else 2.4 * U * (1.0 - pow(t / p[1], 2.0)) + sin(t / p[1] * PI) * 1.2 * U
		_disegna_posa(p[0], t, x + p[2] * U * t / p[1], p[2] < 0.0 or verso < 0.0, alfa, su)
		if p[3] != "":
			_disegna_tasti(Comandi.adatta_tasti(p[3]), x + p[2] * U * t / p[1], alfa)
		return


func _texture(nome: String) -> Texture2D:
	if not _tex.has(nome):
		_tex[nome] = load("res://assets/nives/%s.png" % nome)
	return _tex[nome]


func _disegna_posa(posa: String, t: float, x: float, a_sinistra: bool, alfa: float, su := 0.0) -> void:
	var d: Dictionary = _misure[posa]
	var n := int(d["fotogrammi"])
	var i := int(t * d["fps"])
	i = i % n if d["ciclo"] else mini(i, n - 1)
	var m := Vector2(d["larghezza"], d["altezza"])
	var alto: float = -18.0 - m.y * 0.5 if d["sfera"] else -m.y
	draw_set_transform(Vector2(roundf(x), -roundf(su)), 0.0, Vector2(-1 if a_sinistra else 1, 1))
	draw_texture_rect_region(_texture(posa), Rect2(Vector2(-m.x * 0.5, alto), m),
		Rect2(Vector2(i * m.x, 0), m), Color(tinta, tinta.a * alfa))
	draw_set_transform(Vector2.ZERO)


## Secondi da quando l'ombra ha sparato: prima è negativo. Solo per le mosse che mostrano un'arma.
func _t_colpo(durata: float) -> float:
	return fmod(_t, durata) - 0.85


## La palla cade a terra poco più avanti e rotola via.
func _disegna_palla(t: float, alfa: float) -> void:
	var q := Vector2(0.6 * U + t * 9.0 * U, minf(-1.3 * U + 9.0 * U * t * t * 2.0, -6.0))
	var tex: Texture2D = PALLA
	draw_set_transform(q.round(), t * 14.0)
	draw_texture(tex, -tex.get_size() * 0.5, Color(COLORE, 0.85 * alfa * clampf((1.5 - t) * 3.0, 0.0, 1.0)))
	draw_set_transform(Vector2.ZERO)


## L'onda avanza allargandosi e si spegne dopo 6 unità, come quella vera.
func _disegna_onda(t: float, alfa: float) -> void:
	if t < 0.4:
		_fotogramma(ONDA, 4, mini(int(t * 10.0), 3), Vector2((0.8 + t * 15.0) * U, -1.25 * U), 0.9 * alfa)


## L'arco scatta e trema per un istante.
func _disegna_arco(t: float, alfa: float) -> void:
	if t < 0.35:
		_fotogramma(ARCO, 4, 1 + int(t * 24.0) % 2, Vector2(2.3 * U, -1.25 * U), 0.95 * alfa)


## La palla vola poco, si ferma, attira e scoppia.
func _disegna_calamita(t: float, alfa: float) -> void:
	if t > 1.25:
		return
	var p := Vector2(minf(0.7 * U + t * 13.0 * U, 3.4 * U), -1.25 * U)
	var ferma := t > 0.22
	_fotogramma(CALAMITA, 6, 0 if not ferma else 1 if t < 1.0 else 3, p, 0.9 * alfa)
	if ferma and t < 1.0:
		for i in 2:
			var k := 1.0 - fmod(t * 2.2 + i * 0.5, 1.0)
			draw_arc(p, 10.0 + 2.0 * U * k, 0, TAU, 32, Color(COLORE, 0.6 * (1.0 - k) * alfa), 1.5)


func _fotogramma(tex: Texture2D, quanti: int, i: int, centro: Vector2, alfa: float) -> void:
	var m := Vector2(tex.get_width() / float(quanti), tex.get_height())
	draw_texture_rect_region(tex, Rect2((centro - m * 0.5).round(), m), Rect2(Vector2(i * m.x, 0), m), Color(COLORE, alfa))


func _disegna_mina(alfa: float) -> void:
	var tex: Texture2D = _texture("mina")
	draw_texture_rect(tex, Rect2(Vector2(roundf(verso * 0.6 * U - tex.get_width() * 0.5), -tex.get_height() + 2), tex.get_size()), false, Color(1, 1, 1, 0.85 * alfa))


func _disegna_tasti(testo: String, x: float, alfa: float) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	# in alto, sopra la testa: la sfera passa sotto i muri bassi, ma i tasti restano leggibili
	var r := Rect2(roundf(x - w * 0.5) - 6, -88, w + 12, 18)
	draw_rect(r, Color(0.12, 0.06, 0.1, 0.85 * alfa))
	draw_rect(r, Color(COLORE, alfa), false, 1.0)
	draw_string(font, r.position + Vector2(6, 13), testo, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.93, 0.8, alfa))
