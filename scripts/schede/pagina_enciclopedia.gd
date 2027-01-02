extends Control
## L'Enciclopedia del menu: una sezione per le armi e una per i mostri di ogni bioma. A sinistra l'elenco, a
## destra la scheda. La apre e la comanda menu.gd (muovi, cambia_sezione); il mouse la usa direttamente.
## Ciò che si può leggere lo decide Schede: ciò che manca è «???».

signal indietro

const Bestiario := preload("res://scripts/schede/bestiario.gd")
const Premio := preload("res://scripts/premio.gd")
const ELENCO := Rect2(16, 62, 184, 0)
const SCHEDA := Rect2(212, 62, 412, 274)
const RITRATTO := Rect2(222, 88, 176, 92)
const CHIARO := Color(1.0, 0.93, 0.82)
const NORMALE := Color(0.86, 0.74, 0.66)
const SPENTO := Color(0.56, 0.46, 0.48)
const ORO := Color(1.0, 0.85, 0.5)
const SOTTO := Color(1.0, 0.75, 0.45)
const CONTORNO := Color(0.15, 0.04, 0.1)

const ARMI := 0  # la prima sezione; le altre sono i biomi, in ordine

var riga := 15.0  # altezza di una voce: sui telefoni più alta, per il dito
var sezione := ARMI
var indice := 0
var _voci: Array = []  # nomi delle armi, o voci del bestiario. L'ultima riga dell'elenco è «Indietro»
var _figura: Node2D
var _nomi_stage := {}


func _ready() -> void:
	size = Vector2(640, 360)
	visible = false


## Riapre la sezione guardata l'ultima volta.
func apri() -> void:
	visible = true
	_apri_sezione(sezione)


func chiudi() -> void:
	visible = false
	_togli_figura()


func muovi(passo: int) -> void:
	_scegli(posmod(indice + passo, _voci.size() + 1))


func cambia_sezione(verso: int) -> void:
	_apri_sezione(posmod(sezione + verso, Bestiario.BIOMI.size() + 1))


func su_indietro() -> bool:
	return indice == _voci.size()


func _apri_sezione(n: int) -> void:
	sezione = n
	_voci = Partita.ARMI.duplicate() if n == ARMI else Bestiario.del_bioma(n - 1)
	if Comandi.tocco:
		riga = clampf((SCHEDA.end.y - ELENCO.position.y) / (_voci.size() + 1), 15.0, 26.0)
	_scegli(0)


func _nota(i: int) -> bool:
	return Schede.livello_arma(_voci[i]) > 0 if sezione == ARMI else Schede.quanti(_voci[i]["id"]) > 0


func _nome(i: int) -> String:
	if not _nota(i):
		return "???"
	return Partita.NOMI_ARMI[_voci[i]] if sezione == ARMI else _voci[i]["nome"]


func _togli_figura() -> void:
	if _figura:
		_figura.queue_free()
		_figura = null


func _scegli(i: int) -> void:
	indice = i
	_togli_figura()
	if sezione != ARMI and not su_indietro():
		_figura = _ritratto(_voci[i])
		_figura.modulate = Color.WHITE if _nota(i) else Color(0.0, 0.0, 0.0, 0.75)
		add_child(_figura)
	queue_redraw()


## Il mostro animato con le sue strisce, a misura del riquadro: mai più del doppio, e rimpicciolito se non ci sta.
func _ritratto(v: Dictionary) -> Node2D:
	var gruppo := Node2D.new()
	var ingombro := Rect2()
	var pezzi: Array = v["pezzi"] if v.has("pezzi") else [[v["ritratto"][0], Vector2.ZERO, false, v["ritratto"][1]]]
	var fps: float = 6.0 if v.has("pezzi") else v["ritratto"][2]
	for p in pezzi:
		var tex: Texture2D = load("res://assets/" + p[0])
		var largo: float = float(tex.get_width()) / p[3]
		var sf := SpriteFrames.new()
		sf.set_animation_speed("default", fps)
		for k in p[3]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(k * largo, 0, largo, tex.get_height())
			sf.add_frame("default", at)
		var s := AnimatedSprite2D.new()
		s.sprite_frames = Cicli.chiudi(sf)
		s.position = p[1]
		s.flip_h = p[2]
		s.play("default")
		gruppo.add_child(s)
		var r := Rect2(p[1] - Vector2(largo, tex.get_height()) * 0.5, Vector2(largo, tex.get_height()))
		ingombro = r if ingombro.size == Vector2.ZERO else ingombro.merge(r)
	var scala := minf((RITRATTO.size.x - 8.0) / ingombro.size.x, (RITRATTO.size.y - 8.0) / ingombro.size.y)
	scala = clampf(floorf(scala), 1.0, 2.0) if scala >= 1.0 else scala
	gruppo.scale = Vector2(scala, scala)
	gruppo.position = (RITRATTO.get_center() - ingombro.get_center() * scala).round()
	return gruppo


func _riga(i: int) -> Rect2:
	return Rect2(ELENCO.position + Vector2(0, i * riga), Vector2(ELENCO.size.x, riga))


func _gui_input(ev: InputEvent) -> void:
	if not ev is InputEventMouse:
		return
	var clic: bool = ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT
	if clic and ev.position.y > 32.0 and ev.position.y < 58.0:
		cambia_sezione(-1 if ev.position.x < 320.0 else 1)
		return
	for i in _voci.size() + 1:
		if _riga(i).has_point(ev.position):
			if i != indice:
				_scegli(i)
			if clic and su_indietro():
				indietro.emit()
			return


func _scritta(pos: Vector2, testo: String, dim: int, colore: Color, largo := -1.0, dove := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	testo = tr(testo)
	var f: Font = ThemeDB.fallback_font
	if dim > 20:
		f = Caratteri.GRANDE
		dim = Caratteri.DIM_GRANDE
	draw_string_outline(f, pos, testo, dove, largo, dim, 4, CONTORNO)
	draw_string(f, pos, testo, dove, largo, dim, colore)


## Un paragrafo che va a capo; ritorna la quota dove finisce.
func _paragrafo(y: float, titolo: String, testo: String) -> float:
	var f := ThemeDB.fallback_font
	var x := SCHEDA.position.x + 10.0
	var largo := SCHEDA.size.x - 20.0
	testo = tr(testo)
	_scritta(Vector2(x, y), titolo, 10, SOTTO)
	draw_multiline_string(f, Vector2(x, y + 14.0), testo, HORIZONTAL_ALIGNMENT_LEFT, largo, 11, -1, CHIARO)
	return y + 14.0 + f.get_multiline_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, largo, 11).y


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(0.09, 0.03, 0.08, 0.93))
	var note := range(_voci.size()).filter(func(i): return _nota(i)).size()
	_scritta(Vector2(0, 27), "ENCICLOPEDIA", 22, Color(1.0, 0.82, 0.55), 640, HORIZONTAL_ALIGNMENT_CENTER)
	var nome_sezione: String = "Armi" if sezione == ARMI else Bestiario.BIOMI[sezione - 1] if note > 0 else "Regione da esplorare"
	_scritta(Vector2(0, 48), tr("‹   %s  ·  %d su %d   ›") % [tr(nome_sezione), note, _voci.size()], 12, SOTTO, 640, HORIZONTAL_ALIGNMENT_CENTER)
	for i in _voci.size() + 1:
		var ultima := i == _voci.size()
		var r := _riga(i)
		if i == indice:
			draw_rect(r, Color(1.0, 0.7, 0.4, 0.16))
		var colore := ORO if i == indice else (NORMALE if ultima or _nota(i) else SPENTO)
		_scritta(r.position + Vector2(8, riga * 0.5 + 3.5), "Indietro" if ultima else _nome(i), 11, colore)
		if not ultima and sezione != ARMI and Schede.completa(_voci[i]):  # scheda completa: un cristallo
			var c := r.position + Vector2(r.size.x - 9.0, riga * 0.5)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(3, 0), c + Vector2(0, 4), c + Vector2(-3, 0)]), Color(0.7, 0.95, 1.0))
	_scritta(Vector2(16, 352), "Tocca una voce per leggerla   ·   Tocca il titolo, a sinistra o a destra, per cambiare sezione" if Comandi.tocco else "Su e giù: scegli   ·   Sinistra e destra: cambia sezione   ·   Esc o B: indietro", 9, NORMALE)
	if su_indietro():
		return
	draw_rect(SCHEDA, Color(0.17, 0.07, 0.13, 0.9))
	draw_rect(SCHEDA, Color(0.95, 0.6, 0.35, 0.5), false, 1.0)
	_scritta(SCHEDA.position + Vector2(10, 18), _nome(indice), 15, ORO if _nota(indice) else SPENTO)
	if sezione == ARMI:
		_disegna_arma(_voci[indice])
	else:
		_disegna_mostro(_voci[indice])


func _disegna_mostro(v: Dictionary) -> void:
	draw_rect(RITRATTO, Color(0.36, 0.2, 0.27))
	draw_rect(RITRATTO, Color(0.95, 0.6, 0.35, 0.35), false, 1.0)
	if not _nota(indice):
		_paragrafo(202, "Non ancora sconfitto", "La sua scheda si apre quando ne uccidi uno.")
		return
	var completa := Schede.completa(v)
	var righe := [["Primo incontro", _nome_stage(v["stage"])]]
	if v.has("boss"):
		righe.push_front(["Tipo", "Boss di fine livello" if v["boss"] == 1 else "Grande boss"])
	else:
		righe.append(["Stormi colpiti" if v["id"] == "rondine" else "Uccisi", tr("%d su %d") % [Schede.diversi(v), Bestiario.da_uccidere(v)]])
	if completa:
		righe.append(["Punti ferita", " + ".join(Bestiario.energia(v).map(func(n): return str(Partita.vita_mostro(int(n)))))])
	for i in righe.size():
		var yr := 95.0 + i * 21.5
		_scritta(Vector2(410, yr), righe[i][0], 9, SOTTO)
		_scritta(Vector2(410, yr + 11.0), righe[i][1], 11, CHIARO)
	if completa:
		_disegna_armi_contro(_armi_contro(v["id"]), 95.0 + righe.size() * 21.5)
	var y := _paragrafo(198, "Storia", v["storia"])
	if completa:
		_paragrafo(y + 6.0, "Tattica", tr(v["fa"]) + " " + tr(v["batte"]))
	else:
		_paragrafo(y + 6.0, "Tattica", _dove_mancano(v))


## Che cosa resta da fare per scoprire le informazioni tattiche.
func _dove_mancano(v: Dictionary) -> String:
	var dove: Dictionary = Schede.mancanti(v)
	var posti := []
	for stage in dove:
		posti.append("%s (%d)" % [tr(_nome_stage(stage)), dove[stage]])
	var che := "Si scopre colpendo almeno una rondine di ogni stormo." if v["id"] == "rondine" else "Si scopre uccidendo tutti quelli del gioco."
	return tr("%s Mancano: %s.") % [tr(che), ", ".join(posti)]


## La voce «Arma» della scheda completa: quali convengono e quali no.
func _disegna_armi_contro(contro: Dictionary, y: float) -> void:
	var righe := []
	for r in [["Ideali: ", "migliori"], ["Non utili: ", "inefficaci"]]:
		if not contro.get(r[1], []).is_empty():
			righe.append(tr(r[0]) + _nomi_armi(contro[r[1]]))
	if righe.is_empty():
		return
	_scritta(Vector2(410, y), "Arma", 9, SOTTO)
	for i in righe.size():
		_scritta(Vector2(410, y + 11.0 + i * 11.0), righe[i], 10, CHIARO)


## Le armi adatte e quelle inutili contro un mostro, se i dati delle armi lo dicono.
func _armi_contro(id: String) -> Dictionary:
	var dati: Script = load("res://scripts/dati_armi.gd")
	return dati.call("contro", id) if dati.has_method("contro") else {}


## I nomi brevi delle armi: la prima parola, come nell'interfaccia di gioco. Le armi non ancora trovate restano senza nome.
func _nomi_armi(armi: Array) -> String:
	var nomi := []
	for a in armi:
		var n: String = Partita.nome_breve(a) if Schede.livello_arma(a) > 0 else tr("una ancora da trovare")
		if not n in nomi:
			nomi.append(n)
	return ", ".join(nomi)


func _nome_stage(n: int) -> String:
	if not _nomi_stage.has(n):
		var scena: String = load("res://scripts/gioco.gd").ECOSISTEMI[n / 4][n % 4]
		_nomi_stage[n] = Bestiario.iniziale("res://scripts/%s.gd" % scena.get_file().get_basename(), "nome_livello")
	return _nomi_stage[n]


## Le misure delle armi sono scritte coi decimali all'italiana: in inglese vogliono il punto («6,6» -> «6.6»).
func _misura(testo: String) -> String:
	var punto := TranslationServer.get_locale().begins_with("en") and testo.replace(",", ".").is_valid_float()
	return testo.replace(",", ".") if punto else testo


func _disegna_arma(nome: String) -> void:
	var raggiunto: int = Schede.livello_arma(nome)
	if raggiunto == 0:
		_paragrafo(110, "Non ancora trovata", "Alcuni segreti nascondono i pezzi di un'arma: la scheda si apre quando l'arma è ricomposta.")
		return
	draw_set_transform(Vector2(604, 80))
	Premio.gemma(self, nome)
	draw_set_transform(Vector2.ZERO)
	var d := DatiArmi.scheda(nome)
	var y := _paragrafo(98, "Che cosa fa", d["cosa_fa"])
	y = _paragrafo(y + 5.0, "In particolare", d["particolare"]) + 12.0
	var colonne := [222.0, 270.0, 352.0, 460.0]
	for i in 4:
		_scritta(Vector2(colonne[i], y), ["Livello", "Gittata", "Danno", "Area"][i], 10, SOTTO)
	var quanti: int = d["livelli"].size()
	var alta := minf(29.0, (SCHEDA.end.y - y - 9.0) / quanti)
	for l in quanti:
		var yl := y + 15.0 + l * alta
		_scritta(Vector2(colonne[0], yl), ["I", "II", "III", "IV", "V"][l], 11, CHIARO if l < raggiunto else SPENTO)
		if l >= raggiunto:
			_scritta(Vector2(colonne[1], yl), "Si scopre potenziando l'arma" if l == raggiunto else "???", 10, SPENTO)
			continue
		var testi := [d["gittata"][l], d["danno"][l], d["area"][l]]
		for i in 3:
			_scritta(Vector2(colonne[i + 1], yl), _misura(testi[i]), 11, CHIARO)
		_scritta(Vector2(colonne[1], yl + 11.0), d["livelli"][l], 9, NORMALE)
