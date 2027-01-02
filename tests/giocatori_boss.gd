extends SceneTree
## I tre giocatori simulati contro i boss di livello che non avevano ancora uno scontro a profili: Testuggine,
## Cabina Madre, Salamandra, Opilione, Formicaleone. Vite vere, nessun salvagente.
##   BOSS=testuggine|cabina|salamandra|opilione|formicaleone PROFILO=negato|medio|esperto SEME=1 PARTITE=3 \
##     godot --headless --path . --fixed-fps 60 -s tests/giocatori_boss.gd
## Armi con ARMI e ARMA (tests/corredo.gd). TRACCIA=1 scrive ogni ferita.
## Chi gioca si accorge di ogni cambio di mossa e di ogni pericolo dopo i suoi riflessi; per ogni pericolo decide
## una volta sola se lo sbaglia; per i primi secondi non sa dov'è il punto debole.

const U := 29.0
const Corredo := preload("res://tests/corredo.gd")
const TASTI := ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]
## riflessi (fotogrammi), quota di pericoli sbagliati, secondi prima di capire il punto debole
const PROFILI := {"negato": [27, 0.4, 40.0], "medio": [17, 0.18, 15.0], "esperto": [9, 0.05, 0.0]}
const SCENE := {"testuggine": "b_livello1", "cabina": "b_livello2", "salamandra": "b_livello3", "opilione": "c_livello1", "formicaleone": "d_livello1"}

var liv: Node2D
var nives: CharacterBody2D
var nome := ""
var profilo: Array
var capito := false
var t := 0
var vite_perse := 0
var _tasti := {}
var _stati: Array = []  # mosse del boss non ancora notate: [fotogramma, stato]
var _s := ""  # la mossa del boss come la vede chi gioca, in ritardo
var _t_s := 0  # da quale fotogramma la vede
var _sbagli := {}
var _visti := {}  # pericolo -> fotogramma in cui è comparso
var _salto_fino := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	nome = OS.get_environment("BOSS")
	var chi := OS.get_environment("PROFILO") if PROFILI.has(OS.get_environment("PROFILO")) else "medio"
	profilo = PROFILI[chi]
	var seme := int(OS.get_environment("SEME")) if OS.has_environment("SEME") else 1
	var partite := int(OS.get_environment("PARTITE")) if OS.has_environment("PARTITE") else 1
	await process_frame
	Partita.vita_persa.connect(func(): vite_perse += 1)
	Partita.rialzata_sul_posto.connect(func(): vite_perse += 1)
	for k in partite:
		seed(seme + k)
		await _partita(chi, seme + k)
	quit()


func _partita(chi: String, seme: int) -> void:
	Partita.nuova_partita()
	liv = load("res://scenes/%s.tscn" % SCENE[nome]).instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	await _attendi(5)
	nives = liv.nives
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.queue_free()
	Corredo.metti(Partita)
	Partita.vite = 99
	await _porta()
	var limite := int(OS.get_environment("LIMITE")) if OS.has_environment("LIMITE") else 420
	var danni := {}
	var colpi: int = nives.colpi_subiti
	t = 0
	vite_perse = 0
	_stati.clear()
	_visti.clear()
	_salto_fino = -99
	_oltre = 0
	_t_s = 0
	_s = ""
	_sbagli.clear()
	while not liv.vinto and t < 60 * limite:
		await physics_frame
		if Partita.stato != Partita.Stato.GIOCO:
			continue
		Partita.tempo = 600.0
		t += 1
		capito = t / 60.0 > profilo[2]
		_tasti = {}
		var b = liv.boss
		if is_instance_valid(b) and liv.combattimento:
			_guarda(b.stato)
			call("_" + nome, b)
		else:
			_tasti["destra"] = true
		var ora := _tasti
		for a in TASTI:
			if ora.has(a) and not Input.is_action_pressed(a):
				Input.action_press(a)
			elif not ora.has(a) and Input.is_action_pressed(a):
				Input.action_release(a)
		if nives.colpi_subiti > colpi:
			colpi = nives.colpi_subiti
			var s: String = b.stato if is_instance_valid(b) else "?"
			danni[s] = danni.get(s, 0) + 1
			if OS.has_environment("TRACCIA"):
				print("  %.1f s  %s  Nives %s boss %s  energia %.0f  vita %d  vite perse %d" % [t / 60.0, s, P().snappedf(0.1), (b.global_position / U).snappedf(0.1), Partita.energia, b.vita, vite_perse])
	for a in TASTI:
		Input.action_release(a)
	print("BOSS %s %s seme %d: %s in %.0f s, vite perse %d, ferite %s%s" % [nome, chi, seme, "VINTO" if liv.vinto else "NON VINTO", t / 60.0, vite_perse, danni, "" if liv.vinto or not is_instance_valid(liv.boss) else ", vita del boss %d/%d" % [liv.boss.vita, liv.boss.vita_max]])
	liv.queue_free()
	await _attendi(4)


func _porta() -> void:
	var da: Vector2 = {"testuggine": Vector2(403, 23.2), "cabina": Vector2(402, 0), "salamandra": Vector2(548, -30), "opilione": Vector2(400, 0), "formicaleone": Vector2(392, 0)}[nome]
	if liv.get("ARENA_X0") != null:
		da.x = liv.ARENA_X0 - 2.0 if nome != "testuggine" else liv.ARENA_X0 + 3.0
	var y := -40.0
	# appoggia Nives sul terreno sotto il punto di partenza
	var alto := Vector2(da.x * U, -60.0 * U)
	var arrivo: float = {"testuggine": 23.4, "cabina": INF, "salamandra": INF, "opilione": INF, "formicaleone": INF}[nome]
	if arrivo == INF:
		for a in ["ORLO", "ARENA_Y"]:
			if liv.get(a) != null:
				arrivo = liv.get(a) + 0.1
				break
	nives.global_position = Vector2(da.x * U, -arrivo * U)
	nives.velocity = Vector2.ZERO
	nives.punto_ripartenza = nives.global_position
	await _attendi(30)


# --- Percezione ---

func _nx() -> float:
	return nives.global_position.x


func _guarda(stato: String) -> void:
	if _stati.is_empty() or _stati[-1][1] != stato:
		_stati.append([t, stato])
	while not _stati.is_empty() and t - _stati[0][0] >= profilo[0] and (_s != _stati[0][1] or _stati.size() > 1):
		if _s != _stati[0][1]:
			_s = _stati[0][1]
			_t_s = t
		if _stati.size() == 1:
			break
		_stati.pop_front()


## Vero se questo pericolo non è ancora stato notato, o se chi gioca lo sbaglia (deciso una volta sola).
func _sbaglia(id: Variant, subito := false) -> bool:
	if not _visti.has(id):
		_visti[id] = t
	if not subito and t - _visti[id] < profilo[0]:
		return true
	if not _sbagli.has(id):
		_sbagli[id] = randf() < profilo[1]
	return _sbagli[id]


func _verso(meta: float, tol := 8.0) -> bool:
	var x := _nx()
	if meta > x + tol:
		_tasti["destra"] = true
	elif meta < x - tol:
		_tasti["sinistra"] = true
	else:
		return true
	return false


func _mira(p: Vector2) -> void:
	var d := p - (nives.global_position + Vector2(0, -1.0 * U))
	var a := snappedf(d.angle(), PI / 4.0)
	var m := Vector2(cos(a), sin(a)).round()
	_tasti.erase("destra")
	_tasti.erase("sinistra")
	if m.x > 0.5: _tasti["destra"] = true
	if m.x < -0.5: _tasti["sinistra"] = true
	if m.y < -0.5: _tasti["su"] = true
	_tasti["mira_ferma"] = true
	_tasti["sparo"] = true


func _salta(durata := 20) -> void:
	if t > _salto_fino + 6 and nives.is_on_floor():
		_salto_fino = t + durata


func _tieni_salto() -> void:
	if t < _salto_fino:
		_tasti["salto"] = true
		_tasti.erase("mira_ferma")


# --- I cinque boss ---

func _testuggine(b: Node2D) -> void:
	var x := _nx()
	var id := "%s%d" % [_s, b._mossa]
	var finita: bool = _s == "ribaltata" and (b._danno_ribaltata >= b.DANNO_PER_VOLTA or b._t_stato > (2.0 if b.furia else 2.8))
	if finita or _s in ["torna", "risale"]:
		_scavalca(b, x)
		return
	match _s:
		"chiusura", "rotola", "ribalta":
			if _sbaglia(id, true):
				_tasti["rotola"] = true  # crede che la sfera basti
				return
			_sul_cornicione(x, false)
		"ribaltata":
			if not capito and b._mossa < 4:
				if absf(b.global_position.x - x) > 5.0 * U:
					_verso(b.global_position.x + 4.0 * U)
				_tasti["sparo"] = true
				return
			if _verso(b.global_position.x + 2.6 * U, 14.0):
				_mira(b.global_position + Vector2(0, -30))
		_:
			# i sassi ricadono a passi regolari: ci si mette nel varco più vicino
			var cadute := []
			for p in get_nodes_in_group("proiettile_nemico"):
				if "gravita" in p and p.gravita > 0.0 and not _sbaglia(b._mossa * 10 + 3):
					var alto: float = maxf(nives.global_position.y - 0.8 * U - p.global_position.y, 0.0)
					var manca: float = (-p.velocita.y + sqrt(p.velocita.y * p.velocita.y + 2.0 * p.gravita * alto)) / p.gravita
					cadute.append(p.global_position.x + p.velocita.x * manca)
			if not cadute.is_empty():
				var varco := x
				var meglio := -INF
				for k in range(-8, 9):
					var c: float = x + k * 8.0
					var d := 40.0
					for q in cadute:
						d = minf(d, absf(q - c))
					if d - absf(k) * 0.5 > meglio:
						meglio = d - absf(k) * 0.5
						varco = c
				_verso(varco, 5.0)
			elif _verso((liv.ARENA_X0 + 5.0) * U, 24.0):
				_tasti["destra"] = true
				_tasti["mira_ferma"] = true
			_tasti["sparo"] = true
			for m in get_nodes_in_group("masso"):
				if _sbaglia(m.get_instance_id()):
					continue
				var d: float = m.global_position.x - x
				if d > 0.0 and d < 3.4 * U:
					_salta(18)
			_tieni_salto()


var _oltre := 0

## Risale, rotolando o camminando: si corre a monte e poi, con due salti, le si passa sopra.
func _scavalca(b: Node2D, x: float) -> void:
	var d: float = x - b.global_position.x
	if _oltre > 0:
		_oltre -= 1
		_tasti["sinistra"] = true
		if _oltre > 28 or _oltre < 26 and _oltre > 12:
			_tasti["salto"] = true
		return
	if d < -1.0 * U:
		_verso(b.global_position.x - 4.0 * U)
	elif d < 8.0 * U and x < b.x_destra - 2.0 * U or x < (liv.ARENA_X0 + 14.0) * U:
		_tasti["destra"] = true
	elif _s in ["torna", "risale"] and d < 7.5 * U and nives.is_on_floor():
		_oltre = 50


## Salto e doppio salto fin sul cornicione a sinistra dell'arena della Testuggine.
func _sul_cornicione(x: float, da_destra: bool) -> void:
	if P().y > liv.ARENA_Y0 + 4.0:
		_verso((liv.ARENA_X0 + 1.2) * U)  # al muro: dal costone cadono due sassi più in là
		return
	var bordo: float = (liv.ARENA_X0 + (4.2 if da_destra else 3.6)) * U
	if x > bordo + 10.0:
		_tasti["sinistra"] = true
	elif nives.is_on_floor() and t > _salto_fino + 4:
		_salto_fino = t + 23
	if not nives.is_on_floor() and nives.velocity.y > -70.0 and nives.balzo_disponibile and t > _salto_fino + 1:
		_salto_fino = t + 14
	if t < _salto_fino:
		_tasti["salto"] = true
	if not nives.is_on_floor() and nives.velocity.y > -100.0:
		_tasti["su"] = true
		if x > (liv.ARENA_X0 + 2.4) * U:
			_tasti["sinistra"] = true


func _cabina(b: Node2D) -> void:
	var x := _nx()
	var id := "%s%d" % [_s, b._mosse]
	var masso := false
	for m in get_nodes_in_group("masso_boss"):
		if signf(x - m.global_position.x) == m.verso and absf(m.global_position.x - x) < 6.0 * U:
			masso = true
			if absf(m.global_position.x - x) < 3.4 * U and not _sbaglia(m.get_instance_id()):
				_salta(18)
	var centro: float = (b.x_sinistra + b.x_destra) * 0.5
	if _s in ["pendolo_carica", "pendolo"] and not _sbaglia(id, true):
		_tasti["rotola"] = true
		return
	var c: Vector2 = b.centro() + Vector2(b.NUCLEO_X, 0.1 * U)
	if masso and capito and absf(x - b.position.x) < 4.6 * U:
		_verso(b.position.x + (5.0 if x > b.position.x and b.position.x < b.x_destra - 6.0 * U or b.position.x < b.x_sinistra + 6.0 * U else -5.0) * U)
		if absf(x - b.position.x) < 3.2 * U and t < _salto_fino:
			_salto_fino = mini(_salto_fino, t + 4)  # sotto la cabina il salto si tiene basso
		_tieni_salto()
		return
	if b.aperta and _s in ["aperta", "intontita"]:
		var bassa: bool = b.calo > 0.5 * U
		var meta := c.x
		if bassa:  # intontita, è scesa: da vicino si tocca, si tira in diagonale
			meta = b.position.x + (1.0 if x > b.position.x else -1.0) * 3.5 * U
			if meta < b.x_sinistra + 0.6 * U: meta = b.position.x + 3.5 * U
			if meta > b.x_destra - 0.6 * U: meta = b.position.x - 3.5 * U
		if not capito:
			meta = c.x + (4.5 * U if c.x < centro else -4.5 * U)
		if not masso and not (_s == "aperta" and b._t < 0.5) and _verso(meta, 0.35 * U):
			_mira(c)
	elif _s == "bulloni":
		# fuori dalla striscia che la cabina sta per attraversare: le si passa dietro
		var avanti := signf(b._x_meta - b.position.x)
		var d := (x - b.position.x) * avanti
		if d > -2.0 * U and d < 4.0 * U and not _sbaglia(id, true):
			_tasti["sinistra" if avanti > 0.0 else "destra"] = true
	elif _s == "benna_scuote" and absf(x - b.position.x) < 2.4 * U and not _sbaglia(id, true):
		_tasti["sinistra" if b.position.x > centro else "destra"] = true
	_tieni_salto()


func _salamandra(b: Node2D) -> void:
	var x := _nx()
	var sacco: Vector2 = b.sacco_globale()
	var centro: float = (b.x_sinistra + b.x_destra) * 0.5
	var meta: float = b.bocca().x + b._dir * 7.2 * U
	if _s == "parete":
		meta = sacco.x + signf(centro - sacco.x) * 6.0 * U
	if not capito:
		meta = b.bocca().x + b._dir * 5.0 * U
	# stretta fra lei e la parete: a sfera le si passa attraverso
	var spalle: float = x - b.x_sinistra if x < b.global_position.x else b.x_destra - x
	var stretta: bool = absf(b.global_position.x - x) < 7.5 * U and spalle < 3.0 * U and (_s == "cammina" or _s == "parete" and b._parete <= 0.0)
	if (stretta or nives.raccolta and absf(b.global_position.x - x) < 6.0 * U) and not _sbaglia("stretta%d" % b._mossa, true):
		_tasti["rotola"] = true
		_tasti["destra" if x < centro and spalle < 3.0 * U or nives.raccolta and nives.velocita_rotola > 0.0 else "sinistra"] = true
		return
	for s in b._segni:
		if absf(x - s[0]) < 1.4 * U and not _sbaglia("segno%.0f" % s[0]):
			meta = s[0] + (2.2 * U if x >= s[0] and s[0] < b.x_destra - 3.0 * U or s[0] < b.x_sinistra + 3.0 * U else -2.2 * U)
	meta = clampf(meta, b.x_sinistra + 0.8 * U, b.x_destra - 0.8 * U)
	for o in b._onde:
		if absf(o[0] - x) < 1.8 * U and signf(x - o[0]) == o[1] and not _sbaglia("onda%d%d" % [b._mossa, int(o[1])]):
			_salta(16)
	for p in get_nodes_in_group("proiettile_nemico"):
		var dove: Vector2 = p.global_position - nives.global_position
		if dove.length() < 3.2 * U and dove.dot(p.velocita) < 0.0 and not _sbaglia(p.get_instance_id()):
			_salta(18)
	if _verso(meta, 0.7 * U):
		_mira(sacco if capito else b.bocca())
	else:
		_tasti["sparo"] = true
	_tieni_salto()


func _opilione(b: Node2D) -> void:
	var x := _nx()
	var meta := x
	var spara := false
	match _s:
		"mira":
			if not _sbaglia("mira%d" % _t_s, true):
				meta = b.position.x
		"piantato":
			meta = b.position.x + 6.0
			spara = absf(x - meta) < 14.0
		"passeggia", "scende":
			meta = b.position.x + 6.0 if absf(b.position.x - x) < 200.0 and capito else x
			spara = absf(x - meta) < 14.0
	if _s in ["scuote", "volta"]:
		var pericoli := []
		for s in get_nodes_in_group("stalattite"):
			if s.subito and s.stato in ["trema", "cade"] and not _sbaglia(s.get_instance_id()):
				pericoli.append(s.global_position.x)
		var meglio := -1.0
		if not pericoli.is_empty():
			for k in range(-6, 7):
				var c: float = clampf(x + k * 20.0, b.x_sinistra + 30.0, b.x_destra - 30.0)
				var d := 999.0
				for q in pericoli:
					d = minf(d, absf(q - c))
				if minf(d, 40.0) - absf(k) * 0.5 > meglio:
					meglio = minf(d, 40.0) - absf(k) * 0.5
					meta = c
	if not capito and spara:
		spara = false
		meta = b.position.x + 90.0
		_tasti["sparo"] = true
	_verso(meta)
	if spara:
		_tasti.erase("destra")
		_tasti.erase("sinistra")
		for a in ["su", "mira_ferma", "sparo"]:
			_tasti[a] = true


func _formicaleone(b: Node2D) -> void:
	var x := _nx()
	var lato := -1.0 if x < b._tana.x else 1.0
	var meta: float = b._tana.x + lato * 8.6 * U
	var spara := false
	match _s:
		"scatto", "prepara":
			if not _sbaglia("scatto%d" % (_t_s / 60 / 4), true):
				if _s == "scatto":
					meta = b._tana.x
					if absf(b.position.x - x) < 7.5 * U:
						_salta(18)
						if not nives.is_on_floor() and nives.velocity.y > -40.0 and nives.balzo_disponibile and t > _salto_fino + 2:
							_salto_fino = t + 14
		"disteso":
			var dietro: float = b.position.x - 14.0 * b._verso
			if capito:
				meta = dietro + (2.2 * U if x > dietro else -2.2 * U)
				spara = absf(x - meta) < 0.6 * U
			else:
				meta = b.position.x + lato * 5.0 * U
				_tasti["sparo"] = true
			if spara:
				_tasti["destra" if dietro > x else "sinistra"] = true
				for a in ["su", "mira_ferma", "sparo"]:
					_tasti[a] = true
		_:
			for z in get_nodes_in_group("proiettile_nemico"):
				if z.get("segno") and absf(z.segno.x - x) < 46.0 and not _sbaglia(z.get_instance_id()):
					meta = z.segno.x + (60.0 if z.segno.x < b.x_sinistra + 90.0 or (x > z.segno.x and z.segno.x < b.x_destra - 90.0) else -60.0)
	if not spara:
		_verso(meta)
	_tieni_salto()


# --- Utilità ---

func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame
