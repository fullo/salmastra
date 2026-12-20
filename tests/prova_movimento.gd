extends SceneTree
## Prove automatiche del movimento, senza finestra:
##   godot --headless --path . --fixed-fps 60 -s tests/prova_movimento.gd
## Simula i tasti e controlla che ogni stazione del percorso funzioni.

var nives: CharacterBody3D
var falliti := 0


func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _attendi(5)
	nives = main.nives
	await _prove()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _prove() -> void:
	# Corsa
	await _metti(Vector3(-8, 0.05, 0))
	await _tieni(["destra"], 60)
	_verifica("corsa: circa 7 unità in 1 secondo", nives.global_position.x > -2.0 and nives.global_position.x < 0.0, nives.global_position.x)

	# Salto con altezza variabile
	await _metti(Vector3(-8, 0.05, 0))
	var y_max := await _salto_misura(40)
	_verifica("salto lungo più alto di 2,3", y_max > 2.3, y_max)
	await _metti(Vector3(-8, 0.05, 0))
	var y_corto := await _salto_misura(4)
	_verifica("salto corto più basso di quello lungo", y_corto < y_max - 0.8, y_corto)

	# Balzo in aria (secondo salto)
	await _metti(Vector3(-8, 0.05, 0))
	Input.action_press("salto"); await _attendi(20); Input.action_release("salto")
	await _attendi(1)
	Input.action_press("salto"); await _attendi(2); Input.action_release("salto")
	var vy = nives.velocity.y
	_verifica("balzo dei propulsori in aria", vy > 9.0, vy)
	await _attendi(90)

	# Sparo: il bersaglio a terra in x 6
	await _metti(Vector3(1, 0.05, 0))
	nives.verso = 1
	var prima = nives.bersagli_abbattuti
	await _tieni(["sparo"], 40)
	_verifica("sparo abbatte il bersaglio davanti", nives.bersagli_abbattuti > prima, nives.bersagli_abbattuti)

	# Mira in 8 direzioni (in diagonale verso l'alto)
	await _metti(Vector3(1, 0.05, 0))
	Input.action_press("mira_ferma"); Input.action_press("destra"); Input.action_press("su")
	await _attendi(3)
	var m = nives.mira
	var x0 = nives.global_position.x
	Input.action_release("mira_ferma"); Input.action_release("destra"); Input.action_release("su")
	_verifica("mira ferma in diagonale", m.is_equal_approx(Vector2(1, 1).normalized()) and absf(nives.global_position.x - x0) < 0.2, m)

	# Cunicolo: in piedi non si passa, rotolando sì
	await _metti(Vector3(39, -5.95, 0))
	await _tieni(["destra"], 120)
	_verifica("in piedi il cunicolo blocca", nives.global_position.x < 42.0, nives.global_position.x)
	await _metti(Vector3(39, -5.95, 0))
	await _tieni(["rotola", "destra"], 90)
	_verifica("rotolando si attraversa il cunicolo", nives.global_position.x > 50.0, nives.global_position.x)

	# Nel cunicolo non ci si alza
	await _metti(Vector3(45, -5.95, 0))
	Input.action_press("rotola"); await _attendi(5); Input.action_release("rotola")
	await _attendi(5)
	_verifica("nel cunicolo resta in forma raccolta", nives.raccolta, nives.raccolta)
	await _tieni(["rotola", "destra"], 60)

	# Discesa dalla duna: la sfera accelera oltre la velocità di sola spinta
	await _metti(Vector3(13, 0.05, 0))
	Input.action_press("rotola"); Input.action_press("destra")
	var v_max := 0.0
	for i in 100:
		await physics_frame
		v_max = maxf(v_max, nives.velocity.length())
	Input.action_release("rotola"); Input.action_release("destra")
	_verifica("in discesa supera la velocità massima di spinta (18)", v_max > 19.0, v_max)

	# Slancio: dalla duna al fossato, atterrando oltre x 74
	await _metti(Vector3(10, 0.05, 0))
	Input.action_press("rotola"); Input.action_press("destra")
	var v_rampa := 0.0
	for i in 240:
		await physics_frame
		if nives.global_position.x < 62.0:
			v_rampa = nives.velocity.length()
		if nives.global_position.x > 76.0 and nives.is_on_floor():
			break
	Input.action_release("rotola"); Input.action_release("destra")
	await _attendi(20)
	_verifica("con lo slancio si supera il fossato (vel. in rampa %.1f)" % v_rampa, nives.global_position.x > 74.0 and nives.global_position.y > -4.0, nives.global_position)

	# In piedi, il fossato non si supera nemmeno con salto e balzo
	await _metti(Vector3(55, -5.95, 0))
	Input.action_press("destra")
	await _attendi(55)
	Input.action_press("salto")
	await _attendi(22)
	Input.action_release("salto"); await _attendi(1)
	Input.action_press("su"); Input.action_press("salto"); await _attendi(2); Input.action_release("salto"); Input.action_release("su")
	await _attendi(90)
	Input.action_release("destra")
	_verifica("in piedi si cade nel fossato", nives.global_position.y < -8.0 or nives.global_position.x < 62, nives.global_position)

	# Scivolata e salto dal muro, nel pozzo
	await _metti(Vector3(95.4, 5.0, 0))
	Input.action_press("destra")
	await _attendi(20)
	var vs = nives.velocity.y
	_verifica("scivolata sulla parete rallenta la caduta", vs > -3.5 and vs < 0.0, vs)
	Input.action_press("salto"); await _attendi(2); Input.action_release("salto")
	Input.action_release("destra")
	_verifica("salto dal muro spinge dall'altra parte", nives.velocity.x < -5.0 and nives.velocity.y > 5.0, nives.velocity)
	await _attendi(60)

	# Risalita del pozzo con salti da un muro all'altro (fino al bordo, y 9)
	await _metti(Vector3(94.8, -3.15, 0))
	var lato := "destra"
	var y_top := -10.0
	Input.action_press(lato)
	Input.action_press("salto"); await _attendi(3); Input.action_release("salto")
	for i in 900:
		await physics_frame
		y_top = maxf(y_top, nives.global_position.y)
		# Appena tocca il muro verso cui spinge, salta e cambia lato.
		if nives._muro_dir != 0 and nives.velocity.y < 4.0:
			Input.action_press("salto"); await _attendi(2); Input.action_release("salto")
			Input.action_release(lato)
			lato = "sinistra" if lato == "destra" else "destra"
			Input.action_press(lato)
		if y_top > 9.5:
			break
	Input.action_release(lato)
	_verifica("rimbalzando tra i muri si sale oltre y 8", y_top > 8.0, y_top)

	# Colpo a terra sul sale incrinato
	await _metti(Vector3(102.5, 12.0, 0))
	var fragili := get_nodes_in_group("fragile").size()
	Input.action_press("rotola"); await _attendi(3)
	Input.action_press("giu"); await _attendi(2); Input.action_release("giu")
	await _attendi(80)
	Input.action_release("rotola")
	_verifica("il colpo a terra sfonda il pavimento", get_nodes_in_group("fragile").size() < fragili and nives.global_position.y < 0.0, nives.global_position)

	# Mina contro il muro incrinato
	await _metti(Vector3(111.2, -3.15, 0))
	fragili = get_nodes_in_group("fragile").size()
	Input.action_press("rotola"); await _attendi(3)
	Input.action_press("sparo"); await _attendi(2); Input.action_release("sparo")
	await _attendi(150)
	Input.action_release("rotola")
	_verifica("la mina apre il muro incrinato", get_nodes_in_group("fragile").size() < fragili, fragili)

	# Rimbalzo sulla parete a piena velocità
	await _metti(Vector3(-4, 0.05, 0))
	Input.action_press("rotola"); Input.action_press("sinistra")
	var rimbalzato := false
	for i in 90:
		await physics_frame
		if nives.velocity.x > 5.0:
			rimbalzato = true
			break
	Input.action_release("rotola"); Input.action_release("sinistra")
	_verifica("a piena velocità la sfera rimbalza sul muro", rimbalzato, nives.velocity)

	# Immunità al contatto: travolgere il bersaglio rotolando
	await _metti(Vector3(36.5, -5.95, 0))
	var colpi = nives.colpi_subiti
	prima = nives.bersagli_abbattuti
	await _tieni(["rotola", "destra"], 30)
	_verifica("rotolando si abbatte il bersaglio senza danno", nives.bersagli_abbattuti > prima and nives.colpi_subiti == colpi, [nives.bersagli_abbattuti, nives.colpi_subiti])


# --- Utilità ---

func _metti(p: Vector3) -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)
	await _attendi(2)
	if nives.raccolta and nives.puo_alzarsi():
		nives._alzati()
	nives.global_position = p
	nives.velocity = Vector3.ZERO
	nives.velocita_rotola = 0.0
	nives.punto_ripartenza = p
	await _attendi(4)


func _tieni(azioni: Array, frame: int) -> void:
	for a in azioni:
		Input.action_press(a)
	await _attendi(frame)
	for a in azioni:
		Input.action_release(a)


func _salto_misura(frame_premuto: int) -> float:
	var y0 = nives.global_position.y
	var ym: float = y0
	Input.action_press("salto")
	for i in 70:
		if i == frame_premuto:
			Input.action_release("salto")
		await physics_frame
		ym = maxf(ym, nives.global_position.y)
	Input.action_release("salto")
	await _attendi(30)
	return ym - y0


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
