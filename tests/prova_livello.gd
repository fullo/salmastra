extends SceneTree
## Prove del livello 1: ogni passaggio obbligato si supera con i comandi giusti.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_livello.gd

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/livello1.tscn").instantiate()
	root.add_child(liv)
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
	# Zona 1: la duna si sale camminando e si scende rotolando
	await _metti(Vector2(26, 0.1))
	await _tieni(["destra"], 150)
	_verifica("si sale sulla duna", P().x > 42.0, P())
	# coffa: doppio salto dalla cima della duna
	await _metti(Vector2(40.5, 3.1))
	await _salto_doppio("", 20, 0.0)
	await _attendi(40)
	_verifica("dalla cima della duna si arriva alla coffa", P().y > 6.0, P())
	# lezione di rotolamento: in piedi il relitto ferma, a sfera si passa
	await _metti(Vector2(67, -4.9))
	await _tieni(["destra"], 120)
	_verifica("in piedi il relitto della prima lezione ferma Nives", P().x < 71.0, P())
	await _tieni(["rotola", "destra"], 120)
	_verifica("rotolando si passa sotto il relitto", P().x > 77.0, P())
	await _attendi(60)
	_verifica("imparato il rotolamento, l'ombra guida sparisce", _ombre() == 1, _ombre())
	# lezione della mina: il sale incrinato ferma, la mina lo apre e non ferisce
	await _metti(Vector2(116, -2.9))
	await _tieni(["destra"], 120)
	_verifica("il sale incrinato chiude la galleria", P().x < 121.0, P())
	var energia: int = Partita.energia
	Input.action_press("giu"); await _attendi(2)
	await _tieni(["sparo"], 3)
	Input.action_release("giu")
	await _attendi(150)
	_verifica("la mina non ferisce chi resta vicino", Partita.energia == energia, Partita.energia)
	await _tieni(["destra"], 120)
	_verifica("la mina apre la galleria della seconda lezione", P().x > 125.0, P())
	_verifica("imparata la mina, l'ombra guida sparisce", _ombre() == 0, _ombre())
	# gradino a x 84 e crepaccio a x 100
	await _metti(Vector2(80, -4.9))
	Input.action_press("destra")
	await _fino_a(82.5)
	await _salta(20)
	await _fino_a(99.0)
	await _salta(20)
	await _attendi(60)
	Input.action_release("destra")
	_verifica("gradino e crepaccio della zona 1", P().x > 104.0 and P().y > -3.5, P())

	# Zona 2: scafo A, il ponte marcio si sfonda col colpo a terra
	await _metti(Vector2(158, -2.9))
	await _tieni(["destra"], 160)
	_verifica("si sale sul ponte dello scafo A", P().y > 1.5, P())
	await _metti(Vector2(178, 2.1))
	await _colpo_a_terra()
	_verifica("il ponte marcio si sfonda e si entra nello scafo", P().y < 0.0, P())
	Input.action_press("rotola"); Input.action_press("destra")
	await _attendi(120)
	Input.action_release("rotola"); Input.action_release("destra")
	_verifica("si esce da poppa rotolando nel cunicolo", P().x > 197.0, P())
	# Clementina: piattaforme fino al ponte
	await _metti(Vector2(201.5, -2.9))
	await _salta(20); await _attendi(40)
	await _vai_a(203.3)
	await _salta(20); await _attendi(40)
	await _vai_a(205.8)
	await _salta(20); await _attendi(40)
	Input.action_press("destra")
	await _salta(20); await _attendi(40)
	Input.action_release("destra")
	_verifica("con le piattaforme si sale sul ponte della Clementina", P().y > 5.5 and P().x > 209.0, P())
	# pozzo della Clementina fino alla stanza in fondo e alla galleria
	await _metti(Vector2(245.5, 6.1))
	await _colpo_a_terra()
	await _attendi(60)
	await _colpo_a_terra()
	await _attendi(60)
	await _colpo_a_terra()
	await _attendi(90)
	_verifica("il pozzo della Clementina porta alla stanza in fondo", P().y < -28.0, P())
	Input.action_press("rotola"); Input.action_press("destra")
	await _attendi(120)
	Input.action_release("rotola"); Input.action_release("destra")
	await _attendi(30)
	_verifica("la galleria della Clementina porta alle dune", P().x > 540.0 and P().x < 560.0, P())
	# la rupe prima delle miniere
	await _metti(Vector2(290, -2.9))
	await _vai_a(296.5)
	await _salta(20); await _attendi(40)
	Input.action_press("destra")
	await _salta(20); await _attendi(60)
	Input.action_release("destra")
	_verifica("si sale sulla rupe", P().y > 1.0 and P().x > 300.0, P())
	# la parete falsa cede ai colpi della Rosa (senza Fascio) e porta alla cabina del guardiano
	await _metti(Vector2(297, -2.9))
	nives.verso = 1
	await _tieni(["sparo"], 90)
	_verifica("la Rosa sbriciola la parete falsa della rupe", get_nodes_in_group("falsa").size() == 1, get_nodes_in_group("falsa").size())
	Input.action_press("rotola"); Input.action_press("destra")
	await _attendi(90)
	Input.action_release("rotola"); Input.action_release("destra")
	await _attendi(40)
	_verifica("la galleria della grotta porta alla cabina", P().x > 890.0, P())
	Input.action_press("rotola"); Input.action_press("destra")
	await _attendi(120)
	Input.action_release("rotola"); Input.action_release("destra")
	await _attendi(40)
	_verifica("dalla cabina si torna alla rupe", P().x < 310.0 and P().x > 290.0 and P().y < 0.0, P())

	# Zona 3: discesa nelle miniere, cunicolo, muro da minare, uscita
	await _metti(Vector2(316, 1.7))
	await _tieni(["destra"], 260)
	_verifica("si scende nelle miniere", P().x > 340.0 and P().y < -11.0, P())
	await _metti(Vector2(376, -11.9))
	Input.action_press("rotola"); Input.action_press("destra")
	await _attendi(100)
	Input.action_release("rotola"); Input.action_release("destra")
	await _attendi(30)
	_verifica("il cunicolo della miniera si passa rotolando", P().x > 393.0, P())
	await _metti(Vector2(418.5, -13.9))
	nives.verso = 1
	Input.action_press("giu"); await _attendi(2); Input.action_press("sparo"); await _attendi(3)
	Input.action_release("sparo"); Input.action_release("giu")
	await _tieni(["sinistra"], 30)
	await _attendi(120)
	await _tieni(["destra"], 120)
	_verifica("la mina apre il muro della miniera", P().x > 423.0, P())
	await _metti(Vector2(446, -13.9))
	await _tieni(["destra"], 260)
	_verifica("si esce dalle miniere", P().x > 465.0 and P().y > -4.0, P())

	# Zona 4: i due crepacci si superano con lo slancio
	await _metti(Vector2(476, -2.9))
	Input.action_press("rotola"); Input.action_press("destra")
	for i in 300:
		await physics_frame
		if P().x > 523.0 and nives.is_on_floor():
			break
	Input.action_release("rotola"); Input.action_release("destra")
	await _attendi(30)
	_verifica("con lo slancio si supera il primo crepaccio", P().x > 521.0 and P().y > -9.0, P())
	await _metti(Vector2(562, -7.9))
	Input.action_press("rotola"); Input.action_press("destra")
	var y_max := -100.0
	for i in 300:
		await physics_frame
		if P().x > 598.0:
			y_max = maxf(y_max, P().y)
		if P().x > 609.0 and nives.is_on_floor():
			break
	Input.action_release("rotola"); Input.action_release("destra")
	await _attendi(30)
	_verifica("con lo slancio si supera il secondo crepaccio (quota massima %.1f)" % y_max, P().x > 607.0 and P().y > -11.0, P())

	var lanterna_611: Node = null
	for c in liv.get_children():
		if c.get_script() == load("res://scripts/salvataggio.gd") and absf(c.position.x / U - 611.0) < 0.1:
			lanterna_611 = c
	if lanterna_611:
		lanterna_611.acceso = false
	# la piattaforma altissima: un salto in cima al trampolino
	await _metti(Vector2(562, -7.9))
	Input.action_press("rotola"); Input.action_press("destra")
	var vite = Partita.vite
	var y_alta := -100.0
	for i in 300:
		await physics_frame
		if P().x >= 597.5:
			Input.action_press("salto")
		if P().x > 607.5 and P().x < 611.5:
			y_alta = maxf(y_alta, P().y)
		if P().x > 604.0 and nives.is_on_floor():
			break
	Input.action_release("salto"); Input.action_release("rotola"); Input.action_release("destra")
	await _attendi(20)
	_verifica("con un salto in cima al trampolino si arriva alla piattaforma altissima", y_alta > -3.6, [y_alta, Partita.vite - vite])
	_verifica("dal trampolino si prende la vita nascosta sulla piattaforma", Partita.vite == vite + 1, Partita.vite - vite)

	# saltando il crepaccio con lo slancio la lanterna di là si accende anche passandoci sopra in aria
	_verifica("la lanterna oltre il secondo crepaccio è accesa dal salto", lanterna_611 != null and lanterna_611.acceso, lanterna_611 != null)

	# dal cornicione segreto della torre si torna sul pianerottolo senza rifare la spirale
	await _metti(Vector2(647.5, 16.6))
	Input.action_press("destra")
	var arrivata := false
	for i in 400:
		await physics_frame
		if i % 40 == 0:
			Input.action_press("salto")
		elif i % 40 == 12:
			Input.action_release("salto")
		if P().x > 666.0 and P().y > 22.5 and nives.is_on_floor():
			arrivata = true
			break
	Input.action_release("destra"); Input.action_release("salto")
	_verifica("dal cornicione si torna camminando e saltando al pianerottolo", arrivata, P())

	# Tempesta: il vento contrario spinge indietro Nives in piedi; la sfera resiste meglio
	await _metti(Vector2(530, -7.9))
	liv.tempesta.verso = -1.0
	liv.tempesta.set("_t", 23.5)
	await _attendi(150)
	var x_piedi = P().x
	_verifica("nella tempesta il vento spinge indietro chi sta in piedi", liv.tempesta.in_tempesta() and x_piedi < 529.0, [x_piedi, liv.tempesta.intensita])

	# Buio delle miniere
	await _metti(Vector2(360, -11.9))
	await _attendi(80)
	_verifica("nelle miniere cala il buio", liv.buio.visible and liv.buio.get("_forza") > 0.9, liv.buio.get("_forza"))
	await _metti(Vector2(120, -2.9))
	await _attendi(80)
	_verifica("fuori dalle miniere il buio sparisce", not liv.buio.visible, liv.buio.get("_forza"))

	# Zona 5: la spirale della torre fino al pianerottolo
	await _metti(Vector2(654, -9.9))
	var ok := await _sali_torre()
	_verifica("la spirale della torre porta al pianerottolo", ok, P())


## Sale le rampe della torre: cammina fino in fondo alla rampa, poi doppio salto verso la successiva.
func _sali_torre() -> bool:
	var lato := "destra"
	for giro in 4:
		Input.action_press(lato)
		await _fino_a(694.0 if lato == "destra" else 660.5)
		Input.action_release(lato)
		await _salto_doppio("", 20, 0.0)
		await _attendi(30)
		print("   torre: rampa %d  %s" % [giro + 2, P()])
		lato = "sinistra" if lato == "destra" else "destra"
	# dal ripiano in cima: gradino e pianerottolo
	await _vai_a(660.0)
	print("   torre: ripiano ", P())
	await _salta(20)
	await _attendi(40)
	print("   torre: gradino ", P())
	Input.action_press("destra")
	await _salta(20)
	await _attendi(60)
	Input.action_release("destra")
	return P().y > 22.5


# --- Utilità ---

func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _metti(p: Vector2) -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)
	await _attendi(2)
	if nives.raccolta and nives.puo_alzarsi():
		nives._alzati()
	Partita.nuova_partita()
	# niente tempesta durante le prove del percorso (la si prova a parte)
	liv.tempesta.set("_t", 0.0)
	liv.tempesta.intensita = 0.0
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



func _ombre() -> int:
	return liv.get_children().filter(func(n): return n.get_script() == liv.OmbraGuida).size()
