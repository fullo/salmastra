extends Node2D
## Il Formicaleone: boss intermedio del livello 1 del bioma D («Le Dune Lucide»), una fase.
## Vive in fondo a un imbuto di sabbia che trascina Nives verso il centro.
##   Lancio: zolle di sabbia ad arco; un segno a terra mostra dove cadrà ognuna.
##   Scatto: le mandibole si spalancano e tremano (preavviso), poi si lancia fuori lungo il pendio verso
##     dove si trova Nives. Si schiva saltandolo. A vuoto resta disteso, la sabbia si ferma e la sacca
##     d'ambra dietro la testa è scoperta: è il momento di colpirla.
## La corazza para tutto. Da interrato la sacca incassa un terzo; a ogni uscita regge al più DANNO_PER_VOLTA.

signal sconfitta

const U := 29.0
const CARTELLA := "res://assets/d_1_deserto/formicaleone/"
const VITA := 150
const DANNO_PER_VOLTA := 30
const TRAZIONE := 8.5 * U  # accelerazione verso il centro
const VELOCITA_SCATTO := 15.0 * U
const TEMPO_ZOLLA := 1.05
const SEQUENZA := ["lancio", "scatto", "lancio", "scatto", "scatto"]

var nome_boss := "Il Formicaleone"
var x_sinistra := 0.0  # bordi dell'arena (pixel del livello)
var x_destra := 0.0
var raffiche: Node
var vita := VITA
var vita_max := VITA
var stato := "dorme"
var durezza := 1.25  # quota di danno dei suoi colpi (vedi giocatrice.gd): deve costare una vita al giocatore medio
var furia := false

var _sprite: AnimatedSprite2D
var _corazza: Area2D
var _sacca: Area2D
var _nives: Node2D
var _tana := Vector2.ZERO
var _t := 0.0
var _t_stato := 0.0
var _mossa := 0
var _fatte := 0
var _verso := -1.0
var _meta_x := 0.0
var _danno_volta := 0
var _scorta := 0.0
var _lampo := 0.0
var _morso := false
var _vinta := false


class Zona extends Area2D:
	var boss: Node
	var nome := ""
	var attivo := false  # le mine non scoppiano da sole contro il boss: le fa scoppiare la miccia

	func _ready() -> void:
		add_to_group("bersaglio")
		add_to_group("boss_pezzo")

	func colpisci(d: int) -> void:
		boss.colpo(nome, d)


## Zolla di sabbia lanciata ad arco: `segno` è dove cadrà.
class Zolla extends Node2D:
	var segno := Vector2.ZERO
	var vel := Vector2.ZERO
	var gravita := 26.0 * 29.0
	var _t := 0.0
	var _tex: Texture2D
	var _spruzzo: Texture2D  # tenuta qui: caricata dentro _draw si disegnerebbe bianca
	var _scoppio := -1.0

	func _ready() -> void:
		add_to_group("proiettile_nemico")
		z_index = 2
		_tex = load(CARTELLA + "zolla.png")
		_spruzzo = load(CARTELLA + "spruzzo.png")
		var d := segno - global_position
		vel = Vector2(d.x / TEMPO_ZOLLA, d.y / TEMPO_ZOLLA - gravita * TEMPO_ZOLLA * 0.5)

	func _physics_process(delta: float) -> void:
		delta = Partita.passo(delta)
		queue_redraw()
		if _scoppio >= 0.0:
			_scoppio += delta
			if _scoppio > 0.4:
				queue_free()
			return
		_t += delta
		vel.y += gravita * delta
		global_position += vel * delta
		var n := get_tree().get_first_node_in_group("giocatrice") as Node2D
		var alta := 32.0 if n.raccolta or n.accovacciata else 56.0
		var p := n.global_position + Vector2(0, -alta * 0.5)
		if absf(p.x - global_position.x) < 20.0 and absf(p.y - global_position.y) < alta * 0.5 + 8.0:
			n.ferisci(12.0, global_position)
			_cade()
		elif _t >= TEMPO_ZOLLA:
			global_position = segno
			_cade()

	func _cade() -> void:
		_scoppio = 0.0
		Suoni.suona("sabbia", -6.0, 1.2)
		remove_from_group("proiettile_nemico")

	func _draw() -> void:
		if _scoppio >= 0.0:
			var s := _spruzzo
			var w := s.get_width() / 4.0
			draw_texture_rect_region(s, Rect2(-w * 0.5, -s.get_height() + 3, w, s.get_height()), Rect2(mini(int(_scoppio * 10.0), 3) * w, 0, w, s.get_height()))
			return
		# il segno a terra si stringe mentre la zolla scende
		var k := _t / TEMPO_ZOLLA
		var o := to_local(segno)
		draw_set_transform(o, 0.0, Vector2(1.0, 0.3))
		draw_arc(Vector2.ZERO, 30.0 - 14.0 * k, 0, TAU, 24, Color(0.75, 0.12, 0.2, 0.5 + 0.5 * k), 3.0)
		draw_circle(Vector2.ZERO, 12.0, Color(0.3, 0.05, 0.12, 0.25 + 0.35 * k))
		var w := _tex.get_width() / 3.0
		draw_set_transform(Vector2.ZERO, vel.angle(), Vector2.ONE)
		var posa := 0 if absf(vel.y) < 60.0 else 2
		draw_texture_rect_region(_tex, Rect2(-w * 0.6, -_tex.get_height() * 0.5, w, _tex.get_height()), Rect2(posa * w, 0, w, _tex.get_height()))
		draw_set_transform(Vector2.ZERO)


func _ready() -> void:
	add_to_group("boss")
	vita_max = Partita.vita_mostro(vita_max)
	vita = vita_max
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + "animazioni.json"))["formicaleone"]
	_tana = position
	var imbuto := Sprite2D.new()
	imbuto.texture = load(CARTELLA + "imbuto.png")
	imbuto.position = _tana + Vector2(0, -imbuto.texture.get_height() * 0.5 + 12)
	imbuto.z_index = -1
	get_parent().add_child.call_deferred(imbuto)
	tree_exiting.connect(imbuto.queue_free)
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
	_sprite.sprite_frames = Cicli.chiudi(sf)
	_sprite.offset.y = -float(man["frame_h"]) * 0.5 + 4.0
	add_child(_sprite)
	_corazza = _zona(Vector2(96, 44), "corazza")
	_sacca = _zona(Vector2(54, 44), "sacca")
	_posa("emerge", 0)
	_sprite.visible = false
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


func fuori() -> bool:
	return stato in ["scatto", "disteso", "ritorno"]


func scoperto() -> bool:
	return stato == "disteso"


## Tutte le quote dei pezzi sono per la posa verso sinistra; qui si specchiano e seguono il pendio.
func _punto(x: float, y: float) -> Vector2:
	return Vector2(-x * _verso, y).rotated(_sprite.rotation)


func _aggiorna_zone() -> void:
	# disteso, la corazza copre solo la testa: da dietro e dall'alto la sacca si raggiunge anche in diagonale
	var larga := 50.0 if stato == "disteso" else 96.0
	(_corazza.get_child(0) as CollisionShape2D).shape.size.x = larga
	if fuori():
		_sacca.position = _punto(8, -56)
		_corazza.position = _punto(-24 if stato == "disteso" else 6, -30)
	else:
		_sacca.position = _punto(24, -32)
		_corazza.position = _punto(-14, -34)
	var visibile := _sprite.visible and not _vinta
	_sacca.set_deferred("monitorable", visibile and stato != "scatto")
	_corazza.set_deferred("monitorable", visibile)


# --- Andamento ------------------------------------------------------------------------------------

func sveglia() -> void:
	if stato == "dorme":
		_cambia("risveglio")
		_sprite.visible = true
		Suoni.suona("formicaleone_sabbia", 0.0)
		Suoni.suona("ruggito", -5.0, 1.3)
		Effetti.scuoti(0.5)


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
			_posa("emerge", clampi(int(_t_stato * 6.0), 0, 3))
			if _t_stato > 1.2:
				_cambia("attesa")
		"attesa":
			_attesa()
		"lancio":
			_lancio()
		"prepara":
			_prepara()
		"scatto":
			_scatto(delta)
		"disteso":
			_disteso()
		"ritorno":
			_ritorno(delta)
	_trascina()
	_aggiorna_zone()
	_morde()
	_sprite.modulate = Color(1.9, 1.7, 1.5) if _lampo > 0.0 else Color.WHITE
	queue_redraw()


## La sabbia scorre verso la tana finché il Formicaleone è dentro; quando esce si ferma.
func _trascina() -> void:
	if raffiche == null:
		return
	var tira := stato in ["attesa", "lancio"]
	var d := _tana.x - _nives.global_position.x
	raffiche.spinta_extra = signf(d) * TRAZIONE * (1.2 if furia else 1.0) if tira and absf(d) > 0.6 * U and _nives.is_on_floor() else 0.0


func _guarda() -> void:
	_verso = 1.0 if _nives.global_position.x > position.x else -1.0


func _attesa() -> void:
	_guarda()
	_posa("emerge", 2 + int(_t * 3.0) % 2)
	if _t_stato < (0.7 if furia else 1.1):
		return
	var m: String = SEQUENZA[_mossa % SEQUENZA.size()]
	_mossa += 1
	_cambia("lancio" if m == "lancio" else "prepara")
	if m == "scatto":
		Suoni.suona("ruggito", -8.0, 1.6)


func _lancio() -> void:
	var ritmo := 0.62 if furia else 0.75
	var quante := 4 if furia else 3
	var k := fmod(_t_stato, ritmo) / ritmo
	if _fatte < quante:
		_guarda()
		_posa("lancia", clampi(int(k * 5.0), 0, 4))
	if _fatte < quante and _t_stato > _fatte * ritmo + 0.3:
		_fatte += 1
		var z := Zolla.new()
		z.position = position + _punto(-20, -88)
		# la prima dove sta Nives, le altre un po' avanti nella sua corsa
		var x: float = _nives.global_position.x + (_nives.velocity.x * 0.45 if _fatte > 1 else 0.0)
		x = clampf(x, x_sinistra + 18.0, x_destra - 18.0)
		z.segno = Vector2(x, _suolo(x))
		get_parent().add_child(z)
		Suoni.suona("formicaleone_sabbia", -5.0, 1.3)
	if _t_stato > quante * ritmo + 0.5:
		_cambia("attesa")


## Mandibole spalancate che tremano. La direzione segue Nives fino all'ultimo quarto di secondo.
func _prepara() -> void:
	var preavviso := 0.8 if furia else 1.0
	if _t_stato < preavviso - 0.25:
		_guarda()
		_meta_x = _nives.global_position.x
	_posa("emerge", 4 + int(_t * 14.0) % 2)
	_sprite.position.x = roundf(sin(_t * 60.0) * 1.6)
	if _t_stato >= preavviso:
		_sprite.position.x = 0.0
		# arriva poco oltre il punto mirato, senza uscire dall'arena
		_meta_x = clampf(_meta_x + _verso * 1.6 * U, x_sinistra + 2.4 * U, x_destra - 2.4 * U)
		if absf(_meta_x - _tana.x) < 3.0 * U:
			_meta_x = _tana.x + _verso * 3.0 * U
		_morso = false
		_danno_volta = 0
		_cambia("scatto")
		Suoni.suona("formicaleone_morso", -2.0, 0.8)
		Effetti.scuoti(0.4)
		Effetti.polvere(get_parent(), position)


func _scatto(delta: float) -> void:
	_posa("disteso", 0)
	position.x = move_toward(position.x, _meta_x, VELOCITA_SCATTO * delta)
	_segue_terreno()
	if absf(position.x - _meta_x) < 0.5:  # Vector2 tiene solo 32 bit: mai uguaglianza esatta
		Suoni.suona("formicaleone_morso", 0.0)
		_cambia("disteso")


func _disteso() -> void:
	# le mandibole si chiudono a vuoto, poi ansima
	_posa("disteso", mini(int(_t_stato * 14.0), 5) if _t_stato < 0.6 else 4 + int(_t * 4.0) % 2)
	if _t_stato > (2.7 if furia else 3.3) or _danno_volta >= DANNO_PER_VOLTA and _t_stato > 0.9:
		_cambia("ritorno")
		Suoni.suona("formicaleone_sabbia", -4.0, 0.9)


## Torna alla tana camminando all'indietro, poi si interra.
func _ritorno(delta: float) -> void:
	if position.x != _tana.x:
		_posa("disteso", int(_t * 10.0) % 3)
		position.x = move_toward(position.x, _tana.x, 7.5 * U * delta)
		_segue_terreno()
		_t_stato = 0.0
		return
	position = _tana
	_sprite.rotation = 0.0
	_posa("emerge", clampi(3 - int(_t_stato * 10.0), 0, 3))
	if _t_stato > 0.5:
		_danno_volta = 0
		_cambia("attesa")


func _suolo(x: float) -> float:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, _tana.y - 9.0 * U), Vector2(x, _tana.y + 3.0 * U), 1)
	var r := get_world_2d().direct_space_state.intersect_ray(q)
	return r["position"].y if not r.is_empty() else _tana.y


## Il corpo è lungo: poggia sulla media di due punti e ne prende la pendenza.
func _segue_terreno() -> void:
	var a := _suolo(position.x - 42.0)
	var b := _suolo(position.x + 42.0)
	position.y = (a + b) * 0.5
	_sprite.rotation = atan2(b - a, 84.0)


## Le mandibole feriscono durante lo scatto; da interrato morde chi arriva sul fondo dell'imbuto.
func _morde() -> void:
	var n := _nives.global_position
	var alta := 32.0 if _nives.get("raccolta") or _nives.get("accovacciata") else 56.0
	if stato == "scatto" and not _morso:
		var x := (n.x - position.x) * _verso
		var piedi := position.y - n.y  # quanto Nives è più in alto dei piedi del boss
		if x > -30.0 and x < 88.0 and piedi < 52.0 + minf(x, 0.0) and piedi + alta > 0.0:
			_morso = true
			_nives.ferisci(18.0, position)
	elif stato in ["attesa", "lancio", "prepara"] and absf(n.x - _tana.x) < 34.0 and _tana.y - n.y < 44.0:
		_nives.ferisci(14.0, _tana)


# --- Danni --------------------------------------------------------------------------------------------

func colpo(zona: String, d: int) -> void:
	if _vinta or stato in ["dorme", "risveglio"]:
		return
	if zona == "sacca" and _danno_volta < DANNO_PER_VOLTA:
		if stato == "disteso":
			_ferisci(mini(d, DANNO_PER_VOLTA - _danno_volta))
			return
		_scorta += d / 3.0
		if _scorta >= 1.0:
			_ferisci(int(_scorta))
			_scorta -= int(_scorta)
		return
	Suoni.suona("parata", -10.0, 0.9)


func _ferisci(d: int) -> void:
	vita -= d
	_danno_volta += d
	_lampo = 0.07
	Suoni.suona("colpo_boss", -8.0, 1.1)
	if vita <= vita_max / 2:
		furia = true
	if vita <= 0:
		_sconfitta()


func _sconfitta() -> void:
	vita = 0
	_vinta = true
	stato = "sconfitta"
	_aggiorna_zone()
	if raffiche:
		raffiche.spinta_extra = 0.0
	for z in get_tree().get_nodes_in_group("proiettile_nemico"):
		z.queue_free()
	Partita.punti(Partita.vale(20000))
	Effetti.scuoti(1.2)
	Suoni.suona("esplosione")
	Suoni.suona("vetro_rotto", 0.0, 0.8)
	Effetti.esplosione(get_parent(), global_position + _punto(4, -54), Color(1.0, 0.7, 0.25), 1.2, "boss_grande")
	_sprite.modulate = Color.WHITE
	_sprite.position.x = 0.0
	queue_redraw()
	for i in 6:
		_posa("sconfitta", i)
		if i == 3:
			Suoni.suona("formicaleone_sabbia", 0.0, 0.8)
			Effetti.scuoti(0.5)
		await get_tree().create_timer(0.26).timeout
		if not is_inside_tree():
			return
	sconfitta.emit()


# --- Disegno --------------------------------------------------------------------------------------------

func _draw() -> void:
	if _vinta or stato == "dorme":
		return
	if stato == "disteso":  # anello sulla sacca: il punto debole è scoperto
		var p := _punto(4, -54)
		var k := fmod(_t * 1.6, 1.0)
		draw_arc(p, 20.0 + 12.0 * k, 0, TAU, 24, Color(1.0, 0.9, 0.55, 0.9 * (1.0 - k)), 2.0)
	if raffiche and stato in ["attesa", "lancio"]:
		# righe di sabbia che scorrono sui pendii verso la tana
		for i in 14:
			var lato := -1.0 if i % 2 == 0 else 1.0
			var k := fmod(_t * 0.55 + i * 0.137, 1.0)
			var x := _tana.x + lato * lerpf(9.5 * U, 1.4 * U, k)
			if x < x_sinistra or x > x_destra:
				continue
			var a := Vector2(x, _suolo(x) + 2.0)
			var x2 := x + lato * 13.0
			draw_line(to_local(a), to_local(Vector2(x2, _suolo(x2) + 2.0)), Color(0.55, 0.33, 0.2, 0.75 * sin(k * PI)), 2.0)
