class_name Condotte
extends RefCounted
## Oggetti delle Condotte (bioma E, livello 2): getti di vapore, tubi che sparano la sfera, valvole che si
## girano a colpi, saracinesche. Grafica dalle tavole approvate da Francesco (assets/e_2_condotte, ritagliate da
## tools/ritaglia_condotte.py). Sono classi interne: e_livello2.gd le crea coi suoi costruttori.
## Misure in pixel, Y in basso. Ciò che una valvola comanda ha il metodo apri() e, se si richiude, chiudi().

const U := 29.0
const CARTELLA := "res://assets/e_2_condotte/"
const LONTANO := 17.0 * U  # oltre questa distanza da Nives gli oggetti non si sentono
static var _manifesto := {}
static var _cache := {}
static var _tavole := {}


## Un elemento di scena (assets/e_2_condotte/scena).
static func tex(nome: String) -> Texture2D:
	if not _tavole.has(nome):  # tenute in memoria: chi le usa solo in _draw() le perderebbe
		_tavole[nome] = load(CARTELLA + "scena/" + nome + ".png")
	return _tavole[nome]


## Le animazioni di una creatura o di un gruppo di oggetti (assets/e_2_condotte/animazioni.json).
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
	return n != null and n.global_position.distance_to(da.global_position) < LONTANO


## Colonna di vapore. Bianca: solleva chi sta in piedi e lascia a terra la sfera, che è pesante.
## `caldo`: arancio, brucia anche la sfera. L'origine è la bocchetta; `giu` la fa scendere da una volta.
## `periodo` 0: soffia sempre. Il tremito della bocchetta è il preavviso.
class Getto extends Node2D:
	const AVVISO := 0.8
	const SPINTA := 9.5 * U
	var alto := 5.0 * U
	var caldo := false
	var giu := false
	var periodo := 0.0
	var soffio := 1.6
	var scarto := 0.0
	var acceso := true  # una valvola può chiuderlo
	var forza := 0.0  # da 0 a 1: quanto è alta la colonna adesso
	var stato := "ferma"  # ferma, trema, soffia
	var danno := 12.0
	var _t := 0.0
	var _ciclo := 0.0
	var _bocchetta: AnimatedSprite2D
	var _sbuffi: SpriteFrames
	var _colonna: Node2D

	func _ready() -> void:
		add_to_group("getto")
		_bocchetta = Condotte.sprite(self, "bocchetta", "ferma", 3.0)
		_bocchetta.z_index = -1
		if giu:
			_bocchetta.scale.y = -1.0
		if caldo:
			_bocchetta.modulate = Color(1.25, 0.78, 0.62)
		_sbuffi = Condotte.fotogrammi("sbuffo")
		_colonna = Node2D.new()
		_colonna.z_index = 1
		_colonna.draw.connect(_disegna)
		add_child(_colonna)
		_ciclo = scarto
		_t = randf()
		if periodo <= 0.0:
			forza = 1.0

	func apri() -> void:
		acceso = true

	func chiudi() -> void:
		acceso = false

	func soffia() -> bool:
		return stato == "soffia" and forza > 0.35

	func _physics_process(delta: float) -> void:
		_t += delta
		var prima := stato
		if not acceso:
			stato = "ferma"
		elif periodo <= 0.0:
			stato = "soffia"
		else:
			_ciclo = fmod(_ciclo + delta, periodo)
			var calma := periodo - soffio - AVVISO
			stato = "ferma" if _ciclo < calma else ("trema" if _ciclo < calma + AVVISO else "soffia")
		if stato != prima:
			_bocchetta.play({"ferma": "ferma", "trema": "trema", "soffia": "spruzza"}[stato])
			if Condotte.vicina(self) and periodo > 0.0:
				if stato == "trema":
					Suoni.suona("vapore_avviso", -15.0)
				elif stato == "soffia":
					Suoni.suona("vapore_tubi", -12.0, 0.8 if caldo else 1.0)
		_bocchetta.position.x = roundf(sin(_t * 60.0) * 1.5) if stato == "trema" else 0.0
		forza = move_toward(forza, 1.0 if stato == "soffia" else 0.0, delta * (5.0 if stato == "soffia" else 3.5))
		Vista.ridisegna(_colonna, 600.0)
		if soffia():
			_tocca(delta)

	func _tocca(delta: float) -> void:
		var n := Condotte.nives(self)
		if n == null or not n.is_physics_processing():
			return
		var d := n.global_position - global_position
		if absf(d.x) > 0.62 * U + 8.0:
			return
		var h := alto * forza
		if caldo:
			var testa := 30.0 if n.raccolta or n.accovacciata else 50.0
			if (giu and d.y - testa < h and d.y > 4.0) or (not giu and d.y > -h and d.y < 14.0):
				n.ferisci(danno, global_position + Vector2(0, d.y))
			return
		if n.raccolta or d.y > 14.0 or d.y < -h - 6.0:
			return
		# in cima alla colonna la spinta svanisce: ci si resta sospese
		var k := clampf((d.y + h) / (1.1 * U), -0.3, 1.0)
		if n.velocity.y > -SPINTA * k:  # non frena chi sta già salendo più in fretta, per esempio con un salto
			n.velocity.y = move_toward(n.velocity.y, -SPINTA * k, (n.gravita + 62.0 * U) * delta)
		n.balzo_disponibile = true
		n._accorciabile = false

	func _disegna() -> void:
		if stato == "trema":
			for i in 3:
				var k := fposmod(_t * 2.2 + i * 0.37, 1.0)
				_sbuffo("ciuffo", i, Vector2(sin(i * 4.0 + _t * 5.0) * 7.0, 20.0 + k * 26.0), 0.3 + 0.35 * k, 0.9 - 0.6 * k)
		if forza <= 0.02:
			return
		var h := alto * forza
		var passo := 15.0
		var n := int(h / passo) + 1
		var corsa := fposmod(_t * 230.0, passo)
		var giro := int(floorf(_t * 230.0 / passo))
		for i in range(n, -1, -1):
			var y := i * passo + corsa
			if y > h + 6.0:
				continue
			var q := i - giro
			var k := y / maxf(h, 1.0)
			var largo := lerpf(0.42, 0.86, minf(y / 90.0, 1.0))
			_sbuffo("sbuffo", posmod(q, 3), Vector2(sin(q * 2.4) * (3.0 + 7.0 * k), y + 16.0), largo, clampf((1.08 - k) * 3.5, 0.0, 0.92))

	func _sbuffo(anim: String, i: int, p: Vector2, scala: float, alfa: float) -> void:
		var t := _sbuffi.get_frame_texture(anim, posmod(i, 3))
		var c := Color(1.0, 1.0, 1.0, alfa)
		if caldo:
			c = Color(1.0, 0.62, 0.3, alfa).lerp(Color(0.95, 0.32, 0.2, alfa), clampf(p.y / alto, 0.0, 1.0))
		var m := t.get_size() * scala
		var y := p.y if giu else -p.y
		_colonna.draw_texture_rect(t, Rect2(Vector2(p.x, y) - m * 0.5, m), false, c)


## Tubo che inghiotte la sfera e la spara dall'altra parte. `punti` è il percorso (pixel, ad angoli retti):
## il primo è la bocca d'ingresso, l'ultimo l'uscita. Lo sparo segue una parabola fissa finché Nives tocca
## qualcosa o preme Salto, così arriva sempre dove deve.
class Tubo extends Node2D:
	const R := 22.0
	const GOMITO := 40.0
	var punti := PackedVector2Array()
	var lancio := Vector2(8, 6)  # velocità d'uscita in unità al secondo, Y in alto
	var velocita := 17.0 * U
	var chiuso := false
	var finestra := Vector2.INF  # punto del percorso in cui, rotto il vetro, il tubo perde
	var lancio_finestra := Vector2(4, 15)
	var stato := "vuoto"  # vuoto, dentro, volo
	var viaggi := 0
	var _nives: CharacterBody2D
	var _tratto := 0
	var _vel := Vector2.ZERO
	var _t := 0.0
	var _riposo := 0.0
	var _bocca: AnimatedSprite2D
	var _vetro: Finestra
	var _colpo := 0.0

	func _ready() -> void:
		add_to_group("tubo")
		z_index = -2
		_bocca = Condotte.sprite(self, "bocca", "chiusa" if chiuso else "aperta", 2.0)
		_bocca.position = punti[0] + Vector2(0, 26)
		_bocca.z_index = 1
		if punti.size() > 1 and punti[1].x < punti[0].x:
			_bocca.flip_h = true
		if finestra != Vector2.INF:
			_vetro = Finestra.new()
			_vetro.position = finestra
			add_child(_vetro)
		Partita.vita_persa.connect(_lascia)
		Partita.fine_partita.connect(_lascia)

	func apri() -> void:
		if chiuso:
			chiuso = false
			_bocca.play("aperta")
			Suoni.suona("paratoia", -6.0, 1.3)

	func _exit_tree() -> void:
		_lascia()

	func _physics_process(delta: float) -> void:
		_riposo -= delta
		if _colpo > 0.0:
			_colpo -= delta
			queue_redraw()
		match stato:
			"vuoto":
				var n := Condotte.nives(self)
				if n and not chiuso and _riposo <= 0.0 and n.raccolta and n.is_physics_processing() \
						and absf(n.global_position.x - punti[0].x) < 17.0 and absf(n.global_position.y - punti[0].y - 24.0) < 20.0:
					_inghiotte(n)
			"dentro":
				_scorre(delta)
			"volo":
				_vola(delta)

	func _inghiotte(n: CharacterBody2D) -> void:
		_nives = n
		stato = "dentro"
		_tratto = 1
		viaggi += 1
		n.set_physics_process(false)
		n._sprite.visible = false
		n.global_position = punti[0] + Vector2(0, n.CENTRO_SFERA)
		Suoni.suona("tubo_entra", -5.0)

	func _scorre(delta: float) -> void:
		_nives._invulnerabile = 0.25
		_nives._sprite.visible = false
		var passo := velocita * delta
		var p := _nives.global_position - Vector2(0, _nives.CENTRO_SFERA)
		while passo > 0.0:
			if _vetro and _vetro.rotta and Geometry2D.get_closest_point_to_segment(finestra, p, p.move_toward(punti[_tratto], passo)).distance_to(finestra) < 1.0:
				_spara(finestra, lancio_finestra)
				return
			var d := p.distance_to(punti[_tratto])
			if d > passo:
				p = p.move_toward(punti[_tratto], passo)
				break
			passo -= d
			p = punti[_tratto]
			_tratto += 1
			if _tratto >= punti.size():
				_spara(p, lancio)
				return
		_nives.global_position = p + Vector2(0, _nives.CENTRO_SFERA)

	func _spara(da: Vector2, quanto: Vector2) -> void:
		stato = "volo"
		_t = 0.0
		_colpo = 0.18
		_vel = Vector2(quanto.x, -quanto.y) * U
		_nives.global_position = da + Vector2(0, _nives.CENTRO_SFERA)
		_nives._sprite.visible = true
		_nives._mostra("rotola")
		_nives._sprite.flip_h = _vel.x < 0.0
		_nives._sprite.speed_scale = 2.0
		_nives.verso = 1 if _vel.x >= 0.0 else -1
		Suoni.suona("tubo_spara", -3.0)
		Effetti.scuoti(0.3)
		Effetti.polvere(get_parent(), da)

	func _vola(delta: float) -> void:
		_t += delta
		_nives._invulnerabile = 0.2
		_nives._sprite.visible = true
		_vel.y = minf(_vel.y + _nives.gravita * delta, _nives.caduta_max)
		var urto := _nives.move_and_collide(_vel * delta)
		if urto:
			if urto.get_normal().y > -0.5:
				_vel.x *= 0.2
			_lascia()
		elif _t > 3.0 or (_t > 0.12 and Input.is_action_just_pressed("salto")):
			_nives.balzo_disponibile = true
			_lascia()

	## Rende il comando a Nives.
	func _lascia() -> void:
		if stato == "vuoto":
			return
		var in_volo := stato == "volo"
		stato = "vuoto"
		_riposo = 0.6
		if not is_instance_valid(_nives):
			return
		_nives._sprite.visible = true
		_nives.velocity = _vel if in_volo else Vector2.ZERO
		_nives.velocita_rotola = _nives.velocity.x
		_nives._era_a_terra = false
		_nives._invulnerabile = 0.3
		_nives.set_physics_process(true)

	# --- Disegno: tratti dritti, gomiti, bocca d'uscita ---

	func _draw() -> void:
		var dritto := Condotte.tex("tubo")
		for i in range(1, punti.size()):
			var a := punti[i - 1]
			var b := punti[i]
			var dir := (b - a).normalized()
			var lungo := a.distance_to(b)
			var da := GOMITO if i > 1 else 0.0
			var fino := lungo - (GOMITO if i < punti.size() - 1 else 14.0)
			draw_set_transform(a + dir * da, dir.angle(), Vector2.ONE)
			var x := 0.0
			while x < fino - da:
				var w := minf(108.0, fino - da - x)
				draw_texture_rect_region(dritto, Rect2(x, -R, w, R * 2.0), Rect2(0, 0, w, R * 2.0))
				x += w
			if fino - da > 150.0:
				draw_texture(Condotte.tex("flangia"), Vector2((fino - da) * 0.5 - 15.0, -26.5))
		for i in range(1, punti.size() - 1):
			_gomito(punti[i], (punti[i - 1] - punti[i]).normalized(), (punti[i + 1] - punti[i]).normalized())
		var u := punti[punti.size() - 1]
		var d := (u - punti[punti.size() - 2]).normalized()
		var k := 1.0 + maxf(_colpo, 0.0)
		draw_set_transform(u, d.angle(), Vector2(k, k))
		draw_texture(Condotte.tex("tubo_dx"), Vector2(-26, -24))
		draw_set_transform(Vector2.ZERO)

	## Il gomito disegnato unisce sinistra e alto; gli altri tre si ottengono girandolo.
	func _gomito(p: Vector2, a: Vector2, b: Vector2) -> void:
		var s := a + b
		if s == Vector2.ZERO or a == b:
			return
		var giro := 0.0
		if s.x > 0.0:
			giro = PI * 0.5 if s.y < 0.0 else PI
		elif s.y > 0.0:
			draw_set_transform(p)
			draw_texture(Condotte.tex("gomito_giu"), Vector2(-42, -24))
			return
		draw_set_transform(p, giro)
		draw_texture(Condotte.tex("gomito_su"), Vector2(-42, -39))


## Vetro d'ispezione su un tubo: si rompe a colpi.
class Finestra extends Area2D:
	const COLPI := 5
	var rotta := false
	var _colpi := 0
	var _sprite: AnimatedSprite2D

	func _ready() -> void:
		add_to_group("bersaglio")
		add_to_group("finestra")
		collision_layer = 4
		collision_mask = 0
		z_index = 1
		_sprite = Condotte.sprite(self, "finestra", "intera")
		_sprite.offset.y = -22
		Condotte.forma(self, Vector2(40, 44), Vector2.ZERO)

	func colpisci(danno: int) -> void:
		if rotta:
			return
		_colpi += danno
		Suoni.suona("tintinnio", -10.0, 1.4)
		_sprite.modulate = Color(1.7, 1.7, 1.8)
		create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.1)
		if _colpi >= COLPI:
			rotta = true
			set_deferred("monitorable", false)
			_sprite.play("rotta")
			Suoni.suona("vetro_rotto", -4.0)
			Effetti.scintille(get_parent(), global_position, Color(0.9, 0.9, 1.0))
			Partita.punti(200)


## Valvola: i colpi la girano dalla parte opposta a chi spara. In senso dritto (colpita da sinistra) apre i
## `dritti`, al contrario (colpita da destra) i `rovesci`. Con `dura` > 0 torna indietro dopo quei secondi.
class Valvola extends Area2D:
	const COLPI := 9
	var dritti: Array = []
	var rovesci: Array = []
	var dura := 0.0
	var giro := 0  # da -COLPI a COLPI
	var aperta := 0  # 1 dritta, -1 rovescia
	var resta := 0.0
	var _angolo := 0.0
	var _ultimo := 0.0
	var _orologio := 0.0
	var _tic := 0.0
	var _sprite: AnimatedSprite2D
	var _lancetta: AnimatedSprite2D

	func _ready() -> void:
		add_to_group("bersaglio")
		add_to_group("valvola")
		collision_layer = 4
		collision_mask = 0
		z_index = -1
		Condotte.forma(self, Vector2(34, 46), Vector2(0, -24))
		_sprite = Condotte.sprite(self, "valvola", "valvola", 2.0)
		_lancetta = Condotte.sprite(self, "manometro", "manometro", 0.0)
		_lancetta.position = Vector2(0, -52)

	## Le armi lente e pesanti (Calamita, Eco, Valanga, Folgore) la girano di più a ogni colpo: se no, con
	## una di quelle in mano, tornerebbe indietro prima di aprirsi.
	func colpisci(danno: int) -> void:
		var n := Condotte.nives(self)
		if n == null or _orologio - _ultimo < 0.045:
			return
		var senso := 1 if n.global_position.x < global_position.x else -1
		if aperta == senso:
			resta = dura
			return
		if senso < 0 and rovesci.is_empty() or senso > 0 and dritti.is_empty():
			Suoni.suona("parata", -12.0)
			return
		_ultimo = _orologio
		if signi(giro) == -senso:
			giro = 0
		giro = clampi(giro + senso * clampi(danno, 1, 4), -COLPI, COLPI)
		Suoni.suona("valvola", -9.0, 0.8 + 0.04 * absi(giro))
		if giro == COLPI * senso:
			_apre(senso)

	func urto(_danno: int) -> void:
		for i in 3:
			_ultimo = -1.0
			colpisci(1)

	func _apre(senso: int) -> void:
		aperta = senso
		resta = dura
		Suoni.suona("vapore_tubi", -6.0, 1.3)
		for c in dritti if senso > 0 else rovesci:
			if is_instance_valid(c):
				c.apri()

	func _physics_process(delta: float) -> void:
		_orologio += delta
		if aperta != 0 and dura > 0.0:
			resta -= delta
			_tic -= delta
			if _tic <= 0.0:
				_tic = 0.5 if resta > 2.0 else 0.2
				if Condotte.vicina(self):
					Suoni.suona("tintinnio", -18.0, 0.7)
			if resta <= 0.0:
				for c in dritti if aperta > 0 else rovesci:
					if is_instance_valid(c):
						c.chiudi()
				aperta = 0
				giro = 0
		elif aperta == 0 and giro != 0 and _orologio - _ultimo > 2.2:
			giro -= signi(giro)
			_ultimo = _orologio - 2.1
		var piena := absf(giro) / COLPI
		if aperta != 0 and dura > 0.0:
			piena = clampf(resta / dura, 0.0, 1.0)
		_lancetta.frame = 0 if piena < 0.34 else (1 if piena < 0.99 and piena < 0.67 else 2)
		_angolo = lerp_angle(_angolo, giro * TAU / 6.0, minf(1.0, delta * 14.0))
		_sprite.position.x = roundf(sin(_orologio * 50.0)) if _orologio - _ultimo < 0.1 else 0.0
		Vista.ridisegna(self)

	## Il volante disegnato non gira (è visto di tre quarti): girano i suoi raggi, su un'ellisse.
	func _draw() -> void:
		var c := Vector2(_sprite.position.x, -44.0)
		for i in 2:
			var a := _angolo + i * PI
			var p := c + Vector2(cos(a) * 9.0, sin(a) * 3.4)
			draw_circle(p, 2.0, Color(1.0, 0.78, 0.4))


## Saracinesca: chiude un passaggio alto poco più di due unità. La Calamita la piega (gruppo "metallo").
class Paratoia extends StaticBody2D:
	var aperta := false
	var piegata := false
	var _sprite: AnimatedSprite2D
	var _forma: CollisionShape2D

	func _ready() -> void:
		add_to_group("paratoia")
		add_to_group("metallo")
		collision_layer = 1
		collision_mask = 0
		z_index = -1
		_forma = Condotte.forma(self, Vector2(22, 72), Vector2(0, -34))
		_sprite = Condotte.sprite(self, "paratoia", "chiusa")

	func apri() -> void:
		if aperta:
			return
		aperta = true
		_forma.set_deferred("disabled", true)
		_sprite.play("piegata" if piegata else "aperta")
		Suoni.suona("paratoia", -4.0)

	func chiudi() -> void:
		if not aperta or piegata:
			return
		var n := Condotte.nives(self)
		if n and absf(n.global_position.x - global_position.x) < 30.0 and absf(n.global_position.y - global_position.y) < 70.0:
			get_tree().create_timer(0.3).timeout.connect(chiudi)  # non si chiude addosso a Nives
			return
		aperta = false
		_forma.set_deferred("disabled", false)
		_sprite.play("chiusa")
		Suoni.suona("paratoia", -4.0, 0.8)

	func piega() -> void:
		if not piegata:
			piegata = true
			aperta = false
			apri()


## Freccia tracciata col sale sul muro.
class Freccia extends Node2D:
	func _ready() -> void:
		z_index = -3

	func _draw() -> void:
		var c := Color(0.9, 0.87, 0.84, 0.85)
		for q in [Vector2(0, 0), Vector2(1, 2)]:
			draw_line(Vector2(20, 1) + q, Vector2(-16, -1) + q, c, 3.0)
			draw_line(Vector2(-18, -1) + q, Vector2(-6, -11) + q, c, 3.0)
			draw_line(Vector2(-18, -1) + q, Vector2(-7, 9) + q, c, 3.0)
		for i in 7:
			draw_rect(Rect2(-14 + i * 5, 6 + (i * 7) % 5, 2, 3 + (i * 5) % 7), Color(c, 0.6))
