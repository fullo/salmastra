extends SceneTree
## Prove della Piovra di Ruggine (stage del boss del bioma E e del gioco): arena, tre fasi, attrezzi,
## pistoni, nastro e ingranaggi, lanterne segrete, ripresa dalla fase raggiunta, sconfitta nella ruota.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_piovra.gd

const U := 29.0
const TASTI := ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]
var liv: Node2D
var nives: CharacterBody2D
var b: Node2D
var falliti := 0
var c0 := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	await process_frame
	Partita.nuova_partita()
	liv = load("res://scenes/stage_boss_e.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(25)
	nives = liv.nives
	await _arena()
	await _fase1()
	await _fase2()
	await _fase3()
	await _sconfitta()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _arena() -> void:
	_verifica("nel varco la Piovra non c'è", liv.boss == null, liv.boss)
	_verifica("lo stage porta alla scena finale", liv.porta_al_finale, liv.porta_al_finale)
	await _vai_a(703.0)
	b = liv.boss
	_verifica("entrando nella fossa compare la Piovra", b != null and b.fase == 1, b)
	_verifica("il cancello si chiude alle spalle", is_instance_valid(liv._cancello), liv._cancello)
	_verifica("la barra del boss è nell'interfaccia", liv.hud.boss == b, liv.hud.boss)
	await _fino("attesa", 200)


func _fase1() -> void:
	# maglio: chi resta è colpito, chi si sposta quando il segno si ferma no
	await _mossa1("maglio", 709.0)
	await _fino("piantato", 200)
	_verifica("chi resta sotto il maglio è colpito", nives.colpi_subiti == c0 + 1, nives.colpi_subiti - c0)
	await _attendi(25)
	_verifica("col maglio incastrato l'oblò è aperto", b.cristallo_aperto, b.stato)
	nives._invulnerabile = 9999.0
	var v0: int = b.vita
	b.ferisci(3, "cristallo")
	_verifica("il cuore aperto si ferisce", b.vita == v0 - 3, b.vita)
	await _fino("attesa", 300)
	b._ultimo_colpo = {}
	b.ferisci(3, "cristallo")
	_verifica("a oblò chiuso i colpi sono parati", b.vita == v0 - 3, b.vita)
	_verifica("richiuso l'oblò c'è una tregua prima che toccarla faccia male", not b._contatto, b._t)

	await _mossa1("maglio", 709.0)
	for i in 200:
		if b.stato == "alza" and b._t > b.PREAVVISO - b.BLOCCA_MIRA + 0.05:
			break
		await physics_frame
	Input.action_press("sinistra")
	await _fino("piantato", 100)
	_rilascia()
	_verifica("chi si sposta quando il segno si ferma è salvo", nives.colpi_subiti == c0, nives.colpi_subiti - c0)

	# gancio e sega alta: accovacciata passa sotto
	for m in ["gancio", "sega_alta"]:
		await _mossa1(m, 706.0)
		Input.action_press("giu")
		await _fino("gancio" if m == "gancio" else "sega", 150)
		await _attendi(70)
		_rilascia()
		_verifica("%s: accovacciata è salva" % m, nives.colpi_subiti == c0, nives.colpi_subiti - c0)
		await _mossa1(m, 706.0)
		await _fino("gancio" if m == "gancio" else "sega", 150)
		await _attendi(70)
		_verifica("%s: in piedi è colpita" % m, nives.colpi_subiti > c0, nives.colpi_subiti - c0)
	await _mossa1("sega", 706.0)
	await _fino("sega", 150)
	for i in 120:
		if absf(b.braccio.punta.x / U - P().x) < 3.4:
			break
		await physics_frame
	Input.action_press("salto")
	Input.action_press("destra")
	await _attendi(28)
	_rilascia()
	_verifica("la sega bassa si salta", nives.colpi_subiti == c0, nives.colpi_subiti - c0)
	await _mossa1("benna", 706.0)
	await _fino("lancia", 150)
	await _attendi(60)
	_verifica("la benna lancia rottami", get_nodes_in_group("proiettile_nemico").size() >= 3, get_nodes_in_group("proiettile_nemico").size())

	# lanterna sopra la fossa: solo la luce, una volta sola
	nives._invulnerabile = 9999.0
	await _calma("attesa")
	_verifica("la lanterna della fossa è un segreto facoltativo", liv._lanterna_fossa.is_in_group("lanterna_con_premio"), Partita.segreti_totali)
	liv._lanterna_fossa.accendi()
	await _attendi(30)
	_verifica("accesa durante lo scontro acceca la Piovra", b.stato == "piantato" and b.cristallo_aperto, b.stato)
	await _fino("attesa", 300)
	await _attendi(5)
	_verifica("vale una volta sola", b.stato == "attesa" and not b._abbagliata, b.stato)

	Partita.energia = 10.0
	await _finisci_fase()
	_verifica("finita la prima fase comincia la seconda", liv.fase_boss == 2, liv.fase_boss)
	await _attendi(120)
	_verifica("fra una fase e l'altra Nives recupera energia", Partita.energia > 30.0, Partita.energia)


func _fase2() -> void:
	await _fino("passo", 300)
	_verifica("i pistoni escono carichi", liv.pistoni[0].carico() and liv.pistoni[1].carico(), b.stato)
	nives._invulnerabile = 9999.0
	await _metti(704.0)
	var prima: int = b.crepe
	b._dir = 1.0
	b._cambia("rincorsa")
	await _fino("urto", 300)
	_verifica("il pistone carico incrina la cabina", b.crepe == prima + 1, b.crepe)
	_verifica("il pistone usato resta scarico", not liv.pistoni[1].carico() and liv.pistoni[0].carico(), liv.pistoni[1].ricarica)
	b._cambia("rincorsa")
	b._dir = 1.0
	await _fino("urto", 300)
	_verifica("un pistone scarico non la incrina", b.crepe == prima + 1, b.crepe)
	await _calma("passo")
	b._ultimo_colpo = {}
	b.ferisci(b.COLPI_PER_CREPA, "corpo")
	_verifica("anche i colpi, alla lunga, incrinano la lamiera", b.crepe == prima + 2, b.crepe)
	# la carica si attraversa a sfera
	await _metti(714.0)
	b.position.x = 722.0 * U
	b._dir = -1.0  # verso il pistone di sinistra, ancora carico
	b._cambia("rincorsa")
	nives._invulnerabile = 0.0
	c0 = nives.colpi_subiti
	await _attendi(40)
	Input.action_press("rotola")
	Input.action_press("destra")
	await _fino("squarciata", 300)
	_rilascia()
	_verifica("la carica si attraversa a sfera", nives.colpi_subiti == c0, nives.colpi_subiti - c0)
	_verifica("alla terza crepa la cabina si squarcia", b.stato == "squarciata", b.stato)
	nives._invulnerabile = 9999.0
	await _attendi(25)
	_verifica("squarciata, il cuore è scoperto", b.cristallo_aperto, b.stato)
	await _fino("cabina", 400)
	_verifica("se resiste si infila in una cabina nuova", b.stato == "cabina" and b.crepe == 0, b.stato)
	await _fino("passo", 200)
	b._mossa = 1
	b._nuova_mossa2()
	await _fino("atterra", 200)
	_verifica("le onde non partono nell'istante del tonfo", _nemici("onda") == 0, _nemici("onda"))
	await _attendi(26)
	_verifica("poi partono due onde", _nemici("onda") == 2, _nemici("onda"))
	await _calma("passo")

	# una vita persa: si riprende dalla fase raggiunta
	liv._azzera_arena()
	await _attendi(80)
	_verifica("persa una vita l'arena si svuota", liv.boss == null or not is_instance_valid(b), liv.boss)
	await _metti(695.0)
	await _attendi(70)
	await _vai_a(703.0)
	b = liv.boss
	_verifica("si riprende dalla fase raggiunta", b != null and b.fase == 2, b.fase if b else null)
	nives._invulnerabile = 9999.0
	await _fino("passo", 300)
	await _finisci_fase()


func _fase3() -> void:
	_verifica("finita la seconda fase comincia la terza", b.fase == 3 and liv.fase_boss == 3, b.fase)
	_verifica("la draga si accende", liv.macina.accesa and liv.benne.size() == 4, liv.benne.size())
	await _fino("appesa", 600)
	await _metti(705.0)
	await _attendi(30)
	var x0 := P().x
	await _attendi(60)
	_verifica("il nastro porta verso gli ingranaggi", P().x > x0 + 1.5, P().x - x0)
	await _metti(727.4)
	nives._invulnerabile = 0.0
	c0 = nives.colpi_subiti
	await _attendi(20)
	_verifica("gli ingranaggi feriscono", nives.colpi_subiti > c0, nives.colpi_subiti - c0)
	nives._invulnerabile = 9999.0
	await _metti(725.0)
	_verifica("non si lascia cadere a ridosso degli ingranaggi", b._x_tonfo() / U <= 721.1, b._x_tonfo() / U)
	await _metti(710.0)
	await _calma("appesa")
	b._fatiche = 0
	b._mossa = 0
	await _fino("olio", 200)
	await _attendi(170)
	_verifica("l'olio lascia pozze che prendono fuoco", liv.get_children().any(func(n): return n.has_method("scotta")), b.stato)
	await _fino("stanca", 900)
	await _attendi(45)
	_verifica("dopo due mosse è stanca e il cuore è scoperto", b.stato == "stanca" and b.cristallo_aperto, b.stato)
	var alto: float = (b.cristallo_globale().y / U + 30.0) * -1.0
	_verifica("da stanca il cuore si colpisce da terra", alto < 6.5, alto)


func _sconfitta() -> void:
	await _finisci_fase()
	_verifica("finita l'energia è sconfitta", b._vinto, b.stato)
	await _fino("aggrappata", 400)
	_verifica("si arrampica sulla ruota", b.stato == "aggrappata", b.stato)
	_verifica("la barra del boss sparisce", liv.hud.boss == null, liv.hud.boss)
	for i in 900:
		if Partita.stato == Partita.Stato.VINTO:
			break
		await physics_frame
	_verifica("lo stage si chiude e passa la mano alla scena finale", Partita.stato == Partita.Stato.VINTO, Partita.stato)
	_verifica("nessun colpo nemico resta in giro", get_nodes_in_group("proiettile_nemico").is_empty(), get_nodes_in_group("proiettile_nemico").size())


# --- Attrezzi della prova -------------------------------------------------------------------

## Mette Nives in x, la Piovra al centro e fa partire una mossa della prima fase.
func _mossa1(nome: String, x: float) -> void:
	await _calma("attesa")
	await _metti(x)
	b.position.x = 716.0 * U
	b._mossa = b.MOSSE[1].find(nome)
	b._nuova_mossa1()
	await _attendi(1)
	nives._invulnerabile = 0.0
	c0 = nives.colpi_subiti


## Interrompe quello che la Piovra sta facendo e la rimette in pausa.
func _calma(pausa: String) -> void:
	nives._invulnerabile = 9999.0
	for n in get_nodes_in_group("proiettile_nemico"):
		n.queue_free()
	b._togli_segno()
	b._togli_braccio()
	b.cristallo_aperto = false
	b._cambia(pausa)
	await _attendi(1)


func _finisci_fase() -> void:
	nives._invulnerabile = 9999.0
	b.cristallo_aperto = true
	b._ultimo_colpo = {}
	b.ferisci(500, "cristallo")
	await _attendi(4)


func _nemici(aspetto: String) -> int:
	return get_nodes_in_group("proiettile_nemico").filter(func(n): return n.get("aspetto") == aspetto and not n.is_queued_for_deletion()).size()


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
	Input.action_press("destra")
	for i in 600:
		if P().x >= x:
			break
		await physics_frame
	Input.action_release("destra")
	await _attendi(10)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
