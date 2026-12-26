extends Node2D
## La scena finale: la Piovra blocca l'ultima draga e l'acqua torna, poca, in tutte le regioni.
## Parte quando lo stage del boss chiama Partita.vinci(); alla fine dei titoli di coda, o se si
## saltano, emette "finito". Progetto: docs/bioma-e.md, «L'animazione di fine gioco».
##
## Tutto dipende solo dal tempo trascorso: ogni quadro ha una funzione che riceve i suoi secondi e
## dispone le figure. Così si può saltare a un istante qualunque (vai_a) senza ripetere il resto.
## Grafica da tools/prepara_finale.py, suoni da tools/genera_suoni_finale.py.

signal finito

const Q := "res://assets/finale/quadri/"
const F := "res://assets/finale/figure/"
const ACQUA := preload("res://shaders/acqua_finale.gdshader")
const TENUTA := 1.0  # secondi di tasto premuto per saltare
const TASTI_SALTO := ["salto", "pausa", "sparo"]
const CIELO := 140  # righe di cielo aggiunte sopra la salina
const VELOCITA_TITOLI := 26.0  # pixel al secondo

## Ogni quadro: nome, durata, dissolvenza d'ingresso, e se passa dal nero.
const SCALETTA := [
	["draga", 12.0, 0.6, true],
	["bocca", 10.0, 1.2, true],
	["rivolo", 10.0, 1.0, false],
	["mano", 9.0, 0.6, false],
	["citta", 6.0, 1.2, false],
	["deserto", 6.0, 1.0, false],
	["grotta", 6.0, 1.0, false],
	["montagna", 6.0, 1.0, false],
	["salina", 23.0, 1.2, false],
	["germoglio", 6.0, 0.8, false],
	["riposo", 15.0, 1.0, false],
	["titoli", 0.0, 2.0, false],  # la durata dipende dalla lunghezza dei titoli
]

## Titoli di coda voluti da Francesco: fullo in ogni ruolo di direzione, Claude in varie lingue per codice e
## musica, Banana, Gemini e Gemelli per tutta la parte visiva.
const TITOLI := [
	["Direzione", [
		["Amministratore delegato", "fullo"], ["Produttore esecutivo", "fullo"], ["Produttore", "fullo"],
		["Direttore dello studio", "fullo"], ["Direttore creativo", "fullo"], ["Direttore del gioco", "fullo"],
		["Direttore tecnico", "fullo"], ["Direttore operativo", "fullo"], ["Direttore finanziario", "fullo"],
		["Direttore commerciale", "fullo"], ["Responsabile del prodotto", "fullo"],
		["Responsabile di progetto", "fullo"], ["Responsabile dello sviluppo", "fullo"],
		["Responsabile della qualità", "fullo"], ["Responsabile dei collaudi", "fullo"],
		["Responsabile del marketing", "fullo"], ["Responsabile della comunità", "fullo"],
		["Responsabile delle risorse umane", "fullo"], ["Responsabile dei responsabili", "fullo"]]],
	["Codice", [
		["Programmazione del gioco", "Claude"], ["Movimento di Nives", "Claudio"], ["Forma a sfera", "Claudia"],
		["Nemici", "Cláudio"], ["Boss intermedi", "Klaudia"], ["Mega boss", "Claudius"],
		["Livelli", "Claudi"], ["Segreti", "Клавдия"], ["Armi", "Klaudiusz"],
		["Vento, sabbia e acqua", "Klaudie"], ["Strumenti", "Claudiu"], ["Prove automatiche", "Κλαύδιος"]]],
	["Musica e suoni", [
		["Composizione", "Claudia"], ["Arrangiamenti", "Claudine"], ["Sintesi sonora", "Клавдий"],
		["Effetti sonori", "Klaudio"], ["Campane", "Claudette"], ["Silenzi", "Claude"]]],
	["Arte, design e grafica", [
		["Direzione artistica", "Banana"], ["Design visivo", "Gemini"], ["Personaggi", "Gemelli"],
		["Creature", "Banana"], ["Boss", "Gemini"], ["Fondali", "Gemelli"], ["Scenari e oggetti", "Banana"],
		["Animazioni", "Gemini"], ["Effetti visivi", "Gemelli"], ["Tavolozza", "Banana"],
		["Quadri del finale", "Gemini, Gemelli e Banana"]]],
	["Motore", [["Godot Engine, licenza MIT", "godotengine.org"]]],
]

var t := 0.0  # secondi dall'inizio
var durata_titoli := 60.0
var concluso := false
var _inizi: Array[float] = []
var _attivi := {}  # indice -> quadro costruito
var _misure: Dictionary
var _velo: ColorRect
var _aiuto: Label
var _barra: ColorRect
var _tenuto := 0.0
var _aiuto_t := 0.0
var _rilasciato := false  # il tasto tenuto dalla lotta col boss non deve saltare la scena
var _rivolo: AudioStreamPlayer
var _brano := ""


## Un quadro della scaletta: il gruppo che si dissolve tutto insieme e le figure con nome.
class Quadro extends CanvasGroup:
	var mondo := Node2D.new()
	var f := {}  # nome -> nodo
	var prima := -1.0  # istante del fotogramma precedente, per i suoni

	func _init() -> void:
		add_child(mondo)

	## Vero nel solo fotogramma in cui il tempo supera s.
	func scatta(s: float, ora: float) -> bool:
		return prima < s and ora >= s and ora - s < 0.25


func _ready() -> void:
	_misure = JSON.parse_string(FileAccess.get_file_as_string(F + "figure.json"))
	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.size = Vector2(640, 360)
	fondo.z_index = -10
	add_child(fondo)
	var sopra := CanvasLayer.new()
	sopra.layer = 5
	add_child(sopra)
	_velo = ColorRect.new()
	_velo.color = Color.BLACK
	_velo.size = Vector2(640, 360)
	sopra.add_child(_velo)
	_aiuto = _testo(Comandi.adatta("Tieni premuto Spazio per saltare"), 10, Color(1.0, 0.9, 0.75))
	_aiuto.position = Vector2(0, 334)
	_aiuto.modulate.a = 0.0
	sopra.add_child(_aiuto)
	_barra = ColorRect.new()
	_barra.color = Color(1.0, 0.78, 0.45)
	_barra.position = Vector2(250, 351)
	_barra.size = Vector2(0, 2)
	sopra.add_child(_barra)
	_rivolo = AudioStreamPlayer.new()
	_rivolo.bus = "Effetti"
	_rivolo.stream = load("res://assets/suoni/rivolo_continuo.wav")
	_rivolo.volume_db = -80.0
	_rivolo.finished.connect(func(): _rivolo.play())
	add_child(_rivolo)
	durata_titoli = _altezza_titoli() / VELOCITA_TITOLI + SALUTO + 2.5
	var s := 0.0
	for v in SCALETTA:
		_inizi.append(s)
		s += durata_di(v[0])
	Suoni.musica("")
	_aggiorna()


func durata_di(nome: String) -> float:
	for v in SCALETTA:
		if v[0] == nome:
			return durata_titoli if nome == "titoli" else v[1]
	return 0.0


func inizio_di(nome: String) -> float:
	for i in SCALETTA.size():
		if SCALETTA[i][0] == nome:
			return _inizi[i]
	return 0.0


func durata_totale() -> float:
	return inizio_di("titoli") + durata_titoli


## Salta a un istante (serve al tasto di salto e alle prove).
func vai_a(quando: float) -> void:
	t = quando
	_aggiorna()


func _process(delta: float) -> void:
	if concluso:
		return
	t += delta
	_salto(delta)
	if t >= durata_totale():
		concludi()
		return
	_aggiorna()


func concludi() -> void:
	if concluso:
		return
	concluso = true
	_velo.color.a = 1.0
	_aiuto.modulate.a = 0.0
	_barra.size.x = 0.0
	_rivolo.stop()
	Suoni.vento(0.0)
	Suoni.musica("")
	finito.emit()


func _exit_tree() -> void:
	Suoni.vento(0.0)


func _salto(delta: float) -> void:
	var premuto := false
	for a in TASTI_SALTO:
		premuto = premuto or Input.is_action_pressed(a)
	if not premuto:
		_rilasciato = true
		_tenuto = 0.0
	elif _rilasciato:
		_tenuto += delta
		_aiuto_t = 2.5
	_aiuto_t -= delta
	_aiuto.modulate.a = clampf(_aiuto_t * 2.0, 0.0, 1.0)
	_barra.size.x = 140.0 * clampf(_tenuto / TENUTA, 0.0, 1.0)
	if _tenuto >= TENUTA:
		_tenuto = 0.0
		_rilasciato = false
		_aiuto_t = 0.0
		if t < inizio_di("titoli"):
			vai_a(inizio_di("titoli"))
		else:
			t = durata_totale()


# --- Regia ---------------------------------------------------------------------------------

func _aggiorna() -> void:
	var buio := 0.0
	for i in SCALETTA.size():
		var nome: String = SCALETTA[i][0]
		var entrata: float = SCALETTA[i][2]
		var dal_nero: bool = SCALETTA[i][3]
		var ora := t - _inizi[i]
		var fine := durata_di(nome)
		# resta acceso sotto il quadro che gli si dissolve sopra
		var coda: float = 0.0 if i + 1 >= SCALETTA.size() or SCALETTA[i + 1][3] else SCALETTA[i + 1][2]
		if ora < 0.0 or ora >= fine + coda:
			if _attivi.has(i):
				_attivi[i].queue_free()
				_attivi.erase(i)
			continue
		if not _attivi.has(i):
			_attivi[i] = call("_crea_" + nome)
			_attivi[i].z_index = i
			_attivi[i].prima = ora - 0.001 if ora > 0.1 else -1.0
			add_child(_attivi[i])
		var q: Quadro = _attivi[i]
		call("_muovi_" + nome, q, ora)
		q.prima = ora
		if dal_nero:
			buio = maxf(buio, 1.0 - ora / entrata)
		else:
			q.self_modulate.a = clampf(ora / entrata, 0.0, 1.0)
		if i + 1 >= SCALETTA.size() or SCALETTA[i + 1][3]:
			buio = maxf(buio, 1.0 - (fine - ora) / (2.0 if nome == "titoli" else 0.7))
	_velo.color.a = clampf(buio, 0.0, 1.0)
	_ambiente()


## Vento, scroscio e musica: dipendono solo dall'istante.
func _ambiente() -> void:
	var viaggio := inizio_di("citta")
	var brano := ""
	if t >= inizio_di("titoli"):
		brano = "coda"
	elif t >= viaggio:
		brano = "finale"
	if brano != _brano:
		_brano = brano
		Suoni.musica(brano)
	var silenzio := smoothstep(5.5, 9.0, t)  # ferma la draga, resta solo il vento
	Suoni.vento(0.22 * silenzio * (1.0 - smoothstep(viaggio - 3.0, viaggio + 2.0, t)))
	var acqua := inizio_di("bocca") + 5.0
	var forza := smoothstep(acqua, acqua + 4.0, t) * (1.0 - 0.65 * smoothstep(viaggio, viaggio + 3.0, t))
	forza *= 1.0 - smoothstep(inizio_di("titoli") - 3.0, inizio_di("titoli") + 2.0, t)
	if forza <= 0.01 or Suoni.muto:
		_rivolo.stop()
	else:
		if not _rivolo.playing:
			_rivolo.play()
		_rivolo.volume_db = linear_to_db(forza * 0.5)


# --- Mattoni -------------------------------------------------------------------------------

func _quadro(q: Quadro, nome: String, file: String, pos := Vector2.ZERO) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(Q + file + ".png")
	s.centered = false
	s.position = pos
	q.mondo.add_child(s)
	q.f[nome] = s
	return s


## Quadro che passa dall'asciutto al bagnato.
func _coppia(q: Quadro, nome: String, prima: String, dopo: String, corso: String, lunghezza: float, corrente := 1.0) -> Sprite2D:
	var s := _quadro(q, nome, prima)
	var m := ShaderMaterial.new()
	m.shader = ACQUA
	m.set_shader_parameter("dopo", load(Q + dopo + ".png"))
	m.set_shader_parameter("corso", load(Q + corso + ".png"))
	m.set_shader_parameter("lunghezza", lunghezza)
	m.set_shader_parameter("corrente", corrente)
	s.material = m
	return s


func _acqua(s: Sprite2D, avanza: float, dissolvi := -1.0) -> void:
	s.material.set_shader_parameter("avanza", avanza)
	s.material.set_shader_parameter("dissolvi", dissolvi)
	s.material.set_shader_parameter("tempo", t)


## Figura a fotogrammi, appoggiata sul punto in basso al centro.
func _figura(padre: Node, q: Quadro, nome: String, file: String, pos := Vector2.ZERO) -> Sprite2D:
	var s := Sprite2D.new()
	padre.add_child(s)
	q.f[nome] = s
	s.position = pos
	_posa(s, file, 0)
	return s


func _posa(s: Sprite2D, file: String, fotogramma: int) -> void:
	var m: Dictionary = _misure[file]
	if s.get_meta("file", "") != file:
		s.set_meta("file", file)
		s.frame = 0
		s.texture = load(F + file + ".png")
		s.hframes = int(m.n)
		s.offset = Vector2(0, -floorf(m.h / 2.0))
	s.frame = posmod(fotogramma, int(m.n))


## Interpola fra istanti chiave [[tempo, valore], ...] con partenze e arrivi morbidi.
static func _chiavi(k: Array, ora: float) -> float:
	if ora <= k[0][0]:
		return k[0][1]
	for i in range(1, k.size()):
		if ora < k[i][0]:
			return lerpf(k[i - 1][1], k[i][1], smoothstep(k[i - 1][0], k[i][0], ora))
	return k[-1][1]


static func _testo(testo: String, dim: int, colore: Color) -> Label:
	var l := Label.new()
	l.text = testo
	l.size = Vector2(640, dim + 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", dim)
	Caratteri.titolo(l, dim)
	l.add_theme_color_override("font_color", colore)
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.04, 0.1))
	l.add_theme_constant_override("outline_size", 6 if dim > 20 else 3)
	return l


# --- 1. La draga si ferma --------------------------------------------------------------------

const PERNO := Vector2(435, 216)
const FERMA := 5.2  # la ruota si blocca
## Quanto ha girato la ruota: gira, strappa, cede, si ferma con un contraccolpo.
const GIRO := [[0.0, 0.0], [1.4, -1.26], [1.75, -1.24], [2.5, -1.80], [2.95, -1.78], [3.6, -2.12], [4.35, -2.10],
	[4.95, -2.36], [5.2, -2.26], [5.4, -2.29]]
const STRAPPI := [1.4, 2.5, 3.6]
const BATTITI := [0.15, 0.95, 1.9, 3.05, 4.45]
const LUCI := [6.2, 6.6, 7.0, 7.4, 7.7, 8.0, 8.4]


func _crea_draga() -> Quadro:
	var q := Quadro.new()
	_coppia(q, "fondo", "draga_accesa", "draga_ferma", "draga_luci", 1.0, -1.0)
	_figura(q.mondo, q, "piovra", "piovra")
	var asse := Node2D.new()
	asse.position = PERNO
	asse.scale = Vector2(0.9, 1.0)
	q.mondo.add_child(asse)
	var ruota := _figura(asse, q, "ruota", "ruota")
	ruota.offset = Vector2.ZERO
	_figura(q.mondo, q, "spira", "spira").offset = Vector2.ZERO
	q.f["scintille"] = _particelle(q.mondo, PERNO + Vector2(-52, 52), 36, 0.5, Color(1.0, 0.72, 0.3), Vector2(-0.6, -1), 150.0, 420.0)
	q.f["polvere"] = _particelle(q.mondo, Vector2(655, 408), 50, 1.4, Color(0.62, 0.47, 0.42), Vector2(0, -1), 70.0, 60.0)
	return q


func _particelle(padre: Node, pos: Vector2, quante: int, vita: float, colore: Color, verso: Vector2, spinta: float, peso: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = quante
	p.lifetime = vita
	p.one_shot = true
	p.explosiveness = 0.9
	p.emitting = false
	p.direction = verso
	p.spread = 65.0
	p.initial_velocity_min = spinta * 0.3
	p.initial_velocity_max = spinta
	p.gravity = Vector2(0, peso)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = colore
	padre.add_child(p)
	return p


func _muovi_draga(q: Quadro, o: float) -> void:
	for s in BATTITI:
		if q.scatta(s, o):
			Suoni.suona("draga_battito", 0.0)
	for s in STRAPPI:
		if q.scatta(s, o):
			Suoni.suona("draga_strappo", -5.0)
			q.f.scintille.restart()
	if q.scatta(FERMA - 0.05, o):
		Suoni.suona("draga_schianto", 2.0)
		q.f.scintille.restart()
		q.f.polvere.restart()
	for i in LUCI.size():
		if q.scatta(LUCI[i], o):
			Suoni.suona("finestra", -8.0, 1.0 - i * 0.05)
	# l'inquadratura parte da quella dello stage e sale un poco verso la ruota
	var scossa := 0.0
	for s in STRAPPI:
		scossa = maxf(scossa, 3.0 * clampf(1.0 - (o - s) / 0.4, 0.0, 1.0) * float(o >= s))
	scossa = maxf(scossa, 7.0 * clampf(1.0 - (o - FERMA) / 0.9, 0.0, 1.0) * float(o >= FERMA))
	q.mondo.position = Vector2(-160, -128 + 28.0 * smoothstep(0.0, 5.0, o)) + Vector2(sin(o * 71.0), cos(o * 57.0)) * scossa
	q.mondo.position = q.mondo.position.round()
	var giro := _chiavi(GIRO, o)
	q.f.ruota.rotation = giro
	# la Piovra è trascinata su dalle braccia, poi si affloscia
	var tirata := clampf(-giro / 2.29, 0.0, 1.0)
	var trema := Vector2(sin(o * 43.0), cos(o * 37.0)) * (1.2 if o < FERMA else 0.0)
	var piovra: Sprite2D = q.f.piovra
	piovra.position = (Vector2(300, 428) + Vector2(-16, 12) * (1.0 - tirata) + trema).round()
	piovra.frame = 0 if o < 1.4 else 1 if o < FERMA else mini(2 + int((o - FERMA) / 0.55), 5)
	q.f.spira.position = (PERNO + Vector2(-46, 54) + trema).round()
	q.f.spira.rotation = -0.75
	# prima crolla il nastro, poi le finestre una a una, poi il cielo comincia a schiarire
	var spente := 0.0 if o < FERMA else 0.07
	for i in LUCI.size():
		if o >= LUCI[i]:
			spente = 0.13 + 0.6 * (i + 0.9) / LUCI.size()
	_acqua(q.f.fondo, (spente + 0.03) / 1.06, smoothstep(8.6, 11.0, o))
	var ombra := lerpf(1.0, 0.72, smoothstep(6.0, 8.6, o))
	for n in ["piovra", "ruota", "spira"]:
		q.f[n].modulate = Color(ombra, ombra, minf(ombra * 1.08, 1.0))


# --- 2. La prima goccia ------------------------------------------------------------------------

const LABBRO := Vector2(381, 233)
const GOCCE := [1.5, 2.9, 3.9]  # quando si staccano
const TERRA := 283.0


func _crea_bocca() -> Quadro:
	var q := Quadro.new()
	_coppia(q, "fondo", "bocca_prima", "bocca_dopo", "bocca_corso", 420.0)
	_figura(q.mondo, q, "goccia", "goccia")
	return q


func _muovi_bocca(q: Quadro, o: float) -> void:
	# prima da vicino, sul labbro della bocca; col filo d'acqua si torna al quadro intero
	var vicino := o < 4.75
	q.mondo.scale = Vector2.ONE * (3.0 if vicino else 1.0)
	if vicino:
		q.mondo.position = (Vector2(320, 190) - Vector2(LABBRO.x, 258) * 3.0).round()
	else:
		q.mondo.position = Vector2(roundf(lerpf(-30, -70, smoothstep(4.75, 10.5, o))), 0)
	var g: Sprite2D = q.f.goccia
	g.visible = false
	for s in GOCCE:
		var d: float = o - s
		if q.scatta(s + 0.34, o):
			Suoni.suona("goccia", -2.0)
		if d > -1.0 and d < 0.0:  # si gonfia
			g.visible = true
			g.frame = 0 if d < -0.4 else 1
			g.position = LABBRO + Vector2(0, 38)
		elif d >= 0.0 and d < 0.34:
			g.visible = true
			g.frame = 3
			g.position = Vector2(LABBRO.x, roundf(lerpf(LABBRO.y + 26, TERRA + 8, pow(d / 0.34, 2.0))))
		elif d >= 0.34 and d < 0.9:
			g.visible = true
			g.frame = 5 + mini(int((d - 0.34) / 0.14), 2)
			g.position = Vector2(LABBRO.x, TERRA + 8)
	_acqua(q.f.fondo, clampf((o - 4.8) / 4.4, 0.0, 1.0))


# --- 3. Nives e il rivolo ------------------------------------------------------------------------

func _crea_rivolo() -> Quadro:
	var q := Quadro.new()
	_quadro(q, "fondo", "cimitero")
	# la draga ferma, sullo sfondo, con la Piovra ancora presa negli ingranaggi
	var piovra := _figura(q.mondo, q, "piovra", "piovra_lontana", Vector2(208, 296))
	piovra.modulate = Color(0.72, 0.72, 0.78)
	var ruota := _figura(q.mondo, q, "ruota", "ruota_lontana", Vector2(301, 150))
	ruota.offset = Vector2.ZERO
	ruota.scale = Vector2(0.9, 1.0)
	ruota.rotation = -2.29
	ruota.modulate = Color(0.72, 0.72, 0.78)
	_figura(q.mondo, q, "nives", "nives_cammina")
	var corpo := _figura(q.mondo, q, "corpo", "rivolo")
	corpo.region_enabled = true
	corpo.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	corpo.centered = false
	_figura(q.mondo, q, "testa", "rivolo_testa")
	for n in ["corpo", "testa"]:  # è ancora notte
		q.f[n].modulate = Color(0.80, 0.80, 0.86)
	return q


func _muovi_rivolo(q: Quadro, o: float) -> void:
	q.mondo.position = Vector2(roundf(lerpf(-10, -70, smoothstep(0.0, 6.5, o))), 0)
	var n: Sprite2D = q.f.nives
	const ARRIVO := 4.9
	n.position = Vector2(roundf(lerpf(110, 372, minf(o / ARRIVO, 1.0))), 340)
	if o < ARRIVO:
		_posa(n, "nives_cammina", int(o * 8.0))
	elif o < 7.4:
		_posa(n, "nives_ginocchio", int((o - ARRIVO) * 3.0))
	else:
		_posa(n, "nives_tocca", mini(int((o - 7.4) * 4.0), 5))
	# il rivolo le viene incontro da destra
	var fronte := lerpf(760, 402, clampf((o - 1.2) / 6.0, 0.0, 1.0))
	q.f.testa.position = Vector2(roundf(fronte), 351)
	q.f.testa.frame = int(o * 6.0) % 2
	var corpo: Sprite2D = q.f.corpo
	corpo.position = Vector2(roundf(fronte) + 20, 351)
	corpo.offset = Vector2(0, -22)
	corpo.region_rect = Rect2(roundf(o * 34.0), 0, 400, _misure["rivolo"].h)


# --- 4. La mano nell'acqua -------------------------------------------------------------------------

const TOCCO := 2.3


func _crea_mano() -> Quadro:
	var q := Quadro.new()
	_coppia(q, "fondo", "pozza", "pozza", "pozza_corso", 100.0, 0.0)
	for i in 3:
		_figura(q.mondo, q, "anello%d" % i, "anelli").offset = Vector2.ZERO
	_figura(q.mondo, q, "mano", "mano")
	q.f.mano.centered = false
	q.f.mano.offset = Vector2.ZERO
	return q


func _muovi_mano(q: Quadro, o: float) -> void:
	q.mondo.position = Vector2(roundf(lerpf(-60, -44, o / 9.0)), 0)
	_acqua(q.f.fondo, 1.0)
	if q.scatta(TOCCO, o):
		Suoni.suona("goccia", -6.0, 0.8)
	if q.scatta(3.7, o):
		Suoni.suona("mano_acqua", -4.0)
	for s in [5.7, 6.5, 7.4]:
		if q.scatta(s, o):
			Suoni.suona("goccia", -10.0, 1.1)
	# anelli al contatto, quando la mano raccoglie e quando sgocciola
	var i := 0
	for a in [[TOCCO, Vector2(440, 212)], [3.7, Vector2(452, 216)], [5.7, Vector2(440, 226)]]:
		var anello: Sprite2D = q.f["anello%d" % i]
		var d: float = o - a[0]
		anello.visible = d >= 0.0 and d < 1.3
		anello.position = a[1]
		if anello.visible:
			anello.frame = mini(int(d / 0.3), 3)
			anello.modulate.a = 1.0 - clampf((d - 0.9) / 0.4, 0.0, 1.0)
		i += 1
	var mano: Sprite2D = q.f.mano
	var x := _chiavi([[0.3, -420.0], [TOCCO, 0.0], [9.0, 0.0]], o)
	var y := _chiavi([[0.3, -200.0], [TOCCO, -76.0], [3.2, -76.0], [3.7, -58.0], [4.1, -58.0], [5.4, -96.0], [9.0, -92.0]], o)
	mano.position = Vector2(x + 14, y).round()
	mano.frame = 1 if o < 1.5 else 2 if o < 3.7 else 4 if o < 5.6 else 5


# --- 5. Il viaggio dell'acqua ------------------------------------------------------------------------

func _crea_viaggio(nome: String, lunghezza: float, corrente := 1.0) -> Quadro:
	var q := Quadro.new()
	_coppia(q, "fondo", nome + "_prima", nome + "_dopo", nome + "_corso", lunghezza, corrente)
	return q


func _muovi_viaggio(q: Quadro, o: float, da: float, a: float) -> void:
	q.mondo.position = Vector2(roundf(lerpf(da, a, clampf(o / 7.0, 0.0, 1.0))), 0)
	# lontano l'acqua sembra lenta, vicino corre
	_acqua(q.f.fondo, pow(clampf((o - 0.9) / 3.9, 0.0, 1.0), 1.3))


func _crea_citta() -> Quadro:
	return _crea_viaggio("citta", 220.0)


func _muovi_citta(q: Quadro, o: float) -> void:
	_muovi_viaggio(q, o, -10, -70)


func _crea_deserto() -> Quadro:
	return _crea_viaggio("deserto", 420.0)


func _muovi_deserto(q: Quadro, o: float) -> void:
	_muovi_viaggio(q, o, -70, -10)


func _crea_grotta() -> Quadro:
	var q := _crea_viaggio("grotta", 200.0, 0.0)
	for i in 3:
		_figura(q.mondo, q, "goccia%d" % i, "goccia")
	return q


func _muovi_grotta(q: Quadro, o: float) -> void:
	_muovi_viaggio(q, o, -10, -70)
	# gocce che si staccano dalle stalattiti
	for i in 3:
		var g: Sprite2D = q.f["goccia%d" % i]
		var d := fmod(o + i * 0.63, 1.9)
		var fondo: float = [318.0, 290.0, 304.0][i]
		var x: float = [300.0, 372.0, 442.0][i]
		if d < 0.8:
			g.frame = 3
			g.position = Vector2(x, roundf(lerpf(60, fondo, pow(d / 0.8, 2.0))))
		else:
			g.frame = 5 + mini(int((d - 0.8) / 0.15), 2)
			g.position = Vector2(x, fondo)
		g.visible = d < 1.25 and o > 0.4


func _crea_montagna() -> Quadro:
	return _crea_viaggio("montagna", 420.0)


func _muovi_montagna(q: Quadro, o: float) -> void:
	_muovi_viaggio(q, o, -70, -10)


# --- 6, 7. La Salina, e gli animali che tornano a bere --------------------------------------------------

const FARO := Vector2(360, CIELO + 142)


func _crea_salina() -> Quadro:
	var q := Quadro.new()
	_coppia(q, "fondo", "salina_asciutta", "salina_pozze", "salina_pozze_corso", 180.0, 0.0)
	_faro(q)
	_animali(q)
	return q


func _muovi_salina(q: Quadro, o: float) -> void:
	q.mondo.position = Vector2(roundf(lerpf(-24, -52, smoothstep(0.0, 16.0, o))), -CIELO)
	if o < 7.0:
		_tappa(q.f.fondo, "asciutta", "pozze")
		_acqua(q.f.fondo, clampf((o - 1.2) / 4.6, 0.0, 1.0), smoothstep(1.0, 6.5, o))
	else:
		_tappa(q.f.fondo, "pozze", "mare")
		_acqua(q.f.fondo, clampf((o - 7.4) / 6.0, 0.0, 1.0), smoothstep(7.2, 14.5, o))
	_gira_faro(q, 1.0 - 0.6 * smoothstep(8.0, 15.0, o))
	_vita(q, o - 15.0)


func _tappa(s: Sprite2D, da: String, a: String) -> void:
	if s.get_meta("tappa", "pozze") == a:
		return
	s.set_meta("tappa", a)
	s.texture = load(Q + "salina_%s.png" % da)
	s.material.set_shader_parameter("dopo", load(Q + "salina_%s.png" % a))
	s.material.set_shader_parameter("corso", load(Q + "salina_%s_corso.png" % a))


## Il fascio del faro acceso nel primo livello: due lame di luce che ruotano.
func _faro(q: Quadro) -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in 2:
		var lama := Polygon2D.new()
		lama.position = FARO
		lama.material = m
		lama.vertex_colors = PackedColorArray([Color(1, 0.86, 0.6, 0.5), Color(1, 0.8, 0.5, 0), Color(1, 0.8, 0.5, 0)])
		q.mondo.add_child(lama)
		q.f["lama%d" % i] = lama


func _gira_faro(q: Quadro, forza: float) -> void:
	for i in 2:
		var a := t * 0.9 + i * PI
		var l := cos(a) * 230.0
		var largo := 5.0 + 13.0 * absf(sin(a))
		q.f["lama%d" % i].polygon = PackedVector2Array([Vector2.ZERO, Vector2(l, -largo - 6), Vector2(l, largo - 6)])
		q.f["lama%d" % i].modulate.a = forza * (0.55 + 0.45 * sin(a))


func _animali(q: Quadro) -> void:
	_figura(q.mondo, q, "volpe", "volpe")
	_figura(q.mondo, q, "granchio", "granchio")
	_figura(q.mondo, q, "uccello", "uccello")


## Una volpe del sale da destra, un granchio da sinistra, un uccello dal cielo.
func _vita(q: Quadro, o: float) -> void:
	for n in ["volpe", "granchio", "uccello"]:
		q.f[n].visible = o >= 0.0
		q.f[n].modulate = Color(0.95, 0.88, 0.9)  # la luce bassa dell'alba, o sul sale sparirebbero
	if o < 0.0:
		return
	var volpe: Sprite2D = q.f.volpe
	var x := lerpf(730, 500, clampf(o / 3.4, 0.0, 1.0))
	volpe.position = Vector2(roundf(x), roundf(CIELO + lerpf(352, 336, clampf(o / 3.4, 0.0, 1.0))))
	if o < 3.4:
		_posa(volpe, "volpe", int(o * 9.0))
	else:
		_posa(volpe, "volpe_beve", [0, 1, 2, 1, 2, 1, 2, 1][mini(int((o - 3.4) * 3.0), 7)] if o < 6.0 else 1 + int(o * 2.0) % 2)
	var granchio: Sprite2D = q.f.granchio
	granchio.position = Vector2(roundf(lerpf(70, 292, clampf((o - 1.2) / 4.0, 0.0, 1.0))), CIELO + 346)
	granchio.flip_h = true
	granchio.frame = int(o * 8.0) % 3 if o < 5.2 else 3 + int(o * 2.5) % 3
	var uccello: Sprite2D = q.f.uccello
	var v := clampf((o - 2.2) / 2.8, 0.0, 1.0)
	uccello.position = Vector2(lerpf(620, 424, v), CIELO + lerpf(60, 272, 1.0 - pow(1.0 - v, 2.0))).round()
	uccello.frame = 3 + int(o * 9.0) % 3 if v < 1.0 else [0, 0, 1, 2, 1, 0][int(o * 2.2) % 6]


# --- 8. Il germoglio --------------------------------------------------------------------------------------

func _crea_germoglio() -> Quadro:
	var q := Quadro.new()
	for i in 4:
		_quadro(q, "p%d" % i, "germoglio_%d" % (i + 1))
	return q


func _muovi_germoglio(q: Quadro, o: float) -> void:
	for i in range(1, 4):
		q.f["p%d" % i].modulate.a = smoothstep(0.0, 0.5, o - [0.0, 1.3, 2.5, 3.7][i])


# --- 9. Nives guarda il mare --------------------------------------------------------------------------------

func _crea_riposo() -> Quadro:
	var q := Quadro.new()
	_coppia(q, "fondo", "salina_mare", "salina_mare", "salina_mare_corso", 180.0, 0.0)
	_faro(q)
	_animali(q)
	_figura(q.mondo, q, "fucile", "fucile", Vector2(238, CIELO + 355))
	_figura(q.mondo, q, "nives", "spalle_piedi", Vector2(190, CIELO + 352))
	var titolo := _testo("SALMASTRA", 40, Color(1.0, 0.82, 0.55))
	q.add_child(titolo)
	q.f["titolo"] = titolo
	return q


func _muovi_riposo(q: Quadro, o: float) -> void:
	var sale := smoothstep(7.0, 13.0, o)
	q.mondo.position = Vector2(-40, roundf(lerpf(-CIELO, -20, sale)))
	_acqua(q.f.fondo, 1.0, 1.0)
	_gira_faro(q, 0.4)
	_vita(q, o + 12.0)
	var n: Sprite2D = q.f.nives
	if o < 2.6:
		_posa(n, "spalle_piedi", [0, 1, 2, 3, 2, 1][int(o * 5.0) % 6])
	elif o < 4.4:
		_posa(n, "spalle_posa", mini(int((o - 2.6) / 0.55), 2))
	elif o < 5.4:
		_posa(n, "spalle_seduta", int((o - 4.4) / 0.5))
	else:
		_posa(n, "spalle_seduta", [2, 3, 4, 5, 4, 3][int((o - 5.4) * 4.0) % 6])
	q.f.fucile.visible = o >= 4.4
	if q.scatta(3.9, o):
		Suoni.suona("posa_mina", -16.0, 0.6)
	q.f.titolo.position = Vector2(0, 62)
	q.f.titolo.modulate.a = smoothstep(10.5, 12.5, o)


# --- 10. Titoli di coda ----------------------------------------------------------------------------------------

const RIGA := 19.0
const SEZIONE := 46.0
const SALUTO := 5.0  # quanto resta fermo il saluto finale


func _altezza_titoli() -> float:
	var h := 0.0
	for s in TITOLI:
		h += SEZIONE + RIGA * s[1].size() + 26.0
	return h + 360.0


func _crea_titoli() -> Quadro:
	var q := Quadro.new()
	_quadro(q, "a", "titoli")
	_quadro(q, "b", "titoli")
	var ombra := ColorRect.new()
	ombra.color = Color(0.1, 0.03, 0.1)
	ombra.size = Vector2(640, 360)
	q.add_child(ombra)
	q.f["ombra"] = ombra
	var titolo := _testo("SALMASTRA", 40, Color(1.0, 0.82, 0.55))
	q.add_child(titolo)
	q.f["titolo"] = titolo
	var rullo := Node2D.new()
	q.add_child(rullo)
	q.f["rullo"] = rullo
	var y := 0.0
	for s in TITOLI:
		var capo := _testo(tr(s[0]).to_upper(), 16, Color(1.0, 0.76, 0.46))
		capo.position = Vector2(0, y)
		rullo.add_child(capo)
		y += SEZIONE - 14.0
		for voce in s[1]:
			var ruolo := _testo(voce[0], 12, Color(0.93, 0.82, 0.82))
			ruolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			ruolo.position = Vector2(0, y)
			ruolo.size.x = 312
			rullo.add_child(ruolo)
			var nome := _testo(voce[1], 12, Color(1.0, 0.96, 0.86))
			nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			nome.position = Vector2(328, y)
			nome.size.x = 312
			rullo.add_child(nome)
			y += RIGA
		y += 40.0
	var saluto := _testo("Grazie per aver giocato", 20, Color(1.0, 0.9, 0.72))
	saluto.position = Vector2(0, 150)
	q.add_child(saluto)
	q.f["saluto"] = saluto
	var conto := _testo(tr("Punteggio %07d   ·   Segreti trovati %d") % [Partita.punteggio, Partita.segreti_trovati], 12, Color(0.93, 0.82, 0.82))
	conto.position = Vector2(0, 186)
	q.add_child(conto)
	q.f["conto"] = conto
	return q


func _muovi_titoli(q: Quadro, o: float) -> void:
	var x := fmod(o * 9.0, 1440.0)
	q.f.a.position.x = -roundf(x)
	q.f.b.position.x = 1440.0 - roundf(x)
	q.f.titolo.position = Vector2(0, roundf(62.0 - maxf(o - 2.0, 0.0) * VELOCITA_TITOLI))
	q.f.rullo.position.y = roundf(360.0 - maxf(o - 2.0, 0.0) * VELOCITA_TITOLI)
	q.f.ombra.color.a = 0.6 * smoothstep(1.0, 4.0, o)
	var fine := smoothstep(0.0, 1.2, o - (durata_titoli - SALUTO - 2.0))
	q.f.saluto.modulate.a = fine
	q.f.conto.modulate.a = fine
