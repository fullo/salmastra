extends SceneTree
## Prove del Paguro della Lente: le tre fasi, i punti deboli, i ripari e il colpo finale.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_boss.gd

const U := 29.0
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	liv = load("res://scenes/stage_boss_a.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	await _prove()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _prove() -> void:
	Partita.nuova_partita()
	# sul pianerottolo, poi dentro la lanterna
	await _metti(Vector2(708, 23.1))
	_verifica("prima della porta il paguro non c'è", liv.boss == null, liv.boss)
	await _vai_a(717.0)
	var b: Node2D = liv.boss
	_verifica("entrando nella lanterna compare il paguro", b != null and b.fase == 1, b)
	_verifica("il cancello si chiude alle spalle", is_instance_valid(liv._cancello), liv._cancello)
	_verifica("la barra del boss è nell'interfaccia", liv.hud.boss == b, liv.hud.boss)
	await _attendi(60)
	var limite_sx: int = liv.camera.limit_left
	_verifica("la telecamera resta dentro l'arena", limite_sx > 700 * U, limite_sx)

	# --- Fase 1 ---
	await _attendi(40)
	var v0: int = b.vita
	b.ferisci(5, "lente")
	_verifica("a lente chiusa i colpi vengono parati", b.vita == v0, b.vita)
	# mortai: la lente si apre e cadono ombre
	await _prossima(b, "mortai")
	await _attendi(30)
	_verifica("durante i mortai la lente è aperta", b.lente_aperta, b.stato)
	await _attendi(20)
	_verifica("i mortai lasciano ombre a terra", _conta_classe("Ombra") >= 1, _conta_classe("Ombra"))
	v0 = b.vita
	b.ferisci(5, "lente")
	_verifica("la lente aperta subisce il colpo", b.vita < v0, b.vita)
	await _fino_a_stato(b, "attesa", 400)
	# carica: Nives lontana, il paguro si schianta contro la parete e resta stordito
	nives._invulnerabile = 999.0
	await _metti(Vector2(716, 23.1))
	await _prossima(b, "carica")
	await _fino_a_stato(b, "stordito", 400)
	_verifica("dopo la carica il paguro è stordito", b.stato == "stordito" and b.corpo_vulnerabile, b.stato)
	_verifica("la prima carica suggerisce di passarle attraverso a sfera", b._carica_spiegata and "sfera" in liv.hud._avviso.text, liv.hud._avviso.text)
	# addosso al paguro stordito (per esempio contro la parete) non si prende danno
	var c0: int = nives.colpi_subiti
	nives._invulnerabile = 0.0
	nives.global_position = b.global_position + Vector2(0, -2)
	nives.velocity = Vector2.ZERO
	await _attendi(30)
	_verifica("il paguro stordito non fa male al contatto", nives.colpi_subiti == c0 and b.stato == "stordito", nives.colpi_subiti - c0)
	nives._invulnerabile = 999.0
	# Nives si allontana di qualche passo e gli spara addosso (Rosa di schegge, livello massimo)
	var bx: float = b.global_position.x / U
	await _metti(Vector2(bx + (6.0 if bx < 726.0 else -6.0), 23.1))
	Partita.arma = "rosa"
	Partita.livelli_armi["rosa"] = 5
	var lato := "destra" if b.global_position.x > nives.global_position.x else "sinistra"
	v0 = b.vita
	Input.action_press(lato); await _attendi(2); Input.action_release(lato)
	Input.action_press("sparo")
	await _attendi(70)
	Input.action_release("sparo")
	_verifica("da stordito il corpo si colpisce sparando", b.vita < v0, "%d -> %d" % [v0, b.vita])
	await _fino_a_stato(b, "attesa", 400)
	# chela radente: rotolando si passa sotto, in piedi si viene colpiti
	await _fino_a_stato(b, "attesa", 400)
	_pulisci()
	Partita.energia = 100.0
	nives._invulnerabile = 0.0
	await _metti(Vector2(716, 23.1))
	Input.action_press("rotola")
	await _attendi(10)
	var e0: float = Partita.energia
	await _prossima(b, "chela")
	await _attendi(220)
	_verifica("rotolando si passa sotto la chela", Partita.energia == e0, Partita.energia)
	Input.action_release("rotola")
	await _fino_a_stato(b, "attesa", 400)
	_pulisci()
	await _metti(Vector2(716, 23.1))
	nives._invulnerabile = 0.0
	e0 = Partita.energia
	await _prossima(b, "chela")
	await _attendi(220)
	_verifica("in piedi la chela colpisce", Partita.energia < e0, Partita.energia)
	await _fino_a_stato(b, "attesa", 400)

	# --- Fase 2 ---
	Partita.energia = 100.0
	b.vita = 1
	b.lente_aperta = true
	b.ferisci(5, "lente")
	_verifica("finita la fase 1 il paguro passa alla fase 2", b.fase == 2, b.fase)
	_verifica("nella fase 2 c'è la tempesta", liv.tempesta.attiva, liv.tempesta.attiva)
	_verifica("il livello ricorda la fase raggiunta", liv.fase_boss == 2, liv.fase_boss)
	nives._invulnerabile = 999.0
	await _fino_a_stato(b, "attesa", 300)
	await _prossima(b, "pugno")
	await _attendi(90)
	var ancora: Node = null
	for n in root.find_children("*", "Area2D", true, false):
		if n.get("parte") == "ancora":
			ancora = n
	_verifica("il pugno lascia l'ancora piantata", ancora != null, ancora)
	v0 = b.vita
	if ancora:
		ancora.colpisci(3)
	_verifica("l'ancora piantata si colpisce", b.vita < v0, b.vita)
	await _fino_a_stato(b, "attesa", 400)
	# falene senza Torcia: puntano su Nives e il paguro non si fa nulla
	nives._invulnerabile = 0.0
	Partita.energia = 100.0
	Partita.arma = "rosa"
	v0 = b.vita
	await _prossima(b, "falene")
	await _attendi(240)
	_verifica("senza Torcia le falene attaccano Nives", Partita.energia < 100.0 and b.vita == v0, [Partita.energia, b.vita])
	var falene_boss: Array = get_nodes_in_group("creatura").filter(func(n): return n.get("boss") != null and n.vita > 0)
	for f in falene_boss:
		f.colpisci(4)
	await _attendi(2)
	_verifica("senza Torcia le falene si abbattono con le altre armi", falene_boss.size() > 0 and falene_boss.all(func(f): return not is_instance_valid(f) or f.vita <= 0), falene_boss.size())
	_verifica("mentre le falene volano la lente è scoperta", b.lente_aperta or b.stato != "falene", [b.lente_aperta, b.stato])
	await _fino_a_stato(b, "attesa", 400)
	_pulisci_falene()
	# falene con la Torcia puntata sulla lente: la seguono e scoppiano sulla lente
	nives._invulnerabile = 999.0
	Partita.arma = "fascio"
	Partita.lanterna = Partita.lanterna_max
	var lente2: Vector2 = b.lente_globale() / U * Vector2(1, -1)
	var alto: float = lente2.y - (23.0 + 1.0)
	await _metti(Vector2(lente2.x - alto, 23.1))
	v0 = b.vita
	await _prossima(b, "falene")
	Input.action_press("mira_ferma"); Input.action_press("destra"); Input.action_press("su"); Input.action_press("sparo")
	await _attendi(240)
	_rilascia()
	_verifica("con la Torcia sulla lente le falene feriscono il paguro", b.vita < v0, "%d -> %d" % [v0, b.vita])
	await _fino_a_stato(b, "attesa", 400)

	# --- Fase 3 ---
	b.vita = 1
	b.ferisci(5, "ancora")
	_verifica("finita la fase 2 il guscio si spacca (fase 3)", b.fase == 3, b.fase)
	_verifica("la tempesta finisce", not liv.tempesta.attiva, liv.tempesta.attiva)
	await _attendi(90)
	_verifica("cadono due pilastri", liv._pilastri.size() == 2, liv._pilastri.size())
	await _fino_a_stato(b, "aggrappato", 600)
	_verifica("il paguro sale sulla parete", b.stato == "aggrappato" and b.position.y < b.suolo - 2.0 * U, b.position)
	# raggio: dietro il pilastro si è al riparo
	nives._invulnerabile = 0.0
	Partita.energia = 100.0
	await _metti(Vector2(liv.ARENA_X0 + 13.0, 23.1))
	await _prossima(b, "raggio")
	await _fino_a_stato(b, "fragile", 400)
	_verifica("dietro il pilastro il raggio non colpisce", Partita.energia == 100.0, Partita.energia)
	_verifica("dopo il raggio la lente è fragile", b.lente_aperta, b.stato)
	v0 = b.vita
	b.ferisci(5, "lente")
	_verifica("la lente fragile subisce il doppio", v0 - b.vita == 10, v0 - b.vita)
	# finita la finestra, il paguro salta sull'altro cornicione appeso alla corda
	var lato0: float = b._lato
	await _fino_a_stato(b, "corda", 400)
	_verifica("il paguro si appende alla corda al centro", b.stato == "corda" and liv.corda.presa, b.stato)
	await _fino_a_stato(b, "aggrappato", 400)
	_verifica("e atterra sul cornicione opposto", b._lato == -lato0 and b.position.y < b.suolo - 4.0 * U, [b._lato, b.position / U])
	# allo scoperto: dalla parte del paguro, oltre il pilastro più vicino a lui
	await _metti(Vector2(liv.ARENA_X1 - 7.0 if b._lato > 0.0 else liv.ARENA_X0 + 5.0, 23.1))
	nives._invulnerabile = 0.0
	await _prossima(b, "raggio")
	await _fino_a_stato(b, "fragile", 400)
	_verifica("allo scoperto il raggio colpisce", Partita.energia < 100.0, Partita.energia)

	# --- Colpo finale ---
	Partita.energia = 100.0
	nives._invulnerabile = 999.0
	b.vita = 1
	b.lente_aperta = true
	b.ferisci(5, "lente")
	await _fino_a_stato(b, "appiglio", 300)
	_verifica("a vita finita il paguro cade a terra", b.stato == "appiglio", b.stato)
	b.ferisci(50, "lente")
	_verifica("nell'ultimo appiglio gli spari non bastano", not b._vinto, b._vinto)
	_verifica("appena caduto l'aiuto non c'è ancora", b._guida == null, b._t)
	for i in 2:
		await _attendi(5)
		b.ferisci(50, "lente")
	await _attendi(3)
	_verifica("dopo tre spari a vuoto compaiono ombra e scritta", b._guida != null and liv.hud._consiglio.text == root.get_node("/root/Comandi").adatta(b.AIUTO_FINALE), liv.hud._consiglio.text)
	_verifica("gli spari a vuoto non tolgono vita al paguro", b.vita == 1 and not b._vinto, b.vita)
	# la mina posata esattamente dove la posa l'ombra arriva alla lente
	var punto := Vector2(b.lente_globale().x - b._lato * 2.2 * U + b._lato * 0.6 * U, b.suolo - 8)
	_verifica("la mina dell'ombra arriva alla lente", punto.distance_to(b.lente_globale()) < 2.6 * U + 0.8 * U, punto.distance_to(b.lente_globale()) / U)
	var lente: Vector2 = b.lente_globale()
	await _metti(Vector2(lente.x / U, -lente.y / U + 2.5))
	await _colpo_a_terra()
	_verifica("il colpo a terra sulla lente sconfigge il paguro", b._vinto, b.stato)
	for i in 600:
		if Partita.stato == Partita.Stato.VINTO:
			break
		await physics_frame
	_verifica("il faro si riaccende e il livello è superato", Partita.stato == Partita.Stato.VINTO, Partita.stato)

	# --- Vita persa durante lo scontro ---
	liv.vinto = false
	liv.combattimento = false
	liv.fase_boss = 1
	if is_instance_valid(liv.boss):
		liv.boss.queue_free()
	liv.boss = null
	Partita.nuova_partita()
	Partita.stato = Partita.Stato.GIOCO
	await _metti(Vector2(716.5, 23.1))
	await _vai_a(717.0)
	await _attendi(5)
	b = liv.boss
	await _fino_a_stato(b, "attesa", 300)
	b.vita = 1
	b.lente_aperta = true
	b.ferisci(5, "lente")
	await _attendi(10)
	Partita.vita_persa.emit()
	await _attendi(5)
	_verifica("dopo una vita persa l'arena si riapre", liv.boss == null and not is_instance_valid(liv._cancello), liv.boss)
	await _attendi(60)
	await _metti(Vector2(716.5, 23.1))
	await _vai_a(717.0)
	await _attendi(5)
	_verifica("rientrando il paguro riprende dalla fase raggiunta", liv.boss != null and liv.boss.fase == 2, liv.boss.fase if liv.boss else 0)


## Forza la prossima mossa del paguro.
func _prossima(b: Node, mossa: String) -> void:
	await _fino_a_stato(b, "attesa", 600, ["aggrappato"])
	_pulisci()
	Partita.energia = 100.0  # più del massimo: qui si provano le mosse, non la resistenza
	var mosse: Array
	match b.fase:
		1: mosse = ["carica", "mortai", "chela", "mortai"]
		2: mosse = ["pugno", "falene", "pugno", "onda"]
		_: mosse = ["raggio", "detriti", "raggio"]
	b._mossa = mosse.find(mossa)
	b._attesa = 0.0
	await _attendi(3)


func _fino_a_stato(b: Node, s: String, frame: int, anche := []) -> void:
	for i in frame:
		if b.stato == s or b.stato in anche:
			return
		await physics_frame


func _pulisci_falene() -> void:
	for c in get_nodes_in_group("creatura"):
		if c.get("boss") != null:
			c.queue_free()


func _rilascia() -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)


## Toglie di mezzo i proiettili rimasti, perché ogni prova parta pulita.
func _pulisci() -> void:
	for n in get_nodes_in_group("proiettile_nemico"):
		n.queue_free()


func _conta_classe(_nome: String) -> int:
	var n := 0
	for c in liv.get_children():
		if c.has_method("_pianta_ancora"):
			n += 1
	return n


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
