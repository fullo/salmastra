extends SceneTree
## Prova delle modalità «difficile» e «inferno»: quando si aprono, che cosa cambiano, che cosa si salva.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_modalita.gd

const Progressi := preload("res://scripts/progressi.gd")
const U := 29.0
var Traguardi: GDScript = load("res://scripts/traguardi.gd")
var falliti := 0
var gioco: Node
var Partita: Node:
	get: return root.get_node("/root/Partita")


func _initialize() -> void:
	await process_frame
	Progressi.percorso = "user://prova_modalita_partita.cfg"
	Traguardi.percorso = "user://prova_modalita_traguardi.cfg"
	_pulisci()
	await _regole()
	await _passo()
	await _boss()
	await _menu()
	_pulisci()
	print("RISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _pulisci() -> void:
	Progressi.cancella()
	if FileAccess.file_exists(Traguardi.percorso):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Traguardi.percorso))


func _regole() -> void:
	Partita.modalita = "normale"
	_verifica("normale: niente cambia", Partita.passo(1.0) == 1.0 and Partita.vita_mostro(7) == 7 and Partita.danno_mostro(12.0) == 12.0 and Partita.segno(0.99) == 1.0, Partita.ritmo)
	Partita.modalita = "difficile"
	_verifica("difficile: +10% di velocità, energia doppia, +25% di danno", is_equal_approx(Partita.passo(1.0), 1.1) and Partita.vita_mostro(100) == 200 and Partita.danno_mostro(12.0) == 15.0, [Partita.passo(1.0), Partita.vita_mostro(100), Partita.danno_mostro(12.0)])
	_verifica("difficile: il segno a terra si vede bene, poi svanisce prima del colpo", Partita.segno(0.5) == 1.0 and Partita.segno(0.8) == 0.0, Partita.segno(0.8))
	_verifica("difficile: 30 minuti invece di 15", Partita.tempo_limite() == 1800.0 and Partita.valori_continua()["tempo"] >= 600.0, Partita.tempo_limite())
	Partita.modalita = "boh"
	_verifica("una modalità sconosciuta vale normale", Partita.modalita == "normale", Partita.modalita)


## Lo stesso scarabeo, in normale e in difficile: quanta strada fa per ogni fotogramma dell'animazione.
func _passo() -> void:
	var misure := {}
	for m in ["normale", "difficile"]:
		Partita.modalita = m
		var liv: Node2D = load("res://scenes/palestra.tscn").instantiate()
		root.add_child(liv)
		await _attendi(5)
		for c in liv.get_children():
			if c.is_in_group("creatura"):
				c.queue_free()
		var s: Node2D = load("res://scripts/mostro.gd").new()
		s.specie = "scarabeo"
		s.position = liv.nives.global_position + Vector2(5.0 * U, 0)
		s.raggio_azione = 1000.0
		liv.add_child(s)
		s._t = 0.1
		await _attendi(2)
		s._anima("camminata")
		var x0: float = s.position.x
		var cambi := [0]
		s._sprite.frame_changed.connect(func(): cambi[0] += 1)
		await _attendi(180)
		misure[m] = [absf(s.position.x - x0), cambi[0], s.vita_max]
		liv.nives._invulnerabile = 0.0
		Partita.energia = Partita.ENERGIA_MAX
		liv.nives.tocca_nemico(s)
		misure[m].append(Partita.ENERGIA_MAX - Partita.energia)
		liv.queue_free()
		await _attendi(3)
	var n: Array = misure["normale"]
	var d: Array = misure["difficile"]
	_verifica("lo scarabeo difficile fa il 10% di strada in più", absf(d[0] / n[0] - 1.1) < 0.02, misure)
	_verifica("e muove le zampe il 10% più in fretta: il passo resta lungo uguale", absf((d[0] / d[1]) / (n[0] / n[1]) - 1.0) < 0.06, [n[0] / n[1], d[0] / d[1]])
	_verifica("energia dello scarabeo: 3 e 6", n[2] == 3 and d[2] == 6, [n[2], d[2]])
	_verifica("contatto: una casella in normale, una e un quarto in difficile", n[3] == 10.0 and d[3] == 12.5, [n[3], d[3]])


func _boss() -> void:
	Partita.modalita = "inferno"
	Partita.nuova_partita()
	var liv: Node2D = load("res://scenes/stage_boss_d.tscn").instantiate()
	root.add_child(liv)
	await _attendi(20)
	liv.nives.global_position = Vector2(703.0 * U, -(liv.PAVIMENTO + 0.1) * U)
	await _attendi(20)
	_verifica("inferno: la Vipera ha il triplo dell'energia", liv.boss != null and liv.boss.vita_max == 330, liv.boss.vita_max if liv.boss else null)
	Partita.energia = Partita.ENERGIA_MAX
	var vite: int = Partita.vite
	liv.nives._invulnerabile = 0.0
	liv.nives.ferisci(1.0, Vector2.ZERO)
	_verifica("inferno: un colpo, anche leggero e anche di un boss, uccide", Partita.vite == vite - 1 and Partita.stato == Partita.Stato.CADUTA, [Partita.vite, Partita.energia])
	while Partita.stato == Partita.Stato.CADUTA:
		await process_frame
	liv.queue_free()
	Partita.modalita = "normale"
	await _attendi(3)


func _menu() -> void:
	gioco = load("res://scenes/main.tscn").instantiate()
	root.add_child(gioco)
	gioco.salva_su_disco = true
	gioco._mostra_titolo()
	await _attendi(30)
	await _scegli("nuova")
	await _attendi(5)
	_verifica("gioco mai finito: si comincia subito, in normale", Partita.in_gioco() and Partita.modalita == "normale", gioco.menu.pagina)
	gioco._partita_completata()
	_verifica("finito il gioco si apre la scelta, già su «con le tue armi»", gioco.menu.pagina == "modalita" and _voce() == "ricomincia_con_armi", [gioco.menu.pagina, _voce()])
	_verifica("la partita finita è cancellata, il traguardo resta", Progressi.leggi().is_empty() and Traguardi.finite() == ["normale"], Traguardi.finite())
	await _attendi(30)
	await _premi("indietro")
	_verifica("Esc riporta al titolo", gioco.menu.pagina == "titolo", gioco.menu.pagina)
	await _scegli("nuova")
	await _scegli("modo_difficile")
	await _attendi(5)
	var primo: Node = gioco.livello.get_children().filter(func(n): return n.is_in_group("creatura"))[0]
	_verifica("si gioca in difficile, coi mostri del livello già rinforzati", Partita.in_gioco() and Partita.modalita == "difficile" and primo.vita_max == Partita.vita_mostro(primo.VITA[primo.specie]) and primo._sprite.speed_scale > 1.05, [Partita.modalita, primo.specie, primo.vita_max])
	await _premi("pausa")
	await _attendi(15)
	await _scegli("titolo")
	await _attendi(30)
	_verifica("il titolo dice la modalità della partita salvata", "difficile" in gioco.menu.voci[0][1], gioco.menu.voci[0][1])
	# una partita normale salvata non eredita la modalità
	Partita.modalita = "normale"
	await _scegli("continua")
	await _attendi(5)
	_verifica("riprendendo si torna in difficile", Partita.in_gioco() and Partita.modalita == "difficile", Partita.modalita)
	var vecchia: Dictionary = Partita.istantanea()
	vecchia.erase("modalita")
	Partita.ripristina(vecchia)
	_verifica("una partita salvata prima delle modalità è normale", Partita.modalita == "normale", Partita.modalita)
	Partita.modalita = "difficile"
	await _premi("pausa")
	await _attendi(15)
	await _scegli("titolo")
	await _attendi(30)
	await _scegli("ricomincia")
	await _scegli("nuova")
	await _scegli("modo_inferno")
	await _attendi(5)
	_verifica("ricominciando si può scegliere l'inferno", Partita.in_gioco() and Partita.modalita == "inferno" and Progressi.leggi()["partita"]["modalita"] == "inferno", Partita.modalita)
	gioco._partita_completata()
	_verifica("l'inferno finito resta segnato", Traguardi.finite() == ["normale", "inferno"] and "completata" in gioco.menu.voci[3][1], gioco.menu.voci)


func _voce() -> String:
	return gioco.menu.voci[gioco.menu.indice][0]


func _scegli(voce: String) -> void:
	for i in 12:
		if _voce() == voce:
			break
		await _premi("menu_giu")
	if _voce() != voce:
		_verifica("la voce %s c'è" % voce, false, gioco.menu.voci)
	await _premi("conferma")


func _premi(azione: String) -> void:
	await _attendi(10)
	Input.action_press(azione)
	await _attendi(2)
	Input.action_release(azione)
	await _attendi(4)


func _attendi(n: int) -> void:
	for i in n:
		await process_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
