extends SceneTree
## Prove della Talpa della Stella (stage del boss del bioma C): sala, tre fasi, stella, cristalli
## che la ingannano, lame di luce, colpo finale a sfera e uscita nel deserto.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_talpa.gd

const U := 29.0
const TASTI := ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]
var liv: Node2D
var nives: CharacterBody2D
var b: Node2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	await process_frame
	await _apri()
	await _prove()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _apri() -> void:
	Partita.nuova_partita()
	liv = load("res://scenes/stage_boss_c.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives


func _prove() -> void:
	await _attendi(20)
	_verifica("nella galleria la talpa non c'è", liv.boss == null, liv.boss)
	await _vai_a(703.0)
	b = liv.boss
	_verifica("entrando nella sala compare la talpa, sotto il pavimento", b != null and b.fase == 1 and b.stato in ["ingresso", "sotto"], b)
	_verifica("il cancello si chiude alle spalle", is_instance_valid(liv._cancello), liv._cancello)
	_verifica("la barra del boss è nell'interfaccia", liv.hud.boss == b, liv.hud.boss)
	var sotto: float = liv.camera.limit_bottom - liv.quota(0)
	_verifica("fra il pavimento e il fondo dello schermo ci sono almeno 50 pixel", sotto >= 50.0, sotto)
	await _attendi(40)
	Input.action_press("sinistra")
	await _attendi(60)
	Input.action_release("sinistra")
	_verifica("il cancello non si riattraversa", P().x > 699.9, P().x)
	nives._invulnerabile = 9999.0

	# --- Fase 1 ---
	await _metti(712.0)
	await _mossa("emerge")
	await _fino("affiora", 400)
	_verifica("il cumulo raggiunge Nives e si ferma con un segno a terra", b.stato == "affiora" and is_instance_valid(b._segno) and absf(b.position.x / U - P().x) < 1.0, b.position.x / U)
	_verifica("sotto terra non si può colpire", b._cristallo.collision_layer == 0 and b._corpo.collision_layer == 0, b._cristallo.collision_layer)
	nives._invulnerabile = 0.0
	var c0: int = nives.colpi_subiti
	await _fino("emerge", 90)
	await _attendi(2)
	_verifica("chi resta sul segno viene colpito", nives.colpi_subiti == c0 + 1, nives.colpi_subiti - c0)
	await _fino("annusa", 90)
	_verifica("mentre annusa la stella è scoperta", b.cristallo_aperto, b.stato)
	await _metti(b.global_position.x / U + b._dir * 7.0)
	nives._invulnerabile = 0.0
	c0 = nives.colpi_subiti
	var v0: int = b.vita
	await _spara_verso_boss(50)
	_verifica("la stella si colpisce sparando dritto da qualche passo", b.vita < v0, "%d -> %d" % [v0, b.vita])
	nives.global_position.x = b.global_position.x
	await _attendi(10)
	_verifica("mentre annusa il contatto non fa male", nives.colpi_subiti == c0, nives.colpi_subiti - c0)
	nives._invulnerabile = 9999.0
	await _fino("scava", 200)
	v0 = b.vita
	b.ferisci(3, "cristallo")
	_verifica("a stella chiusa i colpi sono parati", b.vita == v0, b.vita)
	await _metti(706.0)
	await _mossa("zolle")
	await _fino("zolle", 500)
	_verifica("le zolle arrivano da lontano", absf(b.global_position.x / U - P().x) > 9.0, b.global_position.x / U)
	await _attendi(45)
	var segni := liv.get_children().filter(func(n): return n.get("tipo") == "lama").size()
	_verifica("ogni zolla ha il suo segno a terra", segni >= 1 and _nemici("mortaio") >= 1, segni)
	await _mossa("artigli")
	var artigliate := 0
	var prima := ""
	for i in 700:
		if b.stato == "artigli" and prima != "artigli":
			artigliate += 1
		prima = b.stato
		if b.stato == "emerge":
			break
		await physics_frame
	_verifica("tre artigliate prima di emergere", artigliate == 3, artigliate)
	await _mossa("emerge")
	await _fino("sotto", 100)
	await _attendi(5)
	nives.onda_urto(b.global_position, 2.5 * U)
	_verifica("un'onda d'urto sul cumulo la stana", b.stato == "emerge" and b._corrente == "stanata", b.stato)
	await _metti(724.0)
	await _mossa("emerge")
	await _fino("sotto", 100)
	var mina: Node2D = load("res://scripts/mina.gd").new()
	liv.add_child(mina)
	mina.global_position = b.global_position
	mina.miccia = 0.05
	await _attendi(8)
	_verifica("anche una mina la stana", b._corrente == "stanata", b._corrente)

	# --- Fase 2 ---
	await _fino("annusa", 90)
	_abbatti()
	_verifica("a vita finita passa alla fase 2 e la sala si fa buia", b.fase == 2 and liv.fase_boss == 2 and liv.buio.zone.size() == 1, b.fase)
	await _metti(710.0)
	await _fino("ascolto", 300)
	_verifica("si aggrappa alla parete lontana da Nives", b.global_position.x / U > 724.0 and b.global_position.y < liv.quota(0) - 40.0, b.global_position / U)
	_verifica("mentre ascolta la stella è scoperta", b.cristallo_aperto, b.stato)
	await _fino("balzo", 300)
	_verifica("in silenzio balza lontano da Nives", absf(b._a.x / U - P().x) > 3.5, b._a.x / U - P().x)
	_verifica("e scuote la volta: tre sassi segnati", liv.get_children().filter(func(n): return n.get("tipo") == "sasso").size() == 3, "")
	for i in 200:
		if b.stato == "colpo" and b._fatti == 1:
			break
		await physics_frame
	_verifica("battendo a terra manda due onde", _nemici("onda") == 2, _nemici("onda"))
	await _fino("dopo_colpo", 60)
	await _attendi(25)
	_verifica("dopo il colpo la stella resta scoperta", b.cristallo_aperto, b.stato)
	await _metti(710.0)
	await _fino("ascolto", 400)
	await _spara_a_vuoto()
	await _fino("balzo", 300)
	_verifica("se Nives spara, balza dove ha sentito", absf(b._a.x / U - 710.0) < 1.5, b._a.x / U)
	await _fino("dopo_colpo", 200)
	await _metti(710.0)
	await _fino("ascolto", 400)
	Input.action_press("destra")
	await _attendi(3)
	Input.action_press("mira_ferma")
	Input.action_press("sparo")
	await _attendi(12)
	_rilascia()
	_verifica("sparando a un cristallo lo si fa suonare", liv.cristalli[1].suona > 0.0, liv.cristalli[1].suona)
	await _metti(707.0)
	await _spara_a_vuoto()
	await _fino("balzo", 300)
	_verifica("il cristallo che suona copre gli spari", absf(b._a.x / U - 714.0) < 0.5, b._a.x / U)
	await _fino("confusa", 100)
	_verifica("schiantata sul cristallo resta confusa, stella scoperta", b.stato == "confusa" and b.cristallo_aperto and b.ingannata == 1, b.stato)
	_verifica("il cristallo si spezza", not liv.cristalli[1].intero(), liv.cristalli[1].rotto)
	await _fino("ascolto", 400)
	await _metti(702.5)
	liv.cristalli[0].risuona()
	_verifica("appena ingannata, per un turno i cristalli non la attirano", b._diffidente and liv.cristalli[0].suona <= 0.0, liv.cristalli[0].suona)
	await _fino("dopo_colpo", 400)
	await _fino("ascolto", 400)
	liv.cristalli[0].risuona()
	_verifica("al turno dopo i cristalli la ingannano di nuovo", liv.cristalli[0].suona > 0.0, liv.cristalli[0].suona)
	liv.cristalli[0].suona = 0.0
	b.vita = b.vita_max / 2
	await _metti(710.0)
	await _fino("balzo2_avviso", 500)
	var segno2: float = b._segno.global_position.x / U if is_instance_valid(b._segno) else 0.0
	_verifica("a metà energia prepara un secondo balzo dove si trova Nives, con un segno a terra", b.stato == "balzo2_avviso" and absf(segno2 - P().x) < 0.5, segno2)
	await _metti(718.0)
	nives._invulnerabile = 0.0
	c0 = nives.colpi_subiti
	await _fino("balzo", 100)
	await _fino("colpo", 100)
	_verifica("chi si sposta dal segno non viene colpito", nives.colpi_subiti == c0, nives.colpi_subiti - c0)
	nives._invulnerabile = 9999.0
	await _fino("dopo_colpo", 200)
	await _attendi(25)
	_verifica("dopo il secondo balzo la stella è scoperta", b.stato == "dopo_colpo" and b.cristallo_aperto, b.stato)
	b.vita = b.vita_max
	await _attendi(200)
	_verifica("e poi ricresce", liv.cristalli[1].intero(), liv.cristalli[1].rotto)

	# --- Fase 3 ---
	await _fino("ascolto", 400)
	_abbatti()
	_verifica("a vita finita passa alla fase 3 e torna la luce", b.fase == 3 and liv.buio.zone.is_empty(), b.fase)
	await _metti(712.0)
	await _fino("rincorsa", 300)
	await _fino("carica", 90)
	nives._invulnerabile = 0.0
	c0 = nives.colpi_subiti
	for i in 200:
		if b.stato != "carica":
			break
		await physics_frame
	_verifica("in piedi la carica fa male", nives.colpi_subiti > c0, nives.colpi_subiti - c0)
	_verifica("contro la parete resta stordita e si apre una lama di luce", b.stato == "stordita" and liv.lame[0].accesa, b.stato)
	_verifica("cadono tre sassi segnati", liv.get_children().filter(func(n): return n.get("tipo") == "sasso").size() == 3, "")
	nives._invulnerabile = 9999.0
	await _attendi(35)
	_verifica("stordita, la stella è scoperta", b.cristallo_aperto, b.stato)
	# la carica successiva attraversa la lama
	b._dir = 1.0 if b.position.x < 714.0 * U else -1.0
	await _metti(726.0 if b._dir > 0.0 else 702.0)
	b._mossa = 0
	await _fino("attesa3", 300)
	await _fino("abbagliata", 400)
	_verifica("passando nella lama resta abbagliata", b.stato == "abbagliata" and b.cristallo_aperto and not liv.lame[0].accesa, b.stato)
	# a sfera la carica si attraversa
	b.vita = b.vita_max
	await _metti(714.0)
	b._mossa = 2
	await _fino("carica", 600)
	Input.action_press("rotola")
	await _attendi(1)
	nives._invulnerabile = 0.0
	c0 = nives.colpi_subiti
	for i in 200:
		if b.stato != "carica":
			break
		await physics_frame
	_verifica("a sfera la carica si attraversa", nives.colpi_subiti == c0, nives.colpi_subiti - c0)
	_rilascia()
	nives._invulnerabile = 9999.0
	liv.spegni_lame()
	b.vita = b.vita_max / 2
	b._mossa = 0
	await _fino("attesa3", 400)
	await _fino("carica", 400)
	await _fino("rincorsa", 200)
	_verifica("a metà energia riparte subito per una seconda carica", b.stato == "rincorsa" and b._doppia, b.stato)

	# --- Colpo finale ---
	await _fino("carica", 200)
	for i in 200:
		if b.stato in ["stordita", "abbagliata"]:
			break
		await physics_frame
	_abbatti()
	_verifica("a vita finita resta sfinita", b.stato == "sfinito", b.stato)
	b.ferisci(5, "cristallo")
	_verifica("sfinita, gli spari non la abbattono", not b._vinto, b._vinto)
	var lato := 1.0 if b.global_position.x < 714.0 * U else -1.0
	await _metti(b.global_position.x / U + lato * 9.0)
	Input.action_press("rotola")
	Input.action_press("sinistra" if lato > 0.0 else "destra")
	for i in 240:
		if b._vinto:
			break
		await physics_frame
	_rilascia()
	_verifica("travolta a sfera, è sconfitta", b._vinto, b.stato)
	for i in 300:
		if liv.vinto:
			break
		await physics_frame
	_verifica("il muro crolla e si vede il deserto", liv.muro_aperto and liv.vinto and liv.sfondo._aperto.modulate.a > 0.95, liv.sfondo._aperto.modulate.a)
	await _attendi(20)
	await _vai_a(714.0)
	await _attendi(200)
	_verifica("Nives esce e lo stage è superato", liv.uscita and Partita.stato == Partita.Stato.VINTO, Partita.stato)

	# --- Vita persa: si riprende dalla fase raggiunta ---
	liv.queue_free()
	await _attendi(3)
	await _apri()
	await _vai_a(703.0)
	b = liv.boss
	nives._invulnerabile = 9999.0
	await _fino("annusa", 700)
	_abbatti()
	await _attendi(10)
	Partita.vita_persa.emit()
	await _attendi(10)
	_verifica("dopo una vita persa la sala si svuota e torna la luce", liv.boss == null and not liv.combattimento and liv.buio.zone.is_empty(), liv.boss)
	await _attendi(70)
	await _vai_a(703.0)
	_verifica("rientrando la talpa riprende dalla fase 2", liv.boss != null and liv.boss.fase == 2, liv.boss.fase if liv.boss else 0)


func _abbatti() -> void:
	b.vita = 1
	b.cristallo_aperto = true
	b._ultimo_colpo = {}
	b.ferisci(5, "cristallo")


## La prossima mossa della fase 1: la talpa ricomincia subito da sotto terra.
func _mossa(nome: String) -> void:
	for n in get_nodes_in_group("proiettile_nemico"):
		n.queue_free()
	b._togli_segno()
	b.cristallo_aperto = false
	b._mossa = b.MOSSE[1].find(nome)
	b._nuova_mossa1()
	await _attendi(1)


func _nemici(aspetto: String) -> int:
	return get_nodes_in_group("proiettile_nemico").filter(func(n): return n.get("aspetto") == aspetto and not n.is_queued_for_deletion()).size()


func _spara_verso_boss(frame: int) -> void:
	var lato := "destra" if b.global_position.x > nives.global_position.x else "sinistra"
	Input.action_press("mira_ferma")
	Input.action_press(lato)
	await _attendi(2)
	Input.action_press("sparo")
	await _attendi(frame)
	_rilascia()


func _spara_a_vuoto() -> void:
	Input.action_press("su")
	Input.action_press("sparo")
	await _attendi(10)
	_rilascia()


func _fino(s: String, frame: int) -> void:
	for i in frame:
		if b.stato == s:
			return
		await physics_frame


func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _rilascia() -> void:
	for a in TASTI:
		Input.action_release(a)


func _metti(x: float) -> void:
	_rilascia()
	await _attendi(2)
	if nives.raccolta:
		nives._alzati()
	nives.global_position = Vector2(x * U, -30.1 * U)
	nives.velocity = Vector2.ZERO
	nives.velocita_rotola = 0.0
	await _attendi(4)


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
