extends Node
## Radice del gioco: carica il livello e mostra le schermate di titolo, pausa,
## fine partita e livello superato. Le schermate funzionano anche a gioco in pausa.

## Sequenza degli stage. Ogni ecosistema ha tre livelli e uno stage del boss; si caricano solo le scene
## che esistono già, così gli ecosistemi successivi si aggiungono in coda senza toccare altro.
const ECOSISTEMI := [
	["res://scenes/livello1.tscn", "res://scenes/livello2.tscn", "res://scenes/livello3.tscn", "res://scenes/stage_boss_a.tscn"],
	# bioma B, la montagna: sconfitto il suo mega boss si entra nella grotta
	["res://scenes/b_livello1.tscn", "res://scenes/b_livello2.tscn", "res://scenes/b_livello3.tscn", "res://scenes/stage_boss_b.tscn"],
	# bioma C, la grotta: sconfitto il suo mega boss si esce nel deserto di vetro
	["res://scenes/c_livello1.tscn", "res://scenes/c_livello2.tscn", "res://scenes/c_livello3.tscn", "res://scenes/stage_boss_c.tscn"],
	# bioma D, il deserto di vetro: ci si entra dal muro sfondato della grotta; oltre l'ultima duna c'è la città
	["res://scenes/d_livello1.tscn", "res://scenes/d_livello2.tscn", "res://scenes/d_livello3.tscn", "res://scenes/stage_boss_d.tscn"],
	# bioma E, la città riemersa: l'ultimo; sconfitta la Piovra parte la scena finale
	["res://scenes/e_livello1.tscn", "res://scenes/e_livello2.tscn", "res://scenes/e_livello3.tscn", "res://scenes/stage_boss_e.tscn"],
]
## La scena finale: segue lo stage che dichiara `porta_al_finale`, senza schermata intermedia. Il suo nodo
## radice emette `finito` quando i titoli sono scorsi o saltati, e si torna al titolo.
const FINALE := "res://scenes/finale.tscn"
const Menu := preload("res://scripts/menu.gd")
const SfondoTitolo := preload("res://scripts/sfondo_titolo.gd")
const Apertura := preload("res://scripts/apertura.gd")
const Mappa := preload("res://scripts/mappa.gd")
const QuadroCaduta := preload("res://scripts/quadro_caduta.gd")
const CAUSE := {"energia": "L'energia è finita.", "vuoto": "È precipitata nel vuoto.", "tempo": "Il tempo è scaduto."}
const Progressi := preload("res://scripts/progressi.gd")
const Salvataggio := preload("res://scripts/salvataggio.gd")
const Traguardi := preload("res://scripts/traguardi.gd")
@export var scena_livello := "res://scenes/livello1.tscn"
## Modalità «solo boss», accesa avviando il gioco con --boss: in sequenza restano i cinque stage dei mega boss
## e il finale. Non legge e non scrive la partita salvata. Con --boss=N (da 1 a 5) si parte dal boss N; nel menu si
## può comunque sceglierne un altro. Vedi docs/sviluppo/solo-boss.md.
static var solo_boss := false
const MUSICHE_BIOMI := ["salina", "montagna", "grotta", "deserto", "citta"]
const NOMI_BOSS := ["Paguro della Lente", "Gipeto delle Frane", "Talpa della Stella", "Vipera Cornuta", "Piovra di Ruggine"]
## Con --livello=b3 «Nuova partita» comincia da quel livello (bioma a-e, tappa 1-4), senza toccare la partita salvata; --da=530 parte
## dall'ultima lanterna prima di x 530, --arma dà anche l'arma del bioma. Per provare i livelli: docs/sviluppo/provare-un-livello.md.
static var da_provare := {}
## Con --modalita «difficile» e «inferno» si possono scegliere anche senza aver finito il gioco (per provarle).
static var modalita_aperte := false
## Con --riparti «Nuova partita» è una ripartenza con tutte le armi al massimo (anche insieme a --livello), per provarla.
static var da_ripartire := false
var _modalita_livello := ""  # quella con cui è stato costruito il livello caricato: i mostri ne prendono l'energia
var _stage := 0
var livello: Node
var finale: Node
var nives: Node:
	get:
		return livello.nives if livello else null
var salva_su_disco := true  # falso nelle prove automatiche, che non devono toccare la partita di chi gioca
var con_quadri := true  # la scena d'apertura e la mappa fra i biomi; spente nelle prove automatiche e coi soli boss
var menu: Menu
var _sfondo: SfondoTitolo
var _strato: CanvasLayer
var _velo: ColorRect
var _buio: ColorRect  # copre tutto fra una tappa e l'altra
var _fascia: ColorRect
var _titolo: Label
var _testo: Label
var _sotto: Label
var _quadro: QuadroCaduta
var _da_continuare := false  # la schermata «Nives è caduta» aspetta un tasto
var _t := 0.0
var quadro_aperto := false  # sullo schermo c'è l'apertura o la mappa: lo leggono i comandi da toccare
var _attesa := 0.0  # evita che il tasto che apre una schermata la chiuda subito
var _vittoria_pronta := false  # la schermata di fine livello è comparsa: solo allora Spazio fa proseguire


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var primo := boss_richiesto(OS.get_cmdline_args() + OS.get_cmdline_user_args())
	if primo > 0:
		solo_boss = true
		_stage = primo - 1
	da_provare = livello_richiesto(OS.get_cmdline_args() + OS.get_cmdline_user_args()) if not solo_boss else {}
	if not da_provare.is_empty():
		_stage = sequenza().find(da_provare["scena"])
	modalita_aperte = "--modalita" in OS.get_cmdline_args() + OS.get_cmdline_user_args()
	da_ripartire = "--riparti" in OS.get_cmdline_args() + OS.get_cmdline_user_args() and not solo_boss
	if sequenza().is_empty():
		scena_livello = "res://scenes/palestra.tscn"
	else:
		scena_livello = sequenza()[_stage]
	salva_su_disco = get_tree().get_script() == null and not solo_boss and da_provare.is_empty() and not da_ripartire
	con_quadri = salva_su_disco
	_crea_schermate()
	menu = Menu.new()
	menu.scrivi = _schermata
	menu.scelto.connect(_su_scelta)
	add_child(menu)
	Partita.da_salvare.connect(_salva)
	Partita.caduta.connect(_salva)  # la vita persa resta persa anche chiudendo il gioco qui
	Partita.vita_persa.connect(_salva)
	Partita.chiedi_continua.connect(_mostra_caduta)
	Partita.fine_partita.connect(_su_fine_partita)
	Partita.livello_superato.connect(_su_livello_superato)
	_carica_livello()
	_mostra_titolo()


## Il boss chiesto all'avvio: 1 con --boss, N con --boss=N (un numero fuori misura vale il più vicino, una scritta
## senza numero vale 1), 0 se il comando non c'è.
static func boss_richiesto(argomenti: PackedStringArray) -> int:
	for a in argomenti:
		if a == "--boss" or a.begins_with("--boss="):
			return clampi(a.trim_prefix("--boss").trim_prefix("=").to_int(), 1, ECOSISTEMI.size())
	return 0


## Il livello chiesto all'avvio (vedi da_provare), {} se non c'è o non si capisce.
static func livello_richiesto(argomenti: PackedStringArray) -> Dictionary:
	var r := {}
	for a in argomenti:
		if a.begins_with("--livello="):
			var v := a.trim_prefix("--livello=").to_lower()
			var bioma := "abcde".find(v.left(1)) if v.length() == 2 else -1
			var tappa := v.right(1).to_int() - 1
			if bioma < 0 or tappa < 0 or tappa >= ECOSISTEMI[bioma].size():
				push_warning("--livello vuole un bioma (a-e) e una tappa (1-4), per esempio --livello=b3")
				return {}
			r.merge({"scena": ECOSISTEMI[bioma][tappa], "bioma": bioma, "tappa": tappa, "da": -INF, "arma": false})
	if not r.is_empty():
		for a in argomenti:
			if a.begins_with("--da="):
				r["da"] = a.trim_prefix("--da=").to_float()
		r["arma"] = "--arma" in argomenti
	return r


## Bioma e tappa di una scena, per esempio «b-2» (la tappa 4 è lo stage del boss); "" se non è nella sequenza.
static func sigla(scena: String) -> String:
	for bioma in ECOSISTEMI.size():
		var tappa: int = ECOSISTEMI[bioma].find(scena)
		if tappa >= 0:
			return "%s-%d" % ["abcde"[bioma], tappa + 1]
	return ""


## Le armi e la posizione per il livello da provare.
func _prepara_prova() -> void:
	if not da_ripartire:
		Partita.equipaggia_per_livello(da_provare["bioma"], da_provare["tappa"], da_provare["arma"])
	var qui: Node2D = null
	for n in livello.get_children():
		if n.get_script() == Salvataggio and n.position.x <= da_provare["da"] * 29.0 and (qui == null or n.position.x > qui.position.x):
			qui = n
	if qui:
		nives.punto_ripartenza = qui.global_position + Vector2(0, -2)
		nives.riparti()
		livello.camera.global_position = nives.global_position
		livello.camera.reset_smoothing()


## Gli stage presenti, in ordine (con --boss, solo l'ultimo di ogni bioma).
static func sequenza() -> Array:
	var tutti := []
	for eco in ECOSISTEMI:
		for scena in (eco.slice(-1) if solo_boss else eco):
			if ResourceLoader.exists(scena):
				tutti.append(scena)
	return tutti


func _torna_al_primo() -> void:
	if not da_provare.is_empty():
		_stage = sequenza().find(da_provare["scena"])
	elif not solo_boss:  # coi soli boss il menu resta su quello che si stava affrontando
		_stage = 0
	if finale:
		finale.queue_free()
		finale = null
	if not sequenza().is_empty():
		scena_livello = sequenza()[_stage]
	_carica_livello()
	_mostra_titolo()


func _carica_livello(continua_partita := false) -> void:
	if livello:
		remove_child(livello)
		livello.queue_free()
		livello = null
	# passando allo stage successivo la partita continua (il livello non la azzera)
	Partita.stato = Partita.Stato.GIOCO if continua_partita else Partita.Stato.TITOLO
	Partita.ultimo_bioma = scena_livello in ECOSISTEMI[-1]
	_modalita_livello = Partita.modalita
	livello = load(scena_livello).instantiate()
	livello.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(livello)
	Schede.numera(livello)


func _crea_schermate() -> void:
	_strato = CanvasLayer.new()
	_strato.layer = 10
	add_child(_strato)
	_sfondo = SfondoTitolo.new()
	_sfondo.visible = false
	_strato.add_child(_sfondo)
	_velo = ColorRect.new()
	_velo.size = Vector2(640, 360)
	_velo.color = Color(0.1, 0.03, 0.08, 0.6)
	_strato.add_child(_velo)
	var sopra := CanvasLayer.new()
	sopra.layer = 20
	add_child(sopra)
	_buio = ColorRect.new()
	_buio.set_anchors_preset(Control.PRESET_FULL_RECT)
	_buio.color = Color(0.05, 0.015, 0.04, 0.0)
	_buio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buio.visible = false
	sopra.add_child(_buio)
	# fascia scura dietro i testi, sfumata in alto e in basso
	_fascia = ColorRect.new()
	_fascia.position = Vector2(0, 112)
	_fascia.size = Vector2(640, 248)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type canvas_item;\nvoid fragment(){ float d = abs(UV.y - 0.5) * 2.0; COLOR = vec4(0.07, 0.02, 0.06, 0.72 * (1.0 - smoothstep(0.7, 1.0, d))); }"
	_fascia.material = m
	_strato.add_child(_fascia)
	_quadro = QuadroCaduta.new()
	_quadro.visible = false
	_strato.add_child(_quadro)
	_titolo = _etichetta(40, Color(1.0, 0.82, 0.55))
	_titolo.offset_top = 62
	_testo = _etichetta(12, Color(1.0, 0.93, 0.82))
	_testo.offset_top = 136
	_sotto = _etichetta(10, Color(1.0, 0.75, 0.45))
	_sotto.offset_top = 290


func _etichetta(dim: int, colore: Color) -> Label:
	var l := Label.new()
	l.anchor_right = 1.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", dim)
	Caratteri.titolo(l, dim)
	l.add_theme_color_override("font_color", colore)
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.04, 0.1))
	l.add_theme_constant_override("outline_size", 6 if dim > 20 else 3)
	_strato.add_child(l)
	return l


func _schermata(titolo: String, testo: String, sotto: String, velo := 0.6) -> void:
	_strato.visible = true
	_quadro.visible = false
	_fascia.visible = true
	_titolo.offset_top = 62
	_testo.offset_top = 136
	_titolo.text = titolo
	_testo.text = Comandi.adatta(testo)
	_sotto.offset_top = Menu.SOTTO_A_DITA if Comandi.tocco and menu.aperto() else 290.0
	_sotto.text = Comandi.adatta(sotto)
	_velo.color.a = velo
	_attesa = 0.4
	# pagina del titolo: la scritta è disegnata e i testi stanno a sinistra, perché a destra c'è Nives
	var principale: bool = Partita.stato == Partita.Stato.TITOLO and menu.pagina == "titolo"
	if Partita.stato == Partita.Stato.TITOLO:
		_sfondo.mostra(principale)
	else:
		_sfondo.visible = false
	_titolo.visible = not principale
	for l in [_testo, _sotto]:
		l.offset_left = Menu.SPOSTA_TITOLO if principale else 0.0
		l.offset_right = l.offset_left
	if principale:
		_fascia.visible = false
		_velo.color.a = 0.0
		_testo.offset_top = 108


func _nascondi() -> void:
	menu.chiudi()
	_strato.visible = false


func _mostra_titolo() -> void:
	Partita.stato = Partita.Stato.TITOLO
	get_tree().paused = true
	livello.hud.visible = false
	# inquadratura del titolo: il cielo e il faro all'orizzonte; all'avvio la telecamera scende su Nives
	livello.camera.global_position = nives.global_position + Vector2(0, -260)
	livello.camera.reset_smoothing()
	Suoni.musica("titolo")
	menu.apri("titolo", {"salvata": _nome_salvata, "boss": NOMI_BOSS if solo_boss else [], "scelto": _stage,
		"modalita": _scelta_modalita(), "finite": _finite(), "riparti": "" if _eredita().is_empty() else _modalita_dopo()})


## Le armi con cui si è già finito il gioco, {} se non si può ricominciare tenendole.
func _eredita() -> Dictionary:
	return Traguardi.eredita() if salva_su_disco else {}


## A chi ricomincia con le armi tocca la modalità dopo la più dura che ha finito.
func _modalita_dopo() -> String:
	var tutte := Partita.MODALITA.keys()
	var n := -1
	for m in _finite():
		n = maxi(n, tutte.find(m))
	return tutte[mini(n + 1, tutte.size() - 1)]


## Le modalità in cui il gioco è già stato finito. Chi l'ha finito prima che esistessero si riconosce
## dall'Enciclopedia, dove la Piovra risulta sconfitta.
func _finite() -> Array:
	var m := Traguardi.finite() if salva_su_disco or solo_boss else []
	return ["normale"] if m.is_empty() and Schede.quanti("piovra") > 0 else m


func _scelta_modalita() -> bool:
	return modalita_aperte or not _finite().is_empty()


func _process(delta: float) -> void:
	_t += delta
	_attesa -= delta
	if _sfondo.visible:
		_sfondo.mostra(menu.pagina == "titolo")  # l'Enciclopedia si apre senza passare da _schermata
	_sotto.modulate.a = 1.0 if menu.aperto() else 0.6 + 0.4 * sin(_t * 4.0)
	if _attesa > 0.0:
		return
	match Partita.stato:
		Partita.Stato.GIOCO:
			var scelta := Partita.scelta_armi()
			if scelta != "":
				Partita.stato = Partita.Stato.PAUSA
				get_tree().paused = true
				Suoni.suona("pausa")
				menu.apri(scelta, {}, 0.8)  # attesa lunga: di solito qui si sta ancora saltando o sparando
			elif Input.is_action_just_pressed("pausa"):
				_apri_pausa()
		Partita.Stato.CADUTA:
			if _da_continuare and ["salto", "sparo", "conferma", "pausa"].any(func(a): return Input.is_action_just_pressed(a)):
				_continua_dalla_lanterna()
		Partita.Stato.VINTO:
			# nei 2,5 s prima della schermata il tasto non conta: altrimenti il livello dopo partirebbe
			# e la schermata, arrivando in ritardo, lo lascerebbe in pausa
			if _vittoria_pronta and Input.is_action_just_pressed("indietro"):
				_vittoria_pronta = false
				if _stage + 1 >= sequenza().size():
					_partita_completata()
				else:
					_torna_al_primo()  # lo stage seguente è già salvato
			elif _vittoria_pronta and (Input.is_action_just_pressed("salto") or Input.is_action_just_pressed("pausa")):
				_vittoria_pronta = false
				var seq := sequenza()
				if _stage + 1 < seq.size():
					_prosegui()
				else:
					_partita_completata()


func _apri_pausa() -> void:
	Partita.stato = Partita.Stato.PAUSA
	get_tree().paused = true
	Suoni.suona("pausa")
	menu.apri("pausa", {"testo": _testo_pausa, "solo_boss": solo_boss}, 0.15)


## I testi con dentro dei numeri il menu li chiede ogni volta che si apre: la lingua può essere cambiata nel frattempo.
func _testo_pausa() -> String:
	var modo: String = tr("   Modalità %s") % tr(Partita.MODALITA[Partita.modalita]["nome"]).to_lower() if Partita.dura() else ""
	return tr("Punteggio %07d%s\nFrammenti della lente %d/5   Segreti %d/%d") % [Partita.punteggio, modo,
		Partita.frammenti_lente, Partita.segreti_livello.size(), Partita.segreti_totali]


## Le voci dei menu che riguardano la partita (le altre le gestisce menu.gd).
func _su_scelta(voce: String) -> void:
	if voce.begins_with("modo_"):  # subito dopo arriva la voce che fa cominciare la partita
		Partita.modalita = voce.trim_prefix("modo_")
		return
	if voce.begins_with("boss_"):
		_stage = voce.trim_prefix("boss_").to_int()
		scena_livello = sequenza()[_stage]
		_carica_livello()
		_nuova_partita()
		return
	match voce:
		"nuova": _racconta()
		"ricomincia_con_armi": _ricomincia_con_le_armi()
		"continua": _continua_salvata()
		"riprendi": _riprendi()
		"armi_scelte":
			_riprendi()
			_salva()
		"lanterna":
			_riprendi()
			nives.riparti()
		"riprova":
			Partita.continua()
			_togli_pausa()
			nives.riparti()
			nives.set("_invulnerabile", 2.0)
		"titolo":
			_salva()
			_torna_al_primo()
		"esci":
			_salva()
			get_tree().quit()


## Prima di una partita nuova, la scena d'apertura.
func _racconta() -> void:
	if not con_quadri or solo_boss:
		_nuova_partita()
		return
	menu.chiudi()
	await _mostra_quadro(Apertura.new())
	_nuova_partita()


## Quando comincia un bioma nuovo, la mappa con il cammino fatto in quello appena finito.
func _prosegui() -> void:
	if con_quadri and not solo_boss and Mappa.cambia_bioma(_stage + 1):
		var m := Mappa.new()
		m.a = _stage + 1
		await _mostra_quadro(m)
	elif con_quadri:
		await _al_buio()
	_vai_allo_stage(_stage + 1)
	if con_quadri:
		_dal_buio()


## Fra una tappa e l'altra lo sfondo non cambia di colpo: la tappa finita si spegne e la nuova si accende.
func _al_buio() -> void:
	_buio.visible = true
	await create_tween().tween_property(_buio, "color:a", 1.0, 0.5).finished


func _dal_buio() -> void:
	_buio.visible = true
	_buio.color.a = 1.0
	var t := create_tween()
	t.tween_property(_buio, "color:a", 0.0, 1.0)
	t.tween_callback(_buio.hide)


## Mostra una scena a gioco fermo e aspetta che finisca; la toglie quando sotto c'è già quello che viene dopo.
func _mostra_quadro(q: CanvasLayer) -> void:
	# sotto non si vede niente: livello e titolo non si disegnano finché il quadro li copre
	var coperti: Array = [livello, _strato]
	coperti.append_array(livello.find_children("*", "CanvasLayer", true, false))
	coperti = coperti.filter(func(n): return n.visible)
	for n in coperti:
		n.visible = false
	add_child(q)
	quadro_aperto = true
	await Signal(q, "finita")
	quadro_aperto = false
	for n in coperti:
		if is_instance_valid(n):
			n.visible = true
	q.queue_free()


## Da capo, a un livello superiore, con le armi trovate. Il livello si ricostruisce perché i premi dipendono dalle armi.
func _ricomincia_con_le_armi() -> void:
	Partita.modalita = _modalita_dopo()
	_nuova_partita(_eredita())


func _nuova_partita(eredita := {}) -> void:
	if Partita.modalita != _modalita_livello and eredita.is_empty():  # con le armi di prima si ricarica qui sotto
		_carica_livello()
	Partita.nuova_partita()
	if solo_boss:
		Partita.equipaggia_per_bioma(_stage)
	if da_ripartire:
		eredita = {"armi_possedute": Partita.ARMI, "livelli_armi": {"rosa": 5, "fascio": 3, "dischi": 3, "valanga": 3, "eco": 3, "folgore": 3, "calamita": 3}}
	if not eredita.is_empty():
		Partita.riparti(eredita)
		_carica_livello(true)
	if not da_provare.is_empty():
		_prepara_prova()
	if livello.has_method("registra_in_partita"):
		livello.registra_in_partita()
	livello.hud.visible = true
	_togli_pausa()
	Suoni.musica(MUSICHE_BIOMI[_stage] if solo_boss else "salina")
	if livello.has_method("inizio"):
		livello.inizio()
	_salva()


## Riprende la partita salvata: lo stage si ricarica e Nives riparte dall'ultima lanterna.
func _continua_salvata() -> void:
	var dati := _leggi_salvata()
	if dati.is_empty():
		_nuova_partita()
		return
	Partita.ripristina(dati["partita"])
	_stage = sequenza().find(dati["scena"])
	scena_livello = dati["scena"]
	_carica_livello(true)
	for n in livello.get_children():  # premi e casse già presi non tornano
		if n.is_in_group("premio") or n.is_in_group("cassa"):
			var tipo: String = n.tipo if n.is_in_group("premio") else "cassa"
			if Partita.presi_livello.has(Partita.chiave_preso(tipo, n.position)):
				n.queue_free()
		elif n.is_in_group("segreto") and Partita.segreti_livello.has(n.id):
			n.aperto = true
			n.set("_t_aperto", 10.0)
	if dati["punto"] != null:
		nives.punto_ripartenza = dati["punto"]
		nives.riparti()
		nives.set("_invulnerabile", 2.0)
		livello.camera.global_position = nives.global_position
		livello.camera.reset_smoothing()
	_avvia_stage()


## Salva su disco lo stage in corso e l'ultima lanterna. A partita finita salva ciò che si avrebbe
## scegliendo di continuare: vite piene e punteggio azzerato.
func _salva() -> void:
	if not salva_su_disco or livello == null or not Partita.stato in [Partita.Stato.GIOCO, Partita.Stato.PAUSA, Partita.Stato.FINE, Partita.Stato.CADUTA]:
		return
	var p := Partita.istantanea()
	if Partita.vite <= 0:
		p.merge(Partita.valori_continua(), true)
	Progressi.scrivi({"scena": scena_livello, "nome": _nome_livello(), "punto": nives.punto_ripartenza, "partita": p})


## Stage superato: da qui in poi si riprende dall'inizio del successivo, anche chiudendo subito il gioco.
func _salva_stage_seguente() -> void:
	if not salva_su_disco or _stage + 1 >= sequenza().size():
		return
	var p := Partita.istantanea()
	p["tempo"] = Partita.tempo_limite()
	Progressi.scrivi({"scena": sequenza()[_stage + 1], "nome": "dopo %s" % _nome_livello(), "partita": p})


func _leggi_salvata() -> Dictionary:
	var dati := Progressi.leggi() if salva_su_disco else {}
	return dati if not dati.is_empty() and dati["scena"] in sequenza() else {}


func _nome_salvata() -> String:
	var dati := _leggi_salvata()
	if dati.is_empty():
		return ""
	var m: String = str(dati["partita"].get("modalita", "normale"))
	var nome: String = dati["nome"]  # nel file è sempre in italiano, come nel codice
	nome = tr("dopo %s") % tr(nome.trim_prefix("dopo ")) if nome.begins_with("dopo ") else tr(nome)
	return nome + ("" if m == "normale" or not Partita.MODALITA.has(m) else " (%s)" % tr(Partita.MODALITA[m]["nome"]).to_lower())


func _nome_livello() -> String:
	return livello.nome_livello if livello.get("nome_livello") else tr("Livello %d") % (_stage + 1)


## Dopo l'ultimo stage (o la scena finale) non c'è più niente da continuare: si torna al titolo.
func _partita_completata() -> void:
	_segna_finito()
	if salva_su_disco:
		Progressi.cancella()
	_stage = 0
	_torna_al_primo()
	if _scelta_modalita() and not solo_boss:
		menu.scegli_modalita("nuova")


func _segna_finito() -> void:
	if salva_su_disco:
		Traguardi.segna(Partita.modalita)
		Traguardi.lascia(Partita.eredita())


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_WM_CLOSE_REQUEST:
		_salva()
	elif cosa == NOTIFICATION_APPLICATION_PAUSED and livello:
		# sul telefono si è passati a un'altra app: il sistema può chiudere il gioco senza avvisare
		_salva()
		if Partita.in_gioco() and not get_tree().paused:
			_apri_pausa()


func _vai_allo_stage(i: int) -> void:
	_stage = i
	scena_livello = sequenza()[i]
	_carica_livello(true)
	Partita.prossimo_stage()
	if solo_boss:
		Partita.equipaggia_per_bioma(i)
	_avvia_stage()
	_salva()


func _avvia_stage() -> void:
	livello.hud.visible = true
	_togli_pausa()
	if livello.has_method("inizio"):
		livello.inizio()
	if livello.get("nome_livello"):
		livello.hud.avviso(livello.nome_livello, 3.0)


func _riprendi() -> void:
	Partita.stato = Partita.Stato.GIOCO
	_togli_pausa()


## Il gioco riparte due passi dopo: così il tasto che ha scelto la voce non fa anche saltare Nives.
func _togli_pausa() -> void:
	_nascondi()
	_attesa = 0.15
	var di_questo := livello
	await get_tree().physics_frame
	await get_tree().physics_frame
	if livello == di_questo and Partita.stato == Partita.Stato.GIOCO:
		get_tree().paused = false


## Nives si è accasciata: stacco, le vite che restano, e si riparte solo quando chi gioca lo decide.
func _mostra_caduta() -> void:
	menu.chiudi()
	_schermata("NIVES È CADUTA", tr(CAUSE[Partita.causa]) + (tr("  Resta una vita.") if Partita.vite == 1 else tr("  Restano %d vite.") % Partita.vite),
		"Spazio: continua dalla precedente lanterna", 0.2)
	_quadro.mostra(Partita.livello_corrente)
	_titolo.offset_top = 26
	_testo.offset_top = 78
	_fascia.visible = false
	_da_continuare = true
	_sotto.offset_top = 334
	create_tween().tween_property(_velo, "color:a", 1.0, 0.3)


func _continua_dalla_lanterna() -> void:
	_da_continuare = false
	Suoni.suona("lanterna", -6.0)
	Partita.rialzati()
	await get_tree().process_frame  # Nives torna alla lanterna a fine fotogramma
	livello.camera.global_position = nives.global_position + Vector2(0, -46)
	livello.camera.reset_smoothing()
	_togli_pausa()


func _su_fine_partita() -> void:
	get_tree().paused = true
	Suoni.musica("")
	Suoni.suona("fine_partita")
	_salva()
	menu.apri("fine", {"testo": func(): return tr("Punteggio %07d") % Partita.punteggio})


## Dallo stage della Piovra alla scena finale: il gioco non è in pausa e lo stato resta VINTO, quindi tempo e
## danni sono fermi.
func _vai_al_finale() -> void:
	_segna_finito()  # vale anche chiudendo il gioco durante i titoli
	remove_child(livello)
	livello.queue_free()
	livello = null
	Suoni.musica("")
	finale = load(FINALE).instantiate()
	finale.process_mode = Node.PROCESS_MODE_PAUSABLE
	finale.connect("finito", _partita_completata, CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	add_child(finale)


func _su_livello_superato() -> void:
	_vittoria_pronta = false
	if livello.get("porta_al_finale") and ResourceLoader.exists(FINALE):
		_vai_al_finale.call_deferred()
		return
	# finito un bioma si ricompone l'arsenale: la schermata compare all'inizio dello stage seguente (anche
	# riprendendo più tardi la partita salvata)
	if not solo_boss and ECOSISTEMI.any(func(eco): return eco[-1] == scena_livello):
		Partita.arsenale_da_rifare = Partita.armi_fra_cui_scegliere().size() > Partita.ARMI_MAX
	_salva_stage_seguente()
	var vinto := livello
	await get_tree().create_timer(2.5).timeout
	if livello != vinto or Partita.stato != Partita.Stato.VINTO:
		return
	_vittoria_pronta = true
	get_tree().paused = true
	Suoni.musica("vittoria")
	var bonus_tempo := Partita.bonus_tempo()
	var ultimo := _stage + 1 >= sequenza().size()
	var nome: String = livello.get("nome_livello") if livello.get("nome_livello") else "Livello"
	_schermata("IL FARO È ACCESO" if livello.has_method("faro_acceso") else "LIVELLO SUPERATO",
		tr("%s superata\n\nPunteggio %07d\n(bonus tempo %d)\nFrammenti della lente %d/5%s") % [
			tr(nome), Partita.punteggio, bonus_tempo, Partita.frammenti_lente,
			(tr("\nSegreti trovati %d/%d") % [Partita.segreti_livello.size(), Partita.segreti_totali]) if Partita.segreti_totali > 0 else ""],
		"Premi Spazio per tornare al titolo" if ultimo else "Spazio: prosegui   ·   Esc: menu iniziale", 0.65)
