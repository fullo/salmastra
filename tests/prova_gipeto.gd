extends SceneTree
## Prove del Gipeto delle Frane (stage del boss del bioma B): arena, tre fasi, punti deboli,
## preavvisi, massi, Valanga, colpo finale a sfera e ingresso nella grotta.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_gipeto.gd

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/stage_boss_b.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	await _prove()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _prove() -> void:
	Partita.nuova_partita()
	var gioco: GDScript = load("res://scripts/gioco.gd")
	_verifica("lo stage chiude la sequenza del bioma B", "res://scenes/stage_boss_b.tscn" in gioco.ECOSISTEMI[1], gioco.ECOSISTEMI[1])
	await _metti(Vector2(690, 33.1))
	_verifica("sul sentiero il gipeto non c'è", liv.boss == null, liv.boss)
	await _vai_a(703.0)
	var b: Node2D = liv.boss
	_verifica("entrando nell'arena compare il gipeto, sul nido", b != null and b.fase == 1 and absf(b.position.y - liv.u(0, liv.NIDO).y) < 2.0, b)
	_verifica("il cancello si chiude alle spalle", is_instance_valid(liv._cancello), liv._cancello)
	_verifica("la barra del boss è nell'interfaccia", liv.hud.boss == b, liv.hud.boss)
	# il pavimento sta ben sopra la barra del boss (in basso nello schermo): i segnali a terra si vedono
	var sotto: float = liv.camera.limit_bottom - liv.quota(714.0 * U)
	_verifica("fra il pavimento e il fondo dello schermo ci sono almeno 50 pixel", sotto >= 50.0, sotto)
	nives._invulnerabile = 999.0
	await _metti(Vector2(710, 30.1))
	await _attendi(80)

	# --- Fase 1: massi ---
	var v0: int = b.vita
	b.ferisci(3, "cristallo")
	_verifica("a cristallo coperto i colpi vengono parati", b.vita == v0, b.vita)
	await _prossima(b, "massi")
	await _fino_a_stato(b, "grido", 60)
	_verifica("prima dei massi grida e scopre il cristallo", b.stato == "grido" and b.cristallo_aperto, b.stato)
	await _attendi(5)
	v0 = b.vita
	b.ferisci(3, "cristallo")
	_verifica("il cristallo scoperto subisce il colpo", b.vita < v0, b.vita)
	await _attendi(4)
	await _fino_a_stato(b, "via", 200)
	await _attendi(20)
	var m := _massi()
	_verifica("un masso è segnato sul ripiano lontano da Nives", m.size() == 1 and m[0].global_position.x > 724.0 * U and m[0]._t < m[0].preavviso, m.size())
	await _attendi(140)
	m = _massi()
	_verifica("il masso scende dal pendio verso il centro", m.size() == 1 and m[0]._rotola and m[0]._v.x < -5.0 * U, m[0]._v.x / U if m.size() else -1)
	# in piedi sul percorso: il masso fa male
	nives._invulnerabile = 0.0
	var c0: int = nives.colpi_subiti
	for i in 120:
		await physics_frame
		if nives.colpi_subiti > c0 or _massi().is_empty():
			break
	_verifica("in piedi il masso fa male", nives.colpi_subiti > c0, nives.colpi_subiti - c0)
	nives._invulnerabile = 999.0
	await _fino_a_stato(b, "attesa", 600)
	_pulisci()
	b._attesa = 99.0  # il gipeto aspetta: le prove sui massi restano pulite
	# a sfera il masso si attraversa senza danno
	var prova: Node2D = _nuovo_masso(Vector2(717.0 * U, liv.quota(717.0 * U)), -6.0 * U)
	await _metti(Vector2(712, 30.1))
	Input.action_press("rotola")
	await _attendi(10)
	nives._invulnerabile = 0.0
	c0 = nives.colpi_subiti
	await _attendi(70)
	_verifica("a sfera il masso si attraversa", nives.colpi_subiti == c0, nives.colpi_subiti - c0)
	Input.action_release("rotola")
	await _attendi(10)
	nives._invulnerabile = 999.0
	if is_instance_valid(prova):
		prova.queue_free()
	# la Valanga spacca i massi
	prova = _nuovo_masso(Vector2(720.0 * U, liv.quota(720.0 * U)), 0.0)
	await _attendi(5)
	for i in 2:
		prova.colpisci(3)  # due colpi della Valanga al livello 2
	_verifica("i colpi spaccano il masso", not is_instance_valid(prova) or prova.is_queued_for_deletion(), prova)
	await _attendi(5)

	# --- Fase 1: picchiata ---
	await _prossima(b, "picchiata")
	await _fino_a_stato(b, "mira", 60)
	_verifica("la picchiata ha un segno a terra sotto Nives", is_instance_valid(b._segno) and absf(b._segno.global_position.x - nives.global_position.x) < 10.0, b.stato)
	await _fino_a_stato(b, "piantato", 200)
	_verifica("dopo la picchiata il becco resta piantato col cristallo scoperto", b.stato == "piantato" and b.cristallo_aperto, b.stato)
	nives._invulnerabile = 0.0
	c0 = nives.colpi_subiti
	nives.global_position = b.global_position + Vector2(0, -2)
	nives.velocity = Vector2.ZERO
	await _attendi(30)
	_verifica("piantato non fa male al contatto", nives.colpi_subiti == c0, nives.colpi_subiti - c0)
	nives._invulnerabile = 999.0
	# a qualche passo di distanza, davanti al petto, gli spara addosso
	var bx: float = b.global_position.x / U
	await _metti(Vector2(clampf(bx + b._dir * 5.0, 708.0, 720.0), 30.1))
	Partita.arma = "rosa"
	Partita.livelli_armi["rosa"] = 5
	var lato := "destra" if b.global_position.x > nives.global_position.x else "sinistra"
	v0 = b.vita
	Input.action_press(lato); await _attendi(2); Input.action_release(lato)
	Input.action_press("sparo")
	await _attendi(50)
	Input.action_release("sparo")
	_verifica("piantato, il cristallo si colpisce sparando a distanza", b.vita < v0, "%d -> %d" % [v0, b.vita])
	# da dietro i colpi finiscono sulla schiena e vengono parati
	if b.stato == "piantato":
		await _metti(Vector2(clampf(bx - b._dir * 4.0, 708.0, 720.0), 30.1))
		lato = "destra" if b.global_position.x > nives.global_position.x else "sinistra"
		v0 = b.vita
		Input.action_press(lato); await _attendi(2); Input.action_release(lato)
		Input.action_press("sparo")
		await _attendi(20)
		Input.action_release("sparo")
		_verifica("da dietro la schiena para i colpi", b.vita == v0 or b.stato != "piantato", "%d -> %d" % [v0, b.vita])
	await _fino_a_stato(b, "attesa", 400)
	_verifica("dopo la picchiata torna sul nido", b.stato == "attesa" and absf(b.position.y - liv.u(0, liv.NIDO).y) < 2.0, b.position / U)

	# --- Fase 2 ---
	b.vita = 1
	b.cristallo_aperto = true
	b._ultimo_colpo = {}
	b.ferisci(3, "cristallo")
	_verifica("a vita finita passa alla fase 2, in volo", b.fase == 2 and b._volo, b.fase)
	_verifica("il livello ricorda la fase raggiunta", liv.fase_boss == 2, liv.fase_boss)
	_verifica("il nido crolla", liv.nido.rotto, liv.nido.rotto)
	await _fino_a_stato(b, "volo", 200)
	await _prossima(b, "ventaglio")
	await _fino_a_stato(b, "ventaglio", 120)
	_verifica("prima del ventaglio cinque linee di mira e cristallo scoperto", is_instance_valid(b._segno) and b._segno.direzioni.size() == 5 and b.cristallo_aperto, b.stato)
	await _attendi(66)
	_verifica("il ventaglio lancia cinque penne", _conta_gruppo("proiettile_nemico") >= 5, _conta_gruppo("proiettile_nemico"))
	_pulisci()
	await _prossima(b, "raffica")
	await _fino_a_stato(b, "raffica_avviso", 120)
	_verifica("la raffica è preceduta da strisce di vento", is_instance_valid(b._segno) and b._segno.tipo == "vento", b.stato)
	await _fino_a_stato(b, "raffica", 120)
	await _attendi(30)
	_verifica("la raffica spinge Nives via dal gipeto", signf(nives.vento) == b._dir and absf(nives.vento) > 0.0, nives.vento)
	_verifica("con la raffica arrivano penne a mezz'aria", b._sparati >= 1, b._sparati)
	await _fino_a_stato(b, "volo", 300)
	_verifica("finita la raffica il vento si ferma", nives.vento == 0.0, nives.vento)
	_pulisci()
	await _prossima(b, "presa")
	await _fino_a_stato(b, "presa_mira", 200)
	_verifica("prima di lasciare il masso c'è un'ombra sotto il gipeto", is_instance_valid(b._segno) and b._segno.tipo == "lama", b.stato)
	await _attendi(60)
	_verifica("il masso preso viene lasciato cadere", _massi().size() >= 1, _massi().size())
	await _fino_a_stato(b, "volo", 200)
	_pulisci()

	# --- Fase 3 ---
	b.vita = 1
	b.cristallo_aperto = true
	b._ultimo_colpo = {}
	b.ferisci(3, "cristallo")
	_verifica("a vita finita l'ala si spezza e precipita (fase 3)", b.fase == 3 and b._ala_rotta, b.fase)
	await _fino_a_stato(b, "attesa3", 200)
	_verifica("in fase 3 sta a terra", absf(b.position.y - liv.quota(b.position.x)) < 2.0, b.position.y - liv.quota(b.position.x))
	await _prossima3(b, "martello")
	await _fino_a_stato(b, "piantato3", 120)
	_verifica("la martellata manda due onde lungo il pavimento", _conta_onde() == 2, _conta_onde())
	_verifica("dopo la martellata il cristallo è scoperto", b.cristallo_aperto, b.stato)
	await _fino_a_stato(b, "attesa3", 300)
	_pulisci()
	await _prossima3(b, "frana")
	await _attendi(10)
	var sassi := 0
	for s in liv.get_children():
		if s.get("tipo") == "sasso":
			sassi += 1
	_verifica("il grido fa cadere sassi segnati dal soffitto", sassi >= 3, sassi)
	_verifica("e un masso dal ripiano", _massi().size() >= 1, _massi().size())
	await _fino_a_stato(b, "attesa3", 300)
	_pulisci()
	# la Valanga che rotola fra le zampe lo fa inciampare
	var colpo := Node2D.new()
	colpo.add_to_group("colpo_valanga")
	liv.add_child(colpo)
	colpo.global_position = b.global_position + Vector2(0, -8)
	b._attesa = 5.0
	await _attendi(3)
	_verifica("la Valanga fra le zampe lo fa inciampare, cristallo scoperto", b.stato == "inciampa" and b.cristallo_aperto, b.stato)
	colpo.queue_free()
	await _fino_a_stato(b, "attesa3", 200)

	# --- Sfinito e colpo finale ---
	b.vita = 1
	b.cristallo_aperto = true
	b._ultimo_colpo = {}
	b.ferisci(3, "cristallo")
	_verifica("a vita finita resta sfinito a terra", b.stato == "sfinito", b.stato)
	b.ferisci(3, "cristallo")
	_verifica("sfinito, gli spari non lo abbattono", not b._vinto, b._vinto)
	# rincorsa dal pendio di destra, a sfera
	await _metti(Vector2(726, 33.1))
	Input.action_press("rotola")
	Input.action_press("sinistra")
	for i in 240:
		await physics_frame
		if b._vinto:
			break
	Input.action_release("sinistra")
	Input.action_release("rotola")
	_verifica("travolto a sfera di slancio, il gipeto è sconfitto", b._vinto, b.stato)
	for i in 400:
		await physics_frame
		if liv.grotta_aperta:
			break
	_verifica("la frana davanti alla grotta crolla", liv.grotta_aperta and liv.frana.crollo == 3, liv.frana.crollo)
	if nives.raccolta:
		nives._alzati()
	await _vai_a(714.0)
	await _attendi(200)
	_verifica("Nives entra nella grotta e lo stage è superato", liv.entrata and Partita.stato == Partita.Stato.VINTO, Partita.stato)

	# --- Vita persa: si riprende dalla fase raggiunta ---
	liv.queue_free()
	await _attendi(3)
	Partita.nuova_partita()
	liv = load("res://scenes/stage_boss_b.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	nives._invulnerabile = 999.0
	await _metti(Vector2(708, 30.1))
	await _attendi(120)
	b = liv.boss
	b.vita = 1
	b.cristallo_aperto = true
	b.ferisci(3, "cristallo")
	await _attendi(10)
	Partita.vita_persa.emit()
	await _attendi(10)
	_verifica("dopo una vita persa l'arena si svuota", liv.boss == null and not liv.combattimento, liv.boss)
	await _metti(Vector2(690, 33.1))
	await _attendi(70)
	await _vai_a(703.0)
	_verifica("rientrando il gipeto riprende dalla fase 2", liv.boss != null and liv.boss.fase == 2, liv.boss.fase if liv.boss else 0)
	_verifica("e il nido resta crollato", liv.nido.rotto, liv.nido.rotto)


func _massi() -> Array:
	var r := []
	for n in liv.get_children():
		if n.has_method("_spacca") and not n.is_queued_for_deletion():
			r.append(n)
	return r


func _nuovo_masso(pos: Vector2, v: float) -> Node2D:
	var m = liv.boss.Masso.new()
	m.livello = liv
	m.preavviso = 0.0
	m.spinta = v
	liv.add_child(m)
	m.global_position = pos
	m.in_caduta = true
	return m


func _conta_gruppo(g: String) -> int:
	return get_nodes_in_group(g).filter(func(n): return not n.is_queued_for_deletion()).size()


func _conta_onde() -> int:
	return get_nodes_in_group("proiettile_nemico").filter(func(n): return n.get("aspetto") == "onda" and not n.is_queued_for_deletion()).size()


func _prossima(b: Node, mossa: String) -> void:
	await _fino_a_stato(b, "attesa" if b.fase == 1 else "volo", 600)
	_pulisci()
	var mosse: Array
	match b.fase:
		1: mosse = ["massi", "picchiata", "massi", "picchiata", "picchiata"]
		_: mosse = ["ventaglio", "raffica", "presa", "ventaglio", "presa", "raffica"]
	b._mossa = mosse.find(mossa)
	b._attesa = 0.0
	await _attendi(3)


func _prossima3(b: Node, mossa: String) -> void:
	await _fino_a_stato(b, "attesa3", 600)
	b._mossa = ["balzo", "martello", "balzo", "frana", "martello", "balzo", "frana"].find(mossa)
	b._attesa = 0.0
	await _attendi(3)


func _fino_a_stato(b: Node, s: String, frame: int) -> void:
	for i in frame:
		if b.stato == s:
			return
		await physics_frame


func _pulisci() -> void:
	for n in get_nodes_in_group("proiettile_nemico"):
		n.queue_free()


func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _metti(p: Vector2) -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)
	await _attendi(2)
	if nives.raccolta and nives.puo_alzarsi():
		nives._alzati()
	nives.global_position = Vector2(p.x * U, -p.y * U)
	nives.velocity = Vector2.ZERO
	nives.velocita_rotola = 0.0
	await _attendi(6)


func _vai_a(x: float) -> void:
	var lato := "destra" if x > P().x else "sinistra"
	Input.action_press(lato)
	for i in 600:
		if (lato == "destra" and P().x >= x) or (lato == "sinistra" and P().x <= x):
			break
		await physics_frame
	Input.action_release(lato)
	await _attendi(10)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
