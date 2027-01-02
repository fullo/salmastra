extends SceneTree
## Prova del limite di quattro armi: la scelta alla quinta raccolta, l'arsenale da ricomporre dopo il boss di ogni
## bioma, il salvataggio e la Torcia a metà danno (docs/gameplay/arsenale.md).
##   godot --headless --path . --fixed-fps 60 -s tests/prova_arsenale.gd

const FILE := "user://prova_arsenale.cfg"
const Progressi := preload("res://scripts/progressi.gd")
var falliti := 0
var gioco: Node
var Partita: Node:
	get: return root.get_node("/root/Partita")


func _initialize() -> void:
	await process_frame
	Progressi.percorso = FILE
	Progressi.cancella()
	await _apri_gioco()
	await _scegli("nuova")
	await _attendi(5)

	# --- regole ---
	_verifica("si parte portando Rosa e Dischi", Partita.armi_portate() == ["rosa", "dischi"], Partita.armi_portate())
	for a in ["fascio", "valanga", "eco"]:
		_trova(a)
	await _attendi(20)
	_verifica("con quattro armi e la Torcia non si sceglie niente", Partita.scelta_armi() == "" and not paused and Partita.armi_portate().size() == 4, Partita.armi_portate())
	Partita.livelli_armi["fascio"] = 3

	# --- la quinta ---
	Partita.vite = 6
	_trova("folgore")
	await _attendi(20)
	_verifica("alla quinta arma il gioco si ferma e chiede", paused and gioco.menu.pagina == "metti_via" and _nomi() == ["rosa", "dischi", "valanga", "eco", "folgore"], _nomi())  # la Torcia non conta
	_verifica("è indicata l'arma nuova", _voce() == "folgore", _voce())
	await _premi("conferma")
	_verifica("un tasto premuto mentre si gioca non sceglie", gioco.menu.pagina == "metti_via", gioco.menu.pagina)
	await _attendi(50)
	await _premi("indietro")
	_verifica("Esc non salta la scelta", paused and gioco.menu.pagina == "metti_via", gioco.menu.pagina)
	# chi chiude il gioco proprio qui ritrova la domanda
	gioco.queue_free()
	paused = false
	await _attendi(3)
	Partita.nuova_partita()
	await _apri_gioco()
	await _scegli("continua")
	await _attendi(80)
	_verifica("riprendendo la partita la domanda torna", paused and gioco.menu.pagina == "metti_via" and Partita.armi_portate().size() == 5, gioco.menu.pagina)
	await _scegli("dischi")
	_verifica("chiede conferma", gioco.menu.pagina == "conferma_via" and Partita.porta("dischi"), gioco.menu.pagina)
	await _scegli("indietro")
	_verifica("col no si torna alla scelta", gioco.menu.pagina == "metti_via" and _voce() == "dischi", _voce())
	await _scegli("dischi")
	await _scegli("via_si")
	await _attendi(15)
	_verifica("messi via i Dischi si riprende a giocare", not paused and Partita.in_gioco() and Partita.armi_portate() == ["rosa", "valanga", "eco", "folgore"] and Partita.porta("fascio"), Partita.armi_portate())
	_verifica("i Dischi restano trovati", Partita.possiede("dischi") and Partita.livelli_armi["fascio"] == 3, Partita.livelli_armi)
	_verifica("la scelta è salvata", Progressi.leggi()["partita"]["messe_via"] == ["dischi"], Progressi.leggi()["partita"]["messe_via"])
	var giro := []
	for i in 4:
		giro.append(Partita.arma)
		Partita.cambia_arma()
	giro.sort()
	_verifica("Q gira solo fra le quattro", giro == ["eco", "folgore", "rosa", "valanga"], giro)
	Partita.arma = "rosa"
	var livello_rosa: int = Partita.livelli_armi["rosa"]
	var livello_dischi: int = Partita.livelli_armi["dischi"]
	_verifica("la cassa di un'arma messa via potenzia quella in mano", Partita.potenzia("dischi") == "rosa" and Partita.livelli_armi["rosa"] == mini(livello_rosa + 1, 5) and Partita.livelli_armi["dischi"] == livello_dischi, Partita.livelli_armi)
	Partita.inizia_livello("prova", 5, ["fascio"])
	_verifica("un'arma messa via non torna da assemblare", not "fascio" in Partita.armi_da_assemblare, Partita.armi_da_assemblare)

	# --- fine di un livello qualunque, poi del boss di bioma ---
	var seq: Array = gioco.sequenza()
	await _supera(0)
	_verifica("dopo un livello normale non si sceglie", not paused and gioco.livello.scene_file_path == seq[1], gioco.menu.pagina)
	gioco._vai_allo_stage(3)
	await _attendi(15)
	Partita.vinci()
	await _attendi(5)
	_verifica("battuto il boss, l'arsenale da rifare è salvato con lo stage seguente", Progressi.leggi()["partita"]["arsenale_da_rifare"] and Progressi.leggi()["scena"] == seq[4], Progressi.leggi()["scena"])
	await _attendi(200)
	await _premi("salto")
	await _attendi(70)
	_verifica("prima del bioma nuovo si ricompone l'arsenale", paused and gioco.menu.pagina == "arsenale" and gioco.livello.scene_file_path == seq[4] and _voce() == "armi_scelte", gioco.menu.pagina)
	_verifica("ci sono tutte le armi trovate, non la Torcia", _nomi() == ["rosa", "dischi", "valanga", "eco", "folgore", "armi_scelte"], _nomi())
	await _scegli("dischi")
	_verifica("una quinta non entra", not Partita.porta("dischi"), Partita.armi_portate())
	await _scegli("rosa")
	_verifica("tolta la Rosa, in mano c'è un'altra arma", not Partita.porta("rosa") and Partita.porta(Partita.arma), Partita.arma)
	await _scegli("armi_scelte")
	_verifica("con tre armi non si riparte", paused and gioco.menu.pagina == "arsenale", Partita.armi_portate())
	await _scegli("dischi")
	await _premi("indietro")
	_verifica("Esc non chiude l'arsenale", paused and gioco.menu.pagina == "arsenale", gioco.menu.pagina)
	await _scegli("armi_scelte")
	await _attendi(15)
	_verifica("si riparte con le quattro scelte", not paused and Partita.in_gioco() and Partita.armi_portate() == ["dischi", "valanga", "eco", "folgore"] and not Partita.arsenale_da_rifare, Partita.armi_portate())
	_verifica("e i potenziamenti sono quelli di prima", Partita.livelli_armi["fascio"] == 3, Partita.livelli_armi)

	# --- salvataggio di una versione precedente ---
	var vecchia: Dictionary = Partita.istantanea()
	vecchia.erase("messe_via")
	vecchia.erase("arsenale_da_rifare")
	vecchia["armi_possedute"] = ["rosa", "dischi", "fascio", "valanga", "eco", "folgore"]
	Partita.ripristina(vecchia)
	_verifica("una partita della 0.8 con sei armi fa ricomporre l'arsenale", Partita.scelta_armi() == "arsenale" and Partita.armi_portate().size() == 5, Partita.armi_portate())
	vecchia["armi_possedute"] = ["rosa", "dischi", "fascio"]
	Partita.ripristina(vecchia)
	_verifica("con tre armi no", Partita.scelta_armi() == "", Partita.armi_portate())

	# --- partite di prima del velo d'ombra: senza la Torcia, o con la Torcia messa via, ci si fermerebbe davanti ai boss
	vecchia["livello_corrente"] = "res://scenes/b_livello2.tscn"
	vecchia["armi_possedute"] = ["rosa", "dischi", "valanga"]
	vecchia["armi_da_assemblare"] = ["fascio"]
	Partita.ripristina(vecchia)
	_verifica("chi era oltre il primo livello senza Torcia la riceve", Partita.porta("fascio") and Partita.armi_da_assemblare.is_empty(), Partita.armi_possedute)
	vecchia["armi_possedute"] = ["rosa", "dischi", "fascio", "valanga", "eco"]
	vecchia["messe_via"] = ["fascio"]
	Partita.ripristina(vecchia)
	_verifica("chi l'aveva messa via la riprende", Partita.porta("fascio") and Partita.scelta_armi() == "" and Partita.armi_portate().size() == 4, Partita.messe_via)
	vecchia["messe_via"] = ["dischi"]
	Partita.ripristina(vecchia)
	_verifica("il posto che occupava la Torcia torna a un'arma messa via", Partita.armi_portate() == ["rosa", "dischi", "valanga", "eco"], Partita.armi_portate())
	vecchia["livello_corrente"] = "res://scenes/livello1.tscn"
	vecchia["armi_possedute"] = ["rosa", "dischi"]
	vecchia["messe_via"] = []
	Partita.ripristina(vecchia)
	_verifica("nel primo livello la Torcia si cerca ancora", not Partita.possiede("fascio"), Partita.armi_possedute)

	# --- la Torcia ---
	Partita.nuova_partita()
	_trova("fascio")
	_verifica("trovata la Torcia, in mano resta l'arma di prima", Partita.arma == "rosa" and Partita.porta("fascio"), Partita.arma)
	var torcia: int = Partita.livelli_armi["fascio"]
	Partita.potenzia("fascio")
	_verifica("la sua cassa la potenzia senza impugnarla", Partita.arma == "rosa" and Partita.livelli_armi["fascio"] == torcia + 1, Partita.livelli_armi)
	for l in [1, 2, 3]:
		_verifica("Torcia %d: metà del danno di prima" % l, is_equal_approx(load("res://scripts/fascio.gd").danno_al_secondo(l), (5.0 + 3.0 * l) * 0.5), load("res://scripts/fascio.gd").danno_al_secondo(l))

	Progressi.cancella()
	print("RISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "FALLITO", falliti])
	quit(1 if falliti else 0)


## Trova i pezzi di un'arma come farebbe Nives, segreto dopo segreto.
func _trova(a: String) -> void:
	Partita.armi_da_assemblare = [a]
	for i in Partita.PEZZI_ARMI[a]:
		Partita.scopri_segreto("%s_%d" % [a, i], "rosa")


func _supera(_i: int) -> void:
	Partita.vinci()
	await _attendi(200)
	await _premi("salto")
	await _attendi(70)


func _apri_gioco() -> void:
	gioco = load("res://scenes/main.tscn").instantiate()
	root.add_child(gioco)
	gioco.salva_su_disco = true
	gioco._mostra_titolo()
	await _attendi(30)


func _nomi() -> Array:
	return gioco.menu.voci.map(func(v): return v[0])


func _voce() -> String:
	return gioco.menu.voci[gioco.menu.indice][0]


func _scegli(voce: String) -> void:
	await _attendi(8)
	for i in gioco.menu.voci.size():
		if _voce() == voce:
			break
		await _premi("menu_giu")
	_verifica("si arriva alla voce %s" % voce, _voce() == voce, _nomi())
	await _premi("conferma")


func _premi(azione: String) -> void:
	await _attendi(8)
	Input.action_press(azione)
	await process_frame
	await process_frame
	Input.action_release(azione)
	await process_frame


func _attendi(n: int) -> void:
	for i in n:
		await process_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
