extends SceneTree
## Eco, Folgore e Calamita: la lezione, il passaggio obbligato verso il boss e il ritorno a piedi alle lanterne
## (docs/gameplay/armi-di-bioma.md). La Valanga ha la sua, prova_vasi.gd.
##   ARMA=eco|folgore|calamita godot --headless --path . --fixed-fps 60 -s tests/prova_armi_di_bioma.gd
## Senza ARMA le prova tutte; SOLO=ritorno salta il resto; TRACCIA=1 dice dove il ritorno rallenta.

const U := 29.0
## lezione: [livello, da dove si tira, x dell'oggetto]; passaggio: [livello, da dove si tira, x]; ritorno: fin dove si deve arrivare
## (la lanterna col premio più lontana); salti: dove una persona vede che si sale su una trave, e questo giocatore cieco no;
## a_sfera: [da, a] da fare rotolando; magneti: [dove si aspetta raccolta, dove ci si lascia cadere].
const DATI := {
	"eco": {"lezione": ["c_livello1", Vector2(193.2, -1.5), 197.6], "passaggio": ["c_livello3", Vector2(493.4, -1), 497.2], "fino": 97.0,
		"salti": [Vector2(190.6, -4)], "a_sfera": [[156.0, 142.5]]},
	"folgore": {"lezione": ["d_livello1", Vector2(355.2, -5), 358.5], "passaggio": ["d_livello3", Vector2(491.8, -1), 497.6], "fino": 228.0},
	"calamita": {"lezione": ["e_livello1", Vector2(369.9, 10.4), 373.5], "passaggio": ["e_livello3", Vector2(533.6, -1), 537.4], "fino": 172.0,
		"salti": [Vector2(495.6, 21)], "magneti": [[263.0, 246.5], [242.6, 227.4], [234.4, 227.4]]},
}
const ALTRE := ["rosa", "dischi", "fascio", "valanga", "eco", "folgore", "calamita"]
var falliti := 0
var liv: Node2D
var nives: CharacterBody2D
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	await process_frame
	var una := OS.get_environment("ARMA")
	for arma in ([una] if una != "" else DATI.keys()):
		print("== %s" % arma)
		if OS.get_environment("SOLO") != "ritorno":
			await _lezione(arma)
			await _passaggio(arma)
		if OS.get_environment("SOLO") != "armi":
			await _ritorno(arma)
	print("PROVA ARMI DI BIOMA: %s" % ("tutto bene" if falliti == 0 else "%d falliti" % falliti))
	quit(falliti)


func _lezione(arma: String) -> void:
	var d: Array = DATI[arma]["lezione"]
	await _carica(d[0])
	var ombra: Node2D = liv.get_children().filter(func(n): return n.get("mossa") is String and n.mossa == arma)[0]
	await _metti(d[1])
	await _attendi(40)
	_verifica("senza l'arma l'ombra non si vede", ombra._forza == 0.0, ombra._forza)
	_verifica("e nessuno spiega a che cosa serve", not _spiega(), _letto())
	for altra in ALTRE.filter(func(a): return a != arma):
		await _spara(altra, 50)
	_verifica("le altre armi non fanno niente", is_instance_valid(ombra) and not ombra._finita, "aperto")
	_impugna(arma)
	await _metti(d[1])
	await _attendi(40)
	_verifica("con l'arma l'ombra mostra la mossa, e si legge che cosa fare", ombra._forza > 0.5 and _spiega(), _letto())
	await _spara(arma, 2)
	await _attendi(200)
	_verifica("dal posto dell'ombra, al livello I, l'arma funziona", not is_instance_valid(ombra), "chiuso")
	if arma == "eco":
		_verifica("il cristallo vale come segreto", Partita.segreti_livello.has("c1_cristallo_muto"), Partita.segreti_livello)


func _passaggio(arma: String) -> void:
	var d: Array = DATI[arma]["passaggio"]
	await _carica(d[0])
	var varco: Node2D = get_nodes_in_group("vaso_obbligatorio")[0]
	var premi := get_nodes_in_group("lanterna_con_premio")
	_verifica("le lanterne col premio bastano per i pezzi, e brillano", premi.size() >= Partita.PEZZI_ARMI[arma] and premi.all(func(l): return l._chiama()), premi.size())
	await _metti(d[1])
	var lontano := await _prova_a_passare()
	_verifica("senza l'arma non si passa", lontano < d[2] + 0.2, lontano)
	_verifica("dice di tornare indietro, senza spiegare", _letto() != "" and not _spiega(), _letto())
	await _metti(d[1])
	for altra in ALTRE.filter(func(a): return a != arma):
		await _spara(altra, 50)
	_verifica("le altre armi non lo aprono", is_instance_valid(varco) and not varco.get("aperto") and not Partita.presi_livello.has("vaso_grande"), "aperto")
	_impugna(arma)
	_verifica("con l'arma le lanterne tornano normali", not premi.any(func(l): return l._chiama()), "brillano")
	Partita.metti_via(arma)
	_verifica("qui l'arma non si mette via", Partita.porta(arma), Partita.messe_via)
	await _metti(d[1])
	await _spara(arma, 2)
	await _attendi(150)
	_verifica("l'arma lo apre, e resta aperto nel salvataggio", Partita.istantanea()["presi_livello"].has("vaso_grande"), Partita.presi_livello)
	lontano = await _prova_a_passare(160)
	_verifica("si passa", lontano > d[2] + 1.6, lontano)
	# la partita ripresa da qui
	var presi: Dictionary = Partita.presi_livello.duplicate()
	await _carica(d[0])
	Partita.presi_livello = presi
	await _metti(d[1])
	await _attendi(80)
	lontano = await _prova_a_passare(160)
	_verifica("riprendendo la partita è ancora aperto", lontano > d[2] + 1.6, lontano)


func _prova_a_passare(passi := 400) -> float:
	var lontano := 0.0
	for i in passi:
		Input.action_press("destra")
		if passi > 200 and i % 24 == 0:
			Input.action_press("salto")
		elif i % 24 == 14:
			Input.action_release("salto")
		await physics_frame
		lontano = maxf(lontano, nives.global_position.x / U)
	_lascia()
	return lontano


## Dal passaggio chiuso fino alla lanterna più lontana: corre a sinistra, salta davanti a muri e vuoti, suona i diapason che ha
## vicino e posa una mina davanti ai blocchi incrinati. Senza mostri, e senza cadere nel vuoto più di due volte.
func _ritorno(arma: String) -> void:
	var d: Array = DATI[arma]["passaggio"]
	await _carica(d[0])
	await _metti(d[1])
	var fino: float = DATI[arma]["fino"]
	var x: float = d[1].x
	var fermo := 0
	var salto := 0
	var t := 0
	var vite: int = Partita.vite
	var traccia := OS.get_environment("TRACCIA") != ""
	while x > fino and fermo < 60 * 20:
		for m in DATI[arma].get("magneti", []):
			if nives.is_on_floor() and absf(nives.global_position.x / U - m[0]) < 0.5:
				t += await _col_magnete(m[1])
		var tratti: Array = DATI[arma].get("a_sfera", [])
		if tratti.any(func(s): return nives.global_position.x < s[0] * U and nives.global_position.x > s[1] * U):
			Input.action_press("rotola")
		else:
			Input.action_release("rotola")
		var aspetta := _aspetta() and not _da_saltare(DATI[arma].get("salti", []))
		if aspetta or fermo % 240 > 150 and fermo % 240 < 215:  # ferma a terra, prima della mina
			Input.action_release("sinistra")
		else:
			Input.action_press("sinistra")
		await physics_frame
		t += 1
		Partita.energia = Partita.ENERGIA_MAX
		Partita.tempo = 800.0
		if Partita.stato != Partita.Stato.GIOCO:
			continue  # caduta: si riparte dall'ultima lanterna
		var ora := nives.global_position.x / U
		fermo = 0 if ora < x - 0.05 else fermo + 1
		if traccia and fermo > 0 and fermo % 240 == 0:
			print("   lenta a x %.1f y %.1f (più lontano %.1f, %d s, vite perse %d)" % [ora, -nives.global_position.y / U, x, t / 60, vite - Partita.vite])
		x = minf(x, ora)
		if OS.get_environment("DA") != "" and absf(ora - float(OS.get_environment("DA"))) < 9.0 and t % 8 == 0:
			print("     %d: %.1f %.1f %s%s" % [t, ora, -nives.global_position.y / U, "T" if nives.is_on_floor() else "-", " aspetta" if aspetta else ""])
		for c in get_nodes_in_group("diapason"):
			if t % 30 == 0 and absf(c.global_position.x - nives.global_position.x) < 6.0 * U and absf(c.global_position.y - nives.global_position.y) < 7.5 * U:
				c.risuona()
		if fermo % 240 == 210:  # una mina
			nives.onda_urto(nives.global_position + Vector2(-0.8 * U, -20), 1.6 * U)
		salto -= 1
		if nives.is_on_floor() and salto < 26:
			if Input.is_action_pressed("salto"):
				Input.action_release("salto")
				salto = 2  # premerlo nello stesso istante accorcerebbe il salto
			salto = mini(salto, 2)
		if aspetta or fermo % 240 > 150 and fermo % 240 < 215:
			continue
		if salto == 12:
			Input.action_release("salto")
		if salto <= 0:
			var vuoto := not nives.test_move(nives.global_transform.translated(Vector2(-0.9 * U, -2)), Vector2(0, 1.6 * U))
			if nives.is_on_floor() and (absf(nives.velocity.x) < 2.0 * U or vuoto or _da_saltare(DATI[arma].get("salti", []))):
				Input.action_press("salto")
				salto = 34
			elif not nives.is_on_floor() and nives.velocity.y > 0.5 * U and (nives.is_on_wall() or not nives.test_move(nives.global_transform.translated(Vector2(-0.8 * U, 0)), Vector2(0, 2.2 * U))):
				Input.action_press("salto")
				salto = 40
	_lascia()
	_verifica("si torna a piedi fino alla lanterna più lontana, in %d secondi, con %d cadute" % [t / 60, vite - Partita.vite], x <= fino, x)


## Raccolta sotto il punto in cui passa il magnete, si fa portare fino a x e si riapre.
func _col_magnete(x: float) -> int:
	_lascia()
	await _attendi(10)
	Input.action_press("rotola")
	var t := 0
	while nives.global_position.x > x * U and t < 60 * 15:
		await physics_frame
		t += 1
	_lascia()
	await _attendi(30)
	return t + 40


func _da_saltare(salti: Array) -> bool:
	return salti.any(func(s): return s.distance_to(Vector2(nives.global_position.x, -nives.global_position.y) / U) < 0.5)


## Sull'orlo di un vuoto, se per ora non c'è dove atterrare: un cristallo che non suona ancora, una piattaforma lontana.
func _aspetta() -> bool:
	if not nives.is_on_floor() or nives.test_move(nives.global_transform.translated(Vector2(-1.5 * U, -2)), Vector2(0, 2.5 * U)):
		return false
	var spazio := nives.get_world_2d().direct_space_state
	for giu in [3.0, 13.0]:
		for dx in [2.4, 3.0, 3.6, 4.2, 4.8, 5.4]:
			var da := nives.global_position + Vector2(-dx * U, -2.6 * U)
			var r := spazio.intersect_ray(PhysicsRayQueryParameters2D.create(da, da + Vector2(0, (giu + 2.6) * U), 1 | 8))
			if not r.is_empty() and r["normal"].y < -0.5:
				return false
	return true


func _letto() -> String:
	return liv.hud._suggerimento if liv.hud._t_suggerimento > 0.0 else liv.hud._consiglio.text


func _spiega() -> bool:
	return ["Eco", "Echo", "Folgore", "Thunderbolt", "Calamita", "Magnet"].any(func(p): return p in _letto())


func _carica(scena: String) -> void:
	if liv:
		liv.queue_free()
		await process_frame
	Partita.nuova_partita()
	liv = load("res://scenes/%s.tscn" % scena).instantiate()
	root.add_child(liv)
	nives = liv.nives
	await _attendi(5)
	for c in get_nodes_in_group("creatura"):
		if c.get("specie") != "campana":  # le campane fanno suonare i cristalli de Il Geode: lì sono la strada
			c.queue_free()
	Partita.livello_corrente = "res://scenes/%s.tscn" % scena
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


## Le armi provate prima si tolgono: conta quella che si ha in mano.
func _spara(arma: String, passi: int) -> void:
	Partita.armi_possedute = ["rosa", "dischi"]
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
	print(("  ok " if ok else "  NO ") + cosa + ("" if ok else "  -> %s" % [visto]))
	if not ok:
		falliti += 1
