extends SceneTree
## Nessuna arma è obbligatoria: ogni fase di ogni boss si deve poter ferire con abbastanza armi diverse, così che
## qualunque arsenale di quattro ne contenga almeno una (cioè al massimo tre su sette possono non bastare), e nel
## mare prosciugato con ciascuna delle due armi di partenza. Un giocatore automatico invulnerabile insegue i punti
## deboli con un'arma sola, al livello I; appena una fase è stata ferita tre volte, si passa alla successiva.
##   STAGE=stage_boss_a ARMI=rosa,dischi godot --headless --path . --fixed-fps 60 -s tests/prova_armi_boss.gd
## STAGE è il nome della scena; senza ARMI le prova tutte; SECONDI è il tempo massimo per fase (90).

const U := 29.0
const TASTI := ["sinistra", "destra", "su", "giu", "sparo", "salto", "mira_ferma", "rotola"]
const FASI := {"stage_boss_a": 3, "stage_boss_b": 3, "stage_boss_c": 3, "stage_boss_d": 3, "stage_boss_e": 3}
var falliti := 0
var liv: Node2D
var nives: CharacterBody2D
var Partita: Node:
	get: return root.get_node("/root/Partita")


func _initialize() -> void:
	await process_frame
	var stage := OS.get_environment("STAGE")
	var armi: Array = Array(OS.get_environment("ARMI").split(",", false))
	if armi.is_empty():
		armi = Partita.ARMI.duplicate()
	var fasi: int = FASI.get(stage, 1)
	var riuscite := {}  # fase -> armi che l'hanno ferita
	for f in range(1, fasi + 1):
		riuscite[f] = []
	for a in armi:
		var tempi := await _scontro(stage, a, fasi)
		for f in tempi:
			riuscite[f].append(a)
		print("%s  %-9s fasi ferite (secondi): %s" % [stage, a, tempi])
	for f in riuscite:
		var mancano := armi.filter(func(a): return not a in riuscite[f])
		_verifica("%s fase %d: qualunque arsenale basta" % [stage, f], mancano.size() < Partita.ARMI_MAX, "non bastano da sole: %s" % [mancano])
		if stage in ["livello1", "livello2", "livello3", "stage_boss_a"]:
			_verifica("%s fase %d: bastano le armi di partenza" % [stage, f], not "rosa" in mancano and not "dischi" in mancano, mancano)
	print("RISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "FALLITO", falliti])
	quit(1 if falliti else 0)


## Ritorna {fase: secondi che ci sono voluti per ferirla tre volte}.
func _scontro(stage: String, arma: String, fasi: int) -> Dictionary:
	var tempi := {}
	if liv:
		liv.queue_free()
		await _attendi(3)
	Partita.nuova_partita()
	Partita.armi_possedute = [arma]
	Partita.arma = arma
	liv = load("res://scenes/%s.tscn" % stage).instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	Partita.stato = Partita.Stato.GIOCO
	nives = liv.nives
	nives.set_physics_process(true)
	var costanti: Dictionary = liv.get_script().get_script_constant_map()
	var x0: float = costanti["ARENA_X0"]
	var x1: float = costanti["ARENA_X1"]
	await _entra(x0, float(costanti.get("ARENA_Y", costanti.get("ARENA_Y0", liv.partenza.y))))
	var b: Node2D = liv.hud.boss
	if b == null:
		print("NO   %s: il boss non è comparso" % stage)
		falliti += 1
		return tempi
	var limite := float(OS.get_environment("SECONDI")) if OS.get_environment("SECONDI") != "" else 90.0
	var fase := 1
	var ferite := 0
	var t := 0.0
	var vita: int = b.vita
	var passi := 0
	while t < limite and fase <= fasi:
		if not is_instance_valid(b):
			break
		passi += 1
		t += 1.0 / 60.0
		Partita.energia = Partita.ENERGIA_MAX
		Partita.tempo = 900.0
		Partita.vite = 9
		Partita.arma = arma
		nives._invulnerabile = 9.0
		if fasi > 1 and int(b.fase) > fase:
			fase = int(b.fase)
			ferite = 0
			t = 0.0
			vita = b.vita
			continue
		if b.vita < vita:
			ferite += 1
			if ferite == 3:
				tempi[fase] = snappedf(t, 0.1)
				if fase == fasi:
					break
				b.vita = 1  # il prossimo colpo chiude la fase
				t = 0.0
		vita = b.vita
		# lo scudo della Sentinella cade con un colpo a terra o una mina, che Nives ha sempre
		if b.get("con_scudo") == true and passi % 240 == 0:
			b.urto(5)
		_guida(b, passi, x0, x1)
		await physics_frame
	_rilascia()
	return tempi


func _entra(x0: float, y: float) -> void:
	# in cima all'arena si cerca il pavimento dall'alto
	for alto in [1.0, 4.0, 8.0]:
		for dx in [2.2, 3.5, 6.0]:
			nives.punto_ripartenza = Vector2((x0 + dx) * U, -(y + alto) * U)
			nives.global_position = nives.punto_ripartenza
			nives.velocity = Vector2.ZERO
			nives._invulnerabile = 9.0
			await _attendi(30)
			if liv.hud.boss != null:
				return


## Un passo del giocatore automatico: insegue a turno i punti colpibili del boss e gli spara.
func _guida(b: Node2D, passi: int, x0: float, x1: float) -> void:
	_rilascia()
	var parti := get_nodes_in_group("bersaglio").filter(func(n): return n is Node2D and (n == b or b.is_ancestor_of(n) or n.get("boss") == b) and n.get("attivo") != false)
	if b.get("_quadrante") != null:
		parti = [b._quadrante]  # il Battitore: la corazza para tutto, conta solo il quadrante
	if parti.is_empty():
		parti = [b]
	var p: Node2D = parti[(passi / 150) % parti.size()]
	var meta := _centro(p)
	var qui: Vector2 = nives.global_position + Vector2(0, -1.0 * U)
	var d := (meta - qui) / U
	var alto := -d.y  # quanto sta sopra Nives
	# distanza orizzontale da cui una delle otto direzioni passa per il bersaglio
	var giusta := 3.0 if absf(alto) < 1.3 else (absf(alto) if absf(alto) < 4.5 else 0.3)
	var modo := (passi / 600) % 3 if alto >= 1.3 else 0
	if modo == 1:
		giusta = 0.3  # ogni tanto lo si prende da sotto
	elif modo == 2:
		giusta = 3.0  # e ogni tanto saltando e sparando dritto
	var lato := -signf(d.x) if d.x != 0.0 else 1.0
	var vuole: float = clampf(meta.x / U + lato * giusta, x0 + 1.0, x1 - 1.0)
	var errore: float = vuole - nives.global_position.x / U
	if absf(errore) > 0.6:
		Input.action_press("destra" if errore > 0.0 else "sinistra")
		if passi % 40 < 12 and (nives.is_on_wall() or alto > 3.0):
			Input.action_press("salto")
	elif modo == 2:
		var ciclo := passi % 60
		if ciclo < 14 or ciclo > 16 and ciclo < 30 and alto > 3.0:
			Input.action_press("salto")
		Input.action_press("destra" if d.x > 0.0 else "sinistra")
	else:
		Input.action_press("mira_ferma")
		if absf(d.x) > absf(alto) * 0.45:
			Input.action_press("destra" if d.x > 0.0 else "sinistra")
		if absf(alto) > absf(d.x) * 0.45:
			Input.action_press("su" if alto > 0.0 else "giu")
		if alto > 4.0 and passi % 70 < 16:
			Input.action_release("mira_ferma")
			Input.action_press("salto")
	if passi % 90 < 84 and Partita.lanterna > 4.0:
		Input.action_press("sparo")


func _centro(n: Node2D) -> Vector2:
	for f in n.get_children():
		if f is CollisionShape2D:
			return f.global_position
	return n.global_position


func _rilascia() -> void:
	for k in TASTI:
		Input.action_release(k)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
