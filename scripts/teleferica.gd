class_name Teleferica
extends RefCounted
## Oggetti delle teleferiche abbandonate (bioma B, livello 2 «Le Teleferiche»): funi, vagoni
## appesi (cabine, benne, pianali) che fanno da piattaforme mobili, piloni a traliccio,
## raffiche di vento d'alta quota con le maniche a vento che le annunciano.
## Grafica dalle tavole di Francesco (assets/b_2_monte/scena, ritagliate da tools/ritaglia_monte2.py).
## Sono classi interne: b_livello2.gd le crea con i suoi costruttori. Pixel, Y in basso.

const U := 29.0
const FERRO := Color(0.69, 0.39, 0.27)
const FERRO_SCURO := Color(0.35, 0.2, 0.17)
const BORDO := Color(0.16, 0.09, 0.09)
const VERDERAME := Color(0.38, 0.56, 0.5)
const SALE := Color(0.92, 0.9, 0.94)
const VETRO := Color(0.6, 0.44, 0.78)
## Distanza (unità) fra la fune e il tetto (o il fondo) di ogni vagone, presa dagli sprite.
const APPESO := {"cabina": 1.25, "benna": 1.3, "pianale": 1.95}
const LARGO := {"cabina": 2.7, "benna": 1.8, "pianale": 3.8}


const CARTELLA := "res://assets/b_2_monte/"
static var _manifesto := {}
static var _cache := {}


## Un elemento di scena ritagliato dalle tavole di Francesco (assets/b_2_monte/scena).
static func tex(nome: String) -> Texture2D:
	return load(CARTELLA + "scena/" + nome + ".png")


## Le animazioni di una creatura (assets/b_2_monte/animazioni.json, strisce rivolte a sinistra).
static func fotogrammi(nome: String) -> SpriteFrames:
	if _cache.has(nome):
		return _cache[nome]
	if _manifesto.is_empty():
		_manifesto = JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + "animazioni.json"))
	var d: Dictionary = _manifesto[nome]
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim in d["animations"]:
		var a: Dictionary = d["animations"][anim]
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


## Sprite di una creatura, già con le sue animazioni.
static func sprite(padre: Node, nome: String, pos: Vector2) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = fotogrammi(nome)
	s.position = pos
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	padre.add_child(s)
	return s


## Punto della fune da `a` a `b` (pixel) con la freccia `sag` al centro, al parametro t (0..1).
static func punto(a: Vector2, b: Vector2, sag: float, t: float) -> Vector2:
	return a.lerp(b, t) + Vector2(0, sag * sin(PI * t))


## Parametro t della fune che sta sopra la x data (le funi non tornano indietro in x).
static func t_di_x(a: Vector2, b: Vector2, x: float) -> float:
	return clampf((x - a.x) / (b.x - a.x), 0.0, 1.0)


## Vero se Nives sta in piedi (o rotola) sopra il corpo, entro mezza larghezza.
static func nives_sopra(n: Node2D, corpo: Node2D, mezza: float, quota_cima: float) -> bool:
	if n == null:
		return false
	var dx := absf(n.global_position.x - corpo.global_position.x)
	var dy: float = n.global_position.y - quota_cima
	return dx < mezza + 6.0 and dy > -6.0 and dy < 4.0 and n.is_on_floor()


## Fune d'acciaio: la treccia della tavola di Francesco, ripetuta lungo la curva.
class Fune extends Node2D:
	var a := Vector2.ZERO  # pixel, coordinate del livello
	var b := Vector2.ZERO
	var sag := 20.0
	var doppia := true  # due funi parallele (portante e traente)
	var capi := Vector2(-INF, INF)  # x (pixel) fra cui si disegna: i suoi due sostegni. La curva resta quella da a a b

	func _ready() -> void:
		z_index = -2
		var tex := Teleferica.tex("fune")
		for off in ([0.0, 7.0] if doppia else [0.0]):
			var l := Line2D.new()
			l.texture = tex
			l.texture_mode = Line2D.LINE_TEXTURE_TILE
			l.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			l.width = 6.0 if off == 0.0 else 4.0
			if off > 0.0:
				l.default_color = Color(0.8, 0.76, 0.8)
			var da := ((capi.x if is_finite(capi.x) else a.x) - a.x) / (b.x - a.x)
			var fino := ((capi.y if is_finite(capi.y) else b.x) - a.x) / (b.x - a.x)
			var n := maxi(int(absf(b.x - a.x) / 24.0), 8)
			for k in n + 1:
				l.add_point(Teleferica.punto(a, b, sag, lerpf(da, fino, float(k) / n)) + Vector2(0, off) - position)
			add_child(l)


## Vagone appeso alla fune: va e viene fra t0 e t1 con una sosta ai capi. Sul tetto (o sul fondo
## della benna) si sta in piedi: è la piattaforma mobile delle teleferiche.
##   stile "cabina": cabina passeggeri, tetto piatto largo 2,6 unità.
##   stile "benna": benna del minerale, più stretta; se `ribalta`, poco dopo che Nives ci sale
##     si rovescia (non regge più) e dopo qualche secondo torna dritta.
##   stile "pianale": pianale del carico appeso a quattro catene, largo 4 unità.
class Vagone extends AnimatableBody2D:
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var sag := 20.0
	var t0 := 0.0
	var t1 := 1.0
	var periodo := 8.0  # andata e ritorno, secondi
	var sosta := 1.2  # ferma ai capi
	var scarto := 0.0  # 0..1: fase di partenza
	var appeso := -1.0  # unità fra la fune e il tetto (se negativa, quella dello stile)
	var stile := "cabina"
	var ribalta := false
	var fermo := false  # vagone fermo a metà fune (solo t0)
	var t_attuale := 0.0
	var _orologio := 0.0
	var _n: Node2D
	var _forma: CollisionShape2D
	var _ribalta_t := -1.0
	var _giu := 0.0  # secondi in cui resta rovesciata
	var _inclina := 0.0  # radianti, solo disegno
	var _sprite: Sprite2D

	func larga() -> float:
		return LARGO[stile] * U

	func _ready() -> void:
		add_to_group("vagone")
		if appeso < 0.0:
			appeso = APPESO[stile]
		_sprite = Sprite2D.new()
		_sprite.texture = Teleferica.tex(stile)
		_sprite.centered = false
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_sprite)
		process_physics_priority = -1  # prima di Nives: lei parte dalla posizione nuova del tetto
		sync_to_physics = false
		_forma = CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(larga(), 0.4 * U)
		_forma.shape = r
		_forma.position.y = 0.2 * U
		_forma.one_way_collision = true
		_forma.one_way_collision_margin = 8.0
		add_child(_forma)
		_orologio = scarto * periodo
		t_attuale = _t_ora()
		global_position = _posizione(t_attuale)

	func _t_ora() -> float:
		if fermo:
			return t0
		var corsa := maxf(periodo * 0.5 - sosta, 0.1)
		var u := fposmod(_orologio, periodo)
		var k := 0.0
		if u < sosta:
			k = 0.0
		elif u < sosta + corsa:
			k = (u - sosta) / corsa
		elif u < 2.0 * sosta + corsa:
			k = 1.0
		else:
			k = 1.0 - (u - 2.0 * sosta - corsa) / corsa
		k = 0.5 - 0.5 * cos(k * PI)
		return lerpf(t0, t1, k)

	## Posizione del tetto (pixel) al parametro t della fune.
	func _posizione(t: float) -> Vector2:
		return Teleferica.punto(a, b, sag, t) + Vector2(0, appeso * U)

	func cima() -> float:
		return global_position.y

	func _physics_process(delta: float) -> void:
		_orologio += delta
		if _n == null:
			_n = get_tree().get_first_node_in_group("giocatrice")
		t_attuale = _t_ora()
		var nuova := _posizione(t_attuale)
		var vel := (nuova - global_position) / maxf(delta, 0.001)
		global_position = nuova
		constant_linear_velocity = vel
		# la benna ondeggia appena si muove, molto quando si rovescia
		_inclina = lerpf(_inclina, sin(_orologio * 1.7) * 0.03, clampf(delta * 6.0, 0, 1))
		if ribalta:
			_gestisci_ribalta(delta)
		_aggiorna_sprite()

	func _gestisci_ribalta(delta: float) -> void:
		if _giu > 0.0:
			_giu -= delta
			if _giu <= 0.0:
				_forma.set_deferred("disabled", false)
				Suoni.suona("frenata", -12.0, 1.3)
			return
		if _ribalta_t < 0.0:
			if Teleferica.nives_sopra(_n, self, larga() * 0.5, cima()):
				_ribalta_t = 0.0
				Suoni.suona("parata", -12.0, 0.6)
			return
		_ribalta_t += delta
		_inclina = sin(_ribalta_t * 40.0) * 0.05 * _ribalta_t
		if _ribalta_t > 0.7:
			_ribalta_t = -1.0
			_giu = 2.4
			_forma.set_deferred("disabled", true)
			Suoni.suona("schianto", -10.0, 1.4)
			Effetti.polvere(get_parent(), global_position + Vector2(0, 8))

	func rovesciata() -> bool:
		return _giu > 0.0

	## Riga della fune (in alto) negli sprite di ogni stile: lì sta il perno su cui ondeggiano.
	const RIGA_FUNE := {"cabina": 6.0, "benna": 4.0, "pianale": 6.0}

	func _draw() -> void:
		# niente da disegnare a mano: lo sprite segue la fune e ondeggia sul carrello
		pass

	func _aggiorna_sprite() -> void:
		var nome := stile
		if stile == "benna" and ribalta:
			if _giu > 0.0:
				nome = "benna_rovesciata"
			elif _ribalta_t >= 0.0:
				nome = "benna_inclinata"
		var t := Teleferica.tex(nome)
		if _sprite.texture != t:
			_sprite.texture = t
		_sprite.position = Vector2(0, -appeso * U)
		_sprite.offset = Vector2(-round(t.get_width() * 0.5), -RIGA_FUNE[stile])
		_sprite.rotation = _inclina


## Pilone a traliccio: zoccolo, tronco ripetuto e testa con le ruote, dalla tavola di Francesco.
## Le traverse su cui si sale sono piattaforme del livello (travi di ferro).
class Pilone extends Node2D:
	const RULLI := 34.0  # pixel dalla cima della testa ai rulli su cui corre la fune
	var alto := 10.0  # unità
	var largo := 2.2  # unità, alla base (solo per chi lo costruisce)
	var traverse: Array = []
	var rulli: Array = []  # quote (unità sopra la base) di altre teste più in basso, per le funi che passano a mezza altezza

	func _ready() -> void:
		z_index = -2
		var h := alto * U
		var base := Teleferica.tex("pilone_base")
		var testa := Teleferica.tex("pilone_testa")
		var mezzo := Teleferica.tex("pilone_mezzo")
		var cima := -h - 18.0  # i rulli stanno 16 pixel sotto `alto`
		var fine_testa := cima + testa.get_height() - 4.0
		var inizio_base := -base.get_height() + 6.0
		if inizio_base > fine_testa:
			var r := TextureRect.new()
			r.texture = mezzo
			r.stretch_mode = TextureRect.STRETCH_TILE
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			r.position = Vector2(-mezzo.get_width() * 0.5, fine_testa - 2.0)
			r.size = Vector2(mezzo.get_width(), inizio_base - fine_testa + 4.0)
			add_child(r)
		var pezzi := [[base, Vector2(-base.get_width() * 0.5, -base.get_height() + 4.0)], [testa, Vector2(-testa.get_width() * 0.5, cima)]]
		for q in rulli:
			pezzi.append([testa, Vector2(-testa.get_width() * 0.5, -float(q) * U - RULLI)])
		for d in pezzi:
			var sp := Sprite2D.new()
			sp.texture = d[0]
			sp.centered = false
			sp.position = d[1]
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(sp)


## Raffiche d'alta quota: calma, avviso (le maniche si gonfiano, passano le prime strisce di sale),
## poi la raffica che spinge Nives. Soffia solo nei tratti dichiarati e mai su chi è in aria sopra
## un baratro (vedi `vuoti`); su un vagone spinge la metà. Le maniche a vento la leggono da qui.
class Raffiche extends Node2D:
	const CALMA := 5.0
	const AVVISO := 1.6
	const DURATA := 3.6
	var forza := 6.0 * U  # pixel/s²: nella corsa sposta l'obiettivo di 0,4 × forza
	var tratti: Array = []  # [x0, x1, verso] in pixel; verso -1 = soffia verso sinistra
	var vuoti: Array = []  # [x0, x1] in pixel: lì, in aria, niente vento
	var intensita := 0.0  # 0..1
	var verso := -1.0
	var fase := "calma"
	var _t := 0.0
	var _n: CharacterBody2D
	var _strisce: CPUParticles2D

	func _ready() -> void:
		add_to_group("raffiche")
		process_physics_priority = -2  # prima di Nives
		var strato := CanvasLayer.new()
		strato.layer = 3
		add_child(strato)
		_strisce = CPUParticles2D.new()
		_strisce.position = Vector2(320, 180)
		_strisce.amount = 90
		_strisce.lifetime = 0.7
		_strisce.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_strisce.emission_rect_extents = Vector2(360, 170)
		_strisce.spread = 3.0
		_strisce.gravity = Vector2.ZERO
		_strisce.initial_velocity_min = 650.0
		_strisce.initial_velocity_max = 900.0
		_strisce.scale_amount_min = 1.0
		_strisce.scale_amount_max = 2.0
		_strisce.color = Color(0.95, 0.93, 1.0, 0.7)
		_strisce.color_ramp = Cicli.dissolvenza()
		_strisce.emitting = false
		strato.add_child(_strisce)

	func tratto_di(x: float) -> Array:
		for t in tratti:
			if x >= t[0] and x <= t[1]:
				return t
		return []

	func _physics_process(delta: float) -> void:
		if _n == null:
			_n = get_tree().get_first_node_in_group("giocatrice")
			if _n == null:
				return
		var tr := tratto_di(_n.global_position.x)
		if tr.is_empty():
			# fuori dai tratti ventosi il ciclo riparte da capo: entrando c'è sempre la calma
			_t = 0.0
			fase = "calma"
			intensita = move_toward(intensita, 0.0, delta * 2.0)
		else:
			verso = tr[2]
			_t += delta
			var giro := fposmod(_t, CALMA + AVVISO + DURATA)
			if giro < CALMA:
				fase = "calma"
				intensita = move_toward(intensita, 0.0, delta * 2.0)
			elif giro < CALMA + AVVISO:
				if fase != "avviso":
					Suoni.suona("raffica", -6.0)
				fase = "avviso"
				intensita = move_toward(intensita, 0.25, delta)
			else:
				fase = "raffica"
				intensita = move_toward(intensita, 1.0, delta * 3.0)
		_strisce.emitting = intensita > 0.15
		Suoni.vento(intensita * 0.7)
		_strisce.direction = Vector2(verso, 0.04)
		var spinta := forza * verso * (intensita if fase == "raffica" else 0.0)
		if not _n.is_on_floor():
			for v in vuoti:
				if _n.global_position.x > v[0] and _n.global_position.x < v[1]:
					spinta = 0.0
		elif _su_vagone():
			spinta *= 0.5
		_n.vento = spinta

	func _su_vagone() -> bool:
		for i in _n.get_slide_collision_count():
			var c := _n.get_slide_collision(i).get_collider()
			if c and c.is_in_group("vagone"):
				return true
		return false


## Manica a vento: si gonfia con le raffiche (tre disegni della tavola). Avvisa prima della spinta.
class Manica extends Node2D:
	var _r: Node
	var _sp: Sprite2D

	func _ready() -> void:
		z_index = -1
		_sp = Sprite2D.new()
		_sp.centered = false
		_sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sp.texture = Teleferica.tex("manica_0")
		_sp.offset = Vector2(-2, -48)
		add_child(_sp)

	func _process(_delta: float) -> void:
		if _r == null:
			_r = get_tree().get_first_node_in_group("raffiche")
		var k: float = _r.intensita if _r else 0.0
		var v: float = _r.verso if _r else -1.0
		_sp.texture = Teleferica.tex("manica_%d" % (0 if k < 0.3 else (1 if k < 0.7 else 2)))
		# il disegno punta a destra: col vento verso sinistra si gira attorno al palo
		_sp.flip_h = v < 0.0
		_sp.offset = Vector2(-_sp.texture.get_width() + 2.0 if v < 0.0 else -2.0, -48.0)


## Contrappeso chiodato (dalla tavola in più di Francesco): pende da un cavo sopra il passaggio,
## trema (preavviso), cade di colpo fino al suolo, resta giù un attimo e risale piano.
## Schiaccia chi sta sotto quando cade o è a terra, anche a sfera: si passa quando è su, oppure
## saltandolo quando è a terra. Ferisce solo il ferro: gancio e cavo si attraversano senza danno.
class Maglio extends Node2D:
	const FERRO := 28.0  # pixel: altezza del blocco di ferro, senza gancio e cavo
	var alto := 4.0  # unità: altezza del contrappeso sopra il suolo quando è su
	var scarto := 0.0  # 0..1: fase del ciclo
	const ATTESA := 1.8
	const SCUOTE := 0.55
	const GIU := 0.8
	const SALE := 1.3
	var fase := "su"
	var _t := 0.0
	var _y := 0.0  # pixel sopra il suolo del fondo del contrappeso
	var _v := 0.0
	var _sp: Sprite2D
	var _n: Node2D

	func _ready() -> void:
		z_index = 1
		_y = alto * U
		_t = scarto * (ATTESA + SCUOTE + GIU + SALE)
		_sp = Sprite2D.new()
		_sp.texture = Teleferica.tex("contrappeso_appeso")
		_sp.centered = false
		_sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_sp)

	func _physics_process(delta: float) -> void:
		if _n == null:
			_n = get_tree().get_first_node_in_group("giocatrice")
		_t += delta
		var scossa := 0.0
		match fase:
			"su":
				if _t >= ATTESA:
					fase = "scuote"
					_t = 0.0
					Suoni.suona("carica", -10.0, 0.5)
			"scuote":
				scossa = sin(_t * 60.0) * 1.5
				if _t >= SCUOTE:
					fase = "cade"
					_t = 0.0
					_v = 0.0
			"cade":
				_v += 60.0 * U * delta
				_y = maxf(_y - _v * delta, 0.0)
				if _y <= 0.0:
					fase = "giu"
					_t = 0.0
					Suoni.suona("schianto", -6.0, 0.7)
					Effetti.polvere(get_parent(), global_position)
					Effetti.scuoti(0.25)
			"giu":
				if _t >= GIU:
					fase = "sale"
					_t = 0.0
			"sale":
				_y = minf(_y + alto * U / SALE * delta, alto * U)
				if _y >= alto * U:
					fase = "su"
					_t = 0.0
		var tex := _sp.texture
		_sp.position = Vector2(-tex.get_width() * 0.5 + scossa, -_y - tex.get_height())
		if fase in ["cade", "giu"] and _n and _schiaccia():
			_n.ferisci(20.0, global_position + Vector2(0, -_y - 20.0))
		Vista.ridisegna(self, 900.0)

	## Il blocco di ferro che cade (o appena caduto) tocca Nives. Chi ha i piedi più in alto del
	## blocco è all'altezza del gancio o del cavo, che non feriscono.
	func _schiaccia() -> bool:
		var w := _sp.texture.get_width() * 0.5 - 4.0
		var dx := absf(_n.global_position.x - global_position.x)
		var testa: float = global_position.y - _n.global_position.y + (0.9 if _n.raccolta else 1.8) * U
		return dx < w + 6.0 and _y < testa and _n.global_position.y > global_position.y - _y - FERRO

	func _draw() -> void:
		# il cavo che sale fuori dallo schermo
		var cima := -_y - _sp.texture.get_height() + 4.0
		draw_line(Vector2(0, cima), Vector2(0, cima - 14.0 * U), BORDO, 3.0)
		draw_line(Vector2(0, cima), Vector2(0, cima - 14.0 * U), Color(0.42, 0.36, 0.4), 1.0)

	func pericoloso() -> bool:
		return fase in ["cade", "giu"]


## Passerella di assi (dalla tavola in più): regge, ma poco dopo che ci si sale si crepa e si
## spezza; qualche secondo dopo è di nuovo intera (le assi di ricambio della stazione).
class Passerella extends StaticBody2D:
	var larga := 3.2  # unità
	var _forma: CollisionShape2D
	var _sp: Sprite2D
	var _n: Node2D
	var _t := -1.0  # da quando Nives ci sta sopra
	var _rotta := 0.0  # secondi che mancano al ripristino

	func _ready() -> void:
		add_to_group("passerella")
		_forma = CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(larga * U, 0.4 * U)
		_forma.shape = r
		_forma.position.y = 0.2 * U
		_forma.one_way_collision = true
		_forma.one_way_collision_margin = 6.0
		add_child(_forma)
		_sp = Sprite2D.new()
		_sp.centered = false
		_sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_sp)
		_mostra("passerella_intera")

	func _mostra(nome: String) -> void:
		var t := Teleferica.tex(nome)
		_sp.texture = t
		_sp.scale = Vector2(larga * U / t.get_width(), 1.0)
		_sp.position = Vector2(-larga * U * 0.5, -3.0)

	func rotta() -> bool:
		return _rotta > 0.0

	func _physics_process(delta: float) -> void:
		if _n == null:
			_n = get_tree().get_first_node_in_group("giocatrice")
		if _rotta > 0.0:
			_rotta -= delta
			_sp.modulate.a = clampf(_sp.modulate.a - delta * 1.5, 0.0, 1.0)
			if _rotta <= 0.0:
				_forma.set_deferred("disabled", false)
				_mostra("passerella_intera")
				_sp.modulate.a = 1.0
			return
		if _t < 0.0:
			if Teleferica.nives_sopra(_n, self, larga * U * 0.5, global_position.y):
				_t = 0.0
				Suoni.suona("sgretola", -10.0, 1.3)
			return
		_t += delta
		if _t > 0.35 and _sp.texture != Teleferica.tex("passerella_crepata"):
			_mostra("passerella_crepata")
			Suoni.suona("sgretola", -8.0, 1.0)
		if _t > 0.8:
			_t = -1.0
			_rotta = 4.0
			_mostra("passerella_rotta")
			_forma.set_deferred("disabled", true)
			Suoni.suona("schianto", -10.0, 1.5)
			Effetti.polvere(get_parent(), global_position)
