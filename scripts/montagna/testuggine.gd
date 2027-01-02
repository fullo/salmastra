extends Node2D
## La Testuggine della Frana: boss intermedio del livello 1 del bioma B («I Tornanti»), una fase.
## L'arena è una lastra di roccia che sale verso destra: la Testuggine sta in alto e tutto ciò che
## lancia rotola a valle verso Nives.
##   Scuote il guscio: i massi in cima cadono e rotolano giù per la lastra (si saltano o si spaccano).
##   Ghiaia: apre la bocca e sputa un ventaglio di sassi a parabola.
##   Macina: si chiude nel guscio e scende rotolando; chi resta a terra viene travolto (anche a
##     sfera): ci si mette al riparo sul cornicione a sinistra. Contro la parete si ribalta e
##     per qualche secondo mostra la pancia col cuore di cristallo: il punto debole (danno triplo).
##     Poi si rimette in piedi e risale piano.
## La testa prende danno quando è fuori; il guscio para tutto.

signal sconfitta

const U := 29.0
const Masso := preload("res://scripts/montagna/masso.gd")
const Costone := preload("res://scripts/montagna/costone.gd")
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
const VITA := 110
const RAGGIO_MACINA := 1.9 * U
const DANNO_PER_VOLTA := 20
const RAFFICA := 1.0  # fra una manciata di ghiaia e la successiva: la prima è già ricaduta

var nome_boss := "La Testuggine della Frana"
var livello: Node
var x_sinistra := 0.0  # bordi dell'arena (pixel)
var x_destra := 0.0
var _scorta_testa := 0.0
var _danno_ribaltata := 0
var x_casa := 0.0  # dove sta in attesa, in alto a destra
var vita := VITA
var vita_max := VITA
var stato := "dorme"
var durezza := 1.1  # quota di danno dei suoi colpi (vedi giocatrice.gd): deve costare una vita al giocatore medio
var furia := false

var _sprite: AnimatedSprite2D
var _testa: Area2D
var _cuore: Area2D
var _corpo: Area2D
var _misura_corpo: RectangleShape2D
var _nives: Node2D
var _t_stato := 0.0
var _mossa := 0
var _vx := 0.0
var _colpi_fatti := 0
var _vinta := false
var _risalite := 0  # una volta rotola, una volta cammina
const PASSO_RISALITA := 3.0 * U


func _ready() -> void:
	add_to_group("boss")
	vita_max = Partita.vita_mostro(vita_max)
	vita = vita_max
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/b_1_montagna/testuggine/animazioni.json"))
	var d: Dictionary = man["testuggine"]
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim in d["animations"]:
		var a: Dictionary = d["animations"][anim]
		if anim in ["ghiaia", "polvere"]:
			continue
		var tex: Texture2D = load("res://assets/b_1_montagna/" + a["file"])
		sf.add_animation(anim)
		sf.set_animation_speed(anim, a["fps"])
		sf.set_animation_loop(anim, a["loop"])
		for i in int(a["frames"]):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * a["frame_w"], 0, a["frame_w"], a["frame_h"])
			sf.add_frame(anim, at)
	# si abbassa nel guscio e si rialza con le pose del risveglio, tutte con le zampe a terra: quella della tavola
	# «chiusura» ha una zampa alzata e, tenuta ferma fra un rotolamento e l'altro, sembrava una scivolata
	for mossa in [["abbassa", [4, 3, 2], 8.0], ["alza", [2, 3, 4], 5.0]]:
		sf.add_animation(mossa[0])
		sf.set_animation_speed(mossa[0], mossa[2])
		sf.set_animation_loop(mossa[0], false)
		for i in mossa[1]:
			sf.add_frame(mossa[0], sf.get_frame_texture("risveglio", i))
	_sprite = AnimatedSprite2D.new()
	_sprite.speed_scale = Partita.ritmo
	_sprite.sprite_frames = sf
	_sprite.position.y = -float(d["frame_h"]) * 0.5 + 2.0
	add_child(_sprite)
	Passo.lega(_sprite, "testuggine")
	_testa = _zona(Vector2(30, 26), Vector2(-56, -52), "testa")
	_cuore = _zona(Vector2(56, 34), Vector2(0, -40), "cuore")
	_corpo = _zona(Vector2(110, 64), Vector2(4, -36), "guscio")
	_corpo.collision_mask = 2
	_misura_corpo = (_corpo.get_child(0) as CollisionShape2D).shape
	_corpo.body_entered.connect(_tocca)
	Sagoma.segui(_corpo, _sprite, func(): return _testa.monitorable or _cuore.monitorable)
	_sprite.play("risveglio")
	_sprite.pause()
	_sprite.frame = 0
	_aggiorna_zone()


func _zona(misura: Vector2, pos: Vector2, nome: String) -> Area2D:
	var a := _Zona.new()
	a.boss = self
	a.nome = nome
	a.collision_layer = 4
	a.collision_mask = 0
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = misura
	f.shape = r
	a.add_child(f)
	a.position = pos
	add_child(a)
	return a


class _Zona extends Area2D:
	var boss: Node
	var nome := ""
	func _ready() -> void:
		add_to_group("bersaglio")
		add_to_group("boss_pezzo")
	func colpisci(d: int) -> void:
		boss.colpo(nome, d)
	func urto(d: int) -> void:
		boss.colpo(nome, d)


func _anima(nome: String) -> void:
	_sprite.play(nome)


# --- Andamento ------------------------------------------------------------------------

func sveglia() -> void:
	if stato != "dorme":
		return
	_cambia("risveglio")
	_anima("risveglio")
	Effetti.scuoti(0.6)
	Suoni.suona("ruggito", -2.0, 0.6)


func _cambia(s: String) -> void:
	stato = s
	if s == "ribaltata":
		_danno_ribaltata = 0
	_t_stato = 0.0
	_aggiorna_zone()


func _aggiorna_zone() -> void:
	var testa_fuori := stato in ["attesa", "scuote", "ghiaia", "risale"]
	_testa.set_deferred("monitorable", testa_fuori)
	_cuore.set_deferred("monitorable", stato == "ribaltata")
	# ribaltata, il guscio sta sotto: i colpi arrivano dritti al cuore
	_corpo.set_deferred("monitorable", not stato in ["sconfitta", "ribaltata"])
	var lato := 1.0 if _sprite.flip_h else -1.0
	_testa.position = Vector2(56.0 * lato, -52)
	if stato in ["chiusura", "rotola", "ribalta", "torna"]:
		_corpo.position = Vector2(6.0 * lato, -RAGGIO_MACINA)  # il guscio tondo, non la polvere che si lascia dietro
		_misura_corpo.size.x = 96.0
	else:
		_misura_corpo.size.x = 110.0
		_corpo.position = Vector2(-4.0 * lato, -36)


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	if _vinta:
		return
	_t_stato += delta
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
	_segui_suolo()
	match stato:
		"dorme":
			pass
		"risveglio":
			if not _sprite.is_playing():
				_cambia("attesa")
				_anima("attesa")
		"attesa":
			_guarda_nives()
			if _t_stato > (0.7 if furia else 1.0):
				_prossima_mossa()
		"scuote":
			if _sprite.frame >= 4 and _colpi_fatti == 0:
				_colpi_fatti = 1
				_massi()
			if not _sprite.is_playing():
				_cambia("attesa")
				_anima("attesa")
		"ghiaia":
			if _t_stato > 0.45 and _colpi_fatti < (3 if furia else 2) and _t_stato > 0.45 + _colpi_fatti * RAFFICA:
				_colpi_fatti += 1
				_ghiaia()
			if _t_stato > 0.6 + (3 if furia else 2) * RAFFICA:
				_cambia("attesa")
				_anima("attesa")
		"chiusura":
			if _t_stato > 0.5:
				_cambia("rotola")
				_anima("rotola")
				_vx = -3.0 * U
				Suoni.suona("carica", -2.0, 0.6)
		"rotola":
			_vx = maxf(_vx - 11.0 * U * delta, -14.0 * U)
			position.x += _vx * delta
			_sprite.speed_scale = Partita.ritmo * clampf(absf(_vx) / (6.0 * U), 0.6, 2.0)
			if position.x <= x_sinistra + RAGGIO_MACINA + 4.0:
				position.x = x_sinistra + RAGGIO_MACINA + 4.0
				_sprite.speed_scale = Partita.ritmo
				_cambia("ribalta")
				_anima("ribalta")
				Effetti.scuoti(0.9)
				Suoni.suona("schianto", 0.0, 0.7)
				# l'urto fa cadere qualche sasso dal costone
				for i in 2:
					_sasso_dall_alto(x_sinistra + (3.0 + i * 4.0) * U)
		"ribalta":
			if _t_stato > 0.35:
				_cambia("ribaltata")
				_anima("ribaltata")
		"ribaltata":
			# il cuore regge al più DANNO_PER_VOLTA a ogni ribaltata, poi si richiude
			if _t_stato > (2.6 if furia else 3.4):
				# risale una volta rotolando e una camminando: a piedi è più lenta e lascia la testa fuori dal guscio
				_risalite += 1
				_sprite.flip_h = true
				if _risalite % 2 == 1:
					_cambia("torna")
					_anima("abbassa")
				else:
					_cambia("risale")
					_anima("alza")
				_aggiorna_zone()
		"torna":
			if _t_stato > 1.0:
				if _sprite.animation != "rotola":
					_anima("rotola")
				position.x += 6.0 * U * delta
				if position.x >= x_casa:
					position.x = x_casa
					_cambia("rialza")
					_anima("alza")
		"risale":
			if _sprite.animation == "alza" and _sprite.is_playing():
				pass
			else:
				if _sprite.animation != "cammina":
					_anima("cammina")
				position.x += PASSO_RISALITA * delta
				if position.x >= x_casa:
					position.x = x_casa
					_cambia("rialza")  # lo stesso respiro di quando arriva rotolando, poi si volta
					_anima("attesa")
		"rialza":
			if _t_stato > 1.0:
				_sprite.flip_h = false
				_cambia("attesa")
				_anima("attesa")
	_aggiorna_zone()
	for b in _corpo.get_overlapping_bodies():
		_tocca(b)


func _segui_suolo() -> void:
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -3.0 * U), global_position + Vector2(0, 3.0 * U), 1)
	var r := get_world_2d().direct_space_state.intersect_ray(q)
	if not r.is_empty():
		global_position.y = r["position"].y


func _guarda_nives() -> void:
	if _nives:
		_sprite.flip_h = _nives.global_position.x > global_position.x + 20.0


func _prossima_mossa() -> void:
	_colpi_fatti = 0
	# la macina solo se Nives è più in basso a sinistra (dove rotola); altrimenti massi e ghiaia
	var seq := ["scuote", "ghiaia", "macina", "scuote", "macina", "ghiaia"]
	var m: String = seq[_mossa % seq.size()]
	_mossa += 1
	if _sprite.flip_h and m == "macina":
		m = "ghiaia"  # Nives è dietro: non può rotolarle addosso
	match m:
		"scuote":
			_cambia("scuote")
			_anima("scuote")
			Suoni.suona("ruggito", -6.0, 0.8)
		"ghiaia":
			_cambia("ghiaia")
			_anima("attesa")
		"macina":
			_sprite.flip_h = false
			_cambia("chiusura")
			_anima("abbassa")


func _massi() -> void:
	Effetti.scuoti(0.5)
	Suoni.suona("sgretola", -2.0, 0.6)
	var misure := ["grande", "piccolo", "medio"] if furia else ["medio", "piccolo"]
	for i in misure.size():
		var m := Masso.new()
		m.misura = misure[i]
		m.velocita = -(2.0 + i * 1.6) * U
		m.danno = 14.0
		m.position = position + Vector2(-20.0 - i * 18.0, -110.0)
		get_parent().add_child(m)


func _ghiaia() -> void:
	if _nives == null:
		return
	var bocca := global_position + Vector2(56.0 * (1.0 if _sprite.flip_h else -1.0), -58)
	# a parabola: il sasso di mezzo ricade dov'è Nives, gli altri a passi regolari ai lati, e fra due sassi ci si sta
	var volo := 0.95
	var g := 14.0 * U
	var d := _nives.global_position + Vector2(0, -0.8 * U) - bocca
	var n := 5
	for i in n:
		var p := ProiettileNemico.new()
		p.aspetto = "sasso"
		p.velocita = Vector2((d.x + (i - (n - 1) * 0.5) * 2.4 * U) / volo, d.y / volo - g * volo * 0.5)
		p.gravita = g
		p.danno = 5.0
		p.position = bocca - get_parent().global_position
		get_parent().add_child(p)
	Suoni.suona("sputo" if ResourceLoader.exists("res://assets/suoni/sputo.wav") else "sparo_nemico", -4.0, 0.7)


## Un sasso del costone, annunciato dalla sua ombra.
func _sasso_dall_alto(x: float) -> void:
	var c := Costone.new()
	c.livello = get_parent()
	c.una_volta = true
	c.scarto = c.periodo - 0.5  # mezzo secondo di sola ombra, poi cade
	c.position = Vector2(x, global_position.y - 11.0 * U) - get_parent().global_position
	get_parent().add_child(c)


# --- Danni ------------------------------------------------------------------------------

func _tocca(b: Node) -> void:
	if stato in ["dorme", "sconfitta"] or not b.is_in_group("giocatrice") or not Sagoma.tocca(self, b, _corpo):
		return
	if stato == "rotola":
		b.ferisci(32.0, global_position + Vector2(0, -RAGGIO_MACINA))  # la macina travolge anche a sfera
	elif stato != "ribaltata":
		if b.get("raccolta"):
			b.ferisci(14.0, global_position + Vector2(0, -1.5 * U))
		else:
			b.tocca_nemico(_corpo_finto())


func _corpo_finto() -> Node2D:
	_corpo.set("danno_contatto", 16.0)
	return _corpo


func colpo(zona: String, d: int) -> void:
	if stato in ["dorme", "risveglio", "sconfitta"] or _vinta:
		return
	match zona:
		"cuore":
			if stato == "ribaltata" and _danno_ribaltata < DANNO_PER_VOLTA:
				var quanto := mini(d, DANNO_PER_VOLTA - _danno_ribaltata)
				_danno_ribaltata += quanto
				_ferisci(quanto)
				if _danno_ribaltata >= DANNO_PER_VOLTA:
					_t_stato = maxf(_t_stato, (2.6 if furia else 3.4) - 0.5)  # mezzo secondo e si rialza
				return
		"testa":
			if stato in ["attesa", "scuote", "ghiaia", "risale"]:
				# la testa coriacea regge: un terzo del danno, il cuore resta il punto debole
				_scorta_testa += d / 3.0
				if _scorta_testa >= 1.0:
					_ferisci(int(_scorta_testa))
					_scorta_testa -= int(_scorta_testa)
				else:
					Suoni.suona("colpo_boss", -14.0, 1.2)
				return
	Suoni.suona("parata", -8.0, 0.8)


func _ferisci(d: int) -> void:
	vita -= d
	Suoni.suona("colpo_boss", -6.0)
	_sprite.modulate = Color(2.0, 1.8, 1.9)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)
	if not furia and vita <= vita_max / 2:
		furia = true
	if vita <= 0:
		_sconfitta()


func _sconfitta() -> void:
	vita = 0
	_vinta = true
	_cambia("sconfitta")
	_anima("sconfitta")
	Partita.punti(Partita.vale(20000))
	Effetti.scuoti(1.2)
	Suoni.suona("esplosione")
	for n in get_tree().get_nodes_in_group("masso"):
		n.queue_free()
	await _sprite.animation_finished
	sconfitta.emit()
