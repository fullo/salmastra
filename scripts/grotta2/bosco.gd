class_name Bosco
extends RefCounted
## Oggetti del Bosco Pallido (bioma C, livello 2): cappelli che fanno rimbalzare, nubi di spore da
## disperdere, sfiatatoi che le soffiano a cicli, mensole che cedono.
## Grafica dalle tavole approvate da Francesco (assets/c_2_bosco, ritagliate da
## tools/ritaglia_grotta2.py). Sono classi interne: c_livello2.gd le crea coi suoi costruttori.
## Misure in pixel, Y in basso.

const U := 29.0
const CARTELLA := "res://assets/c_2_bosco/"
static var _manifesto := {}
static var _cache := {}


## Un elemento di scena (assets/c_2_bosco/scena).
static func tex(nome: String) -> Texture2D:
	return load(CARTELLA + "scena/" + nome + ".png")


## Le animazioni di una creatura o di un gruppo di oggetti (assets/c_2_bosco/animazioni.json).
static func fotogrammi(nome: String) -> SpriteFrames:
	if _cache.has(nome):
		return _cache[nome]
	if _manifesto.is_empty():
		_manifesto = JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + "animazioni.json"))
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var animazioni: Dictionary = _manifesto[nome]["animations"]
	for anim in animazioni:
		var a: Dictionary = animazioni[anim]
		var t: Texture2D = load(CARTELLA + a["file"])
		sf.add_animation(anim)
		sf.set_animation_speed(anim, a["fps"])
		sf.set_animation_loop(anim, a["loop"])
		for i in int(a["frames"]):
			var at := AtlasTexture.new()
			at.atlas = t
			at.region = Rect2(i * a["frame_w"], 0, a["frame_w"], a["frame_h"])
			sf.add_frame(anim, at)
	_cache[nome] = sf
	return sf


static func sprite(padre: Node, nome: String, anim: String, pos := Vector2.ZERO) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = fotogrammi(nome)
	s.animation = anim
	s.position = pos
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	padre.add_child(s)
	return s


static func forma(padre: Node, misura: Vector2, pos: Vector2) -> CollisionShape2D:
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = misura
	f.shape = r
	f.position = pos
	padre.add_child(f)
	return f


## Cappello elastico: chi ci cade sopra rimbalza. Tenendo premuto Salto il rimbalzo è più alto; il
## colpo a terra, a sfera, dà il più alto di tutti. Non è un ostacolo: di fianco ci si passa davanti.
## L'origine è la base del gambo; `gambo` lo prolunga verso il basso (per i cappelli sopra il vuoto).
class Cappello extends Node2D:
	const ALTO := {true: 56.0, false: 43.0}  # dalla base alla cima, presi dagli sprite
	const MEZZA := {true: 46.0, false: 34.0}
	const SPINTE := {true: [19.0, 22.5, 26.0], false: [15.5, 18.0, 20.0]}  # unità al secondo: normale, Salto, colpo a terra
	var grande := true
	var gambo := 0.0  # pixel
	var rimbalzi := 0
	var _sprite: AnimatedSprite2D
	var _nives: CharacterBody2D

	func _ready() -> void:
		add_to_group("cappello")
		z_index = -1
		if gambo > 0.0:
			var t := Bosco.tex("tronco")
			var g := TextureRect.new()
			g.texture = t
			g.stretch_mode = TextureRect.STRETCH_TILE
			g.mouse_filter = Control.MOUSE_FILTER_IGNORE
			g.position = Vector2(-t.get_width() * 0.5, -4)
			g.size = Vector2(t.get_width(), gambo)
			g.modulate = Color(0.8, 0.74, 0.8)
			add_child(g)
		_sprite = Bosco.sprite(self, "cappelli", "grande" if grande else "piccolo")
		_sprite.centered = false
		var d := _sprite.sprite_frames.get_frame_texture(_sprite.animation, 0).get_size()
		_sprite.offset = Vector2(-d.x * 0.5, -d.y)
		_sprite.animation_finished.connect(func(): _sprite.frame = 0)

	## Quota (pixel, globale) della cima.
	func cima() -> float:
		return global_position.y - ALTO[grande]

	func _physics_process(delta: float) -> void:
		if _nives == null or not is_instance_valid(_nives):
			_nives = get_tree().get_first_node_in_group("giocatrice")
			if _nives == null:
				return
		var v := _nives.velocity.y
		if v <= 0.0 or absf(_nives.global_position.x - global_position.x) > MEZZA[grande]:
			return
		var giu := _nives.global_position.y - cima()
		# la fascia è alta quanto un passo di caduta: a piena velocità non la si attraversa
		if giu < -2.0 or giu > maxf(12.0, v * delta + 4.0):
			return
		_rimbalza()

	func _rimbalza() -> void:
		var forza := 0
		if _nives.raccolta and _nives.colpo_a_terra:
			forza = 2
		elif Input.is_action_pressed("salto"):
			forza = 1
		_nives.colpo_a_terra = false
		_nives.velocity.y = -SPINTE[grande][forza] * U
		_nives.global_position.y = cima() - 2.0
		_nives.balzo_disponibile = true
		_nives._salto_in_memoria = 0.0
		_nives._coyote = 0.0
		_nives._salto_da_terra = true
		rimbalzi += 1
		_sprite.play()
		_sprite.frame = 1
		Suoni.suona("balzo", -3.0, [0.75, 0.62, 0.5][forza])
		Effetti.scintille(get_parent(), Vector2(_nives.global_position.x, cima()), Color(1.0, 0.8, 0.5))


## Nube di spore: brucia chi la tocca. Tre colpi (o una mina, o il Lampo) la disperdono.
## `ricresce`: dopo quanti secondi torna (0 = mai); `dura`: dopo quanti si dissolve da sola (0 = resta).
class Nube extends Area2D:
	var vita := 3
	var attivo := true
	var ricresce := 0.0
	var dura := 0.0
	var danno := 10.0
	var velocita := Vector2.ZERO
	var sale_fino := -INF  # quota (pixel) a cui smette di salire
	var scala := 1.0
	var _t := randf() * 5.0
	var _eta := 0.0
	var _sparita := 0.0
	var _vita_piena := 3
	var _sprite: AnimatedSprite2D

	func _ready() -> void:
		add_to_group("bersaglio")
		add_to_group("nube")
		collision_layer = 4
		collision_mask = 2
		z_index = 2
		_vita_piena = vita
		_sprite = Bosco.sprite(self, "oggetti", "nube")
		_sprite.flip_h = randf() < 0.5
		Bosco.forma(self, Vector2(74, 40) * scala, Vector2.ZERO)

	func _physics_process(delta: float) -> void:
		_t += delta
		if not attivo:
			_sparita += delta
			if ricresce > 0.0 and _sparita > ricresce:
				_riforma()
			return
		_eta += delta
		position += velocita * delta
		if position.y < sale_fino:
			position.y = sale_fino
			velocita.y = 0.0
		if dura > 0.0 and _eta > dura:
			disperdi()
			return
		var k := minf(1.0, 0.4 + _eta * 2.5)  # nasce piccola e si gonfia
		_sprite.scale = Vector2(1.0 + 0.04 * sin(_t * 2.2), 1.0 + 0.05 * cos(_t * 1.7)) * scala * k
		_sprite.modulate = _sprite.modulate.lerp(Color(1, 1, 1, 0.94), delta * 8.0)
		if _eta > 0.2:
			for b in get_overlapping_bodies():
				if b.is_in_group("giocatrice"):
					b.ferisci(danno, global_position)

	func colpisci(quanto: int) -> void:
		if not attivo:
			return
		vita -= quanto
		_sprite.modulate = Color(1.7, 1.5, 1.3)
		if vita <= 0:
			Partita.punti(50)
			disperdi()

	func urto(_quanto: int) -> void:
		colpisci(_vita_piena)

	func disperdi() -> void:
		if not attivo:
			return
		attivo = false
		_sparita = 0.0
		velocita = Vector2.ZERO
		set_deferred("monitorable", false)
		Suoni.suona("sabbia", -12.0, 1.5)
		_sprite.play("nube")
		if ricresce <= 0.0:
			_sprite.animation_finished.connect(queue_free, CONNECT_ONE_SHOT)

	func _riforma() -> void:
		attivo = true
		vita = _vita_piena
		_eta = 0.0
		set_deferred("monitorable", true)
		_sprite.stop()
		_sprite.frame = 0
		_sprite.modulate = Color(1, 1, 1, 0)


## Sfiatatoio: riposa, si gonfia (preavviso) e soffia una nube che sale e resta un poco sospesa.
class Sfiatatoio extends Node2D:
	const RIPOSO := 1.8
	const GONFIO := 0.8
	const NUBE := 2.2
	var scarto := 0.0
	var alto := 2.3 * U
	var _t := 0.0
	var _soffiato := false
	var _sprite: AnimatedSprite2D

	func _ready() -> void:
		z_index = -1
		_t = scarto
		_sprite = Bosco.sprite(self, "cappelli", "sfiatatoio")
		_sprite.centered = false
		var d := _sprite.sprite_frames.get_frame_texture("sfiatatoio", 0).get_size()
		_sprite.offset = Vector2(-d.x * 0.5, -d.y + 2)

	func _physics_process(delta: float) -> void:
		_t += delta
		if _t < RIPOSO:
			_sprite.frame = 0
			_soffiato = false
		elif _t < RIPOSO + GONFIO:
			_sprite.frame = 1
			_sprite.position.x = roundf(sin(_t * 50.0))
		elif _t < RIPOSO + GONFIO + NUBE:
			_sprite.position.x = 0.0
			_sprite.frame = 2 if _t < RIPOSO + GONFIO + 0.7 else 0
			if not _soffiato:
				_soffiato = true
				_soffia()
		else:
			_t = 0.0

	func _soffia() -> void:
		var n := Nube.new()
		n.position = position + Vector2(0, -0.9 * U)
		n.velocita = Vector2(0, -2.4 * U)
		n.sale_fino = position.y - alto
		n.dura = NUBE - 0.2
		n.scala = 0.8
		get_parent().add_child(n)
		if absf(get_viewport().get_canvas_transform().origin.x + global_position.x - 320.0) < 400.0:
			Suoni.suona("soffione", -14.0, 1.3)


## Mensola fragile: regge poco più di mezzo secondo da quando ci si sale, poi cade; ricresce dopo tre
## secondi e mezzo. Si attraversa da sotto.
class MensolaFragile extends StaticBody2D:
	const REGGE := 0.65
	const TORNA := 3.5
	const LARGA := 3.6 * U
	var _t := -1.0  # da quanto ci si è saliti (-1: nessuno)
	var _via := false
	var _forma: CollisionShape2D
	var _sprite: Sprite2D
	var _nives: CharacterBody2D

	func _ready() -> void:
		add_to_group("mensola_fragile")
		_forma = Bosco.forma(self, Vector2(LARGA - 6.0, 0.5 * U), Vector2(0, 0.25 * U))
		_forma.one_way_collision = true
		_forma.one_way_collision_margin = 6.0
		_sprite = Sprite2D.new()
		_sprite.texture = Bosco.tex("mensola_rotta")
		_sprite.centered = false
		_sprite.offset = Vector2(-_sprite.texture.get_width() * 0.5, -1)
		add_child(_sprite)

	func rotta() -> bool:
		return _via

	func _physics_process(delta: float) -> void:
		if _nives == null or not is_instance_valid(_nives):
			_nives = get_tree().get_first_node_in_group("giocatrice")
			if _nives == null:
				return
		if _t < 0.0:
			if _nives.is_on_floor() and absf(_nives.global_position.x - global_position.x) < LARGA * 0.5 and absf(_nives.global_position.y - global_position.y) < 4.0:
				_t = 0.0
				Suoni.suona("sgretola", -14.0, 1.6)
			return
		_t += delta
		if not _via:
			_sprite.position = Vector2(roundf(sin(_t * 60.0)), 0)
			if _t > REGGE:
				_via = true
				_t = 0.0
				_forma.set_deferred("disabled", true)
				Suoni.suona("sgretola", -8.0, 1.2)
		elif _t < TORNA:
			_sprite.position = Vector2(0, 17.0 * U * _t * _t)
			_sprite.modulate.a = clampf(1.0 - _t * 1.6, 0.0, 1.0)
		else:
			_via = false
			_t = -1.0
			_sprite.position = Vector2.ZERO
			_forma.set_deferred("disabled", false)
			create_tween().tween_property(_sprite, "modulate:a", 1.0, 0.25)
