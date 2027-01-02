extends SceneTree
## Prove automatiche del movimento, senza finestra:
##   godot --headless --path . --fixed-fps 60 -s tests/prova_movimento.gd
## Simula i tasti e controlla che ogni stazione del percorso funzioni.

var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	var main: Node = load("res://scenes/palestra.tscn").instantiate()
	root.add_child(main)
	await _attendi(5)
	nives = main.nives
	await _prove()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _prove() -> void:
	# Corsa
	await _metti(Vector2(-8, 0.05))
	await _tieni(["destra"], 60)
	_verifica("corsa: circa 7 unità in 1 secondo", P().x > -2.0 and P().x < 0.0, P().x)

	# Salto con altezza variabile
	await _metti(Vector2(-8, 0.05))
	var y_max := await _salto_misura(40)
	_verifica("salto lungo più alto di 2,3", y_max > 2.3, y_max)
	await _metti(Vector2(-8, 0.05))
	var y_corto := await _salto_misura(4)
	_verifica("salto corto più basso di quello lungo", y_corto < y_max - 0.8, y_corto)

	# Balzo in aria (secondo salto)
	await _metti(Vector2(-8, 0.05))
	Input.action_press("salto"); await _attendi(20); Input.action_release("salto")
	await _attendi(1)
	Input.action_press("salto"); await _attendi(2); Input.action_release("salto")
	var vy = V().y
	_verifica("balzo dei propulsori in aria", vy > 9.0, vy)
	await _attendi(90)

	# Sparo: il bersaglio a terra in x 6
	await _metti(Vector2(1, 0.05))
	nives.verso = 1
	var prima = nives.bersagli_abbattuti
	await _tieni(["sparo"], 100)
	_verifica("sparo abbatte lo scarabeo davanti (anche se si chiude)", nives.bersagli_abbattuti > prima, nives.bersagli_abbattuti)

	# Mira in 8 direzioni (in diagonale verso l'alto)
	await _metti(Vector2(1, 0.05))
	Input.action_press("mira_ferma"); Input.action_press("destra"); Input.action_press("su")
	await _attendi(3)
	var m = nives.mira
	var x0 = P().x
	Input.action_release("mira_ferma"); Input.action_release("destra"); Input.action_release("su")
	_verifica("mira ferma in diagonale", m.is_equal_approx(Vector2(1, 1).normalized()) and absf(P().x - x0) < 0.2, m)

	# Cunicolo: in piedi non si passa, rotolando sì
	await _metti(Vector2(39, -5.95))
	await _tieni(["destra"], 120)
	_verifica("in piedi il cunicolo blocca", P().x < 42.0, P().x)
	await _metti(Vector2(39, -5.95))
	await _tieni(["rotola", "destra"], 90)
	_verifica("rotolando si attraversa il cunicolo", P().x > 50.0, P().x)

	# Nel cunicolo non ci si alza
	await _metti(Vector2(45, -5.95))
	Input.action_press("rotola"); await _attendi(5); Input.action_release("rotola")
	await _attendi(5)
	_verifica("nel cunicolo resta in forma raccolta", nives.raccolta, nives.raccolta)
	await _tieni(["rotola", "destra"], 60)

	# Discesa dalla duna: la sfera accelera oltre la velocità di sola spinta
	await _metti(Vector2(13, 0.05))
	Input.action_press("rotola"); Input.action_press("destra")
	var v_max := 0.0
	for i in 100:
		await physics_frame
		v_max = maxf(v_max, V().length())
	Input.action_release("rotola"); Input.action_release("destra")
	_verifica("in discesa supera la velocità massima di spinta (18)", v_max > 19.0, v_max)

	# Slancio: dalla duna al fossato, atterrando oltre x 74
	await _metti(Vector2(10, 0.05))
	Input.action_press("rotola"); Input.action_press("destra")
	var v_rampa := 0.0
	for i in 240:
		await physics_frame
		if P().x < 62.0:
			v_rampa = V().length()
		if P().x > 76.0 and nives.is_on_floor():
			break
	Input.action_release("rotola"); Input.action_release("destra")
	await _attendi(20)
	_verifica("con lo slancio si supera il fossato (vel. in rampa %.1f)" % v_rampa, P().x > 74.0 and P().y > -4.0, P())

	# In piedi, il fossato non si supera nemmeno con salto e balzo
	await _metti(Vector2(55, -5.95))
	Input.action_press("destra")
	await _attendi(55)
	Input.action_press("salto")
	await _attendi(22)
	Input.action_release("salto"); await _attendi(1)
	Input.action_press("su"); Input.action_press("salto"); await _attendi(2); Input.action_release("salto"); Input.action_release("su")
	await _attendi(90)
	Input.action_release("destra")
	_verifica("in piedi si cade nel fossato", P().y < -8.0 or P().x < 62, P())

	# Scivolata e salto dal muro, nel pozzo
	await _metti(Vector2(95.4, 5.0))
	Input.action_press("destra")
	await _attendi(20)
	var vs = V().y
	_verifica("scivolata sulla parete rallenta la caduta", vs > -3.5 and vs < 0.0, vs)
	Input.action_press("salto"); await _attendi(2); Input.action_release("salto")
	Input.action_release("destra")
	_verifica("salto dal muro spinge dall'altra parte", V().x < -5.0 and V().y > 5.0, V())
	await _attendi(60)

	# Risalita del pozzo con salti da un muro all'altro (fino al bordo, y 9)
	await _metti(Vector2(94.8, -3.15))
	var lato := "destra"
	var y_top := -10.0
	Input.action_press(lato)
	Input.action_press("salto"); await _attendi(3); Input.action_release("salto")
	for i in 900:
		await physics_frame
		y_top = maxf(y_top, P().y)
		# Appena tocca il muro verso cui spinge, salta e cambia lato.
		if nives._muro_dir != 0 and V().y < 4.0:
			Input.action_press("salto"); await _attendi(2); Input.action_release("salto")
			Input.action_release(lato)
			lato = "sinistra" if lato == "destra" else "destra"
			Input.action_press(lato)
		if y_top > 9.5:
			break
	Input.action_release(lato)
	_verifica("rimbalzando tra i muri si sale oltre y 8", y_top > 8.0, y_top)

	# Colpo a terra sul sale incrinato
	await _metti(Vector2(102.5, 12.0))
	var fragili := get_nodes_in_group("fragile").size()
	Input.action_press("rotola"); await _attendi(3)
	Input.action_press("giu"); await _attendi(2); Input.action_release("giu")
	await _attendi(80)
	Input.action_release("rotola")
	_verifica("il colpo a terra sfonda il pavimento", get_nodes_in_group("fragile").size() < fragili and P().y < 0.0, P())

	# Mina contro il muro incrinato
	await _metti(Vector2(111.2, -3.15))
	fragili = get_nodes_in_group("fragile").size()
	Input.action_press("rotola"); await _attendi(3)
	Input.action_press("sparo"); await _attendi(2); Input.action_release("sparo")
	await _attendi(150)
	Input.action_release("rotola")
	_verifica("la mina apre il muro incrinato", get_nodes_in_group("fragile").size() < fragili, fragili)

	# Mina posata in piedi (Giù + Sparo a terra) contro il muro incrinato
	await _metti(Vector2(110.8, -3.15))
	nives.verso = 1
	var muri := get_nodes_in_group("fragile").size()
	Input.action_press("giu"); await _attendi(2)
	Input.action_press("sparo"); await _attendi(2); Input.action_release("sparo")
	Input.action_release("giu")
	var mine_posate = nives._mine.size()
	await _attendi(150)
	_verifica("in piedi Giù + Sparo posa una mina", mine_posate == 1, mine_posate)

	# Rimbalzo sulla parete a piena velocità
	await _metti(Vector2(-4, 0.05))
	Input.action_press("rotola"); Input.action_press("sinistra")
	var rimbalzato := false
	for i in 90:
		await physics_frame
		if V().x > 5.0:
			rimbalzato = true
			break
	Input.action_release("rotola"); Input.action_release("sinistra")
	_verifica("a piena velocità la sfera rimbalza sul muro", rimbalzato, V())

	# Immunità al contatto: travolgere il bersaglio rotolando
	await _metti(Vector2(36.5, -5.95))
	var colpi = nives.colpi_subiti
	prima = nives.bersagli_abbattuti
	await _tieni(["rotola", "destra"], 30)
	_verifica("rotolando si abbatte il bersaglio senza danno", nives.bersagli_abbattuti > prima and nives.colpi_subiti == colpi, [nives.bersagli_abbattuti, nives.colpi_subiti])

	await _prove_regole()


## Regole di gioco: casse e premi, armi, energia, vite, Lampo, fine partita.
func _prove_regole() -> void:
	Partita.nuova_partita()
	var livello = nives.get_parent()

	# Cassa: tre colpi la aprono, il premio cambia arma
	await _metti(Vector2(-13, 0.05))
	nives.verso = 1
	var cassa = load("res://scripts/cassa.gd").new()
	cassa.contenuto = "dischi"
	cassa.position = Vector2(-10.5 * U, -1.0 * U)
	livello.add_child(cassa)
	var punti0 = Partita.punteggio
	await _tieni(["sparo"], 30)
	_verifica("la cassa si apre sparandole", not is_instance_valid(cassa) and Partita.punteggio > punti0, Partita.punteggio)
	await _attendi(30)
	await _tieni(["destra"], 30)
	_verifica("il premio della cassa dà i Dischi", Partita.arma == "dischi", Partita.arma)
	Partita.potenzia("dischi")
	_verifica("un secondo premio uguale alza il livello", Partita.livelli_armi["dischi"] == 2, Partita.livelli_armi)

	# Dischi rimbalzanti
	await _metti(Vector2(-13, 0.05))
	nives.verso = 1
	Input.action_press("sparo"); await _attendi(2)
	var dischi = 0
	for n in livello.get_children():
		if n is CharacterBody2D and n != nives:
			dischi += 1
	Input.action_release("sparo")
	_verifica("al livello 2 escono due dischi", dischi == 2, dischi)

	# Torcia: consuma la carica
	if not Partita.possiede("fascio"):
		Partita.armi_possedute.append("fascio")
	Partita.arma = "fascio"
	await _metti(Vector2(-13, 0.05))
	var carica = Partita.lanterna
	await _tieni(["sparo"], 40)
	_verifica("la Torcia consuma la lanterna", Partita.lanterna < carica - 10.0, Partita.lanterna)
	Partita.cambia_arma()
	_verifica("Q passa alle altre armi, non alla Torcia", Partita.arma == "rosa", Partita.arma)
	carica = Partita.lanterna
	await _tieni(["torcia"], 40)
	_verifica("la Torcia si accende col suo tasto, con la Rosa in mano", Partita.lanterna < carica - 10.0 and Partita.arma == "rosa", Partita.lanterna)
	Partita.arma = "rosa"

	# Energia e vite
	await _metti(Vector2(-13, 0.05))
	var e0 = Partita.energia
	nives.ferisci(30.0, nives.global_position + Vector2(20, 0))
	_verifica("un colpo toglie energia", is_equal_approx(Partita.energia, e0 - 30.0), Partita.energia)
	await _attendi(80)
	await _metti(Vector2(-13, 0.05))
	var vite0 = Partita.vite
	nives.global_position = Vector2(-5 * U, 0)
	Partita.danno(500.0)
	await _attendi(2)
	_verifica("finita l'energia si perde una vita e si torna alla lanterna", Partita.vite == vite0 - 1 and absf(P().x + 13.0) < 0.5 and Partita.energia == Partita.ENERGIA_MAX, [Partita.vite, P()])

	# Lampo del faro: abbatte le creature deboli sullo schermo
	await _metti(Vector2(2, 0.05))
	await _attendi(200)  # le creature abbattute prima ricompaiono
	var lampi = Partita.lampi
	var prima = nives.bersagli_abbattuti
	nives.lampo_del_faro()
	await _attendi(5)
	_verifica("il Lampo consuma una carica e abbatte le creature vicine", Partita.lampi == lampi - 1 and nives.bersagli_abbattuti > prima, [Partita.lampi, nives.bersagli_abbattuti - prima])

	# Fine partita e Continua
	await _attendi(80)
	Partita.vite = 1
	Partita.danno(500.0)
	await _attendi(2)
	_verifica("senza vite la partita finisce", Partita.stato == Partita.Stato.FINE, Partita.stato)
	Partita.continua()
	paused = false
	nives.riparti()
	_verifica("Continua riparte con le vite piene", Partita.in_gioco() and Partita.vite == Partita.VITE_INIZIALI, Partita.vite)

	# Vita extra ogni 50000 punti
	var v = Partita.vite
	Partita.punti(Partita.SOGLIA_VITA_EXTRA)
	_verifica("vita extra a 50000 punti", Partita.vite == v + 1, Partita.vite)


# --- Utilità ---

const U := 29.0


## Posizione e velocità in unità, con la Y verso l'alto (come nel prototipo 3D).
func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func V() -> Vector2:
	return Vector2(nives.velocity.x / U, -nives.velocity.y / U)


func _metti(p: Vector2) -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)
	await _attendi(2)
	if nives.raccolta and nives.puo_alzarsi():
		nives._alzati()
	nives.global_position = Vector2(p.x * U, -p.y * U)
	nives.velocity = Vector2.ZERO
	nives.velocita_rotola = 0.0
	nives.punto_ripartenza = nives.global_position
	await _attendi(4)


func _tieni(azioni: Array, frame: int) -> void:
	for a in azioni:
		Input.action_press(a)
	await _attendi(frame)
	for a in azioni:
		Input.action_release(a)


func _salto_misura(frame_premuto: int) -> float:
	var y0 = P().y
	var ym: float = y0
	Input.action_press("salto")
	for i in 70:
		if i == frame_premuto:
			Input.action_release("salto")
		await physics_frame
		ym = maxf(ym, P().y)
	Input.action_release("salto")
	await _attendi(30)
	return ym - y0


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame
	while root.get_node("Partita").stato == 5:  # CADUTA: Nives si accascia, poi riparte dalla lanterna
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
