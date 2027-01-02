extends SceneTree
## Dal fondale del livello a quello dell'arena, e ritorno: la dissolvenza va a tempo, non resta a metà, e quando il boss
## si sveglia o è sconfitto l'inquadratura plana invece di saltare. LIVELLO=<scena> per provarne uno solo.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_fondale_arena.gd

const U := 29.0
## Livello, punto fuori dall'arena, quota; e se vinto il boss si prosegue fino a uscire dall'arena.
const TAPPE := {
	"livello2": [383.0, 0.0, false], "livello3": [540.6, 14.0, false],
	"b_livello1": [389.5, 18.0, false], "b_livello2": [378.0, 13.0, false], "b_livello3": [536.0, -34.0, false],
	"c_livello1": [388.0, 1.6, false], "c_livello2": [317.0, 16.0, false], "c_livello3": [482.0, 2.4, true],
	"d_livello1": [386.0, -1.2, false], "d_livello2": [317.0, 15.0, false], "d_livello3": [480.0, 6.0, true],
	"e_livello1": [384.0, 10.4, false], "e_livello2": [310.0, 15.0, false], "e_livello3": [528.0, -1.0, false],
	"livello1": [677.0, 23.0, false],
}
const SCATTO_MAX := 16.0  # pixel in un fotogramma: corsa più planata
var falliti := 0


func _initialize() -> void:
	_vai.call_deferred()


func _vai() -> void:
	var solo := OS.get_environment("LIVELLO")
	for nome in TAPPE:
		if solo == "" or solo == nome:
			await _tappa(nome, TAPPE[nome])
	print("RISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "FALLITO", falliti])
	quit(1 if falliti else 0)


func _tappa(nome: String, dati: Array) -> void:
	var partita := root.get_node("Partita")
	var liv: Node2D = load("res://scenes/%s.tscn" % nome).instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	partita.stato = partita.Stato.GIOCO
	await physics_frame
	var n = liv.nives
	n.global_position = Vector2(dati[0] * U, -dati[1] * U - 3)
	n.velocity = Vector2.ZERO
	n.punto_ripartenza = n.global_position
	liv.camera.global_position = n.global_position
	for i in 40:
		n._invulnerabile = 2.0
		await physics_frame
	var fuori: bool = liv._k_fondale == 0.0
	_verifica(nome + ": ripartendo il fondale è già deciso", liv._k_fondale in [0.0, 1.0], liv._k_fondale)
	Input.action_press("destra")
	var svegliato := -1
	var vinto := -1
	var a_meta := 0
	var passo_k := 0.0
	var scatto := 0.0
	var k_prima: float = liv._k_fondale
	var vista: Vector2 = liv.camera.get_screen_center_position()
	var x_prima := 0.0
	var ferma := 0
	var salto := 0
	for i in 1100:
		await process_frame
		n._invulnerabile = 2.0
		var x: float = n.global_position.x
		ferma = ferma + 1 if absf(x - x_prima) < 0.5 else 0
		x_prima = x
		# contro un gradino: salto pieno e, in cima, il secondo salto verso l'alto
		salto = salto + 1 if salto > 0 else int(ferma > 8)
		if salto in [1, 24]:
			Input.action_press("salto")
			if salto == 24:
				Input.action_press("su")
		elif salto in [21, 44]:
			Input.action_release("salto")
			Input.action_release("su")
		elif salto > 80:
			salto = 0
		var k: float = liv._k_fondale
		a_meta += int(k > 0.0 and k < 1.0 and vinto < 0)
		passo_k = maxf(passo_k, absf(k - k_prima))
		k_prima = k
		var ora: Vector2 = liv.camera.get_screen_center_position()
		if _senza_scossa():
			scatto = maxf(scatto, maxf(absf(ora.x - vista.x), absf(ora.y - vista.y)))
		vista = ora
		if svegliato < 0 and liv.combattimento:
			svegliato = i
			_verifica(nome + ": quando il boss si sveglia il fondale dell'arena c'è", k > 0.8, k)
		if svegliato >= 0 and i == svegliato + 100:
			if liv.has_method("_sentinella_vinta"):
				liv._sentinella_vinta()
			else:
				var b = liv.boss
				liv._su_boss_sconfitto()
				b.queue_free()
			vinto = i
		if vinto >= 0 and i > vinto + (280 if dati[2] else 100):
			break
	for tasto in ["destra", "salto", "su"]:
		Input.action_release(tasto)
	_verifica(nome + ": il boss si è svegliato ed è stato battuto", vinto > 0)
	if fuori:
		_verifica(nome + ": la dissolvenza dura %.1f s" % liv.DISSOLVENZA, absf(a_meta / 60.0 - liv.DISSOLVENZA) < 0.1, a_meta / 60.0)
	_verifica(nome + ": il fondale non cambia di colpo", passo_k < 0.02, passo_k)
	_verifica(nome + ": l'inquadratura non salta", scatto < SCATTO_MAX, scatto)
	if dati[2]:
		_verifica(nome + ": oltre l'arena torna il fondale del livello", liv._k_fondale == 0.0, liv._k_fondale)
	liv.queue_free()
	await process_frame
	await process_frame


## Durante una scossa l'inquadratura trema apposta.
func _senza_scossa() -> bool:
	return load("res://scripts/effetti.gd").scossa <= 0.0


func _verifica(cosa: String, bene: bool, valore = null) -> void:
	if not bene:
		falliti += 1
	print("  %s %s%s" % ["ok " if bene else "NO ", cosa, "" if valore == null or bene else "  -> %s" % [valore]])
