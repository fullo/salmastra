extends Node2D
## L'Opilione delle Volte: boss intermedio del livello 1 del bioma C («La Gola Buia»), una fase.
## Cammina a testa in giù sulla volta dell'arena. Le zampe sono animate a pezzi: ogni punta resta ferma
## dove poggia e fa un passo solo quando il corpo si è allontanato, quindi non striscia mai.
##   Lance: si ferma sopra Nives; quattro sbuffi di polvere segnano dove pianterà le zampe. Poi le zampe
##     scendono una dopo l'altra e restano conficcate: il corpo si cala, si gira e scopre il cristallo
##     sotto il ventre. È il momento di colpirlo da sotto.
##   Stalattiti: scuote la volta e fa cadere stalattiti sulle ombre segnate a terra.
##   Passeggiata: scende e attraversa la sala a grandi passi. Ferisce solo la punta che si posa; il
##     cristallo è spento e incassa un terzo del danno.
## Il guscio para tutto. A ogni discesa il cristallo regge al più DANNO_PER_VOLTA.

signal sconfitta

const U := 29.0
const Stalattite := preload("res://scripts/grotta/stalattite.gd")
const CARTELLA := "res://assets/c_1_grotta/opilione/"
const VITA := 180
const DANNO_PER_VOLTA := 30
const ALTO_VOLTA := 2.5 * U  # quanto pende il corpo sotto la volta
const ALTO_LANCE := 3.3 * U  # altezza del corpo dal suolo con le zampe piantate
const PUNTATE := 3.2 * U  # quanto pendono sotto il corpo le lance pronte a cadere
const CADUTA := 0.2  # secondi dalla posa di carico al suolo
const AFFONDO := 15.0  # quanto entrano nel terreno
const ALTO_PASSO := 4.5 * U
const ANCHE := [-20.0, -7.0, 7.0, 20.0]  # attacco delle zampe sul corpo
const APERTURA := [-92.0, -52.0, 46.0, 90.0]  # dove poggiano, rispetto al corpo
const LUNGHE := [44.0, 78.0, 112.0]  # coscia, tibia, lancia

var nome_boss := "L'Opilione delle Volte"
var x_sinistra := 0.0  # bordi dell'arena, suolo e volta (pixel del livello)
var x_destra := 0.0
var y_suolo := 0.0
var y_volta := 0.0
var vita := VITA
var vita_max := VITA
var stato := "dorme"
var durezza := 1.2  # quota di danno dei suoi colpi (vedi giocatrice.gd): deve costare una vita al giocatore medio
var furia := false

var _info := {}
var _tex := {}
var _zampe: Array = []
var _corpo: Area2D
var _cristallo: Area2D
var _nives: Node2D
var _t := 0.0
var _t_stato := 0.0
var _mossa := 0
var _giro := PI  # 0 = in piedi, PI = appeso alla volta
var _verso := -1.0
var _segni: Array = []  # punti a terra dove cadranno le lance
var _fatte := 0
var _danno_volta := 0
var _scorta := 0.0
var _lampo := 0.0
var _centro := 0.0  # dove si ferma il corpo quando conficca le lance
var _meta_x := 0.0
var _vinta := false
var _polveri: Array = []  # [posizione, tempo, grandezza]
var _caduta: Sprite2D


class Zampa:
	var anca := 0.0
	var apertura := 0.0
	var scura := false
	var punta := Vector2.ZERO  # dove poggia, nel livello
	var da := Vector2.ZERO
	var a := Vector2.ZERO
	var t := 1.0  # 1 = ferma
	var durata := 0.24
	var lancia := false
	var gruppo := 0


class Zona extends Area2D:
	var boss: Node
	var nome := ""
	var attivo := false  # le mine non scoppiano da sole contro il boss: le fa scoppiare la miccia

	func _ready() -> void:
		add_to_group("bersaglio")
		add_to_group("boss_pezzo")

	func colpisci(d: int) -> void:
		boss.colpo(nome, d)


func _ready() -> void:
	z_index = -1  # dietro al bordo del terreno, così le punte piantate vi spariscono dentro
	add_to_group("boss")
	vita_max = Partita.vita_mostro(vita_max)
	vita = vita_max
	_info = JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + "opilione.json"))
	for nome in _info:
		_tex[nome] = load(CARTELLA + nome + ".png")
	position = Vector2((x_sinistra + x_destra) * 0.5 + 3.0 * U, y_volta + ALTO_VOLTA)
	for i in 8:
		var z := Zampa.new()
		var k := i % 4
		z.scura = i >= 4
		z.anca = ANCHE[k]
		z.apertura = APERTURA[k] * (0.72 if z.scura else 1.0)
		z.gruppo = (k + (1 if z.scura else 0)) % 2
		z.punta = Vector2(position.x + z.apertura, y_volta)
		_zampe.append(z)
	_corpo = _zona(Vector2(74, 34), "guscio")
	_corpo.collision_mask = 2
	_cristallo = _zona(Vector2(34, 26), "cristallo")
	_aggiorna_zone()


func _zona(misura: Vector2, nome: String) -> Area2D:
	var a := Zona.new()
	a.boss = self
	a.nome = nome
	a.collision_layer = 4
	a.collision_mask = 0
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = misura
	f.shape = r
	a.add_child(f)
	add_child(a)
	return a


func scoperto() -> bool:
	return stato == "piantato"


func _aggiorna_zone() -> void:
	_corpo.position = Vector2(-4.0 if _verso > 0.0 else 4.0, -10.0).rotated(_giro)
	_cristallo.position = Vector2(6.0, 24.0)
	_cristallo.set_deferred("monitorable", stato in ["piantato", "passeggia"])
	_corpo.set_deferred("monitorable", not _vinta)


# --- Andamento -------------------------------------------------------------------------------

func sveglia() -> void:
	if stato == "dorme":
		_cambia("risveglio")
		Suoni.suona("ruggito", -4.0, 1.5)
		Effetti.scuoti(0.4)


func _cambia(s: String) -> void:
	stato = s
	_t_stato = 0.0
	_fatte = 0


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	if _vinta:
		return
	_t += delta
	_t_stato += delta
	_lampo -= delta
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		if _nives == null:
			return
	match stato:
		"risveglio":
			if _t_stato > 1.1:
				_cambia("volta")
		"volta":
			_su_volta(delta)
		"mira":
			_mira()
		"piantato":
			_piantato(delta)
		"risale":
			_risale(delta)
		"scuote":
			_scuote()
		"scende":
			_scende(delta)
		"passeggia":
			_passeggia(delta)
	_muovi_zampe(delta)
	_aggiorna_zone()
	for i in range(_polveri.size() - 1, -1, -1):
		_polveri[i][1] += delta
		if _polveri[i][1] > 0.4:
			_polveri.remove_at(i)
	if stato != "dorme" and _corpo.overlaps_body(_nives):
		_nives.ferisci(14.0, _corpo.global_position)
	queue_redraw()


func _limita(x: float) -> float:
	return clampf(x, x_sinistra + 3.6 * U, x_destra - 3.6 * U)


## Insegue Nives camminando sulla volta, poi sceglie la mossa.
func _su_volta(delta: float) -> void:
	var meta := _limita(_nives.global_position.x)
	var v := (6.6 if furia else 5.4) * U
	if absf(meta - position.x) > 6.0:
		_verso = signf(meta - position.x)
	position.x = move_toward(position.x, meta, v * delta)
	position.y = lerpf(position.y, y_volta + ALTO_VOLTA + sin(_t * 5.0) * 3.0, delta * 5.0)
	if _t_stato < (0.9 if furia else 1.4):
		return
	var seq := ["lance", "passeggiata", "stalattiti", "lance"]
	var m: String = seq[_mossa % seq.size()]
	if m == "lance" and absf(meta - position.x) > 1.2 * U and _t_stato < 3.0:
		return  # prima arriva sopra Nives
	_mossa += 1
	match m:
		"lance":
			_segni.clear()
			# si scosta di lato, così una lancia interna cade dove sta Nives: libero è lo spazio sotto il corpo
			var dentro: int = 1 if _nives.global_position.x < position.x + 8.0 * _verso else 2
			_centro = _limita(position.x + clampf(_nives.global_position.x - position.x - APERTURA[dentro] * 1.12, -60.0, 60.0))
			for k in [0, 1, 2, 3]:
				_segni.append(clampf(_centro + APERTURA[k] * 1.12, x_sinistra + 10.0, x_destra - 10.0))
			_cambia("mira")
			Suoni.suona("sgretola", -10.0, 1.3)
		"stalattiti":
			_cambia("scuote")
			Suoni.suona("ruggito", -8.0, 1.7)
		"passeggiata":
			_meta_x = _limita(x_destra if _nives.global_position.x > position.x else x_sinistra)
			_cambia("scende")


## Preavviso di polvere: le quattro zampe chiare si staccano dalla volta e restano puntate in basso, ciascuna sopra il
## suo segno; poi cadono una dopo l'altra e il corpo scende con loro. Senza la posa di carico si vedevano solo appese
## e già piantate, mai in caduta (Francesco).
func _mira() -> void:
	var preavviso := 0.6 if furia else 0.75
	position.x = move_toward(position.x, _centro, 5.0 * U * get_physics_process_delta_time() * Partita.ritmo)
	if _t_stato < preavviso:
		if _t_stato > 0.12 and _fatte == 0:
			_fatte = 1
			for k in 4:
				_passo(_zampe[k], Vector2(lerpf(_centro, _segni[k], 0.9), position.y + PUNTATE), preavviso * 0.5)
		return
	if not _zampe[0].lancia:
		_fatte = 0
	position.y = lerpf(position.y, y_suolo - ALTO_LANCE * 1.7, get_physics_process_delta_time() * Partita.ritmo * 3.5)
	# prima le esterne, poi le interne
	var ordine := [0, 3, 1, 2]
	if _fatte < 4 and _t_stato > preavviso + _fatte * 0.14:
		var k: int = ordine[_fatte]
		var z: Zampa = _zampe[k]
		z.lancia = true
		_passo(z, Vector2(_segni[k], y_suolo), CADUTA)
		_fatte += 1
	if _fatte == 4 and _t_stato > preavviso + 0.75:
		_danno_volta = 0
		_segni.clear()
		_cambia("piantato")


## Zampe conficcate: il corpo si cala, si raddrizza e il cristallo resta scoperto.
func _piantato(delta: float) -> void:
	position.y = lerpf(position.y, y_suolo - ALTO_LANCE + sin(_t * 9.0) * 2.0, delta * 6.0)
	_giro = move_toward(_giro, 0.0, delta * 7.0)
	for i in range(4, 8):  # le zampe lontane lasciano la volta e poggiano a terra
		var z: Zampa = _zampe[i]
		if _t_stato > 0.1 and z.punta.y < y_suolo - 4.0 and z.t >= 1.0:
			_passo(z, Vector2(position.x + z.apertura * 1.15, y_suolo), 0.2)
	if _t_stato > (2.9 if furia else 3.6) or _danno_volta >= DANNO_PER_VOLTA and _t_stato > 0.9:
		_cambia("risale")


func _risale(delta: float) -> void:
	for i in 8:
		var z: Zampa = _zampe[i]
		if _t_stato > i % 4 * 0.09 and z.punta.y > y_volta + 4.0 and z.t >= 1.0:
			z.lancia = false
			_passo(z, Vector2(clampf(position.x + z.apertura, x_sinistra + 6.0, x_destra - 6.0), y_volta), 0.24)
	if _t_stato > 0.35:
		position.y = move_toward(position.y, y_volta + ALTO_VOLTA, 11.0 * U * delta)
		_giro = move_toward(_giro, PI, delta * 7.0)
	if _t_stato > 0.9 and position.y < y_volta + ALTO_VOLTA + 4.0:
		_giro = PI
		_cambia("volta")


func _scuote() -> void:
	position.x += sin(_t * 55.0) * 1.2
	var quante := 5 if furia else 4
	# due scosse: chi ha schivato la prima deve guardare di nuovo in alto
	if _fatte < 2 and _t_stato > 0.45 + _fatte * 1.3:
		_fatte += 1
		Effetti.scuoti(0.6)
		# una vicino a Nives, le altre sparse a distanza: fra due ombre c'è sempre posto
		var largo := (x_destra - x_sinistra - 2.0 * U) / quante
		var scarto := fposmod(_nives.global_position.x - x_sinistra - U, largo)
		for i in quante:
			var s := Stalattite.new()
			s.subito = true
			s.preavviso = (0.6 if furia else 0.7) + 0.12 * ((i * 2) % quante)
			s.position = Vector2(x_sinistra + U + scarto + i * largo, y_volta - 3.0)
			get_parent().add_child(s)
	if _t_stato > 3.2:
		_cambia("volta")


func _scende(delta: float) -> void:
	for i in 8:
		var z: Zampa = _zampe[i]
		if _t_stato > 0.3 + i % 4 * 0.08 and z.punta.y < y_suolo - 4.0 and z.t >= 1.0:
			_passo(z, Vector2(clampf(position.x + z.apertura, x_sinistra + 6.0, x_destra - 6.0), y_suolo), 0.3)
	if _t_stato > 0.4:
		position.y = move_toward(position.y, y_suolo - ALTO_PASSO, 8.0 * U * delta)
		_giro = move_toward(_giro, 0.0, delta * 6.0)
	if _t_stato > 1.2 and _giro == 0.0:
		_danno_volta = 0
		_cambia("passeggia")


func _passeggia(delta: float) -> void:
	_verso = signf(_meta_x - position.x) if absf(_meta_x - position.x) > 4.0 else _verso
	position.x = move_toward(position.x, _meta_x, (5.6 if furia else 4.6) * U * delta)
	position.y = lerpf(position.y, y_suolo - ALTO_PASSO + sin(_t * 6.0) * 4.0, delta * 6.0)
	if absf(position.x - _meta_x) < 3.0:
		_fatte += 1
		if _fatte >= 2 or _t_stato > 6.0:  # avanti e indietro, poi torna su
			_cambia("risale")
		else:
			_meta_x = _limita(x_sinistra if _meta_x > (x_sinistra + x_destra) * 0.5 else x_destra)


# --- Zampe ------------------------------------------------------------------------------------------

func _passo(z: Zampa, a: Vector2, durata: float) -> void:
	z.da = z.punta
	z.a = a
	z.t = 0.0
	z.durata = durata


func _muovi_zampe(delta: float) -> void:
	var a_terra := stato == "passeggia"
	var cammina := a_terra or stato in ["volta", "scuote", "risveglio", "dorme"]
	var in_moto := [false, false]
	for z: Zampa in _zampe:
		if z.t < 1.0:
			in_moto[z.gruppo] = true
	for z: Zampa in _zampe:
		if z.t < 1.0:
			var prima := z.punta
			z.t = minf(z.t + delta / z.durata, 1.0)
			var k := z.t * z.t if z.lancia else smoothstep(0.0, 1.0, z.t)
			z.punta = z.da.lerp(z.a, k)
			if absf(z.da.y - z.a.y) < 8.0:  # passo sullo stesso piano: la punta si stacca e torna
				z.punta.y += sin(z.t * PI) * (26.0 if z.a.y < (y_suolo + y_volta) * 0.5 else -30.0)
			_ferisce(prima, z)
			if z.t >= 1.0:
				_posata(z)
		elif cammina:
			# i due gruppi di zampe si alternano, come fa davvero un opilione
			var riposo := clampf(position.x + z.apertura, x_sinistra + 6.0, x_destra - 6.0)
			var lontana := absf(riposo - z.punta.x)
			if lontana > 24.0 and not in_moto[1 - z.gruppo] or lontana > 62.0:
				in_moto[z.gruppo] = true
				var anticipo := clampf(riposo - z.punta.x, -26.0, 26.0) * 0.8
				_passo(z, Vector2(clampf(riposo + anticipo, x_sinistra + 6.0, x_destra - 6.0), z.punta.y), 0.3 if a_terra else 0.17)


func _posata(z: Zampa) -> void:
	if z.punta.y < y_suolo - 4.0:
		if stato == "volta" and not z.scura:
			Suoni.suona("opilione_passo", -20.0, 1.3)
		return
	_polveri.append([z.punta, 0.0, 0.75 if z.lancia else 0.4])
	if z.lancia:
		Suoni.suona("opilione_lancia", -4.0)
		Effetti.scuoti(0.35)
	elif not z.scura:
		Suoni.suona("opilione_passo", -9.0)


## Una punta ferisce solo mentre scende verso terra; piantata è innocua.
func _ferisce(prima: Vector2, z: Zampa) -> void:
	if z.scura or z.punta.y <= prima.y or z.a.y < y_suolo - 4.0:
		return
	var n := _nives.global_position
	var alta := 32.0 if _nives.get("raccolta") or _nives.get("accovacciata") else 56.0
	if absf(z.punta.x - n.x) < 14.0 and z.punta.y > n.y - alta and prima.y < n.y:
		_nives.ferisci(24.0 if z.lancia else 16.0, z.punta)


# --- Danni -------------------------------------------------------------------------------------------

func colpo(zona: String, d: int) -> void:
	if _vinta or stato in ["dorme", "risveglio"]:
		return
	if zona == "cristallo" and _danno_volta < DANNO_PER_VOLTA:
		if stato == "piantato":
			_ferisci(mini(d, DANNO_PER_VOLTA - _danno_volta))
			return
		if stato == "passeggia":
			_scorta += d / 3.0
			if _scorta >= 1.0:
				_ferisci(int(_scorta))
				_scorta -= int(_scorta)
			return
	Suoni.suona("parata", -10.0, 0.9)


func _ferisci(d: int) -> void:
	vita -= d
	_danno_volta += d
	_lampo = 0.08
	Suoni.suona("colpo_boss", -8.0, 1.2)
	if vita <= vita_max / 2:
		furia = true
	if vita <= 0:
		_sconfitta()


func _sconfitta() -> void:
	vita = 0
	_vinta = true
	stato = "sconfitta"
	_segni.clear()
	_aggiorna_zone()
	for s in get_tree().get_nodes_in_group("stalattite"):
		if s.subito:
			s.queue_free()
	Partita.punti(Partita.vale(20000))
	Effetti.scuoti(1.2)
	Suoni.suona("esplosione")
	Suoni.suona("cristallo", 0.0, 0.7)
	# le ultime pose sono intere, dalla tavola dei momenti
	_caduta = Sprite2D.new()
	_caduta.texture = _tex["sconfitta"]
	_caduta.hframes = 6
	_caduta.position = Vector2(0, y_suolo - position.y - _caduta.texture.get_height() * 0.5 + 8.0)
	add_child(_caduta)
	queue_redraw()
	for i in 6:
		_caduta.frame = i
		if i == 3:
			Suoni.suona("sgretola")
			Effetti.scuoti(0.7)
		await get_tree().create_timer(0.24).timeout
		if not is_inside_tree():
			return
	sconfitta.emit()


# --- Disegno --------------------------------------------------------------------------------------------

## Disegna un segmento di zampa fra due punti: la figura si allunga fino a coprire la distanza.
func _segmento(nome: String, da: Vector2, a: Vector2, tinta: Color) -> void:
	var c: Array = _info[nome]["capi"]
	var p := Vector2(c[0][0], c[0][1])
	var asse := Vector2(c[1][0], c[1][1]) - p
	var v := a - da
	var m := Transform2D(v.angle(), da) * Transform2D(0.0, Vector2(v.length() / asse.length(), 1.0), 0.0, Vector2.ZERO) \
		* Transform2D(-asse.angle(), Vector2.ZERO) * Transform2D(0.0, -p)
	draw_set_transform_matrix(m)
	draw_texture(_tex[nome], Vector2.ZERO, tinta)


func _disegna_zampa(z: Zampa) -> void:
	var anca := Vector2(z.anca, 8.0).rotated(_giro)
	var punta := z.punta - position
	if z.lancia:  # le lance si conficcano: la punta entra nel terreno, che la copre
		punta.y += AFFONDO * clampf((z.punta.y - y_suolo + 30.0) / 30.0, 0.0, 1.0)
	var lato := signf(z.apertura)
	var su := -1.0 if punta.y > anca.y else 1.0  # il ginocchio sta dalla parte opposta alla punta
	var ginocchio := anca + Vector2(lato * 0.62, su * 0.78) * LUNGHE[0]
	var l1: float = LUNGHE[1]
	var l2: float = LUNGHE[2]
	var d := punta - ginocchio
	var lungo := d.length()
	if lungo > l1 + l2 - 2.0:  # più lontano di quanto arrivi: i due pezzi si allungano insieme
		var f := (lungo + 2.0) / (l1 + l2)
		l1 *= f
		l2 *= f
	elif lungo < absf(l2 - l1) + 2.0:
		l2 = l1 + lungo * 0.6
	var cosa := clampf((l1 * l1 + lungo * lungo - l2 * l2) / (2.0 * l1 * maxf(lungo, 1.0)), -1.0, 1.0)
	var a1 := d.angle() + acos(cosa) * lato * su
	var caviglia := ginocchio + Vector2.from_angle(a1) * l1
	var s := "_scura" if z.scura else ""
	var tinta := Color(0.8, 0.76, 0.86) if z.scura else Color.WHITE
	_segmento("lancia" + s, caviglia, punta, tinta)
	_segmento("tibia" + s, ginocchio, caviglia, tinta)
	_segmento("coscia" + s, anca, ginocchio, tinta)


func _draw() -> void:
	if _caduta:
		return
	# segni a terra delle lance: l'ombra si stringe e la polvere sale
	for x in _segni:
		var k := clampf(_t_stato / 0.8, 0.0, 1.0)
		var p := Vector2(x, y_suolo) - position
		draw_set_transform(p + Vector2(0, -7), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 20.0 - 8.0 * k, Color(0.75, 0.15, 0.35, 0.35 + 0.45 * k))
		draw_set_transform(Vector2.ZERO)
		for i in 4:
			var su := fposmod(_t * 60.0 + i * 11.0, 34.0)
			draw_rect(Rect2(p + Vector2(sin(i * 2.4 + _t * 3.0) * 9.0, -su).round(), Vector2(2, 2)), Color(0.88, 0.78, 0.74, 1.0 - su / 34.0))
	for z: Zampa in _zampe:
		if z.scura:
			_disegna_zampa(z)
	var specchio := Vector2(-1.0 if _verso > 0.0 else 1.0, 1.0)
	var giro := _giro
	draw_set_transform(Vector2.ZERO, giro, specchio if cos(giro) >= 0.0 else Vector2(-specchio.x, 1.0))
	var aperto := stato in ["mira", "piantato", "scuote"]
	var nome := "corpo_aperto" if aperto else "corpo"
	var t: Texture2D = _tex[nome]
	var luce := Color(1.7, 1.6, 1.8) if _lampo > 0.0 else Color.WHITE
	# la testa resta a sinistra della figura: il guscio è centrato sull'origine
	draw_texture(t, Vector2(-t.get_width() + 50.0, -44.0), luce)
	_disegna_cristallo()
	draw_set_transform(Vector2.ZERO)
	for z: Zampa in _zampe:
		if not z.scura:
			_disegna_zampa(z)
	draw_set_transform(Vector2.ZERO)
	for q in _polveri:
		var w: float = _info["polvere"]["w"]
		var h: float = _info["polvere"]["h"]
		var f := mini(int(q[1] / 0.4 * 3.0), 2)
		draw_texture_rect_region(_tex["polvere"], Rect2(q[0] - position + Vector2(-w * 0.5, -h + 6.0) * q[2], Vector2(w, h) * q[2]), Rect2(f * w, 0, w, h))


func _disegna_cristallo() -> void:
	var nome := "gemma"
	if _lampo > 0.0:
		nome = "gemma_colpita"
	elif scoperto():
		nome = "gemma_accesa"
	var t: Texture2D = _tex[nome]
	var centro := Vector2(4.0, 24.0)
	if scoperto():
		var k := 0.5 + 0.5 * sin(_t * 8.0)
		draw_circle(centro, 20.0 + 4.0 * k, Color(0.8, 0.55, 1.0, 0.25))
		draw_arc(centro, 24.0 - 5.0 * k, 0, TAU, 24, Color(1.0, 0.9, 1.0, 0.75), 1.5)
	draw_texture(t, centro - t.get_size() * 0.5, Color.WHITE if scoperto() or _lampo > 0.0 else Color(0.7, 0.65, 0.8))
