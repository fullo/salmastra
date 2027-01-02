extends SceneTree
## Dopo una caduta in un baratro si riparte dalla lanterna e ci si resta, in piedi o in forma raccolta.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_ricaduta.gd
## Prova ogni tappa che ha baratri; STAGE=<numero da 0> ne prova una sola.

## nome, tasto tenuto durante la caduta, tasto tenuto alla ripartenza
const CASI := [
	["in piedi", "", ""],
	["in piedi, poi si raccoglie", "", "rotola"],
	["raccolta, tasto lasciato nel buio", "rotola", ""],
	["raccolta, tasto sempre premuto", "rotola", "rotola"],
]
var gioco
var Partita
var fallite := 0
var provati := 0


func _verifica(nome: String, ok: bool, dettaglio = "") -> void:
	print(("  OK  " if ok else "  NO  ") + nome + ("" if ok else "  -> " + str(dettaglio)))
	if not ok:
		fallite += 1


func _attendi(n: int) -> void:
	for i in n: await physics_frame


func _initialize():
	await process_frame
	Partita = root.get_node("Partita")
	gioco = load("res://scenes/main.tscn").instantiate()
	root.add_child(gioco)
	await _attendi(5)
	var tappe: Array = gioco.sequenza()
	var sola := OS.get_environment("STAGE")
	for i in tappe.size():
		if sola != "" and sola.to_int() != i:
			continue
		gioco._stage = i
		gioco.scena_livello = tappe[i]
		gioco._carica_livello()
		gioco._nuova_partita()
		await _attendi(30)
		var baratri := get_nodes_in_group("baratro").filter(func(a): return gioco.livello.is_ancestor_of(a))
		if not baratri.is_empty():
			await _tappa(tappe[i].get_file().get_basename(), baratri)
	if sola == "":  # gli stage dei grandi boss non hanno baratri
		_verifica("almeno un baratro provato", provati > 0)
	print("RISULTATO: %s (%d prove fallite)" % ["OK" if fallite == 0 else "FALLITO", fallite])
	quit(1 if fallite else 0)


func _tappa(nome: String, baratri: Array) -> void:
	var nives = gioco.nives
	for k in baratri.size():
		for caso in (CASI if k == 0 else [CASI[2]]):  # il caso che falliva, in ogni baratro
			provati += 1
			Partita.vite = 9
			Partita.energia = Partita.ENERGIA_MAX
			nives._invulnerabile = 1000.0
			nives.global_position = baratri[k].global_position + Vector2(0, -60)
			nives.velocity = Vector2(0, 300)
			if caso[1]:
				Input.action_press(caso[1])
			for j in 200:
				if Partita.stato == Partita.Stato.CADUTA:
					break
				await physics_frame
			var caduta: bool = Partita.stato == Partita.Stato.CADUTA and Partita.causa == "vuoto"
			for j in 200:
				if gioco._da_continuare:
					break
				await physics_frame
			if caso[2] == "":
				Input.action_release("rotola")
			else:
				Input.action_press(caso[2])
			for j in 60:
				if not gioco._da_continuare:
					break
				Input.action_press("conferma")
				await process_frame
				Input.action_release("conferma")
				await process_frame
			await _attendi(45)
			var d: float = nives.global_position.distance_to(nives.punto_ripartenza)
			_verifica("%s, baratro %d: %s" % [nome, k + 1, caso[0]], caduta and Partita.vite == 8 and Partita.stato == Partita.Stato.GIOCO and nives.raccolta == (caso[2] == "rotola") and d < 60.0,
				{"caduta": caduta, "vite": Partita.vite, "stato": Partita.stato, "raccolta": nives.raccolta, "distanza": d})
			Input.action_release("rotola")
			for j in 400:  # se è ricaduta, si aspetta che torni in gioco prima del caso seguente
				if Partita.stato == Partita.Stato.GIOCO and not paused:
					break
				if gioco._da_continuare:
					Input.action_press("conferma")
					await process_frame
					Input.action_release("conferma")
				await physics_frame
			await _attendi(20)
