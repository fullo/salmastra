extends SceneTree
## Prove del livello 2 (il porto arenato): ogni passaggio obbligato si supera con i comandi giusti,
## e gli oggetti nuovi (crosta, sfiati, carrello, travi, gru, lanterna del molo) funzionano.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_livello2.gd

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/livello2.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	# le creature restano ferme durante queste prove: si prova solo il percorso
	for c in liv.get_children():
		if c.is_in_group("creatura") or c.has_method("_lancia"):
			c.process_mode = Node.PROCESS_MODE_DISABLED
	await _prove()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _prove() -> void:
	# Zona 1: la crosta della vasca cede sotto i piedi, e dalla vasca si esce saltando
	await _metti(Vector2(18, 0.1))
	await _attendi(20)
	_verifica("la crosta regge un attimo", P().y > -0.3, P())
	await _attendi(40)
	_verifica("poi la crosta cede e si cade nella vasca", P().y < -1.5, P())
	Input.action_press("destra")
	await _salta(20)
	await _attendi(50)
	Input.action_release("destra")
	_verifica("dalla vasca si esce saltando", P().x > 22.0 and P().y > -0.3, P())
	await _attendi(260)
	_verifica("la crosta torna dopo qualche secondo", get_nodes_in_group("crosta")[0].visible, get_nodes_in_group("crosta")[0].visible)
	# terrazze
	await _metti(Vector2(29, 0.1))
	Input.action_press("destra")
	await _fino_a(29.5)
	await _salta(20)
	await _fino_a(37.0)
	await _salta(20)
	await _attendi(30)
	Input.action_release("destra")
	_verifica("si salgono le terrazze", P().x > 38.0 and P().y > 3.9, P())
	# sfiato: in piedi il getto non basta per la terrazza alta, a sfera sì
	await _metti(Vector2(64.8, 4.1))
	await _aspetta_getto(liv.get_node_or_null("."), 64.8)
	var massimo := P().y
	for i in 60:
		await physics_frame
		massimo = maxf(massimo, P().y)
	_verifica("il getto dello sfiato lancia in alto Nives in piedi", massimo > 7.0 and massimo < 9.0, massimo)
	await _metti(Vector2(64.8, 4.1))
	Input.action_press("rotola")
	await _aspetta_getto(null, 64.8)
	massimo = P().y
	for i in 12:
		await physics_frame
		massimo = maxf(massimo, P().y)
	Input.action_press("destra")
	await _attendi(70)
	Input.action_release("destra")
	Input.action_release("rotola")
	await _attendi(20)
	_verifica("a sfera il getto porta sulla terrazza alta", P().x > 66.0 and P().y > 8.5, [P(), massimo])
	# in piedi serve anche il balzo dei propulsori
	await _metti(Vector2(64.8, 4.1))
	await _aspetta_getto(null, 64.8)
	await _attendi(26)
	Input.action_press("destra")
	Input.action_press("su")
	Input.action_press("salto")
	await _attendi(14)
	Input.action_release("salto")
	Input.action_release("su")
	await _attendi(50)
	Input.action_release("destra")
	_verifica("in piedi il getto più il balzo portano sulla terrazza alta", P().x > 66.0 and P().y > 8.5, P())
	# segreto sul cornicione: col secondo sfiato, a sfera
	await _metti(Vector2(80.5, 9.1))
	Input.action_press("rotola")
	await _aspetta_getto(null, 80.5)
	massimo = P().y
	for i in 70:
		await physics_frame
		massimo = maxf(massimo, P().y)
	Input.action_release("rotola")
	await _attendi(20)
	_verifica("a sfera il secondo sfiato porta al cornicione del segreto", P().y > 14.0, [P(), massimo])
	# discesa rotolando
	await _metti(Vector2(85, 9.1))
	await _tieni(["rotola", "destra"], 150)
	_verifica("si scende rotolando verso le vasche basse", P().x > 100.0, P())

	# segreto del cumulo di sale: il fronte incrinato si apre con una mina
	await _metti(Vector2(124.5, 1.1))
	nives.verso = 1
	Input.action_press("giu")
	await _attendi(3)
	Input.action_press("sparo"); await _attendi(3); Input.action_release("sparo")
	Input.action_release("giu")
	await _vai_a(122.0)
	await _attendi(150)
	await _vai_a(128.5)
	await _attendi(20)
	_verifica("una mina apre il cumulo di sale e dentro c'è un segreto", _segreto("cumulo_di_sale").aperto, P())

	# Zona 2: il carrello parte quando ci si sale e porta in fondo al canale; a sfera sotto le travi
	await _metti(Vector2(144, 1.1))
	Input.action_press("destra")
	await _fino_a(148.0)
	Input.action_release("destra")
	await _attendi(30)
	_verifica("dall'argine si scende sul carrello", liv.carrello.stato == "corsa", [liv.carrello.stato, P()])
	Input.action_press("rotola")
	var colpi: int = nives.colpi_subiti
	for i in 900:
		await physics_frame
		if liv.carrello.stato == "arrivato":
			break
	Input.action_release("rotola")
	await _attendi(30)
	_verifica("a sfera il carrello attraversa il canale senza urti", liv.carrello.stato == "arrivato" and P().x > 232.0 and P().y > -6.0 and nives.colpi_subiti == colpi, [liv.carrello.stato, P(), nives.colpi_subiti - colpi])
	# in piedi la trave colpisce
	liv.carrello.rimetti()
	await _metti(Vector2(148.5, -3.9))
	await _attendi(5)
	colpi = nives.colpi_subiti
	for i in 400:
		await physics_frame
		if nives.colpi_subiti > colpi:
			break
	_verifica("in piedi sul carrello la trave bassa colpisce", nives.colpi_subiti > colpi, P())
	await _attendi(200)
	liv.carrello.rimetti()
	# il cunicolo sotto l'argine
	await _metti(Vector2(246, -4.9))
	await _tieni(["rotola", "destra"], 120)
	await _attendi(20)
	_verifica("il cunicolo si passa rotolando", P().x > 263.0, P())
	await _metti(Vector2(246, -4.9))
	await _tieni(["destra"], 120)
	_verifica("in piedi il cunicolo non si passa", P().x < 251.0, P())
	# segreto: lo scolo in fondo all'argine porta al magazzino murato, e si torna indietro
	await _metti(Vector2(242, -4.9))
	await _tieni(["rotola", "sinistra"], 80)
	await _attendi(40)
	_verifica("lo scolo in fondo all'argine porta al magazzino murato", P().x > 596.0, P())
	await _vai_a(608.0)
	_verifica("il magazzino murato è un segreto", _segreto("magazzino_murato").aperto, P())
	await _tieni(["rotola", "destra"], 120)
	await _attendi(40)
	_verifica("dal magazzino si torna all'argine", P().x > 240.0 and P().x < 290.0 and P().y < -4.0, P())
	# risalita verso il porto
	await _metti(Vector2(278, -4.9))
	Input.action_press("destra")
	for x in [279.3, 285.3, 291.3]:
		await _fino_a(x)
		await _salta(18)
	await _attendi(40)
	Input.action_release("destra")
	_verifica("si risale dal canale al porto", P().x > 293.0 and P().y > -0.2, P())

	# Zona 3: il casotto del dazio si apre con la Torcia
	await _metti(Vector2(304, 0.1))
	Partita.arma = "fascio"
	Partita.livelli_armi["fascio"] = 2  # le pareti false si vedono dal livello II
	nives.verso = 1
	await _tieni(["sparo"], 60)
	Partita.arma = "rosa"
	_verifica("la Torcia rivela la porta del casotto", get_nodes_in_group("falsa").size() == 0, get_nodes_in_group("falsa").size())
	await _vai_a(310.0)
	_verifica("nel casotto c'è un segreto", _segreto("casotto_del_dazio").aperto, P())
	_verifica("il livello ha almeno 5 segreti con un potenziamento d'arma", get_nodes_in_group("segreto").filter(func(x): return x.premio in ["rosa", "fascio", "dischi"]).size() >= 5, get_nodes_in_group("segreto").size())
	# il carico della gru porta oltre il fondo asciutto
	await _metti(Vector2(317, 0.1))
	var carico: Node2D = null
	for c in liv.get_children():
		if c.get("quota_braccio") != null:
			carico = c
	for i in 600:
		await physics_frame
		if absf(carico.global_position.x / U - 321.0) < 0.3:
			break
	Input.action_press("destra")
	await _salta(16)
	await _attendi(12)
	Input.action_release("destra")
	await _attendi(30)
	_verifica("si salta sul carico della gru", P().x > 319.5 and P().y > -0.5, P())
	for i in 600:
		await physics_frame
		if absf(carico.global_position.x / U - 335.0) < 0.3:
			break
	Input.action_press("destra")
	await _salta(16)
	await _attendi(30)
	Input.action_release("destra")
	await _attendi(20)
	_verifica("dal carico si arriva alla banchina dello scafo", P().x > 338.0 and P().y > -0.5, P())
	# lo scafo: si sale sul ponte e lo si sfonda
	await _metti(Vector2(337.5, 0.1))
	await _salta(20); await _attendi(30)
	await _vai_a(340.0)
	Input.action_press("destra")
	await _salto_doppio("", 18, 0.0)
	await _attendi(30)
	Input.action_release("destra")
	_verifica("si sale sul ponte dello scafo", P().y > 3.5, P())
	await _metti(Vector2(348.5, 4.1))
	await _colpo_a_terra()
	_verifica("il ponte marcio si sfonda", P().y < 1.0, P())
	await _vai_a(349.0)
	_verifica("la stiva dello scafo è un segreto", _segreto("stiva_dello_scafo").aperto, P())
	await _metti(Vector2(349.5, 0.1))
	await _tieni(["rotola", "destra"], 90)
	await _attendi(40)
	_verifica("dallo scafo si esce dal portello rotolando", P().x > 355.0 and P().x < 360.0, P())
	# il ponte levatoio è alzato: si accende la lanterna con la Torcia
	await _metti(Vector2(355, 0.1))
	await _tieni(["destra"], 60)
	_verifica("il ponte alzato sbarra la strada", P().x < 360.0, P())
	await _metti(Vector2(354, 0.1))
	Partita.arma = "fascio"
	nives.verso = 1
	await _tieni(["sparo"], 70)
	Partita.arma = "rosa"
	_verifica("la Torcia accende la lanterna del molo", liv.lanterna_molo.acceso, liv.lanterna_molo.luce)
	await _attendi(100)
	await _tieni(["destra"], 150)
	_verifica("il ponte abbassato porta alla banchina del bacino", P().x > 368.0 and P().y > -0.5, P())
	# senza Torcia: il fermo della catena si spezza con la Rosa sparando in diagonale
	liv.ponte.rotation = -PI * 0.5
	liv.ponte.abbassato = false
	await _metti(Vector2(354.6, 0.1))
	Partita.arma = "rosa"
	nives.verso = 1
	await _tieni(["mira_ferma", "destra", "su", "sparo"], 240)
	_verifica("con la Rosa si spezza il fermo della catena", not liv.fermo.attivo, liv.fermo.vita)
	await _attendi(100)
	await _tieni(["destra"], 150)
	_verifica("anche così il ponte porta alla banchina del bacino", P().x > 368.0 and P().y > -0.5, P())
	# si scende nel bacino e parte lo scontro
	await _metti(Vector2(396, 0.1))
	await _tieni(["destra"], 150)
	await _attendi(30)
	_verifica("si scende nel bacino e la Scolopendra esce", liv.combattimento and is_instance_valid(liv.boss), [P(), liv.combattimento])


# --- Utilità ---

func _segreto(id: String) -> Node:
	for s in get_nodes_in_group("segreto"):
		if s.id == id:
			return s
	return null


func _aspetta_getto(_x, x: float) -> void:
	var s: Node2D = null
	for c in liv.get_children():
		if c.has_method("attivo") and c.get("spinta_sfera") != null and absf(c.global_position.x / U - x) < 1.0:
			s = c
	# aspetta il prossimo getto, dall'inizio
	for i in 400:
		if not s.attivo():
			break
		await physics_frame
	for i in 400:
		await physics_frame
		if s.attivo():
			return

func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _metti(p: Vector2) -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)
	await _attendi(2)
	if nives.raccolta and nives.puo_alzarsi():
		nives._alzati()
	Partita.nuova_partita()
	nives.global_position = Vector2(p.x * U, -p.y * U)
	nives.velocity = Vector2.ZERO
	nives.velocita_rotola = 0.0
	nives.punto_ripartenza = nives.global_position
	await _attendi(6)


## Cammina (tasto già premuto) finché non supera x.
func _fino_a(x: float) -> void:
	for i in 600:
		if (Input.is_action_pressed("destra") and P().x >= x) or (Input.is_action_pressed("sinistra") and P().x <= x):
			return
		await physics_frame


## Cammina fino a x e si ferma.
func _vai_a(x: float) -> void:
	var lato := "destra" if x > P().x else "sinistra"
	Input.action_press(lato)
	await _fino_a(x)
	Input.action_release(lato)
	await _attendi(10)


func _tieni(azioni: Array, frame: int) -> void:
	for a in azioni:
		Input.action_press(a)
	await _attendi(frame)
	for a in azioni:
		Input.action_release(a)


func _salta(frame: int) -> void:
	Input.action_press("salto")
	await _attendi(frame)
	Input.action_release("salto")


## Salto e, al culmine, balzo dei propulsori (verso su, eventualmente in diagonale).
func _salto_doppio(lato: String, frame: int, _x: float) -> void:
	if lato != "":
		Input.action_press(lato)
	Input.action_press("salto")
	await _attendi(frame)
	Input.action_release("salto")
	await _attendi(1)
	Input.action_press("su")
	Input.action_press("salto")
	await _attendi(14)
	Input.action_release("salto")
	Input.action_release("su")
	await _attendi(24)
	if lato != "":
		Input.action_release(lato)


func _colpo_a_terra() -> void:
	Input.action_press("rotola")
	await _attendi(4)
	Input.action_press("salto"); await _attendi(3); Input.action_release("salto")
	await _attendi(12)
	Input.action_press("giu"); await _attendi(2); Input.action_release("giu")
	await _attendi(50)
	Input.action_release("rotola")
	await _attendi(4)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
