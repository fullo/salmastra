extends Node
## Opzioni scelte nel menu (autoload "Opzioni"), conservate in user://opzioni.cfg:
## comandi, musica, effetti sonori, finestra o tutto schermo, lingua.

const COMANDI := ["entrambi", "tastiera", "joypad"]
const NOMI_COMANDI := {"entrambi": "Tastiera e joypad", "tastiera": "Tastiera", "joypad": "Joypad"}
## I testi nel codice sono in italiano; le altre lingue stanno in assets/lingue (docs/sviluppo/lingue.md).
const LINGUE := {"it": "Italiano", "en": "English"}
const SCALE_PULSANTI := {"piccoli": 0.85, "medi": 1.0, "grandi": 1.2}

var percorso := "user://opzioni.cfg"
var comandi := "entrambi"
var musica := true
var effetti := true
var tutto_schermo := false
var pulsanti := "medi"  # misura dei comandi da toccare, solo sui telefoni

var lingua := "it"  # la prima volta quella del sistema, se c'è; altrimenti inglese


func _ready() -> void:
	TranslationServer.set_locale(lingua)
	# nelle prove automatiche (godot -s ...) valgono sempre le opzioni di partenza
	if get_tree().get_script() == null:
		carica()


func carica() -> void:
	lingua = lingua_di(OS.get_locale_language())
	var f := ConfigFile.new()
	if f.load(percorso) == OK:
		var c = f.get_value("opzioni", "comandi", comandi)
		comandi = c if c in COMANDI else "entrambi"
		musica = bool(f.get_value("opzioni", "musica", musica))
		effetti = bool(f.get_value("opzioni", "effetti", effetti))
		tutto_schermo = bool(f.get_value("opzioni", "tutto_schermo", tutto_schermo))
		var p = f.get_value("opzioni", "pulsanti", pulsanti)
		pulsanti = p if SCALE_PULSANTI.has(p) else "medi"
		var l = f.get_value("opzioni", "lingua", lingua)
		lingua = l if LINGUE.has(l) else lingua
	applica()


## La lingua del gioco per chi ha il sistema in quella lingua: l'inglese è per tutti quelli che non trovano la loro.
func lingua_di(sistema: String) -> String:
	return sistema if LINGUE.has(sistema) else "en"


func salva() -> void:
	var f := ConfigFile.new()
	for k in ["comandi", "musica", "effetti", "tutto_schermo", "pulsanti", "lingua"]:
		f.set_value("opzioni", k, get(k))
	var errore := f.save(percorso)
	if errore != OK:
		push_warning("Opzioni non salvate: %s" % error_string(errore))


func applica() -> void:
	TranslationServer.set_locale(lingua)
	Comandi.usa(comandi)
	Suoni.accendi("Musica", musica)
	Suoni.accendi("Effetti", effetti)
	if Comandi.tocco or OS.has_feature("mobile"):  # un telefono è sempre a tutto schermo
		return
	var modo := DisplayServer.window_get_mode()
	var pieno := modo in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
	if pieno != tutto_schermo:  # una finestra ingrandita a mano resta com'è
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if tutto_schermo else DisplayServer.WINDOW_MODE_WINDOWED)


## Passa al valore successivo (verso = 1) o precedente (-1) di un'opzione, lo applica e lo conserva.
func cambia(nome: String, verso := 1) -> void:
	if nome == "comandi":
		comandi = COMANDI[posmod(COMANDI.find(comandi) + verso, COMANDI.size())]
	elif nome == "pulsanti":
		pulsanti = SCALE_PULSANTI.keys()[posmod(SCALE_PULSANTI.keys().find(pulsanti) + verso, SCALE_PULSANTI.size())]
	elif nome == "lingua":
		lingua = LINGUE.keys()[posmod(LINGUE.keys().find(lingua) + verso, LINGUE.size())]
	else:
		set(nome, not get(nome))
	applica()
	salva()


func valore(nome: String) -> String:
	match nome:
		"comandi": return tr(NOMI_COMANDI[comandi])
		"tutto_schermo": return tr("Tutto schermo" if tutto_schermo else "Finestra")
		"pulsanti": return tr(pulsanti.capitalize())
		"lingua": return LINGUE[lingua]
	return tr("Sì" if get(nome) else "No")
