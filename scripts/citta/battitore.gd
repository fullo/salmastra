extends Node2D
## Il Battitore d'Ore: boss intermedio del livello 1 del bioma E («I Tetti Sepolti»), una fase.
## La statua di bronzo che suonava le ore scorre su una rotaia; la campana pende al centro della cella.
##   Martello: si avvicina, alza il martello (preavviso, con il segno a terra dove cadrà) e lo abbatte; ne parte
##     un'onda di pietre da saltare. Il martello resta piantato e gli sportelli sul petto si aprono: il quadrante
##     acceso è il punto debole. È alto: si colpisce saltando, in diagonale o salendo sulla testa del martello.
##   Campana: va sotto la campana e la batte. L'onda ad anello si allarga in tutta la sala: si attraversa a sfera.
##   Carica (sotto metà vita): le ruote stridono, poi attraversa la sala. Si attraversa a sfera o si salta.
## Il bronzo para tutto. A ogni apertura il quadrante regge al più DANNO_PER_VOLTA.

signal sconfitta

const U := 29.0
const CARTELLA := "res://assets/e_1_citta/battitore/"
const Proiettile := preload("res://scripts/proiettile_nemico.gd")
const VITA := 140
const DANNO_PER_VOLTA := 30
const TIRO := 96.0  # quanto davanti a sé cade il martello, in pixel
const TESTA := Vector2(62, -140)  # testa del martello alzato: dietro la spalla
const SEQUENZA := ["martello", "campana", "martello", "martello", "campana"]
const SEQUENZA_FURIA := ["martello", "carica", "campana", "martello", "carica"]

var nome_boss := "Il Battitore d'Ore"
var x_sinistra := 0.0  # bordi dell'arena (pixel del livello)
var x_destra := 0.0
var vita := VITA
var vita_max := VITA
var stato := "dorme"
var durezza := 1.0  # quota di danno dei suoi colpi (vedi giocatrice.gd): deve costare una vita al giocatore medio
var furia := false

var _sprite: AnimatedSprite2D
var _corazza: Area2D
var _quadrante: Area2D
var _gradino: StaticBody2D
var _campana: Sprite2D
var _urto_tex: Texture2D
var _nives: Node2D
var _t := 0.0
var _t_stato := 0.0
var _mossa := 0
var _colpi := 0
var _verso := -1.0  # -1 guarda a sinistra, come le tavole
var _meta_x := 0.0
var _danno_volta := 0
var _lampo := 0.0
var _preso := false
var _dondolo := 0.0
var _t_urto := 9.0
var _urto_x := 0.0
var _vinta := false
var _onde_partite := true


class Zona extends Area2D:
	var boss: Node
	var nome := ""
	var attivo := false  # le mine non scoppiano da sole contro il boss: le fa scoppiare la miccia

	func _ready() -> void:
		add_to_group("bersaglio")
		add_to_group("boss_pezzo")

	func colpisci(d: int) -> void:
		boss.colpo(nome, d)


## L'onda della campana: un anello che si allarga. Ferisce chi non è a sfera quando le passa addosso.
class Anello extends Node2D:
	const VELOCITA := 8.5 * 29.0
	var raggio := 24.0
	var _fatto := false

	func _ready() -> void:
		add_to_group("onda_campana")
		z_index = 2

	func _physics_process(delta: float) -> void:
		delta = Partita.passo(delta)
		raggio += VELOCITA * delta
		queue_redraw()
		if raggio > 26.0 * 29.0:
			queue_free()
			return
		var n := get_tree().get_first_node_in_group("giocatrice") as Node2D
		if n == null or _fatto:
			return
		var alta := 32.0 if n.raccolta or n.accovacciata else 56.0
		var d := (n.global_position + Vector2(0, -alta * 0.5)).distance_to(global_position)
		if absf(d - raggio) < 13.0:
			_fatto = true  # un anello colpisce o passa una volta sola
			if n.raccolta:
				Suoni.suona("parata", -10.0, 1.6)
				Effetti.scintille(get_parent(), n.global_position + Vector2(0, -16), Color(1.0, 0.85, 0.5))
			else:
				n.ferisci(12.0, global_position)

	func _draw() -> void:
		var a := clampf((26.0 * 29.0 - raggio) / 200.0, 0.0, 1.0)
		draw_arc(Vector2.ZERO, raggio, 0, TAU, 96, Color(0.85, 0.35, 0.12, 0.8 * a), 11.0)
		draw_arc(Vector2.ZERO, raggio, 0, TAU, 96, Color(1.0, 0.72, 0.35, a), 6.0)
		draw_arc(Vector2.ZERO, raggio, 0, TAU, 96, Color(1.0, 0.97, 0.8, a), 2.0)


func _ready() -> void:
	add_to_group("boss")
	vita_max = Partita.vita_mostro(vita_max)
	vita = vita_max
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + "animazioni.json"))
	_urto_tex = load(CARTELLA + "urto.png")
	_sprite = AnimatedSprite2D.new()
	_sprite.speed_scale = Partita.ritmo
	var sf := SpriteFrames.new()
	for anim in man["animations"]:
		var a: Dictionary = man["animations"][anim]
		sf.add_animation(anim)
		for i in int(a["frames"]):
			var at := AtlasTexture.new()
			at.atlas = load(CARTELLA + a["file"])
			at.region = Rect2(i * man["frame_w"], 0, man["frame_w"], man["frame_h"])
			sf.add_frame(anim, at)
	_sprite.sprite_frames = sf
	_sprite.offset.y = -float(man["frame_h"]) * 0.5 + 1.0
	add_child(_sprite)
	_campana = Sprite2D.new()
	_campana.texture = load(CARTELLA + "campana_bronzo.png")
	_campana.hframes = 2
	_campana.offset.y = _campana.texture.get_height() * 0.5
	_campana.position = Vector2((x_sinistra + x_destra) * 0.5, position.y - 158.0 - _campana.texture.get_height())
	_campana.z_index = -1
	get_parent().add_child.call_deferred(_campana)
	tree_exiting.connect(_campana.queue_free)
	_corazza = _zona(Vector2(60, 124), "corazza")
	Sagoma.segui(_corazza, _sprite, func(): return scoperto())
	_quadrante = _zona(Vector2(44, 46), "quadrante")
	# il martello piantato fa da gradino: da lì si spara dritto nel quadrante
	_gradino = StaticBody2D.new()
	_gradino.collision_layer = 0
	_gradino.collision_mask = 0
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(46, 10)
	f.shape = r
	f.one_way_collision = true
	_gradino.add_child(f)
	add_child(_gradino)
	_posa("scorre", 0)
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


func _posa(anim: String, i: int) -> void:
	_sprite.animation = anim
	_sprite.frame = i
	_sprite.flip_h = _verso > 0.0


func scoperto() -> bool:
	return stato == "piantato"


## Coordinate per la posa verso sinistra: x positiva = davanti.
func _punto(x: float, y: float) -> Vector2:
	return Vector2(x * _verso, y)


func _aggiorna_zone() -> void:
	var aperto := scoperto()
	_quadrante.position = _punto(24, -80)
	_quadrante.set_deferred("monitorable", aperto)
	_corazza.position = _punto(-14 if aperto else 0, -62)
	_corazza.set_deferred("monitorable", not _vinta)
	_gradino.position = _punto(TIRO - 4.0, -38)
	_gradino.set_deferred("collision_layer", 8 if aperto else 0)


# --- Andamento ------------------------------------------------------------------------------------

func sveglia() -> void:
	if stato == "dorme":
		_cambia("risveglio")
		Suoni.suona("campana_ore", -2.0)
		Suoni.suona("caldaia", -6.0, 0.6)
		Effetti.scuoti(0.4)


func _cambia(s: String) -> void:
	stato = s
	_t_stato = 0.0
	_colpi = 0
	_preso = false


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_t += delta
	_t_urto += delta
	_dondolo = maxf(_dondolo - delta * 0.5, 0.0)
	_campana.rotation = sin(_t * 7.0) * 0.12 * _dondolo
	queue_redraw()
	if _vinta:
		return
	_t_stato += delta
	_lampo -= delta
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		if _nives == null:
			return
	match stato:
		"risveglio":
			_posa("scorre", int(_t * 6.0) % 2)
			if _t_stato > 1.2:
				_scegli()
		"attesa":
			_guarda()
			_posa("scorre", 2)
			if _t_stato > (0.35 if furia else 0.6):
				_scegli()
		"avvicina":
			_avvicina(delta)
		"alza":
			_alza()
		"piantato":
			_piantato()
		"alla_campana":
			_alla_campana(delta)
		"rintocco":
			_rintocco()
		"stride":
			_stride()
		"carica":
			_carica(delta)
	_aggiorna_zone()
	_sprite.modulate = Color(1.9, 1.7, 1.5) if _lampo > 0.0 else Color.WHITE


func _guarda() -> void:
	_verso = 1.0 if _nives.global_position.x > position.x else -1.0


func _scegli() -> void:
	var s: Array = SEQUENZA_FURIA if furia else SEQUENZA
	var m: String = s[_mossa % s.size()]
	_mossa += 1
	_guarda()
	_cambia({"martello": "avvicina", "campana": "alla_campana", "carica": "stride"}[m])
	if m == "carica":
		Suoni.suona("frenata", -4.0, 0.7)


## Scorre sulla rotaia verso `x`; ritorna true quando è arrivato.
func _scorre(x: float, velocita: float, delta: float) -> bool:
	x = clampf(x, x_sinistra + 1.9 * U, x_destra - 1.9 * U)
	var prima := position.x
	position.x = move_toward(position.x, x, velocita * delta)
	_posa("scorre", int(_t * 10.0) % 6)
	if absf(position.x - prima) > 0.1:
		_tocca(10.0)
		if int(_t * 5.0) != int((_t - delta) * 5.0):
			Suoni.suona("ruota", -14.0, 0.7)
	return absf(position.x - x) < 0.5


## Il carrello in movimento ferisce chi gli sta davanti in piedi.
func _tocca(danno: float) -> void:
	var d := _nives.global_position - position
	if absf(d.x) < 38.0 and d.y > -120.0 and not _nives.raccolta and Sagoma.tocca(self, _nives):
		_nives.ferisci(danno, position)


func _avvicina(delta: float) -> void:
	_guarda()
	var arrivato := _scorre(_nives.global_position.x - _verso * TIRO, (6.0 if furia else 4.6) * U, delta)
	if arrivato or _t_stato > 1.8:
		_cambia("alza")
		Suoni.suona("carica_molla", -4.0, 0.7)


func _alza() -> void:
	var preavviso := 0.75 if furia else 0.95
	if _t_stato < preavviso:
		_posa("martello", 0)
		_sprite.position.x = roundf(sin(_t * 55.0) * 1.3) if _t_stato > preavviso * 0.4 else 0.0
		return
	_sprite.position.x = 0.0
	if _t_stato < preavviso + 0.09:
		_posa("martello", 1)
		return
	_posa("martello", 2)
	_urto_x = position.x + _verso * TIRO
	_t_urto = 0.0
	Suoni.suona("martello", 0.0)
	Effetti.scuoti(0.9)
	Effetti.polvere(get_parent(), Vector2(_urto_x, position.y))
	var d := _nives.global_position - Vector2(_urto_x, position.y)
	if absf(d.x) < 40.0 and d.y > -70.0:
		_nives.ferisci(18.0, position)
	_onde_partite = false
	_danno_volta = 0
	_cambia("piantato")


## Le pietre partono un attimo dopo il colpo: il tempo di vederle e saltare.
func _onde() -> void:
	_onde_partite = true
	for lato in ([1.0, -1.0] if furia else [_verso]):
		var p := Proiettile.new()
		p.aspetto = "onda"
		p.raso_terra = true
		p.velocita = Vector2(lato * 6.5 * U, 0)
		p.danno = 10.0
		p.position = Vector2(_urto_x + lato * 34.0, position.y)
		get_parent().add_child(p)


func _piantato() -> void:
	if not _onde_partite and _t_stato > 0.25:
		_onde()
	_posa("martello", 2 if _t_stato < 0.15 else 3 + int(_t * 5.0) % 3)
	# negli ultimi istanti il martello trema: sta per liberarsi
	var durata := 2.7 if furia else 3.3
	_sprite.position.x = roundf(sin(_t * 60.0) * 1.2) if _t_stato > durata - 0.4 else 0.0
	if _t_stato > durata or _danno_volta >= DANNO_PER_VOLTA and _t_stato > 0.8:
		_sprite.position.x = 0.0
		Suoni.suona("ferraglia", -6.0, 0.8)
		_cambia("attesa")


func _alla_campana(delta: float) -> void:
	# si mette in modo che la testa del martello arrivi al bordo della campana
	var centro := _campana.position.x
	var lato := 1.0 if position.x > centro else -1.0
	_verso = lato  # la testa del martello sta dietro la spalla: dà le spalle alla campana
	if _scorre(centro + lato * (TESTA.x + 30.0), 6.0 * U, delta):
		_cambia("rintocco")
		Suoni.suona("carica_molla", -4.0, 0.9)


func _rintocco() -> void:
	var rintocchi := 2 if furia else 1
	var ritmo := 1.15
	var preavviso := 0.9
	var k := _t_stato - _colpi * ritmo
	if _colpi < rintocchi:
		_posa("campana", 0 if k < preavviso * 0.5 else (1 if k < preavviso * 0.8 else 3))
		if k >= preavviso:
			_colpi += 1
			_dondolo = 1.0
			Suoni.suona("campana_ore", 0.0)
			Suoni.suona("onda_campana", -6.0)
			Effetti.scuoti(0.6)
			var a := Anello.new()
			a.position = _campana.position + Vector2(0, _campana.texture.get_height() * 0.6)
			get_parent().add_child(a)
	else:
		_posa("campana", 2)
		if _t_stato > (_colpi - 1) * ritmo + preavviso + 0.7:
			_cambia("attesa")


func _stride() -> void:
	_posa("scorre", int(_t * 18.0) % 6)
	_sprite.position.x = roundf(sin(_t * 70.0) * 1.6)
	if _t_stato < 0.55:
		_guarda()
	if fmod(_t_stato, 0.1) < 0.017:
		Effetti.scintille(get_parent(), position + _punto(-34, -6), Color(1.0, 0.7, 0.3))
	if _t_stato > 0.8:
		_sprite.position.x = 0.0
		_meta_x = x_destra - 1.9 * U if _verso > 0.0 else x_sinistra + 1.9 * U
		_cambia("carica")
		Suoni.suona("carrello", -2.0, 1.2)


func _carica(delta: float) -> void:
	if _scorre(_meta_x, 11.0 * U, delta):
		Effetti.scuoti(0.6)
		Suoni.suona("schianto", -4.0)
		_cambia("attesa")
		_t_stato = -0.5  # l'urto contro il muro lo rallenta un attimo


# --- Danni --------------------------------------------------------------------------------------------

func colpo(zona: String, d: int) -> void:
	if _vinta or stato in ["dorme", "risveglio"]:
		return
	if zona == "quadrante" and scoperto() and _danno_volta < DANNO_PER_VOLTA:
		_ferisci(mini(d, DANNO_PER_VOLTA - _danno_volta))
		return
	Suoni.suona("parata", -10.0, 0.7)


func _ferisci(d: int) -> void:
	vita -= d
	_danno_volta += d
	_lampo = 0.07
	Suoni.suona("colpo_boss", -8.0, 1.1)
	if vita <= vita_max / 2 and not furia:
		furia = true
		_mossa = 0
	if vita <= 0:
		_sconfitta()


func _sconfitta() -> void:
	vita = 0
	_vinta = true
	stato = "sconfitta"
	_aggiorna_zone()
	for z in get_tree().get_nodes_in_group("proiettile_nemico") + get_tree().get_nodes_in_group("onda_campana"):
		z.queue_free()
	Partita.punti(Partita.vale(20000))
	Effetti.scuoti(1.0)
	Suoni.suona("esplosione")
	Effetti.esplosione(get_parent(), global_position + _punto(16, -80), Color(1.0, 0.6, 0.25), 1.1, "boss_grande")
	_sprite.modulate = Color.WHITE
	_sprite.position.x = 0.0
	for i in 4:
		_posa("sconfitta", i)
		if i == 2:
			Suoni.suona("ferraglia", 0.0, 0.7)
		await get_tree().create_timer(0.45).timeout
		if not is_inside_tree():
			return
	# l'ultima ora: la campana si stacca e si crepa sul pavimento
	var giu := position.y - _campana.texture.get_height() + 4.0
	var t := create_tween()
	t.tween_property(_campana, "position:y", giu, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	if not is_inside_tree():
		return
	_campana.frame = 1
	_campana.rotation = 0.0
	_dondolo = 0.0
	Suoni.suona("campana_ore", 0.0, 0.8)
	Suoni.suona("schianto")
	Effetti.scuoti(1.2)
	Effetti.polvere(get_parent(), Vector2(_campana.position.x, position.y))
	sconfitta.emit()


# --- Disegno --------------------------------------------------------------------------------------------

func _draw() -> void:
	# la rotaia
	var a := to_local(Vector2(x_sinistra, position.y)).x
	var b := to_local(Vector2(x_destra, position.y)).x
	draw_rect(Rect2(a, 0, b - a, 4), Color(0.2, 0.15, 0.19))
	draw_rect(Rect2(a, 0, b - a, 1), Color(0.55, 0.47, 0.5))
	# la catena della campana
	if not _vinta:
		var c := to_local(_campana.position)
		draw_line(c + Vector2(0, -160), c + Vector2(0, 4), Color(0.2, 0.15, 0.19), 5.0)
	if _t_urto < 0.45:
		var w := _urto_tex.get_width() / 3.0
		var h := float(_urto_tex.get_height())
		draw_texture_rect_region(_urto_tex, Rect2(to_local(Vector2(_urto_x, position.y)) + Vector2(-w * 0.5, -h + 4), Vector2(w, h)), Rect2(mini(int(_t_urto * 7.0), 2) * w, 0, w, h))
	if stato == "alza":
		# il segno a terra dove cadrà il martello
		var k := clampf(_t_stato / 0.95, 0.0, 1.0)
		draw_set_transform(_punto(TIRO, 1), 0.0, Vector2(1.0, 0.26))
		draw_circle(Vector2.ZERO, 40.0, Color(0.3, 0.05, 0.12, 0.2 + 0.3 * k))
		draw_arc(Vector2.ZERO, 52.0 - 12.0 * k, 0, TAU, 28, Color(0.85, 0.15, 0.2, 0.5 + 0.5 * k), 4.0)
		draw_set_transform(Vector2.ZERO)
	if stato == "rintocco" and _colpi == 0:
		var p := to_local(_campana.position) + Vector2(0, _campana.texture.get_height() * 0.6)
		draw_arc(p, 74.0 - 50.0 * clampf(_t_stato / 0.9, 0.0, 1.0), 0, TAU, 32, Color(1.0, 0.75, 0.4, 0.8), 3.0)
	if scoperto():  # anello sul quadrante: il punto debole è scoperto
		var k := fmod(_t * 1.6, 1.0)
		draw_arc(_punto(14, -78), 16.0 + 12.0 * k, 0, TAU, 24, Color(1.0, 0.9, 0.55, 0.9 * (1.0 - k)), 2.0)
