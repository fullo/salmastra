extends Node2D
## La Manta della tempesta: boss intermedio del livello 3, a una sola fase.
## Una manta enorme di sabbia compatta che nuota nella bufera sopra il ponte dell'ammiraglia.
## Animata a pezzi (corpo, due ali, coda, occhio, branchie) dalle immagini di assets/a_3_tempesta/mostri/manta.
## Il punto debole sono le branchie luminose sul ventre: si aprono (con l'anello di segnale)
## solo durante la pioggia di meduse e il battito d'ali.
## Mosse, a giro:
##   radente  attraversa l'arena a mezz'altezza: in piedi si viene colpiti, raccolti a sfera
##            ci si passa sotto (o la si salta col balzo)
##   meduse   si ferma in alto e lascia cadere tre Meduse di polvere
##   battito  si ferma di lato e batte le ali: vento fortissimo verso il bordo opposto
##            e raffiche di dardi di sabbia
## Sotto metà vita i passaggi sono più veloci e il battito spara una raffica in più.

signal sconfitta

const U := 29.0
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
const Creatura3 := preload("res://scripts/creatura3.gd")
const VITA := 75  # tarata sulla Rosa a tre colpi del primo bioma (era 120 con sette)
const MOSSE := ["radente", "meduse", "battito"]

var nome_boss := "La Manta della tempesta"
var livello: Node
var x_sinistra := 0.0  # bordi dell'arena (pixel)
var x_destra := 0.0
var suolo := 0.0  # quota del ponte (pixel)
var vita := VITA
var vita_max := VITA
var stato := ""
var branchie_aperte := false
var furia := false  # sotto metà vita

var _t := 0.0
var _tempo_stato := 0.0
var _mossa := 0
var _dir := -1.0  # verso cui guarda (le immagini guardano a sinistra)
var _da := Vector2.ZERO
var _a := Vector2.ZERO
var _raffiche := 0
var _battito_ali := 1.0  # velocità del battito
var _nives: Node2D
var _pezzi: Node2D
var _corpo: Sprite2D
var _ala_dietro: Sprite2D
var _ala_davanti: Sprite2D
var _coda: Sprite2D
var _occhio: Sprite2D
var _branchie: AnimatedSprite2D
var _area_corpo: Area2D
var _area_branchie: Area2D
var _vinta := false

const PERCORSO := "res://assets/a_3_tempesta/mostri/manta/"


func _ready() -> void:
	add_to_group("boss")
	vita_max = Partita.vita_mostro(vita_max)
	vita = vita_max
	_nives = get_tree().get_first_node_in_group("giocatrice")
	_pezzi = Node2D.new()
	add_child(_pezzi)
	_ala_dietro = _pezzo("ala_dietro.png", Vector2(8, -16), false, Vector2(-6, -62))
	_ala_dietro.modulate = Color(0.8, 0.72, 0.7)
	_coda = _pezzo("coda.png", Vector2(56, -8), false, Vector2(0, -6))
	_corpo = _pezzo("corpo.png", Vector2.ZERO, true)
	_occhio = _pezzo("occhio.png", Vector2(-37, -4), true)
	_branchie = AnimatedSprite2D.new()
	_branchie.speed_scale = Partita.ritmo
	var sf := SpriteFrames.new()
	sf.add_animation("aperte")
	sf.set_animation_speed("aperte", 8.0)
	sf.add_animation("chiuse")
	var tex: Texture2D = load(PERCORSO + "branchie.png")
	var bw := tex.get_width() / 4.0
	for i in 4:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * bw, 0, bw, tex.get_height())
		sf.add_frame("chiuse" if i == 3 else "aperte", at)
	_branchie.sprite_frames = sf
	_branchie.position = Vector2(-4, 12)
	_branchie.play("chiuse")
	_pezzi.add_child(_branchie)
	_ala_davanti = _pezzo("ala.png", Vector2(-2, -14), false, Vector2(-6, -64))
	# aree: il corpo para i colpi e ferisce al contatto; le branchie sono il punto debole
	_area_corpo = _area(Vector2(112, 34), Vector2(4, -2))
	_area_corpo.set_meta("parte", "corpo")
	_area_corpo.body_entered.connect(_su_contatto)
	_area_branchie = _area(Vector2(46, 20), Vector2(-4, 14))
	_area_branchie.set_meta("parte", "branchie")
	_cambia("entrata")
	global_position = Vector2(x_destra - 4.0 * U, suolo + 4.0 * U)
	_da = global_position
	_a = Vector2(x_destra - 6.0 * U, suolo - 6.0 * U)
	Suoni.suona("manta_tuffo")


func _pezzo(file: String, pos: Vector2, centrato: bool, scarto := Vector2.ZERO) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(PERCORSO + file)
	s.centered = centrato
	s.offset = scarto
	s.position = pos
	_pezzi.add_child(s)
	return s


func _area(misura: Vector2, pos: Vector2) -> Area2D:
	var a := Area2D.new()
	a.set_script(Bersaglio)
	a.boss = self
	a.collision_layer = 4
	a.collision_mask = 2
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = misura
	f.shape = r
	a.add_child(f)
	a.position = pos
	add_child(a)
	return a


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
		"attesa": _attesa()
		"radente": _radente()
		"meduse": _meduse()
		"battito": _battito()
		"sconfitta": _sconfitta()
	_anima_pezzi(delta)
	if stato != "sconfitta":
		for b in _area_corpo.get_overlapping_bodies():
			_su_contatto(b)
	queue_redraw()


func _entrata() -> void:
	var k := clampf(_tempo_stato / 1.6, 0.0, 1.0)
	global_position = _da.lerp(_a, k * k * (3.0 - 2.0 * k))
	if _tempo_stato > 1.6 and _tempo_stato - Partita.passo(get_physics_process_delta_time()) <= 1.6:
		Suoni.suona("manta_grido")
		Effetti.scuoti(0.5)
	if _tempo_stato > 2.4:
		_vai_in_attesa()


func _vai_in_attesa() -> void:
	_cambia("attesa")
	_apri_branchie(false)
	_da = global_position
	_a = Vector2(clampf(_nives.global_position.x, x_sinistra + 6.0 * U, x_destra - 6.0 * U), suolo - 6.5 * U)
	_battito_ali = 1.0


func _attesa() -> void:
	var k := clampf(_tempo_stato / 1.0, 0.0, 1.0)
	global_position = _da.lerp(_a, k * k * (3.0 - 2.0 * k)) + Vector2(0, sin(_t * 2.2) * 6.0)
	_guarda(_nives.global_position.x - global_position.x)
	if _tempo_stato > (0.9 if furia else 1.3):
		var m: String = MOSSE[_mossa % MOSSE.size()]
		_mossa += 1
		match m:
			"radente": _inizia_radente()
			"meduse": _inizia_meduse()
			"battito": _inizia_battito()


func _guarda(dx: float) -> void:
	if absf(dx) > 4.0:
		_dir = signf(dx)


# radente: sale fuori dall'arena da un lato e la attraversa bassa fino all'altro
func _inizia_radente() -> void:
	_cambia("radente")
	var lato := -1.0 if _nives.global_position.x > (x_sinistra + x_destra) * 0.5 else 1.0
	_da = global_position
	_a = Vector2((x_sinistra if lato < 0.0 else x_destra) + lato * 3.0 * U, suolo - 7.0 * U)
	_raffiche = 0  # 0 = sale, 1 = scende, 2 = attraversa
	Suoni.suona("manta_grido", -6.0, 1.2)


func _radente() -> void:
	var quota := suolo - 2.3 * U
	match _raffiche:
		0:
			var k := clampf(_tempo_stato / 0.8, 0.0, 1.0)
			global_position = _da.lerp(_a, k)
			_guarda(_a.x - _da.x)
			if k >= 1.0:
				_raffiche = 1
				_tempo_stato = 0.0
				_da = global_position
				_a = Vector2(global_position.x, quota)
				_guarda((x_sinistra + x_destra) * 0.5 - global_position.x)
		1:
			var k := clampf(_tempo_stato / 0.6, 0.0, 1.0)
			global_position = _da.lerp(_a, k)
			if k >= 1.0:
				_raffiche = 2
				_tempo_stato = 0.0
				Suoni.suona("manta_tuffo", -2.0)
				_battito_ali = 2.0
		2:
			global_position.x += _dir * (18.0 if furia else 14.0) * U * Partita.passo(get_physics_process_delta_time())
			global_position.y = quota + sin(_tempo_stato * 6.0) * 3.0
			if (_dir < 0.0 and global_position.x < x_sinistra - 3.0 * U) or (_dir > 0.0 and global_position.x > x_destra + 3.0 * U):
				_vai_in_attesa()


# meduse: in alto, ne lascia cadere tre
func _inizia_meduse() -> void:
	_cambia("meduse")
	_da = global_position
	_a = Vector2((x_sinistra + x_destra) * 0.5 + randf_range(-3, 3) * U, suolo - 8.0 * U)
	_raffiche = 0
	_apri_branchie(true)


func _meduse() -> void:
	var k := clampf(_tempo_stato / 0.8, 0.0, 1.0)
	global_position = _da.lerp(_a, k * k * (3.0 - 2.0 * k)) + Vector2(0, sin(_t * 2.0) * 5.0)
	_guarda(_nives.global_position.x - global_position.x)
	var quante := 4 if furia else 3
	if _tempo_stato > 1.0 + _raffiche * 0.5 and _raffiche < quante:
		_raffiche += 1
		var m := Creatura3.new()
		m.specie = "medusa"
		m.boss = self
		m.deriva_max = 12.0
		m.vel = Vector2(randf_range(-4.0, 4.0) * U, 7.0 * U)
		get_parent().add_child(m)
		m.global_position = global_position + Vector2(-6, 30)
		m.add_to_group("boss_pezzo")
		Suoni.suona("medusa", -10.0, 1.5)
	if _tempo_stato > 1.0 + quante * 0.5 + 1.4:
		_vai_in_attesa()


# battito: di lato, bassa, batte le ali verso il centro
func _inizia_battito() -> void:
	_cambia("battito")
	var lato := 1.0 if _nives.global_position.x < (x_sinistra + x_destra) * 0.5 else -1.0
	_da = global_position
	_a = Vector2((x_destra - 4.0 * U) if lato > 0.0 else (x_sinistra + 4.0 * U), suolo - 4.6 * U)
	_raffiche = 0
	_apri_branchie(true)


func _battito() -> void:
	var k := clampf(_tempo_stato / 0.9, 0.0, 1.0)
	global_position = _da.lerp(_a, k * k * (3.0 - 2.0 * k)) + Vector2(0, sin(_t * 3.0) * 4.0)
	_guarda((x_sinistra + x_destra) * 0.5 - global_position.x)
	var bufera: Node = livello.bufera if livello else null
	var soffia := _tempo_stato > 1.0 and _tempo_stato < 4.6
	_battito_ali = 3.0 if soffia else 1.2
	if bufera:
		bufera.spinta_extra = _dir * 15.0 * U if soffia else 0.0
	if soffia and int((_tempo_stato - 1.0) / 0.45) != int((_tempo_stato - 1.0 - Partita.passo(get_physics_process_delta_time())) / 0.45):
		Suoni.suona("manta_battito", -4.0)
	var tempi := [1.6, 3.0, 4.0] if furia else [1.8, 3.4]
	if _raffiche < tempi.size() and _tempo_stato > tempi[_raffiche]:
		_raffiche += 1
		_dardi()
	if _tempo_stato > 5.2:
		if bufera:
			bufera.spinta_extra = 0.0
		_vai_in_attesa()


func _dardi() -> void:
	var origine := global_position + Vector2(_dir * 50.0, 4.0)
	var verso_nives: Vector2 = (_nives.global_position + Vector2(0, -0.8 * U)) - origine
	for i in 5:
		var p := ProiettileNemico.new()
		p.aspetto = "dardo"
		p.velocita = verso_nives.normalized().rotated(deg_to_rad((i - 2) * 9.0)) * 11.0 * U
		p.danno = 12.0
		p.durata = 2.0
		get_parent().add_child(p)
		p.global_position = origine


func _apri_branchie(aperte: bool) -> void:
	if branchie_aperte == aperte:
		return
	branchie_aperte = aperte
	_branchie.play("aperte" if aperte else "chiuse")


# --- Danni -----------------------------------------------------------------------

func ferisci(danno: int, parte: String) -> void:
	if stato == "sconfitta" or stato == "entrata":
		return
	if parte != "branchie" or not branchie_aperte:
		Suoni.suona("parata", -8.0, 0.8)
		return
	vita = maxi(vita - danno, 0)
	Suoni.suona("colpo_boss", -4.0)
	_corpo.modulate = Color(2.0, 1.8, 1.7)
	create_tween().tween_property(_corpo, "modulate", Color.WHITE, 0.12)
	if not furia and vita <= vita_max / 2:
		furia = true
		Suoni.suona("manta_grido", 0.0, 0.85)
		Effetti.scuoti(0.4)
		if livello and livello.hud:
			livello.hud.avviso("La Manta si infuria!", 2.0)
	if vita <= 0:
		_sconfitta_inizia()


func _su_contatto(b: Node) -> void:
	if stato == "sconfitta" or stato == "entrata" or not b.has_method("ferisci") or not b.is_in_group("giocatrice"):
		return
	# raccolta a sfera Nives non si fa male, ma non ferisce la manta
	if b.raccolta or not Sagoma.tocca(self, b):
		return
	b.ferisci(20.0, global_position)


func _sconfitta_inizia() -> void:
	_cambia("sconfitta")
	_apri_branchie(false)
	_vinta = true
	_da = global_position
	_a = Vector2(clampf(global_position.x, x_sinistra + 5.0 * U, x_destra - 5.0 * U), suolo - 1.2 * U)
	if livello and livello.bufera:
		livello.bufera.spinta_extra = 0.0
	for n in get_tree().get_nodes_in_group("boss_pezzo"):
		if n.has_method("colpisci") and n.get("attivo"):
			n.colpisci(9)
	for p in get_tree().get_nodes_in_group("proiettile_nemico"):
		p.queue_free()
	Partita.punti(Partita.vale(20000))
	Effetti.testo(get_parent(), global_position + Vector2(0, -50), "20000")
	Suoni.suona("manta_grido", 0.0, 0.7)
	Effetti.scuoti(0.8)


func _sconfitta() -> void:
	var k := clampf(_tempo_stato / 1.2, 0.0, 1.0)
	global_position = _da.lerp(_a, k * k)
	_battito_ali = 0.3
	if _tempo_stato > 1.2 and _tempo_stato < 3.4:
		# si sgretola: zolle di sabbia che cadono, e i pezzi svaniscono
		if int(_tempo_stato * 20.0) % 2 == 0:
			_zolla()
		_pezzi.modulate.a = 0.0
		if _tempo_stato - Partita.passo(get_physics_process_delta_time()) <= 1.2:
			Suoni.suona("sgretola")
			Effetti.scuoti(0.6)
			_crollo()
	if _tempo_stato > 3.4 and visible:
		visible = false
		sconfitta.emit()


## La Manta si accascia sul ponte e si sgretola in un mucchio di sabbia (tavola di Francesco);
## il mucchio resta sul cassero.
func _crollo() -> void:
	var tex: Texture2D = load(PERCORSO + "crollo.png")
	var w := tex.get_width() / 6.0
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", 6.0 / 2.2)
	sf.set_animation_loop("default", false)
	for i in 6:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * w, 0, w, tex.get_height())
		sf.add_frame("default", at)
	var a := AnimatedSprite2D.new()
	a.speed_scale = Partita.ritmo
	a.sprite_frames = sf
	a.flip_h = _dir > 0.0
	a.centered = false
	a.offset = Vector2(-w * 0.5, -tex.get_height() + 4.0)
	get_parent().add_child(a)
	a.global_position = Vector2(global_position.x, suolo)
	a.play("default")


func _zolla() -> void:
	var z := Sprite2D.new()
	z.texture = load(PERCORSO + "zolla_%d.png" % (randi() % 3))
	get_parent().add_child(z)
	z.global_position = global_position + Vector2(randf_range(-60, 60), randf_range(-20, 20))
	var tw := z.create_tween()
	tw.tween_property(z, "global_position:y", suolo - 3.0, randf_range(0.3, 0.6)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(z, "modulate:a", 0.0, 0.8)
	tw.tween_callback(z.queue_free)


# --- Animazione a pezzi ---------------------------------------------------------------

func _anima_pezzi(_delta: float) -> void:
	_pezzi.scale.x = -_dir  # le immagini guardano a sinistra
	var w := _t * 4.0 * _battito_ali
	_ala_davanti.rotation = sin(w) * 0.55 - 0.15
	_ala_davanti.scale.y = 0.75 + 0.25 * cos(w)
	_ala_dietro.rotation = sin(w + 0.4) * 0.45 - 0.35
	_ala_dietro.scale.y = 0.7 + 0.25 * cos(w + 0.4)
	_coda.rotation = sin(_t * 3.0) * 0.18
	_corpo.position.y = sin(w) * 2.0
	_occhio.position.y = -7.0 + sin(w) * 2.0
	# l'occhio si chiude un attimo ogni tanto
	var chiuso := fmod(_t, 3.7) < 0.12 or stato == "sconfitta"
	_occhio.texture = load(PERCORSO + ("occhio_chiuso.png" if chiuso else "occhio.png"))


func _draw() -> void:
	# anello di segnale attorno alle branchie aperte
	if branchie_aperte and stato != "sconfitta":
		var c := Vector2(-4.0 * -_dir, 14.0)
		var r := 30.0 + 4.0 * sin(_t * 8.0)
		draw_arc(c, r, 0.0, TAU, 32, Color(1.0, 0.85, 0.4, 0.75), 2.0)
		draw_arc(c, r + 5.0, 0.0, TAU, 32, Color(1.0, 0.6, 0.2, 0.35), 1.0)


func branchie_globali() -> Vector2:
	return _area_branchie.global_position


## Area colpibile della manta: inoltra i colpi alla manta con il nome della parte.
class Bersaglio extends Area2D:
	var boss: Node
	var attivo := true

	func _ready() -> void:
		add_to_group("bersaglio")

	func colpisci(danno: int) -> void:
		boss.ferisci(danno, get_meta("parte", "corpo"))

	func urto(danno: int) -> void:
		boss.ferisci(danno, get_meta("parte", "corpo"))
