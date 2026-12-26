extends CanvasLayer
## La mappa del viaggio, quando comincia un bioma nuovo (scelta di Francesco): il sentiero percorso, le tappe superate
## e l'elmo di Nives che ripercorre il bioma appena finito e arriva alla prima tappa del seguente. Si chiude da sola o con Spazio, ed emette `finita`.
## Il fondo viene da tools/prepara_apertura.py; sentiero, tappe e scritte li disegna il codice.

signal finita

const CAMMINO := 3.2  # secondi che l'elmo impiega per ripercorrere il bioma
const DURATA := 6.0
const PER_BIOMA := 4  # tappe di ogni bioma
const BIOMI := ["Il mare prosciugato", "La montagna", "La grotta", "Il deserto di vetro", "La città riemersa"]
## Posto sulla mappa e nome di ogni tappa, nell'ordine di gioco.ECOSISTEMI (prova_apertura.gd controlla i nomi).
const TAPPE := [
	[Vector2(38, 246), "La Salina dei Relitti"], [Vector2(96, 214), "Il porto arenato"],
	[Vector2(148, 238), "La flotta nella tempesta"], [Vector2(88, 157), "La lanterna del faro"],
	[Vector2(178, 151), "I Tornanti"], [Vector2(259, 91), "Le Teleferiche"],
	[Vector2(222, 48), "La Cresta Bianca"], [Vector2(214, 178), "La bocca della grotta"],
	[Vector2(230, 248), "La Gola Buia"], [Vector2(272, 262), "Il Bosco Pallido"],
	[Vector2(334, 234), "Il Geode"], [Vector2(390, 252), "Il muro di luce"],
	[Vector2(434, 212), "Le Dune Lucide"], [Vector2(408, 168), "Il Bosco dei Fulmini"],
	[Vector2(447, 150), "La Cattedrale del Vento"], [Vector2(486, 178), "L'ultima duna"],
	[Vector2(546, 172), "I Tetti Sepolti"], [Vector2(512, 222), "Le Condotte"],
	[Vector2(606, 156), "Il Cantiere"], [Vector2(590, 240), "Il cimitero delle macchine"],
]
const INCHIOSTRO := Color(0.2, 0.09, 0.1)
const OTTONE := Color(1.0, 0.78, 0.38)
const CARTA := Color(0.93, 0.86, 0.72)

var a := PER_BIOMA  # indice della tappa verso cui si va, la prima di un bioma; si parte dalla prima di quello finito
var _t := 0.0
var _foglio := Node2D.new()
var _nero: ColorRect
var _elmo: Texture2D = preload("res://assets/apertura/elmo.png")
var _finita := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 12
	var fondo := Sprite2D.new()
	fondo.texture = preload("res://assets/apertura/mappa.png")
	fondo.centered = false
	add_child(fondo)
	add_child(_foglio)
	_foglio.draw.connect(_disegna)
	_scritta(Caratteri.DIM_MEDIO, 292.0, BIOMI[a / PER_BIOMA], INCHIOSTRO).add_theme_font_override("font", Caratteri.MEDIO)
	_scritta(11, 317.0, tr("Prima tappa: %s") % tr(TAPPE[a][1]), Color(0.45, 0.2, 0.14))
	_scritta(9, 340.0, Comandi.adatta("Spazio: prosegui"), Color(0.5, 0.3, 0.22))
	_nero = ColorRect.new()
	_nero.color = Color.BLACK
	_nero.size = Vector2(640, 360)
	add_child(_nero)


func _scritta(dim: int, y: float, testo: String, colore: Color) -> Label:
	var l := Label.new()
	l.text = testo
	l.position = Vector2(0, y)
	l.size = Vector2(640, dim + 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", dim)
	l.add_theme_color_override("font_color", colore)
	add_child(l)
	return l


func _process(delta: float) -> void:
	_t += delta
	if _t > 0.4 and _t < DURATA and ["salto", "sparo", "conferma", "pausa"].any(func(x): return Input.is_action_just_pressed(x)):
		_t = DURATA
	_nero.color.a = maxf(1.0 - _t / 0.35, (_t - DURATA) / 0.3)
	_foglio.queue_redraw()
	if _t >= DURATA + 0.35 and not _finita:
		_finita = true
		finita.emit()


## Vero se la tappa `i` è la prima di un bioma, escluso quello da cui si comincia a giocare.
static func cambia_bioma(i: int) -> bool:
	return i > 0 and i < TAPPE.size() and i % PER_BIOMA == 0


## Punto del sentiero fra la tappa i e la seguente: una curva leggera, ora da un lato ora dall'altro.
static func sentiero(i: int, k: float) -> Vector2:
	var da: Vector2 = TAPPE[i][0]
	var fino: Vector2 = TAPPE[i + 1][0]
	var mezzo := (da + fino) * 0.5 + (fino - da).orthogonal() * (0.16 if i % 2 == 0 else -0.16)
	return da.lerp(mezzo, k).lerp(mezzo.lerp(fino, k), k)


func _disegna() -> void:
	# cammino fatto, in tappe: la parte intera è l'ultima toccata, il resto quanto manca alla seguente
	var fin_qui := a - PER_BIOMA + PER_BIOMA * smoothstep(0.0, 1.0, clampf((_t - 0.6) / CAMMINO, 0.0, 1.0))
	for i in TAPPE.size() - 1:
		var lungo: float = TAPPE[i][0].distance_to(TAPPE[i + 1][0])
		var punti := int(lungo / 6.0)
		for j in range(1, punti):
			var q := float(j) / punti
			var fatto := i + q <= fin_qui
			if not fatto and i >= a:
				continue  # il resto del viaggio non si vede ancora
			var p := sentiero(i, q).round()
			_foglio.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), INCHIOSTRO)
			_foglio.draw_rect(Rect2(p - Vector2(1, 1), Vector2(2, 2)), OTTONE if fatto else Color(0.6, 0.5, 0.48))
	for i in TAPPE.size():
		if i > a:
			break
		_tappa(TAPPE[i][0], i % PER_BIOMA == PER_BIOMA - 1, i <= fin_qui and i < a, i == a)
	var tratto := mini(int(fin_qui), a - 1)
	var cammina := fin_qui > a - PER_BIOMA and fin_qui < a
	var qui := sentiero(tratto, fin_qui - tratto).round() - Vector2(0, 17 + (absf(roundf(sin(_t * 9.0) * 2.0)) if cammina else 0.0))
	_foglio.draw_texture(_elmo, qui - _elmo.get_size() * 0.5)


func _tappa(p: Vector2, boss: bool, fatta: bool, meta: bool) -> void:
	var r := 6.0 if boss else 4.0
	if meta:
		_foglio.draw_arc(p, r + 4.0 + roundf(sin(_t * 5.0) * 1.5), 0.0, TAU, 24, OTTONE, 1.0)
	_foglio.draw_circle(p, r + 1.0, INCHIOSTRO)
	_foglio.draw_circle(p, r, OTTONE if fatta else CARTA)
	if boss:
		_foglio.draw_circle(p, 3.0, INCHIOSTRO)
		_foglio.draw_circle(p, 1.5, Color(0.95, 0.4, 0.2))
