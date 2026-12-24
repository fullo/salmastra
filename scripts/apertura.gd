extends CanvasLayer
## La scena d'apertura: cinque quadri con una riga di testo ciascuno, prima di una partita nuova. Spazio passa al
## quadro seguente, Esc salta tutto; senza toccare niente scorre da sola. Alla fine emette `finita`.
## Grafica da tools/prepara_apertura.py.

signal finita

const DURATA := 7.5
const DISSOLVENZA := 0.9
const SCORRE := 32.0  # i quadri sono più larghi dello schermo e scorrono piano
## Testo, verso dello scorrimento, luci [posto nel quadro, raggio, forza].
const QUADRI := [
	["Una volta qui c'era il mare,\ne il faro della Salina riportava a casa le barche.", 1.0, [[Vector2(70, 110), 210.0, 0.30]]],
	["Poi vennero le macchine e bevvero il mare.\nLa gente raccolse le sue cose e se ne andò.", 1.0, [[Vector2(70, 110), 210.0, 0.30]]],
	["Il faro si è spento da secoli.\nLa sua lente è in pezzi, dispersa fra i relitti.", -1.0, []],
	["Nives Arcà cerca relitti.\nIn fondo a una stiva trova una lanterna che arde ancora.", 1.0, [[Vector2(284, 250), 130.0, 0.45]]],
	["Se arde una lanterna, può riaccendersi anche il faro.\nNives si mette in cammino.", -1.0, [[Vector2(328, 262), 40.0, 0.5]]],
]

var indice := -1
var _t := 0.0
var _quadro: Node2D
var _testo: Label
var _aiuto: Label
var _nero: ColorRect
var _attesa := 0.4  # il tasto che ha scelto «Nuova partita» non deve saltare il primo quadro
var _chiude := -1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 12
	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.size = Vector2(640, 360)
	add_child(fondo)
	var ombra := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.05, 0.02, 0.05, 0.0))
	g.set_color(1, Color(0.05, 0.02, 0.05, 0.85))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_to = Vector2(0, 1)
	t.width = 4
	t.height = 90
	ombra.texture = t
	ombra.position = Vector2(0, 270)
	ombra.size = Vector2(640, 90)
	ombra.z_index = 1
	add_child(ombra)
	_testo = _etichetta(12, Color(1.0, 0.93, 0.82), 304.0)
	_aiuto = _etichetta(9, Color(1.0, 0.75, 0.45, 0.8), 343.0)
	_aiuto.text = "Spazio: avanti   ·   Esc: salta"
	_nero = ColorRect.new()
	_nero.color = Color(0, 0, 0, 0)
	_nero.size = Vector2(640, 360)
	_nero.z_index = 3
	add_child(_nero)
	avanti()


func _etichetta(dim: int, colore: Color, y: float) -> Label:
	var l := Label.new()
	l.position = Vector2(0, y)
	l.size = Vector2(640, dim + 6)
	l.z_index = 2
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", dim)
	l.add_theme_color_override("font_color", colore)
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.03, 0.07))
	l.add_theme_constant_override("outline_size", 4)
	add_child(l)
	return l


## Il quadro seguente entra in dissolvenza sopra quello di prima; dopo l'ultimo si chiude sul nero.
func avanti() -> void:
	if _chiude >= 0.0:
		return
	if indice + 1 >= QUADRI.size():
		salta()
		return
	indice += 1
	_t = 0.0
	if _quadro:
		var vecchio := _quadro
		create_tween().tween_callback(vecchio.queue_free).set_delay(DISSOLVENZA)
	_quadro = Node2D.new()
	var s := Sprite2D.new()
	s.texture = load("res://assets/apertura/quadro_%d.png" % (indice + 1))
	s.centered = false
	_quadro.add_child(s)
	for l in QUADRI[indice][2]:
		_quadro.add_child(LuceRadiale.crea(l[0], l[1], l[2]))
	_quadro.modulate.a = 0.0
	add_child(_quadro)
	_testo.text = QUADRI[indice][0]
	_disponi()


func salta() -> void:
	if _chiude < 0.0:
		_chiude = 0.0


func _process(delta: float) -> void:
	_t += delta
	_attesa -= delta
	if _chiude >= 0.0:
		_chiude += delta
		_nero.color.a = clampf(_chiude / 0.6, 0.0, 1.0)
		if _chiude >= 0.7:
			set_process(false)
			finita.emit()
		return
	if _attesa <= 0.0:
		if Input.is_action_just_pressed("pausa") or Input.is_action_just_pressed("indietro"):
			salta()
			return
		if ["salto", "sparo", "conferma"].any(func(a): return Input.is_action_just_pressed(a)):
			_attesa = 0.25
			avanti()
			return
	if _t >= DURATA:
		avanti()
	_disponi()


func _disponi() -> void:
	var k := clampf(_t / (DURATA + DISSOLVENZA), 0.0, 1.0)
	_quadro.modulate.a = clampf(_t / DISSOLVENZA, 0.0, 1.0)
	_quadro.position = Vector2(-roundf(SCORRE * (k if QUADRI[indice][1] > 0.0 else 1.0 - k)), -9)
	_testo.modulate.a = clampf((_t - 0.5) / 0.6, 0.0, 1.0)
