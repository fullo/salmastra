extends SceneTree
## Prove dell'Agarico Vecchio, boss intermedio del livello 2 della grotta («Il Bosco Pallido»).
##   godot --headless --path . --fixed-fps 60 -s tests/prova_c_boss2.gd
## Con SFIDA=n gioca invece lo scontro vero col seme n e un giocatore simulato (PROFILO=medio, il
## predefinito, negato o esperto) e scrive com'è andata: serve a tarare la difficoltà.

const U := 29.0
## reazione: secondi prima di accorgersi di un pericolo; schivata: probabilità di evitarlo;
## mira: probabilità di sparare nella direzione giusta; capisce: secondi prima di aver capito il punto debole.
const PROFILI := {
	"negato": {"reazione": 0.45, "schivata": 0.25, "mira": 0.6, "capisce": 60.0},
	"medio": {"reazione": 0.28, "schivata": 0.65, "mira": 0.8, "capisce": 15.0},
	"esperto": {"reazione": 0.15, "schivata": 0.92, "mira": 0.95, "capisce": 0.0},
}
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	var seme := OS.get_environment("SFIDA")
	seed(int(seme) if seme != "" else 1)
	liv = load("res://scenes/c_livello2.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	for c in liv.get_children():
		if c.is_in_group("creatura") or c.is_in_group("nube") or c.has_method("_soffia"):
			c.process_mode = Node.PROCESS_MODE_DISABLED
	if seme != "":
		await _sfida()
		quit()
		return
	await _prove()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _prove() -> void:
	await _entra()
	var b: Node2D = liv.boss
	_verifica("entrando nella radura il passaggio si chiude e arriva l'Agarico Vecchio", liv.combattimento and is_instance_valid(b), liv.combattimento)
	# un giro completo di mosse, senza farsi male
	var visti := {}
	var dentro := true
	var prole := 0
	var semi := 0
	for i in 60 * 40:
		_intoccabile()
		await physics_frame
		visti[b.stato] = true
		dentro = dentro and b.position.x > (liv.ARENA_X0 + 5.0) * U and b.position.x < (liv.ARENA_X1 - 5.0) * U
		var vive := 0
		for n in get_nodes_in_group("agarico_prole"):
			if n.get("specie") == "vescia" and n.attivo:
				vive += 1
		prole = maxi(prole, vive)
		for n in get_nodes_in_group("proiettile_nemico"):
			if n.get("ritardo") != null:
				semi += 1
		if visti.has("ansima") and visti.has("schianto_giu") and visti.has("pioggia") and prole > 1:
			break
	_verifica("soffia, batte il cappello e fa piovere semi", visti.has("soffio") and visti.has("schianto_giu") and semi > 0, visti.keys())
	_verifica("dallo schianto nascono vesce, mai più di due", prole > 0 and prole <= 2, prole)
	_verifica("resta lontano dalle pareti: non può inchiodare Nives", dentro, b.position.x / U)
	# a cappello calato para, a cappello alzato le lamelle si feriscono
	await _fino_a_stato(b, "cammina")
	var v0: int = b.vita
	b._lamelle.colpisci(5)
	b._corpo.colpisci(5)
	_verifica("a cappello calato para tutto", b.vita == v0, b.vita)
	await _fino_a_stato(b, "ansima")
	b._corpo.colpisci(5)
	_verifica("a cappello alzato il gambo para ancora", b.vita == v0, b.vita)
	b._lamelle.colpisci(5)
	_verifica("a cappello alzato le lamelle si feriscono", b.vita == v0 - 5, b.vita)
	# da terra, con la mira in diagonale, i colpi arrivano alle lamelle
	await _fino_a_stato(b, "pausa")
	await _fino_a_stato(b, "ansima")
	v0 = b.vita
	nives.global_position = Vector2(b.position.x - 3.2 * U, b.suolo)
	nives.velocity = Vector2.ZERO
	for a in ["mira_ferma", "destra", "su", "sparo"]:
		Input.action_press(a)
	for i in 50:
		_intoccabile()
		await physics_frame
	_rilascia()
	_verifica("la Rosa sparata in diagonale da terra arriva alle lamelle", b.vita < v0 - 3, [v0, b.vita])
	# le onde dello schianto si saltano, da fermi colpiscono
	for salta in [false, true]:
		await _fino_a_stato(b, "schianto_cala")
		nives.global_position = Vector2(b.position.x + b.verso * 7.0 * U, b.suolo)
		nives.global_position.x = clampf(nives.global_position.x, (liv.ARENA_X0 + 0.6) * U, (liv.ARENA_X1 - 0.6) * U)
		nives.velocity = Vector2.ZERO
		await _attendi(3)
		nives._invulnerabile = 0.0
		var colpi: int = nives.colpi_subiti
		for i in 100:
			await physics_frame
			for o in get_nodes_in_group("proiettile_nemico"):
				if o.get("verso") != null and signf(o.verso) == signf(nives.global_position.x - o.global_position.x) and absf(o.global_position.x - nives.global_position.x) < 1.7 * U and salta:
					Input.action_press("salto")
		_rilascia()
		if salta:
			_verifica("saltando, l'onda passa sotto", nives.colpi_subiti == colpi, nives.colpi_subiti - colpi)
		else:
			_verifica("da fermi l'onda colpisce", nives.colpi_subiti > colpi, nives.colpi_subiti - colpi)
	# una vescia che gli scoppia addosso lo fa tossire
	await _fino_a_stato(b, "cammina")
	b.spore_addosso(b.global_position)
	await _attendi(3)
	_verifica("una vescia addosso gli fa alzare il cappello", b.stato == "tosse" and b.aperto, b.stato)
	# finite le vite lo scontro si azzera, e rientrando ricomincia
	nives._invulnerabile = 0.0
	Partita.vite = 1
	Partita.danno(999.0)
	await _attendi(10)
	Partita.continua()
	paused = false
	nives.riparti()
	_verifica("finite le vite lo scontro si azzera", not liv.combattimento and liv.boss == null, liv.combattimento)
	await _entra()
	b = liv.boss
	_verifica("rientrando l'Agarico torna con tutta la vita", liv.combattimento and b.vita == b.vita_max, liv.combattimento)
	await _fino_a_stato(b, "ansima")
	b.vita = 2
	b._lamelle.colpisci(3)
	for i in 500:
		await physics_frame
		if Partita.stato == Partita.Stato.VINTO:
			break
	_verifica("sconfitto l'Agarico, il livello è superato", Partita.stato == Partita.Stato.VINTO, Partita.stato)


# --- Lo scontro vero, col giocatore simulato ----------------------------------------------------

var _decisi := {}  # pericolo -> [istante in cui è stato visto, lo schiva?]
var _orologio := 0.0

func _sfida() -> void:
	var nome := OS.get_environment("PROFILO") if OS.get_environment("PROFILO") != "" else "medio"
	var prof: Dictionary = PROFILI[nome]
	Partita.vite = 99
	var tentativi := 1
	var inizio := 0.0
	var tot := 0.0
	var fonti := {}
	var limite := float(OS.get_environment("LIMITE")) if OS.has_environment("LIMITE") else 420.0
	preload("res://tests/corredo.gd").metti(Partita)
	Partita.vite = 99
	await _entra()
	while _orologio < limite:
		await physics_frame
		_orologio += 1.0 / 60.0
		if Partita.stato == Partita.Stato.VINTO or liv.vinto:
			print("SFIDA %s seme %s: vinto al tentativo %d, ultimo scontro %.0f s, in tutto %.0f s, vite perse %d, energia %.0f, colpi da %s" % [nome, OS.get_environment("SFIDA"), tentativi, _orologio - inizio, _orologio, 99 - Partita.vite, Partita.energia, fonti])
			return
		if not liv.combattimento:
			tentativi += 1
			_rilascia()
			await _entra()
			inizio = _orologio
			continue
		var c0: int = nives.colpi_subiti
		_gioca(prof)
		if nives.colpi_subiti > tot:
			tot = nives.colpi_subiti
			var s: String = liv.boss.stato
			fonti[s] = fonti.get(s, 0) + 1
	print("SFIDA %s seme %s: non vinto in %.0f s, tentativi %d, vita del boss %d, colpi da %s" % [nome, OS.get_environment("SFIDA"), limite, tentativi, liv.boss.vita if liv.boss else -1, fonti])


## Vero se il pericolo è già stato notato (dopo la reazione) e il giocatore ha deciso di schivarlo.
func _notato(n: Node, prof: Dictionary) -> bool:
	var id := n.get_instance_id()
	if not _decisi.has(id):
		_decisi[id] = [_orologio, randf() < prof["schivata"]]
	return _decisi[id][1] and _orologio - _decisi[id][0] > prof["reazione"]


var _salto_fino := 0.0
var _aperto_da := -1.0
var _mira_giusta := true
var _prossima_mira := 0.0

func _gioca(prof: Dictionary) -> void:
	var b: Node2D = liv.boss
	var p := nives.global_position
	_rilascia_tranne_salto()
	var dx := b.position.x - p.x
	var verso_b := signf(dx) if dx != 0.0 else 1.0
	var vai := 0.0
	var salta := false
	# pericoli
	for n in get_nodes_in_group("agarico_prole") + get_nodes_in_group("proiettile_nemico"):
		if not is_instance_valid(n) or n.is_queued_for_deletion() or not _notato(n, prof):
			continue
		var d: float = n.global_position.x - p.x
		if n.get("ritardo") != null:  # seme
			if absf(d) < 1.0 * U:
				vai = -signf(d) if d != 0.0 else -verso_b
		elif n.get("specie") == "vescia":
			if n.attivo and absf(d) < 2.4 * U:
				vai = -signf(d)
		elif n.get("dura") != null:  # soffio
			if n.attivo and n.velocita.x * d < 0.0 and absf(d) < 2.6 * U and n.global_position.y > b.suolo - 1.6 * U:
				salta = true
		elif n.get("verso") != null:  # onda
			if n.verso * d < 0.0 and absf(d) < 2.0 * U:
				salta = true
	# posto: a tre-quattro unità dal boss, senza farsi schiacciare
	var dist := absf(dx) / U
	if vai == 0.0:
		if b.stato == "schianto_alza" and _notato(b._lamelle, prof) and dist < 4.6 and b.verso == -verso_b:
			vai = -verso_b
		elif dist < 2.4:
			vai = -verso_b
		elif dist > 4.4:
			vai = verso_b
	# contro la parete col boss vicino: gli passa attraverso a sfera
	var al_muro: bool = p.x < (liv.ARENA_X0 + 1.2) * U or p.x > (liv.ARENA_X1 - 1.2) * U
	if vai != 0.0:
		Input.action_press("destra" if vai > 0.0 else "sinistra")
	if dist < 1.9 and al_muro:
		Input.action_press("rotola")
	if salta and nives.is_on_floor():
		_salto_fino = _orologio + 0.33
		Input.action_press("salto")
	if _orologio > _salto_fino:
		Input.action_release("salto")
	# mira e fuoco
	if b.aperto:
		if _aperto_da < 0.0:
			_aperto_da = _orologio
	else:
		_aperto_da = -1.0
	if _orologio > _prossima_mira:
		_prossima_mira = _orologio + 0.4
		_mira_giusta = randf() < prof["mira"] and _orologio > prof["capisce"]
	var vede: bool = b.aperto and _orologio - _aperto_da > prof["reazione"]
	if vede and vai == 0.0 and dist < 5.0:
		Input.action_press("destra" if verso_b > 0.0 else "sinistra")
		Input.action_press("mira_ferma")
		if _mira_giusta:
			Input.action_press("su")
		Input.action_press("sparo")
	elif vai == 0.0 or vai == verso_b:
		nives.verso = int(verso_b)
		Input.action_press("sparo")  # in attesa, tiene pulita la strada


func _rilascia_tranne_salto() -> void:
	for a in ["destra", "sinistra", "su", "giu", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)


# --- Strumenti ------------------------------------------------------------------------------------

func _intoccabile() -> void:
	Partita.energia = Partita.ENERGIA_MAX
	nives._invulnerabile = 99.0


func _entra() -> void:
	_rilascia()
	await _attendi(2)
	nives.global_position = Vector2(328.0 * U, -(liv.ARENA_Y + 0.1) * U)
	nives.velocity = Vector2.ZERO
	nives.punto_ripartenza = nives.global_position
	await _attendi(70)
	Input.action_press("destra")
	for i in 120:
		await physics_frame
		if liv.combattimento:
			break
	Input.action_release("destra")
	await _attendi(5)


func _fino_a_stato(b: Node2D, s: String) -> void:
	for i in 60 * 40:
		if b.stato == s:
			return
		_intoccabile()
		await physics_frame
	print("   (stato %s mai raggiunto)" % s)


func _rilascia() -> void:
	_rilascia_tranne_salto()
	Input.action_release("salto")


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame
	while root.get_node("Partita").stato == 5:  # CADUTA: Nives si accascia, poi riparte dalla lanterna
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
