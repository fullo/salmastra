extends Node2D
## Il Cervo Volante di Quarzo: boss intermedio del Geode (bioma C, livello 3), a una fase.
## Pose intere dalla tavola dei momenti (assets/c_3_geode/cervo, da tools/ritaglia_c3.py), ali e schegge
## dalla tavola dei pezzi. Una regola sola: quando le elitre sono aperte il geode sul dorso è scoperto
## (con l'anello di segnale) e prende danno; altrove la corazza para i colpi.
## Mosse, a giro, tra un passo e l'altro verso Nives:
##   carica   abbassa la testa e raspa (preavviso, scia di luce a terra), poi attraversa l'arena; si salta
##            col doppio salto o si sta su una piattaforma. Contro la parete le mandibole restano
##            incastrate: elitre aperte per tre secondi, è il momento di colpire da dietro. Lo schianto
##            (come il tonfo del volo) fa risuonare le piattaforme e stacca cristalli dalla volta sui punti segnati.
##   schegge  apre le elitre e lancia un ventaglio di cristalli ad arco
##   volo     si alza in volo, segue Nives (ombra a terra), si lascia cadere: onda d'urto nei due versi
## Sotto metà vita è più veloce e lancia più schegge.

signal sconfitta

const U := 29.0
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
const VITA := 150
const MOSSE := ["carica", "schegge", "carica", "volo"]
const PERCORSO := "res://assets/c_3_geode/cervo/"
const QUOTA_VOLO := 5.6 * U
## animazione -> [fotogrammi al secondo, in ciclo]
const ANIMAZIONI := {"cammina": [8.0, true], "carica": [13.0, true], "incastrato": [4.0, false], "aperto": [6.0, true], "sconfitta": [2.4, false]}

var nome_boss := "Il Cervo Volante di Quarzo"
var livello: Node
var x_sinistra := 0.0  # facce interne delle due pareti (pixel)
var x_destra := 0.0
var suolo := 0.0
var vita := VITA
var vita_max := VITA
var stato := ""
var durezza := 0.85  # quota di danno dei suoi colpi (vedi giocatrice.gd): deve costare una vita al giocatore medio
var geode_scoperto := false
var furia := false

var _t := 0.0
var _tempo := 0.0
var _mossa := 0
var _dir := -1.0
var _da := Vector2.ZERO
var _a := Vector2.ZERO
var _lanci := 0
var _pausa := 2.0
## Nell'inferno, una volta su tre che stringe Nives contro la parete, il volo torna in mezzo alla sala e le lascia
## la via d'uscita: ogni ferita è mortale e l'angolo non perdonava (Francesco: «poco più semplice, ma complesso»).
var _al_centro := false
var _strette := 0
var _muso := 94.0  # dal centro alla punta delle mandibole
var _nives: Node2D
var _pezzi: Node2D
var _sprite: AnimatedSprite2D
var _ali: Array[Sprite2D] = []
var _area_corpo: Area2D
var _area_dorso: Area2D
var _area_geode: Area2D
var _segni: Array = []  # [x, tempo] dei cristalli in arrivo
var _onde: Array = []  # [x, verso]
var _bersagli: Array = []  # [x, tempo] dei punti in cui cadono le schegge ad arco


func _ready() -> void:
	add_to_group("boss")
	vita_max = Partita.vita_mostro(vita_max)
	vita = vita_max
	_nives = get_tree().get_first_node_in_group("giocatrice")
	_pezzi = Node2D.new()
	_pezzi.show_behind_parent = true  # l'anello del geode e i segni a terra stanno davanti
	add_child(_pezzi)
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PERCORSO + "cervo.json"))
	var fw: float = info["frame_w"]
	var fh: float = info["frame_h"]
	var piedi := Vector2(fw * 0.5, float(info["piedi"]))
	_muso = piedi.x - float(info["mandibole"])
	# ali di membrana: due per lato di profondità, dietro al corpo, visibili solo in volo
	for i in 2:
		var ala := Sprite2D.new()
		ala.texture = load(PERCORSO + "ala_aperta.png")
		ala.centered = false
		ala.offset = Vector2(-8, -float(ala.texture.get_height()) + 34.0)
		ala.position = Vector2(12 + i * 10, -84)
		ala.modulate = Color(1, 1, 1, 0.8) if i == 1 else Color(0.7, 0.65, 0.8, 0.7)
		ala.visible = false
		_pezzi.add_child(ala)
		_ali.append(ala)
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
	_sprite.offset = -piedi
	_pezzi.add_child(_sprite)
	_sprite.play("cammina")
	_area_corpo = _area(Rect2(-70, -60, 82, 52), "corpo")
	_area_dorso = _area(Rect2(12, -62, 74, 50), "corpo")
	Sagoma.segui(_area_dorso, _sprite, func(): return geode_scoperto)
	# il geode, un po' più generoso del disegno: anche un tiro orizzontale da dietro lo prende
	_area_geode = _area(Rect2(16, -104, 78, 72), "geode")
	_area_geode.collision_mask = 0
	_area_geode.collision_layer = 0
	for a in [_area_corpo, _area_dorso]:
		a.body_entered.connect(_su_contatto)
	_cambia("entrata")
	global_position = Vector2(x_destra - 8.0 * U, suolo - 13.0 * U)
	_da = global_position
	_a = Vector2(x_destra - 8.0 * U, suolo)
	_apri(true)
	Suoni.suona("falene", 0.0, 0.6)


func _area(r: Rect2, parte: String) -> Area2D:
	var a := Area2D.new()
	a.set_script(Bersaglio)
	a.boss = self
	a.collision_layer = 4
	a.collision_mask = 2
	var f := CollisionShape2D.new()
	var q := RectangleShape2D.new()
	q.size = r.size
	f.shape = q
	a.add_child(f)
	a.position = r.get_center()
	a.set_meta("parte", parte)
	_pezzi.add_child(a)
	return a


func _cambia(s: String) -> void:
	stato = s
	_tempo = 0.0


## Elitre aperte: il geode prende il posto della corazza del dorso come bersaglio dei colpi.
func _apri(si: bool) -> void:
	geode_scoperto = si
	_area_geode.collision_layer = 4 if si else 0
	_area_dorso.collision_layer = 0 if si else 4


# --- Andamento ----------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_t += delta
	_tempo += delta
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
	match stato:
		"entrata": _entrata()
		"cammina": _cammina(delta)
		"mira": _mira()
		"carica": _carica(delta)
		"incastrato": _incastrato()
		"schegge": _schegge()
		"volo": _volo(delta)
		"tuffo": _tuffo(delta)
		"posato": _posato()
		"sconfitta": _sconfitta()
	_aggiorna_segni(delta)
	_aggiorna_onde(delta)
	_pezzi.scale.x = -_dir
	var vola := stato in ["entrata", "volo", "tuffo"]
	for i in 2:
		_ali[i].visible = vola
		_ali[i].rotation = -0.35 + 0.5 * sin(_t * 46.0 + i * 0.7)
	if stato in ["carica", "mira", "cammina", "incastrato", "posato"]:
		for a in [_area_corpo, _area_dorso]:
			for b in a.get_overlapping_bodies():
				_su_contatto(b)
	queue_redraw()


func _entrata() -> void:
	# scende in volo nella luce che viene dall'alto
	var k := clampf(_tempo / 1.8, 0.0, 1.0)
	global_position = _da.lerp(_a, 1.0 - (1.0 - k) * (1.0 - k))
	_anima("aperto")
	if k >= 1.0:
		Suoni.suona("ruggito", -2.0, 1.2)
		_tonfo(false)
		_riprendi(1.2)


func _riprendi(pausa := -1.0) -> void:
	_apri(false)
	_cambia("cammina")
	_pausa = pausa if pausa > 0.0 else (1.0 if furia else 1.5)


func _lato_nives() -> float:
	var dx := _nives.global_position.x - global_position.x
	return signf(dx) if absf(dx) > 0.6 * U else _dir


func _cammina(delta: float) -> void:
	_anima("cammina", 0.0 if absf(_nives.global_position.x - global_position.x) <= 5.5 * U else 1.0)
	if absf(_nives.global_position.x - global_position.x) > 2.5 * U:
		_dir = _lato_nives()
	# non stringe Nives contro la parete: arrivato vicino si ferma e la fronteggia
	var v := (3.0 if furia else 2.2) * U if absf(_nives.global_position.x - global_position.x) > 5.5 * U else 0.0
	global_position.x = clampf(global_position.x + _dir * v * delta, x_sinistra + 4.0 * U, x_destra - 4.0 * U)
	if _tempo < _pausa:
		return
	var m: String = MOSSE[_mossa % MOSSE.size()]
	_mossa += 1
	_dir = _lato_nives()
	if m == "carica" and _spazio_davanti() < 5.0 * U:
		m = "volo"  # troppo vicino alla parete per prendere la rincorsa
		_strette += 1
		_al_centro = Partita.modalita == "inferno" and _strette % 3 == 0
	match m:
		"carica":
			_cambia("mira")
			Suoni.suona("ruggito", -4.0, 1.1)
		"schegge":
			_cambia("schegge")
			_lanci = 0
			_apri(true)
			Suoni.suona("carica", -2.0, 0.8)
		"volo":
			_cambia("volo")
			_apri(true)
			Suoni.suona("falene", 2.0, 0.6)


func _spazio_davanti() -> float:
	return (x_destra - global_position.x if _dir > 0.0 else global_position.x - x_sinistra) - _muso


func _mira() -> void:
	_anima("carica", 0.0)
	_sprite.frame = 0
	_pezzi.position.x = sin(_tempo * 50.0) * 1.5
	if int(_tempo * 9.0) != int((_tempo - Partita.passo(get_physics_process_delta_time())) * 9.0):
		Effetti.polvere(get_parent(), global_position + Vector2(-_dir * 70.0, 0))
	if _tempo > (0.75 if furia else 0.95):
		_pezzi.position.x = 0.0
		_cambia("carica")
		Suoni.suona("galleria", -2.0, 1.3)


func _carica(delta: float) -> void:
	_anima("carica")
	global_position.x += _dir * (14.5 if furia else 12.0) * U * delta
	if int(_tempo * 14.0) != int((_tempo - delta) * 14.0):
		Effetti.polvere(get_parent(), global_position + Vector2(-_dir * 60.0, 0))
	if _spazio_davanti() <= -6.0:  # le punte entrano un poco nella parete
		global_position.x += _dir * (_spazio_davanti() + 6.0)
		_cambia("incastrato")
		Suoni.suona("schianto", 2.0, 0.9)
		Suoni.suona("geode", -2.0, 0.8)
		Effetti.scuoti(0.9)
		if livello:
			livello.parete_colpita(_dir)
		_segna(4 if furia else 3)


func _incastrato() -> void:
	var dura := 2.8 if furia else 3.4
	if _tempo < 0.3:
		_anima("incastrato", 0.0)
		_sprite.frame = 0
		return
	if not geode_scoperto:
		_apri(true)
	# tira per liberarsi, sempre più forte
	_anima("incastrato", 0.0)
	_sprite.frame = 1
	_pezzi.position.x = -_dir * maxf(0.0, sin(_tempo * 9.0)) * 3.0 * clampf(_tempo / dura, 0.3, 1.0)
	if _tempo > dura:
		_pezzi.position.x = 0.0
		Suoni.suona("sgretola", -4.0, 1.2)
		_riprendi()


func _schegge() -> void:
	_anima("aperto")
	var quante := 6 if furia else 4
	var ogni := 0.2 if furia else 0.26
	if _lanci < quante and _tempo > 0.8 + _lanci * ogni:
		_lancia(_lanci, quante)
		_lanci += 1
	if _tempo > 0.8 + quante * ogni + 0.9:
		_riprendi()


## Scheggia ad arco: cadono in fila da vicino a lontano, intorno a dove sta Nives.
func _lancia(i: int, quante: int) -> void:
	var p := Scheggia.new()
	var da := geode_globale() + Vector2(0, -20)
	var meta := _nives.global_position.x + (float(i) - (quante - 1) * 0.5) * 4.0 * U
	var volo := 1.15
	p.velocita = Vector2((meta - da.x) / volo, (suolo - da.y) / volo - 0.5 * 26.0 * U * volo)
	p.gravita = 26.0 * U
	p.aspetto = "mortaio"
	p.danno = 12.0
	p.add_to_group("boss_pezzo")
	get_parent().add_child(p)
	p.global_position = da
	_bersagli.append([meta, volo])


func _volo(delta: float) -> void:
	_anima("aperto")
	var meta_y := suolo - QUOTA_VOLO
	global_position.y = lerpf(global_position.y, meta_y, clampf(delta * 4.0, 0.0, 1.0)) + sin(_t * 9.0) * 0.6
	if _tempo > 0.6:
		var meta_x := (x_sinistra + x_destra) * 0.5 if _al_centro else _nives.global_position.x
		var x := clampf(meta_x, x_sinistra + 4.0 * U, x_destra - 4.0 * U)
		global_position.x = move_toward(global_position.x, x, (7.5 if furia else 6.0) * U * delta)
	if _tempo > (1.9 if furia else 2.3):
		_cambia("tuffo")
		_al_centro = false
		_da = global_position
		Suoni.suona("manta_tuffo", 0.0, 1.1)


func _tuffo(_delta: float) -> void:
	# si ferma un istante sul punto scelto, poi cade: c'è il tempo di spostarsi
	if _tempo < 0.35:
		_pezzi.position.x = sin(_tempo * 60.0) * 1.5
		return
	_pezzi.position.x = 0.0
	var k := clampf((_tempo - 0.35) / 0.3, 0.0, 1.0)
	global_position.y = lerpf(_da.y, suolo, k * k)
	for a in [_area_corpo, _area_dorso]:
		for b in a.get_overlapping_bodies():
			_su_contatto(b)
	if k >= 1.0:
		_tonfo()
		_cambia("posato")


## Dopo il tuffo resta un momento con le elitre aperte.
func _posato() -> void:
	_anima("aperto")
	if _tempo > 1.1:
		_riprendi()


func _tonfo(con_onde := true) -> void:
	Suoni.suona("colpo_a_terra", 0.0, 0.7)
	Effetti.scuoti(0.7)
	if livello:
		livello.arena_risuona()
	for l in [-1.0, 1.0]:
		if con_onde:
			_onde.append([global_position.x + l * 40.0, l])
		Effetti.polvere(get_parent(), Vector2(global_position.x + l * 50.0, suolo))


func _aggiorna_onde(delta: float) -> void:
	for o in _onde:
		o[0] += o[1] * 8.0 * U * delta
		if absf(_nives.global_position.x - o[0]) < 0.6 * U and _nives.global_position.y > suolo - 0.8 * U and _nives.is_on_floor():
			_nives.ferisci(14.0, Vector2(o[0], suolo))
	_onde = _onde.filter(func(o): return o[0] > x_sinistra and o[0] < x_destra)


## Cristalli che si staccano dalla volta: uno su Nives, gli altri sparsi e ben distanziati.
func _segna(quanti: int) -> void:
	var xs := [_nives.global_position.x]
	for prova in 40:
		if xs.size() >= quanti:
			break
		var x := randf_range(x_sinistra + 1.5 * U, x_destra - 1.5 * U)
		if xs.all(func(q): return absf(q - x) > 4.0 * U):
			xs.append(x)
	for x in xs:
		_segni.append([x, 1.2])


func _aggiorna_segni(delta: float) -> void:
	for b in _bersagli:
		b[1] -= delta
	_bersagli = _bersagli.filter(func(b): return b[1] > 0.0)
	for s in _segni:
		s[1] -= delta
		if s[1] <= 0.0:
			_cristallo(s[0])
	_segni = _segni.filter(func(s): return s[1] > 0.0)


func _cristallo(x: float) -> void:
	var p := Scheggia.new()
	p.velocita = Vector2(0, 22.0 * U)
	p.aspetto = "mortaio"
	p.danno = 16.0
	p.add_to_group("boss_pezzo")
	get_parent().add_child(p)
	p.global_position = Vector2(x, suolo - 11.0 * U)


func geode_globale() -> Vector2:
	return _area_geode.global_position


# --- Danni -------------------------------------------------------------------------------

func ferisci(danno: int, parte: String) -> void:
	if stato in ["sconfitta", "entrata"]:
		return
	if parte != "geode" or not geode_scoperto:
		Suoni.suona("parata", -8.0, 0.8)
		return
	vita = maxi(vita - danno, 0)
	Suoni.suona("colpo_boss", -4.0, 1.1)
	_pezzi.modulate = Color(1.6, 1.3, 1.8)
	create_tween().tween_property(_pezzi, "modulate", Color.WHITE, 0.14)
	if not furia and vita <= vita_max / 2:
		furia = true
		Suoni.suona("ruggito", 0.0, 1.0)
		Effetti.scuoti(0.4)
		if livello and livello.hud:
			livello.hud.avviso("Il Cervo Volante si infuria!", 2.0)
	if vita <= 0:
		_cede()


func _su_contatto(b: Node) -> void:
	if stato in ["sconfitta", "entrata"] or not b.is_in_group("giocatrice"):
		return
	if b.raccolta and stato != "carica":
		return  # a sfera si passa tra le zampe, ma la carica travolge
	if not Sagoma.tocca(self, b, _area_corpo) and not Sagoma.tocca(self, b, _area_dorso):
		return
	b.ferisci(24.0 if stato in ["carica", "tuffo"] else 12.0, global_position)


func _cede() -> void:
	_cambia("sconfitta")
	_apri(false)
	_pezzi.position = Vector2.ZERO
	_segni.clear()
	_onde.clear()
	_bersagli.clear()
	for n in get_tree().get_nodes_in_group("boss_pezzo"):
		n.queue_free()
	Partita.punti(Partita.vale(20000))
	Effetti.testo(get_parent(), global_position + Vector2(0, -110), "20000")
	Suoni.suona("ruggito", 0.0, 0.7)
	Suoni.suona("geode", 0.0, 0.7)
	Effetti.scuoti(0.8)


func _sconfitta() -> void:
	global_position.y = move_toward(global_position.y, suolo, 14.0 * U * Partita.passo(get_physics_process_delta_time()))
	_anima("sconfitta")
	if int(_tempo * 5.0) != int((_tempo - Partita.passo(get_physics_process_delta_time())) * 5.0) and _tempo < 2.6:
		Effetti.scintille(get_parent(), global_position + Vector2(randf_range(-80, 80), randf_range(-80, -10)), Color(0.85, 0.65, 1.0))
	if _tempo > 2.6:
		_pezzi.modulate.a = clampf(1.0 - (_tempo - 2.6) / 0.8, 0.0, 1.0)
	if _tempo > 3.4 and visible:
		visible = false
		sconfitta.emit()


# --- Disegno -----------------------------------------------------------------------------

func _anima(nome: String, velocita := 1.0) -> void:
	if _sprite.animation != nome:
		_sprite.play(nome)
	if velocita == 0.0:
		_sprite.pause()
	elif not _sprite.is_playing() and ANIMAZIONI[nome][1]:
		_sprite.play(nome)


func _draw() -> void:
	var y := suolo - global_position.y
	if geode_scoperto and not stato in ["sconfitta", "entrata"]:
		var c := to_local(geode_globale()) + Vector2(0, -8)
		var r := 36.0 + 4.0 * sin(_t * 8.0)
		draw_arc(c, r, 0.0, TAU, 40, Color(1.0, 0.85, 0.4, 0.7), 2.0)
		draw_arc(c, r + 5.0, 0.0, TAU, 40, Color(1.0, 0.6, 0.2, 0.35), 1.0)
	if stato == "mira":
		# la corsia della carica
		var k := clampf(_tempo / 0.95, 0.0, 1.0)
		var fine := (x_destra if _dir > 0.0 else x_sinistra) - global_position.x
		draw_line(Vector2(_dir * 70.0, y - 2.0), Vector2(lerpf(_dir * 70.0, fine, k), y - 2.0), Color(1.0, 0.7, 0.35, 0.35 + 0.5 * k), 3.0)
	if stato in ["volo", "tuffo"]:
		var k := 0.35 if stato == "volo" else 0.8
		draw_rect(Rect2(-74, y - 3.0, 148, 3.0), Color(1.0, 0.75, 0.4, k))
		draw_rect(Rect2(-60, y - 6.0, 120, 3.0), Color(1.0, 0.75, 0.4, k * 0.4))
	for sg in _segni:
		var x: float = sg[0] - global_position.x
		var k := 1.0 - clampf(float(sg[1]) / 1.2, 0.0, 1.0)
		var a: float = Partita.segno(k)
		draw_rect(Rect2(x - 9.0, y - 90.0, 18.0, 90.0), Color(1.0, 0.85, 0.7, (0.1 + 0.18 * k) * a))
		draw_line(Vector2(x - 12, y - 1), Vector2(x + 12, y - 1), Color(1.0, 0.8, 0.5, 0.9 * a), 2.0)
	for b in _bersagli:
		var x: float = b[0] - global_position.x
		if b[0] > x_sinistra and b[0] < x_destra:
			draw_line(Vector2(x - 8, y - 1), Vector2(x + 8, y - 1), Color(1.0, 0.75, 0.45, 0.4 + 0.5 * (1.0 - b[1] / 1.15)), 3.0)
	for o in _onde:
		var x: float = o[0] - global_position.x
		draw_colored_polygon(PackedVector2Array([Vector2(x - 10, y), Vector2(x - 3, y - 14), Vector2(x, y - 20), Vector2(x + 4, y - 11), Vector2(x + 10, y)]), Color(0.86, 0.7, 1.0, 0.9))


## Scheggia di quarzo: il comportamento dei proiettili nemici, col disegno della tavola del Cervo.
class Scheggia extends "res://scripts/proiettile_nemico.gd":
	func _ready() -> void:
		super._ready()
		_sprite.visible = false
		var sf := SpriteFrames.new()
		sf.set_animation_speed("default", 12.0)
		for i in 3:
			sf.add_frame("default", load("res://assets/c_3_geode/cervo/scheggia_%d.png" % i))
		var s := AnimatedSprite2D.new()
		s.speed_scale = Partita.ritmo
		s.sprite_frames = sf
		s.scale = Vector2(1.3, 1.3)
		s.play("default")
		add_child(s)


class Bersaglio extends Area2D:
	var boss: Node
	var attivo := true

	func _ready() -> void:
		add_to_group("bersaglio")

	func colpisci(danno: int) -> void:
		boss.ferisci(danno, get_meta("parte", "corpo"))

	func urto(danno: int) -> void:
		boss.ferisci(danno, get_meta("parte", "corpo"))
