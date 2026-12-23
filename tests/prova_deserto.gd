extends SceneTree
## Prove delle parti comuni del bioma D: vetro e sabbia, raffiche, nemici comuni, Folgore, folgoriti.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_deserto.gd

const U := 29.0
var falliti := 0
var liv: Node2D
var nives: CharacterBody2D
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://tests/campo_deserto.gd").new()
	root.add_child(liv)
	await _attendi(5)
	nives = liv.nives
	var r = liv.raffiche
	r.ferme = true

	# --- vetro e sabbia ---
	var sabbia := await _frenata(-10, 0)
	var vetro := await _frenata(24, 0)
	_verifica("sulla sabbia ci si ferma subito", sabbia < 0.7, sabbia)
	_verifica("sul vetro si scivola per 1,5-4 unità", vetro > 1.5 and vetro < 4.0, vetro)
	await _porta(66, 2.4)
	await _attendi(60)
	_verifica("ferma su un pendio di vetro, scivola a valle", P().x < 64.5, P())
	var c = liv._chiazza(Vector2(-5, 0), 4.0)
	await _porta(-5, 0)
	_verifica("una chiazza sulla sabbia fa scivolare", nives.sul_vetro)
	c.queue_free()
	await _attendi(3)
	_verifica("tolta la chiazza, la sabbia torna a tenere", not nives.sul_vetro)

	# --- raffiche ---
	r.ferme = false
	var spinta_vetro := await _raffica(25, 0)
	var spinta_riparo := await _raffica(40, 0)
	r.zone.append([-19.0, 19.0, 1.0])
	var spinta_sabbia := await _raffica(-10, 0)
	_verifica("la raffica trascina sul vetro", spinta_vetro > 5.0, spinta_vetro)
	_verifica("dietro l'onda di vetro non si sente", absf(spinta_riparo) < 0.3, spinta_riparo)
	_verifica("sulla sabbia opaca quasi non si sente", spinta_sabbia < 4.0 and spinta_sabbia < spinta_vetro * 0.4, spinta_sabbia)
	r.zone.pop_back()
	r.ferme = true
	r.comanda(-1.0, 1.0, 0.5)
	await _porta(-5, 0)
	await _attendi(60)
	_verifica("un boss può comandare il vento", nives.vento < 0.0 and r.intensita > 0.5, nives.vento)
	r.smetti()
	await _attendi(60)
	_verifica("e farlo smettere", nives.vento == 0.0, nives.vento)

	# --- nemici ---
	var s = _creatura("stercorario")
	nives._invulnerabile = 9999.0
	await _porta(105, 4)
	await _attendi(5)
	s._scudo.colpisci(3)
	_verifica("la sfera para i colpi", s.vita == 5 and s.ha_sfera(), s.vita)
	s.verso = -1
	s._gira()
	var visti := {}
	var sfera = null
	for i in 300:
		visti[s.stato()] = true
		if sfera == null and get_nodes_in_group("sfera_vetro").size() > 0:
			sfera = get_nodes_in_group("sfera_vetro")[0]
			break
		await physics_frame
	_verifica("lo stercorario si impunta e calcia la sfera", visti.has("calcio") and sfera != null, visti.keys())
	await _attendi(30)
	_verifica("senza sfera cammina ed è indifeso", s.stato() == "cammina" and not s.ha_sfera(), s.stato())
	await _attendi(500)
	_verifica("la sfera non resta in giro per sempre", get_nodes_in_group("sfera_vetro").is_empty())
	var l = _creatura("locusta")
	visti = {}
	await _porta(116, 4)
	for i in 240:
		visti[l.stato()] = true
		await physics_frame
	_verifica("la locusta si raccoglie e salta", visti.has("carica") and visti.has("salta") and visti.has("ferma"), visti.keys())
	r.comanda(1.0)
	visti = {}
	for i in 90:
		visti[l.stato()] = true
		await physics_frame
	_verifica("con la raffica la locusta vola via col vento", visti.has("vola"), visti.keys())
	r.smetti()
	await _attendi(200)
	_verifica("finito il vento, torna a terra", l.stato() != "vola" and l.stato() != "plana", l.stato())
	l.queue_free()
	_verifica("la sfera calciata ha travolto il geco sulla sua strada", _creatura("geco") == null)
	var g = liv._del_deserto("geco", Vector2(106, 4))
	await _porta(g.position.x / U - 3.4, 4)
	nives._invulnerabile = 0.0
	Partita.energia = 50.0
	visti = {}
	for i in 110:
		visti[g.stato()] = true
		await physics_frame
	_verifica("il geco si rivela e colpisce da lontano", visti.has("rivelato") and visti.has("lingua") and Partita.energia < 50.0, [visti.keys(), Partita.energia])

	# --- Folgore ---
	for a in get_nodes_in_group("creatura"):
		a.queue_free()
	await _attendi(3)
	var in_fila := []
	for x in [100.0, 102.5, 105.0, 107.5]:
		var q = liv._del_deserto("geco", Vector2(x, 4))
		q.process_mode = Node.PROCESS_MODE_DISABLED
		in_fila.append(q)
	Partita.armi_possedute = ["rosa", "dischi", "folgore"]
	Partita.arma = "folgore"
	nives._invulnerabile = 9999.0
	await _porta(96, 4)
	Input.action_press("sparo")
	await _attendi(3)
	Input.action_release("sparo")
	_verifica("la Folgore salta su tre bersagli, non su quattro", in_fila.map(func(q): return q.vita) == [0, 1, 2, 4] or in_fila.map(func(q): return q.vita < 4) == [true, true, true, false], in_fila.map(func(q): return q.vita))
	var seg = get_nodes_in_group("segreto")[0]
	_verifica("il segreto dietro la porta conta ma non si vede", Partita.segreti_totali == 1 and not seg.visible, Partita.segreti_totali)
	await _attendi(30)
	await _porta(-11, 0)
	nives.verso = -1
	Input.action_press("sinistra")
	await _attendi(2)
	Input.action_release("sinistra")
	Input.action_press("sparo")
	await _attendi(3)
	Input.action_release("sparo")
	await _attendi(60)
	_verifica("la Folgore riaccende la folgorite e la porta si apre", get_nodes_in_group("folgorite")[0].accesa_ora and seg.visible, P())
	Partita.energia = 50.0
	Input.action_press("sinistra")
	await _attendi(60)
	Input.action_release("sinistra")
	_verifica("lo scrigno dietro la porta si prende", Partita.segreti_livello.has("campo_porta"), P())
	_verifica("il primo segreto dà un pezzo della Folgore a chi non l'ha", Partita.pezzi.get("folgore", 0) == 1, Partita.pezzi)

	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "NO", falliti])
	quit(1 if falliti > 0 else 0)


## Corre per un secondo, lascia i tasti e misura quanta strada fa prima di fermarsi.
func _frenata(x: float, y: float) -> float:
	await _porta(x, y)
	Input.action_press("destra")
	await _attendi(60)
	Input.action_release("destra")
	var da := P().x
	await _attendi(120)
	return P().x - da


## Sta ferma per una raffica intera e misura di quanto è stata spinta.
func _raffica(x: float, y: float) -> float:
	await _porta(x, y)
	liv.raffiche._t = liv.raffiche.calma + liv.raffiche.preavviso - 0.05
	var da := P().x
	await _attendi(int(60 * 3.0))
	return P().x - da


func _creatura(specie: String):
	for c in get_nodes_in_group("creatura"):
		if c.specie == specie:
			return c
	return null


func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _porta(x: float, y: float) -> void:
	nives.global_position = Vector2(x * U, -y * U - 1)
	nives.velocity = Vector2.ZERO
	nives.verso = 1
	nives.punto_ripartenza = nives.global_position
	await _attendi(10)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, dato = null) -> void:
	if not ok:
		falliti += 1
	print(("  ok   " if ok else "  NO   ") + nome + ("" if ok else "   -> " + str(dato)))
