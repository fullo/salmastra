extends Node2D
## La Mantide di Vetro: boss intermedio della Cattedrale del Vento (bioma D, livello 3), a una fase.
## Pose intere dalla tavola dei momenti (assets/d_3_cattedrale/mantide, da tools/ritaglia_d3.py).
## Una regola sola: ad ali aperte il cuore arancio nel petto è scoperto (con l'anello di segnale) e prende
## danno; ad ali chiuse la corazza para i colpi.
## Mosse, a giro, tra un passo e l'altro verso Nives:
##   fendente  si avvicina, alza le lame (preavviso, con la zona segnata a terra) e le cala davanti a sé
##   lame      da lontano lancia lame di vento: quelle basse si saltano, quelle alte passano sopra chi si
##             accovaccia. Una riga di luce dice a che altezza arrivano
##   raffica   apre le ali e soffia: Nives è spinta via, arrivano lame basse, e le due bocche d'aria
##             dell'arena si svegliano. Sulle chiazze di sabbia opaca si resta quasi ferme
##   salto     vola ad ali aperte dall'altra parte dell'arena; l'ombra segna dove atterra
## Ogni apertura toglie al massimo TETTO, poi le ali si richiudono. Sotto metà vita è più veloce, lancia una
## lama in più e nella raffica alterna lame basse e alte.

signal sconfitta

const U := 29.0
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
const VITA := 270
const TETTO := 44  # danno massimo per ogni apertura: poi richiude le ali, e lo scontro mostra tutte le mosse
const MOSSE := ["lame", "raffica", "fendente", "raffica", "salto"]
const PERCORSO := "res://assets/d_3_cattedrale/mantide/"
## animazione -> [fotogrammi al secondo, in ciclo]
const ANIMAZIONI := {"cammina": [9.0, true], "alza": [6.0, false], "fendente": [9.0, false], "ali": [6.0, false],
	"raffica": [14.0, true], "colpita": [4.0, false], "sconfitta": [2.6, false]}
const ALTA := 60.0  # quota delle lame alte (pixel dal suolo): Nives accovacciata è alta 34
const BASSA := 15.0
const PORTATA := 4.6 * U  # quanto arriva il fendente, dal centro
const PREPARA := 0.7  # quanto apre le ali (e si alzano le bandiere) prima di soffiare

var nome_boss := "La Mantide di Vetro"
var livello: Node
var x_sinistra := 0.0  # facce interne delle due pareti (pixel)
var x_destra := 0.0
var suolo := 0.0
var vita := VITA
var vita_max := VITA
var stato := ""
var durezza := 1.15  # quota di danno dei suoi colpi (vedi giocatrice.gd): deve costare una vita al giocatore medio
var cuore_scoperto := false
var furia := false
var _soffia := false  # la raffica è in corso: il vento lo fanno le raffiche comuni del bioma

var _t := 0.0
var _tempo := 0.0
var _mossa := 0
var _dir := -1.0
var _da := Vector2.ZERO
var _a := Vector2.ZERO
var _lanci := 0
var _pausa := 1.6
var _colpito := false
var _presi := 0  # danni presi in questa apertura
var _alte: Array = []  # quote delle lame in arrivo, nell'ordine
var _nives: Node2D
var _pezzi: Node2D
var _sprite: AnimatedSprite2D
var _area_corpo: Area2D
var _area_cuore: Area2D


func _ready() -> void:
	add_to_group("boss")
	vita_max = Partita.vita_mostro(vita_max)
	vita = vita_max
	_nives = get_tree().get_first_node_in_group("giocatrice")
	_pezzi = Node2D.new()
	_pezzi.show_behind_parent = true  # l'anello e i segni a terra stanno davanti
	add_child(_pezzi)
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PERCORSO + "mantide.json"))
	var fw: float = info["frame_w"]
	var fh: float = info["frame_h"]
	var piedi := Vector2(info["perno"], info["piedi"])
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
	_sprite.offset = -piedi + Vector2(0, 2)  # le zampe toccano terra
	_pezzi.add_child(_sprite)
	Passo.lega(_sprite, "mantide")
	_sprite.play("cammina")
	_area_corpo = _area(Rect2(-34, -56, 82, 48), "corpo")
	Sagoma.segui(_area_corpo, _sprite, func(): return cuore_scoperto)
	# il cuore, più generoso del disegno: lo prendono i salti, la mira in diagonale e il ventaglio da lontano
	var c := Vector2(info["cuore"][0], info["cuore"][1]) - piedi
	_area_cuore = _area(Rect2(c - Vector2(34, 32), Vector2(62, 66)), "cuore")
	_area_cuore.collision_mask = 0
	_area_cuore.collision_layer = 0
	_area_corpo.body_entered.connect(_su_contatto)
	_a = Vector2(x_destra - 7.0 * U, suolo)
	_da = _a - Vector2(-3.0 * U, 12.0 * U)
	global_position = _da
	_cambia("entrata")
	Suoni.suona("falene", 0.0, 0.7)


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
	if livello:
		livello.raffiche.smetti()
		if s == "raffica":
			_guarda()
			livello.raffiche.comanda(_dir, 1.0, PREPARA)
	_soffia = false


func _apri(si: bool) -> void:
	cuore_scoperto = si
	_presi = 0
	_area_cuore.collision_layer = 4 if si else 0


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
		"avvicina": _avvicina(delta)
		"fendente": _fendente(delta)
		"lame": _lame()
		"raffica": _raffica()
		"salto": _salto()
		"sconfitta": _sconfitta()
	_pezzi.scale.x = -_dir
	if stato not in ["entrata", "sconfitta"]:
		for b in _area_corpo.get_overlapping_bodies():
			_su_contatto(b)
	queue_redraw()


func _entrata() -> void:
	var k := clampf(_tempo / 1.6, 0.0, 1.0)
	global_position = _da.lerp(_a, 1.0 - (1.0 - k) * (1.0 - k))
	_anima("raffica")
	if k >= 1.0:
		Suoni.suona("stridio", -2.0, 0.9)
		Effetti.scuoti(0.3)
		_riprendi(1.2)


func _riprendi(pausa := -1.0) -> void:
	_apri(false)
	if livello:
		livello.correnti_arena(false)
	_cambia("cammina")
	_pausa = pausa if pausa > 0.0 else (0.6 if furia else 0.9)


func _distanza() -> float:
	return absf(_nives.global_position.x - global_position.x)


func _guarda() -> void:
	var dx := _nives.global_position.x - global_position.x
	if absf(dx) > 0.6 * U:
		_dir = signf(dx)


func _muovi(v: float, delta: float) -> void:
	global_position.x = clampf(global_position.x + v * delta, x_sinistra + 3.5 * U, x_destra - 3.5 * U)


func _cammina(delta: float) -> void:
	_guarda()
	var lontana := _distanza() > 7.0 * U
	_anima("cammina", 1.0 if lontana else 0.0)
	if lontana:
		_muovi(_dir * (2.6 if furia else 2.0) * U, delta)
	if _tempo < _pausa:
		return
	var m: String = MOSSE[_mossa % MOSSE.size()]
	_mossa += 1
	if m == "lame" and _distanza() < 5.0 * U:
		m = "fendente"
	match m:
		"fendente":
			_cambia("avvicina")
		"lame":
			_cambia("lame")
			_lanci = 0
			_alte = [false, true, false] if randf() < 0.5 else [true, false, true]
			Suoni.suona("carica", -6.0, 1.3)
		"raffica":
			_cambia("raffica")
			_lanci = 0
			_apri(true)
			Suoni.suona("falene", 2.0, 0.7)
		"salto":
			_cambia("salto")
			_apri(true)
			_da = global_position
			var verso := -1.0 if global_position.x > (x_sinistra + x_destra) * 0.5 else 1.0
			_a = Vector2((x_sinistra + x_destra) * 0.5 + verso * 7.5 * U, suolo)
			Suoni.suona("falene", 2.0, 0.6)


func _avvicina(delta: float) -> void:
	_guarda()
	_anima("cammina")
	_muovi(_dir * (6.5 if furia else 5.0) * U, delta)
	if _distanza() < PORTATA - 0.6 * U or _tempo > 1.5:
		_cambia("fendente")
		_colpito = false
		Suoni.suona("stridio", -8.0, 1.4)


## Alza le lame, le cala, resta un momento piegata.
func _fendente(delta: float) -> void:
	var alza := 0.6 if furia else 0.75
	if _tempo < alza:
		_anima("alza")
		_pezzi.position.x = sin(_tempo * 55.0) * 1.2 if _tempo > alza * 0.5 else 0.0
		return
	_pezzi.position.x = 0.0
	if not _colpito:
		_colpito = true
		_anima("fendente")
		Suoni.suona("raffica", -2.0, 1.5)
		Suoni.suona("tintinnio", -4.0, 0.8)
		Effetti.scuoti(0.35)
	if _tempo < alza + 0.18:
		_muovi(_dir * 5.0 * U, delta)
		var d := (_nives.global_position - global_position) * Vector2(_dir, 1)
		if d.x > -0.4 * U and d.x < PORTATA and _nives.global_position.y > suolo - 2.9 * U:
			_nives.ferisci(26.0, global_position)
	if _tempo > alza + 0.95:
		_riprendi()


func _lame() -> void:
	var quante := 3 if furia else 2
	var ogni := 0.75 if furia else 0.9
	var prima := 0.75
	_guarda()
	var i := int((_tempo - prima) / ogni) + 1 if _tempo >= prima else 0
	if _lanci < mini(i, quante):
		_lancia(_alte[_lanci], (11.0 if furia else 10.0) * U)
		_lanci += 1
		_anima("fendente")
	elif _tempo < prima or fmod(_tempo - prima, ogni) > 0.4 and _lanci < quante:
		_anima("alza")
	if _tempo > prima + quante * ogni + 0.3:
		_riprendi()


func _lancia(alta: bool, velocita: float) -> void:
	var p := Lama.new()
	p.velocita = Vector2(_dir * velocita, 0)
	p.danno = 18.0
	p.aspetto = "sasso"
	p.durata = 4.0
	p.add_to_group("boss_pezzo")
	get_parent().add_child(p)
	p.global_position = Vector2(global_position.x + _dir * 62.0, suolo - (ALTA if alta else BASSA))
	Suoni.suona("raffica", -5.0, 1.7)


func _raffica() -> void:
	var dura := 3.6
	if _tempo < PREPARA:
		_anima("ali")
		return
	_anima("raffica")
	if not _soffia:
		_soffia = true
		if livello:
			livello.correnti_arena(true)
		Suoni.suona("vento", 0.0)
	# lame nel vento: le basse si saltano, o le si evita stando in alto nelle correnti
	if _tempo > 1.5 + _lanci * (0.95 if furia else 1.25) and _tempo < dura - 0.3:
		_lanci += 1
		_lancia(furia and _lanci % 2 == 0, (11.0 if furia else 10.0) * U)  # infuriata, una su due è alta
	if _tempo > dura:
		_riprendi()


func _salto() -> void:
	if _tempo < 0.6:
		_anima("ali")
		return
	_anima("raffica")
	var k := clampf((_tempo - 0.6) / (1.3 if furia else 1.6), 0.0, 1.0)
	global_position.x = lerpf(_da.x, _a.x, k)
	global_position.y = suolo - sin(k * PI) * 5.6 * U
	if k >= 1.0:
		global_position.y = suolo
		Suoni.suona("colpo_a_terra", -4.0, 1.2)
		Effetti.scuoti(0.35)
		Effetti.polvere(get_parent(), global_position)
		_riprendi()


func cuore_globale() -> Vector2:
	return _area_cuore.global_position


# --- Danni -------------------------------------------------------------------------------

func ferisci(danno: int, parte: String) -> void:
	if stato in ["sconfitta", "entrata"]:
		return
	if parte != "cuore" or not cuore_scoperto:
		Suoni.suona("parata", -8.0, 1.2)
		return
	vita = maxi(vita - danno, 0)
	_presi += danno
	Suoni.suona("colpo_boss", -4.0, 1.2)
	_pezzi.modulate = Color(1.8, 1.4, 1.1)
	create_tween().tween_property(_pezzi, "modulate", Color.WHITE, 0.14)
	if not furia and vita <= vita_max / 2:
		furia = true
		Suoni.suona("stridio", 0.0, 0.8)
		Effetti.scuoti(0.4)
		if livello and livello.hud:
			livello.hud.avviso("La Mantide si infuria!", 2.0)
	if vita <= 0:
		_cede()
	elif _presi >= TETTO:
		if stato == "salto":
			_apri(false)  # in volo chiude solo il petto
		else:
			Suoni.suona("stridio", -6.0, 1.3)
			_riprendi()


func _su_contatto(b: Node) -> void:
	if stato in ["sconfitta", "entrata"] or not b.is_in_group("giocatrice") or b.raccolta:
		return  # a sfera si passa tra le zampe
	if not Sagoma.tocca(self, b, _area_corpo):
		return
	b.ferisci(16.0, global_position)


func _cede() -> void:
	_cambia("sconfitta")
	_apri(false)
	if livello:
		livello.correnti_arena(false)
	_pezzi.position = Vector2.ZERO
	for n in get_tree().get_nodes_in_group("boss_pezzo"):
		n.queue_free()
	Partita.punti(Partita.vale(20000))
	Effetti.testo(get_parent(), global_position + Vector2(0, -130), "20000")
	Suoni.suona("stridio", 0.0, 0.6)
	Suoni.suona("geode", 0.0, 0.9)
	Effetti.scuoti(0.8)


func _sconfitta() -> void:
	var dt := Partita.passo(get_physics_process_delta_time())
	global_position.y = move_toward(global_position.y, suolo, 14.0 * U * dt)
	_anima("sconfitta")
	if int(_tempo * 5.0) != int((_tempo - dt) * 5.0) and _tempo < 2.4:
		Effetti.scintille(get_parent(), global_position + Vector2(randf_range(-70, 70), randf_range(-110, -10)), Color(1.0, 0.8, 0.7))
	if _tempo > 3.0:
		_pezzi.modulate.a = clampf(1.0 - (_tempo - 3.0) / 0.6, 0.0, 1.0)
	if _tempo > 3.6 and visible:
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
	if cuore_scoperto and not stato in ["sconfitta", "entrata"]:
		var c := to_local(cuore_globale())
		var r := 27.0 + 3.0 * sin(_t * 8.0)
		draw_arc(c, r, 0.0, TAU, 36, Color(1.0, 0.85, 0.4, 0.75), 2.0)
		draw_arc(c, r + 5.0, 0.0, TAU, 36, Color(1.0, 0.6, 0.2, 0.35), 1.0)
	match stato:
		"fendente":
			if not _colpito:
				var k := clampf(_tempo / 0.7, 0.0, 1.0)
				var x := _dir * PORTATA
				draw_rect(Rect2(minf(0.0, x), y - 4.0, absf(x), 4.0), Color(1.0, 0.75, 0.4, 0.3 + 0.5 * k))
		"lame":
			var quante := 3 if furia else 2
			if _lanci < quante:
				var alto := y - (ALTA if _alte[_lanci] else BASSA)
				var fine := (x_destra if _dir > 0.0 else x_sinistra) - global_position.x
				var k := 0.35 + 0.25 * sin(_t * 18.0)
				draw_line(Vector2(_dir * 60.0, alto), Vector2(fine, alto), Color(1.0, 0.85, 0.65, k), 2.0)
				draw_line(Vector2(_dir * 60.0, alto - 7.0), Vector2(fine, alto - 7.0), Color(1.0, 0.7, 0.5, k * 0.4), 1.0)
				draw_line(Vector2(_dir * 60.0, alto + 7.0), Vector2(fine, alto + 7.0), Color(1.0, 0.7, 0.5, k * 0.4), 1.0)
		"salto":
			var x := _a.x - global_position.x
			draw_rect(Rect2(x - 60, y - 3.0, 120, 3.0), Color(1.0, 0.75, 0.4, 0.6))
			draw_rect(Rect2(x - 46, y - 6.0, 92, 3.0), Color(1.0, 0.75, 0.4, 0.25))


## Lama di vento: un proiettile nemico più largo, col disegno della tavola dei pezzi.
class Lama extends "res://scripts/proiettile_nemico.gd":
	func _ready() -> void:
		super._ready()
		_sprite.visible = false
		for f in get_children():
			if f is CollisionShape2D:
				f.shape.radius = 9.0
		var sf := SpriteFrames.new()
		sf.set_animation_speed("default", 12.0)
		sf.set_animation_loop("default", true)
		for i in [0, 1, 2, 1]:
			sf.add_frame("default", load("res://assets/d_3_cattedrale/mantide/lama_%d.png" % i))
		var s := AnimatedSprite2D.new()
		s.speed_scale = Partita.ritmo
		s.sprite_frames = sf
		s.scale = Vector2(0.8, 0.8)
		s.rotation = 0.75 if velocita.x < 0.0 else -0.75  # la pancia della falce guarda avanti
		s.flip_h = velocita.x > 0.0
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
