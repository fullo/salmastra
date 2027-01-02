extends SceneTree
## Prova dei menu, delle opzioni e del salvataggio su disco, con file di prova al posto di quelli di chi gioca.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_menu.gd

const FILE := "user://prova_partita.cfg"
const FILE_OPZIONI := "user://prova_opzioni.cfg"
const Progressi := preload("res://scripts/progressi.gd")
const FILE_TRAGUARDI := "user://prova_traguardi.cfg"
var falliti := 0
var gioco: Node
var Partita: Node:
	get: return root.get_node("/root/Partita")
var Opzioni: Node:
	get: return root.get_node("/root/Opzioni")


func _initialize() -> void:
	await process_frame
	Progressi.percorso = FILE
	load("res://scripts/traguardi.gd").percorso = FILE_TRAGUARDI
	Progressi.cancella()
	Opzioni.percorso = FILE_OPZIONI
	await _apri_gioco()

	# mai giocato: niente «Continua»
	_verifica("mai giocato: Nuova partita, Opzioni, Controlla aggiornamenti, Esci", _nomi() == ["nuova", "opzioni", "aggiornamenti", "chiedi_uscita"], _nomi())
	await _premi("indietro")
	_verifica("Esc nel titolo chiede se uscire, partendo dal no", gioco.menu.pagina == "chiedi_uscita" and _voce() == "indietro", gioco.menu.pagina)
	await _premi("indietro")
	_verifica("Esc torna al titolo", gioco.menu.pagina == "titolo", gioco.menu.pagina)

	# aggiornamenti: solo un collegamento alla pagina dei download, nella lingua in uso
	var aperti := []
	gioco.menu.apri_indirizzo = func(indirizzo): aperti.append(indirizzo)
	await _scegli("aggiornamenti")
	TranslationServer.set_locale("en")
	await _premi("conferma")
	TranslationServer.set_locale("it")
	_verifica("Controlla aggiornamenti apre la pagina dei download in italiano e in inglese", aperti == ["https://fullo.github.io/salmastra/#scarica", "https://fullo.github.io/salmastra/site/en.html#scarica"], aperti)
	_verifica("e si resta nel titolo, con la versione scritta accanto", gioco.menu.pagina == "titolo" and gioco.menu.voci[gioco.menu.indice][1].ends_with(ProjectSettings.get_setting("application/config/version")), gioco.menu.voci)

	# opzioni
	await _scegli("opzioni")
	await _scegli("musica")
	_verifica("musica spenta: tace solo il canale della musica", _muto("Musica") and not _muto("Effetti"), [_muto("Musica"), _muto("Effetti")])
	await _scegli("effetti")
	_verifica("effetti spenti", _muto("Effetti"), _muto("Effetti"))
	await _scegli("comandi")
	_verifica("solo tastiera: il salto non risponde al joypad, la pausa sì", not _ha_joypad("salto") and _ha_tasti("salto") and _ha_joypad("pausa"), Opzioni.comandi)
	await _premi("menu_destra")
	_verifica("solo joypad: il salto non risponde alla tastiera, menu e pausa sì", _ha_joypad("salto") and not _ha_tasti("salto") and _ha_tasti("pausa") and _ha_tasti("conferma"), Opzioni.comandi)
	await _scegli("tutto_schermo")
	Opzioni.musica = true
	Opzioni.comandi = "entrambi"
	Opzioni.tutto_schermo = false
	Opzioni.carica()
	_verifica("le scelte restano salvate", not Opzioni.musica and not Opzioni.effetti and Opzioni.comandi == "joypad" and Opzioni.tutto_schermo, [Opzioni.musica, Opzioni.effetti, Opzioni.comandi, Opzioni.tutto_schermo])
	for k in ["musica", "effetti", "comandi", "tutto_schermo"]:
		Opzioni.cambia(k)
	_verifica("tutto torna come prima", not _muto("Musica") and not _muto("Effetti") and _ha_tasti("salto") and _ha_joypad("salto"), Opzioni.comandi)
	await _premi("indietro")

	# si gioca
	await _scegli("nuova")
	await _attendi(5)
	_verifica("la partita parte, senza saltare per il tasto di conferma", Partita.in_gioco() and not paused and gioco.nives.velocity.y >= 0.0, gioco.nives.velocity)
	_verifica("la partita nuova è già salvata", Progressi.leggi().get("scena") == gioco.sequenza()[0], Progressi.leggi().get("scena"))
	await _premi("pausa")
	_verifica("Esc in gioco apre la pausa", paused and _nomi() == ["riprendi", "lanterna", "enciclopedia", "opzioni", "titolo", "esci"], _nomi())
	await _attendi(15)
	await _premi("indietro")
	await _attendi(5)
	_verifica("Esc riprende", not paused and Partita.in_gioco() and not gioco.menu.aperto(), paused)

	# una lanterna più avanti, un segreto, un frammento, una cassa
	var lanterna: Node2D = _lanterne()[2]
	var segreto: Node2D = gioco.livello.get_children().filter(func(n): return n.is_in_group("segreto"))[0]
	var lente: Node2D = gioco.livello.get_children().filter(func(n): return n.is_in_group("premio") and n.tipo == "lente")[0]
	var cassa: Node2D = gioco.livello.get_children().filter(func(n): return n.is_in_group("cassa"))[0]
	var casse := _quanti("cassa")
	var premi_lente := _lenti()
	var id: String = segreto.id
	cassa.colpisci(9)
	Partita.vite = 7
	Partita.livelli_armi["rosa"] = 2
	Partita.potenzia("dischi")
	lente._su_corpo(gioco.nives)
	segreto._su_corpo(gioco.nives)
	gioco.nives.global_position = lanterna.global_position + Vector2(0, -2)
	gioco.nives.velocity = Vector2.ZERO
	await _attendi(20)
	var punto: Vector2 = gioco.nives.punto_ripartenza
	_verifica("la lanterna è il punto di ripartenza", punto.distance_to(lanterna.global_position) < 5.0, punto)
	var prima: Dictionary = Partita.istantanea()
	await _premi("pausa")
	await _attendi(15)
	await _scegli("titolo")
	_verifica("dalla pausa al menu iniziale: ora c'è «Continua»", gioco.menu.pagina == "titolo" and _nomi() == ["continua", "ricomincia", "enciclopedia", "opzioni", "aggiornamenti", "chiedi_uscita"], _nomi())

	# come riaprire il gioco: tutto da capo, resta solo il file
	gioco.queue_free()
	await _attendi(3)
	Partita.nuova_partita()
	await _apri_gioco()
	_verifica("riaprendo, la prima voce è Continua", _voce() == "continua", _nomi())
	await _scegli("continua")
	await _attendi(20)
	var dopo: Dictionary = Partita.istantanea()
	for k in ["vite", "punteggio", "armi_possedute", "pezzi", "livelli_armi", "arma", "segreti_livello", "segreti_trovati", "frammenti_lente", "_prossima_vita_extra"]:
		_verifica("riprende %s" % k, dopo[k] == prima[k], [prima[k], dopo[k]])
	_verifica("riparte dall'ultima lanterna, che è accesa", gioco.nives.global_position.distance_to(punto) < 40.0 and _lanterne()[2].acceso, gioco.nives.global_position)
	_verifica("la telecamera è su Nives", gioco.livello.camera.global_position.distance_to(gioco.nives.global_position) < 200.0, gioco.livello.camera.global_position)
	_verifica("il segreto già scoperto è aperto", gioco.livello.get_children().filter(func(n): return n.is_in_group("segreto") and n.id == id)[0].aperto, id)
	_verifica("frammento e cassa già presi non tornano", _lenti() == premi_lente - 1 and _quanti("cassa") == casse - 1, [premi_lente, _lenti(), casse, _quanti("cassa")])

	# partita finita: si salva ciò che si avrebbe continuando
	Partita.vite = 1
	Partita.danno(1000.0)
	_verifica("la vita persa è già salvata mentre Nives si accascia", Progressi.leggi()["partita"]["vite"] == Partita.VITE_INIZIALI and gioco.menu.pagina == "", gioco.menu.pagina)
	await _attendi(160)
	_verifica("partita finita", gioco.menu.pagina == "fine" and Partita.stato == Partita.Stato.FINE, gioco.menu.pagina)
	_verifica("salvata con vite piene e punteggio azzerato", Progressi.leggi()["partita"]["vite"] == Partita.VITE_INIZIALI and Progressi.leggi()["partita"]["punteggio"] == 0, Progressi.leggi()["partita"])
	await _attendi(30)
	await _scegli("riprova")
	await _attendi(5)
	_verifica("si continua", Partita.in_gioco() and not paused and Partita.vite == 3, Partita.vite)

	# stage superato: si riprende dal successivo, anche chiudendo prima di proseguire
	Partita.vinci()
	await _attendi(5)
	var seq: Array = gioco.sequenza()
	_verifica("stage superato: salvato il successivo", Progressi.leggi().get("scena") == seq[1] and Progressi.leggi()["punto"] == null, Progressi.leggi().get("scena"))
	await _attendi(170)
	await _premi("indietro")
	await _attendi(30)
	_verifica("Esc dopo lo stage porta al menu iniziale", gioco.menu.pagina == "titolo", gioco.menu.pagina)
	await _scegli("continua")
	await _attendi(10)
	_verifica("si riprende dal secondo stage", gioco.livello.scene_file_path == seq[1] and Partita.in_gioco() and Partita.livello_corrente == seq[1] and Partita.segreti_livello.is_empty() and Partita.presi_livello.is_empty() and Partita.tempo > 800.0, [gioco.livello.scene_file_path, Partita.tempo])

	# ricominciare da capo, con conferma
	await _premi("pausa")
	await _attendi(15)
	await _scegli("titolo")
	await _attendi(30)
	await _scegli("ricomincia")
	_verifica("ricominciare chiede conferma, partendo dal no", gioco.menu.pagina == "ricomincia" and _voce() == "indietro", gioco.menu.pagina)
	await _scegli("indietro")
	_verifica("col no il salvataggio resta", Progressi.leggi().get("scena") == seq[1], Progressi.leggi().get("scena"))
	await _scegli("ricomincia")
	await _scegli("nuova")
	await _attendi(5)
	_verifica("da capo: livello 1, tutto azzerato e salvato", gioco.livello.scene_file_path == seq[0] and Partita.punteggio == 0 and Partita.segreti_trovati == 0 and Progressi.leggi().get("scena") == seq[0], Progressi.leggi().get("scena"))

	# file rovinato: come se non ci fosse
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string("[salvataggio]\nversione=1\nscena=42\n")
	f.close()
	_verifica("un salvataggio rovinato non blocca il gioco", Progressi.leggi().is_empty(), Progressi.leggi())

	# ultimo stage superato: niente più da continuare
	gioco._salva()
	gioco._partita_completata()
	_verifica("a gioco finito si apre la scelta della modalità", gioco.menu.pagina == "modalita", gioco.menu.pagina)
	await _attendi(30)
	await _premi("indietro")
	_verifica("dietro c'è il titolo, che riparte da Nuova partita", _nomi()[0] == "nuova" and not FileAccess.file_exists(FILE), _nomi())

	Progressi.cancella()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE_OPZIONI))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE_TRAGUARDI))
	print("RISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "FALLITO", falliti])
	quit(1 if falliti else 0)


func _apri_gioco() -> void:
	gioco = load("res://scenes/main.tscn").instantiate()
	root.add_child(gioco)
	gioco.salva_su_disco = true  # nelle prove è spento
	gioco._mostra_titolo()
	await _attendi(30)


func _lanterne() -> Array:
	return gioco.livello.get_children().filter(func(n): return n.get_script() == load("res://scripts/salvataggio.gd"))


func _quanti(gruppo: String) -> int:
	return gioco.livello.get_children().filter(func(n): return n.is_in_group(gruppo)).size()


func _lenti() -> int:
	return gioco.livello.get_children().filter(func(n): return n.is_in_group("premio") and n.tipo == "lente").size()


func _muto(canale: String) -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index(canale))


func _ha_tasti(azione: String) -> bool:
	return InputMap.action_get_events(azione).any(func(e): return e is InputEventKey)


func _ha_joypad(azione: String) -> bool:
	return InputMap.action_get_events(azione).any(func(e): return e is InputEventJoypadButton)


func _nomi() -> Array:
	return gioco.menu.voci.map(func(v): return v[0])


func _voce() -> String:
	return gioco.menu.voci[gioco.menu.indice][0]


## Scende fino alla voce, coi comandi, e la conferma.
func _scegli(voce: String) -> void:
	await _attendi(8)
	for i in gioco.menu.voci.size():
		if _voce() == voce:
			break
		await _premi("menu_giu")
	_verifica("si arriva alla voce %s" % voce, _voce() == voce, _nomi())
	await _premi("conferma")


func _premi(azione: String) -> void:
	await _attendi(8)
	Input.action_press(azione)
	await process_frame
	await process_frame
	Input.action_release(azione)
	await process_frame


func _attendi(n: int) -> void:
	for i in n:
		await process_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
