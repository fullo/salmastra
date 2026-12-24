extends SceneTree
## Prova dell'avvio con --boss: solo i cinque stage dei mega boss e il finale, con le armi di quel punto del
## gioco e senza toccare la partita salvata.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_solo_boss.gd --boss

const FILE := "user://prova_solo_boss.cfg"
const Progressi := preload("res://scripts/progressi.gd")
const ATTESI := ["stage_boss_a.tscn", "stage_boss_b.tscn", "stage_boss_c.tscn", "stage_boss_d.tscn", "stage_boss_e.tscn"]
const ARMI := ["rosa", "dischi", "fascio", "valanga", "eco", "folgore", "calamita"]
const LIVELLI := [[5, 3, 2], [5, 3, 3, 1], [5, 3, 3, 3, 2], [5, 3, 3, 3, 3, 2], [5, 3, 3, 3, 3, 3, 1]]
var falliti := 0
var Partita: Node:
	get: return root.get_node("/root/Partita")


func _initialize() -> void:
	await process_frame
	# la partita di chi gioca normalmente, che deve restare identica
	Progressi.percorso = FILE
	load("res://scripts/traguardi.gd").percorso = "user://prova_solo_boss_traguardi.cfg"  # non esiste: niente modalità
	Progressi.scrivi({"scena": "res://scenes/livello2.tscn", "nome": "Prova", "punto": Vector2(10, 20), "partita": {"vite": 5}})
	var salvata := FileAccess.get_file_as_string(FILE)

	var gioco = load("res://scenes/main.tscn").instantiate()
	root.add_child(gioco)
	await _attendi(40)
	_verifica("--boss accende la modalità", gioco.solo_boss, OS.get_cmdline_args())
	var seq: Array = gioco.sequenza()
	_verifica("la sequenza ha solo i cinque mega boss", seq.map(func(x): return x.get_file()) == ATTESI, seq)
	_verifica("il titolo non propone la partita salvata", gioco.menu.voci[0][0] == "nuova" and gioco.menu.voci[1][0] == "scegli_boss", gioco.menu.voci)
	_verifica("il salvataggio è spento", not gioco.salva_su_disco, gioco.salva_su_disco)
	await _premi("salto")
	await _attendi(10)
	for i in seq.size():
		await _arsenale(gioco, i)
		_verifica("boss %d: si gioca in %s" % [i + 1, ATTESI[i]], gioco.livello.scene_file_path == seq[i] and Partita.in_gioco() and not paused, gioco.livello.scene_file_path)
		_verifica("boss %d: armi e livelli di quel punto" % (i + 1), Partita.armi_possedute == ARMI.slice(0, i + 3) and Partita.armi_possedute.map(func(a): return Partita.livelli_armi[a]) == LIVELLI[i], [Partita.armi_possedute, Partita.livelli_armi])
		_verifica("boss %d: almeno tre vite" % (i + 1), Partita.vite >= 3, Partita.vite)
		Partita.da_salvare.emit()
		Partita.vite = 2
		Partita.danno(1000.0)
		Partita.vinci()
		if i + 1 < seq.size():
			await _attendi(200)
			await _premi("salto")
			await _attendi(10)
	await _attendi(10)
	_verifica("dopo la Piovra parte la scena finale", gioco.finale != null and gioco.livello == null, gioco.finale)
	if gioco.finale:
		gioco.finale.emit_signal("finito")
	await _attendi(10)
	_verifica("finito tutto si torna al titolo, sul primo boss", gioco.menu.pagina == "titolo" and gioco.livello.scene_file_path == seq[0], gioco.menu.pagina)

	# la scelta: dal comando...
	for caso in [[[], 0], [["--boss"], 1], [["--boss=1"], 1], [["-x", "--boss=4"], 4], [["--boss=9"], 5], [["--boss=0"], 1], [["--boss=ciao"], 1], [["--bossa"], 0]]:
		_verifica("comando %s: boss %d" % [caso[0], caso[1]], gioco.boss_richiesto(PackedStringArray(caso[0])) == caso[1], gioco.boss_richiesto(PackedStringArray(caso[0])))
	# ...e dal menu, per ognuno dei cinque
	for i in seq.size():
		await _attendi(30)
		await _voce("scegli_boss")
		await _attendi(10)
		await _voce("boss_%d" % i)
		await _attendi(10)
		await _arsenale(gioco, i)
		_verifica("scelto il boss %d: si gioca in %s, con le sue armi" % [i + 1, ATTESI[i]], gioco.livello.scene_file_path == seq[i] and Partita.in_gioco() and not paused
			and gioco.livello.hud.visible and Partita.armi_possedute == ARMI.slice(0, i + 3) and Partita.armi_possedute.map(func(a): return Partita.livelli_armi[a]) == LIVELLI[i], [gioco.livello.scene_file_path, Partita.livelli_armi])
		await _premi("pausa")
		await _attendi(15)
		await _voce("titolo")
		_verifica("tornando al menu si resta sul boss %d" % (i + 1), gioco.menu.voci[0][1].ends_with(gioco.NOMI_BOSS[i]) and gioco.livello.scene_file_path == seq[i], gioco.menu.voci[0])
	_verifica("la partita salvata è identica", FileAccess.get_file_as_string(FILE) == salvata, FILE)

	Progressi.cancella()
	print("RISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "FALLITO", falliti])
	quit(1 if falliti else 0)


func _premi(azione: String) -> void:
	Input.action_press(azione)
	await process_frame
	await process_frame
	Input.action_release(azione)
	await process_frame


## Dalla grotta in poi le armi trovate sono più di quattro: prima dello scontro si sceglie l'arsenale.
func _arsenale(gioco: Node, i: int) -> void:
	await _attendi(70)
	if i < 2:
		_verifica("boss %d: con al massimo quattro armi non si sceglie" % (i + 1), not gioco.menu.aperto() and Partita.armi_portate().size() == i + 3, Partita.armi_portate())
		return
	_verifica("boss %d: si sceglie l'arsenale, con la proposta già pronta" % (i + 1), gioco.menu.pagina == "arsenale" and paused and Partita.armi_portate().size() == 4 and Partita.porta(ARMI[i + 2]), Partita.armi_portate())
	await _voce("armi_scelte")
	await _attendi(10)


func _voce(nome: String) -> void:
	var menu = root.get_children().filter(func(n): return n.get("menu") != null)[0].menu
	menu.indice = menu.voci.map(func(v): return v[0]).find(nome)
	await _premi("conferma")


func _attendi(n: int) -> void:
	for i in n:
		await process_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
