extends "res://tests/prova_c_livello2.gd"
## Prove del livello 2 della città riemersa («Le Condotte»): ogni passaggio obbligato si supera coi comandi
## giusti, getti, tubi, valvole e creature funzionano, i 10 segreti si raggiungono.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_e_livello2.gd
## Con PARTE=1, 2 o 3 si prova una zona sola, con 4 le lanterne segrete (le parti sono indipendenti e si possono lanciare insieme).
## Gli strumenti (muovere Nives, attendere, verificare) sono quelli della prova del livello 2 della grotta.


func _initialize() -> void:
	seed(4)
	liv = load("res://scenes/e_livello2.tscn").instantiate()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	_spegni_creature()
	var parte := OS.get_environment("PARTE")
	_verifica("il livello ha 10 segreti", Partita.segreti_totali == 10, Partita.segreti_totali)
	if parte in ["", "1"]:
		await _zona1()
	if parte in ["", "2"]:
		await _zona2()
	if parte in ["", "3"]:
		await _zona3()
	if parte in ["", "4"]:
		await _lanterne()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _zona1() -> void:
	# il vapore bianco solleva chi sta in piedi e non la sfera
	await _metti(Vector2(13.4, 0.1))
	await _attendi(90)
	_verifica("il vapore bianco solleva Nives e la tiene sospesa", P().y > 5.0 and P().y < 7.0, P())
	Input.action_press("destra")
	await _attendi(45)
	_rilascia()
	_verifica("dalla cima si scende sul gradino", P().x > 16.0 and absf(P().y - 5.4) < 0.1, P())
	await _metti(Vector2(10.0, 0.1))
	Input.action_press("rotola")
	await _attendi(4)
	Input.action_press("destra")
	var alta := 0.0
	var oltre := 0.0
	for i in 70:
		await physics_frame
		alta = maxf(alta, P().y)
		oltre = maxf(oltre, P().x)
	_rilascia()
	_verifica("la sfera attraversa il vapore restando a terra", alta < 0.5 and oltre > 14.5, [alta, oltre])

	# l'anguilla: sbuca, accende la coda, la scintilla corre a terra
	var a := _creatura_vicina("anguilla", 32)
	a.process_mode = Node.PROCESS_MODE_INHERIT
	await _metti(Vector2(25, 5.5))
	var c0: int = nives.colpi_subiti
	await _fino_a_stato(a, "carica")
	_verifica("l'anguilla sbuca, striscia e accende la coda", a.stato == "carica" and nives.colpi_subiti == c0, [a.stato, a.position.x / U])
	await _fino_a_stato(a, "scarica")
	await _attendi(80)
	_verifica("la scintilla colpisce chi resta fermo", nives.colpi_subiti > c0, nives.colpi_subiti - c0)
	a.colpisci(9)
	await _attendi(3)
	_verifica("fuori dal tubo si abbatte", not a.attivo, a.vita)

	# sotto la volta rovente: in piedi si brucia, a sfera no
	await _metti(Vector2(40.5, 5.5))
	c0 = nives.colpi_subiti
	await _attendi(60)
	_verifica("in piedi il vapore spinge contro la volta che brucia", nives.colpi_subiti > c0, nives.colpi_subiti - c0)
	await _metti(Vector2(37.0, 5.5))
	c0 = nives.colpi_subiti
	await _rotola("destra", 48)
	_verifica("a sfera si passa senza bruciarsi", nives.colpi_subiti == c0 and P().x > 46.5, [P(), nives.colpi_subiti - c0])

	# i due tubi
	var vite: int = Partita.vite
	await _entra_nel_tubo(Vector2(52.2, 5.5))
	_verifica("il tubo di sinistra spara oltre il vuoto", P().x > 70.0 and absf(P().y - 5.4) < 0.3 and Partita.vite == vite, P())
	await _entra_nel_tubo(Vector2(55.8, 5.5))
	_verifica("quello di destra porta alla camera sotto", P().y < 1.0 and P().x < 52.5, P())
	await _vai_a(44.2)
	await _attendi(10)
	_verifica("nella camera c'è il segreto", _segreto("tubo_di_destra").aperto, P())
	await _vai_a(40.2)
	await _entra_nel_tubo(Vector2(38.4, -0.1), false)
	_verifica("e un tubo riporta su", absf(P().y - 5.4) < 0.3 and P().x > 34.0, P())

	# la patella
	var p := _creatura_vicina("patella", 82)
	p.colpisci(3)
	_verifica("chiusa la patella para", p.vita == p.vita_max, p.vita)
	p.process_mode = Node.PROCESS_MODE_INHERIT
	await _metti(Vector2(78, 5.5))
	c0 = nives.colpi_subiti
	await _fino_a_stato(p, "mira")
	await _fino_a_stato(p, "aperta")
	await _attendi(50)
	_verifica("poi si apre e colpisce chi resta fermo", nives.colpi_subiti > c0, nives.colpi_subiti - c0)
	await _fino_a_stato(p, "aperta")
	p.colpisci(9)
	_verifica("aperta si abbatte", not p.attivo, p.vita)

	# segreto: la cisterna sopra il getto
	await _metti(Vector2(88.6, 5.5))
	await _oltre(93.5)
	_verifica("si sale sul pianoro della cisterna", absf(P().y - 8.0) < 0.1, P())
	await _in_cima_al_getto(96.4, 8.1, 15.7)
	Input.action_press("destra")
	Input.action_press("su")
	await _salta(6)
	await _attendi(40)
	_rilascia()
	_verifica("dalla cima del getto, saltando, si entra nella cisterna", P().x > 98.0 and absf(P().y - 16.6) < 0.1, P())
	await _vai_a(103.2)
	await _attendi(10)
	_verifica("lì c'è il segreto", _segreto("cisterna_alta").aperto, P())


func _zona2() -> void:
	Partita.arma = "rosa"  # i segreti già trovati possono aver messo in mano un'altra arma
	var vite: int = Partita.vite
	await _metti(Vector2(109, 8.1))
	await _oltre(114.0)
	_verifica("si salta sulla condotta", absf(P().y - 9.4) < 0.1 and nives.is_on_floor(), P())
	await _vai_a(120.6)
	await _oltre(125.4)
	_verifica("poi sul pilone", P().y > 7.3 and P().x > 124.4 and Partita.vite == vite, P())
	await _in_cima_al_getto(126.1, 7.5, 12.6)
	await _oltre(130.6)
	_verifica("e dal vapore alla passerella", absf(P().y - 13.2) < 0.1, P())
	# il tubo intero, poi col vetro rotto
	await _entra_nel_tubo(Vector2(134.6, 13.3))
	_verifica("il tubo porta alla terra ferma", P().x > 150.0 and absf(P().y - 6.0) < 0.3 and Partita.vite == vite, P())
	await _metti(Vector2(131.5, 13.3))
	nives.verso = 1
	Input.action_press("sparo")
	await _attendi(60)
	_rilascia()
	_verifica("dalla passerella si rompe il vetro", get_nodes_in_group("finestra")[0].rotta, "")
	await _entra_nel_tubo(Vector2(134.6, 13.3))
	_verifica("dal vetro rotto si finisce in alto", absf(P().y - 19.4) < 0.1, P())
	await _vai_a(143.0)
	await _attendi(10)
	_verifica("lì c'è il segreto", _segreto("vetro_di_ispezione").aperto, P())
	await _vai_a(140.4)
	await _oltre(135.6)
	_verifica("e si torna sulla passerella", absf(P().y - 13.2) < 0.1 and Partita.vite == vite, P())

	# la valvola nei due sensi
	var v := _vicino("valvola", Vector2(159.4, 6))
	var g := _vicino("paratoia", Vector2(166, 6))
	await _metti(Vector2(162.0, 6.1))
	Input.action_press("destra")
	await _attendi(60)
	_verifica("la saracinesca chiude il passaggio", P().x < 166.0, P())
	# si apre con qualunque arma: chi ha appena completato la Calamita se la trova in mano
	for a in Partita.ARMI:
		if a == "rosa":
			continue
		v.giro = 0
		v.aperta = 0
		g.chiudi()
		Partita.arma = a
		Partita.lanterna = Partita.lanterna_max
		await _metti(Vector2(157.0, 6.1))
		await _spara_verso(1, 300)
		_verifica("la valvola si apre con l'arma %s" % a, g.aperta and v.aperta == 1, v.giro)
	Partita.arma = "rosa"
	v.giro = 0
	v.aperta = 0
	g.chiudi()
	await _metti(Vector2(157.0, 6.1))
	await _spara_verso(1, 60)
	_verifica("da sinistra la valvola alza la saracinesca", g.aperta and v.aperta == 1, [g.aperta, v.giro])
	await _metti(Vector2(162.0, 6.1))
	await _spara_verso(-1, 100)
	_verifica("da destra apre il tubo del tetto", v.aperta == -1 and g.aperta, [v.aperta, g.aperta])
	await _entra_nel_tubo(Vector2(155.4, 6.1))
	_verifica("che porta sul tetto", absf(P().y - 16.0) < 0.3 and P().x > 162.9, P())
	await _vai_a(167.2)
	await _attendi(10)
	_verifica("lì c'è il segreto", _segreto("valvola_rovescia").aperto, P())
	await _metti(Vector2(162.0, 6.1))
	Input.action_press("destra")
	await _attendi(80)
	_rilascia()
	_verifica("sotto la saracinesca alzata si passa", P().x > 169.0, P())

	# di tubo in tubo
	vite = Partita.vite
	await _entra_nel_tubo(Vector2(175.4, 6.1))
	_verifica("il tubo verticale spara sulla passerella", absf(P().y - 11.0) < 0.1 and Partita.vite == vite, P())
	await _metti(Vector2(182.8, 11.1))
	await _guida(187.2)
	_verifica("lasciandosi cadere a sinistra si trova un ripiano sotto la grata", absf(P().y - 2.0) < 0.1 and Partita.vite == vite, P())
	await _vai_a(187.6)
	await _attendi(10)
	_verifica("col segreto", _segreto("sotto_la_grata").aperto, P())
	await _in_cima_al_getto(189.6, 2.1, 11.2)
	await _guida(187.6)
	_verifica("e il vapore riporta sulla passerella", absf(P().y - 11.0) < 0.1, P())
	await _vai_a(190.8)
	await _oltre(195.0)
	_verifica("si salta sul secondo pilone", P().x > 194.0 and P().y > 7.9 and Partita.vite == vite, P())
	await _in_cima_al_getto(195.7, 8.1, 14.3)
	await _oltre(200.8)
	_verifica("e dal vapore all'ultima passerella", absf(P().y - 14.6) < 0.1, P())
	await _entra_nel_tubo(Vector2(204, 14.7))
	_verifica("da cui si arriva alla sala delle pompe", P().x > 211.0 and absf(P().y - 7.0) < 0.3 and Partita.vite == vite, P())


func _zona3() -> void:
	Partita.arma = "rosa"
	# il vapore che brucia
	var c0: int = nives.colpi_subiti
	await _metti(Vector2(219.4, 7.1))
	Input.action_press("rotola")
	await _attendi(200)
	_rilascia()
	_verifica("il vapore arancio brucia anche la sfera", nives.colpi_subiti > c0, nives.colpi_subiti - c0)
	var getti := [_vicino("getto", Vector2(219.4, 7)), _vicino("getto", Vector2(223.8, 7))]
	c0 = nives.colpi_subiti
	for i in 2:
		await _metti(Vector2([217.2, 221.6][i], 7.1))
		await _dopo_il_soffio(getti[i])
		await _vai_a([221.6, 226.0][i])
	_verifica("fra un soffio e l'altro si passa", nives.colpi_subiti == c0 and P().x > 225.0, nives.colpi_subiti - c0)
	# la fontana
	await _metti(Vector2(226.4, 7.1))
	await _rotola("destra", 24)
	await _attendi(30)
	_verifica("nella bocca della fontana si passa a sfera", P().x > 400.0, P())
	await _vai_a(427.4)
	await _attendi(10)
	_verifica("di là c'è il segreto", _segreto("fontana_asciutta").aperto, P())
	await _metti(Vector2(409.5, 0.1))
	await _rotola("sinistra", 24)
	await _attendi(40)
	_verifica("e si torna", absf(P().x - 226.0) < 4.0, P())
	# il pozzo
	await _in_cima_al_getto(233.8, 7.1, 16.4)
	Input.action_press("su")
	Input.action_press("destra")
	await _salta(6)
	await _attendi(45)
	_rilascia()
	_verifica("dal getto del pozzo si sale", absf(P().y - 17.0) < 0.1 and P().x > 236.0, P())
	# il cunicolo
	await _metti(Vector2(241.0, 17.1))
	Input.action_press("destra")
	await _attendi(60)
	_verifica("in piedi nel cunicolo non si passa", P().x < 243.2, P())
	_rilascia()
	await _metti(Vector2(241.0, 17.1))
	c0 = nives.colpi_subiti
	await _dopo_il_soffio(_vicino("getto", Vector2(246, 17)))
	await _rotola("destra", 60)
	_verifica("a sfera, dopo il soffio, sì", P().x > 249.0 and nives.colpi_subiti == c0, [P(), nives.colpi_subiti - c0])
	# la valvola a tempo
	var g := _vicino("paratoia", Vector2(271, 13))
	var vite: int = Partita.vite
	await _metti(Vector2(250.6, 17.1))
	await _spara_verso(1, 60)
	_verifica("la valvola a tempo alza la saracinesca", g.aperta, g.aperta)
	await _vai_a(255.0)
	await _oltre(260.0)
	await _oltre(265.6)
	await _vai_a(275.0)
	_verifica("correndo si arriva in tempo", P().x > 274.0 and Partita.vite == vite, [P(), g.aperta])
	await _attendi(60 * 6)
	_verifica("poi si richiude", not g.aperta, g.aperta)
	# il pavimento incrinato
	await _metti(Vector2(279.0, 13.1))
	await _salta(16)
	Input.action_press("rotola")
	await _attendi(8)
	Input.action_press("giu")
	await _attendi(50)
	_rilascia()
	_verifica("il colpo a terra sfonda il pavimento", P().y < 9.0, P())
	await _vai_a(276.2)
	await _attendi(10)
	_verifica("sotto c'è il segreto", _segreto("pavimento_incrinato").aperto, P())
	await _vai_a(282.0)
	await _entra_nel_tubo(Vector2(284, 7.7))
	_verifica("e un tubo riporta su", P().y > 12.8, P())
	# l'ultimo sparo
	vite = Partita.vite
	await _entra_nel_tubo(Vector2(289.4, 13.1))
	_verifica("l'ultimo tubo spara fino alla vasca", P().x > 309.0 and absf(P().y - 15.0) < 0.3 and Partita.vite == vite, P())


# --- Strumenti --------------------------------------------------------------------------------

## Entra a sfera nella bocca posata in p (di solito da sinistra) e aspetta l'atterraggio.
func _entra_nel_tubo(p: Vector2, da_sinistra := true) -> void:
	await _metti(p + Vector2(-1.4 if da_sinistra else 1.4, 0))
	var t := _tubo_in(p)
	var n: int = t.viaggi
	Input.action_press("rotola")
	await _attendi(4)
	Input.action_press("destra" if da_sinistra else "sinistra")
	for i in 60:
		await physics_frame
		if t.viaggi > n:
			break
	_rilascia()
	for i in 400:
		await physics_frame
		if t.stato == "vuoto" and nives.is_on_floor():
			break
	await _attendi(30)
	_verifica("   (il tubo l'ha presa)", t.viaggi > n, P())


func _tubo_in(p: Vector2) -> Node2D:
	var meglio: Node2D = null
	var punto := Vector2(p.x * U, -p.y * U)
	for t in get_nodes_in_group("tubo"):
		if meglio == null or t.punti[0].distance_to(punto) < meglio.punti[0].distance_to(punto):
			meglio = t
	return meglio


## Sale sul getto in x (partendo da terra a quota y0) finché supera la quota y.
func _in_cima_al_getto(x: float, y0: float, y: float) -> void:
	await _metti(Vector2(x, y0))
	for i in 600:
		await physics_frame
		if P().y > y:
			return
	_verifica("   (il getto porta a %.1f)" % y, false, P())


func _dopo_il_soffio(g: Node2D) -> void:
	for s in ["soffia", "ferma"]:
		for i in 400:
			if g.stato == s:
				break
			await physics_frame
	await _attendi(14)


func _spara_verso(lato: int, n: int) -> void:
	Input.action_press("destra" if lato > 0 else "sinistra")
	await _attendi(2)
	Input.action_release("destra" if lato > 0 else "sinistra")
	Input.action_press("sparo")
	await _attendi(n)
	_rilascia()


## Salta e atterra in x; se serve usa il secondo salto.
func _oltre(x: float) -> void:
	await _attendi(1)
	var lato := "destra" if x > P().x else "sinistra"
	var lontano := absf(x - P().x) > 4.6
	Input.action_press(lato)
	Input.action_press("salto")
	for i in 60:
		await physics_frame
		if nives.velocity.y > -2.5 * U and i > 4:
			break
	Input.action_release("salto")
	if lontano or P().y < 0:
		await _attendi(2)
		Input.action_press("su")
		Input.action_press("salto")
		await _attendi(3)
		Input.action_release("su")
	await _guida(x)


## Le quattro lanterne si accendono con la Torcia da un posto dove si arriva senza altri aiuti.
func _lanterne() -> void:
	Partita.armi_possedute.append("fascio")
	await _illumina(85.4, 5.5, "su")
	_verifica("la lanterna della volta si accende da sotto", _accesa("lanterna_della_volta"), P())
	Partita.arma = "rosa"
	await _spara_da(88.0, 5.5, "destra", 150)
	_verifica("i colpi aprono il blocco murato", not _lanterna("lanterna_murata").nascosta(), P())
	await _illumina(88.0, 5.5, "destra")
	_verifica("e la lanterna dentro si accende", _accesa("lanterna_murata"), P())
	await _illumina(216.6, 7.1, "su")
	_verifica("quella lontana si accende da terra", _accesa("lanterna_lontana"), P())
	var pezzi: int = Partita.pezzi.get("calamita", 0)
	_verifica("chi ha la Calamita incompleta trova i pezzi", pezzi == 3 or Partita.armi_possedute.has("calamita"), pezzi)
	await _illumina(173.0, 6.1, "su")
	var l := _lanterna("")
	await _attendi(80)
	_verifica("la quarta sveglia un topo e un piccione", l.accesa and l._creati.size() == 2, l._creati.size())


func _lanterna(id: String) -> Node:
	for c in liv.get_children():
		if c.has_method("nascosta") and c.id == id:
			return c
	return null


func _accesa(id: String) -> bool:
	return _lanterna(id).accesa


func _illumina(x: float, y: float, dove: String) -> void:
	Partita.arma = "fascio"
	Partita.lanterna = Partita.lanterna_max
	await _spara_da(x, y, dove, 60)
	await _attendi(90)


func _spara_da(x: float, y: float, dove: String, quanto: int) -> void:
	await _metti(Vector2(x, y))
	if dove == "destra":
		nives.verso = 1
	else:
		Input.action_press(dove)
	Input.action_press("sparo")
	await _attendi(quanto)
	_rilascia()
	await _attendi(5)
