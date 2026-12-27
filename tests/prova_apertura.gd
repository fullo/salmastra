extends SceneTree
## Prova della scena d'apertura, della mappa e degli scoppi disegnati.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_apertura.gd

var falliti := 0
var gioco: Node
var Partita: Node:
	get: return root.get_node("/root/Partita")


func _verifica(cosa: String, vero: bool, visto = "") -> void:
	print(("ok   " if vero else "NO   ") + cosa + ("" if vero else "  -> %s" % [visto]))
	falliti += 0 if vero else 1


func _attendi(n: int) -> void:
	for i in n: await process_frame


func _premi(azione: String) -> void:
	Input.action_press(azione)
	await _attendi(2)
	Input.action_release(azione)
	await _attendi(2)


func _aperto(percorso: String) -> Node:
	for n in gioco.get_children():
		if n.get_script() and n.get_script().resource_path == percorso and not n.is_queued_for_deletion():
			return n
	return null


func _initialize() -> void:
	await process_frame
	# si caricano qui: prima del primo fotogramma Partita non esiste ancora
	var Gioco: GDScript = load("res://scripts/gioco.gd")
	var Mappa: GDScript = load("res://scripts/mappa.gd")
	var Progressi: GDScript = load("res://scripts/progressi.gd")
	var Scoppi: GDScript = load("res://scripts/effetti.gd")
	Progressi.percorso = "user://prova_apertura.cfg"

	# la mappa segue l'ordine e i nomi delle tappe
	var scene := []
	for eco in Gioco.ECOSISTEMI: scene.append_array(eco)
	_verifica("una tappa sulla mappa per ogni stage", scene.size() == Mappa.TAPPE.size(), Mappa.TAPPE.size())
	for i in scene.size():
		var st: SceneState = load(scene[i]).get_state()
		var testo := ""
		for j in st.get_node_property_count(0):
			if st.get_node_property_name(0, j) == "script":
				testo = st.get_node_property_value(0, j).source_code
		_verifica("nome sulla mappa: %s" % Mappa.TAPPE[i][1], ('nome_livello := "%s"' % Mappa.TAPPE[i][1]) in testo, scene[i])

	gioco = load("res://scenes/main.tscn").instantiate()
	root.add_child(gioco)
	_verifica("nelle prove automatiche i quadri sono spenti", not gioco.con_quadri)
	_verifica("lo sfondo del titolo si vede", gioco._sfondo.visible and not gioco._titolo.visible)
	gioco.con_quadri = true

	# apertura: Spazio avanti, un quadro alla volta, poi si gioca
	gioco._su_scelta("nuova")
	await _attendi(40)
	var ap := _aperto("res://scripts/apertura.gd")
	_verifica("«Nuova partita» apre la scena d'apertura a gioco fermo", ap != null and paused and not Partita.in_gioco())
	for i in 4:
		await _premi("salto")
		await _attendi(20)
	_verifica("Spazio porta all'ultimo quadro", ap.indice == 4, ap.indice)
	await _premi("salto")
	await _attendi(70)
	_verifica("dopo l'ultimo quadro si gioca", Partita.in_gioco() and not paused and _aperto("res://scripts/apertura.gd") == null)
	_verifica("lo sfondo del titolo è sparito", not gioco._strato.visible)

	# la mappa compare solo quando comincia un bioma nuovo
	var con_mappa := range(-1, scene.size() + 1).filter(func(i): return Mappa.cambia_bioma(i))
	_verifica("la mappa compare all'inizio dei biomi dal secondo al quinto", con_mappa == [4, 8, 12, 16], con_mappa)
	Partita.vinci()
	await _attendi(200)
	_verifica("schermata di livello superato", gioco._vittoria_pronta and gioco._titolo.visible and not gioco._sfondo.visible)
	await _premi("salto")
	await _attendi(50)  # mezzo secondo di buio fra le due tappe
	_verifica("dentro il bioma si passa alla tappa seguente senza mappa", gioco._stage == 1 and Partita.in_gioco() and not paused and _aperto("res://scripts/mappa.gd") == null, gioco._stage)
	gioco._vai_allo_stage(3)
	await _attendi(20)
	Partita.vinci()
	await _attendi(200)
	await _premi("salto")
	await _attendi(10)
	var m := _aperto("res://scripts/mappa.gd")
	_verifica("dopo il mega boss si apre la mappa verso la montagna", m != null and m.a == 4)
	await _attendi(420)
	_verifica("la mappa si chiude da sola e comincia la montagna", gioco._stage == 4 and gioco.livello.nome_livello == "I Tornanti" and _aperto("res://scripts/mappa.gd") == null, gioco._stage)

	# Esc salta l'apertura
	gioco._torna_al_primo()
	await _attendi(5)
	gioco._su_scelta("nuova")
	await _attendi(40)
	await _premi("pausa")
	await _attendi(60)
	_verifica("Esc salta l'apertura e il gioco non resta in pausa", Partita.in_gioco() and not paused, Partita.stato)

	# scoppi: ogni striscia si carica e si toglie da sola
	var misure: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/apertura/scoppi/scoppi.json"))
	for n in misure:
		Scoppi.esplosione(gioco.livello, gioco.nives.global_position, Color(1, 0.7, 0.3), 1.0, n)
	await _attendi(60)
	_verifica("gli scoppi spariscono da soli", gioco.livello.get_children().filter(func(x): return x is Sprite2D and x.get("misura") != null).is_empty())
	Progressi.cancella()
	print("RISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "FALLITO", falliti])
	quit(falliti)
