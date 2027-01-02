extends SceneTree
## Prove della ripartenza a gioco finito (docs/gameplay/ripartenza.md): che cosa si conserva, i premi al posto dei potenziamenti
## inutili, e i segreti che si aprono solo allora, uno per uno, con l'arma vera e i comandi veri.
## Le scale dell'Eco sono in tests/prova_scale_d_eco.gd.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_ripartenza.gd [-- livello2]

const U := 29.0
const Traguardi := preload("res://scripts/traguardi.gd")
const QUANTI := {"livello1": 3, "livello2": 3, "livello3": 4, "b_livello1": 2, "b_livello2": 3, "b_livello3": 3, "c_livello1": 2}
## Da dove si tira la palla della Valanga, per ogni vaso.
const VASI := {"r_vaso_delle_dune": Vector2(-7, 2.5), "r_vaso_delle_terrazze": Vector2(-7, 2.5), "r_vaso_della_duna": Vector2(-7, 2.5)}
var falliti := 0
var liv
var nives
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	await process_frame
	var solo := OS.get_cmdline_user_args()
	if solo.is_empty():
		_eredita()
		_premi()
		await _gioco()
	for s in QUANTI:
		if solo.is_empty() or s in solo:
			await _livello(s)
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _eredita() -> void:
	print("\nche cosa si conserva")
	Traguardi.percorso = "user://prova_ripartenza_traguardi.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Traguardi.percorso))
	_verifica("senza aver finito non c'è niente", Traguardi.eredita().is_empty(), Traguardi.eredita())
	Partita.nuova_partita()
	Partita.armi_possedute = ["rosa", "dischi", "fascio", "valanga", "eco", "calamita"]
	Partita.livelli_armi.merge({"rosa": 5, "eco": 3, "valanga": 2}, true)
	Partita.pezzi = {"folgore": 2}
	Partita.punteggio = 90000
	Partita.vite = 7
	Traguardi.segna("normale")
	Traguardi.lascia(Partita.eredita())
	_verifica("il traguardo resta insieme alle armi", Traguardi.finite() == ["normale"], Traguardi.finite())
	Partita.nuova_partita()
	Partita.riparti(Traguardi.eredita())
	_verifica("le armi trovate, non la Folgore", Partita.possiede("eco") and Partita.possiede("calamita") and not Partita.possiede("folgore"), Partita.armi_possedute)
	_verifica("al livello raggiunto", Partita.livelli_armi["rosa"] == 5 and Partita.livelli_armi["eco"] == 3 and Partita.livelli_armi["valanga"] == 2, Partita.livelli_armi)
	_verifica("coi pezzi di quella incompleta", Partita.pezzi.get("folgore") == 2, Partita.pezzi)
	_verifica("da capo per vite, punti e segreti", Partita.vite < 7 and Partita.punteggio == 0 and Partita.segreti_trovati == 0, [Partita.vite, Partita.punteggio])
	_verifica("cinque armi: se ne scelgono quattro", Partita.scelta_armi() == "arsenale" and Partita.armi_portate().size() == 4, Partita.armi_portate())
	Partita.arsenale_da_rifare = false
	Partita.inizia_livello("res://scenes/livello1.tscn", 5, ["fascio"])
	_verifica("la Rosa resta al V anche nel primo bioma", Partita.livello_arma("rosa") == 5, Partita.livello_arma("rosa"))
	_verifica("la Torcia non si rifà", Partita.armi_da_assemblare.is_empty(), Partita.armi_da_assemblare)
	# l'arma del bioma lasciata da parte si riprende entrando nel suo bioma
	Partita.messe_via = ["calamita"]
	Partita.inizia_livello("res://scenes/e_livello1.tscn", 5, ["calamita"])
	_verifica("entrando nella città la Calamita torna in mano", Partita.porta("calamita"), Partita.messe_via)
	_verifica("ed essendo cinque se ne mette via una", Partita.scelta_armi() == "metti_via", Partita.scelta_armi())
	Partita.inizia_livello("res://scenes/d_livello1.tscn", 5, ["folgore"])
	var e: Dictionary = Partita.scopri_segreto("x", "energia")
	_verifica("l'arma che mancava si finisce nel suo bioma", e.get("arma") == "folgore" and e.get("completa") == true, e)
	# finito di nuovo, con meno armi: non si perde niente
	Partita.nuova_partita()
	Traguardi.lascia(Partita.eredita())
	_verifica("chi finisce di nuovo con meno armi tiene le altre", "eco" in Traguardi.eredita()["armi_possedute"] and Traguardi.eredita()["livelli_armi"]["rosa"] == 5, Traguardi.eredita())
	var salvata: Dictionary = Partita.istantanea()
	_verifica("il salvataggio ricorda la ripartenza", salvata.has("ripartenza"), salvata.keys())


func _premi() -> void:
	print("\npremi")
	Partita.nuova_partita()
	Partita.livelli_armi["eco"] = 3
	Partita.armi_possedute = ["rosa", "eco", "fascio"]
	_verifica("prima partita: il premio resta quello", not Partita.sprecato("eco"), null)
	Partita.ripartenza = 1
	_verifica("ripartenza, arma al massimo: energia e punti", Partita.sprecato("eco"), null)
	Partita.livelli_armi["eco"] = 2
	_verifica("ripartenza, arma da potenziare: il potenziamento", not Partita.sprecato("eco"), null)
	_verifica("l'energia resta energia", not Partita.sprecato("energia"), null)


## Il giro vero: fine del gioco, pagina delle modalità, prima voce, si riparte.
func _gioco() -> void:
	print("\ndal menu")
	var Progressi = load("res://scripts/progressi.gd")
	Progressi.percorso = "user://prova_ripartenza_partita.cfg"
	Progressi.cancella()
	var gioco = load("res://scripts/gioco.gd").new()
	root.add_child(gioco)
	gioco.salva_su_disco = true  # nelle prove è spento
	await _attendi(10)
	Partita.nuova_partita()
	Partita.armi_possedute = ["rosa", "dischi", "fascio", "eco"]
	Partita.livelli_armi["eco"] = 3
	Partita.modalita = "normale"
	gioco._partita_completata()
	await _attendi(10)
	var voci: Array = gioco.menu.voci
	_verifica("prima voce: con le tue armi, in difficile", gioco.menu.pagina == "modalita" and voci[0][0] == "ricomincia_con_armi" and "Difficile".to_lower() in str(voci[0][1]).to_lower(), voci)
	_verifica("le modalità da capo restano", voci.any(func(v): return v[0] == "modo_normale"), voci.size())
	gioco._su_scelta("ricomincia_con_armi")
	await _attendi(20)
	_verifica("si riparte dal primo livello, in difficile, con l'Eco al III", Partita.ripartenza >= 1 and Partita.modalita == "difficile" and gioco.scena_livello == gioco.sequenza()[0] and Partita.livelli_armi["eco"] == 3,
		[Partita.ripartenza, Partita.modalita, gioco.scena_livello, Partita.livelli_armi])
	_verifica("i segreti della ripartenza contano", get_nodes_in_group("solo_ripartenza").size() == 3 and Partita.segreti_totali >= 8, Partita.segreti_totali)
	gioco._nuova_partita()
	await _attendi(10)
	_verifica("una partita nuova da capo non è una ripartenza", Partita.ripartenza == 0 and not Partita.possiede("eco"), Partita.armi_possedute)
	gioco.queue_free()
	await _attendi(5)
	paused = false


func _livello(scena: String) -> void:
	print("\n", scena)
	Partita.nuova_partita()
	liv = load("res://scenes/%s.tscn" % scena).instantiate()
	root.add_child(liv)
	await _attendi(5)
	var prima: int = Partita.segreti_totali
	Partita.ripartenza = 1
	liv.registra_in_partita()
	var nuovi := get_nodes_in_group("solo_ripartenza")
	_verifica("segreti in più per chi ricomincia", nuovi.size() == QUANTI[scena] and Partita.segreti_totali == prima + nuovi.size(), [nuovi.size(), prima, Partita.segreti_totali])
	nives = liv.nives
	for c in get_nodes_in_group("creatura"):
		c.queue_free()
	Partita.armi_possedute = ["rosa", "valanga", "folgore", "calamita"]
	Partita.armi_da_assemblare = []
	for n in liv.get_children():
		if n.is_in_group("vaso_segreto") and VASI.has(n.id):
			await _vaso(n)
		elif n.is_in_group("argano"):
			await _argano(n)
		elif n.is_in_group("metallo") and "di_fianco" in n:
			await _grata(n)
	liv.queue_free()
	await _attendi(5)


func _vaso(v) -> void:
	var id: String = v.id
	var da: Vector2 = Vector2(v.position.x, -v.position.y) / U + VASI[id]
	nives.verso = 1
	await _porta(da)
	Partita.arma = "rosa"
	await _spara(30)
	_verifica("%s: la Rosa non lo tocca" % id, not Partita.segreti_livello.has(id), null)
	Partita.arma = "valanga"
	await _spara(20)
	await _attendi(120)
	_verifica("%s: la Valanga lo rompe" % id, Partita.segreti_livello.has(id), null)


func _argano(m) -> void:
	var id: String = m.segreto.id
	var piede := Vector2(m.position.x, -m.position.y) / U
	if m.forma == "nicchia":
		piede = Vector2(piede.x, 0)
	var davanti := {"nicchia": -2.5, "passerella": 0.6}.get(m.forma, -0.6) as float
	nives.verso = 1
	await _porta(piede + Vector2(davanti, 0))
	Partita.arma = "rosa"
	await _spara(20)
	_verifica("%s: con la Rosa resta fermo" % id, not m.folgorite.accesa_ora, null)
	if m.forma == "mensola":  # troppo in alto per il doppio salto
		await _porta(Vector2(m.da.x / U, piede.y))
		await _doppio_salto()
		_verifica("%s: prima non ci si arriva" % id, not Partita.segreti_livello.has(id), null)
		await _porta(piede + Vector2(davanti, 0))
	nives.verso = 1
	Partita.arma = "folgore"
	await _spara(12)
	_verifica("%s: la Folgore lo accende" % id, m.folgorite.accesa_ora, nives.global_position / U)
	var vista: Rect2 = Rect2(liv.camera.get_screen_center_position() - Vector2(320, 180), Vector2(640, 360))
	_verifica("%s: l'effetto è nella stessa inquadratura" % id, vista.has_point(m.a - Vector2(0, 8)) or vista.has_point(m.segreto.global_position), [vista, m.a])
	await _attendi(150)
	_verifica("%s: si ferma al suo posto" % id, m.k >= 1.0, m.k)
	var meta: Vector2 = m.segreto.global_position
	match m.forma:
		"mensola":
			await _porta(Vector2(m.a.x / U, piede.y))
			await _sali(meta)
		"passerella":
			var lato := signf(m.a.x - m.da.x)
			await _porta(Vector2(m.a.x / U - lato * 1.4, piede.y))
			await _sali(m.a - Vector2(lato * 1.4 * U, 0))
			_verifica("%s: si sta in piedi sulla passerella" % id, nives.is_on_floor() and absf(nives.global_position.y - m.a.y) < 1.4 * U, nives.global_position / U)
			await _sali(Vector2(meta.x + lato * 1.0 * U, meta.y))
			await _cammina(meta.x, 60)
		"ponte":
			await _porta(Vector2(m.a.x / U - 0.5, -m.a.y / U))
			await _cammina(meta.x, 120)
		"cabina":
			await _porta(piede + Vector2(4.0, 0))
			await _cammina(meta.x, 120)
		_:
			await _cammina(meta.x, 200)
	await _attendi(20)
	_verifica("%s: lo scrigno si prende" % id, Partita.segreti_livello.has(id), [nives.global_position / U, meta / U])


func _grata(g) -> void:
	var qui: Vector2 = Vector2(g.position.x, -g.position.y) / U
	var id := ""
	var scrigno: Node2D
	for s in get_nodes_in_group("solo_ripartenza"):
		if s.is_in_group("segreto") and s.position.distance_to(g.position) < 3.0 * U:
			scrigno = s
	id = scrigno.id
	nives.verso = 1
	if g.di_fianco:
		await _porta(qui + Vector2(-3.0, -g.misura.y / U))
		await _cammina(scrigno.position.x, 90)
	else:
		await _porta(qui)
		_verifica("%s: chiusa, ci si cammina sopra" % id, nives.is_on_floor() and absf(-nives.global_position.y / U - qui.y) < 1.5, nives.global_position / U)
	_verifica("%s: chiusa, lo scrigno non si prende" % id, not Partita.segreti_livello.has(id), null)
	await _porta(qui + Vector2(-3.0, -g.misura.y / U if g.di_fianco else 0.0))
	Partita.arma = "calamita"
	nives.verso = 1
	await _spara(6)
	await _attendi(120)
	_verifica("%s: la Calamita la tira su" % id, g.aperta, null)
	if g.di_fianco:
		Input.action_press("rotola")
	await _cammina(scrigno.position.x, 150)
	await _attendi(30)
	_verifica("%s: lo scrigno si prende" % id, Partita.segreti_livello.has(id), nives.global_position / U)
	await _cammina(g.position.x - (3.0 * U), 90)
	Input.action_release("rotola")
	if not g.di_fianco:
		await _sali(u(qui.x - 2.2, qui.y))
	_verifica("%s: se ne esce" % id, nives.global_position.x < g.position.x - g.misura.x * 0.5, nives.global_position / U)


func u(x: float, y: float) -> Vector2:
	return Vector2(x, -y) * U


func _sali(m: Vector2) -> void:
	Input.action_press("salto")
	for i in 110:
		await physics_frame
		if i == 20:
			Input.action_release("salto")
		if i == 22 and nives.global_position.y > m.y - 1.2 * U:
			Input.action_press("salto")
		var dx: float = m.x - nives.global_position.x
		Input.action_release("destra")
		Input.action_release("sinistra")
		if absf(dx) > 6.0 and nives.global_position.y < m.y + 0.4 * U or absf(dx) > 2.0 * U:
			Input.action_press("destra" if dx > 0 else "sinistra")
		if i > 24 and nives.is_on_floor():
			break
	_molla()
	await _attendi(6)


func _doppio_salto() -> void:
	Input.action_press("salto")
	await _attendi(22)
	Input.action_release("salto")
	await _attendi(2)
	Input.action_press("salto")
	await _attendi(60)
	_molla()


func _cammina(x: float, passi: int) -> void:
	for i in passi:
		var dx: float = x - nives.global_position.x
		if absf(dx) < 5.0:
			break
		Input.action_release("destra")
		Input.action_release("sinistra")
		Input.action_press("destra" if dx > 0 else "sinistra")
		await physics_frame
	Input.action_release("destra")
	Input.action_release("sinistra")


func _molla() -> void:
	for a in ["salto", "destra", "sinistra"]:
		Input.action_release(a)


func _porta(p: Vector2) -> void:
	nives.global_position = u(p.x, p.y) - Vector2(0, 30)
	nives.velocity = Vector2.ZERO
	Partita.energia = 1000.0
	await _attendi(40)


func _spara(passi: int) -> void:
	Input.action_press("sparo")
	await _attendi(passi)
	Input.action_release("sparo")
	await _attendi(4)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
