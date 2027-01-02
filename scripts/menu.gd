extends CanvasLayer
## I menu del gioco: titolo, pausa, fine partita, opzioni e conferme. Si usano con tastiera, joypad o mouse,
## qualunque sia l'opzione dei comandi, così nessuno resta chiuso fuori.
## Le voci che riguardano la partita le esegue gioco.gd, che ascolta il segnale `scelto`.

signal scelto(voce: String)

const PASSO := 18.0
const SPOSTA_TITOLO := -88.0  # nella pagina del titolo voci e testi stanno a sinistra, sotto la scritta
const COLORE := Color(0.86, 0.74, 0.66)
const COLORE_SCELTA := Color(1.0, 0.85, 0.5)
const AIUTO_TASTIERA := "A/D corri   W/S mira   Spazio salta (due volte in aria)   J spara\nK rotola   S+J mina   L mira ferma   Q cambia arma   I Torcia   E Lampo   Esc pausa"
const AIUTO_JOYPAD := "levetta o croce: corri e mira   A salta (due volte in aria)   X spara\nB rotola   giù+X mina   RB mira ferma   LB cambia arma   LT Torcia   Y Lampo   Start pausa"
const OPZIONI := {"comandi": "Comandi", "musica": "Musica", "effetti": "Effetti sonori", "tutto_schermo": "Schermo", "pulsanti": "Pulsanti da toccare", "lingua": "Lingua / Language"}  # la lingua la deve trovare anche chi non legge quella in uso
const SOLO_COMPUTER := ["comandi", "tutto_schermo"]
const SOLO_DITA := ["pulsanti"]
const PASSO_A_DITA := 25.0  # sui telefoni le voci sono più distanti
const SOTTO_A_DITA := 338.0  # e la riga in basso scende per lasciare loro il posto
const DUE_TOCCHI := ["arsenale", "metti_via", "modalita"]  # il primo tocco mostra la descrizione, il secondo sceglie

const PaginaEnciclopedia := preload("res://scripts/schede/pagina_enciclopedia.gd")
const ENCICLOPEDIA := ["enciclopedia", "Enciclopedia"]
## Il gioco non si collega mai a internet: «Controlla aggiornamenti» apre nel browser la pagina dei download, e la
## versione scritta accanto alla voce si confronta lì a occhio.
const PAGINA_DOWNLOAD := {"it": "https://fullo.github.io/salmastra/#scarica", "en": "https://fullo.github.io/salmastra/site/en.html#scarica"}
const Premio := preload("res://scripts/premio.gd")
const PREGI := {
	"rosa": "Schegge veloci, buone a ogni distanza.",
	"dischi": "Rimbalzano su pareti e soffitti: arrivano anche dietro gli angoli.",
	"valanga": "Palla pesante che rotola lungo i pendii e travolge i nemici.",
	"eco": "Onda corta e larga: attraversa i nemici e le pareti sottili.",
	"folgore": "Arco corto che salta da un nemico all'altro e riaccende le folgoriti.",
	"calamita": "Attira colpi e nemici leggeri, poi scoppia. Piega le saracinesche.",
}

const TESTI_MODALITA := {
	"normale": "Il gioco come lo conosci.",
	"difficile": "Mostri più veloci, più forti e con il doppio dell'energia.\nI segni a terra svaniscono prima del colpo: ricordati dov'erano.",
	"inferno": "Mostri veloci come nella difficile, con il triplo dell'energia.\nBasta un tocco per morire.",
}

const TESTO_RIPARTI := "Da capo, con le armi che hai trovato e i loro potenziamenti.\nQualcosa, lungo la strada, prima non potevi aprirlo."

var scrivi: Callable  # gioco._schermata(titolo, testo, sotto, velo)
var apri_indirizzo: Callable = OS.shell_open  # le prove lo sostituiscono, per non aprire il browser
var pagina := ""
var voci: Array = []  # [nome, testo]
var indice := 0
var _righe: Array[Label] = []
var _pila: Array = []  # [pagina, indice, dati] delle pagine sotto quella aperta
var _dati := {}
var _attesa := 0.0
var _gemme: Array[Gemma] = []
var _poi := ""  # voce da eseguire dopo aver scelto la modalità
var _via := ""  # arma scelta da mettere via, in attesa di conferma
var _enciclopedia: PaginaEnciclopedia  # si disegna da sé; qui la si apre e la si comanda


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 11
	visible = false
	_enciclopedia = PaginaEnciclopedia.new()
	_enciclopedia.indietro.connect(_torna)
	add_child(_enciclopedia)


## Apre una pagina come radice: "titolo", "pausa" o "fine". `dati` sono i testi che la riguardano.
func apri(nome: String, dati := {}, attesa := 0.4) -> void:
	_pila.clear()
	_mostra(nome, -1 if nome in ["arsenale", "metti_via"] else 0, dati, attesa)


func chiudi() -> void:
	pagina = ""
	_pila.clear()
	_enciclopedia.chiudi()
	visible = false


## Prima di cominciare `poi` ("nuova" o "boss_N") si sceglie la modalità.
func scegli_modalita(poi: String) -> void:
	_poi = poi
	var finite: Array = _dati["finite"]
	_entra("modalita", (0 if _dati.get("riparti", "") != "" else clampi(finite.size(), 0, 2)) if poi == "nuova" else Partita.MODALITA.keys().find(Partita.modalita))


func aperto() -> bool:
	return pagina != ""


func _entra(nome: String, da := 0) -> void:
	_pila.append([pagina, indice, _dati])
	_mostra(nome, da, _dati)


func _torna() -> void:
	var p: Array = _pila.pop_back()
	_mostra(p[0], p[1], p[2])


func _mostra(nome: String, da: int, dati: Dictionary, attesa := 0.1) -> void:
	pagina = nome
	_dati = dati
	_attesa = attesa
	visible = true
	if nome == "enciclopedia":
		voci = []
		_disegna(0.0)
		_enciclopedia.apri()
		return
	_enciclopedia.chiudi()
	var y := 190.0
	match nome:
		"titolo":
			var salvata := _testo_di("salvata")
			voci = [["continua", tr("Continua  ·  ") + salvata], ["ricomincia", "Ricomincia da capo"]] if salvata != "" else [["nuova", "Nuova partita"]]
			var boss: Array = dati.get("boss", [])
			if not boss.is_empty():
				voci = [["nuova", tr("Comincia  ·  ") + tr(boss[dati["scelto"]])], ["scegli_boss", "Scegli il boss"]]
			if not Schede.vuote():  # al primo avvio non c'è niente da leggere
				voci.append(ENCICLOPEDIA)
			voci += [["opzioni", "Opzioni"], ["aggiornamenti", tr("Controlla aggiornamenti  ·  %s") % ProjectSettings.get_setting("application/config/version")],
				["chiedi_uscita", "Esci"]]
			y = 180.0 if voci.size() > 5 else 184.0  # con sei voci l'ultima sfiorerebbe i comandi in basso
			scrivi.call("SALMASTRA", "Solo boss: i cinque mostri più grandi, uno dopo l'altro.\nLa partita salvata non viene toccata." if not boss.is_empty() else "Il mare si è prosciugato da secoli. Il faro della Salina è spento.\nNives Arcà, cercatrice di relitti,\nsale verso la lanterna per riaccenderla.", _aiuto(), 0.45)
		"modalita":
			voci = Partita.MODALITA.keys().map(func(m): return ["modo_" + m, tr(Partita.MODALITA[m]["nome"]) + (tr("  (completata)") if m in dati["finite"] else "")])
			if _poi == "nuova" and dati.get("riparti", "") != "":
				voci.push_front(["ricomincia_con_armi", tr("Con le tue armi  ·  %s") % tr(Partita.MODALITA[dati["riparti"]]["nome"])])
			voci.append(["indietro", "Indietro"])
			_descrivi(clampi(da, 0, voci.size() - 1))
		"scegli_boss":
			y = 142.0
			voci = range(dati["boss"].size()).map(func(i): return ["boss_%d" % i, "%d  ·  %s" % [i + 1, tr(dati["boss"][i])]])
			voci.append(["indietro", "Indietro"])
			scrivi.call("SCEGLI IL BOSS", "", "Dopo quello scelto vengono i successivi, fino al finale.", 0.7)
		"pausa":
			voci = [["riprendi", "Riprendi"], ["lanterna", "Torna all'ultima lanterna"], ENCICLOPEDIA, ["opzioni", "Opzioni"],
				["titolo", "Torna al menu iniziale"], ["esci", "Esci dal gioco"]]
			y = 180.0
			scrivi.call("PAUSA", _testo_di("testo"), "Solo boss: dal menu iniziale se ne può scegliere un altro." if dati.get("solo_boss", false) else "Uscendo, la partita si riprende poi dall'ultima lanterna.", 0.6)
		"fine":
			voci = [["riprova", "Continua dall'ultima lanterna"], ["titolo", "Torna al menu iniziale"], ["esci", "Esci dal gioco"]]
			scrivi.call("PARTITA FINITA", _testo_di("testo"), "", 0.7)
		"opzioni":
			y = 142.0
			voci = OPZIONI.keys().filter(func(k): return not k in (SOLO_COMPUTER if Comandi.tocco else SOLO_DITA)).map(func(k): return [k, "%s:  ‹ %s ›" % [tr(OPZIONI[k]), Opzioni.valore(k)]])
			voci.append(["indietro", "Indietro"])
			var avviso := tr("\nNessun joypad collegato: i menu e la pausa rispondono anche alla tastiera.") if Opzioni.comandi == "joypad" and Input.get_connected_joypads().is_empty() else ""
			scrivi.call("OPZIONI", "", _aiuto() + ("" if Comandi.tocco else avviso), 0.7)
		"ricomincia":
			voci = [["indietro", "No, torna indietro"], ["nuova", "Sì, ricomincia da capo"]]
			scrivi.call("RICOMINCIARE?", tr("La partita salvata (%s) sarà cancellata:\npunteggio, armi e segreti trovati andranno persi.") % _testo_di("salvata"), "", 0.7)
		"arsenale":
			y = 153.0
			voci = Partita.armi_fra_cui_scegliere().map(func(a): return [a, _riga_arma(a)])
			voci.append(["armi_scelte", _riga_conferma()])
			if da < 0:
				da = voci.size() - 1
			_descrivi(clampi(da, 0, voci.size() - 1))
		"metti_via":
			y = 176.0
			voci = Partita.armi_portate().filter(func(a): return not Partita.serve_qui(a)).map(func(a): return [a, _riga_arma(a)])
			if da < 0:
				da = voci.map(func(v): return v[0]).find(Partita.arma)
			_descrivi(clampi(da, 0, voci.size() - 1))
		"conferma_via":
			voci = [["via_si", "Sì, mettila via"], ["indietro", "No, scegli un'altra"]]
			scrivi.call("METTERLA VIA?", "%s\n%s" % [tr(Partita.NOMI_ARMI[_via]), tr("Potrai riprenderla, coi suoi potenziamenti, solo in un'officina nascosta." if Partita.ultimo_bioma else "Potrai riprenderla, coi suoi potenziamenti, dopo il boss del bioma\no in un'officina.")], "", 0.75)
		"chiedi_uscita":
			voci = [["indietro", "No, resta"], ["esci", "Sì, esci"]]
			scrivi.call("USCIRE DAL GIOCO?", "", "", 0.7)
	indice = clampi(da, 0, voci.size() - 1)
	var passo := 17.0 if nome == "arsenale" or (nome == "titolo" and voci.size() > 5) else PASSO
	if Comandi.tocco:
		# quanto basta per un dito, ma senza arrivare alla riga in basso
		passo = minf(PASSO_A_DITA, (SOTTO_A_DITA - 4.0 - y) / voci.size())
	_disegna(y, passo)


## Un testo di chi ha aperto il menu: pronto, o da comporre nella lingua del momento.
func _testo_di(nome: String) -> String:
	var v: Variant = _dati.get(nome, "")
	return v.call() if v is Callable else v


func _riga_arma(a: String) -> String:
	return "%s  %s%s" % [tr(Partita.NOMI_ARMI[a]), Partita.ROMANI[Partita.livello_arma(a)], "" if Partita.porta(a) else tr("   (messa via)")]


func _riga_conferma() -> String:
	var n: int = Partita.armi_portate().size() - Partita.ARMI_MAX
	if n == 0:
		return "Riparti con queste quattro"
	return tr("Mettine via ancora %d") % n if n > 0 else tr("Scegline ancora %d") % -n


## Testi delle schermate che cambiano con la voce indicata: per le armi, in basso, i loro pregi.
func _descrivi(i: int) -> void:
	if pagina == "modalita":
		scrivi.call("MODALITÀ", TESTO_RIPARTI if voci[i][0] == "ricomincia_con_armi" else TESTI_MODALITA.get(voci[i][0].trim_prefix("modo_"), ""), "Tocca di nuovo per scegliere" if Comandi.tocco else "", 0.7)
		return
	var pregio: String = PREGI.get(voci[i][0], "Quelle messe via conservano i potenziamenti: d'ora in poi si riprendono solo in un'officina nascosta." if Partita.ultimo_bioma else "Quelle messe via conservano i potenziamenti: si riprendono dopo il boss del bioma o in un'officina.")
	if pagina == "arsenale":
		scrivi.call("ARSENALE", "Nives porta quattro armi. Quali, da qui in poi?", pregio, 0.8)
	else:
		scrivi.call("TROPPE ARMI", tr("%s: completa! Ma Nives porta solo quattro armi.\nQuale metti via?") % tr(Partita.NOMI_ARMI[Partita.arma]), pregio, 0.8)


func _tocca_arma(a: String) -> void:
	if pagina == "metti_via":
		_via = a
		_entra("conferma_via")
		return
	if Partita.serve_qui(a) and Partita.porta(a):
		scrivi.call("ARSENALE", "Quest'arma resta con Nives: qui serve per arrivare al boss.", PREGI[a], 0.8)
		return
	if Partita.porta(a):
		if Partita.armi_portate().size() <= 1:
			return
		Partita.metti_via(a)
	elif Partita.armi_portate().size() >= Partita.ARMI_MAX:
		scrivi.call("ARSENALE", "Ne porti già quattro: prima mettine via una.", PREGI[a], 0.8)
		return
	else:
		Partita.riprendi_arma(a)
	_mostra(pagina, indice, _dati)


func _aiuto() -> String:
	if Comandi.tocco:
		return ""
	match Opzioni.comandi:
		"tastiera": return tr(AIUTO_TASTIERA)
		"joypad": return tr(AIUTO_JOYPAD)
	return tr(AIUTO_TASTIERA) + tr("\nJoypad: A salta, X spara, B rotola, Y Lampo, LB arma, LT Torcia, RB mira ferma, Start pausa")


func _disegna(y: float, passo := PASSO) -> void:
	for r in _righe + _gemme:
		r.queue_free()
	_righe.clear()
	_gemme.clear()
	for i in voci.size():
		var l := Label.new()
		l.text = tr(voci[i][1])
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_outline_color", Color(0.15, 0.04, 0.1))
		l.add_theme_constant_override("outline_size", 4)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if Comandi.tocco else VERTICAL_ALIGNMENT_TOP
		l.position = Vector2(160 + (SPOSTA_TITOLO if pagina == "titolo" else 0.0), y + i * passo)
		l.size = Vector2(320, passo)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.gui_input.connect(_su_mouse.bind(i))
		add_child(l)
		_righe.append(l)
		if voci[i][0] in PREGI:
			var g := Gemma.new()
			g.tipo = voci[i][0]
			g.position = Vector2(176, y + (i + 0.5) * passo + 1)
			g.scale = Vector2(0.75, 0.75)
			g.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			g.modulate.a = 1.0 if Partita.porta(g.tipo) else 0.3
			add_child(g)
			_gemme.append(g)
	_colora()


func _colora() -> void:
	for i in _righe.size():
		_righe[i].text = ("›  %s  ‹" if i == indice and not voci[i][0] in OPZIONI else "%s") % tr(voci[i][1])
		_righe[i].add_theme_color_override("font_color", COLORE_SCELTA if i == indice else (COLORE.darkened(0.35) if voci[i][0] in PREGI and not Partita.porta(voci[i][0]) else COLORE))


## Cambia la voce indicata.
func _indica(i: int) -> void:
	indice = i
	_colora()
	if pagina in ["arsenale", "metti_via", "modalita"]:
		_descrivi(i)


func _su_mouse(ev: InputEvent, i: int) -> void:
	if Comandi.tocco:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and _attesa <= 0.0:
			if pagina in DUE_TOCCHI and i != indice:
				Suoni.suona("tintinnio", -14.0, 1.4)
				_indica(i)
			else:
				indice = i
				_conferma()
	elif ev is InputEventMouseMotion and i != indice:
		_indica(i)
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and _attesa <= 0.0:
		indice = i
		_conferma()


func _process(delta: float) -> void:
	if not aperto():
		return
	_attesa -= delta
	if _attesa > 0.0:
		return
	var passo := int(Input.is_action_just_pressed("menu_giu")) - int(Input.is_action_just_pressed("menu_su"))
	var lato := int(Input.is_action_just_pressed("menu_destra")) - int(Input.is_action_just_pressed("menu_sinistra"))
	if _enciclopedia.visible:
		_comanda_enciclopedia(passo, lato)
	elif passo != 0:
		Suoni.suona("tintinnio", -14.0, 1.4)
		_indica(posmod(indice + passo, voci.size()))
	elif lato != 0 and voci[indice][0] in OPZIONI:
		_cambia_opzione(lato)
	elif Input.is_action_just_pressed("conferma") or Input.is_action_just_pressed("salto"):
		_conferma()
	elif Input.is_action_just_pressed("indietro") or Input.is_action_just_pressed("pausa"):
		_indietro()


func _comanda_enciclopedia(passo: int, lato: int) -> void:
	if passo != 0:
		_enciclopedia.muovi(passo)
		Suoni.suona("tintinnio", -14.0, 1.4)
	elif lato != 0:
		_enciclopedia.cambia_sezione(lato)
		Suoni.suona("tintinnio", -10.0, 1.2)
	elif Input.is_action_just_pressed("indietro") or Input.is_action_just_pressed("pausa") \
			or (_enciclopedia.su_indietro() and (Input.is_action_just_pressed("conferma") or Input.is_action_just_pressed("salto"))):
		Suoni.suona("tintinnio", -8.0)
		_torna()


func _cambia_opzione(verso: int) -> void:
	Opzioni.cambia(voci[indice][0], verso)
	Suoni.suona("tintinnio", -10.0, 1.2)
	_mostra(pagina, indice, _dati)


func _conferma() -> void:
	var voce: String = voci[indice][0]
	if voce in OPZIONI:
		_cambia_opzione(1)
		return
	Suoni.suona("tintinnio", -8.0)
	if voce in PREGI:
		_tocca_arma(voce)
		return
	if voce.begins_with("modo_"):
		scelto.emit(voce)
		scelto.emit(_poi)
		return
	if (voce == "nuova" or voce.begins_with("boss_")) and _dati.get("modalita", false):
		scegli_modalita(voce)
		return
	match voce:
		"indietro": _torna()
		"aggiornamenti": apri_indirizzo.call(PAGINA_DOWNLOAD["it" if TranslationServer.get_locale().begins_with("it") else "en"])
		"armi_scelte":
			if Partita.armi_portate().size() == Partita.ARMI_MAX:
				Partita.arsenale_da_rifare = false
				scelto.emit(voce)
		"via_si":
			Partita.metti_via(_via)
			scelto.emit("armi_scelte")
		"scegli_boss": _entra(voce, _dati["scelto"])
		"enciclopedia", "opzioni", "ricomincia", "chiedi_uscita": _entra(voce)
		_: scelto.emit(voce)


## Le schermate delle armi non si saltano: Esc non le chiude.
## Esc: dalle pagine interne si torna a quella prima, dalla pausa al gioco, dal titolo si chiede se uscire.
func _indietro() -> void:
	if not _pila.is_empty():
		_torna()
	elif pagina == "titolo":
		_entra("chiedi_uscita")
	elif pagina == "pausa":
		scelto.emit("riprendi")
	elif pagina == "fine":
		scelto.emit("titolo")


## La gemma di un'arma accanto al suo nome.
class Gemma extends Node2D:
	var tipo := ""

	func _draw() -> void:
		Premio.gemma(self, tipo)
