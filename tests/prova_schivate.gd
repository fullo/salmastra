extends SceneTree
## I colpi dei boss si schivano: un giocatore che reagisce con un attimo di ritardo evita quasi sempre
## i mortai del Paguro e i ventagli di cristalli della Scolopendra; chi resta fermo invece viene colpito.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_schivate.gd

const U := 29.0
const REAZIONE := 0.5  # secondi prima di muoversi, come un giocatore medio
var liv: Node2D
var nives: CharacterBody2D
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	seed(1)
	await _paguro()
	await _scolopendra()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


# --- Mortai del Paguro ----------------------------------------------------------------

func _paguro() -> void:
	liv = load("res://scenes/stage_boss_a.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	Partita.nuova_partita()
	await _metti(Vector2(708, 23.1))
	await _vai_verso(717.0 * U)
	var b: Node2D = liv.boss
	await _attendi(60)
	var fermo := 0
	var schiva := 0
	var salve := 10
	for k in salve * 2:
		var muoviti := k % 2 == 1
		await _prossima_mortai(b)
		var c0: int = nives.colpi_subiti
		var mosso := false
		for i in 150:
			Partita.energia = 100.0
			nives.set("_invulnerabile", 0.0)
			await physics_frame
			var ombre := _ombre()
			if muoviti and not mosso and i == int(REAZIONE * 60) and not ombre.is_empty():
				mosso = true
				# come un giocatore che guarda solo l'ombra sotto di sé: due passi e mezzo, lontano dal paguro
				var via := -1.0 if b.global_position.x > nives.global_position.x else 1.0
				var x := nives.global_position.x + via * 2.5 * U
				if x < b.x_sinistra + 0.8 * U or x > b.x_destra - 0.8 * U:
					x = nives.global_position.x - via * 2.5 * U
				await _vai_verso(x)
		var colpi: int = nives.colpi_subiti - c0
		if OS.get_environment("DEBUG") != "":
			print("salva ", k, " muovi ", muoviti, " colpi ", colpi, " nives ", nives.global_position.x / U, " boss ", b.global_position.x / U, " stato ", b.stato, " ombre ", _ombre().map(func(o): return o.position.x / U))
		if muoviti:
			schiva += colpi
		else:
			fermo += colpi
	print("   mortai: colpi da fermo %d su %d salve, spostandosi %d" % [fermo, salve, schiva])
	_verifica("chi resta fermo sotto i mortai viene colpito", fermo >= salve - 1, fermo)
	_verifica("chi si sposta dall'ombra con un attimo di ritardo li evita quasi sempre", schiva <= 1, schiva)
	liv.queue_free()
	await _attendi(5)


func _prossima_mortai(b: Node) -> void:
	for i in 900:
		if b.stato == "attesa":
			break
		Partita.energia = 100.0
		await physics_frame
	for n in get_nodes_in_group("proiettile_nemico"):
		n.queue_free()
	b._mossa = 1  # mortai
	b._attesa = 0.0
	# Nives sotto il paguro, a qualche passo, ferma
	await _metti(Vector2(b.global_position.x / U - 5.0, 23.1))
	for i in 120:
		if b.stato == "mortai":
			break
		await physics_frame


func _ombre() -> Array:
	return liv.get_children().filter(func(c): return c.has_method("_pianta_ancora") and not c.grande)


## Il punto più vicino, dentro l'arena, lontano almeno 1,8 unità da tutte le ombre e dal paguro.
func _posto_libero(b: Node, ombre: Array) -> float:
	var migliore := nives.global_position.x
	var dist := 1e9
	var x: float = b.x_sinistra + 0.8 * U
	while x < b.x_destra - 0.8 * U:
		var ok := absf(x - b.global_position.x) > 4.5 * U  # e non addosso al paguro
		for o in ombre:
			if absf(o.position.x - x) < 1.8 * U:
				ok = false
		if ok and absf(x - nives.global_position.x) < dist:
			dist = absf(x - nives.global_position.x)
			migliore = x
		x += 0.25 * U
	return migliore


# --- Cristalli della Scolopendra ------------------------------------------------------

func _scolopendra() -> void:
	liv = load("res://scenes/livello2.tscn").instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.process_mode = Node.PROCESS_MODE_DISABLED
	Partita.nuova_partita()
	nives.global_position = Vector2(406 * U, -(-6 + 0.1) * U)
	nives.punto_ripartenza = Vector2(394 * U, 0)
	await _attendi(120)
	Input.action_press("destra")
	await _attendi(30)
	Input.action_release("destra")
	await _attendi(10)
	var b: Node2D = liv.boss
	var fermo := 0
	var schiva := 0
	var giri := 4
	for k in giri * 2:
		var muoviti := k % 2 == 1
		for i in 60 * 40:
			Partita.energia = 100.0
			if b.stato == "sputo" and b.testa.y < b.suolo - 3.0 * U:
				break
			await physics_frame
		for n in get_nodes_in_group("proiettile_nemico"):
			n.queue_free()
		var lato := 1.0 if b.testa.x < (liv.camera.limit_left + liv.camera.limit_right) * 0.5 else -1.0
		await _metti(Vector2(b.testa.x / U + lato * 6.0, b.suolo / -U + 0.1))
		var c0: int = nives.colpi_subiti
		var visti := 0
		var reazione := -1
		while b.stato == "sputo":
			Partita.energia = 100.0
			nives.set("_invulnerabile", 0.0)
			await physics_frame
			var n := get_nodes_in_group("proiettile_nemico").size()
			if n > visti:
				reazione = int(REAZIONE * 60)
			visti = n
			if muoviti and reazione == 0:
				# esce dai segni a terra, verso il punto libero più vicino
				var segni := get_nodes_in_group("segno_cristallo")
				await _vai_verso(_fuori_dai_segni(b, segni))
			reazione -= 1
		var colpi: int = nives.colpi_subiti - c0
		if OS.get_environment("DEBUG") != "":
			print("sputo ", k, " muovi ", muoviti, " colpi ", colpi, " nives ", nives.global_position / U, " testa ", b.testa / U, " suolo ", b.suolo / U, " limiti ", liv.camera.limit_left / U, " ", liv.camera.limit_right / U)
		if muoviti:
			schiva += colpi
		else:
			fermo += colpi
	print("   cristalli: colpi da fermo %d in %d sputi, spostandosi %d" % [fermo, giri, schiva])
	_verifica("chi resta fermo davanti alla Scolopendra prende i cristalli", fermo >= giri * 2, fermo)
	_verifica("chi fa un passo di lato a ogni ventaglio ne prende al massimo uno ogni due sputi", schiva <= giri / 2, schiva)


func _fuori_dai_segni(b: Node, segni: Array) -> float:
	var migliore := nives.global_position.x
	var dist := 1e9
	var x: float = b.x_sinistra + 0.8 * U
	while x < b.x_destra - 0.8 * U:
		var ok := absf(x - b.testa.x) > 2.0 * U
		for sg in segni:
			if absf(sg.position.x - x) < 1.3 * U:
				ok = false
		if ok and absf(x - nives.global_position.x) < dist:
			dist = absf(x - nives.global_position.x)
			migliore = x
		x += 0.25 * U
	return migliore


# --- Utilità ----------------------------------------------------------------------------

func _metti(p: Vector2) -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)
	await _attendi(2)
	nives.global_position = Vector2(p.x * U, -p.y * U)
	nives.velocity = Vector2.ZERO
	await _attendi(4)


func _vai_verso(x: float) -> void:
	var az := "destra" if x > nives.global_position.x else "sinistra"
	Input.action_press(az)
	for i in 120:
		if absf(nives.global_position.x - x) < 0.3 * U or (az == "destra") != (x > nives.global_position.x):
			break
		await physics_frame
	Input.action_release(az)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
