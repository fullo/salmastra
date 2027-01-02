extends SceneTree
## I punti di ogni tappa: lo stesso totale di prima (base + 50 al secondo avanzato, finendo in 200 s), per 3/5 dai
## mostri, boss compreso, e per 2/5 dal tempo.
## Uso: godot --headless --path . --fixed-fps 60 -s tests/prova_punti.gd

const BOSS := {
	"livello1": "livello1", "livello2": "scolopendra", "livello3": "manta", "stage_boss_a": "paguro",
	"b_livello1": "montagna/testuggine", "b_livello2": "cabina_madre", "b_livello3": "b3_salamandra", "stage_boss_b": "gipeto",
	"c_livello1": "grotta/opilione", "c_livello2": "grotta2/agarico", "c_livello3": "c3_cervo", "stage_boss_c": "talpa",
	"d_livello1": "deserto/formicaleone", "d_livello2": "vetro2/scorpione", "d_livello3": "deserto3/mantide", "stage_boss_d": "vipera",
	"e_livello1": "citta/battitore", "e_livello2": "condotte/siluro", "e_livello3": "citta3/gru", "stage_boss_e": "piovra"}

var _errori := 0


func _verifica(nome: String, ok: bool, dato: Variant = "") -> void:
	print("OK    " if ok else "ERRORE", " ", nome, "  [", dato, "]")
	if not ok:
		_errori += 1


func _initialize() -> void:
	await process_frame
	var partita := root.get_node("/root/Partita")
	var somma := 0
	var rondine: int = load("res://scripts/mostro.gd").PUNTI["rondine"]
	for tappa in BOSS:
		var liv: Node = load("res://scenes/%s.tscn" % tappa).instantiate()
		root.add_child(liv)
		await physics_frame
		# ogni valore di mostro passa da vale(), con il suo arrotondamento
		var base := 0
		var mostri := 0
		for c in liv.get_children():
			if "quante" in c:
				base += c.quante * rondine
				mostri += c.quante * partita.vale(rondine)
			elif c.is_in_group("creatura") and c.get("specie") != null and c.get("sentinella") != true:
				base += c.PUNTI.get(c.specie, 0)
				mostri += partita.vale(c.PUNTI.get(c.specie, 0))
		# i punti del boss scritti nel suo script: i grandi boss danno quelli di fine fase tre volte
		var re := RegEx.create_from_string("Partita\\.punti\\(Partita\\.vale\\((\\d+)\\)\\)")
		var boss_base := 0
		var boss := 0
		for m in re.search_all(FileAccess.get_file_as_string("res://scripts/%s.gd" % BOSS[tappa])):
			var n := int(m.get_string(1))
			var volte := 3 if n < 10000 else 1
			boss_base += n * volte
			boss += partita.vale(n) * volte
		_verifica("%s: il boss vale quanto dice PUNTI_BOSS" % tappa, boss_base == partita.PUNTI_BOSS.get(tappa, 20000), boss_base)
		partita.tempo = partita.tempo_limite() - 200.0
		var tempo: int = partita.bonus_tempo()
		var totale := mostri + boss + tempo
		var prima := base + boss_base + 35000
		somma += totale
		_verifica("%s: totale come prima" % tappa, absf(totale - prima) < prima * 0.01, "%d, prima %d" % [totale, prima])
		_verifica("%s: 3/5 mostri e 2/5 tempo" % tappa, absf(float(tempo) / totale - 0.4) < 0.01, "%d mostri + %d boss, %d tempo" % [mostri, boss, tempo])
		liv.queue_free()
		await process_frame
	print("gioco intero: ", somma)
	print("RISULTATO: ", "OK" if _errori == 0 else "ERRORI", " (%d prove fallite)" % _errori)
	quit(1 if _errori > 0 else 0)
