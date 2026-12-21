extends SceneTree
## Giocatori simulati per valutare il gameplay del primo bioma: dal titolo fino al Paguro, senza tagli
## né salvagente. Tre profili, dal principiante all'esperto, che differiscono per tempi di reazione,
## precisione della mira, errori nei salti, schivate, uso delle armi, ricerca dei segreti e comprensione
## dei boss. Il gioco è quello vero: vite, energia, tempo, continua.
##   PROFILO=negato|medio|esperto SEME=1 godot --headless --path . --fixed-fps 60 -s tests/giocatori.gd
## Scrive il resoconto in /tmp/giocatori/<profilo>_<seme>.json (oppure in USCITA).
##
## Il giocatore non vede lo schermo: segue un percorso per livello (le lanterne e i punti di passaggio)
## e reagisce a quello che ha intorno. Dove il percorso automatico non basta e resta fermo troppo a lungo,
## riceve un "aiuto" (spostamento al punto successivo) che viene registrato: sono i punti dove anche
## una persona potrebbe non capire dove andare, o limiti del giocatore automatico, da guardare a mano.

const U := 29.0

const PROFILI := {
	"negato": {
		"reazione": 0.45,       # secondi prima di reagire a un nemico o a un colpo in arrivo
		"errore_mira": 0.35,    # probabilità di sbagliare la direzione di mira
		"errore_salto": 0.22,   # probabilità di sbagliare un salto (troppo corto o in ritardo)
		"schivata": 0.15,       # probabilità di provare a evitare un proiettile visto
		"spara_sempre": false,  # spara solo quando vede qualcosa e dopo la reazione
		"cambia_armi": false,
		"segreti": 0.0,         # probabilità di cercare un segreto (li trova solo per caso)
		"capisce_boss": 70.0,   # secondi di scontro prima di capire il punto debole
		"usa_lampo": 0.0,
		"pazienza": 40.0,       # secondi fermo prima di ricevere un aiuto
		"rotola_contatto": 0.1, # probabilità di usare la forma raccolta contro i contatti
		"distrazione": 0.04,    # probabilità al secondo di fermarsi o tornare indietro un attimo
	},
	"medio": {
		"reazione": 0.25, "errore_mira": 0.14, "errore_salto": 0.07, "schivata": 0.5,
		"spara_sempre": false, "cambia_armi": true, "segreti": 0.5, "capisce_boss": 20.0,
		"usa_lampo": 0.5, "pazienza": 30.0, "rotola_contatto": 0.5, "distrazione": 0.01,
	},
	"esperto": {
		"reazione": 0.13, "errore_mira": 0.03, "errore_salto": 0.01, "schivata": 0.9,
		"spara_sempre": true, "cambia_armi": true, "segreti": 1.0, "capisce_boss": 0.0,
		"usa_lampo": 0.9, "pazienza": 20.0, "rotola_contatto": 0.9, "distrazione": 0.0,
	},
}

var profilo := {}
var nome_profilo := "medio"
var rng := RandomNumberGenerator.new()
var gioco: Node
var liv: Node2D
var nives: CharacterBody2D
var Partita: Node:
	get:
		return root.get_node("/root/Partita")

# --- resoconto ---
var stage_corrente := ""
var dati := {}          # stage -> dizionario di misure
var eventi: Array = []  # elenco cronologico di fatti salienti
var frame_tot := 0
var _energia_prima := 100.0
var _ultima_fonte := "?"

# --- stato del controllo ---
var _premuti := {}
var _visto_da := {}     # nodo -> secondi da quando è in vista (per la reazione)
var _schiva_decisa := {}  # proiettile -> true/false (deciso una volta)
var _t_salto := 0       # frame rimasti col salto premuto
var _balzo_previsto := false
var _salto_sbagliato := false
var _t_distratto := 0.0
var _mira_dir := Vector2.ZERO
var _t_mira := 0.0
var _scena_stage := ""
var _livello_cambiato := false


func _initialize() -> void:
	nome_profilo = OS.get_environment("PROFILO") if OS.get_environment("PROFILO") != "" else "medio"
	profilo = PROFILI[nome_profilo].duplicate()
	if OS.get_environment("SCHIVATA") != "":
		profilo["schivata"] = float(OS.get_environment("SCHIVATA"))
	var seme := int(OS.get_environment("SEME")) if OS.get_environment("SEME") != "" else 1
	rng.seed = hash(nome_profilo) + seme * 7919
	seed(seme)
	gioco = load("res://scenes/main.tscn").instantiate()
	root.add_child(gioco)
	await _attendi(40)
	Partita.vita_persa.connect(_su_vita_persa)
	Partita.fine_partita.connect(_su_fine_partita)
	physics_frame.connect(_conta)
	await _premi("salto")
	await _attendi(30)
	var seq: Array = gioco.sequenza()
	var limite_stage := int(OS.get_environment("STAGE_MAX")) if OS.get_environment("STAGE_MAX") != "" else seq.size()
	var da := int(OS.get_environment("STAGE_DA")) if OS.get_environment("STAGE_DA") != "" else 0
	if da > 0:
		gioco._vai_allo_stage(da)
		await _attendi(5)
	for i in range(da, mini(limite_stage, seq.size())):
		liv = gioco.livello
		nives = liv.nives
		stage_corrente = seq[i].get_file().get_basename()
		_scena_stage = liv.scene_file_path
		_livello_cambiato = false
		_inizia_stage()
		if paused and Partita.stato == Partita.Stato.GIOCO:
			# difetto del gioco: un salto durante i 2,5 s dopo la porta carica il livello dopo, poi il timer lo mette in pausa
			print("[%s]   BLOCCO: livello avviato ma in pausa (salto premuto subito dopo la porta), sblocco a mano" % nome_profilo)
			dati[stage_corrente]["aiuti"].append({"da": "-", "a": "-", "motivo": "gioco fermo in pausa dopo la porta del livello prima", "tappa": "inizio"})
			paused = false
		var esito: String = await _gioca_stage()
		_chiudi_stage(esito)
		if esito != "superato":
			break
		# schermata di fine livello, poi avanti
		for k in 600:
			await physics_frame
			if paused and Partita.stato == Partita.Stato.VINTO:
				break
		await _attendi(20)
		if i + 1 < seq.size() and i + 1 < limite_stage and not _livello_cambiato:
			await _premi_finche_cambia()
	_scrivi()
	quit()


# =====================================================================================
#  Resoconto
# =====================================================================================

func _inizia_stage() -> void:
	dati[stage_corrente] = {
		"frame": 0, "vite_perse": 0, "morti": [], "continua": 0, "aiuti": [], "danni": {},
		"armi_frame": {}, "segreti": [], "segreti_totali": Partita.segreti_totali, "boss_secondi": 0.0,
		"tempo_rimasto": 0.0, "punteggio_inizio": Partita.punteggio, "colpi_subiti": 0,
		"cadute": 0, "lampi": 0, "posizioni": [],
	}
	_energia_prima = Partita.energia
	print("[%s] inizio %s  vite %d" % [nome_profilo, stage_corrente, Partita.vite])


func _chiudi_stage(esito: String) -> void:
	var d: Dictionary = dati[stage_corrente]
	d["esito"] = esito
	d["secondi"] = d["frame"] / 60.0
	d["tempo_rimasto"] = Partita.tempo
	if not _livello_cambiato or d["segreti"].is_empty():
		if Partita.segreti_livello.size() >= d["segreti"].size():
			d["segreti"] = Partita.segreti_livello.keys()
	d["segreti_totali"] = Partita.segreti_totali
	d["vite_fine"] = Partita.vite
	d["armi_possedute"] = Partita.armi_possedute.duplicate()
	d["pezzi"] = Partita.pezzi.duplicate()
	d["livelli_armi"] = Partita.livelli_armi.duplicate()
	d["punteggio"] = Partita.punteggio
	print("[%s] fine %s: %s in %.0f s, vite perse %d, continua %d, aiuti %d, segreti %d/%d" % [
		nome_profilo, stage_corrente, esito, d["secondi"], d["vite_perse"], d["continua"], d["aiuti"].size(),
		d["segreti"].size(), d["segreti_totali"]])


func _conta() -> void:
	frame_tot += 1
	if not dati.has(stage_corrente) or not nives or not is_instance_valid(nives):
		return
	_controlla_ripartenza()
	if frame_tot % 30 == 0 and not _livello_cambiato and Partita.segreti_livello.size() > dati[stage_corrente]["segreti"].size():
		dati[stage_corrente]["segreti"] = Partita.segreti_livello.keys()
	if OS.get_environment("TRACCIA4") != "" and frame_tot % 15 == 0 and stage_corrente == "stage_boss_a" and is_instance_valid(liv.get("boss")) and (liv.boss.lente_aperta or liv.boss.corpo_vulnerabile):
		var pr := []
		for a in ["destra", "sinistra", "su", "giu", "sparo", "mira_ferma"]:
			if Input.is_action_pressed(a): pr.append(a)
		print("   f%d %s lente %s %s corpo %s %s  Nives %s mira %s %s vita %d" % [frame_tot, liv.boss.stato, liv.boss.lente_aperta, (liv.boss.lente_globale() / U).snappedf(0.1), liv.boss.corpo_vulnerabile, (liv.boss._corpo.global_position / U).snappedf(0.1), (nives.global_position / U).snappedf(0.1), nives.mira, pr, liv.boss.vita])
	if OS.get_environment("TRACCIA3") != "" and frame_tot % 600 == 0 and stage_corrente == "stage_boss_a" and is_instance_valid(liv.get("boss")):
		print("   t%d fase %s vita %s stato %s  Nives %s E%.0f arma %s" % [frame_tot / 60, liv.boss.fase, liv.boss.vita, liv.boss.stato, P().snappedf(0.1), Partita.energia, Partita.arma])
	if OS.get_environment("TRACCIA2") != "" and frame_tot % 6 == 0 and stage_corrente == "livello1" and liv.get("combattimento"):
		var bb = liv.get("sentinella")
		var premuti := []
		for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
			if Input.is_action_pressed(a):
				premuti.append(a)
		print("   f%d P%s E%.0f %s | %s x%.1f scudo %s" % [frame_tot, P().snappedf(0.1), Partita.energia, premuti, bb._stato if is_instance_valid(bb) else "-", bb.global_position.x / U if is_instance_valid(bb) else 0.0, bb.con_scudo if is_instance_valid(bb) else false])
	var d: Dictionary = dati[stage_corrente]
	if Partita.stato == Partita.Stato.GIOCO:
		d["frame"] += 1
		if Input.is_action_pressed("sparo"):
			d["armi_frame"][Partita.arma] = d["armi_frame"].get(Partita.arma, 0) + 1
		if d["frame"] % 300 == 0:
			d["posizioni"].append([snappedf(P().x, 0.1), snappedf(P().y, 0.1)])
	# da dove arriva il danno
	if Partita.energia < _energia_prima - 0.1 and Partita.stato == Partita.Stato.GIOCO:
		var fonte := _fonte_danno()
		d["danni"][fonte] = d["danni"].get(fonte, 0.0) + (_energia_prima - Partita.energia)
		_ultima_fonte = fonte
		if OS.get_environment("TRACCIA") != "":
			var bb = liv.get("sentinella") if stage_corrente == "livello1" else liv.get("boss")
			var desc := "-"
			if bb and is_instance_valid(bb):
				desc = str(bb.get("_stato") if stage_corrente == "livello1" else bb.get("stato"))
				if bb.get("testa") != null:
					desc += " testa %s aperta %s" % [(bb.testa / U).snappedf(0.1), bb.aperta]
			if stage_corrente == "stage_boss_a":
				var ombre := []
				for o in liv.get_children():
					if o.get("grande") != null and o.get("_t") != null:
						ombre.append("%.1f@%.2f" % [o.global_position.x / U, o._t])
				print("        ombre ", ombre)
			print("        DANNO %.0f da %s a %s (boss %s)" % [_energia_prima - Partita.energia, fonte, P().snappedf(0.1), desc])
	_energia_prima = Partita.energia


func _fonte_danno() -> String:
	if nives.global_position.y > nives.limite_caduta - 2.0:
		return "caduta"
	if Partita.tempo <= 0.5:
		return "tempo"
	var migliore := "?"
	var dist := 4.0 * U
	for g in ["proiettile_nemico", "creatura", "boss", "boss_pezzo"]:
		for n in get_nodes_in_group(g):
			if not n is Node2D:
				continue
			var dd: float = (n as Node2D).global_position.distance_to(nives.global_position + Vector2(0, -26))
			if g == "boss" or g == "boss_pezzo":
				dd *= 0.5  # i boss sono grandi: il loro centro è lontano dal punto d'urto
			if dd < dist:
				dist = dd
				migliore = _nome_nodo(n, g)
	if migliore == "?" and liv.get("boss") and is_instance_valid(liv.boss):
		migliore = "boss"
	return migliore


func _nome_nodo(n: Node, g: String) -> String:
	if g == "proiettile_nemico":
		return "proiettile:" + str(n.get("aspetto"))
	if n.get("sentinella"):
		return "Sentinella"
	if n.get("specie") != null:
		return str(n.specie)
	if n.get("nome_boss") != null and str(n.nome_boss) != "":
		return str(n.nome_boss)
	return n.get_script().resource_path.get_file().get_basename() if n.get_script() else n.name


func _su_vita_persa() -> void:
	var d: Dictionary = dati[stage_corrente]
	d["vite_perse"] += 1
	var causa := _ultima_fonte
	if nives.global_position.y > nives.limite_caduta - 2.0 or _energia_prima > 30.0:
		# nessun colpo toglie più di 30: una vita persa con l'energia alta è una caduta nel vuoto
		causa = "caduta"
		d["cadute"] += 1
	var m := {"x": snappedf(P().x, 0.1), "y": snappedf(P().y, 0.1), "causa": causa, "secondo": snappedf(d["frame"] / 60.0, 0.1), "tappa": _tappa_nome}
	var extra := ""
	if stage_corrente == "stage_boss_a" and is_instance_valid(liv.get("boss")):
		var bb = liv.boss
		m["fase"] = bb.get("fase")
		m["stato_boss"] = str(bb.get("stato"))
		m["boss_x"] = snappedf(bb.global_position.x / U, 0.1)
		var viste := []
		for o in _ombre_decise.keys():
			if is_instance_valid(o) and o.get("grande") != null:
				viste.append("%.1f:%s" % [o.global_position.x / U, "schiva" if _ombre_decise[o] else "ignora"])
		m["ombre"] = viste
		extra = "  [fase %s, %s, boss a x %.1f, ombre %s]" % [m["fase"], m["stato_boss"], m["boss_x"], viste]
	d["morti"].append(m)
	print("[%s]   vita persa a %s per %s (tappa %s)%s" % [nome_profilo, P().snappedf(0.1), causa, _tappa_nome, extra])


func _su_fine_partita() -> void:
	_su_vita_persa()
	dati[stage_corrente]["continua"] += 1
	print("[%s]   PARTITA FINITA: continua" % nome_profilo)
	_rilascia_tutto()
	# la schermata ignora i tasti per 0,4 s
	await create_timer(1.0, true).timeout
	for k in 10:
		if Partita.stato != Partita.Stato.FINE:
			break
		await _evento("salto")
		await create_timer(0.3, true).timeout


func _aiuto(verso: Vector2, motivo: String) -> void:
	var d: Dictionary = dati[stage_corrente]
	d["aiuti"].append({"da": [snappedf(P().x, 0.1), snappedf(P().y, 0.1)], "a": [verso.x, verso.y], "motivo": motivo, "tappa": _tappa_nome})
	print("[%s]   AIUTO da %s a %s (%s)" % [nome_profilo, P().snappedf(0.1), verso, motivo])
	_rilascia_tutto()
	if nives.raccolta and nives.puo_alzarsi():
		nives._alzati()
	nives.global_position = Vector2(verso.x * U, -verso.y * U)
	nives.velocity = Vector2.ZERO
	nives.velocita_rotola = 0.0
	await _attendi(10)


func _scrivi() -> void:
	var cartella := "/tmp/giocatori"
	DirAccess.make_dir_recursive_absolute(cartella)
	var nome := OS.get_environment("USCITA")
	if nome == "":
		nome = "%s/%s_%s.json" % [cartella, nome_profilo, OS.get_environment("SEME") if OS.get_environment("SEME") != "" else "1"]
	var f := FileAccess.open(nome, FileAccess.WRITE)
	f.store_string(JSON.stringify({"profilo": nome_profilo, "parametri": profilo, "stage": dati, "secondi_totali": frame_tot / 60.0}, "  "))
	f.close()
	print("resoconto: ", nome)


# =====================================================================================
#  Il percorso di ogni stage
# =====================================================================================
#  Ogni tappa: [x, y, azione, opzioni]. Le azioni speciali sono le meccaniche che il livello
#  chiede (rotolare in un cunicolo, aspettare un getto...). "segreto" sono deviazioni facoltative.

var _tappa_nome := ""

func _percorso() -> Array:
	match stage_corrente:
		"livello1": return _percorso_livello1()
		"livello2": return _percorso_livello2()
		"livello3": return _percorso_livello3()
		"stage_boss_a": return [[716.0, 23.0, "vai", {}], [0, 0, "boss", {}]]
	return []


func _gioca_stage() -> String:
	var esito: String = await _gioca_tappe(false)
	var giri := 0
	while esito == "ricomincia" and giri < 60:
		giri += 1
		esito = await _gioca_tappe(true)
	return esito


func _gioca_tappe(ripresa: bool) -> String:
	var tappe := _percorso()
	_pos_prima = nives.global_position
	var i := 0
	if ripresa:
		i = _indice_da_lanterna(tappe)
	# per le prove: si parte da una tappa, spostando Nives a PARTENZA="x,y"
	if not ripresa and OS.get_environment("TAPPA_DA") != "" and stage_corrente == gioco.sequenza()[int(OS.get_environment("STAGE_DA") if OS.get_environment("STAGE_DA") != "" else "0")].get_file().get_basename():
		i = int(OS.get_environment("TAPPA_DA"))
		var pp := OS.get_environment("PARTENZA").split(",")
		await _aiuto(Vector2(float(pp[0]), float(pp[1])), "partenza di prova")
		dati[stage_corrente]["aiuti"].clear()
		_pos_prima = nives.global_position
	var guardia := 0
	while i < tappe.size() and guardia < 2000:
		guardia += 1
		if Partita.stato == Partita.Stato.VINTO or _livello_cambiato:
			print("[%s]   esito: stato %d, livello cambiato %s" % [nome_profilo, Partita.stato, _livello_cambiato])
			return "superato"
		if Partita.tempo < 1.0 and dati[stage_corrente]["frame"] > 60 * 3600:
			return "non finito"
		var t: Array = tappe[i]
		var op: Dictionary = t[3]
		_tappa_nome = op.get("nome", "%s %.0f,%.0f" % [t[2], t[0], t[1]])
		if t[2] == "lanterna":
			# si passa dalla lanterna (se è più avanti) per accenderla
			if t[0] > P().x - 1.0 and i > 0:
				_rip_inizio = _ripartenze
				await _vai(Vector2(t[0], t[1]), {"tol": 0.8, "tol_y": 3.0})
			i += 1
			continue
		var e_segreto: bool = t[2] == "segreto" or op.get("segreto", false)
		if e_segreto:
			if Partita.segreti_livello.has(op.get("id", "")):
				i += 1
				continue
			if not op.has("_deciso"):
				op["_deciso"] = rng.randf() < profilo["segreti"] * op.get("facilita", 1.0)
			if not op["_deciso"]:
				i += 1
				continue
		_rip_inizio = _ripartenze
		if op.has("dopo"):
			await _vai(Vector2(op["dopo"][0], op["dopo"][1]), {"tol": 0.8})
		if t[2] == "segreto":
			await _vai(Vector2(t[0], t[1]), {"tol": 0.6, "segreto": true, "pazienza": 0.6, "id": op.get("id", "")})
		else:
			await _esegui(t)
		if op.has("esci") and not _interrotto():
			await _vai(Vector2(op["esci"][0], op["esci"][1]), {"tol": 0.8, "pazienza": 0.6})
		if OS.get_environment("TRACCIA") != "":
			print("      tappa %d %s finita a %s  segreti %s" % [i, _tappa_nome, P().snappedf(0.1), Partita.segreti_livello.keys()])
		if _ripartenze != _rip_inizio and Partita.stato != Partita.Stato.VINTO:
			i = _indice_da_lanterna(tappe)
			continue
		i += 1
		# un passaggio ha portato Nives molto più avanti: le tappe rimaste indietro si saltano
		var saltate := []
		while i < tappe.size() and tappe[i][0] != 0.0 and tappe[i][0] < P().x - 3.0 and P().x < 880.0 and P().x - tappe[i][0] > 15.0:
			saltate.append(tappe[i][3].get("nome", str(tappe[i][0])))
			i += 1
		if not saltate.is_empty():
			print("[%s]   un passaggio porta avanti: salta %s" % [nome_profilo, saltate])
			dati[stage_corrente]["saltate"] = dati[stage_corrente].get("saltate", []) + saltate
	# dopo l'ultima tappa: aspetta la vittoria
	var dopo_fine := false
	for k in 60 * 30:
		if not Partita.in_gioco() and Partita.stato != Partita.Stato.VINTO:
			dopo_fine = true
			await physics_frame
			continue
		if dopo_fine or _ripartenze != _rip_inizio:
			return "ricomincia"  # dopo «Partita finita» (o una vita persa) si rifà il percorso dalla lanterna
		if Partita.stato == Partita.Stato.VINTO or paused or _livello_cambiato:
			print("[%s]   esito finale: stato %d, pausa %s, livello cambiato %s" % [nome_profilo, Partita.stato, paused, _livello_cambiato])
			return "superato"
		await _passo_generico(Vector2(P().x + 3.0, P().y), {})
	return "non finito"


func _indice_da_lanterna(tappe: Array) -> int:
	var rx = nives.punto_ripartenza.x / U
	var migliore := 0
	for j in tappe.size():
		if tappe[j][2] == "lanterna" and absf(tappe[j][0] - rx) < 2.5:
			migliore = j + 1
	print("[%s]   riparte dalla lanterna %.0f (tappa %d)" % [nome_profilo, rx, migliore])
	return migliore


func _esegui(t: Array) -> void:
	var meta := Vector2(t[0], t[1])
	var op: Dictionary = t[3]
	match t[2]:
		"vai", "segreto":
			await _vai(meta, op)
		"rotola":
			await _rotola_fino(meta, op)
		"colpo":
			await _vai(meta, op)
			await _colpo_a_terra()
		"spara":
			await _spara_verso(meta, op.get("secondi", 1.5))
		"boss":
			await _boss()
		"speciale":
			await call(op["f"], meta, op)


# =====================================================================================
#  Il controllo: andare verso un punto reagendo a quello che c'è intorno
# =====================================================================================

func _vai(meta: Vector2, op: Dictionary) -> void:
	var tolleranza: float = op.get("tol", 0.8)
	var vicino_migliore := INF
	var fermo := 0.0
	var tentativo := 0
	var limite: float = profilo["pazienza"] * op.get("pazienza", 1.0)
	var t := 0.0
	while true:
		if _interrotto():
			return
		if not Partita.in_gioco():
			await physics_frame
			continue
		var p := P()
		var dist := Vector2((meta.x - p.x), (meta.y - p.y) * 0.6).length()
		if op.has("id"):
			var sg := _nodo_segreto(op["id"])
			if sg == null or sg.aperto:
				break
		elif absf(meta.x - p.x) < tolleranza and absf(meta.y - p.y) < op.get("tol_y", 0.9 if meta.y > p.y else 2.5):
			break
		if op.get("solo_x", false) and signf(meta.x - p.x) != signf(op.get("dir", 1.0)):
			break
		if dist < vicino_migliore - 0.4:
			vicino_migliore = dist
			fermo = 0.0
		else:
			fermo += 1.0 / 60.0
		t += 1.0 / 60.0
		if fermo > limite or t > limite * 4.0:
			if op.get("facoltativa", false) or op.get("segreto", false) or op.get("pazienza", 1.0) < 0.99:
				print("[%s]   rinuncia a %s" % [nome_profilo, _tappa_nome])
				return
			await _aiuto(meta, "fermo %.0f s verso %s" % [fermo, _tappa_nome])
			return
		if fermo > 2.5 + tentativo * 2.5 and fermo < limite:
			tentativo += 1
			await _sblocca(meta, tentativo)
			continue
		await _passo_generico(meta, op)


## Una manovra per uscire da un punto dove non si avanza, a turno.
func _sblocca(meta: Vector2, n: int) -> void:
	var dir := "destra" if meta.x > P().x else "sinistra"
	var contro := "sinistra" if dir == "destra" else "destra"
	_rilascia_tutto()
	match n % 6:
		1:  # salto lungo con balzo verso l'alto
			await _salto_con_balzo(dir, true)
		2:  # rincorsa
			await _tieni([contro], 25)
			Input.action_press(dir)
			await _attendi(18)
			await _salto_con_balzo(dir, false)
			Input.action_release(dir)
		3:  # rotola avanti (cunicoli bassi)
			await _tieni(["rotola", dir], 90)
		4:  # spara davanti (pareti che cedono)
			await _tieni(["sparo"], 80)
		5:  # colpo a terra (fondi fragili)
			await _colpo_a_terra()
		0:  # salto a muro: contro la parete e salto
			Input.action_press(dir)
			await _salta(14)
			await _attendi(6)
			await _salta(14)
			Input.action_release(dir)


func _passo_generico(meta: Vector2, op: Dictionary) -> void:
	var p := P()
	var dx := meta.x - p.x
	var dir := 1 if dx > 0 else -1
	var a_terra := nives.is_on_floor()
	var tasti := {}
	# distrazione: un attimo fermi o un passo indietro
	if _t_distratto > 0.0:
		_t_distratto -= 1.0 / 60.0
		_applica(tasti)
		await physics_frame
		return
	if rng.randf() < profilo["distrazione"] / 60.0:
		_t_distratto = rng.randf_range(0.3, 1.2)
	if absf(dx) > 0.3:
		tasti["destra" if dir > 0 else "sinistra"] = true

	# --- salti ---
	if _t_salto > 0:
		_t_salto -= 1
		tasti["salto"] = true
		if _balzo_previsto and _t_salto == 0:
			_balzo_previsto = false
	elif a_terra and nives.raccolta == false:
		var serve := false
		if nives.is_on_wall() and absf(dx) > 0.5 and _muro_davanti(dir):
			serve = true
		elif not _terreno_davanti(dir, 1.2, meta) and absf(dx) > 1.0:
			serve = true
		elif meta.y - p.y > 1.5 and absf(dx) < 3.5:
			serve = true
		if serve and not op.get("non_saltare", false):
			_t_salto = 18
			_salto_sbagliato = rng.randf() < profilo["errore_salto"]
			if _salto_sbagliato:
				_t_salto = rng.randi_range(3, 7)  # salto troppo corto
			tasti["salto"] = true
			_balzo_previsto = true
	elif not a_terra and not nives.raccolta and nives.balzo_disponibile and nives.velocity.y > -1.0 * U:
		# al culmine: secondo salto se manca terreno sotto o il punto è più in alto
		var manca_terra := not _terreno_sotto_davanti(dir)
		var piu_in_alto := meta.y - p.y > 1.0
		var contro_muro := nives.is_on_wall()
		if (manca_terra or piu_in_alto or contro_muro) and not (_salto_sbagliato and rng.randf() < 0.5):
			tasti["salto"] = true
			if piu_in_alto or contro_muro:
				tasti["su"] = true
			_t_salto = 1
	# --- combattimento (non sovrascrive la direzione di marcia, salvo per fermarsi a mirare) ---
	_combatti(tasti, a_terra)
	_schiva(tasti, a_terra)
	_schiva_onde(tasti)
	_applica(tasti)
	await physics_frame


func _muro_davanti(dir: int) -> bool:
	var da := nives.global_position + Vector2(0, -10)
	return _raggio(da, da + Vector2(dir * 18, 0))


func _terreno_davanti(dir: int, quanto: float, meta: Vector2) -> bool:
	# c'è terreno davanti entro una caduta ragionevole (o la meta è in basso: si scende)
	var x := nives.global_position.x + dir * quanto * U
	var y := nives.global_position.y - 6
	var profondo := 5.0 * U
	if meta.y < P().y - 2.0:
		profondo = (P().y - meta.y + 3.0) * U
	return _raggio(Vector2(x, y), Vector2(x, y + profondo))


func _terreno_sotto_davanti(dir: int) -> bool:
	var x := nives.global_position.x + dir * 1.5 * U
	var y := nives.global_position.y
	return _raggio(Vector2(x, y), Vector2(x, y + 6.0 * U))


func _raggio(a: Vector2, b: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(a, b, 1 | 8)
	q.exclude = [nives.get_rid()]
	return not nives.get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _vista_libera(a: Vector2, b: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(a, b, 1)
	q.exclude = [nives.get_rid()]
	var r := nives.get_world_2d().direct_space_state.intersect_ray(q)
	return r.is_empty()


# --- combattimento ---

func _bersaglio() -> Node2D:
	var migliore: Node2D = null
	var dist := INF
	var occhi := nives.global_position + Vector2(0, -30)
	var vivi := {}
	for b in get_nodes_in_group("bersaglio"):
		if not b is Node2D or not is_instance_valid(b):
			continue
		if b.get("attivo") == false:
			continue
		var d: Vector2 = (b as Node2D).global_position - occhi
		if absf(d.x) > 11.0 * U or absf(d.y) > 7.0 * U:
			continue
		if not _vista_libera(occhi, (b as Node2D).global_position + Vector2(0, -8)):
			continue
		vivi[b] = true
		var dd := d.length()
		if b.is_in_group("cassa"):
			dd += 3.0 * U
		if dd < dist:
			dist = dd
			migliore = b
	# reazione: un bersaglio va visto per un po' prima di sparargli
	for b in _visto_da.keys():
		if not vivi.has(b):
			_visto_da.erase(b)
	for b in vivi:
		_visto_da[b] = _visto_da.get(b, 0.0) + 1.0 / 60.0
	if migliore and _visto_da.get(migliore, 0.0) < profilo["reazione"]:
		return null
	return migliore


func _combatti(tasti: Dictionary, a_terra: bool) -> void:
	if nives.raccolta:
		return
	var b := _bersaglio()
	if b == null:
		if profilo["spara_sempre"]:
			tasti["sparo"] = true
		return
	_scegli_arma(b)
	var d: Vector2 = b.global_position + Vector2(0, -8) - (nives.global_position + Vector2(0, -U))
	_t_mira -= 1.0 / 60.0
	if _t_mira <= 0.0:
		_t_mira = 0.25
		_mira_dir = _dir8(d)
		if rng.randf() < profilo["errore_mira"]:
			_mira_dir = _mira_dir.rotated(PI / 4.0 * (1 if rng.randf() < 0.5 else -1)).round()
	var vicino := d.length() < 7.0 * U
	var dritto := absf(d.y) < 0.8 * U and signf(d.x) == signf(_mira_dir.x)
	if vicino and not dritto and a_terra and _t_salto == 0:
		# fermo a mirare
		tasti.erase("destra"); tasti.erase("sinistra")
		tasti["mira_ferma"] = true
	if _mira_dir.x > 0.5: tasti["destra"] = true; tasti.erase("sinistra")
	elif _mira_dir.x < -0.5: tasti["sinistra"] = true; tasti.erase("destra")
	if _mira_dir.y < -0.5: tasti["su"] = true
	elif _mira_dir.y > 0.5 and (not a_terra or tasti.has("mira_ferma")): tasti["giu"] = true
	tasti["sparo"] = true
	# contatto imminente con una creatura che cammina: chi lo sa, rotola
	if d.length() < 1.6 * U and b.is_in_group("creatura") and a_terra and rng.randf() < profilo["rotola_contatto"] * 0.2:
		tasti.clear()
		tasti["rotola"] = true


func _dir8(d: Vector2) -> Vector2:
	# in coordinate di tasti: x destra positiva, y "giu" positiva
	var a := snappedf(d.angle(), PI / 4.0)
	return Vector2(cos(a), sin(a)).round()


func _scegli_arma(b: Node) -> void:
	if not profilo["cambia_armi"]:
		# il principiante non cambia arma, ma se si ritrova col Fascio in mano prima o poi preme Q
		if Partita.arma == "fascio" and rng.randf() < 0.002:
			Partita.cambia_arma()
		return
	var voglio := "rosa"
	if b.get("specie") == "falena" and Partita.possiede("fascio") and nome_profilo == "esperto":
		voglio = "fascio"
	elif liv.get("buio") and Partita.possiede("fascio") and nome_profilo == "esperto":
		voglio = "fascio"
	if Partita.arma != voglio and Partita.possiede(voglio):
		Partita.arma = voglio
		Partita.cambiato.emit()


func _schiva(tasti: Dictionary, a_terra: bool) -> void:
	for p in get_nodes_in_group("proiettile_nemico"):
		if not is_instance_valid(p):
			continue
		var d: Vector2 = (p as Node2D).global_position - (nives.global_position + Vector2(0, -26))
		var v: Vector2 = p.get("velocita") if p.get("velocita") != null else Vector2.ZERO
		if d.length() > 4.5 * U or v.dot(-d) <= 0.0:
			continue
		if not _schiva_decisa.has(p):
			_schiva_decisa[p] = rng.randf() < profilo["schivata"]
			_visto_da[p] = 0.0
		_visto_da[p] = _visto_da.get(p, 0.0) + 1.0 / 60.0
		if _schiva_decisa[p] and _visto_da[p] >= profilo["reazione"] * 0.8:
			if a_terra and _t_salto == 0:
				if p.get("raso_terra") or d.y > -0.5 * U:
					_t_salto = 16
					tasti["salto"] = true
				elif rng.randf() < 0.5:
					tasti["rotola"] = true
			if profilo["usa_lampo"] > 0.0 and Partita.energia < 35.0 and Partita.lampi > 0 and rng.randf() < profilo["usa_lampo"] * 0.05:
				nives.lampo_del_faro()
				dati[stage_corrente]["lampi"] += 1
		return


func _applica(tasti: Dictionary) -> void:
	if Partita.stato != Partita.Stato.GIOCO:
		# a partita finita K torna al titolo: niente tasti premuti sulle schermate
		tasti = {}
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		if tasti.has(a):
			Input.action_press(a)
		else:
			Input.action_release(a)


# =====================================================================================
#  Manovre
# =====================================================================================

func _salto_con_balzo(dir: String, su: bool) -> void:
	Input.action_press(dir)
	Input.action_press("salto")
	await _attendi(18)
	Input.action_release("salto")
	await _attendi(2)
	if su:
		Input.action_press("su")
	Input.action_press("salto")
	await _attendi(14)
	Input.action_release("salto")
	Input.action_release("su")
	await _attendi(20)
	Input.action_release(dir)


func _colpo_a_terra() -> void:
	_rilascia_tutto()
	for i in 40:
		if absf(nives.velocity.x) < 15.0:
			break
		await physics_frame
	Input.action_press("rotola")
	await _attendi(4)
	Input.action_press("salto"); await _attendi(3); Input.action_release("salto")
	await _attendi(12)
	Input.action_press("giu"); await _attendi(2); Input.action_release("giu")
	await _attendi(50)
	Input.action_release("rotola")
	await _attendi(6)


func _rotola_fino(meta: Vector2, op: Dictionary) -> void:
	_rilascia_tutto()
	var dir := "destra" if meta.x > P().x else "sinistra"
	Input.action_press("rotola")
	Input.action_press(dir)
	var limite := 60 * 12
	for i in limite:
		await physics_frame
		if _interrotto():
			break
		if not Partita.in_gioco():
			continue
		if (dir == "destra" and P().x >= meta.x) or (dir == "sinistra" and P().x <= meta.x):
			break
	Input.action_release(dir)
	if not op.get("resta_raccolta", false):
		Input.action_release("rotola")
	await _attendi(4)


func _spara_verso(meta: Vector2, secondi: float) -> void:
	_rilascia_tutto()
	var d := Vector2(meta.x - P().x, -(meta.y - P().y))
	var m := _dir8(d)
	Input.action_press("mira_ferma")
	if m.x > 0.5: Input.action_press("destra")
	elif m.x < -0.5: Input.action_press("sinistra")
	if m.y < -0.5: Input.action_press("su")
	if m.y > 0.5: Input.action_press("giu")
	Input.action_press("sparo")
	await _attendi(int(secondi * 60))
	_rilascia_tutto()




# =====================================================================================
#  Percorsi
# =====================================================================================
#  {"lanterna": true} segna le tappe sulle lanterne: dopo una vita persa o una caduta
#  il percorso riprende dalla tappa dopo la lanterna dove Nives è ricomparsa.
#  "segreto" con "id": deviazione facoltativa, "facilita" (0..1) quanto è evidente.

func _percorso_livello1() -> Array:
	return [
		[-3.0, 0.0, "lanterna", {}],
		[41.9, 6.5, "segreto", {"id": "coffa", "facilita": 1.0, "nome": "segreto coffa"}],
		[110.0, -3.0, "lanterna", {}],
		[156.0, -3.0, "lanterna", {}],
		[245.5, 6.0, "speciale", {"f": "_sp_pozzo_clementina", "segreto": true, "id": "clementina", "facilita": 0.6, "nome": "segreto pozzo della Clementina"}],
		[258.0, -3.0, "lanterna", {}],
		[290.0, -3.0, "vai", {"nome": "verso la rupe"}],
		[298.0, -3.0, "speciale", {"f": "_sp_rupe", "segreto": true, "id": "rupe", "facilita": 0.8, "nome": "segreto rupe e cabina"}],
		[297.0, -0.4, "vai", {"nome": "piattaforma sotto la rupe"}],
		[305.0, 1.6, "vai", {"nome": "cima della rupe"}],
		[348.0, -12.0, "lanterna", {}],
		[378.5, -12.0, "vai", {"nome": "imbocco cunicolo"}],
		[394.0, -14.0, "rotola", {"nome": "cunicolo"}],
		[392.6, -14.0, "speciale", {"f": "_sp_condotto", "segreto": true, "id": "condotto", "facilita": 0.5, "nome": "segreto condotto"}],
		[418.6, -14.0, "speciale", {"f": "_sp_mina", "dir": 1, "nome": "muro di sale incrinato"}],
		[474.0, -3.0, "lanterna", {}],
		[523.0, -8.0, "speciale", {"f": "_sp_slancio", "da": 477.0, "chiave": "crepaccio1", "nome": "crepaccio 1"}],
		[598.0, -10.0, "vai", {"nome": "verso crepaccio 2", "tol": 30.0, "tol_y": 9.0}],
		[609.0, -10.0, "speciale", {"f": "_sp_slancio", "da": 576.0, "chiave": "crepaccio2", "nome": "crepaccio 2"}],
		[611.0, -10.0, "lanterna", {}],
		[653.0, -10.0, "lanterna", {}],
		[0.0, 0.0, "speciale", {"f": "_sp_torre", "nome": "torre"}],
		[650.2, 16.5, "segreto", {"id": "cornicione", "facilita": 0.7, "nome": "segreto cornicione", "dopo": [660.0, 21.4]}],
		[0.0, 0.0, "speciale", {"f": "_sp_torre", "nome": "torre (di nuovo)"}],
		[663.0, 21.4, "vai", {"nome": "cima della torre", "tol": 1.0}],
		[676.0, 23.0, "lanterna", {}],
		[690.0, 23.0, "vai", {"nome": "arena Sentinella"}],
		[0.0, 0.0, "boss", {"nome": "Sentinella"}],
		[714.0, 23.0, "vai", {"nome": "porta della lanterna"}],
	]


func _percorso_livello2() -> Array:
	return [
		[-3.0, 0.0, "lanterna", {}],
		[63.5, 4.0, "vai", {"nome": "sfiato 1"}],
		[64.8, 4.0, "speciale", {"f": "_sp_getto", "dir": 1, "nome": "getto dello sfiato"}],
		[69.0, 9.0, "lanterna", {}],
		[80.5, 9.0, "speciale", {"f": "_sp_getto", "dir": -1, "segreto": true, "id": "cornicione_dello_sfiato", "facilita": 0.7, "nome": "segreto cornicione dello sfiato"}],
		[125.0, 1.0, "speciale", {"f": "_sp_mina", "dir": 1, "segreto": true, "id": "cumulo_di_sale", "facilita": 0.6, "dentro": 128.5, "nome": "segreto cumulo di sale"}],
		[141.0, 1.0, "lanterna", {}],
		[148.5, -5.0, "speciale", {"f": "_sp_carrello", "nome": "carrello"}],
		[244.0, -5.0, "lanterna", {}],
		[239.6, -5.0, "speciale", {"f": "_sp_magazzino", "segreto": true, "id": "magazzino_murato", "facilita": 0.4, "nome": "segreto magazzino"}],
		[249.0, -5.0, "vai", {"nome": "imbocco cunicolo"}],
		[264.0, -5.0, "rotola", {"nome": "cunicolo"}],
		[304.0, 0.0, "lanterna", {}],
		[306.0, 0.0, "speciale", {"f": "_sp_casotto", "segreto": true, "id": "casotto_del_dazio", "facilita": 0.7, "nome": "segreto casotto"}],
		[317.0, 0.0, "speciale", {"f": "_sp_gru", "nome": "carico della gru"}],
		[341.0, 2.2, "vai", {"nome": "fianco dello scafo", "tol": 0.8}],
		[344.5, 4.0, "vai", {"nome": "ponte dello scafo"}],
		[352.2, 8.2, "segreto", {"id": "coffa_dello_scafo", "facilita": 0.8, "nome": "segreto coffa dello scafo"}],
		[348.5, 4.0, "colpo", {"nome": "ponte marcio dello scafo"}],
		[356.0, 0.0, "rotola", {"nome": "portello dello scafo", "tol": 2.0}],
		[357.0, 0.0, "speciale", {"f": "_sp_ponte_levatoio", "nome": "ponte levatoio"}],
		[380.0, 0.0, "vai", {"nome": "banchina C"}],
		[394.0, 0.0, "lanterna", {}],
		[408.0, -6.0, "vai", {"nome": "bacino", "tol_y": 8.0}],
		[0.0, 0.0, "boss", {"nome": "Scolopendra"}],
	]


func _percorso_livello3() -> Array:
	return [
		[-3.0, 0.0, "lanterna", {}],
		[112.0, -2.0, "lanterna", {}],
		[120.0, -2.0, "speciale", {"f": "_sp_varco", "dir": 1, "fino": 128.5, "ritorno": 119.0, "segreto": true, "id": "l3_duna_cava", "facilita": 0.6, "nome": "segreto duna cava"}],
		[177.5, 3.0, "colpo", {"nome": "ponte marcio nave A"}],
		[198.0, -2.0, "rotola", {"nome": "varco della stiva A", "tol": 2.0}],
		[215.5, 8.0, "vai", {"nome": "ponte nave B"}],
		[233.0, 15.2, "segreto", {"id": "l3_coffa", "facilita": 0.8, "nome": "segreto coffa", "dopo": [244.0, 8.0]}],
		[258.5, -2.0, "vai", {"nome": "giù dalla nave B", "tol": 1.5}],
		[264.0, -2.0, "lanterna", {}],
		[268.5, -2.0, "colpo", {"segreto": true, "id": "l3_buca", "facilita": 0.5, "nome": "segreto buca", "esci": [272.0, -2.0]}],
		[298.5, -2.0, "speciale", {"f": "_sp_mina", "dir": 1, "segreto": true, "id": "l3_scafo_sepolto", "facilita": 0.6, "dentro": 303.0, "nome": "segreto scafo sepolto"}],
		[300.0, 1.5, "vai", {"nome": "sopra lo scafo sepolto"}],
		[329.5, -2.0, "vai", {"nome": "inizio ponte di catene"}],
		[0.0, 0.0, "speciale", {"f": "_sp_isole", "fino": 400.0, "nome": "ponte di catene 1"}],
		[400.0, -2.0, "lanterna", {}],
		[0.0, 0.0, "speciale", {"f": "_sp_isole", "fino": 454.0, "nome": "ponte di catene 2"}],
		[470.0, -2.0, "lanterna", {}],
		[509.0, -2.0, "speciale", {"f": "_sp_varco", "dir": 1, "fino": 518.0, "ritorno": 508.0, "segreto": true, "id": "l3_cabina", "facilita": 0.6, "nome": "segreto cabina dell'ammiraglia"}],
		[507.0, 5.0, "vai", {"nome": "sartiame"}],
		[520.0, 6.0, "vai", {"nome": "ponte di coperta"}],
		[538.0, 12.6, "vai", {"nome": "verso il cassero"}],
		[546.0, 14.0, "lanterna", {}],
		[569.0, 14.0, "vai", {"nome": "arena Manta"}],
		[0.0, 0.0, "boss", {"nome": "Manta"}],
	]


# =====================================================================================
#  Meccaniche dei livelli
# =====================================================================================

var _capito := {}  # meccaniche già capite (dopo un errore anche il principiante impara)


## Rotolare giù dalla duna per saltare il crepaccio con lo slancio. Chi non lo sa prova a saltare.
func _sp_slancio(meta: Vector2, op: Dictionary) -> void:
	var chiave: String = op["chiave"]
	var sa = _capito.get(chiave, false) or rng.randf() < (0.15 if nome_profilo == "negato" else (0.6 if nome_profilo == "medio" else 1.0))
	await _vai(Vector2(op["da"], P().y), {"tol": 1.0, "tol_y": 20.0})
	if _interrotto():
		return
	_capito[chiave] = true  # dopo questo tentativo, se cade, ha capito (il cartello lo dice)
	if sa:
		_rilascia_tutto()
		Input.action_press("rotola")
		Input.action_press("destra")
		for i in 60 * 8:
			await physics_frame
			if _interrotto():
				break
			if P().x > meta.x - 0.5 and nives.is_on_floor():
				break
		_rilascia_tutto()
		await _attendi(6)
	else:
		eventi.append("%s: %s prova a saltare il crepaccio di corsa" % [stage_corrente, nome_profilo])
		await _vai(meta, {"tol": 2.0, "tol_y": 4.0, "pazienza": 0.5})


## Sfiato di salamoia: aspetta che il getto si spenga, si mette sopra (a sfera se lo sa) e si fa lanciare.
func _sp_getto(meta: Vector2, op: Dictionary) -> void:
	await _vai(meta, {"tol": 0.4, "tol_y": 3.0})
	if _interrotto():
		return
	var s: Node2D = null
	for c in liv.get_children():
		if c.has_method("attivo") and c.get("spinta_sfera") != null and absf(c.global_position.x / U - meta.x) < 1.0:
			s = c
	if s == null:
		return
	var sfera := nome_profilo != "negato" or rng.randf() < 0.3
	_rilascia_tutto()
	for i in 400:
		if not s.attivo() or _interrotto():
			break
		await physics_frame
	if sfera:
		Input.action_press("rotola")
	for i in 400:
		await physics_frame
		if s.attivo() or _interrotto():
			break
	await _attendi(int(12 + profilo["reazione"] * 60 * rng.randf()))
	var dir := "destra" if op.get("dir", 1) > 0 else "sinistra"
	Input.action_press(dir)
	await _attendi(70)
	_rilascia_tutto()
	await _attendi(30)
	if op.get("segreto", false):
		var seg := _nodo_segreto(op.get("id", ""))
		if seg:
			await _vai(Vector2(seg.global_position.x / U, -seg.global_position.y / U), {"tol": 0.6, "segreto": true, "pazienza": 0.5, "id": op.get("id", "")})


## Mina contro un muro incrinato (in piedi Giù + Sparo), poi un passo indietro.
func _sp_mina(meta: Vector2, op: Dictionary) -> void:
	await _vai(meta, {"tol": 0.5})
	if _interrotto():
		return
	var dir := "destra" if op.get("dir", 1) > 0 else "sinistra"
	var contro := "sinistra" if dir == "destra" else "destra"
	_rilascia_tutto()
	await _tieni([dir], 2)
	for tentativo in 3:
		Input.action_press("giu")
		await _attendi(3)
		Input.action_press("sparo")
		await _attendi(4)
		_rilascia_tutto()
		await _tieni([contro], 26)
		await _attendi(110)
		if not _raggio(nives.global_position + Vector2(0, -12), Vector2(meta.x * U + op.get("dir", 1) * 2.5 * U, nives.global_position.y - 12)):
			break
		await _vai(meta, {"tol": 0.5})
		await _tieni([dir], 2)
	if op.has("dentro"):
		await _vai(Vector2(op["dentro"], meta.y), {"tol": 0.6, "segreto": true, "pazienza": 0.5, "id": op.get("id", "")})


## Varco basso: si entra solo rotolando, si prende il segreto e si torna fuori.
func _sp_varco(meta: Vector2, op: Dictionary) -> void:
	await _vai(meta, {"tol": 0.6})
	if _interrotto():
		return
	await _rotola_fino(Vector2(op["fino"], meta.y), {})
	await _attendi(20)
	await _rotola_fino(Vector2(op["ritorno"], meta.y), {})


func _sp_pozzo_clementina(meta: Vector2, op: Dictionary) -> void:
	await _vai(meta, {"tol": 0.6})
	if _interrotto():
		return
	for k in 4:
		if P().y < -28.0:
			break
		await _colpo_a_terra()
		await _attendi(30)
		if OS.get_environment("TRACCIA") != "":
			print("        pozzo colpo %d → %s" % [k, P().snappedf(0.1)])
	await _vai(Vector2(241.2, -30), {"tol": 0.6, "segreto": true, "pazienza": 0.6, "id": "clementina"})
	# l'unica uscita dal fondo del pozzo è la galleria verso il tombino
	await _vai(Vector2(258.5, -30), {"tol": 0.6})
	await _rotola_fino(Vector2(260.5, -30), {})
	await _attendi(80)
	eventi.append("%s: dal pozzo della Clementina si esce al tombino (x %.0f)" % [nome_profilo, P().x])


func _sp_rupe(meta: Vector2, op: Dictionary) -> void:
	await _vai(meta, {"tol": 0.6})
	if _interrotto():
		return
	nives.verso = 1
	await _spara_verso(Vector2(302, -2), 1.6)
	if OS.get_environment("TRACCIA") != "":
		print("        rupe: dopo gli spari %s" % P().snappedf(0.1))
	await _vai(Vector2(306.8, -3), {"tol": 0.6, "segreto": true, "pazienza": 0.5, "id": "rupe"})
	await _rotola_fino(Vector2(309.0, -3), {})
	await _attendi(90)
	if P().x > 880.0:
		await _vai(Vector2(914, 60), {"tol": 0.6, "segreto": true, "pazienza": 0.5, "id": "cabina"})
		await _rotola_fino(Vector2(918.0, 60), {})
		await _attendi(90)


func _sp_condotto(meta: Vector2, op: Dictionary) -> void:
	await _vai(meta, {"tol": 0.5})
	if _interrotto():
		return
	nives.verso = -1
	await _tieni(["sinistra"], 2)
	await _spara_verso(Vector2(388, -13.5), 1.6)
	await _rotola_fino(Vector2(385.0, -14), {})
	await _attendi(10)
	await _rotola_fino(Vector2(393.5, -14), {})


func _sp_carrello(meta: Vector2, op: Dictionary) -> void:
	await _vai(meta, {"tol": 0.6, "tol_y": 2.0})
	if _interrotto():
		return
	var carr: Node = liv.get("carrello")
	var vista_trave := -1.0
	for i in 60 * 60:
		await physics_frame
		if _interrotto():
			return
		if carr.stato == "arrivato":
			break
		var t := _trave_vicina()
		var tasti := {}
		if t < 9.0 * U:
			if vista_trave < 0.0:
				vista_trave = 0.0
			vista_trave += 1.0 / 60.0
		else:
			vista_trave = -1.0
		var riconosce = vista_trave >= profilo["reazione"] * 1.5
		if t < 6.0 * U and riconosce:
			tasti["rotola"] = true
		elif t > 4.0 * U or not nives.raccolta:
			_combatti(tasti, nives.is_on_floor())
			tasti.erase("destra"); tasti.erase("sinistra")
			if tasti.has("sparo"):
				tasti["mira_ferma"] = true
		_applica(tasti)
	_rilascia_tutto()
	await _vai(Vector2(240.0, -5.0), {"tol": 1.5})


func _trave_vicina() -> float:
	var m := INF
	for c in liv.get_children():
		if c.get("larga") != null and c is Area2D:
			var dx: float = c.global_position.x - nives.global_position.x
			if dx > -1.8 * U:
				m = minf(m, dx)
	return m


func _sp_magazzino(meta: Vector2, op: Dictionary) -> void:
	await _vai(Vector2(241.0, -5.0), {"tol": 0.6})
	if _interrotto():
		return
	await _rotola_fino(Vector2(239.0, -5.0), {})
	await _attendi(90)
	if P().x > 590.0:
		await _vai(Vector2(608, 1), {"tol": 0.6, "segreto": true, "pazienza": 0.5, "id": "magazzino_murato"})
		await _rotola_fino(Vector2(616.5, 1), {})
		await _attendi(90)


func _sp_casotto(meta: Vector2, op: Dictionary) -> void:
	await _vai(meta, {"tol": 0.5})
	if _interrotto():
		return
	nives.verso = 1
	await _spara_verso(Vector2(310, 1), 1.6)
	await _vai(Vector2(310.2, 0), {"tol": 0.5, "segreto": true, "pazienza": 0.5, "id": "casotto_del_dazio"})
	await _vai(Vector2(305.0, 0), {"tol": 0.6})


## Il carico della gru: si salta sopra quando passa vicino alla banchina e si scende dall'altra parte.
func _sp_gru(meta: Vector2, op: Dictionary) -> void:
	await _vai(meta, {"tol": 0.4})
	if _interrotto():
		return
	var carico: Node2D = null
	for c in liv.get_children():
		if c.get("quota_braccio") != null:
			carico = c
	_rilascia_tutto()
	for i in 60 * 10:
		await physics_frame
		if absf(carico.global_position.x / U - 321.0) < 0.3:
			break
	# il ritardo di reazione e l'errore: si parte un po' dopo
	var ritardo = profilo["reazione"] * rng.randf() * 1.5
	if rng.randf() < profilo["errore_salto"]:
		ritardo += rng.randf_range(0.3, 0.9)
	await _attendi(int(ritardo * 60))
	Input.action_press("destra")
	await _salta(16)
	await _attendi(12)
	Input.action_release("destra")
	for i in 60 * 10:
		await physics_frame
		if _interrotto():
			return
		var tasti := {}
		_combatti(tasti, nives.is_on_floor())
		tasti.erase("destra"); tasti.erase("sinistra")
		if tasti.has("sparo"):
			tasti["mira_ferma"] = true
		_applica(tasti)
		if absf(carico.global_position.x / U - 335.0) < 0.3:
			break
	_rilascia_tutto()
	await _attendi(int(profilo["reazione"] * 60 * rng.randf()))
	Input.action_press("destra")
	await _salta(16)
	await _attendi(30)
	Input.action_release("destra")


func _sp_ponte_levatoio(meta: Vector2, op: Dictionary) -> void:
	var ponte: Node = liv.get("ponte")
	var fermo: Node = liv.get("fermo")
	await _vai(meta, {"tol": 0.6})
	if _interrotto():
		return
	var t := 0.0
	var capisce: float = {"negato": 25.0, "medio": 6.0, "esperto": 0.0}[nome_profilo]
	while t < 90.0 and not _interrotto():
		if ponte.get("abbassato") == true or ponte.get("giu") == true or (fermo and not is_instance_valid(fermo)) or _ponte_passabile():
			break
		if t >= capisce:
			if Partita.possiede("fascio") and profilo["cambia_armi"]:
				Partita.arma = "fascio"
				Partita.cambiato.emit()
				nives.verso = 1
				await _tieni(["sparo"], 70)
				Partita.arma = "rosa"
				Partita.cambiato.emit()
			else:
				await _spara_verso(Vector2(360.4, 6.6), 1.0)
		else:
			await _tieni(["sparo"], 30)
		t += 1.2
		await _attendi(10)
	await _attendi(60)


func _ponte_passabile() -> bool:
	var a := Vector2(363.5 * U, -1.0 * U)
	return _raggio(a, a + Vector2(0, 1.5 * U))


## Le isole del ponte di catene: salto sul bordo; chi conosce la bufera aspetta la calma.
func _sp_isole(meta: Vector2, op: Dictionary) -> void:
	var fino: float = op["fino"]
	var bufera: Node = liv.get("bufera")
	var prudente = rng.randf() < {"negato": 0.1, "medio": 0.5, "esperto": 0.95}[nome_profilo]
	var limite := 60 * 120
	var k := 0
	while P().x < fino and k < limite and not _interrotto():
		k += 1
		var tasti := {"destra": true}
		var a_terra := nives.is_on_floor()
		var raffica_vicina: bool = bufera != null and bufera.in_zona() and bufera.fase_ciclo() > bufera.CALMA - 1.5
		if prudente and bufera and (bufera.get("intensita") > 0.05 or raffica_vicina) and a_terra and _bordo_davanti(1.2):
			tasti.erase("destra")  # al riparo: aspetta che passi
		elif a_terra and _bordo_davanti(0.9) and _t_salto == 0:
			_t_salto = 18
			if rng.randf() < profilo["errore_salto"]:
				_t_salto = rng.randi_range(4, 8)
		if _t_salto > 0:
			_t_salto -= 1
			tasti["salto"] = true
		elif not a_terra and nives.balzo_disponibile and nives.velocity.y > -1.0 * U and not _terreno_sotto_davanti(1):
			tasti["salto"] = true
			_t_salto = 1
		_combatti(tasti, a_terra)
		if not tasti.has("destra") and not tasti.has("mira_ferma"):
			tasti.erase("sinistra")
		_schiva(tasti, a_terra)
		_applica(tasti)
		await physics_frame
	_rilascia_tutto()
	if k >= limite:
		await _aiuto(Vector2(fino, -2.0), "ponte di catene troppo lungo")


func _bordo_davanti(quanto: float) -> bool:
	var davanti := nives.global_position + Vector2(quanto * U, -4)
	return not _raggio(davanti, davanti + Vector2(0, 30))


## La spirale della torre: in cima a ogni rampa, salto e balzo verso quella sopra.
func _sp_torre(meta: Vector2, op: Dictionary) -> void:
	var giri := 0
	if P().x < 656.0 and P().y > 0.0:
		# dal cornicione esterno non si risale al pianerottolo: giù sulle rampe e di nuovo su
		eventi.append("%s: dal cornicione si torna giù e si risale la torre" % nome_profilo)
		await _vai(Vector2(662.0, P().y - 3.0), {"tol": 1.0, "tol_y": 30.0})
	while P().y < 18.8 and giri < 16 and not _interrotto():
		giri += 1
		var y := P().y
		var dir := "destra" if (y < -2.0 or (y > 5.5 and y < 12.5)) else "sinistra"
		var fine := 694.0 if dir == "destra" else 660.5
		await _vai(Vector2(fine, P().y), {"tol": 0.6, "tol_y": 30.0, "non_saltare": true})
		if _interrotto():
			return
		_rilascia_tutto()
		var buono = rng.randf() >= profilo["errore_salto"] * 2.0
		await _attendi(2)
		Input.action_press("salto")
		await _attendi(4)
		if OS.get_environment("TRACCIA") != "":
			print("        salto: a terra %s vy %.0f y %.2f" % [nives.is_on_floor(), nives.velocity.y, P().y])
		await _attendi(16 if buono else rng.randi_range(1, 8))
		Input.action_release("salto")
		await _attendi(1)
		Input.action_press("su")
		Input.action_press("salto")
		await _attendi(14)
		Input.action_release("salto")
		Input.action_release("su")
		await _attendi(40)
		if OS.get_environment("TRACCIA") != "":
			print("        torre giro %d %s → %s" % [giri, dir, P().snappedf(0.1)])
	if giri >= 16:
		await _aiuto(Vector2(660.0, 19.0), "torre: troppi tentativi")
	await _vai(Vector2(660.0, 19.0), {"tol": 0.8, "tol_y": 3.0})
	if op.get("segreto_cornicione", false):
		return
	# il salto finale verso il pianerottolo lo fa la tappa successiva


func _nodo_segreto(id: String) -> Node2D:
	for s in get_nodes_in_group("segreto"):
		if s.get("id") == id:
			return s
	return null


# =====================================================================================
#  Boss
# =====================================================================================

var _richiesta_colpo := false
var _ombre_paguro: Array = []
var _ombre_decise := {}


func _pericolo(x: float) -> bool:
	for ox in _ombre_paguro:
		if absf(ox - x) < 1.5:
			return true
	return false

var _schiva_sputo := false
var _t_boss := {}  # boss -> secondi di scontro accumulati (per capire il punto debole)


var _vite_boss := {}

func _capisce(chiave: String) -> bool:
	return _t_boss.get(chiave, 0.0) >= profilo["capisce_boss"]


func _boss() -> void:
	var chiave := stage_corrente
	var d: Dictionary = dati[stage_corrente]
	_vite_boss[chiave] = _vite_boss.get(chiave, -1) + 1
	if _vite_boss[chiave] >= (9 if OS.get_environment("SENZA_AIUTI") == "" else 25):
		# dopo nove tentativi il giocatore simulato non ce la fa: il boss si chiude a mano (registrato)
		await _chiudi_boss_a_mano()
		return
	var t := 0
	while t < 60 * 400:
		if Partita.stato == Partita.Stato.VINTO or _interrotto():
			return
		if not Partita.in_gioco():
			await physics_frame
			continue
		t += 1
		d["boss_secondi"] += 1.0 / 60.0
		_t_boss[chiave] = _t_boss.get(chiave, 0.0) + 1.0 / 60.0
		var tasti := {}
		var finito := false
		match stage_corrente:
			"livello1": finito = _turno_sentinella(tasti, chiave)
			"livello2": finito = _turno_scolopendra(tasti, chiave)
			"livello3": finito = _turno_manta(tasti, chiave)
			"stage_boss_a": finito = _turno_paguro(tasti, chiave)
		if finito:
			_rilascia_tutto()
			return
		if _richiesta_colpo:
			_richiesta_colpo = false
			await _colpo_a_terra()
			_storia_boss.clear()  # quello che si era visto prima del colpo non vale più
			continue
		_schiva_onde(tasti)
		_salta_ostacoli(tasti)
		if OS.get_environment("TRACCIA") != "" and t % 8 == 0:
			var bb = liv.get("sentinella") if stage_corrente == "livello1" else liv.get("boss")
			var onde := []
			for q in get_nodes_in_group("proiettile_nemico"):
				onde.append("%s@%.1f" % [q.get("aspetto"), q.global_position.x / U])
			print("        boss t%.1f P%s E%.0f tasti %s capito %s boss %s %s onde %s" % [t / 60.0, P().snappedf(0.1), Partita.energia, tasti.keys(), _capisce(chiave),
				(str(bb.get("_stato")) + " scudo " + str(bb.get("con_scudo")) + " x%.1f" % (bb.global_position.x / U)) if is_instance_valid(bb) and stage_corrente == "livello1" else ((str(bb.get("stato")) + " aperta " + str(bb.get("aperta")) + " testa %s" % ((bb.testa / U).snappedf(0.1) if bb.get("testa") != null else bb.global_position / U)) if is_instance_valid(bb) else "-"), "", onde])
		_applica(tasti)
		await physics_frame
	await _aiuto(P(), "scontro col boss oltre 400 s")


## Le onde che corrono sul terreno si saltano: chi le vede in tempo (e decide di farlo) salta.
func _schiva_onde(tasti: Dictionary) -> void:
	for p in get_nodes_in_group("proiettile_nemico"):
		if not is_instance_valid(p) or not p.get("raso_terra"):
			continue
		var dx: float = p.global_position.x - nives.global_position.x
		var v: Vector2 = p.velocita
		if absf(dx) > 4.0 * U or signf(v.x) == signf(dx):
			continue
		if not _schiva_decisa.has(p):
			_schiva_decisa[p] = rng.randf() < profilo["schivata"]
			_visto_da[p] = 0.0
		_visto_da[p] = _visto_da.get(p, 0.0) + 1.0 / 60.0
		var arrivo := absf(dx) / maxf(absf(v.x), 1.0)
		if _schiva_decisa[p] and _visto_da[p] >= profilo["reazione"] and arrivo < 0.35 and nives.is_on_floor() and _t_salto == 0:
			tasti.erase("rotola"); tasti.erase("mira_ferma")
			_t_salto = 18
			tasti["salto"] = true
			return


func _chiudi_boss_a_mano() -> void:
	var d: Dictionary = dati[stage_corrente]
	d["aiuti"].append({"da": [snappedf(P().x, 0.1), snappedf(P().y, 0.1)], "a": [0, 0], "motivo": "boss chiuso a mano dopo %d tentativi" % _vite_boss[stage_corrente], "tappa": _tappa_nome})
	print("[%s]   AIUTO: boss chiuso a mano dopo %d tentativi" % [nome_profilo, _vite_boss[stage_corrente]])
	# entra nell'arena perché lo scontro parta, poi il boss viene sconfitto d'ufficio
	for k in 60 * 20:
		var b = liv.get("sentinella") if stage_corrente == "livello1" else liv.get("boss")
		if b and is_instance_valid(b) and liv.get("combattimento"):
			break
		await _passo_generico(Vector2(P().x + 3.0, P().y), {})
	_rilascia_tutto()
	var b = liv.get("sentinella") if stage_corrente == "livello1" else liv.get("boss")
	match stage_corrente:
		"livello1":
			b.attivo = false
		"livello2":
			b.vita = 1; b.aperta = true; b.ferisci(5, true, b.testa)
		"livello3":
			b.vita = 0
			b._sconfitta_inizia()
			b.sconfitta.emit()
		"stage_boss_a":
			b._finale()
	for k in 60 * 8:
		if Partita.stato == Partita.Stato.VINTO or paused:
			return
		await physics_frame


func _salta_ostacoli(tasti: Dictionary) -> void:
	if _t_salto > 0:
		_t_salto -= 1
		tasti["salto"] = true
	elif nives.is_on_floor() and nives.is_on_wall() and (tasti.has("destra") or tasti.has("sinistra")) and not tasti.has("mira_ferma") and not tasti.has("rotola"):
		_t_salto = 18
		tasti["salto"] = true


## Cosa vede il giocatore dello stato del boss: con il ritardo della sua reazione.
var _storia_boss: Array = []

func _visto(stato: Dictionary) -> Dictionary:
	_storia_boss.append(stato)
	var ritardo = int(profilo["reazione"] * 60)
	while _storia_boss.size() > ritardo + 1:
		_storia_boss.pop_front()
	return _storia_boss[0]


func _mira_a_punto(tasti: Dictionary, p: Vector2, ferma := true) -> void:
	var d := p - (nives.global_position + Vector2(0, -1.0 * U))
	var m := _dir8(d)
	_t_mira -= 1.0 / 60.0
	if _t_mira <= 0.0:
		_t_mira = 0.3
		_mira_dir = m
		if rng.randf() < profilo["errore_mira"]:
			_mira_dir = m.rotated(PI / 4.0 * (1 if rng.randf() < 0.5 else -1)).round()
	m = _mira_dir
	tasti.erase("destra"); tasti.erase("sinistra"); tasti.erase("su"); tasti.erase("giu")
	if m.x > 0.5: tasti["destra"] = true
	elif m.x < -0.5: tasti["sinistra"] = true
	if m.y < -0.5: tasti["su"] = true
	elif m.y > 0.5: tasti["giu"] = true
	if ferma and nives.is_on_floor():
		tasti["mira_ferma"] = true
	tasti["sparo"] = true


## Il posto a distanza d dal boss, dalla parte di Nives se c'è spazio, altrimenti dall'altra.
func _lato_con_spazio(bx: float, x: float, d: float, x0: float, x1: float) -> float:
	var lato := 1.0 if x > bx else -1.0
	if bx + lato * d < x0 + 1.0 or bx + lato * d > x1 - 1.0:
		lato = -lato
	return clampf(bx + lato * d, x0 + 1.0, x1 - 1.0)


## Spostandosi verso il posto scelto si spara lo stesso, se il bersaglio è dalla parte verso cui si va.
func _spara_camminando(tasti: Dictionary, p: Vector2) -> void:
	var avanti := 1.0 if tasti.has("destra") else (-1.0 if tasti.has("sinistra") else 0.0)
	var dx := p.x - nives.global_position.x
	if avanti == 0.0 or signf(dx) == avanti:
		tasti["sparo"] = true
		if p.y < nives.global_position.y - 2.0 * U and absf(dx) < 6.0 * U:
			tasti["su"] = true


func _vai_x(tasti: Dictionary, x: float, tol := 0.6) -> bool:
	if stage_corrente == "stage_boss_a" and _pericolo(x):
		for k in range(1, 8):
			if not _pericolo(x + k * 0.5): x += k * 0.5; break
			if not _pericolo(x - k * 0.5): x -= k * 0.5; break
	var dx := x - P().x
	if absf(dx) <= tol:
		return true
	tasti["destra" if dx > 0 else "sinistra"] = true
	return false


func _arma(nome: String) -> void:
	if Partita.arma != nome and Partita.possiede(nome) and profilo["cambia_armi"]:
		Partita.arma = nome
		Partita.cambiato.emit()


## Senza aver capito il punto debole: spara al centro del boss e schiva come può.
func _boss_ingenuo(tasti: Dictionary, b: Node2D) -> void:
	var p := b.global_position + Vector2(0, -20)
	var dist := absf(p.x - nives.global_position.x)
	if dist < 4.0 * U:
		tasti["destra" if nives.global_position.x > p.x else "sinistra"] = true
	else:
		_mira_a_punto(tasti, p, rng.randf() < 0.8)
	_schiva(tasti, nives.is_on_floor())


var _onde_viste := {}
var _t_dopo_onda := 99.0


## La Sentinella: con lo scudo lancia un'onda ogni 3 s. Chi ha capito aspetta l'onda a distanza, la salta,
## poi corre sotto e fa il colpo a terra; senza scudo spara da 6 unità finché lo scudo non si ricompone.
func _turno_sentinella(tasti: Dictionary, chiave: String) -> bool:
	var s: Node2D = liv.get("sentinella")
	if not liv.get("combattimento"):
		if liv.get("vinto"):
			return true
		_vai_x(tasti, 700.0)
		return false
	if not is_instance_valid(s) or not s.attivo:
		return true
	_t_dopo_onda += 1.0 / 60.0
	for q in get_nodes_in_group("proiettile_nemico"):
		if q.get("raso_terra") and not _onde_viste.has(q):
			_onde_viste[q] = true
			_t_dopo_onda = 0.0
	var v := _visto({"scudo": s.con_scudo and s._stato != "scudo_strappato", "x": s.global_position.x / U, "stato": s._stato, "dopo_onda": _t_dopo_onda})
	if not _capisce(chiave):
		_boss_ingenuo(tasti, s)
		return false
	var x0: float = liv.ARENA_X0 + 1.0
	if v["scudo"]:
		var finestra: bool = v["dopo_onda"] > 0.25 and v["dopo_onda"] < 2.2
		if finestra and v["stato"] != "colpo_di_scudo":
			if _vai_x(tasti, v["x"] - 3.2, 0.5) and nives.is_on_floor() and _t_salto == 0:
				_richiesta_colpo = true
		else:
			_vai_x(tasti, maxf(v["x"] - 8.0, x0), 0.8)
	else:
		if _vai_x(tasti, maxf(v["x"] - 6.0, x0), 1.0):
			_mira_a_punto(tasti, s.global_position + Vector2(0, -40), true)
		_schiva(tasti, nives.is_on_floor())
	return false


func _turno_scolopendra(tasti: Dictionary, chiave: String) -> bool:
	var b: Node2D = liv.get("boss")
	if b == null or not is_instance_valid(b):
		if liv.get("vinto"):
			return true
		_vai_x(tasti, 412.0)
		return false
	if b._vinto:
		return true
	var h: Vector2 = b.testa
	var v := _visto({"stato": b.stato, "aperta": b.aperta, "testa": h, "sopra": h.y < b.suolo - 4.0})
	if not _capisce(chiave):
		_boss_ingenuo(tasti, b)
		tasti.erase("giu")
		return false
	var vicino_al_corpo := false
	for pz in b.get("_parti"):
		if pz.attivo and pz.global_position.distance_to(nives.global_position + Vector2(0, -0.9 * U)) < 1.9 * U:
			vicino_al_corpo = true
	if vicino_al_corpo and (nives.raccolta or rng.randf() < profilo["rotola_contatto"]):
		# a contatto col corpo: a sfera non fa male, e via dalla testa
		tasti["rotola"] = true
		tasti["sinistra" if h.x > nives.global_position.x else "destra"] = true
		if nives.global_position.x < b.x_sinistra + 1.5 * U:
			tasti.erase("sinistra"); tasti["destra"] = true
		elif nives.global_position.x > b.x_destra - 1.5 * U:
			tasti.erase("destra"); tasti["sinistra"] = true
	elif v["stato"] in ["corsa", "salto", "emersione", "gonfio", "rientro"] and not v["aperta"]:
		if rng.randf() < profilo["rotola_contatto"] or nives.raccolta:
			tasti["rotola"] = true
		var via := "sinistra" if h.x > nives.global_position.x else "destra"
		if nives.global_position.x < b.x_sinistra + 2.0 * U:
			via = "destra"
		elif nives.global_position.x > b.x_destra - 2.0 * U:
			via = "sinistra"
		tasti[via] = true
	elif v["aperta"] and v["sopra"]:
		# testa aperta: da un punto lontano dal corpo (il contatto fa male) e con la linea di tiro libera
		_arma("rosa")
		var posto := _posto_sicuro(b, h)
		if posto == INF:
			# nessun punto sicuro: si allontana dal corpo e aspetta
			var lontano: float = (b.x_sinistra + b.x_destra) * 0.5 / U
			lontano = b.x_destra / U - 2.0 if h.x / U < lontano else b.x_sinistra / U + 2.0
			_vai_x(tasti, lontano, 1.0)
		elif _vai_x(tasti, posto, 0.5):
			_mira_a_punto(tasti, h)
		_schiva(tasti, nives.is_on_floor())
	elif v["stato"] == "sputo" and v["sopra"]:
		# i cristalli cadono sui segni a terra: chi ha visto il segno sotto di sé si sposta tra due segni
		var segni := []
		for sg in get_nodes_in_group("segno_cristallo"):
			if sg.get("_t") != null and sg._t > profilo["reazione"]:
				if not _ombre_decise.has(sg):
					_ombre_decise[sg] = rng.randf() < profilo["schivata"] + 0.1
				if _ombre_decise[sg]:
					segni.append(sg.global_position.x / U)
		if not segni.is_empty():
			var xn: float = nives.global_position.x / U
			var vicino := false
			for sx in segni:
				if absf(sx - xn) < 1.2:
					vicino = true
			if vicino:
				var meglio := xn
				for k in range(1, 10):
					for dir in [1.0, -1.0]:
						var c: float = xn + dir * k * 0.4
						var libero: bool = c > b.x_sinistra / U + 0.8 and c < b.x_destra / U - 0.8
						for sx in segni:
							if absf(sx - c) < 1.3:
								libero = false
						if libero and meglio == xn:
							meglio = c
				_vai_x(tasti, meglio, 0.25)
				return false
		var in_arrivo := false
		for q in get_nodes_in_group("proiettile_nemico"):
			if q.get("aspetto") == "cristallo" and q.global_position.distance_to(nives.global_position) < 7.0 * U:
				in_arrivo = true
		if in_arrivo and rng.randf() < profilo["schivata"] * 0.1 + (0.9 if _schiva_sputo else 0.0):
			_schiva_sputo = true
			var via := "destra" if nives.global_position.x > h.x else "sinistra"
			if nives.global_position.x > b.x_destra - 2.0 * U: via = "sinistra"
			elif nives.global_position.x < b.x_sinistra + 2.0 * U: via = "destra"
			tasti[via] = true
		else:
			if not in_arrivo:
				_schiva_sputo = false
			_arma("fascio" if nome_profilo == "esperto" else "rosa")
			_mira_a_punto(tasti, h)
	elif v["stato"] == "gonfio" and _gonfio_vicino(b):
		# la sabbia si gonfia sotto i piedi: via di lì
		var gx: float = b._gonfio.x
		tasti["sinistra" if gx > nives.global_position.x else "destra"] = true
	else:
		_schiva(tasti, nives.is_on_floor())
	return false


## Un punto sul fondo del bacino da cui sparare alla testa senza toccare il corpo né colpirlo.
func _posto_sicuro(b: Node, h: Vector2) -> float:
	var parti: Array = b.get("_parti")
	var suolo: float = b.suolo
	var migliore := INF
	var x: float = b.x_sinistra / U + 0.8
	while x < b.x_destra / U - 0.8:
		var centro := Vector2(x * U, suolo - 0.9 * U)
		var ok := absf(x * U - h.x) > 2.0 * U and absf(x * U - h.x) < 9.0 * U
		for pz in parti:
			if ok and pz.attivo and not pz.testa:
				if pz.global_position.distance_to(centro) < 1.8 * U:
					ok = false
				elif Geometry2D.get_closest_point_to_segment(pz.global_position, centro + Vector2(0, -0.1 * U), h).distance_to(pz.global_position) < 0.45 * U:
					ok = false  # la placca ferma i colpi
		if ok and absf(x - P().x) < absf(migliore - P().x):
			migliore = x
		x += 0.5
	return migliore


func _gonfio_vicino(b: Node) -> bool:
	var g: Vector2 = b.get("_gonfio")
	return g != Vector2.INF and absf(g.x - nives.global_position.x) < 2.5 * U


func _turno_manta(tasti: Dictionary, chiave: String) -> bool:
	var m: Node2D = liv.get("boss")
	if m == null or not is_instance_valid(m):
		if liv.get("vinto"):
			return true
		_vai_x(tasti, 570.0)
		return false
	if m.stato == "sconfitta":
		return true
	var v := _visto({"stato": m.stato, "branchie": m.branchie_aperte, "b": m.branchie_globali()})
	if not _capisce(chiave):
		_boss_ingenuo(tasti, m)
		if v["stato"] == "radente" and rng.randf() < profilo["rotola_contatto"]:
			tasti.clear()
			tasti["rotola"] = true
		return false
	if v["stato"] == "radente":
		tasti["rotola"] = true
	elif v["branchie"]:
		if nives.raccolta:
			return false
		var b: Vector2 = v["b"]
		var lato := -1.0 if nives.global_position.x < b.x else 1.0
		var meta := clampf(b.x / U + lato * 2.6, liv.ARENA_X0 + 1.0, liv.ARENA_X1 - 1.0)
		if _vai_x(tasti, meta, 0.6):
			_mira_a_punto(tasti, b)
		else:
			tasti["sparo"] = true
	else:
		_vai_x(tasti, 577.5, 0.5)
		_schiva(tasti, nives.is_on_floor())
	return false


func _turno_paguro(tasti: Dictionary, chiave: String) -> bool:
	var b: Node2D = liv.get("boss")
	if b == null or not is_instance_valid(b):
		if liv.get("vinto"):
			return true
		_vai_x(tasti, 720.0)
		return false
	if b._vinto:
		return true
	var x0: float = liv.ARENA_X0
	var x1: float = liv.ARENA_X1
	var v := _visto({"fase": b.fase, "stato": b.stato, "t": b._t, "lente": b.lente_aperta, "corpo": b.corpo_vulnerabile,
		"bx": b.global_position.x / U, "lx": b.lente_globale().x / U, "ly": -b.lente_globale().y / U, "lato": b._lato})
	if not _capisce(chiave):
		_boss_ingenuo(tasti, b)
		return false
	var x := P().x
	var bx: float = v["bx"]
	# addosso al guscio il contatto fa male: chi lo sa resta a sfera e si allontana
	var addosso: bool = b.get("_urto") != null and b._urto.overlaps_body(nives)
	if b.stato == "stordito" and v["corpo"] and not (addosso and b._contatto):
		# stordito contro la parete: si spara da dove si è, anche da vicino
		_mira_a_punto(tasti, b._corpo.global_position)
		return false
	if (addosso or (absf(b.global_position.x / U - x) < 3.6 and absf(-b.global_position.y / U - P().y) < 4.0)) and b._contatto and not (v["lente"] and not addosso) and (nives.raccolta or rng.randf() < profilo["rotola_contatto"]):
		tasti["rotola"] = true
		var via := "sinistra" if b.global_position.x / U > x else "destra"
		if x < x0 + 1.5: via = "destra"
		elif x > x1 - 1.5: via = "sinistra"
		tasti[via] = true
		return false
	# le ombre a terra segnano dove cade un cristallo (dopo un secondo e tre quarti): chi le ha viste
	# non si ferma sopra un'ombra
	_ombre_paguro.clear()
	for o in liv.get_children():
		# un'ombra resta pericolosa anche dopo lo sparo, finché il mortaio non è caduto (un secondo)
		var viva: bool = o.get("grande") != null and o.get("_t") != null and (o._fatto == false or (not o.grande and o._t < float(o.get("preavviso") if o.get("preavviso") != null else 1.0) + 1.0))
		if viva and o._t > profilo["reazione"]:
			if not _ombre_decise.has(o):
				_ombre_decise[o] = rng.randf() < profilo["schivata"] + 0.1
			if _ombre_decise[o]:
				_ombre_paguro.append(o.global_position.x / U)
	if _pericolo(x):
		var meglio := x
		for k in range(1, 12):
			for segno in [1.0, -1.0]:
				var c: float = x + segno * k * 0.5
				if c > x0 + 1.0 and c < x1 - 1.0 and not _pericolo(c) and meglio == x:
					meglio = c
		tasti.clear()
		_vai_x(tasti, meglio, 0.3)
		if OS.get_environment("TRACCIA") != "":
			print("        ombra! x %.1f → %.1f ombre %s" % [x, meglio, _ombre_paguro])
		return false
	match v["fase"]:
		1:
			if v["stato"] in ["carica", "chela"] and v["t"] > 0.4:
				if rng.randf() < profilo["rotola_contatto"] or nives.raccolta:
					tasti["rotola"] = true
					if v["stato"] == "carica" and profilo["schivata"] >= 0.5:
						# in sfera si passa attraverso il paguro che carica: si finisce dalla parte libera
						tasti["destra" if bx > x else "sinistra"] = true
			elif v["lente"]:
				# la lente sta in alto: si spara in diagonale, da tanto lontano quanto è alta
				var alta: float = maxf(3.2, -b.lente_globale().y / U - (P().y + 1.0))
				var meta: float = _lato_con_spazio(b.lente_globale().x / U, x, alta, x0, x1)
				if _vai_x(tasti, meta):
					_mira_a_punto(tasti, b.lente_globale())
				else:
					_spara_camminando(tasti, b.lente_globale())
			elif v["corpo"]:
				var meta: float = _lato_con_spazio(bx, x, 5.0, x0, x1)
				if _vai_x(tasti, meta, 1.0):
					_mira_a_punto(tasti, b._corpo.global_position)
				else:
					_spara_camminando(tasti, b._corpo.global_position)
			else:
				var meta: float = x0 + 3.0 if bx > (x0 + x1) * 0.5 else x1 - 3.0
				_vai_x(tasti, meta, 1.0)
				_schiva(tasti, nives.is_on_floor())
		2:
			var ancora := _ancora()
			if v["stato"] == "onda" and v["t"] > 0.3 and nives.is_on_floor() and _onda_vicina():
				if rng.randf() < profilo["schivata"] + 0.2:
					_t_salto = 16
			elif ancora:
				var ax: float = ancora.global_position.x / U
				if _vai_x(tasti, ax - 3.5 if x < ax else ax + 3.5, 0.8):
					_mira_a_punto(tasti, ancora.global_position)
			elif v["stato"] == "falene":
				if Partita.possiede("fascio") and profilo["cambia_armi"]:
					_arma("fascio")
					var alto: float = v["ly"] - 24.0
					if _vai_x(tasti, v["lx"] - alto, 0.4):
						_mira_a_punto(tasti, b.lente_globale())
				else:
					_combatti(tasti, nives.is_on_floor())
			elif v["lente"]:
				_arma("rosa")
				var lx: float = v["lx"]
				if _vai_x(tasti, lx - 4.0 if x < lx else lx + 4.0, 0.8):
					_mira_a_punto(tasti, b.lente_globale())
			else:
				_schiva(tasti, nives.is_on_floor())
		3:
			_arma("rosa")
			var riparo: float = x0 + 13.0 if v["lato"] > 0.0 else x0 + 8.0
			var lx: float = v["lx"]
			if v["stato"] == "appiglio":
				if _vai_x(tasti, lx, 0.5) and nives.is_on_floor() and _t_salto == 0:
					_richiesta_colpo = true
			elif v["stato"] == "raggio":
				_vai_x(tasti, riparo, 0.4)
			elif not v["stato"] in ["balzo", "corda", "atterraggio"]:
				if _vai_x(tasti, lx - 5.6 * v["lato"], 0.6) and v["lente"]:
					_mira_a_punto(tasti, b.lente_globale())
			else:
				_schiva(tasti, nives.is_on_floor())
	return false


func _ancora() -> Node:
	for n in liv.find_children("*", "Area2D", true, false):
		if n.get("parte") == "ancora" and is_instance_valid(n):
			return n
	return null


func _onda_vicina() -> bool:
	for p in get_nodes_in_group("proiettile_nemico"):
		if p.get("aspetto") == "onda" and absf(p.global_position.x - nives.global_position.x) < 2.2 * U:
			return true
	return false


# =====================================================================================
#  Utilità
# =====================================================================================

var _ripartenze := 0
var _rip_inizio := 0
var _pos_prima := Vector2.ZERO


func _interrotto() -> bool:
	return _ripartenze != _rip_inizio or Partita.stato == Partita.Stato.VINTO or _livello_cambiato


func _controlla_ripartenza() -> void:
	if not nives or not is_instance_valid(nives):
		return
	var pos := nives.global_position
	if pos.distance_to(_pos_prima) > 3.0 * U and pos.distance_to(nives.punto_ripartenza) < 2.0:
		_ripartenze += 1
		var d: Dictionary = dati.get(stage_corrente, {})
		if d and _pos_prima.y > nives.limite_caduta - 3.0 * U:
			d["cadute_senza_morte"] = d.get("cadute_senza_morte", 0) + 1
			d["morti"].append({"x": snappedf(_pos_prima.x / U, 0.1), "y": snappedf(-_pos_prima.y / U, 0.1), "causa": "caduta (-25 energia)", "secondo": snappedf(d["frame"] / 60.0, 0.1), "tappa": _tappa_nome, "vita": false})
	_pos_prima = pos


func P() -> Vector2:
	_aggancia()
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


# il gioco può ricreare il livello (inizio partita, continua): si riprende il riferimento
func _aggancia() -> void:
	if is_instance_valid(gioco.livello) and gioco.livello != liv:
		if gioco.livello.scene_file_path != _scena_stage:
			_livello_cambiato = true
		liv = gioco.livello
		nives = liv.nives
	elif not is_instance_valid(nives) and is_instance_valid(liv):
		nives = liv.nives


func _rilascia_tutto() -> void:
	for a in ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]:
		Input.action_release(a)
	_t_salto = 0


func _tieni(azioni: Array, frame: int) -> void:
	for a in azioni:
		Input.action_press(a)
	await _attendi(frame)
	for a in azioni:
		Input.action_release(a)


func _salta(frame: int) -> void:
	Input.action_press("salto")
	await _attendi(frame)
	Input.action_release("salto")


func _premi(a: String) -> void:
	Input.action_press(a)
	await process_frame
	await process_frame
	Input.action_release(a)
	await process_frame


# sulle schermate (gioco in pausa) un evento d'azione arriva sempre come «appena premuto»
func _evento(a: String) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = true
	Input.parse_input_event(e)
	await process_frame
	await process_frame
	var r := InputEventAction.new()
	r.action = a
	r.pressed = false
	Input.parse_input_event(r)
	await process_frame


func _premi_finche_cambia() -> void:
	var prima: Node = gioco.livello
	for k in 20:
		await _evento("salto")
		await _attendi(10)
		if gioco.livello != prima:
			return


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame
