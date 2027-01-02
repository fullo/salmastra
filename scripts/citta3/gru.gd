extends Node2D
## La Gru: boss intermedio del Cantiere (bioma E, livello 3), a una fase. Uccello e macchina insieme.
## Pose intere dalle tavole dei momenti (assets/e_3_cantiere/gru, da tools/ritaglia_e3.py).
## Una regola sola: quando il becco resta piantato a terra il forno alla base del collo è aperto e basso
## (con l'anello di segnale), e prende danno; in ogni altro momento la corazza para i colpi.
## Mosse, a giro, tra un passo e l'altro:
##   becco   mira, piega il collo all'indietro (preavviso, col segno dove colpirà) e picchia; poi resta piantata
##   penne   apre le ali e lancia in alto penne di ferro, che ricadono dritte sui segni a terra: si sta in mezzo
##   gancio  cala il gancio sotto il petto (preavviso) e lo lancia raso terra, poi lo riavvolge: si salta due volte
## Quando è ferma le si passa sotto; mentre cammina le zampe fanno male, ma a sfera si passa.
## Ogni apertura toglie al massimo TETTO. Sotto metà vita è più veloce, picchia due volte prima di restare
## piantata e lancia una salva di penne in più.

signal sconfitta

const U := 29.0
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
const VITA := 280
const TETTO := 44
const MOSSE := ["penne", "becco", "gancio", "becco"]
const PERCORSO := "res://assets/e_3_cantiere/gru/"
## animazione -> [fotogrammi al secondo, in ciclo]
const ANIMAZIONI := {"cammina": [8.0, true], "ali": [6.0, false], "lancia": [6.0, false], "mira": [4.0, false],
	"piega": [4.0, false], "becca": [16.0, false], "piantata": [3.0, true], "cala": [4.0, false], "sconfitta": [2.6, false]}
const PETTO := Vector2(-33, -90)  # da dove esce il cavo del gancio (rivolta a sinistra)
const BRACCIO := 8.5 * U  # quanto lontano arriva il gancio
const PASSO_PENNE := 3.0 * U
const SCOPERTA := 2.4  # quanto resta piantata

var nome_boss := "La Gru"
var livello: Node
var x_sinistra := 0.0  # facce interne delle due pareti (pixel)
var x_destra := 0.0
var suolo := 0.0
var vita := VITA
var vita_max := VITA
var stato := ""
var durezza := 1.15  # quota di danno dei suoi colpi (vedi giocatrice.gd): deve costare una vita al giocatore medio
var forno_aperto := false
var furia := false

var _t := 0.0
var _tempo := 0.0
var _mossa := 0
var _dir := -1.0
var _da := Vector2.ZERO
var _a := Vector2.ZERO
var _pausa := 1.6
var _presi := 0
var _cammina_ora := false
var _picchi := 0  # colpi di becco ancora da dare prima di restare piantata
var _colpito := false
var _segni: Array = []  # x (pixel) delle penne in arrivo
var _salve := 0
var _gancio := Vector2.ZERO  # posizione del gancio, relativa al boss e rivolta a sinistra
var _gancio_fuori := false
var _portata := 98.0  # dal centro alla punta del becco piantato
var _nives: Node2D
var _pezzi: Node2D
var _sprite: AnimatedSprite2D
var _area_zampe: Area2D
var _area_corpo: Area2D
var _area_forno: Area2D
var _tex_gancio: Texture2D


func _ready() -> void:
	add_to_group("boss")
	vita_max = Partita.vita_mostro(vita_max)
	vita = vita_max
	_nives = get_tree().get_first_node_in_group("giocatrice")
	_tex_gancio = load(PERCORSO + "gancio.png")
	_pezzi = Node2D.new()
	_pezzi.show_behind_parent = true  # l'anello, il gancio e i segni a terra stanno davanti
	add_child(_pezzi)
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PERCORSO + "gru.json"))
	var fw: float = info["frame_w"]
	var fh: float = info["frame_h"]
	var piedi := Vector2(info["perno"], info["piedi"])
	_portata = piedi.x - float(info["becco"])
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
	Passo.lega(_sprite, "gru")
	_sprite.play("cammina")
	_area_zampe = _area(Rect2(-46, -44, 96, 42), "corpo")
	_area_zampe.collision_layer = 0  # i colpi passano tra le zampe
	_area_corpo = _area(Rect2(-46, -132, 104, 66), "corpo")
	Sagoma.segui(_area_corpo, _sprite, func(): return forno_aperto)
	_area_corpo.collision_mask = 0
	# il forno, più generoso del disegno: arriva in basso fin dove pende lo sportello, e lo prendono i salti,
	# la mira in diagonale e chi spara da sotto
	var c := Vector2(info["forno"][0], info["forno"][1]) - piedi
	_area_forno = _area(Rect2(c - Vector2(30, 26), Vector2(60, 66)), "forno")
	_area_forno.collision_mask = 0
	_area_forno.collision_layer = 0
	_a = Vector2(x_destra - 7.0 * U, suolo)
	_da = _a - Vector2(0, 14.0 * U)
	global_position = _da
	_cambia("entrata")
	Suoni.suona("gru", 0.0)


## L'arena la crea già pronta: scende dal cielo appena lo scontro comincia.
func sveglia() -> void:
	pass


func _area(r: Rect2, parte: String) -> Area2D:
	var a := Bersaglio.new()
	a.boss = self
	a.collision_layer = 4
	a.collision_mask = 2
	var f := CollisionShape2D.new()
	var q := RectangleShape2D.new()
	q.size = r.size
	f.shape = q
	a.add_child(f)
	a.position = r.get_center()
	a.parte = parte
	_pezzi.add_child(a)
	return a


func _cambia(s: String) -> void:
	stato = s
	_tempo = 0.0
	_colpito = false
	_cammina_ora = false


func _apri(si: bool) -> void:
	forno_aperto = si
	_presi = 0
	_area_forno.collision_layer = 4 if si else 0
	_area_corpo.collision_layer = 0 if si else 4  # aperta, la corazza non ferma i colpi diretti al forno


# --- Andamento ----------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_t += delta
	_tempo += delta
	_cammina_ora = false
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
	match stato:
		"entrata": _entrata()
		"cammina": _cammina(delta)
		"mira": _mira(delta)
		"piega": _piega()
		"becca": _becca()
		"piantata": _piantata()
		"stacca": _stacca()
		"penne": _penne()
		"gancio": _lancia_gancio()
		"sconfitta": _sconfitta()
	_pezzi.scale.x = -_dir
	if _cammina_ora:
		for b in _area_zampe.get_overlapping_bodies():
			if b.is_in_group("giocatrice") and not b.raccolta and Sagoma.tocca(self, b):
				b.ferisci(14.0, global_position)
	queue_redraw()


func _entrata() -> void:
	var k := clampf(_tempo / 1.1, 0.0, 1.0)
	global_position = _da.lerp(_a, k * k)
	_anima("lancia" if k < 1.0 else "cammina", 0.0)
	if k >= 1.0:
		if not _colpito:
			_colpito = true
			Suoni.suona("schianto", 0.0, 0.8)
			Effetti.scuoti(0.6)
			Effetti.polvere(get_parent(), global_position)
		if _tempo > 1.7:
			_riprendi(1.0)


func _riprendi(pausa := -1.0) -> void:
	_apri(false)
	_gancio_fuori = false
	_cambia("cammina")
	_pausa = pausa if pausa > 0.0 else (0.6 if furia else 0.9)


func _distanza() -> float:
	return absf(_nives.global_position.x - global_position.x)


func _guarda() -> void:
	var dx := _nives.global_position.x - global_position.x
	if absf(dx) > 0.8 * U:
		_dir = signf(dx)


func _muovi(v: float, delta: float) -> void:
	var prima := global_position.x
	global_position.x = clampf(global_position.x + v * delta, x_sinistra + 3.2 * U, x_destra - 3.2 * U)
	if absf(global_position.x - prima) > 0.2:
		_cammina_ora = true
		_anima("cammina", clampf(absf(v) / (2.6 * U), 0.8, 2.0))
	else:
		_anima("cammina", 0.0)


func _cammina(delta: float) -> void:
	_guarda()
	if _distanza() > 6.0 * U:
		_muovi(_dir * (3.0 if furia else 2.2) * U, delta)
	else:
		_anima("cammina", 0.0)
	if _tempo < _pausa:
		return
	var m: String = MOSSE[_mossa % MOSSE.size()]
	_mossa += 1
	match m:
		"becco":
			_picchi = 1 if furia else 0
			_cambia("mira")
		"penne":
			_salve = 4 if furia else 3
			_cambia("penne")
			_segna_penne()
			Suoni.suona("vela", -2.0, 0.8)
		"gancio":
			_cambia("gancio")
			_gancio = PETTO + Vector2(0, 20)
			_gancio_fuori = true
			Suoni.suona("catena_gru", -6.0, 0.7)


# --- Il colpo di becco --------------------------------------------------------------------

## Dove il corpo deve stare perché il becco cada su Nives.
func _posto() -> float:
	return clampf(_nives.global_position.x - _dir * _portata, x_sinistra + 3.2 * U, x_destra - 3.2 * U)


func punta() -> float:
	return global_position.x + _dir * _portata


func _mira(delta: float) -> void:
	if _tempo < 0.05:
		_guarda()
	var manca := _posto() - global_position.x
	if absf(manca) > 6.0:
		_muovi(signf(manca) * minf((7.0 if furia else 5.5) * U, absf(manca) / delta), delta)
	else:
		_anima("mira")
	if (absf(manca) <= 6.0 and _tempo > 0.35) or _tempo > 1.3:
		_cambia("piega")
		Suoni.suona("gru", -4.0, 1.2)


func _piega() -> void:
	_anima("piega")
	var quanto := 0.5 if furia else 0.62
	_pezzi.position.x = sin(_tempo * 55.0) * 1.3 if _tempo > quanto * 0.5 else 0.0
	if _tempo > quanto:
		_pezzi.position.x = 0.0
		_cambia("becca")
		_anima("becca")
		Suoni.suona("raffica", -4.0, 1.5)


func _becca() -> void:
	if _tempo < 0.07:
		return
	if not _colpito:
		_colpito = true
		Suoni.suona("schianto", -3.0, 1.2)
		Suoni.suona("tintinnio", -4.0, 0.7)
		Effetti.scuoti(0.45)
		Effetti.scintille(get_parent(), Vector2(punta(), suolo - 6.0), Color(1.0, 0.8, 0.45))
		Effetti.polvere(get_parent(), Vector2(punta(), suolo))
	if _tempo < 0.17:
		var d := _nives.global_position - Vector2(punta(), suolo)
		if absf(d.x) < 1.15 * U and d.y > -3.2 * U:
			_nives.ferisci(26.0, Vector2(punta(), suolo))
	if _picchi > 0:
		if _tempo > 0.3:
			_picchi -= 1
			_cambia("mira")
	elif _tempo > 0.22:
		_cambia("piantata")
		_apri(true)
		Suoni.suona("soffione", -6.0, 0.8)


func _piantata() -> void:
	_anima("piantata")
	# tira per liberarsi: verso la fine trema, così si sa che sta per rialzarsi
	_pezzi.position.x = sin(_tempo * 40.0) * 1.2 if _tempo > SCOPERTA - 0.6 else 0.0
	if _tempo > SCOPERTA:
		_libera()


func _libera() -> void:
	_pezzi.position.x = 0.0
	_apri(false)
	_cambia("stacca")
	Suoni.suona("stridio", -8.0, 1.5)


func _stacca() -> void:
	_anima("mira")
	if _tempo > 0.35:
		_riprendi()


# --- Le penne di ferro --------------------------------------------------------------------

func _segna_penne() -> void:
	_segni = []
	var x := _nives.global_position.x
	# una esattamente su Nives e le altre a passi regolari: tra due segni c'è sempre posto
	for i in range(-3, 4):
		var q := x + i * PASSO_PENNE
		if q > x_sinistra + 8.0 and q < x_destra - 8.0:
			_segni.append(q)


func _penne() -> void:
	var prima := 0.6 if furia else 0.8
	if _tempo < prima:
		_anima("ali")
		return
	_anima("lancia")
	if not _colpito:
		_colpito = true
		Suoni.suona("aculei", -2.0, 0.8)
		for x in _segni:
			var p := Penna.new()
			p.x_segno = x
			p.suolo = suolo
			p.position = Vector2(x, suolo - 11.5 * U)
			get_parent().add_child(p)
	if _tempo > prima + 0.55:
		_salve -= 1
		if _salve > 0:
			_cambia("penne")
			_segna_penne()
			_sprite.play("ali")
		else:
			_segni = []
	if stato == "penne" and _salve <= 0 and _tempo > prima + 0.9:
		_riprendi()


# --- Il gancio ----------------------------------------------------------------------------

func _lancia_gancio() -> void:
	_anima("cala")
	var cala := 0.58 if furia else 0.75
	var fuori := BRACCIO / ((12.0 if furia else 9.5) * U)
	var basso := Vector2(PETTO.x, -13.0)
	if _tempo < cala:
		# scende sotto il petto e dondola: è il preavviso
		var k := clampf(_tempo / (cala * 0.6), 0.0, 1.0)
		_gancio = (PETTO + Vector2(0, 20)).lerp(basso, k) + Vector2(sin(_tempo * 22.0) * 3.0, 0)
		return
	if not _colpito:
		_colpito = true
		Suoni.suona("catena_gru", -2.0)
	var q := (_tempo - cala) / fuori
	if q < 1.0:
		_gancio = basso + Vector2(-BRACCIO * q, 0)
	elif q < 1.5:
		_gancio = basso + Vector2(-BRACCIO, 0)
	elif q < 2.5:
		_gancio = basso + Vector2(-BRACCIO * (2.5 - q), 0)
	else:
		_riprendi()
		return
	var g := gancio_globale()
	if g.x < x_sinistra + 10.0 or g.x > x_destra - 10.0:  # contro la parete si ferma
		_gancio.x = -absf(clampf(g.x, x_sinistra + 10.0, x_destra - 10.0) - global_position.x)
		g = gancio_globale()
	var d := _nives.global_position - g
	if absf(d.x) < 20.0 and d.y > -12.0 and d.y < 30.0:
		_nives.ferisci(18.0, g)


func gancio_globale() -> Vector2:
	return global_position + Vector2(_gancio.x * -_dir, _gancio.y)


func forno_globale() -> Vector2:
	return _area_forno.global_position


# --- Danni -------------------------------------------------------------------------------

func ferisci(danno: int, parte: String) -> void:
	if stato in ["sconfitta", "entrata"]:
		return
	if parte != "forno" or not forno_aperto:
		Suoni.suona("parata", -8.0, 1.1)
		return
	vita = maxi(vita - danno, 0)
	_presi += danno
	Suoni.suona("colpo_boss", -4.0, 1.1)
	_pezzi.modulate = Color(1.8, 1.4, 1.1)
	create_tween().tween_property(_pezzi, "modulate", Color.WHITE, 0.14)
	if not furia and vita <= vita_max / 2:
		furia = true
		Suoni.suona("gru", 2.0, 0.8)
		Effetti.scuoti(0.4)
		if livello and livello.hud:
			livello.hud.avviso("La Gru perde la pazienza!", 2.0)
	if vita <= 0:
		_cede()
	elif _presi >= TETTO:
		_libera()


func _cede() -> void:
	_cambia("sconfitta")
	_apri(false)
	_gancio_fuori = false
	_segni = []
	_pezzi.position = Vector2.ZERO
	for n in get_tree().get_nodes_in_group("boss_pezzo"):
		n.queue_free()
	Partita.punti(Partita.vale(20000))
	Effetti.testo(get_parent(), global_position + Vector2(0, -150), "20000")
	Suoni.suona("gru", 2.0, 0.55)
	Suoni.suona("esplosione", -2.0)
	Effetti.scuoti(0.8)


func _sconfitta() -> void:
	var dt := Partita.passo(get_physics_process_delta_time())
	_anima("sconfitta")
	if int(_tempo * 5.0) != int((_tempo - dt) * 5.0) and _tempo < 2.4:
		Effetti.scintille(get_parent(), global_position + Vector2(randf_range(-80, 80), randf_range(-120, -10)), Color(1.0, 0.7, 0.4))
	if _tempo > 3.2 and not _colpito:
		_colpito = true
		sconfitta.emit()  # la carcassa resta dov'è, col forno spento


# --- Disegno -----------------------------------------------------------------------------

func _anima(nome: String, velocita := 1.0) -> void:
	if _sprite.animation != nome:
		_sprite.play(nome)
	if velocita == 0.0:
		_sprite.pause()
	else:
		_sprite.speed_scale = velocita * Partita.ritmo
		if not _sprite.is_playing() and ANIMAZIONI[nome][1]:
			_sprite.play(nome)


func _draw() -> void:
	var y := suolo - global_position.y
	if forno_aperto and stato == "piantata":
		var c := to_local(forno_globale()) + Vector2(0, -7)
		var r := 25.0 + 3.0 * sin(_t * 8.0)
		draw_arc(c, r, 0.0, TAU, 36, Color(1.0, 0.85, 0.4, 0.75), 2.0)
		draw_arc(c, r + 5.0, 0.0, TAU, 36, Color(1.0, 0.6, 0.2, 0.35), 1.0)
	match stato:
		"mira", "piega":
			# il segno dove cadrà il becco: segue Nives finché mira, poi si ferma e si riempie
			var x := punta() - global_position.x
			var k := clampf(_tempo / 0.7, 0.0, 1.0) if stato == "piega" else 0.0
			var m := 1.1 * U
			draw_rect(Rect2(x - m, y - 4.0, m * 2.0, 4.0), Color(1.0, 0.45, 0.25, 0.25 + 0.6 * k))
			if stato == "piega":
				draw_line(Vector2(x, y - 6.0), Vector2(x, y - 110.0), Color(1.0, 0.7, 0.4, 0.15 + 0.3 * k), 2.0)
	if _gancio_fuori:
		var da := Vector2(PETTO.x * -_dir, PETTO.y)
		var g := Vector2(_gancio.x * -_dir, _gancio.y)
		# il cavo: scende sotto il petto e poi corre teso verso il gancio
		draw_line(da, g + Vector2(0, -14), Color(0.16, 0.1, 0.12), 4.0)
		draw_line(da, g + Vector2(0, -14), Color(0.62, 0.42, 0.28), 2.0)
		draw_set_transform(g, 0.0, Vector2(-_dir, 1))
		draw_texture(_tex_gancio, Vector2(-_tex_gancio.get_width() * 0.5, 14.0 - _tex_gancio.get_height()).round())
		draw_set_transform(Vector2.ZERO)
		if not _colpito:  # fin dove arriverà
			var k := 0.3 + 0.25 * sin(_t * 18.0)
			var fine := clampf(global_position.x + _dir * (BRACCIO - PETTO.x), x_sinistra, x_destra) - global_position.x
			draw_rect(Rect2(minf(da.x, fine), y - 3.0, absf(fine - da.x), 3.0), Color(1.0, 0.45, 0.25, k))
	if stato == "penne" and not _colpito:
		for x in _segni:
			var lx: float = x - global_position.x
			draw_rect(Rect2(lx - 11.0, y - 4.0, 22.0, 4.0), Color(1.0, 0.45, 0.25, 0.35 + 0.5 * clampf(_tempo / 0.8, 0.0, 1.0)))
			draw_line(Vector2(lx, y - 6.0), Vector2(lx, y - 40.0), Color(1.0, 0.6, 0.35, 0.25), 1.0)


## Penna di ferro: cade dritta sul suo segno, ferisce solo cadendo, poi resta piantata un momento.
class Penna extends "res://scripts/proiettile_nemico.gd":
	var x_segno := 0.0
	var suolo := 0.0
	var piantata := false
	var _s: Sprite2D

	func _ready() -> void:
		aspetto = "sasso"
		durata = 5.0
		danno = 16.0
		velocita = Vector2(0, 19.0 * 29.0)
		super._ready()
		add_to_group("boss_pezzo")
		_sprite.visible = false
		for f in get_children():
			if f is CollisionShape2D:
				f.shape.radius = 7.0
		_s = Sprite2D.new()
		_s.texture = load("res://assets/e_3_cantiere/gru/penna.png")
		_s.rotation = -PI * 0.5  # la punta, disegnata a sinistra, guarda in basso
		_s.position.y = -14.0
		add_child(_s)

	func _physics_process(delta: float) -> void:
		if piantata:
			durata -= delta
			_s.modulate.a = clampf(durata / 0.3, 0.0, 1.0)
			if durata <= 0.0:
				queue_free()
			return
		super._physics_process(delta)
		if global_position.y >= suolo - 4.0:
			_pianta()

	func _draw() -> void:
		if not piantata:
			draw_line(Vector2(0, -32), Vector2(0, -74), Color(1.0, 0.8, 0.6, 0.35), 2.0)

	func _su_corpo(corpo: Node) -> void:
		if piantata:
			return
		if corpo.is_in_group("giocatrice"):
			super._su_corpo(corpo)
		elif global_position.y > suolo - 20.0:
			_pianta()

	func _pianta() -> void:
		if piantata:
			return
		piantata = true
		global_position.y = suolo + 2.0
		durata = 0.9
		queue_redraw()
		Suoni.suona("tintinnio", -14.0, 1.3)
		Effetti.scintille(get_parent(), global_position, Color(1.0, 0.8, 0.5))


class Bersaglio extends Area2D:
	var boss: Node
	var attivo := true
	var parte := "corpo"

	func _ready() -> void:
		add_to_group("bersaglio")

	func colpisci(danno: int) -> void:
		boss.ferisci(danno, parte)

	func urto(danno: int) -> void:
		boss.ferisci(danno, parte)
