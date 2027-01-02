extends SceneTree
## Prove del livello 2 della montagna («Le Teleferiche»): ogni passaggio obbligato si supera con i
## comandi giusti, i salti lunghi in fondo alle discese riescono solo a sfera, gli oggetti nuovi
## (cabine, benne che si rovesciano, raffiche, piloni) funzionano, i 6 segreti si raggiungono.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_b_livello2.gd

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/b_livello2.tscn").instantiate()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	# le creature restano ferme durante le prove del percorso; le raffiche pure (si provano a parte)
	_creature(false)
	liv.raffiche.process_mode = Node.PROCESS_MODE_DISABLED
	await _prove()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _creature(attive: bool) -> void:
	for c in liv.get_children():
		if c.is_in_group("creatura") or c.is_in_group("bersaglio") and c.get("specie") != null:
			c.process_mode = Node.PROCESS_MODE_INHERIT if attive else Node.PROCESS_MODE_DISABLED


func _prove() -> void:
	_verifica("il livello ha 9 segreti, tre nelle lanterne", Partita.segreti_totali == 9, Partita.segreti_totali)
	_verifica("ci sono 9 vagoni (2 cabine, 5 benne, 2 pianali)", liv.vagoni.size() == 9, liv.vagoni.size())

	# --- Zona 1 --------------------------------------------------------------------------
	await _metti(Vector2(-7, 0.1))
	Input.action_press("destra")
	await _fino_a(30.0)
	Input.action_release("destra")
	await _attendi(10)
	_verifica("dalla partenza si sale la rampa fino ai piedi del pilone", P().x > 26.0 and P().y > 4.9, P())
	# il pilone: di traversa in traversa
	await _metti(Vector2(42, 5.1))
	for i in 5:
		await _salta(20)
		await _attendi(30)
	_verifica("il pilone si scala saltando dritti di traversa in traversa", P().y > 16.9, P())
	Input.action_press("destra")
	await _attendi(50)
	Input.action_release("destra")
	await _attendi(10)
	_verifica("dalla cima del pilone si scende sulla stazione", P().x > 44.5 and absf(P().y - 15.0) < 0.1, P())
	# segreto: lo spuntone a sinistra della cima del pilone
	await _metti(Vector2(41.6, 17.1))
	Input.action_press("sinistra")
	await _salta(20)
	await _attendi(40)
	Input.action_release("sinistra")
	await _vai_a(34.6)
	await _attendi(20)
	_verifica("dalla cima del pilone si salta sullo spuntone del segreto", _segreto("spuntone_del_pilone").aperto, P())

	# la passerella della stazione regge un attimo, poi si spezza; di corsa si passa
	await _metti(Vector2(55.2, 15.1))
	await _attendi(20)
	_verifica("la passerella regge un attimo", P().y > 14.9, P())
	await _attendi(50)
	_verifica("poi si spezza e si cade", P().y < 14.0, P())
	await _metti(Vector2(47.0, 15.1))
	await _attendi(300)
	_verifica("dopo qualche secondo la passerella torna intera", not get_nodes_in_group("passerella")[0].rotta(), P())
	await _metti(Vector2(51.0, 15.1))
	Input.action_press("destra")
	await _attendi(70)
	Input.action_release("destra")
	await _attendi(10)
	_verifica("di corsa la passerella si passa prima che si spezzi", P().x > 57.0 and absf(P().y - 15.0) < 0.1, P())
	# il contrappeso chiodato: schiaccia chi ci sta sotto, si passa quando è su
	var maglio: Node2D = _maglio_vicino(29.5)
	await _metti(Vector2(29.5, 5.1))
	var colpi: int = nives.colpi_subiti
	for i in 400:
		await physics_frame
		if nives.colpi_subiti > colpi:
			break
	_verifica("il contrappeso schiaccia chi resta sotto", nives.colpi_subiti > colpi, nives.colpi_subiti - colpi)
	await _metti(Vector2(26.5, 5.1))
	for i in 600:
		if maglio.fase == "su" and maglio._y >= maglio.alto * U - 1.0:
			break
		await physics_frame
	colpi = nives.colpi_subiti
	Input.action_press("destra")
	await _attendi(60)
	Input.action_release("destra")
	_verifica("passando quando il contrappeso è su non si viene colpiti", nives.colpi_subiti == colpi and P().x > 32.0, [P(), nives.colpi_subiti - colpi])
	# a terra ferisce solo il ferro: il gancio e il cavo sopra si attraversano senza danno
	await _maglio_a_terra(maglio)
	colpi = nives.colpi_subiti
	nives._invulnerabile = 0.0
	for alto in [1.1, 2.0, 3.5]:
		nives.global_position = Vector2(29.5, -(5.0 + alto)) * U
		nives.velocity = Vector2.ZERO
		await physics_frame
	_verifica("il cavo e il gancio del contrappeso non feriscono", maglio.fase == "giu" and nives.colpi_subiti == colpi, [maglio.fase, nives.colpi_subiti - colpi])
	await _metti(Vector2(26.0, 5.1))
	await _maglio_a_terra(maglio)
	colpi = nives.colpi_subiti
	nives._invulnerabile = 0.0
	nives.global_position = Vector2(29.5, -5.5) * U
	await _attendi(2)
	_verifica("il ferro a terra ferisce ancora", maglio.fase == "giu" and nives.colpi_subiti == colpi + 1, [maglio.fase, nives.colpi_subiti - colpi])
	# e saltandolo di corsa quando è a terra si passa illesi, attraverso il cavo
	await _metti(Vector2(25.0, 5.1))
	await _maglio_a_terra(maglio)
	nives._invulnerabile = 0.0
	colpi = nives.colpi_subiti
	Input.action_press("destra")
	await _fino_a(27.2)
	await _salta(20)
	await _fino_a(31.5)
	Input.action_release("destra")
	_verifica("saltando sopra il contrappeso a terra non si viene colpiti", nives.colpi_subiti == colpi and P().x > 31.0, [P(), maglio.fase, nives.colpi_subiti - colpi])

	# la prima cabina: si sale quando arriva al bordo e porta alla piattaforma di monte
	var cabina: Node2D = liv.vagoni[0]
	await _metti(Vector2(64.5, 15.1))
	await _aspetta_vagone(cabina, 67.4)
	Input.action_press("destra")
	await _salta(20)
	await _attendi(16)
	Input.action_release("destra")
	await _attendi(30)
	_verifica("si sale sul tetto della cabina dal bordo della stazione", P().x > 66.0 and absf(P().y - cabina.cima() / -U) < 0.15, [P(), cabina.cima() / -U])
	await _aspetta_vagone(cabina, 93.4)
	Input.action_press("destra")
	await _salta(16)
	await _attendi(40)
	Input.action_release("destra")
	await _attendi(10)
	_verifica("dalla cabina si scende sulla piattaforma di monte", P().x > 95.0 and P().y > 19.0, P())
	# la discesa ripida: in piedi il salto non basta, a sfera sì
	var vite: int = Partita.vite
	await _metti(Vector2(104, 19.7))
	Input.action_press("destra")
	await _fino_a(128.6)
	await _salta(20)
	await _attendi(120)
	Input.action_release("destra")
	_verifica("di corsa, in piedi, il burrone in fondo alla discesa non si passa", P().x < 138.5 or Partita.vite < vite, P())
	await _metti(Vector2(104, 19.7))
	await _attraversa_a_sfera(127.6, 141.0)
	_verifica("a sfera la discesa dà lo slancio per passare il burrone", P().x > 138.0 and absf(P().y - 4.0) < 0.2, P())

	# --- Zona 2 --------------------------------------------------------------------------
	# segreto sotto la stazione: la galleria in fondo porta al capanno degli attrezzi
	await _galleria(Vector2(151.2, 6.5), "destra", 141.7, "capanno_degli_attrezzi")
	# la seconda cabina
	var cabina2: Node2D = liv.vagoni[1]
	await _metti(Vector2(153.4, 4.1))
	await _aspetta_vagone(cabina2, 156.0)
	Input.action_press("destra")
	await _salta(14)
	await _attendi(14)
	Input.action_release("destra")
	await _attendi(30)
	_verifica("si sale sulla seconda cabina", P().x > 154.6 and absf(P().y - cabina2.cima() / -U) < 0.15, P())
	await _aspetta_vagone(cabina2, 175.6)
	Input.action_press("destra")
	await _salta(10)
	await _attendi(30)
	Input.action_release("destra")
	await _attendi(10)
	var p1: float = P().y
	_verifica("dalla cabina si scende sul pinnacolo", P().x > 177.0 and P().x < 183.0 and P().y > 5.0, P())
	# il pilone del pinnacolo e le benne
	await _metti(Vector2(180, p1 + 0.1))
	for i in 3:
		await _salta(20)
		await _attendi(30)
	_verifica("si sale in cima al pilone del pinnacolo", P().y > p1 + 7.0, P())
	var benne: Array = liv.vagoni.slice(2, 7)
	await _attendi(200)  # le benne tornano dritte
	var prima: Node2D = benne[0]
	await _salto_lungo_verso(prima.global_position.x / U)
	_verifica("dalla cima del pilone si salta sulla prima benna", _sopra(prima), [P(), prima.global_position / U])
	await _attendi(70)
	_verifica("la benna si rovescia poco dopo che ci si sale", prima.rovesciata() and P().y < prima.cima() / -U - 0.5, P())
	# di benna in benna, senza fermarsi
	await _attendi(200)
	var ok := true
	for i in range(1, 5):
		await _metti(Vector2(benne[i - 1].global_position.x / U, benne[i - 1].cima() / -U + 0.1))
		await _salto_lungo_verso(benne[i].global_position.x / U)
		if not _sopra(benne[i]):
			ok = false
			print("   benna %d: %s" % [i, P()])
	_verifica("si passa di benna in benna", ok, P())
	var ultima: Node2D = benne[4]
	await _metti(Vector2(ultima.global_position.x / U, ultima.cima() / -U + 0.1))
	Input.action_press("destra")
	await _salta(20)
	await _attendi(30)
	Input.action_release("destra")
	await _attendi(10)
	var p2: float = P().y
	_verifica("dall'ultima benna si arriva al secondo pinnacolo", P().x > 214.5 and P().x < 221.0 and P().y > ultima.cima() / -U, P())
	# segreto: il pianale dimenticato, sopra il pilone del secondo pinnacolo
	var dimenticato: Node2D = liv.vagoni[7]
	await _metti(Vector2(216.5, p2 + 0.1))
	for i in 2:
		await _salta(20)
		await _attendi(30)
	Input.action_press("destra")
	await _salta(20)
	await _attendi(10)
	Input.action_release("destra")
	await _attendi(40)
	await _vai_a(dimenticato.global_position.x / U + 0.6)
	await _attendi(20)
	_verifica("dal pilone si sale sul pianale dimenticato e c'è il segreto", _segreto("pianale_dimenticato").aperto, P())
	# il pianale lungo fino alle creste
	var pianale: Node2D = liv.vagoni[8]
	await _metti(Vector2(220.5, p2 + 0.1))
	await _aspetta_vagone(pianale, 225.6)
	Input.action_press("destra")
	await _salta(20)
	await _attendi(14)
	Input.action_release("destra")
	await _attendi(30)
	_verifica("si sale sul pianale lungo", _sopra(pianale), P())
	await _aspetta_vagone(pianale, 258.0)
	Input.action_press("destra")
	await _salta(16)
	await _attendi(40)
	Input.action_release("destra")
	await _attendi(10)
	_verifica("il pianale porta alle creste", P().x > 262.0 and P().y > 7.0, P())

	# --- Zona 3 --------------------------------------------------------------------------
	var y0: float = P().y
	var y1 := y0 + 5.0
	await _metti(Vector2(285, y1 + 0.1))
	Input.action_press("destra")
	for bordo in [292.6, 298.0, 304.0]:
		await _fino_a(bordo)
		await _salta(20)
		await _a_terra()
	await _attendi(20)
	Input.action_release("destra")
	await _attendi(10)
	_verifica("si passano le guglie sopra il vuoto", P().x > 307.0 and absf(P().y - y1) < 0.2, P())
	# segreto: il nido dei gracchi, sotto la cresta
	await _galleria(Vector2(314.4, y1 + 2.5), "destra", 311.0, "nido_dei_gracchi")
	# la seconda discesa
	vite = Partita.vite
	await _metti(Vector2(316.9, y1 + 0.1))
	Input.action_press("destra")
	await _fino_a(335.6)
	await _salta(20)
	await _attendi(120)
	Input.action_release("destra")
	_verifica("di corsa, in piedi, il secondo burrone non si passa", P().x < 344.5 or Partita.vite < vite, P())
	await _metti(Vector2(316.9, y1 + 0.1))
	await _attraversa_a_sfera(334.2, 347.0)
	var yb: float = P().y
	_verifica("a sfera la seconda discesa fa passare il burrone", P().x > 344.0 and absf(P().y - (y1 - 13.5)) < 0.2, P())
	# segreto: il cunicolo dei cavi porta alla sala dell'argano
	await _metti(Vector2(360.2, yb + 2.5))
	Input.action_press("rotola")
	await _attendi(6)
	Input.action_press("destra")
	await _attendi(20)
	Input.action_release("destra")
	Input.action_release("rotola")
	await _attendi(60)
	_verifica("rotolando nel cunicolo si arriva alla sala dell'argano", P().x > 596.0, P())
	var s: Node = _segreto("sala_dell_argano")
	if s:
		await _vai_a(s.global_position.x / U)
		await _attendi(20)
	_verifica("nella sala dell'argano c'è il segreto", s != null and s.aperto, P())
	await _vai_a(618.0)
	Input.action_press("rotola")
	await _attendi(4)
	Input.action_press("destra")
	await _attendi(30)
	Input.action_release("destra")
	Input.action_release("rotola")
	await _attendi(30)
	_verifica("dalla sala si torna sotto la terrazza", absf(P().x - 357.0) < 2.0 and absf(P().y - yb) < 0.3, P())
	# l'ultimo pilone fino alla terrazza
	await _metti(Vector2(365, yb + 0.1))
	for i in 5:
		await _salta(20)
		await _attendi(30)
	Input.action_press("destra")
	await _salta(20)
	await _attendi(40)
	Input.action_release("destra")
	await _attendi(10)
	_verifica("dall'ultimo pilone si sale alla terrazza di vetta", P().x > 368.0 and absf(P().y - liv.ARENA_Y) < 0.2, P())
	# segreto: la biglietteria murata, a sinistra della partenza
	await _metti(Vector2(-7.4, 0.1))
	await _colpo_a_terra()
	await _vai_a(-10.0)
	await _attendi(20)
	_verifica("un colpo a terra apre la biglietteria murata e dentro c'è il segreto", _segreto("biglietteria_murata").aperto, P())
	_verifica("tutti i 6 segreti sono stati aperti", Partita.segreti_trovati == 6, Partita.segreti_trovati)

	# --- Raffiche ----------------------------------------------------------------------------
	liv.raffiche.process_mode = Node.PROCESS_MODE_INHERIT
	await _metti(Vector2(280, y0 + 4.0))
	await _metti(Vector2(285, y1 + 0.1))
	for i in 900:
		if liv.raffiche.intensita > 0.95:
			break
		await physics_frame
	var x0 := P().x
	await _attendi(60)
	_verifica("la raffica spinge Nives ferma contro vento", P().x < x0 - 0.5, [x0, P().x])
	# sopra un baratro, in aria, la raffica non spinge (non si viene buttati nel vuoto)
	await _metti(Vector2(297.0, y1 + 0.1))
	for i in 900:
		if liv.raffiche.intensita > 0.95:
			break
		await physics_frame
	Input.action_press("salto")
	await _attendi(6)
	_verifica("in aria sopra le guglie la raffica non spinge", nives.vento == 0.0, nives.vento)
	Input.action_release("salto")
	await _attendi(30)
	liv.raffiche.process_mode = Node.PROCESS_MODE_DISABLED

	# --- Baratri ----------------------------------------------------------------------------
	await _metti(Vector2(64.5, 15.1))
	vite = Partita.vite
	Input.action_press("destra")
	await _attendi(40)
	Input.action_release("destra")
	await _attendi(200)
	_verifica("cadere nel burrone costa una vita e si riparte dalla lanterna", Partita.vite == vite - 1 and P().y > 14.9, [vite, Partita.vite, P()])


## Corre a sfera fino a x_salto, salta e tiene la direzione finché atterra oltre x_fine o cade.
func _attraversa_a_sfera(x_salto: float, _x_fine: float) -> void:
	Input.action_press("rotola")
	await _attendi(4)
	Input.action_press("destra")
	for i in 600:
		if P().x >= x_salto and nives.is_on_floor():
			break
		await physics_frame
	await _salta(20)
	await _a_terra()
	Input.action_release("destra")
	Input.action_release("rotola")
	await _attendi(40)


## Salto lungo verso x (unità): corre e salta subito, poi lascia la direzione sopra il bersaglio.
func _salto_lungo_verso(x: float) -> void:
	var lato := "destra" if x > P().x else "sinistra"
	Input.action_press(lato)
	await _attendi(3)
	await _salta(20)
	for i in 80:
		if absf(P().x - x) < 0.3:
			break
		await physics_frame
	Input.action_release(lato)
	await _attendi(25)


## Entra rotolando nella galleria, prende il segreto nella stanza e ne esce.
func _galleria(da: Vector2, lato: String, x_segreto: float, id: String) -> void:
	await _metti(da)
	Input.action_press("rotola")
	await _attendi(4)
	Input.action_press(lato)
	await _attendi(30)
	Input.action_release(lato)
	Input.action_release("rotola")
	await _attendi(60)
	await _vai_a(x_segreto)
	await _attendi(20)
	var s: Node = _segreto(id)
	_verifica("rotolando nella galleria si trova «%s»" % id, s != null and s.aperto, P())


func _a_terra() -> void:
	await _attendi(4)
	for i in 120:
		if nives.is_on_floor():
			return
		await physics_frame


func _colpo_a_terra() -> void:
	Input.action_press("rotola")
	await _attendi(4)
	Input.action_press("salto"); await _attendi(3); Input.action_release("salto")
	await _attendi(12)
	Input.action_press("giu"); await _attendi(2); Input.action_release("giu")
	await _attendi(50)
	Input.action_release("rotola")
	await _attendi(4)


## Spara alla parete incrinata (lato `verso`) fino a romperla, poi entra a prendere il segreto.
func _rompi_parete(da: Vector2, x_segreto: float, id: String, verso := 1) -> void:
	await _metti(da)
	nives.verso = verso
	for i in 40:
		Input.action_press("sparo")
		await _attendi(4)
		Input.action_release("sparo")
		await _attendi(4)
	await _vai_a(x_segreto)
	await _attendi(20)
	var s: Node = _segreto(id)
	_verifica("la parete incrinata si rompe a colpi e dentro c'è «%s»" % id, s != null and s.aperto, P())


## Aspetta che il contrappeso sia appena arrivato a terra.
func _maglio_a_terra(m: Node2D) -> void:
	for i in 900:
		if m.fase == "giu" and m._t < 0.05:
			return
		await physics_frame


func _maglio_vicino(x: float) -> Node2D:
	for c in liv.get_children():
		if c.has_method("pericoloso") and absf(c.global_position.x / U - x) < 0.5:
			return c
	return null


func _sopra(v: Node2D) -> bool:
	return absf(nives.global_position.x - v.global_position.x) < v.larga() * 0.5 + 4.0 and absf(nives.global_position.y - v.cima()) < 4.0 and nives.is_on_floor()


func _aspetta_vagone(v: Node2D, x: float) -> void:
	for i in 1500:
		if absf(v.global_position.x / U - x) < 0.25:
			return
		await physics_frame


func _segreto(id: String) -> Node:
	for s in get_nodes_in_group("segreto"):
		if s.id == id:
			return s
	return null


func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _metti(p: Vector2) -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)
	await _attendi(2)
	if nives.raccolta and nives.puo_alzarsi():
		nives._alzati()
	var trovati: int = Partita.segreti_trovati
	Partita.nuova_partita()
	Partita.segreti_trovati = trovati
	nives.global_position = Vector2(p.x * U, -p.y * U)
	nives.velocity = Vector2.ZERO
	nives.velocita_rotola = 0.0
	nives.punto_ripartenza = nives.global_position
	await _attendi(6)


func _fino_a(x: float) -> void:
	for i in 600:
		if (Input.is_action_pressed("destra") and P().x >= x) or (Input.is_action_pressed("sinistra") and P().x <= x):
			return
		await physics_frame


func _vai_a(x: float) -> void:
	var lato := "destra" if x > P().x else "sinistra"
	Input.action_press(lato)
	await _fino_a(x)
	Input.action_release(lato)
	await _attendi(10)


func _salta(frame: int) -> void:
	Input.action_press("salto")
	await _attendi(frame)
	Input.action_release("salto")


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
