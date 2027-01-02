extends SceneTree
## Prova automatica della lingua inglese (docs/sviluppo/lingue.md):
##   godot --headless --path . --fixed-fps 60 -s tests/prova_lingua.gd
## Ogni testo che si legge nel gioco deve avere la sua traduzione in assets/lingue/en.po: chi aggiunge una scritta in
## italiano e si dimentica dell'inglese lo scopre qui.

const PO := "res://assets/lingue/en.po"
## Scritte che non si leggono nel gioco, o che sono uguali in tutte le lingue.
const ESCLUSI := ["SALMASTRA", "Lingua / Language", "Italiano", "English", "Nives", "Effetti", "Master", "Suoni",
	"VITA", "VITA_FASI", "DEBUG_GIPETO", "colpo ", "dopo "]
## File coi testi solo per chi sviluppa, le note della musica, o le istruzioni per le dita (qui si provano a parte).
const FILE_ESCLUSI := ["comandi.gd", "spartiti.gd", "preparazione.gd", "progressi.gd", "traguardi.gd"]
## Nomi dei titoli di coda: non si traducono.
const FIRME := ["fullo", "Claude", "Claudio", "Claudia", "Cláudio", "Klaudia", "Claudius", "Claudi", "Klaudiusz", "Klaudie", "Claudiu",
	"Claudine", "Klaudio", "Claudette", "Banana", "Gemini", "Gemelli"]

var falliti := 0
var _traduzione: Translation


func _init() -> void:
	_prova.call_deferred()


func _verifica(nome: String, ok: bool, valore: Variant = "") -> void:
	print("%s  %s  %s" % ["OK   " if ok else "FALLITO", nome, "" if ok else valore])
	if not ok:
		falliti += 1


func _prova() -> void:
	await process_frame
	_traduzione = load(PO)
	_verifica("nelle prove si parte in italiano", tr("Nuova partita") == "Nuova partita" and TranslationServer.get_locale() == "it", TranslationServer.get_locale())
	_tutti_tradotti()
	_segnaposti()
	var opzioni := root.get_node("/root/Opzioni")
	_verifica("sistema italiano: italiano; ogni altro: inglese", opzioni.lingua_di("it") == "it" and opzioni.lingua_di("en") == "en" and opzioni.lingua_di("de") == "en")
	opzioni.percorso = "user://prova_opzioni_lingua.cfg"
	await _nel_gioco(opzioni)
	_schede_dentro()
	_a_dita()
	opzioni.lingua = "it"
	opzioni.carica()
	_verifica("la lingua scelta resta salvata", opzioni.lingua == "en" and TranslationServer.get_locale() == "en", opzioni.lingua)
	DirAccess.remove_absolute(opzioni.percorso)
	TranslationServer.set_locale("it")
	print("Prove fallite: %d" % falliti)
	quit(1 if falliti else 0)


func _file(cartella: String) -> Array:
	var r := []
	for sotto in DirAccess.get_directories_at(cartella):
		r += _file(cartella + "/" + sotto)
	for f in DirAccess.get_files_at(cartella):
		if f.ends_with(".gd") and not f in FILE_ESCLUSI:
			r.append(cartella + "/" + f)
	return r


## Una scritta da leggere: ha uno spazio, una maiuscola o una lettera accentata, e almeno due lettere di fila.
func _da_leggere(t: String) -> bool:
	if "res://" in t or "user://" in t or "shader_type" in t or t in ESCLUSI or t in FIRME:
		return false
	var parola := RegEx.create_from_string("\\p{L}{2,}")
	var segno := RegEx.create_from_string("[ \\p{Lu}àèéìòù«»’]")
	return segno.search(t) != null and parola.search(t.replace("\\n", " ")) != null


func _tutti_tradotti() -> void:
	var scritta := RegEx.create_from_string("(?<![&^$])\"((?:[^\"\\\\]|\\\\.)*)\"")
	var altro_alfabeto := RegEx.create_from_string("[\\p{Cyrillic}\\p{Greek}]")
	var romano := RegEx.create_from_string("^[IV]+$")
	var mancano := []
	var viste := 0
	for f in _file("res://scripts"):
		for riga in FileAccess.get_file_as_string(f).split("\n"):
			if riga.strip_edges().begins_with("#") or "push_warning" in riga or "OS.get_environment" in riga or "find_children" in riga:
				continue
			for m in scritta.search_all(riga):
				var t := m.get_string(1)
				if not _da_leggere(t) or altro_alfabeto.search(t) or romano.search(t):
					continue
				viste += 1
				if _traduzione.get_message(t.c_unescape()) == &"":
					mancano.append("%s: %s" % [f.get_file(), t])
	_verifica("ogni scritta ha la sua traduzione (%d lette)" % viste, viste > 900 and mancano.is_empty(), "\n  " + "\n  ".join(mancano))


## I numeri e i nomi che il gioco infila nelle frasi devono restare gli stessi, nello stesso ordine.
func _segnaposti() -> void:
	var segno := RegEx.create_from_string("%0?\\d*[ds]")
	var diversi := []
	for m in _traduzione.get_message_list():
		var a := segno.search_all(m).map(func(x): return x.get_string())
		var b := segno.search_all(_traduzione.get_message(m)).map(func(x): return x.get_string())
		if a != b:
			diversi.append(m)
	_verifica("stessi segnaposti nelle due lingue", diversi.is_empty(), diversi)


## Il menu in inglese, la lingua cambiata dalla pausa e le scritte composte.
func _nel_gioco(opzioni: Node) -> void:
	var gioco: Node = load("res://scenes/main.tscn").instantiate()
	gioco.salva_su_disco = false
	root.add_child(gioco)
	await process_frame
	var partita := root.get_node("/root/Partita")
	gioco.menu.apri("pausa", {"testo": gioco._testo_pausa})
	gioco.menu._entra("opzioni")
	var voci: Array = gioco.menu.voci.map(func(v): return v[0])
	_verifica("nelle opzioni c'è la lingua", "lingua" in voci, voci)
	gioco.menu.indice = voci.find("lingua")
	gioco.menu._cambia_opzione(1)
	_verifica("cambia subito", opzioni.lingua == "en" and "English" in gioco.menu._righe[gioco.menu.indice].text, gioco.menu._righe[gioco.menu.indice].text)
	_verifica("anche le altre voci", gioco.menu._righe[0].text.begins_with("Controls:"), gioco.menu._righe[0].text)
	gioco.menu._torna()
	_verifica("e la pausa già aperta", gioco._testo.text.begins_with("Score ") and "Lens fragments" in gioco._testo.text, gioco._testo.text)
	_verifica("un salvataggio in italiano si legge in inglese", tr("dopo %s") % tr("I Tornanti") == "after The Switchbacks")
	partita.pezzi["fascio"] = 1
	var segreto: Script = load("res://scripts/segreto.gd")
	var annuncio: String = segreto.annuncio({"tipo": "pezzo", "arma": "fascio", "completa": false, "n": 1, "di": 3})
	_verifica("annuncio di un segreto", annuncio.begins_with("Secret ") and annuncio.ends_with("Part of the Torch 1/3"), annuncio)
	_verifica("nome breve di un'arma", partita.nome_breve("dischi") == "Discs", partita.nome_breve("dischi"))
	gioco.queue_free()
	await process_frame


## Le schede complete dei mostri, in inglese, stanno nel loro riquadro.
func _schede_dentro() -> void:
	var pagina: Script = load("res://scripts/schede/pagina_enciclopedia.gd")
	var f := ThemeDB.fallback_font
	var alto := func(t: String) -> float: return f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, pagina.SCHEDA.size.x - 20.0, 11).y
	var fuori := []
	for v in pagina.Bestiario.VOCI:
		# come in _disegna_mostro: la Storia parte da 198, poi la Tattica
		var fine: float = 198.0 + 14.0 + alto.call(tr(v["storia"])) + 6.0 + 14.0 + alto.call(tr(v["fa"]) + " " + tr(v["batte"])) - f.get_ascent(11)
		if fine > pagina.SCHEDA.end.y:
			fuori.append("%s %d" % [v["id"], fine])
	_verifica("le schede dei mostri stanno nel riquadro", TranslationServer.get_locale() == "en" and fuori.is_empty(), fuori)


## In inglese, sul telefono: nessuna istruzione nomina un tasto che non c'è.
func _a_dita() -> void:
	var comandi := root.get_node("/root/Comandi")
	comandi.tocco = true
	var tasto := RegEx.create_from_string("(?<![\\w'])(Space|Esc|Shift|[JKLQ])(?![\\w'])|\\b[Pp]ress (Down|Up|Space)\\b")
	var restano := []
	for m in _traduzione.get_message_list():
		# le righe d'aiuto coi tasti sul telefono non compaiono
		if m.begins_with("A/D corri") or m.begins_with("levetta o croce") or m.begins_with("\nJoypad") or m.begins_with("Su e giù: scegli"):
			continue
		if " + " in m or m in ["Spazio", "D, poi J"]:
			continue  # i tasti dell'ombra guida passano da adatta_tasti
		var t: String = comandi.adatta(m)
		if tasto.search(t):
			restano.append(t)
	_verifica("sul telefono i testi inglesi non nominano tasti", restano.is_empty(), "\n  " + "\n  ".join(restano))
	_verifica("anche quelli dell'ombra guida", comandi.adatta_tasti("D, poi J") == "Stick right, then Fire" and comandi.adatta_tasti("Spazio + D") == "Jump + Stick right", comandi.adatta_tasti("D, poi J"))
	comandi.tocco = false
