extends SceneTree
## Prove dei comandi da toccare: dita finte sullo schermo di un telefono 2400x1080.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_tocco.gd

const U := 29.0
var falliti := 0
var ComandiSchermo: GDScript  # si carica quando gli autoload ci sono già
var T: Node
var c: Control
var Partita: Node:
	get: return root.get_node("/root/Partita")
var nives: Node:
	get: return T.gioco.nives


func _initialize() -> void:
	await process_frame
	ComandiSchermo = load("res://scripts/tocco/comandi_schermo.gd")
	_testi()
	_direzioni()
	root.size = Vector2i(2400, 1080)
	T = load("res://scenes/telefono.tscn").instantiate()
	root.add_child(T)
	await _attendi(5)
	c = T.comandi
	_verifica("riquadro a pixel interi, comandi larghi quanto lo schermo", T.k == 3 and c.size == Vector2(800, 360), [T.k, c.size])
	await _menu()
	await _muovi()
	await _mira()
	await _sfera_e_mine()
	await _salto_e_fuoco()
	await _armi_e_pausa()
	await _schermate()
	await _pavimento()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


## Nessuna istruzione deve nominare un tasto che sul telefono non c'è.
func _testi() -> void:
	var comandi := root.get_node("/root/Comandi")
	comandi.tocco = true
	var chiamata := RegEx.create_from_string("(?:_cartello|avviso|suggerisci|_schermata)\\(.*")
	var scritta := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var tasto := RegEx.create_from_string("(?<![\\w'])(Spazio|Esc|Shift|[JKLQ])(?![\\wì'\\\\])|premuto I\\b|\\b[Pp]remi\\b")
	var restano := []
	var viste := 0
	var cartelle := ["res://scripts"]
	while not cartelle.is_empty():
		var d: String = cartelle.pop_back()
		for sotto in DirAccess.get_directories_at(d):
			cartelle.append(d + "/" + sotto)
		for f in DirAccess.get_files_at(d):
			if not f.ends_with(".gd") or f == "palestra.gd":
				continue
			for riga in chiamata.search_all(FileAccess.get_file_as_string(d + "/" + f)):
				for s in scritta.search_all(riga.get_string()):
					viste += 1
					if tasto.search(comandi.adatta(s.get_string(1))):
						restano.append(f + ": " + comandi.adatta(s.get_string(1)))
	_verifica("le istruzioni non nominano tasti (%d lette)" % viste, viste > 50 and restano.is_empty(), restano)
	_verifica("anche quelle dell'ombra guida", comandi.adatta_tasti("D, poi J") == "Leva a destra, poi Fuoco" and comandi.adatta_tasti("K + D") == "Sfera + Leva a destra", comandi.adatta_tasti("K + D"))


func _direzioni() -> void:
	var l := func(gradi: float, m := 1.0) -> Vector2: return ComandiSchermo.direzione_leva(Vector2.from_angle(deg_to_rad(-gradi)) * m)
	_verifica("leva: dritta, un po' storta, in diagonale, in alto", l.call(0) == Vector2(1, 0) and l.call(25) == Vector2(1, 0) and l.call(-38) == Vector2(1, 0) and l.call(45) == Vector2(1, 1) and l.call(90) == Vector2(0, 1), l.call(25))
	_verifica("leva: giù, giù a sinistra, zona morta", l.call(-90) == Vector2(0, -1) and l.call(-130) == Vector2(-1, -1) and l.call(0, 0.2) == Vector2.ZERO, l.call(-130))
	_verifica("mira: il dito fermo non mira, trascinato sì", ComandiSchermo.direzione_mira(Vector2(0.2, 0)) == Vector2.ZERO and ComandiSchermo.direzione_mira(Vector2(-0.7, -0.7)).is_equal_approx(Vector2(-1, 1).normalized()), "")


func _menu() -> void:
	_verifica("nel menu niente pulsanti", c.modo == "menu", c.modo)
	var voci: Array = T.gioco.menu.voci.map(func(v): return v[0])
	await _attendi(30)
	await _tocca_voce(voci.find("opzioni"))
	_verifica("un tocco apre le Opzioni", T.gioco.menu.pagina == "opzioni", T.gioco.menu.pagina)
	_verifica("sul telefono: pulsanti sì, finestra e tastiera no", T.gioco.menu.voci.map(func(v): return v[0]) == ["musica", "effetti", "pulsanti", "lingua", "indietro"], T.gioco.menu.voci)
	c.indietro()
	await _attendi(10)
	_verifica("il tasto Indietro torna al titolo", T.gioco.menu.pagina == "titolo", T.gioco.menu.pagina)
	await _tocca_voce(voci.find("nuova"))
	await _attendi(10)
	_verifica("Nuova partita: compaiono i comandi", Partita.in_gioco() and c.modo == "gioco", c.modo)


func _muovi() -> void:
	await _attendi(30)
	var x: float = nives.global_position.x
	await _giu(0, Vector2(80, 280))
	await _verso(0, Vector2(110, 285))
	await _attendi(30)
	_verifica("la leva a destra fa correre", nives.global_position.x > x + 2.0 * U and nives.velocity.x > 7.0 * U, nives.velocity.x / U)
	await _verso(0, Vector2(60, 280))
	await _attendi(20)
	_verifica("la leva segue il dito: tornando indietro si gira", nives.velocity.x < -7.0 * U, nives.velocity.x / U)
	await _verso(0, Vector2(62, 330))
	await _attendi(20)
	_verifica("leva in giù: accovacciata", nives.accovacciata, nives.accovacciata)
	await _su(0)
	await _attendi(20)
	_verifica("lasciata la leva si rialza e sta ferma", not nives.accovacciata and absf(nives.velocity.x) < 1.0, nives.velocity.x)


func _mira() -> void:
	var f: Vector2 = c._centri["fuoco"]
	nives.verso = 1
	await _giu(1, f)
	await _attendi(6)
	_verifica("fuoco senza trascinare: spara in avanti", nives.mira == Vector2(1, 0) and _colpi() > 0, [nives.mira, _colpi()])
	await _verso(1, f + Vector2(0, 28))
	await _attendi(3)
	_verifica("da ferma mira anche in basso", nives.mira.is_equal_approx(Vector2(0, -1)), nives.mira)
	await _verso(1, f + Vector2(-22, -22))
	await _giu(0, Vector2(80, 280))
	await _verso(0, Vector2(110, 280))
	await _attendi(15)
	_verifica("corre a destra e spara in alto a sinistra", nives.velocity.x > 5.0 * U and nives.mira.is_equal_approx(Vector2(-1, 1).normalized()) and nives.verso == -1, [nives.velocity.x / U, nives.mira])
	await _su(0)
	await _su(1)
	await _attendi(30)
	_verifica("lasciato il fuoco non spara più", not Input.is_action_pressed("sparo") and root.get_node("/root/Comandi").mira_tocco == Vector2.ZERO, "")


func _sfera_e_mine() -> void:
	var r: Vector2 = c._centri["rotola"]
	await _giu(1, r); await _attendi(5); await _su(1); await _attendi(10)
	_verifica("un tocco breve la lascia a sfera", nives.raccolta, nives.raccolta)
	await _giu(1, c._centri["fuoco"]); await _attendi(4); await _su(1); await _attendi(4)
	_verifica("a sfera il fuoco lascia una mina", nives._mine.size() == 1, nives._mine.size())
	await _giu(1, r); await _attendi(5); await _su(1); await _attendi(10)
	_verifica("un altro tocco la fa rialzare", not nives.raccolta, nives.raccolta)
	await _giu(1, r); await _attendi(40)
	var durante: bool = nives.raccolta
	await _su(1); await _attendi(10)
	_verifica("tenendo premuto dura quanto il dito", durante and not nives.raccolta, durante)
	await _attendi(150)


func _salto_e_fuoco() -> void:
	var f: Vector2 = c._centri["fuoco"]
	var s: Vector2 = c._centri["salto"]
	await _giu(1, s)
	await _attendi(4)
	_verifica("il salto stacca da terra", nives.velocity.y < 0.0 and not Input.is_action_pressed("sparo"), nives.velocity.y)
	await _su(1); await _attendi(60)
	await _giu(1, f); await _verso(1, f + Vector2(28, 0)); await _attendi(10)
	await _su(1); await _attendi(4)
	await _giu(1, s); await _attendi(4)
	_verifica("dal fuoco al salto col pollice: salta e continua a sparare", nives.velocity.y < 0.0 and Input.is_action_pressed("sparo"), Input.is_action_pressed("sparo"))
	await _su(1); await _attendi(60)
	_verifica("poi smette", not Input.is_action_pressed("sparo"), "")


func _armi_e_pausa() -> void:
	var armi: Array = Partita.armi_portate()
	var i := armi.find("dischi")
	await _giu(2, c._casella(i, armi.size()).get_center()); await _su(2)
	_verifica("toccando un'arma la si impugna", Partita.arma == "dischi", Partita.arma)
	_verifica("senza la Torcia il suo pulsante non c'è", c._che_cosa_c_e(c._centri["torcia"]) != "torcia" and not "fascio" in c._armi(), c._armi())
	Partita.armi_possedute.append("fascio")
	await _giu(2, c._centri["torcia"]); await _attendi(4)
	_verifica("il pulsante della Torcia la accende, coi Dischi in mano", nives._fascio.visible and Partita.arma == "dischi", Partita.arma)
	await _su(2); await _attendi(3)
	_verifica("e lasciandolo si spegne", not nives._fascio.visible, "")
	armi = c._armi()
	await _giu(2, c._casella(armi.find("fascio"), armi.size()).get_center()); await _su(2)
	await _giu(1, c._centri["fuoco"]); await _attendi(4)
	_verifica("scelta fra le caselle, la accende il fuoco", Partita.arma == "fascio" and nives._fascio.visible, Partita.arma)
	await _su(1)
	Partita.prendi_arma("dischi")
	var lampi: int = Partita.lampi
	await _giu(2, c._centri["lampo"]); await _attendi(3); await _su(2)
	_verifica("il Lampo usa una carica", Partita.lampi == lampi - 1, Partita.lampi)
	await _giu(0, Vector2(80, 280)); await _verso(0, Vector2(110, 280))
	await _giu(2, c._centri["pausa"]); await _attendi(4)
	_verifica("pausa: si apre il menu e la leva si lascia", Partita.stato == Partita.Stato.PAUSA and c.modo == "menu" and not Input.is_action_pressed("destra"), c.modo)
	await _su(2); await _su(0); await _attendi(20)
	c.indietro(); await _attendi(15)
	_verifica("il tasto Indietro riprende la partita", Partita.in_gioco() and not paused, Partita.stato)
	T.gioco.notification(Node.NOTIFICATION_APPLICATION_PAUSED); await _attendi(20)
	_verifica("passando a un'altra app il gioco va in pausa", Partita.stato == Partita.Stato.PAUSA and paused, Partita.stato)
	c.indietro(); await _attendi(15)


func _schermate() -> void:
	Partita.danno(999)
	await _attendi(150)
	_verifica("caduta: niente pulsanti, si aspetta un tocco", c.modo == "quadro" and Partita.stato == Partita.Stato.CADUTA, c.modo)
	await _giu(0, Vector2(400, 200)); await _attendi(3); await _su(0); await _attendi(10)
	_verifica("un tocco qualsiasi fa ripartire dalla lanterna", Partita.in_gioco() and not paused, Partita.stato)
	# apertura, a tutta risoluzione
	T.gioco.con_quadri = true
	T.gioco._apri_pausa()
	T.gioco._racconta()
	await _attendi(60)
	var q: Node = T.gioco.get_children().filter(func(n): return n.has_method("salta"))[0]
	_verifica("apertura: disegnata a tutta risoluzione, con il pulsante Salta", T._vista.size == Vector2i(1920, 1080) and c._uscita() == "Salta", [T._vista.size, c._uscita()])
	var prima: int = q.indice
	await _giu(0, Vector2(400, 200)); await _attendi(2); await _su(0)
	_verifica("un tocco passa al quadro dopo", q.indice == prima + 1, q.indice)
	await _attendi(20)
	await _giu(0, c._centri["pausa"]); await _su(0); await _attendi(80)
	_verifica("Salta: comincia la partita e il riquadro torna a 640x360", Partita.in_gioco() and T._vista.size == Vector2i(640, 360), T._vista.size)
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_A
	e.pressed = true
	Input.parse_input_event(e)
	await _attendi(2)
	_verifica("usando un joypad i pulsanti spariscono", c.col_joypad, c.col_joypad)


## Nell'arena della Sentinella il pavimento sta sopra le caselle delle armi, e ci resta anche saltando.
func _pavimento() -> void:
	var l: Node = T.gioco.livello
	nives.global_position = Vector2((l.ARENA_X0 + 3.5) * U, -(l.ARENA_Y + 0.2) * U)
	l.camera.global_position = nives.global_position
	for i in 12:
		await _attendi(10)
		Partita.energia = 50.0
	var casella: float = c._casella(0, 2).position.y
	var piedi := func() -> float: return l.get_viewport().get_canvas_transform().origin.y - l.ARENA_Y * U
	_verifica("arena: il pavimento sta sopra i pulsanti delle armi", l.combattimento and piedi.call() <= casella - 8.0, [piedi.call(), casella])
	var prima: float = piedi.call()
	Input.action_press("salto")
	await _attendi(12)
	_verifica("saltando l'inquadratura dell'arena non si muove", absf(piedi.call() - prima) < 9.0, piedi.call() - prima)
	Input.action_release("salto")


# --- Dita finte -------------------------------------------------------------------------------

func _tocco(i: int, p: Vector2, premuto: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p * T.k
	e.pressed = premuto
	Input.parse_input_event(e)
	await _attendi(2)


func _giu(i: int, p: Vector2) -> void:
	await _tocco(i, p, true)


func _su(i: int) -> void:
	await _tocco(i, Vector2.ZERO, false)


func _verso(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p * T.k
	Input.parse_input_event(e)
	await _attendi(2)


## Tocca una voce del menu: il tocco diventa un clic, come sul telefono.
func _tocca_voce(i: int) -> void:
	var l: Label = T.gioco.menu._righe[i]
	var p: Vector2 = l.position + l.size * 0.5 + T._riquadro.position / T.k
	await _tocco(0, p, true)
	await _tocco(0, p, false)
	await _attendi(10)


func _colpi() -> int:
	return T.gioco.livello.get_children().filter(func(n): return n.get_script() == load("res://scripts/proiettile.gd")).size()


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s %s%s" % ["OK    " if ok else "ERRORE", nome, "" if ok else "  -> %s" % str(valore)])
	if not ok:
		falliti += 1
