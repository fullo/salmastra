extends SceneTree
## Tre giocatori simulati percorrono un livello vero, dalla partenza alla soglia dell'arena, con creature e
## pericoli svegli: dicono dove si perde energia, dove si muore e quanto ci si mette. Vale per ogni livello
## fatto con LivelloBase. I boss hanno le loro prove (docs/gameplay/modalita.md dice quali).
##   STAGE=b_livello1 PROFILO=negato|medio|esperto SEME=1 godot --headless --path . --fixed-fps 60 -s tests/giocatori.gd
##   ARMI, ARMA: vedi tests/corredo.gd.  LIMITE: secondi di gioco (900).  TRACCIA=1: ogni ferita e ogni aiuto.
##   PACIFICO=1: non combatte mai.  ARMI consigliate: livello2 "rosa:2,dischi:1,fascio:1", livello3 "rosa:3,dischi:2,fascio:1".
##   DA=x: parte da lì (la superficie più vicina).
##
## Il percorso non è scritto a mano: all'inizio (e ogni pochi secondi, perché i piani si muovono) si cercano
## con dei raggi tutte le superfici, si collegano quelle raggiungibili con una corsa, un salto o due, e si segue
## la strada più corta. Dove serve un meccanismo che non sa usare (funi, vele, tubi, magneti) resta fermo e riceve un
## "aiuto": è un limite suo, non del livello. Quei passaggi sono provati a mano in tests/prova_<livello>.gd.

const U := 29.0
const PASSO := 0.25
## Oltre questa larghezza un baratro chiede lo slancio della sfera, che il giocatore simulato non sa prendere: lì riceve
## un aiuto. Prima ci provava e ci cadeva quasi sempre, e sembrava una difficoltà del livello.
const LARGO_MAX := 8.6
const TASTI := ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]
const PERICOLI := ["proiettile_nemico", "creatura", "getto", "pressa", "lente", "punte", "nube", "forno", "stalattite", "masso",
	"cielo_dei_fulmini", "bersaglio"]

## reazione: secondi prima di rispondere a ciò che si vede; mira e salto: quante volte si sbagliano; schivata: quante
## volte si prova a evitare un pericolo visto; distanza: a che distanza ci si ferma a sparare; attende: quante volte si
## aspetta che un getto, una pressa o una fiamma si fermi; pazienza: secondi a sparare prima di scavalcare.
## riparo: la parte di ogni ferita che una persona si sarebbe evitata. Il simulato vede poco e schiva male; questo
## numero lo riporta a un giocatore vero. Taratura: Francesco, che si dice medio-esperto, non perde vite fino al Paguro.
const PROFILI := {
	"negato": {"reazione": 0.45, "mira": 0.35, "salto": 0.15, "schivata": 0.2, "distanza": 1.8, "attende": 0.4, "pazienza": 2.0, "riparo": 0.3},
	"medio": {"reazione": 0.2, "mira": 0.08, "salto": 0.01, "schivata": 0.9, "distanza": 4.6, "attende": 0.97, "pazienza": 6.0, "riparo": 0.75},
	"esperto": {"reazione": 0.15, "mira": 0.03, "salto": 0.0, "schivata": 0.97, "distanza": 5.0, "attende": 1.0, "pazienza": 6.0, "riparo": 0.85},
}

var prof := {}
var stage := ""
var liv: Node2D
var nives: CharacterBody2D
var traccia := false
var pacifico := OS.get_environment("PACIFICO") != ""  # corre e schiva soltanto: spara solo a ciò che sbarra la strada
var Partita: Node:
	get:
		return root.get_node("/root/Partita")

# --- la mappa delle superfici ---
var _stella := AStar2D.new()
var _nodi := []        # [x, y, basso, componente]
var _colonne := {}     # indice di colonna -> nodi
var _larghe := {}      # componente -> quante colonne
var _x0 := 0.0
var _meta := 0.0
var _pericolo_statico: Array[Rect2] = []

# --- il giocatore ---
var _via := PackedVector2Array()  # punti ancora da percorrere
var _via_salti := []              # per ogni punto: ci si arriva saltando
var _k := 0
var _t := 0.0
var _salto_fino := 0
var _in_salto := false
var _arrivo := Vector2.ZERO
var _mobile: Node2D
var _scarto := Vector2.ZERO
var _sbagliato := false
var _secondo := false
var _visti := {}
var _decisi := {}
var _mira := Vector2.RIGHT
var _t_mira := 0.0
var _t_spara := {}
var _scavalca := 0.0

# --- il resoconto ---
var fonti := {}
var morti := []
var cadute := 0          # vite perse nei baratri: per metà sono inciampi del simulato, si contano a parte
var _vuoto := false      # l'ultima vita se n'è andata cadendo da quasi sani
var aiuti := []
var passaggi := []       # punti saltati dopo due cadute
var _energia := 50.0
var _persa := 0.0
var _ultima_caduta := -INF
var _cadute := []        # [x, quante volte]
var _riprendi := -INF    # da dove ricominciare dopo una vita persa, invece che dalla lanterna
var _suolo_x := 0.0
var _appena_rialzata := false


func _initialize() -> void:
	stage = OS.get_environment("STAGE")
	var chi := OS.get_environment("PROFILO") if PROFILI.has(OS.get_environment("PROFILO")) else "medio"
	prof = PROFILI[chi]
	traccia = OS.get_environment("TRACCIA") != ""
	var seme := int(OS.get_environment("SEME")) if OS.get_environment("SEME") != "" else 1
	seed(seme)
	liv = load("res://scenes/%s.tscn" % stage).instantiate()
	preload("res://tests/senza_velo.gd").togli(liv)  # velo e vaso grande chiedono un'arma: qui si misura la strada
	root.add_child(liv)
	await _attendi(20)
	nives = liv.nives
	preload("res://tests/corredo.gd").metti(Partita)
	Partita.vite = 99
	_x0 = liv.partenza.x - 4.0
	_meta = liv.ARENA_X0 - 1.5
	_disegna_mappa()
	if OS.get_environment("DA") != "":
		_sposta_a(float(OS.get_environment("DA")))
	var limite := float(OS.get_environment("LIMITE")) if OS.get_environment("LIMITE") != "" else 900.0
	var vite: int = Partita.vite
	var fatto := P().x     # il punto più avanti raggiunto
	var fermo := 0.0
	var ultima_mappa := 0.0
	var tappe := []        # secondi e vite perse a ogni quarto di livello
	while _t < limite and P().x < _meta and not liv.get("combattimento"):
		await physics_frame
		_t += 1.0 / 60.0
		_conta()
		if Partita.vite < vite:
			if _vuoto:
				cadute += 1
			else:
				morti.append(snappedf(P().x, 1.0))
			_vuoto = false
			_annota_caduta()
			_appena_rialzata = true
			if traccia:
				print("  %.0f s  VITA PERSA a %s" % [_t, P().snapped(Vector2(0.1, 0.1))])
			vite = Partita.vite
			_energia = Partita.energia
			_via.clear()
			fermo = 0.0
			fatto = P().x
		if Partita.stato != Partita.Stato.GIOCO:
			_applica({})
			_via.clear()
			fatto = minf(fatto, P().x + 3.0)
			continue
		if _t - ultima_mappa > 3.0 and nives.is_on_floor():
			ultima_mappa = _t
			_disegna_mappa()
			_via.clear()
		if P().x > fatto + 0.5:
			fatto = P().x
			fermo = 0.0
			while P().x > _x0 + (_meta - _x0) * 0.25 * (tappe.size() + 1):
				tappe.append([roundi(_t), 99 - Partita.vite])
		else:
			fermo += 1.0 / 60.0
		if _appena_rialzata and nives.is_on_floor() and P().x < _riprendi - 1.0:
			_appena_rialzata = false
			_disegna_mappa()
			_sposta_a(_riprendi)
			fermo = 0.0
			fatto = P().x
			ultima_mappa = -9.0
			continue
		if nives.is_on_floor():
			_appena_rialzata = false
			_suolo_x = P().x
		if fermo > 14.0:
			_aiuta()
			fermo = 0.0
			fatto = P().x
			ultima_mappa = -9.0
			continue
		_gioca()
	_applica({})
	var elenco := []
	for f in fonti:
		elenco.append([fonti[f][0], f, fonti[f][1]])
	elenco.sort_custom(func(a, b): return a[0] > b[0])
	print("LIVELLO %s %s seme %d: %s in %.0f s, vite perse in combattimento %d a x %s, cadute %d, energia persa %.0f, aiuti %d a x %s, dopo due cadute a x %s, tappe %s" % [stage, chi, seme,
		"finito" if P().x >= _meta or liv.get("combattimento") else "NON FINITO (x %.0f)" % P().x, _t, morti.size(), morti, cadute, _persa, aiuti.size(), aiuti, passaggi, tappe])
	print("  da: ", elenco.map(func(e): return "%s %.0f (%d)" % [e[1], e[0], e[2]]))
	quit()


func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


# --- Resoconto -------------------------------------------------------------------------------------

func _conta() -> void:
	var e: float = Partita.energia
	if e < _energia - 0.5:
		var f := _fonte()
		if e <= 0.0 and _energia > 27.0 and not nives.is_on_floor():  # nessun colpo toglie tanto: è caduta
			f = "baratro"
			_ultima_caduta = P().x
		if f == "baratro" and e <= 0.0:
			_vuoto = nives.global_position.y > nives.limite_caduta - 12.0 * U or _energia > 27.0
		if not fonti.has(f):
			fonti[f] = [0.0, 0]
		fonti[f][0] += _energia - e
		fonti[f][1] += 1
		_persa += _energia - e
		if f != "baratro" and e > 0.0:
			# vedi "riparo" in PROFILI
			Partita.cura((_energia - e) * prof["riparo"])
			e = Partita.energia
		if traccia:
			print("  %.0f s  -%.0f da %s a %s%s" % [_t, _energia - e, f, P().snapped(Vector2(0.1, 0.1)), "" if nives.is_on_floor() else " in aria"])
	_energia = e


## Dopo una caduta ci riprova da dove è saltato; alla seconda nello stesso punto (è un passaggio che il giocatore
## simulato non sa fare) va oltre, su un piano solido.
func _annota_caduta() -> void:
	if _ultima_caduta == -INF:
		return
	var x := _ultima_caduta
	_ultima_caduta = -INF
	_riprendi = maxf(_riprendi, _suolo_x)
	for c in _cadute:
		if absf(c[0] - x) < 7.0:
			c[1] += 1
			if c[1] >= 2:  # ogni caduta in più lo porta un po' più in là
				_riprendi = maxf(_riprendi, x + 1.0 + 6.0 * (c[1] - 2))
				if c[1] == 2:
					passaggi.append(snappedf(x, 1.0))
			return
	_cadute.append([x, 1])


func _fonte() -> String:
	if nives.global_position.y > nives.limite_caduta - 2.0 * U or Partita.energia <= 0.0 and nives.velocity.y > 14.0 * U:
		_ultima_caduta = P().x
		return "baratro"
	var nome := "?"
	var dist := 5.0 * U
	for g in PERICOLI:
		for n in get_nodes_in_group(g):
			if not n is Node2D or n.is_in_group("cassa"):
				continue
			var d: float = n.global_position.distance_to(nives.global_position + Vector2(0, -28))
			if g in ["getto", "pressa", "forno", "lente"]:
				d = absf(n.global_position.x - nives.global_position.x) * 1.5 + 20.0
			if d < dist:
				dist = d
				nome = g if n.get("specie") == null else str(n.specie)
	if nome == "?" and Partita.energia <= 0.0:
		_ultima_caduta = P().x
		return "baratro"
	return nome


# --- La mappa --------------------------------------------------------------------------------------

func _spazio() -> PhysicsDirectSpaceState2D:
	return nives.get_world_2d().direct_space_state


func _libero(x: float, y: float, alto: float) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(0.5, alto - 0.35) * U
	q.shape = r
	q.transform = Transform2D(0.0, Vector2(x * U, -(y + 0.35 + (alto - 0.35) * 0.5) * U))
	q.collision_mask = 1
	for h in _spazio().intersect_shape(q, 8):
		if not _attraversabile(h.collider):
			return false
	return true


func _attraversabile(c: Object) -> bool:
	for f in c.get_children():
		if f is CollisionShape2D and not f.disabled and not f.one_way_collision:
			return false
	return true


func _disegna_mappa() -> void:
	_stella.clear()
	_nodi.clear()
	_colonne.clear()
	var x_min := _x0
	var x_max := _meta + 3.0
	if _t > 0.0:  # quando si rifà basta il tratto intorno
		x_min = maxf(_x0, P().x - 24.0)
		x_max = minf(_meta + 3.0, maxf(P().x + 55.0, _riprendi + 40.0))
	_pericolo_statico.clear()
	for n in get_nodes_in_group("punte"):
		var l: float = n.larghezza
		_pericolo_statico.append(Rect2(n.global_position - Vector2(l * 0.5 + 12.0, 70.0), Vector2(l + 24.0, 100.0)))
	var da := _spazio()
	var y0 := P().y + 34.0
	for i in range(int(x_min / PASSO), int(x_max / PASSO)):
		var x := i * PASSO
		var y := y0
		_colonne[i] = []
		for volta in 14:
			var q := PhysicsRayQueryParameters2D.create(Vector2(x, -y) * U, Vector2(x, -(y0 - 75.0)) * U, 1 | 8)
			q.exclude = [nives.get_rid()]
			var r := da.intersect_ray(q)
			if r.is_empty():
				break
			var ys: float = -r.position.y / U
			y = ys - 0.15
			if r.normal.y > -0.6 or -ys * U > nives.limite_caduta or _spinoso(r.position):
				continue
			var alto := _libero(x, ys, 2.0)
			if not alto and not _libero(x, ys, 1.2):
				continue
			var id := _nodi.size()
			_nodi.append([x, ys, not alto, id])
			_colonne[i].append(id)
			_stella.add_point(id, Vector2(x, ys), 1.0 if alto else 1.3)
			for v in _colonne.get(i - 1, []):
				if absf(_nodi[v][1] - ys) < 0.42:
					_stella.connect_points(id, v)
					_nodi[id][3] = _capo(v)
	var comp := {}
	for id in _nodi.size():
		var c := _capo(id)
		if not comp.has(c):
			comp[c] = []
		comp[c].append(id)
	_larghe.clear()
	for c in comp:
		_larghe[c] = comp[c].size()
	# i salti: per ogni coppia di superfici vicine, il passaggio più corto che ha la strada libera
	var capi := comp.keys()
	var campioni := {}
	for c in capi:
		var tutti: Array = comp[c]
		var s := []
		for k in range(0, tutti.size(), 3):
			s.append(tutti[k])
		if s[-1] != tutti[-1]:
			s.append(tutti[-1])
		campioni[c] = s
	for a in capi:
		var ax0: float = _nodi[comp[a][0]][0]
		var ax1: float = _nodi[comp[a][-1]][0]
		for b in capi:
			if a == b or _nodi[comp[b][0]][0] > ax1 + 11.0 or _nodi[comp[b][-1]][0] < ax0 - 11.0:
				continue
			var prove := []
			for i in campioni[a]:
				for j in campioni[b]:
					var dx: float = absf(_nodi[j][0] - _nodi[i][0])
					var dy: float = _nodi[j][1] - _nodi[i][1]
					if dx < 0.6 or dx > _gittata(dy):
						continue
					prove.append([dx + absf(dy) * 0.6, i, j])
			prove.sort_custom(func(p, q): return p[0] < q[0])
			for p in prove.slice(0, 10):
				if _strada(_nodi[p[1]], _nodi[p[2]]):
					_stella.connect_points(p[1], p[2], false)
					break


func _capo(i: int) -> int:
	while _nodi[i][3] != i:
		i = _nodi[i][3]
	return i


func _spinoso(p: Vector2) -> bool:
	for r in _pericolo_statico:
		if r.has_point(p):
			return true
	return false


## Quanto lontano si arriva, in orizzontale, atterrando dy più in alto.
func _gittata(dy: float) -> float:
	if dy > 4.2:
		return 0.0
	if dy > 2.3:
		return 6.4 - (dy - 2.3) * 1.3
	if dy > 0.0:
		return 8.4 - dy * 0.8
	return minf(8.4 - dy * 0.15, LARGO_MAX) if dy > -26.0 else 0.0


func _strada(a: Array, b: Array) -> bool:
	var alto := maxf(a[1], b[1]) + 1.0
	for pp in [[a[0], a[1] + 1.0, a[0], alto], [a[0], alto, b[0], alto], [a[0], alto + 0.8, b[0], alto + 0.8], [b[0], alto, b[0], b[1] + 0.6]]:
		var q := PhysicsRayQueryParameters2D.create(Vector2(pp[0], -pp[1]) * U, Vector2(pp[2], -pp[3]) * U, 1)
		q.exclude = [nives.get_rid()]
		var escl: Array[RID] = [nives.get_rid()]
		for k in 5:
			q.exclude = escl
			var r := _spazio().intersect_ray(q)
			if r.is_empty():
				break
			if not _attraversabile(r.collider):
				return false
			escl.append(r.rid)
	return true


func _vicino_a(p: Vector2, solo_sotto := false) -> int:
	var migliore := -1
	var dist := INF
	for id in _nodi.size():
		var d := Vector2(_nodi[id][0] - p.x, (_nodi[id][1] - p.y) * 2.0).length()
		if solo_sotto and _nodi[id][1] > p.y + 0.8:
			continue
		if d < dist:
			dist = d
			migliore = id
	return migliore


func _cerca_via() -> void:
	_via.clear()
	_k = 0
	var da := _vicino_a(P())
	if da < 0:
		return
	# la meta: il nodo più a destra della mappa; se non ci si arriva, il più avanti possibile
	var fine := 0
	for id in _nodi.size():
		if _nodi[id][0] > _nodi[fine][0]:
			fine = id
	var ids := _stella.get_id_path(da, fine, true)
	_via_salti.clear()
	for i in ids.size():
		_via.append(Vector2(_nodi[ids[i]][0], _nodi[ids[i]][1]))
		_via_salti.append(i > 0 and _capo(ids[i]) != _capo(ids[i - 1]))


## Il passaggio non riesce: si riparte dalla superficie seguente (oltre il punto raggiunto).
func _aiuta() -> void:
	var p := P()
	aiuti.append(snappedf(p.x, 1.0))
	_sposta_a(p.x + 4.0)
	_riprendi = maxf(_riprendi, P().x)
	if traccia:
		print("  %.0f s  aiuto da %s a %s" % [_t, p.snapped(Vector2(0.1, 0.1)), P().snapped(Vector2(0.1, 0.1))])


func _sposta_a(x: float) -> void:
	_applica({})
	var y := P().y
	var scelto := -1
	for id in _nodi.size():
		var n: Array = _nodi[id]
		if n[0] < x or n[2] or _larghe.get(_capo(id), 0) < 16:
			continue
		if scelto < 0 or (n[0] - x) * 1.5 + absf(n[1] - y) < (_nodi[scelto][0] - x) * 1.5 + absf(_nodi[scelto][1] - y):
			scelto = id
	if scelto < 0:
		return
	if nives.raccolta:
		nives._alzati()
	nives.global_position = Vector2(_nodi[scelto][0], -_nodi[scelto][1] - 0.1) * U
	nives.velocity = Vector2.ZERO
	_in_salto = false
	_via.clear()
	if traccia:
		print("  %.0f s  spostata a %s (cercava x %.1f)" % [_t, P().snapped(Vector2(0.1, 0.1)), x])


# --- Il giocatore ----------------------------------------------------------------------------------

func _gioca() -> void:
	var tasti := {}
	var p := P()
	var terra := nives.is_on_floor()
	if terra and _in_salto and _salto_fino <= 0:
		_in_salto = false
		_via.clear()
	if _via.is_empty() and terra:
		_cerca_via()
	if _in_salto:
		_vola(tasti, p)
	elif terra and not _via.is_empty():
		_cammina(tasti, p)
	elif not terra:
		# scivolata oltre un orlo senza volerlo: se davanti c'è il vuoto torna verso l'ultimo appoggio
		tasti["destra" if _raggio_suolo(p + Vector2(2.0, -4.0), 5.0) else "sinistra"] = true
		if nives.velocity.y > 6.0 * U and nives.balzo_disponibile and not nives.raccolta:
			tasti["salto"] = not Input.is_action_pressed("salto")
			if not tasti["salto"]:
				tasti.erase("salto")
	_combatti(tasti, terra)
	_schiva(tasti, terra)
	_applica(tasti)


func _cammina(tasti: Dictionary, p: Vector2) -> void:
	while _k < _via.size() - 1 and not _via_salti[_k + 1] and absf(_via[_k].x - p.x) < 0.3:
		_k += 1
	var v := _via[_k]
	if _k < _via.size() - 1 and _via_salti[_k + 1]:
		# in rincorsa verso il punto di stacco
		var b := _via[_k + 1]
		if absf(v.x - p.x) < 0.35 or signf(b.x - p.x) != signf(v.x - p.x) and absf(v.x - p.x) < 0.9:
			if _passaggio_chiuso(b.x):
				return
			if not _appoggio(b):  # il piano si è mosso o è crollato: aspetta e guarda di nuovo
				if Engine.get_physics_frames() % 15 == 0:
					_disegna_mappa()
					_via.clear()
				return
			_in_salto = true
			_arrivo = _dentro(b, signf(b.x - p.x))
			_mobile = _corpo_sotto(_arrivo)
			if _mobile:
				_scarto = _arrivo - Vector2(_mobile.global_position.x, -_mobile.global_position.y) / U
			_secondo = false
			_sbagliato = randf() < prof["salto"]
			_salto_fino = randi_range(3, 7) if _sbagliato else (18 if b.y > p.y - 3.0 or absf(b.x - p.x) > 5.0 else 5)
			tasti["salto"] = true
			tasti["destra" if b.x > p.x else "sinistra"] = true
			return
	elif _k >= _via.size() - 1 and absf(v.x - p.x) < 0.4:
		_via.clear()  # fine della strada conosciuta
		return
	if absf(v.y - p.y) > 2.5:  # è finita altrove
		_via.clear()
		return
	var dir := signf(v.x - p.x)
	var frana = liv.get("valanga")
	if frana != null and is_instance_valid(frana) and frana.attiva and not frana.finita:  # davanti alla valanga si rotola
		tasti["destra"] = true
		tasti["rotola"] = true
		return
	if _passaggio_chiuso(p.x + dir * 1.6):
		return
	tasti["destra" if dir > 0.0 else "sinistra"] = true
	# dove è basso si passa a sfera, e ci si rialza solo dove c'è posto
	for k in range(_k, mini(_k + 4, _via.size())):
		if not _via_salti[k] and _basso(_via[k]):
			tasti["rotola"] = true
	if nives.raccolta and not nives.puo_alzarsi():
		tasti["rotola"] = true
	if nives.is_on_wall() and not nives.raccolta and Engine.get_physics_frames() % 40 < 20:
		tasti["salto"] = true


## Non si mira all'orlo: il punto d'arrivo sta un po' dentro la superficie, se è larga.
func _dentro(b: Vector2, dir: float) -> Vector2:
	var id := _vicino_a(b)
	var bene := b
	for k in range(1, 5):
		var trovato := false
		for j in _colonne.get(roundi(b.x / PASSO) + int(dir) * k, []):
			if _capo(j) == _capo(id):
				bene = Vector2(_nodi[j][0], _nodi[j][1])
				trovato = true
		if not trovato:
			break
	return bene


func _corpo_sotto(b: Vector2) -> Node2D:
	var q := PhysicsRayQueryParameters2D.create(Vector2(b.x, -b.y - 0.6) * U, Vector2(b.x, -b.y + 0.6) * U, 1 | 8)
	var r := _spazio().intersect_ray(q)
	return r.collider if not r.is_empty() and r.collider is AnimatableBody2D else null


func _appoggio(b: Vector2) -> bool:
	return _raggio_suolo(b, 0.6)


func _raggio_suolo(b: Vector2, scarto: float) -> bool:
	var q := PhysicsRayQueryParameters2D.create(Vector2(b.x, -b.y - scarto) * U, Vector2(b.x, -b.y + scarto) * U, 1 | 8)
	q.exclude = [nives.get_rid()]
	return not _spazio().intersect_ray(q).is_empty()


## Su un appoggio che cede non ci si ferma a sparare.
func _cede() -> bool:
	for g in ["cornice", "passerella", "mensola_fragile", "vagone", "sabbia_da_fondere"]:
		for n in get_nodes_in_group(g):
			if absf(n.global_position.x - nives.global_position.x) < 2.6 * U and absf(n.global_position.y - nives.global_position.y) < 2.0 * U:
				return true
	return false


func _basso(v: Vector2) -> bool:
	for id in _colonne.get(roundi(v.x / PASSO), []):
		if absf(_nodi[id][1] - v.y) < 0.1:
			return _nodi[id][2]
	return false


func _vola(tasti: Dictionary, p: Vector2) -> void:
	if is_instance_valid(_mobile):  # il piano d'arrivo si muove: lo si segue con gli occhi
		_arrivo = Vector2(_mobile.global_position.x, -_mobile.global_position.y) / U + _scarto
	var dx := _arrivo.x - p.x
	if absf(dx) > 0.35:
		tasti["destra" if dx > 0.0 else "sinistra"] = true
	if _salto_fino > 0:
		_salto_fino -= 1
		tasti["salto"] = true
		return
	if _secondo or not nives.balzo_disponibile or nives.velocity.y < -0.5 * U:
		return
	# in discesa: si arriva? altrimenti secondo salto
	var vy: float = nives.velocity.y / U
	var h := p.y - _arrivo.y
	var serve := h < (0.15 if absf(dx) > 0.8 else -0.1)
	if not serve:
		var t := (-vy + sqrt(vy * vy + 68.0 * h)) / 34.0
		serve = absf(dx) - 0.5 > t * 7.5 and h < 1.2
	if serve and not (_sbagliato and randf() < 0.9):
		_secondo = true
		_salto_fino = 12
		tasti["salto"] = true
		if h < -0.8:
			tasti["su"] = true


## C'è un getto, una pressa, una fiamma o una nube in funzione fra qui e x? Chi sa aspettare, aspetta.
func _passaggio_chiuso(x: float) -> bool:
	var p := nives.global_position
	var a := minf(p.x, x * U) - 0.3 * U
	var b := maxf(p.x, x * U) + 0.3 * U
	for g in ["getto", "pressa", "forno"]:
		for n in get_nodes_in_group(g):
			var o: Vector2 = n.global_position
			var mezza := 22.0
			var vivo := false
			match g:
				"getto":
					vivo = n.caldo and n.acceso and n.stato != "ferma"
				"pressa":
					mezza = 40.0
					vivo = n._giu > 0.05 or n._t > n.attesa - 0.1
				"forno":
					vivo = not n.spento and (n.soffia or n._t > n.attesa - 0.1)
					o.x += n.verso * 55.0
					mezza = 60.0
			if not vivo or o.x + mezza < a or o.x - mezza > b or absf(o.x - p.x) < mezza:
				continue
			if absf(o.y - p.y) > 6.0 * U:
				continue
			if not _decisi.has([n, int(_t / 4.0)]):
				_decisi[[n, int(_t / 4.0)]] = randf() < prof["attende"]
			if _decisi[[n, int(_t / 4.0)]]:
				return true
	return false


func _vede(a: Vector2, b: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(a, b, 1)
	q.exclude = [nives.get_rid()]
	return _spazio().intersect_ray(q).is_empty()


func _combatti(tasti: Dictionary, terra: bool) -> void:
	_scavalca = maxf(0.0, _scavalca - 1.0 / 60.0)
	if nives.raccolta or tasti.has("rotola") or _cede():
		return
	var occhi := nives.global_position + Vector2(0, -32)
	var scelto: Node2D = null
	var dist := 10.0 * U
	for c in get_nodes_in_group("bersaglio"):
		if not c is Node2D or not is_instance_valid(c) or c.get("attivo") == false or c.is_in_group("boss"):
			continue
		var cattivo: bool = c.is_in_group("creatura") or c.is_in_group("nube") or c.is_in_group("masso")
		if pacifico and not c.is_in_group("fragile"):
			continue
		if not cattivo and not c.is_in_group("cassa") and not c.is_in_group("diapason") and not c.is_in_group("fragile"):
			continue
		var d: Vector2 = c.global_position + Vector2(0, -10) - occhi
		if absf(d.y) > 6.0 * U or d.x < -5.0 * U or d.length() > dist + (0.0 if cattivo else -3.0 * U) or not _vede(occhi, occhi + d):
			continue
		_visti[c] = _visti.get(c, 0.0) + 1.0 / 60.0
		if _visti[c] < prof["reazione"]:
			continue
		dist = d.length()
		scelto = c
	if scelto == null or _scavalca > 0.0:
		return
	var d: Vector2 = scelto.global_position + Vector2(0, -10) - occhi
	_t_mira -= 1.0 / 60.0
	if _t_mira <= 0.0:
		_t_mira = 0.25
		var a := snappedf(d.angle(), PI / 4.0)
		if absf(d.y) < 0.9 * U:
			a = 0.0 if d.x > 0.0 else PI
		if randf() < prof["mira"]:
			a += PI / 4.0 * (1.0 if randf() < 0.5 else -1.0)
		_mira = Vector2(cos(a), sin(a)).round()
	tasti["sparo"] = true
	if not terra or _in_salto:
		return
	var cattivo: bool = not scelto.is_in_group("cassa") and not scelto.is_in_group("fragile")
	if not cattivo and absf(d.y) > 0.9 * U:
		return
	_t_spara[scelto] = _t_spara.get(scelto, 0.0) + 1.0 / 60.0
	if _t_spara[scelto] > prof["pazienza"]:
		_t_spara[scelto] = 0.0
		_scavalca = 2.5
		return
	var dritto := _mira.y == 0.0
	if dritto and dist > prof["distanza"] * U:
		if d.x < 0.0 and dist < 5.0 * U:  # alle spalle
			tasti.erase("destra")
			tasti["sinistra"] = true
			tasti["mira_ferma"] = true
		return
	# fermarsi a mirare, o indietreggiare se è troppo vicino
	for k in ["destra", "sinistra", "salto"]:
		tasti.erase(k)
	_in_salto = false
	if dritto and dist < prof["distanza"] * 0.6 * U and _suolo_dietro(-signf(d.x)) and fmod(_t, 1.0) < 0.6:
		tasti["destra" if d.x < 0.0 else "sinistra"] = true
		return
	tasti["mira_ferma"] = true
	if _mira.x != 0.0:
		tasti["destra" if _mira.x > 0.0 else "sinistra"] = true
	if _mira.y != 0.0:
		tasti["su" if _mira.y < 0.0 else "giu"] = true


func _suolo_dietro(dir: float) -> bool:
	var p := nives.global_position + Vector2(dir * 1.3 * U, -8)
	return not _vede(p, p + Vector2(0, 1.2 * U))


## Colpi in arrivo e contatti: chi li vede in tempo salta (o si abbassa se passano alti).
func _schiva(tasti: Dictionary, terra: bool) -> void:
	if not terra or _in_salto or nives.raccolta:
		return
	var petto := nives.global_position + Vector2(0, -28)
	for g in ["proiettile_nemico", "masso", "creatura"]:
		for n in get_nodes_in_group(g):
			if not is_instance_valid(n) or not n is Node2D or n.get("attivo") == false:
				continue
			var d: Vector2 = n.global_position - petto
			if d.length() > 5.5 * U:
				continue
			var id: int = n.get_instance_id()
			var prima: Array = _decisi.get(id, [n.global_position, _t, randf() < prof["schivata"], 0.0])
			var v: Vector2 = (n.global_position - prima[0]) * 60.0
			prima[0] = n.global_position
			_decisi[id] = prima
			if not prima[2]:
				if g == "creatura" and _t - prima[1] > 3.0:  # ci si riprova
					_decisi[id] = [n.global_position, _t, randf() < prof["schivata"], 0.0]
				continue
			if _t - prima[1] < prof["reazione"] or v.dot(d) >= 0.0 and g != "creatura":
				continue
			if g == "creatura" and (d.length() > 1.9 * U or absf(d.y) > 1.5 * U):
				continue
			if g != "creatura" and d.length() / maxf(v.length(), 1.0) > 0.38:
				continue
			if d.y < -0.35 * U and g != "creatura":
				for k in ["destra", "sinistra", "salto"]:
					tasti.erase(k)
				tasti["giu"] = true
				tasti.erase("mira_ferma")
				return
			if absf(d.y) > 2.2 * U:
				continue
			# salta sopra: in avanti se si va da quella parte, altrimenti sul posto
			tasti.clear()
			tasti["salto"] = true
			if not pacifico:
				tasti["sparo"] = true
			var dir := signf(d.x) if _suolo_dietro(signf(d.x) * 2.5) else 0.0
			if dir != 0.0:
				tasti["destra" if dir > 0.0 else "sinistra"] = true
			_in_salto = true
			_mobile = null
			_arrivo = P() + Vector2(dir * 3.4, 0)
			_secondo = false
			_sbagliato = false
			_salto_fino = 17
			return


func _applica(tasti: Dictionary) -> void:
	for a in TASTI:
		if tasti.get(a, false):
			Input.action_press(a)
		else:
			Input.action_release(a)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame
