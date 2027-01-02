class_name Folgoriti
extends RefCounted
## Oggetti del Bosco dei Fulmini (bioma D, livello 2): saette annunciate, alberi che le attirano, mucchi di
## sabbia che il fulmine fonde in piattaforme di vetro, porte di folgorite, il temporale che insegue Nives.
## Grafica dalle tavole approvate da Francesco (assets/d_2_fulmini, ritagliate da tools/ritaglia_vetro2.py).
## Sono classi interne: d_livello2.gd le crea coi suoi costruttori. Misure in pixel, Y in basso.
## Ciò che un fulmine accende ha il metodo accendi().

const U := 29.0
const CARTELLA := "res://assets/d_2_fulmini/"
const LONTANO := 17.0 * U  # oltre questa distanza da Nives le saette non si disegnano e non si sentono
static var _manifesto := {}
static var _cache := {}


## Un elemento di scena (assets/d_2_fulmini/scena).
static func tex(nome: String) -> Texture2D:
	return load(CARTELLA + "scena/" + nome + ".png")


## Le animazioni di una creatura o di un gruppo di oggetti (assets/d_2_fulmini/animazioni.json).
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


## Sprite appoggiato: l'origine è il centro in basso, `sotto` pixel sopra il bordo della cella.
static func sprite(padre: Node, nome: String, anim: String, sotto := 0.0) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = fotogrammi(nome)
	s.animation = anim
	s.centered = false
	var d := s.sprite_frames.get_frame_texture(anim, 0).get_size()
	s.offset = Vector2(-roundf(d.x * 0.5), -d.y + sotto)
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


static func nives(da: Node) -> CharacterBody2D:
	return da.get_tree().get_first_node_in_group("giocatrice")


static func vicina(da: Node2D) -> bool:
	var n := nives(da)
	return n != null and absf(n.global_position.x - da.global_position.x) < LONTANO


## Lama di luce che annuncia una saetta: larga `mezza` per lato, più viva man mano che k va da 0 a 1.
static func disegna_avviso(c: CanvasItem, mezza: float, alto: float, k: float, t: float) -> void:
	var lampo := 0.5 + 0.5 * sin(t * (12.0 + 18.0 * k))
	var chiaro := Color(1.0, 0.86, 0.5, 0.12 + 0.24 * k)
	var spento := Color(1.0, 0.86, 0.5, 0.0)
	c.draw_polygon(PackedVector2Array([Vector2(-mezza, 0), Vector2(mezza, 0), Vector2(mezza * 0.6, -alto), Vector2(-mezza * 0.6, -alto)]),
		PackedColorArray([chiaro, chiaro, spento, spento]))
	c.draw_set_transform(Vector2(0, -3), 0.0, Vector2(1.0, 0.28))
	c.draw_arc(Vector2.ZERO, mezza, 0.0, TAU, 24, Color(1.0, 0.9, 0.55, 0.45 + 0.5 * lampo), 4.0)
	c.draw_circle(Vector2.ZERO, mezza * k, Color(1.0, 0.75, 0.35, 0.35))
	c.draw_set_transform(Vector2.ZERO)


## Una saetta: preavviso, colpo, scintille. L'origine è il punto colpito; ferisce chi sta nella colonna.
class Fulmine extends Node2D:
	signal caduto
	var avviso := 0.9
	var mezza := 0.75 * U
	var alto := 15.0 * U  # quanto in alto ferisce
	var danno := 14.0
	var segno := true  # disegna la lama di luce (gli alberi hanno la loro)
	var ferisce := true
	var _t := 0.0
	var _colpito := false
	var _saette: Array = []

	func _ready() -> void:
		add_to_group("proiettile_nemico")
		z_index = 3
		if avviso > 0.0 and segno and Folgoriti.vicina(self):
			Suoni.suona("crepitio", -9.0)

	func _physics_process(delta: float) -> void:
		_t += delta
		if not _colpito:
			queue_redraw()
			if _t >= avviso:
				_colpisci()
			return
		var dopo := _t - avviso
		if ferisce and dopo < 0.16:
			var n := Folgoriti.nives(self)
			if n:
				var d := n.global_position - global_position
				if absf(d.x) < mezza + 6.0 and d.y > -alto and d.y < 12.0:
					n.ferisci(danno, global_position)
		for s in _saette:
			s.modulate.a = clampf(1.0 - (dopo - 0.1) / 0.22, 0.0, 1.0)
			s.visible = dopo < 0.12 or int(dopo * 40.0) % 2 == 0
		if dopo > 0.45:
			queue_free()

	func _colpisci() -> void:
		_colpito = true
		queue_redraw()
		if Folgoriti.vicina(self):
			for i in 3:
				var s := Folgoriti.sprite(self, "saetta", "saetta")
				s.frame = randi() % 3
				s.position.y = -214.0 * i + 4.0
				_saette.append(s)
			var u := Folgoriti.sprite(self, "saetta", "urto", 2.0)
			u.play("urto")
			u.animation_finished.connect(func(): u.visible = false)
			Suoni.suona("tuono", -7.0, randf_range(0.9, 1.15))
			Effetti.scuoti(0.22)
			for f in get_tree().get_nodes_in_group("cielo_dei_fulmini"):
				f.bagliore()
		if ferisce:
			for c in get_tree().get_nodes_in_group("creatura"):
				if c.attivo and absf(c.global_position.x - global_position.x) < mezza + 10.0 and absf(c.global_position.y - global_position.y) < 1.5 * U:
					c.colpisci(6)
		caduto.emit()

	func _draw() -> void:
		if not _colpito and segno:
			Folgoriti.disegna_avviso(self, mezza, 130.0, clampf(_t / maxf(avviso, 0.01), 0.0, 1.0), _t)


## Arco elettrico fra due punti (pixel globali), fatto coi pezzi della tavola delle lucciole.
class Arco extends Node2D:
	const PASSO := 60.0
	var da := Vector2.ZERO
	var a := Vector2.ZERO
	var dura := 0.0  # 0: resta finché qualcuno lo toglie
	var _t := 0.0
	var _frames: SpriteFrames

	func _ready() -> void:
		z_index = 3
		_frames = Folgoriti.fotogrammi("saetta")

	func _process(delta: float) -> void:
		_t += delta
		if dura > 0.0 and _t > dura:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var p := to_local(da)
		var v := to_local(a) - p
		var n := maxi(1, roundi(v.length() / PASSO))
		var passo := v.length() / n
		var k := int(_t * 18.0)
		for i in n:
			var t := _frames.get_frame_texture("arco", (k + i * 2) % 6)
			draw_set_transform(p + v * (float(i) / n), v.angle(), Vector2(passo / 62.0, -1.0 if (k + i) % 2 else 1.0))
			draw_texture(t, Vector2(-2, -t.get_height() * 0.5))
		draw_set_transform(Vector2.ZERO)


## Albero di folgorite a punta: attira i fulmini. Cade da solo ogni `periodo` secondi (0 = mai) oppure
## dopo tre colpi di Nives. Quando è colpito accende i `collegati` e spacca la roccia incrinata vicina.
class Albero extends Area2D:
	const COLPI := 3
	const AVVISO := 0.95
	const ALTO := 112.0
	const MEZZA := 1.15 * U
	const SPACCA := 2.4 * U
	var periodo := 0.0
	var scarto := 0.0
	var collegati: Array = []
	var solo_cima := false  # si colpisce solo la cima: i colpi dritti gli passano sotto (nello spiazzo del boss)
	var richiamo := false  # la cima pulsa: colpirla adesso serve
	var stato := "spento"  # spento, carico, colpito, caldo
	var fulmini := 0
	var _colpi := 0
	var _t := 0.0
	var _ciclo := 0.0
	var _sprite: AnimatedSprite2D

	func _ready() -> void:
		add_to_group("bersaglio")
		add_to_group("albero_dei_fulmini")
		collision_layer = 4
		collision_mask = 0
		z_index = -1
		if solo_cima:
			Folgoriti.forma(self, Vector2(34, 56), Vector2(0, -84))
		else:
			Folgoriti.forma(self, Vector2(22, 100), Vector2(0, -50))
		_sprite = Folgoriti.sprite(self, "albero", "spento", 2.0)
		_ciclo = scarto

	func _physics_process(delta: float) -> void:
		_t += delta
		if richiamo:
			Vista.ridisegna(self, 600.0)
		if periodo > 0.0:
			_ciclo += delta
			if _ciclo >= periodo - AVVISO and stato == "spento":
				carica()
		match stato:
			"carico":
				_sprite.position.x = roundf(sin(_t * 60.0) * _t)
				queue_redraw()
				if _t >= AVVISO:
					_fulmina()
			"colpito":
				if _t < 0.16:
					var n := Folgoriti.nives(self)
					var d := n.global_position - global_position
					if absf(d.x) < MEZZA + 6.0 and d.y > -15.0 * U and d.y < 12.0:
						n.ferisci(14.0, global_position)
				if _t > 0.3:
					_stato("caldo")
			"caldo":
				if _t > 1.1:
					_stato("spento")

	func _stato(s: String) -> void:
		stato = s
		_t = 0.0
		_sprite.play(s)
		_sprite.position.x = 0.0
		queue_redraw()

	func colpisci(_danno: int) -> void:
		if stato != "spento":
			return
		_colpi += 1
		Effetti.scintille(get_parent(), global_position + Vector2(0, -ALTO), Color(1.0, 0.85, 0.5))
		if _colpi >= COLPI:
			carica()

	func urto(danno: int) -> void:
		_colpi = COLPI
		colpisci(danno)

	func carica() -> void:
		if stato != "spento":
			return
		_colpi = 0
		_ciclo = 0.0
		_stato("carico")
		if Folgoriti.vicina(self):
			Suoni.suona("crepitio", -6.0)

	func _fulmina() -> void:
		_stato("colpito")
		fulmini += 1
		if periodo > 0.0:
			_ciclo = 0.0
		var f := Fulmine.new()
		f.avviso = 0.0
		f.ferisce = false
		f.position = position + Vector2(0, -ALTO)
		get_parent().add_child(f)
		for c in get_tree().get_nodes_in_group("creatura"):
			if c.attivo and absf(c.global_position.x - global_position.x) < MEZZA + 8.0 and absf(c.global_position.y - global_position.y) < 3.0 * U:
				c.colpisci(6)
		var n := Folgoriti.nives(self)
		for b in get_tree().get_nodes_in_group("fragile"):
			if n and n._distanza_da_blocco(b, global_position + Vector2(0, -20)) < SPACCA:
				n.sfonda(b)
		for c in collegati:
			if is_instance_valid(c):
				if Folgoriti.vicina(self):
					var a := Arco.new()
					a.da = global_position + Vector2(0, -60)
					a.a = c.global_position + Vector2(0, -8 if c is Sabbia else -45)
					a.dura = 0.4
					get_parent().add_child(a)
				c.accendi()

	func _draw() -> void:
		if stato == "carico":
			Folgoriti.disegna_avviso(self, MEZZA, 150.0, clampf(_t / AVVISO, 0.0, 1.0), _t)
		elif richiamo and stato == "spento":
			var k := 0.5 + 0.5 * sin(_t * 12.0)
			draw_arc(Vector2(0, -ALTO + 16.0), 15.0 + 3.0 * k, 0.0, TAU, 24, Color(1.0, 0.9, 0.55, 0.45 + 0.45 * k), 2.0)


## Mucchio di sabbia: non regge nessuno. Fuso da un fulmine diventa una lastra di vetro per `dura`
## secondi, poi si crepa e torna sabbia. L'origine è la superficie. `periodo` > 0: riceve un fulmine suo
## ogni tanto; altrimenti lo accende un albero. `gambo`: tronco che lo regge, in pixel.
class Sabbia extends Node2D:
	const LARGA := 104.0
	const FUSA := 0.4
	const CREPATA := 1.3
	const AVVISO := 0.9
	var periodo := 0.0
	var scarto := 0.0
	var dura := 3.0
	var gambo := 0.0
	var stato := "sabbia"  # sabbia, fusa, vetro, crepata
	var _t := 0.0
	var _ciclo := 0.0
	var _annunciato := false
	var _sprite: AnimatedSprite2D
	var _forma: CollisionShape2D
	var corpo: StaticBody2D

	func _ready() -> void:
		add_to_group("sabbia_da_fondere")
		_ciclo = scarto
		if gambo > 0.0:
			var t := Folgoriti.tex("tronco")
			var g := TextureRect.new()
			g.texture = t
			g.stretch_mode = TextureRect.STRETCH_TILE
			g.mouse_filter = Control.MOUSE_FILTER_IGNORE
			g.position = Vector2(-t.get_width() * 0.5, 50)
			g.size = Vector2(t.get_width(), gambo)
			g.modulate = Color(0.62, 0.55, 0.62)
			g.z_index = -2
			add_child(g)
			var c := Sprite2D.new()
			c.texture = Folgoriti.tex("tronco_cima")
			c.position = Vector2(3, 28)
			c.modulate = Color(0.75, 0.68, 0.74)
			c.z_index = -1
			add_child(c)
		_sprite = Folgoriti.sprite(self, "sabbia", "sabbia")
		_sprite.offset.y = -4.0
		corpo = StaticBody2D.new()
		corpo.add_to_group("vetro")
		add_child(corpo)
		_forma = Folgoriti.forma(corpo, Vector2(LARGA - 6.0, 14.0), Vector2(0, 7))
		_forma.one_way_collision = true
		_forma.one_way_collision_margin = 6.0
		_forma.disabled = true

	func regge() -> bool:
		return stato != "sabbia"

	## Secondi in cui regge ancora.
	func resta() -> float:
		match stato:
			"fusa": return FUSA - _t + dura + CREPATA
			"vetro": return dura - _t + CREPATA
			"crepata": return CREPATA - _t
		return 0.0

	func _physics_process(delta: float) -> void:
		_t += delta
		if periodo > 0.0:
			_ciclo += delta
			if _ciclo >= periodo - AVVISO and not _annunciato:
				_annunciato = true
				var f := Fulmine.new()
				f.avviso = periodo - _ciclo
				f.mezza = 1.3 * U
				f.position = position
				f.caduto.connect(accendi)
				get_parent().add_child(f)
			if _ciclo >= periodo:
				_ciclo -= periodo
				_annunciato = false
		match stato:
			"fusa":
				if _t > FUSA:
					_stato("vetro")
			"vetro":
				if _t > dura:
					_stato("crepata")
					if Folgoriti.vicina(self):
						Suoni.suona("sgretola", -14.0, 1.6)
			"crepata":
				_sprite.position.x = roundf(sin(_t * 60.0)) if _t > CREPATA * 0.4 else 0.0
				if _t > CREPATA:
					_stato("sabbia")
					_forma.set_deferred("disabled", true)
					Effetti.polvere(get_parent(), global_position + Vector2(0, 10))
					if Folgoriti.vicina(self):
						Suoni.suona("sabbia", -10.0, 1.3)

	func _stato(s: String) -> void:
		stato = s
		_t = 0.0
		_sprite.position.x = 0.0
		_sprite.play(s)

	func accendi() -> void:
		_stato("fusa")
		_forma.set_deferred("disabled", false)
		if Folgoriti.vicina(self):
			Suoni.suona("vetro_fuso", -8.0)


## Porta di folgorite: chiusa finché un fulmine non la riaccende. L'origine è la soglia.
class Porta extends Node2D:
	var aperta := false
	var accesa_ora := false  # la legge la Folgore: anche lei può riaccenderla
	var _sprite: AnimatedSprite2D
	var _forma: CollisionShape2D

	func _ready() -> void:
		add_to_group("folgorite")
		Folgoriti.forma(self, Vector2(4, 4), Vector2(26, -46))  # il punto a cui mira la Folgore, davanti alla porta
		var corpo := StaticBody2D.new()
		add_child(corpo)
		_forma = Folgoriti.forma(corpo, Vector2(34, 92), Vector2(0, -46))
		_sprite = Folgoriti.sprite(self, "porta", "chiusa", 1.0)

	func accendi() -> void:
		if aperta:
			return
		aperta = true
		accesa_ora = true
		_sprite.play("accesa")
		Suoni.suona("cancello", -6.0, 0.8)
		await get_tree().create_timer(0.7).timeout
		_sprite.play("aperta")
		_sprite.z_index = -1
		_forma.set_deferred("disabled", true)


## Il temporale che ha visto Nives: nei suoi tratti (x0, x1 in pixel) ogni `ogni` secondi un fulmine cade
## dove lei sta andando. Sotto un tetto non la raggiunge.
class Temporale extends Node2D:
	const VOLTA := 13.0 * U
	var tratti: Array[Vector2] = []
	var ogni := 2.3
	var caduti := 0
	var _t := 0.0

	func _physics_process(delta: float) -> void:
		var n := Folgoriti.nives(self)
		if n == null or not in_vista(n.global_position):
			_t = minf(_t, ogni * 0.5)
			return
		_t += delta
		if _t < ogni or al_riparo(n.global_position):
			return
		_t = 0.0
		var x := n.global_position.x + n.velocity.x * 0.75
		var y := _suolo(x, n.global_position.y - 1.5 * U)
		if is_nan(y) or al_riparo(Vector2(x, y)):
			return
		caduti += 1
		var f := Fulmine.new()
		f.position = Vector2(x, y)
		get_parent().add_child(f)

	func in_vista(p: Vector2) -> bool:
		for t in tratti:
			if p.x > t.x and p.x < t.y:
				return true
		return false

	func al_riparo(p: Vector2) -> bool:
		var q := PhysicsRayQueryParameters2D.create(p + Vector2(0, -20), p + Vector2(0, -VOLTA), 1)
		return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()

	func _suolo(x: float, da: float) -> float:
		var q := PhysicsRayQueryParameters2D.create(Vector2(x, da), Vector2(x, da + 9.0 * U), 1)
		var r := get_world_2d().direct_space_state.intersect_ray(q)
		return NAN if r.is_empty() else r["position"].y
