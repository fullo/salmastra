extends Node2D
## La Salamandra di Brina: boss intermedio della Cresta Bianca (bioma B, livello 3), a una fase.
## Una salamandra enorme incrostata di sale gelato, guardiana dell'ultima sella prima della grotta.
## Animata con le pose intere della tavola di Francesco (assets/b_3_cresta/salamandra, ritagliate da
## tools/ritaglia_b3.py): cammina, carica (la gola si accende), soffio, coda, sconfitta; sulla
## parete la stessa camminata ruotata di un quarto di giro. Il getto di gelo, le schegge e i
## blocchi vengono dalla tavola dei pezzi.
## Il punto debole è il sacco di cristallo sotto la gola: si accende (con l'anello di segnale) solo
## quando prende fiato e mentre sputa schegge dalla parete. Altrove il sale para i colpi.
## Mosse, a giro, tra un passo e l'altro verso Nives:
##   fiato   alza la testa, gonfia il sacco (1,3 s) e soffia gelo radente davanti a sé (6 unità):
##           si colpisce il sacco da lontano e ci si tiene fuori dal soffio
##   coda    si gira e batte la clava: un'onda d'urto corre sul suolo nei due versi (si salta) e
##           tre blocchi di sale cadono dalle creste sui punti segnati a terra
##   parete  corre alla cresta più vicina, ci si arrampica e sputa schegge di ghiaccio mirate;
##           poi si lascia cadere con un tonfo (onda d'urto)
## Sotto metà vita è più veloce, sputa più schegge e i blocchi diventano cinque.

signal sconfitta

const U := 29.0
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
const VITA := 380  # era 140, quando metà dei colpi giusti si fermava sul muso: lo scontro dura quanto prima
const MOSSE := ["fiato", "coda", "parete", "fiato", "parete", "coda"]
const PERCORSO := "res://assets/b_3_cresta/salamandra/"
const FIATO_LUNGO := 6.0  # unità, dalla bocca
const FIATO_ALTO := 2.0  # unità sopra il suolo
const LUNGA := 105.0  # pixel dal centro al muso (e alla coda): a terra non si avvicina di più alla parete
const PRESA := 4.0 * U  # quota del centro quando è aggrappata alla parete
## Sagome che fermano i colpi, sul fotogramma rivolto a sinistra. Seguono il disegno, spine comprese. Il danno da
## contatto invece ha i suoi riquadri, un po' più stretti del corpo.
const SAGOMA_TESTA := [Vector2(8, 128), Vector2(28, 102), Vector2(62, 94), Vector2(80, 86), Vector2(80, 160), Vector2(26, 160), Vector2(16, 142)]
const SAGOMA_SPALLE := [Vector2(80, 86), Vector2(100, 68), Vector2(114, 66), Vector2(132, 84), Vector2(132, 158), Vector2(112, 172), Vector2(82, 172), Vector2(80, 142)]
const SAGOMA_TRONCO := [Vector2(132, 84), Vector2(160, 102), Vector2(186, 114), Vector2(198, 110), Vector2(204, 92), Vector2(216, 98), Vector2(218, 120), Vector2(206, 138), Vector2(184, 146), Vector2(182, 172), Vector2(150, 172), Vector2(132, 158)]
const SAGOMA_CLAVA := [Vector2(170, 24), Vector2(204, 24), Vector2(216, 66), Vector2(216, 98), Vector2(204, 92), Vector2(198, 88), Vector2(170, 80)]
## animazione -> [fotogrammi al secondo, in ciclo]
const ANIMAZIONI := {"cammina": [9.0, true], "carica": [2.4, false], "soffio": [10.0, true], "coda": [6.5, false], "sconfitta": [2.2, false]}

var nome_boss := "La Salamandra di Brina"
var livello: Node
var x_sinistra := 0.0  # bordi dell'arena (pixel), ai piedi delle due creste
var x_destra := 0.0
var suolo := 0.0  # quota della sella (pixel)
var vita := VITA
var vita_max := VITA
var stato := ""
var sacco_acceso := false
var furia := false

var _t := 0.0
var _tempo_stato := 0.0
var _mossa := 0
var _dir := -1.0  # verso cui guarda (le immagini guardano a sinistra)
var _da := Vector2.ZERO
var _a := Vector2.ZERO
var _sputi := 0
var _passo := 0.0  # fase della camminata
var _nives: Node2D
var _pezzi: Node2D
var _sprite: AnimatedSprite2D
var _fiato: Sprite2D
var _bocca := Vector2(-101, -45)  # nel disegno rivolto a sinistra, piedi in (0, 0)
var _testa: Area2D
var _spalle: Area2D
var _clava: Area2D
var _area_sacco: Area2D
var _segni: Array = []  # [x, tempo] dei blocchi in arrivo
var _onde: Array = []  # [x, verso] delle onde d'urto
var _vinta := false
var _parete := 0.0  # 0 a terra, 1 aggrappata alla parete


func _ready() -> void:
	add_to_group("boss")
	vita_max = Partita.vita_mostro(vita_max)
	vita = vita_max
	_nives = get_tree().get_first_node_in_group("giocatrice")
	_pezzi = Node2D.new()
	add_child(_pezzi)
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PERCORSO + "salamandra.json"))
	var fw: float = info["frame_w"]
	var fh: float = info["frame_h"]
	# origine ai piedi, a metà del corpo (fra il muso e la punta della coda)
	var centro := Vector2(fw * 0.5, float(info["piedi"]))
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for a in ANIMAZIONI:
		var tex: Texture2D = load(PERCORSO + a + ".png")
		sf.add_animation(a)
		sf.set_animation_speed(a, ANIMAZIONI[a][0])
		sf.set_animation_loop(a, ANIMAZIONI[a][1])
		for i in int(tex.get_width() / fw):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * fw, 0, fw, fh)
			sf.add_frame(a, at)
	_sprite = AnimatedSprite2D.new()
	_sprite.speed_scale = Partita.ritmo
	_sprite.sprite_frames = sf
	_sprite.centered = false
	_sprite.offset = -centro
	_pezzi.add_child(_sprite)
	_sprite.play("cammina")
	_bocca = Vector2(info["bocca"][0], info["bocca"][1]) - centro
	var gola := Vector2(info["gola"][0], info["gola"][1]) - centro
	_fiato = Sprite2D.new()
	_fiato.texture = load(PERCORSO + "fiato_0.png")
	_fiato.centered = false
	_fiato.offset = Vector2(-200, -35)
	_fiato.scale = Vector2(FIATO_LUNGO * U / 200.0, 1.0)
	_fiato.visible = false
	_fiato.position = _bocca + Vector2(8, 4)
	_pezzi.add_child(_fiato)
	_contatto(Vector2(140, 56), Vector2(-14, -36))
	_contatto(Vector2(46, 60), Vector2(80, -60))
	_testa = _sagoma(SAGOMA_TESTA, centro)
	_spalle = _sagoma(SAGOMA_SPALLE, centro)
	_sagoma(SAGOMA_TRONCO, centro)
	_clava = _sagoma(SAGOMA_CLAVA, centro)
	# il sacco è grande quanto la gola accesa nel disegno
	_area_sacco = _bersaglio(gola, "sacco")
	var r := RectangleShape2D.new()
	r.size = Vector2(56, 56)
	var f := CollisionShape2D.new()
	f.shape = r
	_area_sacco.add_child(f)
	_cambia("entrata")
	_dir = -1.0
	global_position = Vector2(x_destra + 2.0 * U, suolo - 9.0 * U)
	_da = global_position
	_a = Vector2(x_destra - 7.0 * U, suolo)
	Suoni.suona("ruggito", -2.0, 0.8)


func _pezzo(file: String, pos: Vector2, tinta := Color.WHITE, centrato := true, padre: Node = null) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(PERCORSO + file)
	s.centered = centrato
	s.position = pos
	s.modulate = tinta
	(padre if padre else _pezzi).add_child(s)
	return s


## Riquadro che fa male a Nives se lo tocca; i colpi non lo vedono.
func _contatto(misura: Vector2, pos: Vector2) -> void:
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = 2
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = misura
	f.shape = r
	a.add_child(f)
	a.position = pos
	a.body_entered.connect(_su_contatto)
	_pezzi.add_child(a)


func _bersaglio(pos: Vector2, parte: String) -> Area2D:
	var a := Area2D.new()
	a.set_script(Bersaglio)
	a.boss = self
	a.collision_layer = 4
	a.collision_mask = 0
	a.position = pos
	a.set_meta("parte", parte)
	_pezzi.add_child(a)
	return a


## Bersaglio a forma di sagoma (punti nel fotogramma); la sua posizione è il centro della sagoma.
func _sagoma(punti: Array, centro: Vector2) -> Area2D:
	var mezzo := Vector2.ZERO
	for p in punti:
		mezzo += p / punti.size()
	var a := _bersaglio(mezzo - centro, "corpo")
	var c := CollisionPolygon2D.new()
	c.polygon = PackedVector2Array(punti.map(func(p): return p - mezzo))
	a.add_child(c)
	return a


## Col sacco acceso la testa non gli fa da scudo, e sulla parete, dove dà la schiena all'arena, nemmeno le spalle:
## un colpo mirato alla gola accesa ci arriva. La clava ferma i colpi solo quando è alzata.
func _aggiorna_sagome() -> void:
	_testa.collision_layer = 0 if sacco_acceso else 4
	_spalle.collision_layer = 0 if sacco_acceso and _parete > 0.0 else 4
	_clava.collision_layer = 4 if _sprite.animation in [&"coda", &"soffio"] else 0


func _cambia(s: String) -> void:
	stato = s
	_tempo_stato = 0.0


# --- Andamento ----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_t += delta
	_tempo_stato += delta
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
	match stato:
		"entrata": _entrata()
		"cammina": _cammina(delta)
		"fiato": _fiato_stato()
		"coda": _coda_stato()
		"parete": _parete_stato(delta)
		"sconfitta": _sconfitta()
	_aggiorna_segni(delta)
	_aggiorna_onde(delta)
	_anima_pezzi(delta)
	_aggiorna_sagome()
	queue_redraw()


func _entrata() -> void:
	# scavalca la cresta di destra e scende sulla sella
	var k := clampf(_tempo_stato / 1.6, 0.0, 1.0)
	global_position = _da.lerp(_a, k) + Vector2(0, -sin(k * PI) * 2.0 * U)
	_passo += 0.25
	if k >= 1.0:
		Suoni.suona("colpo_a_terra", -2.0, 0.7)
		Effetti.scuoti(0.6)
		_onda(global_position.x)
		_vai_a_camminare(1.2)


func _vai_a_camminare(durata := -1.0) -> void:
	_cambia("cammina")
	_a.x = durata if durata > 0.0 else (1.4 if furia else 2.0)


func _cammina(delta: float) -> void:
	var dx := _nives.global_position.x - global_position.x
	if absf(dx) > 2.0 * U:
		_dir = signf(dx)
	var v := (3.4 if furia else 2.4) * U
	global_position.x = clampf(global_position.x + _dir * v * delta, x_sinistra + LUNGA, x_destra - LUNGA)
	_passo += delta * 6.0
	if _tempo_stato >= _a.x:
		var m: String = MOSSE[_mossa % MOSSE.size()]
		_mossa += 1
		match m:
			"fiato": _inizia_fiato()
			"coda": _inizia_coda()
			"parete": _inizia_parete()


# fiato: 1,3 s di carica col sacco acceso, 1,2 s di soffio, poi riposo
func _inizia_fiato() -> void:
	_dir = signf(_nives.global_position.x - global_position.x) if _nives.global_position.x != global_position.x else _dir
	_cambia("fiato")
	_accendi(true)
	Suoni.suona("carica", -2.0, 0.6)


func _fiato_stato() -> void:
	var carica := 1.1 if furia else 1.3
	if _tempo_stato < carica:
		_anima("carica", 3.0 / carica)
		return
	if _tempo_stato < carica + 1.2:
		if not _fiato.visible:
			_fiato.visible = true
			Suoni.suona("soffione", 0.0, 0.6)
		_anima("soffio")
		_fiato.texture = load(PERCORSO + "fiato_%d.png" % (int(_t * 12.0) % 3))
		if _nel_fiato(_nives.global_position) and not _nives.raccolta:
			_nives.ferisci(18.0, bocca())
		elif _nel_fiato(_nives.global_position) and _nives.raccolta:
			_nives.ferisci(9.0, bocca())  # raccolta a sfera il gelo fa meno male, ma fa male
		return
	_fiato.visible = false
	_accendi(false)
	_anima("carica", 0.0)
	_sprite.frame = 0
	if _tempo_stato > carica + 1.8:
		_vai_a_camminare()


func bocca() -> Vector2:
	return global_position + Vector2(-_dir * _bocca.x, _bocca.y)


func _nel_fiato(p: Vector2) -> bool:
	if not _fiato.visible:
		return false
	var b := bocca()
	var lungo := (p.x - b.x) * _dir
	return lungo > -0.5 * U and lungo < FIATO_LUNGO * U and p.y > suolo - FIATO_ALTO * U - 4.0 and p.y <= suolo + 4.0


# coda: si gira, batte la clava, onde e blocchi
func _inizia_coda() -> void:
	_cambia("coda")
	Suoni.suona("ruggito", -6.0, 1.1)


func _coda_stato() -> void:
	if _tempo_stato < 0.6:
		_anima("coda")
		return
	if _tempo_stato - Partita.passo(get_physics_process_delta_time()) < 0.6:
		Suoni.suona("colpo_a_terra", 0.0, 0.6)
		Effetti.scuoti(0.7)
		var clava := global_position.x - _dir * 6.0 * U
		_onda(clava)
		var quanti := 5 if furia else 3
		# blocchi: uno su Nives e gli altri sparsi, almeno 3 unità l'uno dall'altro
		var xs := [_nives.global_position.x]
		var prova := 0
		while xs.size() < quanti and prova < 40:
			prova += 1
			var x := randf_range(x_sinistra + 1.5 * U, x_destra - 1.5 * U)
			var ok := true
			for q in xs:
				if absf(q - x) < 3.0 * U:
					ok = false
			if ok:
				xs.append(x)
		for x in xs:
			_segni.append([x, 1.3])
	if _tempo_stato > 1.6:
		_vai_a_camminare()


func _onda(x: float) -> void:
	_onde.append([x, -1.0])
	_onde.append([x, 1.0])


func _aggiorna_onde(delta: float) -> void:
	for o in _onde:
		o[0] += o[1] * 9.0 * U * delta
		var d := absf(_nives.global_position.x - o[0])
		if d < 0.6 * U and _nives.global_position.y > suolo - 0.9 * U and _nives.is_on_floor():
			_nives.ferisci(14.0, Vector2(o[0], suolo))
	_onde = _onde.filter(func(o): return o[0] > x_sinistra and o[0] < x_destra)


func _aggiorna_segni(delta: float) -> void:
	for s in _segni:
		s[1] -= delta
		if s[1] <= 0.0:
			_blocco(s[0])
	_segni = _segni.filter(func(s): return s[1] > 0.0)


func _blocco(x: float) -> void:
	var b := Sprite2D.new()
	b.texture = load(PERCORSO + "blocco.png")
	b.add_to_group("boss_pezzo")
	get_parent().add_child(b)
	b.global_position = Vector2(x, suolo - 12.0)
	Suoni.suona("schianto", -6.0, 1.2)
	Effetti.polvere(get_parent(), Vector2(x, suolo))
	if absf(_nives.global_position.x - x) < 0.9 * U and _nives.global_position.y > suolo - 2.2 * U:
		_nives.ferisci(20.0, Vector2(x, suolo - U))
	var tw := b.create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(b, "modulate:a", 0.0, 0.5)
	tw.tween_callback(b.queue_free)


# parete: corre alla cresta più vicina, ci sale, sputa, poi si lascia cadere
func _inizia_parete() -> void:
	_cambia("parete")
	var a_destra := global_position.x > (x_sinistra + x_destra) * 0.5
	_dir = 1.0 if a_destra else -1.0  # corre verso la parete
	_a = Vector2(x_destra if a_destra else x_sinistra, suolo)
	_sputi = 0


func _parete_stato(delta: float) -> void:
	# corre finché tocca la parete col muso
	var arrivo := _a.x - _dir * LUNGA
	if _parete <= 0.0 and absf(global_position.x - arrivo) > 1.0:
		global_position.x = move_toward(global_position.x, arrivo, 5.0 * U * delta)
		_passo += delta * 10.0
		_tempo_stato = 0.0
		return
	# arrampicata: il corpo si raddrizza, la testa in alto, le zampe sulla parete
	if _tempo_stato < 0.7:
		_parete = clampf(_tempo_stato / 0.5, 0.0, 1.0)
		_aggrappa()
		_passo += delta * 10.0
		return
	var colpi := 5 if furia else 3
	var intervallo := 0.45 if furia else 0.6
	if _sputi < colpi:
		_accendi(true)
		if _tempo_stato > 1.0 + _sputi * intervallo:
			_sputa()
			_sputi += 1
		return
	if _tempo_stato < 1.0 + colpi * intervallo + 0.5:
		return
	# si lascia cadere
	_accendi(false)
	_parete = maxf(_parete - delta * 4.0, 0.0)
	_aggrappa()
	if _parete <= 0.0:
		Suoni.suona("colpo_a_terra", 0.0, 0.7)
		Effetti.scuoti(0.6)
		_onda(global_position.x)
		_dir = -_dir
		_vai_a_camminare()


## Posizione fra il suolo (_parete 0) e la parete (1): il muso e le zampe scorrono sul muro senza entrarci.
func _aggrappa() -> void:
	var giro := _parete * PI * 0.5
	global_position = Vector2(_a.x - _dir * LUNGA * cos(giro), suolo - PRESA * sin(giro))


func _sputa() -> void:
	var da := sacco_globale() + Vector2(-_dir * 0.6 * U, -1.0 * U)
	var p := ProiettileNemico.new()
	var verso := (_nives.global_position + Vector2(0, -0.8 * U) - da).normalized()
	p.velocita = verso * 9.0 * U
	p.danno = 12.0
	p.add_to_group("boss_pezzo")
	get_parent().add_child(p)
	p.global_position = da
	Suoni.suona("sparo_nemico", -4.0, 1.3)


func _accendi(acceso: bool) -> void:
	if sacco_acceso == acceso:
		return
	sacco_acceso = acceso


func sacco_globale() -> Vector2:
	return _area_sacco.global_position


# --- Danni -----------------------------------------------------------------------

func ferisci(danno: int, parte: String) -> void:
	if stato == "sconfitta" or stato == "entrata":
		return
	if parte != "sacco" or not sacco_acceso:
		Suoni.suona("parata", -8.0, 0.8)
		return
	vita = maxi(vita - danno, 0)
	Suoni.suona("colpo_boss", -4.0)
	_pezzi.modulate = Color(1.7, 1.15, 0.75)
	create_tween().tween_property(_pezzi, "modulate", Color.WHITE, 0.14)
	if not furia and vita <= vita_max / 2:
		furia = true
		Suoni.suona("ruggito", 0.0, 0.9)
		Effetti.scuoti(0.4)
		if livello and livello.hud:
			livello.hud.avviso("La Salamandra si infuria!", 2.0)
	if vita <= 0:
		_sconfitta_inizia()


func _su_contatto(b: Node) -> void:
	if stato == "sconfitta" or stato == "entrata" or not b.is_in_group("giocatrice"):
		return
	if b.raccolta:
		return  # raccolta a sfera non si fa male, ma il sale non si incrina
	b.ferisci(20.0, global_position)


func _sconfitta_inizia() -> void:
	_cambia("sconfitta")
	_accendi(false)
	_fiato.visible = false
	_vinta = true
	_segni.clear()
	_onde.clear()
	_da = global_position
	for n in get_tree().get_nodes_in_group("boss_pezzo"):
		n.queue_free()
	Partita.punti(Partita.vale(20000))
	Effetti.testo(get_parent(), global_position + Vector2(0, -60), "20000")
	Suoni.suona("ruggito", 0.0, 0.6)
	Effetti.scuoti(0.8)


func _sconfitta() -> void:
	if _parete > 0.0:
		_parete = maxf(_parete - Partita.passo(get_physics_process_delta_time()) * 3.0, 0.0)
		_aggrappa()
	else:
		global_position.y = lerpf(global_position.y, suolo, 0.2)
	_anima("sconfitta")
	if _tempo_stato > 0.8 and _tempo_stato < 3.0:
		_pezzi.position = Vector2(randf_range(-2, 2), randf_range(-1, 1))
		if int(_tempo_stato * 12.0) != int((_tempo_stato - Partita.passo(get_physics_process_delta_time())) * 12.0):
			Effetti.polvere(get_parent(), global_position + Vector2(randf_range(-90, 90), randf_range(-40, 0)))
		_pezzi.modulate.a = 1.0 - (_tempo_stato - 0.8) / 2.2
		if _tempo_stato - Partita.passo(get_physics_process_delta_time()) <= 0.8:
			Suoni.suona("sgretola")
	if _tempo_stato > 3.0 and visible:
		visible = false
		sconfitta.emit()


# --- Animazione ----------------------------------------------------------------------

func _anima(nome: String, velocita := 1.0) -> void:
	if _sprite.animation != nome:
		_sprite.play(nome)
	_sprite.speed_scale = Partita.ritmo * (velocita / ANIMAZIONI[nome][0] if nome == "carica" and velocita > 0.0 else 1.0)
	if velocita == 0.0:
		_sprite.pause()


func _anima_pezzi(_delta: float) -> void:
	_pezzi.scale.x = -_dir
	# sulla parete il corpo ruota di un quarto di giro, la testa in alto
	_pezzi.rotation = _parete * PI * 0.5 * (1.0 if _dir < 0.0 else -1.0)
	match stato:
		"entrata", "cammina":
			_anima("cammina")
		"parete":
			# corre e si arrampica; ferma, aggrappata e con la gola accesa, mentre sputa
			if sacco_acceso:
				_anima("carica", 0.0)
				_sprite.frame = 2
			else:
				_anima("cammina")
				if _parete >= 1.0:
					_sprite.pause()


func _draw() -> void:
	# anello di segnale attorno al sacco acceso
	if sacco_acceso and stato != "sconfitta":
		var c := to_local(sacco_globale())
		var r := 32.0 + 4.0 * sin(_t * 8.0)
		draw_arc(c, r, 0.0, TAU, 32, Color(1.0, 0.85, 0.4, 0.75), 2.0)
		draw_arc(c, r + 5.0, 0.0, TAU, 32, Color(1.0, 0.6, 0.2, 0.35), 1.0)
	# segni a terra dei blocchi in arrivo: freccia e lama di luce, come per i mortai del Paguro
	for sg in _segni:
		var x: float = sg[0] - global_position.x
		var y := suolo - global_position.y
		var k := 1.0 - clampf(float(sg[1]) / 1.3, 0.0, 1.0)
		var a: float = Partita.segno(k)
		draw_rect(Rect2(x - 12.0, y - 90.0, 24.0, 90.0), Color(1.0, 0.9, 0.7, (0.12 + 0.18 * k) * a))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 8, y - 46), Vector2(x + 8, y - 46), Vector2(x, y - 34)]), Color(1.0, 0.7, 0.3, (0.6 + 0.4 * k) * a))
		draw_line(Vector2(x - 14, y - 1), Vector2(x + 14, y - 1), Color(1.0, 0.8, 0.5, 0.9 * a), 2.0)
	# onde d'urto sul suolo
	for o in _onde:
		var x: float = o[0] - global_position.x
		var y := suolo - global_position.y
		draw_colored_polygon(PackedVector2Array([Vector2(x - 10, y), Vector2(x, y - 18), Vector2(x + 10, y)]), Color(0.9, 0.95, 1.0, 0.85))


## Area colpibile della salamandra: inoltra i colpi con il nome della parte.
class Bersaglio extends Area2D:
	var boss: Node
	var attivo := true

	func _ready() -> void:
		add_to_group("bersaglio")

	func colpisci(danno: int) -> void:
		boss.ferisci(danno, get_meta("parte", "corpo"))

	func urto(danno: int) -> void:
		boss.ferisci(danno, get_meta("parte", "corpo"))
