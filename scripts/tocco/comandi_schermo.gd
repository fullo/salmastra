extends Control
## I comandi da toccare, disposti come negli sparatutto per telefono: a sinistra una leva che nasce sotto il pollice;
## a destra il fuoco, che trascinato mira in 8 direzioni, con attorno salto, rotolamento e Lampo; in basso le armi.
## Premono le stesse azioni della tastiera, quindi il gioco non sa da dove arrivano. Misure in pixel del gioco.

const Premio := preload("res://scripts/premio.gd")
const RAGGIO_LEVA := 30.0
const MARGINE := 7.0  # quanto si può sbagliare il bordo di un pulsante
const TOCCO_BREVE := 0.3  # Rotola: un tocco breve resta premuto, uno lungo vale finché dura
const PASSA := 0.35  # il pollice che dal fuoco passa al salto non interrompe gli spari
const LATO_ARMA := 32.0
## Pulsanti: distanza del centro dall'angolo in basso a destra e raggio.
const PULSANTI := {
	"fuoco": [Vector2(-98, -76), 32.0],
	"salto": [Vector2(-34, -50), 26.0],
	"rotola": [Vector2(-38, -108), 21.0],
	"lampo": [Vector2(-92, -138), 19.0],
	"torcia": [Vector2(-156, -108), 19.0],
}
const FONDO := Color(0.12, 0.05, 0.1, 0.5)
const BRONZO := Color(0.9, 0.62, 0.38, 0.75)
const ACCESO := Color(1.0, 0.85, 0.5, 0.95)
const CHIARO := Color(1.0, 0.93, 0.82, 0.9)

var gioco: Node
var col_joypad := false  # chi usa un joypad non vuole i pulsanti davanti: tornano al primo tocco
var modo := ""  # "gioco", "quadro" (un tocco fa proseguire), "menu", "" (niente)

var _s := 1.0
var _libero := Rect2(0, 0, 640, 360)
var _riduzione := 1.0
var _centri := {}
var _raggi := {}
var _dita := {}  # dito -> ruolo
var _tenute := {}  # azione -> forza, per premerle e lasciarle una volta sola
var _leva_riposo := Vector2.ZERO
var _leva_da := Vector2.ZERO
var _leva_a := Vector2.ZERO
var _fuoco_da := Vector2.ZERO
var _fuoco_a := Vector2.ZERO
var _rotola := false
var _rotola_da := 0.0
var _rotola_era := false
var _t := 0.0
var _fuoco_lasciato := -9.0
var _spara_col_salto := false
var _ultimo_disegno := []
var _sfera: Texture2D = preload("res://assets/nives/rotola.png")
var _sfera_larga := 40.0  # la striscia contiene più pose: serve solo la prima
var _mina: Texture2D = preload("res://assets/nives/mina.png")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = MOUSE_FILTER_IGNORE
	var misure: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/nives/animazioni.json"))
	_sfera_larga = misure["rotola"]["larghezza"]


func disponi(schermo: Vector2, libero: Rect2, riduzione: float) -> void:
	size = schermo
	_libero = libero
	_riduzione = riduzione
	_s = riduzione * Opzioni.SCALE_PULSANTI[Opzioni.pulsanti]
	var angolo := _libero.end
	for p in PULSANTI:
		_centri[p] = (angolo + PULSANTI[p][0] * _s).round()
		_raggi[p] = roundf(PULSANTI[p][1] * _s)
	_centri["pausa"] = Vector2(angolo.x - 24.0, _libero.position.y + 46.0).round()
	_raggi["pausa"] = 13.0
	_leva_riposo = Vector2(_libero.position.x + 66.0 * _s, angolo.y - 66.0 * _s).round()
	lascia_tutto()
	_ultimo_disegno = []


func _nives() -> Node:
	return gioco.nives


func _modo_attuale() -> String:
	if gioco.menu.aperto():
		return "menu"
	if gioco.quadro_aperto or gioco.finale or Partita.stato in [Partita.Stato.CADUTA, Partita.Stato.VINTO]:
		return "quadro"
	return "gioco" if Partita.in_gioco() and not get_tree().paused else ""


## Il pulsante in alto a destra delle schermate che ne hanno uno: saltare l'apertura, o tornare al menu.
func _uscita() -> String:
	if modo != "quadro":
		return ""
	if gioco.quadro_aperto:
		return tr("Salta")
	return tr("Menu") if gioco._vittoria_pronta else ""


# --- Dita ------------------------------------------------------------------------------------

## Ritorna vero se il tocco è servito ai comandi.
func dito(ev: InputEvent, dove: Vector2) -> bool:
	_aggiorna_modo()
	if ev is InputEventScreenTouch:
		if ev.pressed and not ev.canceled:
			col_joypad = false
			return _giu(ev.index, dove)
		return _su(ev.index)
	return _muovi(ev.index, dove)


func _giu(i: int, p: Vector2) -> bool:
	_su(i)  # un dito già noto che ricomincia
	if modo == "quadro":
		if _uscita() != "" and p.distance_to(_centri["pausa"]) < _raggi["pausa"] + 16.0:
			indietro()
		else:
			_dita[i] = "avanti"
			_tieni("salto", 1.0)
		return true
	if modo != "gioco":
		return false
	var ruolo := _che_cosa_c_e(p)
	if ruolo == "":
		return true
	if ruolo.begins_with("arma_"):
		Partita.prendi_arma(ruolo.trim_prefix("arma_"))
		Suoni.suona("tintinnio", -12.0, 1.3)
		return true
	if ruolo in _dita.values():  # un secondo dito sullo stesso comando non conta
		return true
	_dita[i] = ruolo
	match ruolo:
		"leva":
			_leva_da = p
			_leva_a = p
		"fuoco":
			_fuoco_da = p
			_fuoco_a = p
		"salto":
			_spara_col_salto = _t - _fuoco_lasciato < PASSA and not _nives().raccolta
		"rotola":
			_rotola_da = _t
			_rotola_era = _rotola
			_rotola = true
		"pausa":
			indietro()
	_applica()
	return true


func _su(i: int) -> bool:
	if not _dita.has(i):
		return false
	var ruolo: String = _dita[i]
	_dita.erase(i)
	match ruolo:
		"avanti":
			_tieni("salto", 0.0)
			return true
		"fuoco":
			_fuoco_lasciato = _t
		"salto":
			if _spara_col_salto:
				_fuoco_lasciato = _t
			_spara_col_salto = false
		"rotola":
			if _rotola_era or _t - _rotola_da > TOCCO_BREVE:
				_rotola = false
	_applica()
	return true


func _muovi(i: int, p: Vector2) -> bool:
	if not _dita.has(i):
		return false
	match _dita[i]:
		"leva":
			_leva_a = p
			# oltre il bordo la leva segue il dito, così per girarsi basta poco
			_leva_da = p - (p - _leva_da).limit_length(RAGGIO_LEVA * _s)
		"fuoco":
			_fuoco_a = p
			_fuoco_da = p - (p - _fuoco_da).limit_length(RAGGIO_LEVA * _s)
	_applica()
	return true


func _che_cosa_c_e(p: Vector2) -> String:
	var armi := _armi()
	for i in armi.size():
		if _casella(i, armi.size()).grow(2.0).has_point(p):
			return "arma_" + armi[i]
	var meglio := ""
	var vicino := 1.0
	for b in _centri:
		if b == "torcia" and not _ha_torcia():
			continue
		var d: float = p.distance_to(_centri[b]) / (_raggi[b] + MARGINE)
		if d < vicino:
			vicino = d
			meglio = b
	if meglio != "":
		return meglio
	if p.x < size.x * 0.42 and p.y > size.y * 0.2:
		return "leva"
	return "fuoco" if p.distance_to(_centri["fuoco"]) < _raggi["fuoco"] * 2.0 else ""


# --- Azioni ----------------------------------------------------------------------------------

func _tieni(azione: String, forza: float) -> void:
	if is_equal_approx(_tenute.get(azione, 0.0), forza):
		return
	_tenute[azione] = forza
	if forza > 0.0:
		Input.action_press(azione, forza)
	else:
		Input.action_release(azione)


func _applica() -> void:
	var l := direzione_leva((_leva_a - _leva_da) / (RAGGIO_LEVA * _s)) if "leva" in _dita.values() else Vector2.ZERO
	_tieni("destra", maxf(l.x, 0.0))
	_tieni("sinistra", maxf(-l.x, 0.0))
	_tieni("su", maxf(l.y, 0.0))
	_tieni("giu", maxf(-l.y, 0.0))
	_tieni("salto", 1.0 if "salto" in _dita.values() else 0.0)
	_tieni("rotola", 1.0 if _rotola else 0.0)
	_tieni("lampo", 1.0 if "lampo" in _dita.values() else 0.0)
	_tieni("torcia", 1.0 if "torcia" in _dita.values() else 0.0)
	if "fuoco" in _dita.values():
		Comandi.mira_tocco = direzione_mira((_fuoco_a - _fuoco_da) / (RAGGIO_LEVA * _s))
	elif not _spara_col_salto and _t - _fuoco_lasciato >= PASSA:
		Comandi.mira_tocco = Vector2.ZERO
	_tieni("sparo", 1.0 if "fuoco" in _dita.values() or _spara_col_salto else 0.0)


## Dalla posizione della leva (raggio 1, y in giù) a quanto si preme verso i lati e in alto o in basso (y in su).
## Il settore orizzontale è largo: correndo, il pollice non è mai perfettamente dritto.
static func direzione_leva(v: Vector2) -> Vector2:
	var m := v.length()
	if m < 0.25:
		return Vector2.ZERO
	var gradi := rad_to_deg(atan2(absf(v.y), absf(v.x)))
	var in_su := v.y < 0.0
	var x := signf(v.x) * clampf(remap(m, 0.25, 0.65, 0.45, 1.0), 0.45, 1.0) if gradi < (67.0 if in_su else 62.0) else 0.0
	var y := (1.0 if in_su else -1.0) if gradi > (30.0 if in_su else 42.0) and m > 0.4 else 0.0
	return Vector2(x, y)


## La mira del pulsante di fuoco: una delle 8 direzioni (y in su), o zero se il dito è rimasto fermo.
static func direzione_mira(v: Vector2) -> Vector2:
	if v.length() < 0.35:
		return Vector2.ZERO
	var a := snappedf(atan2(-v.y, v.x), PI / 4.0)
	return Vector2(roundf(cos(a)), roundf(sin(a))).normalized()


## Il tasto Indietro del telefono, e i pulsanti in alto a destra: vale come Esc.
func indietro() -> void:
	for a in ["pausa", "indietro"]:
		Input.action_press(a)
	await get_tree().process_frame
	await get_tree().process_frame
	for a in ["pausa", "indietro"]:
		Input.action_release(a)


func lascia_tutto() -> void:
	_dita.clear()
	_rotola = false
	_spara_col_salto = false
	_fuoco_lasciato = -9.0
	for a in _tenute:
		if _tenute[a] > 0.0:
			Input.action_release(a)
	_tenute.clear()
	Comandi.mira_tocco = Vector2.ZERO


func _aggiorna_modo() -> void:
	var m := _modo_attuale()
	if m != modo:
		modo = m
		lascia_tutto()  # le dita già posate non contano nella schermata nuova


func _process(delta: float) -> void:
	_t += delta
	_aggiorna_modo()
	if _s != _riduzione * Opzioni.SCALE_PULSANTI[Opzioni.pulsanti]:
		disponi(size, _libero, _riduzione)
	if modo == "gioco":
		if _rotola and _nives() != null and (_nives().sfera_bloccata or _nives()._da_ripremere):
			_rotola = false  # rialzata a forza: il pulsante non resta premuto
		_applica()
	# si ridisegna solo quando qualcosa cambia
	var ora := [modo, _uscita(), col_joypad]
	if modo == "gioco" and not col_joypad:
		ora += [_dita.values(), _leva_a - _leva_da, _leva_da, _fuoco_a - _fuoco_da, _fuoco_da, _rotola, Partita.lampi, Partita.arma, _armi(), _posa_mina(), _ha_torcia()]
	if ora != _ultimo_disegno:
		_ultimo_disegno = ora
		queue_redraw()


# --- Disegno ---------------------------------------------------------------------------------

func _ha_torcia() -> bool:
	return Partita.porta(Partita.ARMA_FISSA)


## Le caselle in basso. La Torcia, che ha anche il suo pulsante, qui si può impugnare: così il fuoco la orienta (Francesco, 2027-01-02).
func _armi() -> Array:
	var armi: Array = Partita.armi_portate()
	if _ha_torcia():
		armi.append(Partita.ARMA_FISSA)
	return armi if armi.size() > 1 else []


func _casella(i: int, quante: int) -> Rect2:
	var passo := LATO_ARMA + 4.0
	return Rect2(roundf(_libero.get_center().x - quante * passo * 0.5) + i * passo + 2.0, _libero.end.y - LATO_ARMA - 4.0, LATO_ARMA, LATO_ARMA)


## Con Nives a sfera o accovacciata il tocco sul fuoco lascia una mina.
func _posa_mina() -> bool:
	return _nives() != null and (_nives().raccolta or _nives().accovacciata)


func _draw() -> void:
	if col_joypad:
		return
	if _uscita() != "":
		var c: Vector2 = _centri["pausa"]
		var r := Rect2(c.x - 26.0, c.y - 11.0, 44.0, 22.0)
		draw_rect(r, FONDO)
		draw_rect(r, BRONZO, false, 1.0)
		_scritta(r.position + Vector2(0, 15), _uscita(), 10, r.size.x)
	if modo != "gioco":
		return
	var premuti := _dita.values()
	# leva
	var mossa := "leva" in premuti
	var base := _leva_da if mossa else _leva_riposo
	_cerchio(base, roundf((RAGGIO_LEVA + 10.0) * _s), mossa)
	for v in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_punta(base + v * (RAGGIO_LEVA + 3.0) * _s, v, 4.0 * _s, BRONZO)
	var pomo := base + (_leva_a - _leva_da if mossa else Vector2.ZERO)
	draw_circle(pomo.round(), roundf(17.0 * _s), Color(0.05, 0.02, 0.05, 0.6))
	draw_circle(pomo.round(), roundf(15.0 * _s), Color(0.78, 0.5, 0.32, 0.85) if mossa else Color(0.62, 0.4, 0.3, 0.6))
	# fuoco, con l'arma in mano sul pomo
	var spara := "fuoco" in premuti
	base = _fuoco_da if spara else _centri["fuoco"]
	_cerchio(base, _raggi["fuoco"], spara)
	for v in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_punta(base + v * (_raggi["fuoco"] - 6.0), v, 3.0 * _s, BRONZO)
	pomo = (base + (_fuoco_a - _fuoco_da if spara else Vector2.ZERO)).round()
	draw_circle(pomo, roundf(19.0 * _s), Color(0.05, 0.02, 0.05, 0.6))
	draw_circle(pomo, roundf(17.0 * _s), Color(0.75, 0.24, 0.2, 0.95) if spara else Color(0.6, 0.2, 0.2, 0.75))
	if _posa_mina():
		draw_texture(_mina, (pomo - _mina.get_size() * 0.5).round())
	else:
		draw_set_transform(pomo)
		Premio.gemma(self, Partita.arma)
		draw_set_transform(Vector2.ZERO)
	# salto
	var c: Vector2 = _centri["salto"]
	_cerchio(c, _raggi["salto"], "salto" in premuti)
	_punta(c - Vector2(0, 9.0 * _s), Vector2.UP, 9.0 * _s, CHIARO)
	draw_rect(Rect2((c - Vector2(4.0 * _s, 2.0 * _s)).round(), (Vector2(8.0, 11.0) * _s).round()), CHIARO)
	# rotolamento
	c = _centri["rotola"]
	_cerchio(c, _raggi["rotola"], _rotola)
	var lato := float(_sfera.get_height())
	var quanto := minf(1.0, _raggi["rotola"] * 1.75 / lato)
	draw_texture_rect_region(_sfera, Rect2((c - Vector2(_sfera_larga, lato) * quanto * 0.5).round(), Vector2(_sfera_larga, lato) * quanto), Rect2(0, 0, _sfera_larga, lato))
	# Lampo del faro, con le cariche
	c = _centri["lampo"]
	_cerchio(c, _raggi["lampo"], "lampo" in premuti)
	var ico: Texture2D = Premio.icona("lampo" if Partita.lampi > 0 else "lampo_spenta")
	draw_texture(ico, (c - ico.get_size() * 0.5).round())
	if Partita.lampi > 0:
		_scritta(c + Vector2(_raggi["lampo"] - 9.0, _raggi["lampo"] + 1.0), str(Partita.lampi), 10, 14.0)
	# Torcia
	if _ha_torcia():
		c = _centri["torcia"]
		_cerchio(c, _raggi["torcia"], "torcia" in premuti)
		draw_set_transform(c)
		Premio.gemma(self, Partita.ARMA_FISSA)
		draw_set_transform(Vector2.ZERO)
	# pausa
	c = _centri["pausa"]
	_cerchio(c, _raggi["pausa"], false)
	for dx in [-4, 1]:
		draw_rect(Rect2(c + Vector2(dx, -5), Vector2(3, 10)), CHIARO)
	# armi portate
	var armi := _armi()
	for i in armi.size():
		var q := _casella(i, armi.size())
		var sua: bool = armi[i] == Partita.arma
		draw_rect(q, Color(0.45, 0.24, 0.16, 0.75) if sua else FONDO)
		draw_rect(q, ACCESO if sua else BRONZO, false, 1.0)
		draw_set_transform(q.get_center())
		Premio.gemma(self, armi[i])
		draw_set_transform(Vector2.ZERO)


func _cerchio(c: Vector2, r: float, acceso: bool) -> void:
	draw_circle(c, r, Color(0.35, 0.16, 0.14, 0.6) if acceso else FONDO)
	draw_arc(c, r, 0.0, TAU, 48, ACCESO if acceso else BRONZO, 2.0)


## Un triangolo che punta verso `v`.
func _punta(p: Vector2, v: Vector2, m: float, colore: Color) -> void:
	var lato := v.orthogonal() * m
	draw_colored_polygon(PackedVector2Array([p + v * m * 0.6, p - v * m * 0.6 + lato, p - v * m * 0.6 - lato]), colore)


func _scritta(pos: Vector2, testo: String, dim: int, largo: float) -> void:
	var f := ThemeDB.fallback_font
	draw_string_outline(f, pos.round(), testo, HORIZONTAL_ALIGNMENT_CENTER, largo, dim, 4, Color(0.13, 0.05, 0.09))
	draw_string(f, pos.round(), testo, HORIZONTAL_ALIGNMENT_CENTER, largo, dim, CHIARO)
