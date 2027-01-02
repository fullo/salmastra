extends SceneTree
## I vasi che solo la Valanga rompe, la sua lezione e il passaggio obbligato della montagna (docs/armi-di-bioma.md).
##   godot --headless --path . --fixed-fps 60 -s tests/prova_vasi.gd

const U := 29.0
var falliti := 0
var liv: Node2D
var nives: CharacterBody2D
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	await process_frame
	await _lezione()
	await _passaggio_obbligato()
	await _ritorno_a_piedi()
	_partite_di_prima()
	print("PROVA VASI: %s" % ("tutto bene" if falliti == 0 else "%d falliti" % falliti))
	quit(falliti)


func _lezione() -> void:
	await _carica("res://scenes/b_livello1.tscn")
	var vaso: Node2D = get_nodes_in_group("vaso_segreto")[0]
	var ombra: Node2D = liv.get_children().filter(func(n): return n.get("mossa") == "valanga")[0]
	await _metti(Vector2(251.5, 14))
	await _attendi(30)
	_verifica("senza la Valanga l'ombra non si vede", ombra._forza == 0.0, ombra._forza)
	await _metti(Vector2(264.5, 10))
	await _attendi(5)
	_verifica("senza la Valanga il vaso segreto tace", not "Valanga" in liv.hud._suggerimento and not "Avalanche" in liv.hud._suggerimento, liv.hud._suggerimento)
	_impugna("rosa")
	var suona := false
	Input.action_press("sparo")
	for i in 40:
		await physics_frame
		suona = suona or vaso._muto > 0.0
	_lascia()
	_verifica("colpito dalla Rosa suona soltanto", suona and not vaso.rotto, suona)
	for arma in ["rosa", "dischi", "fascio", "eco", "folgore", "calamita"]:
		await _spara(arma, 50)
		_verifica("%s non lo rompe" % arma, is_instance_valid(vaso) and not vaso.rotto, "rotto")
	nives.onda_urto(vaso.global_position, 3.0 * U)
	_verifica("mine e colpo a terra non lo rompono", not vaso.rotto, "rotto")
	_impugna("valanga")
	await _metti(Vector2(251.5, 14))
	await _attendi(30)
	_verifica("con la Valanga l'ombra mostra la mossa", ombra._forza > 0.5, ombra._forza)
	var prima: int = Partita.segreti_trovati
	await _spara("valanga", 2)
	await _attendi(240)
	_verifica("dal posto dell'ombra la palla di livello I lo rompe", not is_instance_valid(vaso), "intero")
	_verifica("il vaso vale come segreto", Partita.segreti_trovati == prima + 1 and Partita.segreti_livello.has("b1_vaso"), Partita.segreti_livello)
	_verifica("imparata la mossa, l'ombra se ne va", not is_instance_valid(ombra), "c'è ancora")


func _passaggio_obbligato() -> void:
	await _carica("res://scenes/b_livello3.tscn")
	var vaso: Node2D = get_nodes_in_group("vaso_obbligatorio")[0]
	var premi := get_nodes_in_group("lanterna_con_premio")
	_verifica("nel livello le lanterne col premio bastano per i pezzi", premi.size() >= Partita.PEZZI_ARMI["valanga"], premi.size())
	_verifica("senza la Valanga le lanterne brillano", premi.all(func(l): return l._chiama()), "spente")
	await _metti(Vector2(536, -34))
	var lontano := 0.0
	for i in 600:
		Input.action_press("destra")
		if i % 24 == 0:
			Input.action_press("salto")
		elif i % 24 == 14:
			Input.action_release("salto")
		await physics_frame
		lontano = maxf(lontano, nives.global_position.x)
	_lascia()
	_verifica("senza la Valanga non si passa", lontano < vaso.global_position.x, lontano / U)
	_verifica("dice quanti pezzi mancano", "0" in liv.hud._suggerimento and "3" in liv.hud._suggerimento, liv.hud._suggerimento)
	await _metti(Vector2(537.5, -34))
	await _spara("rosa", 60)
	_verifica("la Rosa non lo rompe", not vaso.rotto, "rotto")
	_impugna("valanga")
	_verifica("con la Valanga le lanterne tornano normali", not premi.any(func(l): return l._chiama()), "brillano")
	await _metti(Vector2(535.5, -34))
	await _spara("valanga", 2)
	await _attendi(120)
	_verifica("la Valanga lo rompe", not is_instance_valid(vaso), "intero")
	_verifica("resta rotto nel salvataggio", Partita.istantanea()["presi_livello"].has("vaso_grande"), Partita.presi_livello)
	for i in 200:
		Input.action_press("destra")
		await physics_frame
	_lascia()
	_verifica("sotto l'arco si passa", nives.global_position.x > 545.0 * U, nives.global_position.x / U)


## Dal vaso grande fino all'inizio, a piedi e coi salti che fa chiunque, ripartendo da una lanterna dopo la valanga.
func _ritorno_a_piedi() -> void:
	await _carica("res://scenes/b_livello3.tscn")
	await _metti(Vector2(537.5, -34))
	var vite: int = Partita.vite
	var x := 537.5
	var fermo := 0
	var salto := 0
	var t := 0
	while x > 100.0 and fermo < 60 * 12:
		Input.action_press("sinistra")
		await physics_frame
		t += 1
		Partita.energia = Partita.ENERGIA_MAX
		var ora := nives.global_position.x / U
		fermo = 0 if ora < x - 0.05 else fermo + 1
		x = minf(x, ora)
		salto -= 1
		if salto == 12:
			Input.action_release("salto")
		if salto <= 0:
			var vuoto := not nives.test_move(nives.global_transform.translated(Vector2(-0.9 * U, -2)), Vector2(0, 1.6 * U))
			if nives.is_on_floor() and (absf(nives.velocity.x) < 2.0 * U or vuoto):
				Input.action_press("salto")
				salto = 34
			elif not nives.is_on_floor() and nives.velocity.y > 0.5 * U:
				Input.action_press("salto")
				salto = 40
	_lascia()
	_verifica("si torna a piedi oltre l'ultima lanterna, in %d secondi" % (t / 60), x <= 100.0, x)
	_verifica("tornando la valanga non riparte e non si perdono vite", liv.valanga.finita and Partita.vite == vite, Partita.vite)


func _partite_di_prima() -> void:
	for caso in [["b_livello3", false], ["stage_boss_b", true], ["c_livello1", true], ["e_livello2", true]]:
		Partita.nuova_partita()
		Partita.livello_corrente = "res://scenes/%s.tscn" % caso[0]
		var d: Dictionary = Partita.istantanea()
		Partita.nuova_partita()
		Partita.ripristina(d)
		_verifica("partita salvata in %s senza Valanga: %s" % [caso[0], "la riceve" if caso[1] else "la cerca ancora"], Partita.possiede("valanga") == caso[1], Partita.armi_possedute)


func _carica(scena: String) -> void:
	if liv:
		liv.queue_free()
		await process_frame
	Partita.nuova_partita()
	liv = load(scena).instantiate()
	root.add_child(liv)
	nives = liv.nives
	await _attendi(5)
	for c in get_nodes_in_group("creatura"):
		c.queue_free()
	Partita.vite = 99


func _metti(p: Vector2) -> void:
	_lascia()
	nives.global_position = Vector2(p.x * U, -(p.y + 0.3) * U)
	nives.velocity = Vector2.ZERO
	await _attendi(20)
	Input.action_press("destra")
	await _attendi(3)
	_lascia()
	await _attendi(8)


func _impugna(arma: String) -> void:
	if not Partita.possiede(arma):
		Partita.armi_possedute.append(arma)
	Partita.messe_via.clear()
	Partita.arma = arma


func _spara(arma: String, passi: int) -> void:
	_impugna(arma)
	Input.action_press("sparo")
	await _attendi(passi)
	Input.action_release("sparo")
	await _attendi(10)


func _lascia() -> void:
	for a in ["destra", "sinistra", "salto", "sparo", "rotola"]:
		Input.action_release(a)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(cosa: String, ok: bool, visto: Variant) -> void:
	print("  %s %s%s" % ["ok" if ok else "NO", cosa, "" if ok else "  -> %s" % str(visto)])
	if not ok:
		falliti += 1
