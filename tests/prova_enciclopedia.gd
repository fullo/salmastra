extends SceneTree
## Prova dell'Enciclopedia: conteggio delle uccisioni per ogni specie, sblocco delle armi, menu, file su disco.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_enciclopedia.gd

const FILE := "user://prova_enciclopedia.cfg"
const FILE_PARTITA := "user://prova_enciclopedia_partita.cfg"
const Bestiario := preload("res://scripts/schede/bestiario.gd")
const Progressi := preload("res://scripts/progressi.gd")
var falliti := 0
var gioco: Node
var Partita: Node:
	get: return root.get_node("/root/Partita")
var Schede: Node:
	get: return root.get_node("/root/Schede")


func _initialize() -> void:
	await process_frame
	Schede.percorso = FILE
	Progressi.percorso = FILE_PARTITA
	_pulisci()
	_catalogo()
	gioco = load("res://scenes/main.tscn").instantiate()
	root.add_child(gioco)
	gioco.salva_su_disco = false
	await _attendi(20)
	_verifica("mai giocato: niente Enciclopedia nel titolo", not "enciclopedia" in _nomi(), _nomi())
	gioco._nuova_partita()
	await _attendi(10)

	# armi: si scopre un livello alla volta
	_verifica("le armi di partenza sono al livello I", Schede.armi == {"rosa": 1, "dischi": 1}, Schede.armi)
	Partita.arma = "dischi"
	Partita.potenzia("dischi")
	_verifica("il potenziamento scopre il livello II", Schede.livello_arma("dischi") == 2 and Schede.livello_arma("rosa") == 1, Schede.armi)
	Partita.livelli_armi["rosa"] = 5
	Partita.cambiato.emit()
	_verifica("nel primo bioma la Rosa non scopre il V", Schede.livello_arma("rosa") == 4, Schede.armi)
	var qui: String = Partita.livello_corrente
	Partita.inizia_livello("res://scenes/b_livello1.tscn", 0, [])
	_verifica("entrando nella montagna sì", Schede.livello_arma("rosa") == 5, Schede.armi)
	Partita.inizia_livello(qui, 0, [])
	_verifica("un'arma non trovata resta ignota", Schede.livello_arma("eco") == 0, Schede.armi)

	# un mostro ancora vivo, o tolto di scena vivo, non conta
	var vivo := await _crea(Bestiario.voce("scarabeo"))
	vivo.queue_free()
	await _attendi(5)
	_verifica("un mostro che esce di scena vivo non conta", Schede.quanti("scarabeo") == 0, Schede.uccisi)

	# ogni specie comune, uccisa davvero: tutte insieme, lontane una dall'altra
	var nodi := {}
	for v in Bestiario.VOCI:
		if not v.has("boss"):
			nodi[v["id"]] = await _crea(v, nodi.size())
	for giro in 420:
		gioco.nives.set("_invulnerabile", 2.0)
		Partita.energia = Partita.ENERGIA_MAX
		for id in nodi:
			if is_instance_valid(nodi[id]) and nodi[id].get("attivo"):
				nodi[id].urto(50)
				nodi[id].colpisci(50)
		await physics_frame
	for id in nodi:
		_verifica("%s: un'uccisione contata" % id, Schede.quanti(id) == 1, Schede.quanti(id))

	# i boss avvisano con un segnale: si aggancia e si conta una volta
	for v in Bestiario.VOCI:
		if v.has("boss") and v["id"] != "sentinella":
			var finto: Node = load(v["script"]).new()
			_verifica("%s: riconosciuto, con un segnale di sconfitta" % v["id"], Bestiario.riconosci(finto) == v and (finto.has_signal("sconfitto") or finto.has_signal("sconfitta")), Bestiario.riconosci(finto).get("id"))
			finto.free()
	var boss := Finto.new()
	boss.set_meta("voce", "manta")
	boss.add_to_group("boss")
	gioco.livello.add_child(boss)
	await _attendi(20)
	boss.sconfitta.emit()
	boss.queue_free()
	await _attendi(5)
	_verifica("un boss senza scheda non rompe il conteggio", not Schede.uccisi.has(""), Schede.uccisi.size())
	Schede.conta(Bestiario.voce("manta"))
	_verifica("un boss si completa alla prima sconfitta", Schede.completa(Bestiario.voce("manta")), Schede.quanti("manta"))
	var sentinella: Node = load(Bestiario.M).new()
	sentinella.specie = "corazza"
	sentinella.sentinella = true
	sentinella.position = gioco.nives.position + Vector2(1500, 0)
	gioco.livello.add_child(sentinella)
	await _attendi(20)
	_verifica("energia della Sentinella uguale alla scheda", sentinella.vita_max == Bestiario.energia(Bestiario.voce("sentinella"))[0], sentinella.vita_max)
	sentinella.con_scudo = false
	sentinella.colpisci(999)
	for i in 120: await physics_frame
	_verifica("la Sentinella conta per sé, non come Corazza", Schede.quanti("sentinella") == 1 and Schede.quanti("corazza") == 1, [Schede.quanti("sentinella"), Schede.quanti("corazza")])

	# scheda completa alla soglia
	var sca := Bestiario.voce("scarabeo")
	for i in Bestiario.da_uccidere(sca) - 2:
		Schede.conta(sca)
	_verifica("una prima della soglia: tattica ancora nascosta", not Schede.completa(sca), Schede.quanti("scarabeo"))
	Schede.conta(sca)
	_verifica("alla soglia: scheda completa", Schede.completa(sca), Schede.quanti("scarabeo"))
	gioco.solo_boss = true
	Schede.conta(sca)
	gioco.solo_boss = false
	_verifica("con --boss non si conta", Schede.quanti("scarabeo") == Bestiario.da_uccidere(sca), Schede.quanti("scarabeo"))

	# menu, dalla pausa
	await _attendi(20)
	await _premi("pausa")
	await _attendi(15)
	while gioco.menu.voci[gioco.menu.indice][0] != "enciclopedia":
		await _premi("menu_giu")
	await _premi("conferma")
	var e: Control = gioco.menu._enciclopedia
	_verifica("si apre sulle armi", e.visible and e.sezione == 0 and e._voci.size() == Partita.ARMI.size(), e.sezione)
	await _premi("menu_sinistra")
	_verifica("a sinistra: l'ultimo bioma", e.sezione == 5, e.sezione)
	await _premi("menu_destra")
	await _premi("menu_destra")
	_verifica("a destra: il primo bioma", e.sezione == 1 and e._nome(0) == "Scarabeo di sale", e.sezione)
	for s in 6:  # ogni scheda si disegna senza errori
		e._apri_sezione(s)
		for i in e._voci.size() + 1:
			await process_frame
			e.muovi(1)
	await _premi("menu_su")
	_verifica("su dalla prima voce: Indietro", e.su_indietro(), e.indice)
	await _premi("conferma")
	_verifica("Indietro torna alla pausa, sulla voce di prima", gioco.menu.pagina == "pausa" and not e.visible and gioco.menu.voci[gioco.menu.indice][0] == "enciclopedia", gioco.menu.pagina)
	await _premi("conferma")
	await _premi("indietro")
	_verifica("anche Esc torna alla pausa", gioco.menu.pagina == "pausa" and not e.visible, gioco.menu.pagina)
	await _premi("indietro")
	await _attendi(5)
	_verifica("e poi si riprende a giocare", not paused and Partita.in_gioco(), paused)
	gioco._mostra_titolo()
	_verifica("nel titolo ora c'è", "enciclopedia" in _nomi(), _nomi())

	# disco
	_verifica("nelle prove non si scrive", not FileAccess.file_exists(FILE), FILE)
	Schede.su_disco = true
	Schede.salva()
	var armi: Dictionary = Schede.armi.duplicate()
	var uccisi: Dictionary = Schede.uccisi.duplicate()
	Schede.carica()
	_verifica("riaprendo si ritrova tutto", Schede.armi == armi and Schede.uccisi == uccisi, Schede.armi)
	Partita.nuova_partita()
	_verifica("ricominciando da capo l'Enciclopedia resta", Schede.armi == armi and Schede.uccisi == uccisi, Schede.armi)
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string("[enciclopedia]\narmi={\"rosa\": \"x\", \"boh\": 2, 3: 1, \"eco\": 2}\nuccisi=[1]\n")
	f.close()
	Schede.carica()
	_verifica("un file rovinato: si tiene solo ciò che ha senso", Schede.armi == {"eco": 2} and Schede.uccisi.is_empty(), Schede.armi)

	# partita salvata prima che esistesse l'Enciclopedia
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	Partita.armi_possedute = ["rosa", "dischi", "fascio"]
	Partita.livelli_armi["fascio"] = 2
	Progressi.scrivi({"scena": "res://scenes/b_livello1.tscn", "nome": "x", "partita": Partita.istantanea()})
	Schede.carica()
	_verifica("dalla partita vecchia: armi, e mostri degli stage superati", Schede.livello_arma("fascio") == 2 and Schede.quanti("paguro") == 1 and Schede.quanti("ariete") == 0 and not Schede.completa(sca), Schede.uccisi)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	var vecchia: Dictionary = Partita.istantanea()
	vecchia.erase("rosa_a_cinque")
	vecchia["livelli_armi"] = {"rosa": 2}
	Progressi.scrivi({"scena": "res://scenes/b_livello1.tscn", "nome": "x", "partita": vecchia})
	Schede.carica()
	_verifica("Rosa II di prima vale III", Schede.livello_arma("rosa") == 3, Schede.armi)

	_pulisci()
	print("RISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "FALLITO", falliti])
	quit(1 if falliti else 0)


## Boss di prova: un nodo che nessuna scheda descrive.
class Finto extends Node2D:
	signal sconfitta


func _catalogo() -> void:
	var visti := {}
	for v in Bestiario.VOCI:
		var ok: bool = not visti.has(v["id"]) and v["storia"].length() <= 120 and (v["fa"] + v["batte"]).length() <= 300 and Bestiario.energia(v)[0] > 0
		for p in v["pezzi"] if v.has("pezzi") else [[v["ritratto"][0], 0, 0, v["ritratto"][1]]]:
			var tex: Texture2D = load("res://assets/" + p[0])
			ok = ok and tex != null and tex.get_width() % int(p[3]) == 0
		visti[v["id"]] = true
		if not ok:
			_verifica("scheda di %s" % v["id"], false, [v["storia"].length(), (v["fa"] + v["batte"]).length()])
	_verifica("62 schede con ritratto, testi a misura ed energia", visti.size() == 62, visti.size())
	for script in [Bestiario.M, Bestiario.PORTO, Bestiario.TEMPESTA, Bestiario.MONTE, Bestiario.MONTE2, Bestiario.CRESTA, Bestiario.GROTTA, Bestiario.BOSCO, Bestiario.CRISTALLI, Bestiario.DESERTO, Bestiario.FULMINI, Bestiario.VENTO, Bestiario.CITTA, Bestiario.CONDOTTE, Bestiario.CANTIERE]:
		for specie in load(script).get_script_constant_map()["VITA"]:
			_verifica("%s ha la sua scheda" % specie, visti.has(specie), script)


func _crea(v: Dictionary, posto := 0) -> Node2D:
	var c: Node2D = load(v["script"]).new()
	c.specie = v["id"]
	c.position = gioco.nives.position + Vector2(400 + posto * 200, -40)
	if v["id"] in ["verme", "anguilla"]:  # escono allo scoperto solo se Nives è vicina
		c.position = gioco.nives.position + Vector2(90, 0)
	gioco.livello.add_child(c)
	await _attendi(8)
	return c


func _pulisci() -> void:
	for f in [FILE, FILE_PARTITA]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _nomi() -> Array:
	return gioco.menu.voci.map(func(x): return x[0])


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
