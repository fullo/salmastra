extends SceneTree
## Prove della Vipera Cornuta (stage del boss del bioma D): arena, tre fasi, gola, soffio e ripari,
## vetro fuso, statua travolta a sfera, crollo della duna e uscita verso la città.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_vipera.gd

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
	liv = load("res://scenes/stage_boss_d.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives


func _prove() -> void:
	await _attendi(20)
	_verifica("nel varco la vipera non c'è", liv.boss == null, liv.boss)
	await _vai_a(703.0)
	b = liv.boss
	_verifica("entrando nell'arena compare la vipera", b != null and b.fase == 1, b)
	_verifica("il cancello si chiude alle spalle", is_instance_valid(liv._cancello), liv._cancello)
	_verifica("la barra del boss è nell'interfaccia", liv.hud.boss == b, liv.hud.boss)
	await _attendi(40)
	Input.action_press("sinistra")
	await _attendi(60)
	Input.action_release("sinistra")
	_verifica("il cancello non si riattraversa", P().x > 699.9, P().x)
	await _metti(702.0)
	_verifica("sulle lastre si scivola", nives.sul_vetro, nives.sul_vetro)
	await _metti(705.5)
	_verifica("sulla sabbia i piedi tengono", not nives.sul_vetro, nives.sul_vetro)
	nives._invulnerabile = 9999.0

	# --- Fase 1 ---
	await _metti(708.0)
	await _mossa1("scatto")
	await _fino("raccolta", 200)
	_verifica("prima dello scatto c'è un segno sotto Nives", is_instance_valid(b._segno) and absf(b._mira / U - P().x) < 0.5, b._mira / U)
	v_colpi()
	await _fino("conficcata", 200)
	await _attendi(2)
	_verifica("chi resta sul segno viene morso", nives.colpi_subiti == c0 + 1, nives.colpi_subiti - c0)
	_verifica("dopo lo scatto la gola è scoperta", b.cristallo_aperto, b.stato)
	nives._invulnerabile = 9999.0
	await _metti(b.cristallo_globale().x / U + b._dir * 4.0)
	var v0: int = b.vita
	await _spara_verso_boss(40)
	_verifica("la gola si colpisce sparando dritto", b.vita < v0, "%d -> %d" % [v0, b.vita])
	await _mossa1("scatto")
	await _metti(708.0)
	await _fino("raccolta", 200)
	await _attendi(45)
	var segno: float = b._mira / U
	v_colpi()
	Input.action_press("sinistra")
	await _fino("conficcata", 100)
	await _attendi(2)
	_rilascia()
	_verifica("chi si sposta quando il segno si ferma è salvo", nives.colpi_subiti == c0 and absf(b._mira / U - segno) < 0.3, nives.colpi_subiti - c0)
	nives._invulnerabile = 9999.0
	await _fino("striscia", 200)
	v0 = b.vita
	b.ferisci(3, "cristallo")
	b._ultimo_colpo = {}
	b.ferisci(3, "corpo")
	_verifica("a bocca chiusa i colpi sono parati", b.vita == v0, b.vita)
	await _mossa1("onde")
	await _fino("sibila", 300)
	_verifica("la capocciata manda due onde", _nemici("onda") == 2, _nemici("onda"))
	await _attendi(25)
	_verifica("dopo le onde la gola è scoperta", b.cristallo_aperto, b.stato)
	await _mossa1("doppio")
	await _fino("conficcata", 300)
	await _fino("ricarica", 60)
	_verifica("lo scatto doppio riparte subito, con un segno nuovo", b.stato == "ricarica" and is_instance_valid(b._segno), b.stato)
	await _fino("conficcata", 100)
	await _attendi(60)
	_verifica("dopo il secondo scatto resta bloccata", b.stato == "conficcata" and b.cristallo_aperto, b.stato)

	# --- Fase 2 ---
	await _metti(711.0)
	_abbatti()
	_verifica("a vita finita passa alla fase 2", b.fase == 2 and liv.fase_boss == 2, b.fase)
	await _fino("colonna", 300)
	_verifica("si avvolge alla colonna, al centro", absf(b.global_position.x / U - 714.0) < 0.1 and liv._colonna == null, b.global_position.x / U)
	await _fino("soffio", 100)
	_verifica("alle pareti spuntano le punte", liv.punte.all(func(p): return p.fuori), "")
	_verifica("sporgendosi scopre la gola prima di soffiare", b.cristallo_aperto and liv.raffiche.intensita == 0.0, b.stato)
	await _attendi(80)
	_verifica("il soffio spinge Nives verso la parete", liv.raffiche.verso == -1.0 and nives.vento < 0.0, nives.vento)
	await _attendi(60)
	_verifica("chi non si ripara viene portato via", P().x < 710.0, P().x)
	await _metti(704.8)
	v_colpi()
	v0 = b.vita
	await _spara_verso_boss(50)
	_verifica("dietro l'onda di vetro il vento non arriva", nives.vento == 0.0 and absf(P().x - 704.8) < 0.6, P().x)
	_verifica("né arrivano le schegge", nives.colpi_subiti == c0 and liv.ripari[0].tenuta < 6, liv.ripari[0].tenuta)
	_verifica("da lì si colpisce la gola", b.vita < v0, "%d -> %d" % [v0, b.vita])
	nives._invulnerabile = 9999.0
	for i in 12:
		liv.ripari[0].colpita()
	_verifica("consumata, l'onda di vetro si rompe", not liv.ripari[0].intero(), liv.ripari[0].rotto)
	await _attendi(560)
	_verifica("e poi si riforma", liv.ripari[0].intero(), liv.ripari[0].rotto)
	await _fino("soffio", 600)
	await _attendi(66)
	await _metti(701.0)
	v_colpi()
	await _attendi(4)
	_verifica("le punte feriscono", nives.colpi_subiti > c0, nives.colpi_subiti - c0)
	nives._invulnerabile = 9999.0
	await _metti(710.0)
	await _fino("colonna", 600)
	await _fino("scaglie", 600)
	var viste := 0
	for i in 200:
		viste = maxi(viste, liv.get_children().filter(func(n): return n.get("tipo") == "sasso").size())
		if b.stato != "scaglie":
			break
		await physics_frame
	_verifica("le scaglie cadono dove c'è un segno", viste >= 4, viste)
	await _fino("soffio", 600)
	b._ferite = 29
	b._ultimo_colpo = {}
	b.ferisci(2, "cristallo")
	_verifica("ferita abbastanza, cade dalla colonna", b.stato == "cade" and b.cadute == 1 and liv.raffiche.comando == 0.0, b.stato)
	await _fino("stordita", 100)
	await _metti(b.cristallo_globale().x / U + b._dir * 4.0)
	v0 = b.vita
	await _spara_verso_boss(40)
	_verifica("stordita, la gola è a portata", b.vita < v0, "%d -> %d" % [v0, b.vita])
	await _fino("colonna", 400)
	_verifica("poi risale", b.stato == "colonna", b.stato)
	_verifica("e le onde di vetro sono di nuovo intere", liv.ripari.all(func(r): return r.intero() and r.tenuta == 6), "")
	await _metti(705.0)
	await _fino("soffio", 600)
	await _attendi(110)
	_verifica("dopo la prima caduta piovono scaglie anche mentre soffia", b._piovute >= 1 and b.stato == "soffio", b._piovute)
	b.cadute = 2
	await _fino("smette", 300)
	await _fino("soffio", 60)
	_verifica("dopo la seconda soffia due volte di fila", b.stato == "soffio" and b._bis, b.stato)

	# --- Fase 3 ---
	_abbatti()
	_verifica("a vita finita cambia pelle", b.fase == 3 and b.stato == "muta", b.stato)
	_verifica("le punte rientrano e il vento cala", liv.raffiche.comando == 0.0 and liv.punte.all(func(p): return not p.fuori), liv.raffiche.comando)
	await _metti(713.0)
	await _fino("sputo", 300)
	await _attendi(35)
	_verifica("la gola gonfia è scoperta", b.cristallo_aperto, b.stato)
	await _attendi(180)
	var pozze := _pozze()
	_verifica("le gocce lasciano pozze", pozze.size() >= 2, pozze.size())
	await _attendi(200)
	pozze = _pozze()
	_verifica("raffreddate diventano vetro lucido", pozze.size() >= 2 and pozze.all(func(p): return p.lucida()), pozze.size())
	await _metti(pozze[0].global_position.x / U)
	await _attendi(4)
	_verifica("sopra si scivola", nives.sul_vetro, nives.sul_vetro)
	await _metti(714.0)
	liv.nuova_pozza(709.0 * U)
	await _metti(709.0)
	v_colpi()
	await _attendi(26)
	_verifica("il vetro fuso scotta", nives.colpi_subiti == c0 + 1, nives.colpi_subiti - c0)
	nives._invulnerabile = 9999.0
	# traversata: in piedi ferisce, a sfera si attraversa
	b._cambia("attesa3")
	b._mossa = 1
	b.position.x = 724.0 * U
	await _metti(714.0)
	await _fino("striscio", 300)
	v_colpi()
	await _fino("ansima", 300)
	_verifica("in piedi la traversata fa male", nives.colpi_subiti > c0, nives.colpi_subiti - c0)
	await _attendi(20)
	_verifica("poi ansima a gola scoperta", b.stato == "ansima" and b.cristallo_aperto, b.stato)
	nives._invulnerabile = 9999.0
	b._cambia("attesa3")
	b._mossa = 1
	b.vita = b.vita_max / 2
	await _metti(714.0)
	await _fino("striscio", 300)
	Input.action_press("rotola")
	await _attendi(2)
	v_colpi()
	await _fino("rincorsa", 300)
	_verifica("a sfera si attraversa", nives.colpi_subiti == c0, nives.colpi_subiti - c0)
	_verifica("a metà energia torna subito indietro", b.stato == "rincorsa" and b._doppia, b.stato)
	_rilascia()
	nives._invulnerabile = 9999.0

	# --- Statua e crollo ---
	await _fino("ansima", 400)
	_abbatti()
	_verifica("a vita finita diventa una statua", b.stato == "sfinito", b.stato)
	b._ultimo_colpo = {}
	b.ferisci(5, "cristallo")
	_verifica("gli spari non la spezzano", not b._vinto, b._vinto)
	var lato := 1.0 if b.global_position.x < 714.0 * U else -1.0
	await _metti(b.global_position.x / U + lato * 9.0)
	await _attendi(50)
	Input.action_press("rotola")
	Input.action_press("sinistra" if lato > 0.0 else "destra")
	for i in 240:
		if b._vinto:
			break
		await physics_frame
	_rilascia()
	_verifica("travolta a sfera va in pezzi", b._vinto, b.stato)
	for i in 400:
		if liv.vinto:
			break
		await physics_frame
	_verifica("la duna crolla e appare la città", liv.duna_crollata and liv.vinto and not liv.sfondo._duna.visible, liv.sfondo.crollo)
	await _attendi(20)
	await _vai_a(714.0)
	await _attendi(230)
	_verifica("Nives esce verso la città e lo stage è superato", liv.uscita and Partita.stato == Partita.Stato.VINTO, Partita.stato)

	# --- Vita persa: si riprende dalla fase raggiunta ---
	liv.queue_free()
	await _attendi(3)
	await _apri()
	await _vai_a(703.0)
	b = liv.boss
	nives._invulnerabile = 9999.0
	await _attendi(100)
	_abbatti()
	await _fino("soffio", 500)
	await _attendi(90)
	Partita.vita_persa.emit()
	await _attendi(45)
	_verifica("dopo una vita persa l'arena si svuota e il vento cala", liv.boss == null and not liv.combattimento and liv.raffiche.comando == 0.0 and nives.vento == 0.0, liv.boss)
	await _attendi(35)
	await _vai_a(703.0)
	_verifica("rientrando la vipera riprende dalla fase 2", liv.boss != null and liv.boss.fase == 2, liv.boss.fase if liv.boss else 0)


var c0 := 0

## Da qui i colpi contano: Nives torna vulnerabile e si ricorda quanti ne ha presi.
func v_colpi() -> void:
	nives._invulnerabile = 0.0
	c0 = nives.colpi_subiti


func _pozze() -> Array:
	return liv.get_children().filter(func(n): return n.has_method("lucida"))


func _abbatti() -> void:
	b.vita = 1
	b.cristallo_aperto = true
	b._ultimo_colpo = {}
	b.ferisci(5, "cristallo")


## La mossa voluta della fase 1, subito.
func _mossa1(nome: String) -> void:
	for n in get_nodes_in_group("proiettile_nemico"):
		n.queue_free()
	b._togli_segno()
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
