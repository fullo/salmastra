extends CanvasLayer
## Interfaccia di gioco: energia, vite, sigla di bioma e tappa (b-2), punteggio, tempo, arma e livello, cariche del Lampo,
## carica della lanterna, frammenti della lente. In basso le indicazioni (cartelli) e,
## nella zona di prova, i comandi.

const Premio := preload("res://scripts/premio.gd")
const SFERA := preload("res://assets/nives/rotola.png")

var nives: Node
var cartelli: Array = []
var mostra_aiuto := true
var _pannello: Control
var _consiglio: Label
var sigla := ""  # bioma e tappa, a sinistra del punteggio: serve a dire dove ci si trova
var _punteggio: Label
var _tempo: Label
var _arma: Label
var _avviso: Label
var _t_avviso := 0.0
var _allarme := false  # il tempo lampeggia in rosso
var _suggerimento := ""
var _t_suggerimento := 0.0
var _aiuto: Label
var _boss_nome := ""
var boss: Node = null  # se presente, in basso compare la sua barra dell'energia


func _etichetta(dim: int, colore := Color(1.0, 0.93, 0.8)) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", dim)
	Caratteri.titolo(l, dim)
	l.add_theme_color_override("font_color", colore)
	l.add_theme_color_override("font_outline_color", Color(0.13, 0.05, 0.09))
	l.add_theme_constant_override("outline_size", 5)
	return l


func _ready() -> void:
	_pannello = Control.new()
	_pannello.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pannello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pannello.draw.connect(_disegna)
	Partita.caduta.connect(_pannello.queue_redraw)  # a gioco fermo: energia a zero e una vita in meno
	add_child(_pannello)
	_punteggio = _etichetta(11)
	_punteggio.position = Vector2(250, 1)
	_punteggio.size = Vector2(140, 14)
	_punteggio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_punteggio)
	var dove := _etichetta(11, Color(1.0, 0.85, 0.6))
	dove.name = "sigla"
	dove.text = sigla
	dove.position = Vector2(230, 1)
	dove.size = Vector2(54, 14)
	dove.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(dove)
	_tempo = _etichetta(9, Color(1.0, 0.85, 0.6))
	_tempo.position = Vector2(250, 14)
	_tempo.size = Vector2(140, 12)
	_tempo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_tempo)
	_arma = _etichetta(9)
	_arma.position = Vector2(330, 1)
	_arma.size = Vector2(278, 12)  # a destra resta il posto dell'icona
	_arma.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_arma)
	_consiglio = _etichetta(10, Color(1.0, 0.9, 0.7))
	_consiglio.anchor_right = 1.0
	_consiglio.offset_top = 40
	_consiglio.offset_left = 40
	_consiglio.offset_right = -40
	_consiglio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_consiglio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_consiglio)
	_avviso = _etichetta(16, Color(1.0, 0.85, 0.55))
	_avviso.anchor_right = 1.0
	_avviso.offset_top = 120
	_avviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_avviso)
	_aiuto = _etichetta(9)
	_aiuto.text = "A/D corri  W/S mira  Spazio salta  J spara  I Torcia  S giù  S+J mina o tiro basso  K rotola  L mira ferma  Q arma  E Lampo  Esc pausa"
	_aiuto.anchor_top = 1.0
	_aiuto.anchor_bottom = 1.0
	_aiuto.offset_top = -16
	_aiuto.offset_left = 6
	add_child(_aiuto)


## Scritta grande al centro per qualche secondo (nome della zona, avvisi).
func avviso(testo: String, durata := 3.0) -> void:
	_avviso.text = Comandi.adatta(testo)
	_t_avviso = durata


## Il nome della zona in cui si entra, col suo numero.
func zona(numero: int, nome: String) -> void:
	avviso("%d · %s" % [numero, tr(nome)], 3.0)


## Consiglio in alto per qualche secondo, al posto del cartello del momento.
func suggerisci(testo: String, durata := 6.0) -> void:
	_suggerimento = Comandi.adatta(testo)
	_t_suggerimento = durata


func _process(delta: float) -> void:
	_aiuto.visible = mostra_aiuto and not Comandi.tocco
	_t_avviso -= delta
	_avviso.modulate.a = clampf(_t_avviso, 0.0, 1.0)
	_t_suggerimento -= delta
	if _t_suggerimento > 0.0:
		_consiglio.text = _suggerimento
	elif nives != null:
		var testo := ""
		for c in cartelli:
			if nives.global_position.x >= c[0]:
				testo = Comandi.adatta(c[1]) if nives.global_position.x < c[2] else ""
		_consiglio.text = testo
	_consiglio.offset_top = 56.0 if Comandi.tocco and boss != null and is_instance_valid(boss) else 40.0
	_punteggio.text = "%07d" % Partita.punteggio
	var s := int(ceil(Partita.tempo))
	_tempo.text = tr("TEMPO %d:%02d") % [s / 60, s % 60]
	var allarme := s < 60 and s % 2 == 0
	if allarme != _allarme:  # cambiarlo a ogni fotogramma farebbe ricomporre la scritta ogni volta
		_allarme = allarme
		_tempo.add_theme_color_override("font_color", Color(1.0, 0.4, 0.3) if allarme else Color(1.0, 0.85, 0.6))
	_arma.text = "%s %s" % [tr(Partita.NOMI_ARMI[Partita.arma]), Partita.ROMANI[Partita.livello_arma(Partita.arma)]]
	for a in Partita.armi_da_assemblare:
		if Partita.pezzi.get(a, 0) > 0:
			_arma.text = tr("Pezzi %s %d/%d   %s") % [Partita.nome_breve(a), Partita.pezzi[a], Partita.PEZZI_ARMI[a], _arma.text]
	_pannello.queue_redraw()


## Una barra piena per `quota`, nella cornice di bronzo assets/icone/barra_<cornice>.png.
func _barra(r: Rect2, quota: float, pieno: Color, vuoto: Color, cornice: String, tacche := 0) -> void:
	var c := _pannello
	c.draw_rect(r, vuoto)
	var w := floorf(r.size.x * clampf(quota, 0.0, 1.0))
	if w > 0.0:
		c.draw_rect(Rect2(r.position, Vector2(w, r.size.y)), pieno)
		c.draw_rect(Rect2(r.position, Vector2(w, 1)), pieno.lightened(0.45))
		c.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(w, 1)), pieno.darkened(0.25))
	for i in range(1, tacche):
		c.draw_rect(Rect2(r.position.x + roundf(r.size.x * i / tacche) - 1, r.position.y, 1, r.size.y), Color(0.13, 0.05, 0.09, 0.75))
	c.draw_texture(Premio.icona("barra_" + cornice), r.position - Vector2(2, 2))


func _disegna() -> void:
	var c := _pannello
	c.draw_texture(Premio.icona("fascia"), Vector2.ZERO)
	# energia
	var e := Partita.energia / Partita.ENERGIA_MAX
	var col_e := Color(0.95, 0.75, 0.35) if e > 0.3 else Color(1.0, 0.35, 0.25)
	_barra(Rect2(8, 4, 60, 7), e, col_e, Color(0.3, 0.12, 0.14), "energia", Partita.CASELLE)
	# forma raccolta: quanto regge ancora la corazza
	if nives != null and nives.get("sfera_resta") != null:
		var lato := float(SFERA.get_height())
		c.draw_texture_rect_region(SFERA, Rect2(75, 1, 13, 13), Rect2(0, 0, lato, lato))
		var poca: bool = nives.sfera_bloccata or nives.sfera_resta <= nives.sfera_preavviso
		_barra(Rect2(92, 5, 60, 4), nives.sfera_resta / nives.sfera_durata, Color(1.0, 0.35, 0.25) if poca else Color(0.85, 0.6, 0.4), Color(0.3, 0.12, 0.14), "lanterna")
	# vite: scaglie della corazza
	for i in mini(Partita.vite, 9):
		c.draw_texture(Premio.icona("vita_piccola"), Vector2(6 + i * 11, 14))
	if Partita.vite > 9:
		c.draw_string(ThemeDB.fallback_font, Vector2(108, 24), "+%d" % (Partita.vite - 9), HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
	# frammenti della lente
	for i in 5:
		c.draw_texture(Premio.icona("lente_piccola" if i < Partita.frammenti_lente else "lente_spenta"), Vector2(128 + i * 12, 14))
	# arma in mano e suo livello
	c.draw_set_transform(Vector2(624, 13))
	Premio.gemma(c, Partita.arma)
	c.draw_set_transform(Vector2.ZERO)
	var liv: int = Partita.livello_arma(Partita.arma)
	var tacche: int = Partita.livello_massimo(Partita.arma)
	var passo := 30 / tacche
	for i in tacche:
		var r := Rect2(578 + i * passo, 17, passo - 2, 4)
		c.draw_rect(r.grow(1), Color(0.13, 0.05, 0.09))
		c.draw_rect(r, Color(1.0, 0.6, 0.35) if i < liv else Color(0.3, 0.2, 0.22))
		if i < liv:
			c.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), Color(1.0, 0.82, 0.6))
	# lanterna (la Torcia e le miniere buie la consumano)
	_barra(Rect2(508, 17, 60, 4), Partita.lanterna / Partita.lanterna_max, Color(1.0, 0.88, 0.5), Color(0.3, 0.22, 0.16), "lanterna")
	# cariche del Lampo
	for i in Partita.lampi:
		c.draw_texture(Premio.icona("lampo_piccola"), Vector2(492 - i * 11, 14))
	# barra del boss
	if boss != null and is_instance_valid(boss) and boss.get("vita_max"):
		var q: float = float(boss.vita) / float(boss.vita_max)
		var y := 44.0 if Comandi.tocco else 338.0  # sui telefoni in basso ci sono le armi da toccare
		_barra(Rect2(170, y, 300, 6), q, Color(0.95, 0.45, 0.35), Color(0.25, 0.1, 0.12), "boss")
		c.draw_string(ThemeDB.fallback_font, Vector2(170, y - 5.0), tr(boss.get("nome_boss")) if boss.get("nome_boss") else "", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 0.9, 0.75))
