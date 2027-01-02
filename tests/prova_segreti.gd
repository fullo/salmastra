extends SceneTree
## Prove dei segreti e delle armi da ricomporre (regole in partita.gd, scrigni in segreto.gd).
##   godot --headless --path . --fixed-fps 60 -s tests/prova_segreti.gd

const U := 29.0
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	var liv = load("res://scenes/livello1.tscn").instantiate()
	root.add_child(liv)
	await _attendi(5)
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.process_mode = Node.PROCESS_MODE_DISABLED
	var nives = liv.nives

	_verifica("si parte con Rosa e Dischi", Partita.armi_possedute == ["rosa", "dischi"] and Partita.arma == "rosa", Partita.armi_possedute)
	Partita.cambia_arma()
	var seconda: String = Partita.arma
	Partita.cambia_arma()
	_verifica("Q alterna solo le armi possedute", seconda == "dischi" and Partita.arma == "rosa", [seconda, Partita.arma])
	_verifica("il livello 1 ha almeno 5 segreti", Partita.segreti_totali >= 5, Partita.segreti_totali)
	_verifica("nel livello 1 si ricompone la Torcia", Partita.armi_da_assemblare == ["fascio"], Partita.armi_da_assemblare)

	# una cassa della Torcia senza Torcia potenzia l'arma in mano
	Partita.potenzia("fascio")
	_verifica("senza Torcia la sua cassa potenzia l'arma in mano", Partita.arma == "rosa" and Partita.livelli_armi["rosa"] == 2, Partita.livelli_armi)

	var segreti: Array = liv.get_children().filter(func(n): return n.is_in_group("segreto") and not n.is_in_group("solo_ripartenza"))
	segreti = segreti.filter(func(n): return n.id != "parete_di_partenza")  # dà sempre la Rosa: prova a parte
	segreti.sort_custom(func(a, b): return a.position.x < b.position.x)
	# tocca i primi tre segreti: tre pezzi e la Torcia è ricomposta
	for i in 3:
		await _tocca(nives, segreti[i])
		if i < 2:
			_verifica("segreto %d: pezzo %d/3" % [i + 1, i + 1], Partita.pezzi.get("fascio", 0) == i + 1 and not Partita.possiede("fascio"), Partita.pezzi)
	_verifica("al terzo pezzo la Torcia è ricomposta, e in mano resta l'arma di prima", Partita.possiede("fascio") and Partita.arma == "rosa", [Partita.armi_possedute, Partita.arma])
	# il quarto dà il premio suo
	var lanterna_prima: float = Partita.lanterna_max
	await _tocca(nives, segreti[3])
	await _attendi(60)
	_verifica("a Torcia completa il segreto dà il suo premio (olio della lanterna)", Partita.lanterna_max > lanterna_prima, [lanterna_prima, Partita.lanterna_max])
	_verifica("un segreto si conta una volta sola", Partita.scopri_segreto(segreti[3].id, "rosa").is_empty() and Partita.segreti_livello.size() == 4, Partita.segreti_livello.size())

	# pezzi mancati: si recuperano nei segreti dei livelli dopo, al posto dei potenziamenti
	Partita.nuova_partita()
	Partita.inizia_livello("livello1", 6, ["fascio"])
	Partita.scopri_segreto("a", "rosa")
	Partita.inizia_livello("livello2", 5, [])
	var e: Dictionary = Partita.scopri_segreto("b", "dischi")
	_verifica("nel livello dopo il segreto dà il pezzo mancante", e.get("tipo") == "pezzo" and Partita.pezzi["fascio"] == 2, e)
	_verifica("il contatore del livello riparte", Partita.segreti_livello.size() == 1 and Partita.segreti_totali == 5, Partita.segreti_livello)

	# la parete falsa cede ai colpi anche senza Torcia
	var falsa = get_nodes_in_group("falsa")[0]
	for i in 8:
		falsa.incrina(1)
	_verifica("la parete falsa cede dopo 8 colpi", not falsa.is_in_group("falsa"), falsa.is_in_group("falsa"))

	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _tocca(nives, s) -> void:
	nives.global_position = s.global_position + Vector2(0, -2)
	nives.velocity = Vector2.ZERO
	await _attendi(6)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
