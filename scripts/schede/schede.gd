extends CanvasLayer
## Ciò che l'Enciclopedia del menu sa già (autoload "Schede"). Regole di Francesco (2026-12-24):
##   armi    ogni livello raggiunto scopre la sua riga della scheda
##   mostri  la prima uccisione apre la scheda (nome e storia); le informazioni tattiche arrivano quando si sono
##           uccisi tutti quelli del gioco, anche in partite diverse. Un boss si completa sconfiggendolo una volta.
## Ogni mostro collocato in uno stage ha un numero (vedi numera): ucciderlo di nuovo dopo un caricamento non conta.
## Sta in un file suo (user://enciclopedia.cfg), separato dalla partita: a gioco finito o ricominciando da capo la
## partita si cancella, l'Enciclopedia resta. Con --boss e nelle prove automatiche non si scrive niente su disco.

const Bestiario := preload("res://scripts/schede/bestiario.gd")
const Progressi := preload("res://scripts/progressi.gd")
const OGNI := 0.1  # secondi fra un controllo e l'altro
const PASSO_STAGE := 1000  # numero di un esemplare: stage * PASSO_STAGE + posto fra quelli della sua specie
const DURATA_AVVISO := 2.6

var percorso := "user://enciclopedia.cfg"
var su_disco := false
var armi := {}  # nome -> livello più alto raggiunto
var uccisi := {}  # id del mostro -> quante uccisioni, ripetute comprese
var esemplari := {}  # id del mostro -> numeri degli esemplari uccisi almeno una volta
var _t := 0.0
var _da_scrivere := false
var _seguiti := {}  # id delle istanze già agganciate -> true
var _avviso: Label
var _coda: Array[String] = []
var _t_avviso := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	layer = 4
	_avviso = Label.new()
	_avviso.position = Vector2(340, 340)
	_avviso.size = Vector2(292, 14)
	_avviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_avviso.add_theme_font_size_override("font_size", 9)
	_avviso.add_theme_color_override("font_color", Color(1.0, 0.85, 0.55))
	_avviso.add_theme_color_override("font_outline_color", Color(0.13, 0.05, 0.09))
	_avviso.add_theme_constant_override("outline_size", 4)
	_avviso.visible = false
	add_child(_avviso)
	Partita.cambiato.connect(_guarda_armi)
	if get_tree().get_script() == null:
		su_disco = true
		carica()


func carica() -> void:
	armi = {}
	uccisi = {}
	esemplari = {}
	var f := ConfigFile.new()
	if FileAccess.file_exists(percorso) and f.load(percorso) == OK:
		armi = _numeri(f.get_value("enciclopedia", "armi", {}), func(a): return a in Partita.ARMI)
		uccisi = _numeri(f.get_value("enciclopedia", "uccisi", {}), func(m): return not Bestiario.voce(m).is_empty())
		_leggi_esemplari(f.get_value("enciclopedia", "esemplari", {}))
	else:
		_recupera(Progressi.leggi())


## Solo le righe sensate di una tabella letta da disco: nome conosciuto -> numero positivo.
func _numeri(v: Variant, conosciuto: Callable) -> Dictionary:
	var d := {}
	if v is Dictionary:
		for k in v:
			if k is String and v[k] is int and v[k] > 0 and conosciuto.call(k):
				d[k] = v[k]
	return d


## Solo i numeri che esistono ancora: se uno stage ha perso un mostro, il suo non conta più.
func _leggi_esemplari(v: Variant) -> void:
	if not v is Dictionary:
		return
	for id in v:
		if Bestiario.ESEMPLARI.has(id) and v[id] is Array:
			for n in v[id]:
				if n is int and n >= 0 and n % PASSO_STAGE < Bestiario.ESEMPLARI[id].get(n / PASSO_STAGE, 0):
					_segna(id, n)


## Vero se quell'esemplare non era ancora stato ucciso.
func _segna(id: String, numero: int) -> bool:
	if not esemplari.has(id):
		esemplari[id] = []
	if numero in esemplari[id]:
		return false
	esemplari[id].append(numero)
	return true


## Chi aveva una partita salvata prima che esistesse l'Enciclopedia ritrova le armi che ha, i boss già sconfitti e
## la scheda aperta (non completa) dei mostri degli stage superati.
func _recupera(dati: Dictionary) -> void:
	if dati.is_empty():
		return
	var possedute = dati["partita"].get("armi_possedute")
	var livelli = dati["partita"].get("livelli_armi")
	if possedute is Array and livelli is Dictionary:
		for a in possedute:
			if a in Partita.ARMI:
				armi[a] = int(livelli.get(a, 1))
		if armi.has("rosa"):
			# prima della 0.8.3 la Rosa aveva tre livelli; il V si scopre continuando la partita, se il bioma lo permette
			var l: int = armi["rosa"] if dati["partita"].has("rosa_a_cinque") else armi["rosa"] * 2 - 1
			armi["rosa"] = mini(l, Partita.LIVELLI_ROSA - 1)
	var tappe := []
	for bioma in load("res://scripts/gioco.gd").ECOSISTEMI:
		tappe += bioma
	var raggiunto := tappe.find(dati["scena"])
	for v in Bestiario.VOCI:
		if v["stage"] < raggiunto:
			uccisi[v["id"]] = 1
	salva()


func salva() -> void:
	_da_scrivere = false
	if not su_disco:
		return
	var f := ConfigFile.new()
	f.set_value("enciclopedia", "armi", armi)
	f.set_value("enciclopedia", "uccisi", uccisi)
	f.set_value("enciclopedia", "esemplari", esemplari)
	var errore := f.save(percorso)
	if errore != OK:
		push_warning("Enciclopedia non salvata: %s" % error_string(errore))


func livello_arma(nome: String) -> int:
	return armi.get(nome, 0)


func quanti(id: String) -> int:
	return uccisi.get(id, 0)


## Quanti esemplari diversi sono stati uccisi.
func diversi(v: Dictionary) -> int:
	return mini(quanti(v["id"]), 1) if v.has("boss") else esemplari.get(v["id"], []).size()


func completa(v: Dictionary) -> bool:
	return diversi(v) >= Bestiario.da_uccidere(v)


## Dove sono gli esemplari ancora da uccidere: stage -> quanti.
func mancanti(v: Dictionary) -> Dictionary:
	var d: Dictionary = Bestiario.ESEMPLARI[v["id"]].duplicate()
	for n in esemplari.get(v["id"], []):
		d[n / PASSO_STAGE] -= 1
	for stage in d.keys():
		if d[stage] <= 0:
			d.erase(stage)
	return d


## Dà un numero a ogni mostro dello stage appena caricato: prima quelli già in scena, poi quelli che le lanterne
## segrete sveglieranno e gli stormi. L'ordine è sempre lo stesso, perché gli stage si costruiscono sempre uguali.
## Ritorna {specie: quanti}.
func numera(livello: Node) -> Dictionary:
	var tappe := []
	for bioma in load("res://scripts/gioco.gd").ECOSISTEMI:
		tappe += bioma
	var stage := tappe.find(livello.scene_file_path)
	if stage < 0:
		return {}  # zona di prova
	var posti := {}
	var nuovo := func(id: String) -> int:
		posti[id] = posti.get(id, 0) + 1
		return stage * PASSO_STAGE + posti[id] - 1
	for c in get_tree().get_nodes_in_group("creatura"):
		var v := Bestiario.riconosci(c)
		if livello.is_ancestor_of(c) and not v.is_empty() and not v.has("boss"):
			c.set_meta("esemplare", nuovo.call(v["id"]))
	for l in get_tree().get_nodes_in_group("lanterna_segreta"):
		if livello.is_ancestor_of(l):
			l.set_meta("esemplari", l.mostri.map(func(m): return nuovo.call(m[1])))
	for s in get_tree().get_nodes_in_group("stormo"):
		if livello.is_ancestor_of(s):
			s.set_meta("esemplare", nuovo.call("rondine"))
	return posti


## Niente da leggere oltre alle armi di partenza: nel menu iniziale la voce non compare ancora.
func vuote() -> bool:
	return uccisi.is_empty() and armi.keys().all(func(a): return a in Partita.ARMI_INIZIALI and armi[a] == 1)


func _solo_boss() -> bool:
	return load("res://scripts/gioco.gd").solo_boss


func _guarda_armi() -> void:
	if Partita.stato != Partita.Stato.GIOCO or _solo_boss():
		return
	if Partita.livello_corrente == "":
		return  # senza sapere dove si è, il livello della Rosa non è certo
	for a in Partita.armi_possedute:
		var l: int = Partita.livello_arma(a)
		if l > livello_arma(a):
			armi[a] = l
			_da_scrivere = true


func _process(delta: float) -> void:
	_mostra_avviso(delta)
	_t -= delta
	if _t > 0.0:
		return
	_t = OGNI
	if Partita.stato == Partita.Stato.GIOCO:
		_segui_mostri()
	if _da_scrivere:
		salva()


## Aggancia i mostri e il boss comparsi da poco: si contano quando lasciano la scena abbattuti (i boss, quando
## avvisano di essere sconfitti). Così ogni specie funziona senza toccare il suo script.
func _segui_mostri() -> void:
	for c in get_tree().get_nodes_in_group("creatura"):
		if not _seguiti.has(c.get_instance_id()):
			_seguiti[c.get_instance_id()] = true
			c.tree_exiting.connect(_su_uscita.bind(c))
	for b in get_tree().get_nodes_in_group("boss"):
		if not _seguiti.has(b.get_instance_id()):
			_seguiti[b.get_instance_id()] = true
			b.tree_exiting.connect(func(): _seguiti.erase(b.get_instance_id()))
			for s in ["sconfitto", "sconfitta"]:
				if b.has_signal(s):
					b.connect(s, conta.bind(Bestiario.riconosci(b)))


func _su_uscita(c: Node) -> void:
	_seguiti.erase(c.get_instance_id())
	if Bestiario.abbattuto(c):
		conta(Bestiario.riconosci(c), c.get_meta("esemplare", -1))


## Un mostro ucciso in più. Senza numero (generato da un boss) apre la scheda ma non la completa.
func conta(v: Dictionary, numero := -1) -> void:
	if v.is_empty() or _solo_boss():
		return
	var n := quanti(v["id"]) + 1
	uccisi[v["id"]] = n
	var nuovo: bool = n == 1 if v.has("boss") else numero >= 0 and _segna(v["id"], numero)
	if nuovo and completa(v):
		_coda.append(tr("Enciclopedia: scheda completa, %s") % tr(v["nome"]))
	elif n == 1:
		_coda.append(tr("Enciclopedia: %s") % tr(v["nome"]))
	if v.has("boss"):
		salva()  # dopo un boss il gioco può fermarsi o cambiare stage subito
	else:
		_da_scrivere = true


## In basso a destra, un avviso alla volta.
func _mostra_avviso(delta: float) -> void:
	_t_avviso -= delta
	if _t_avviso <= 0.0 and not _coda.is_empty():
		_avviso.text = _coda.pop_front()
		_t_avviso = DURATA_AVVISO
	_avviso.visible = _t_avviso > 0.0 and Partita.stato in [Partita.Stato.GIOCO, Partita.Stato.VINTO]
	_avviso.modulate.a = clampf(_t_avviso * 2.0, 0.0, 1.0)
