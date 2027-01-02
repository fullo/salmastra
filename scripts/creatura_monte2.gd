extends Area2D
## Creature nuove delle teleferiche (bioma B, livello 2). Stessa interfaccia delle altre
## (mostro.gd, creatura_porto.gd): gruppi "bersaglio" e "creatura", colpisci(), urto(),
## attivo, specie, danno_contatto. Sprite dalle tavole di Francesco (assets/b_2_monte, rivolti a sinistra).
##   Manutentore: drone di riparazione appeso a una fune. Scorre avanti e indietro; quando Nives
##     gli passa sotto si ferma, l'occhio si accende e lascia cadere un bullone rovente
##     (un segno a terra mostra dove). Si colpisce sempre.
##   Rocchetto: tamburo d'argano che cammina. Quando Nives è davanti e vicina, la lampada si
##     accende (preavviso) e frusta il cavo col gancio, rasoterra: si salta. Mentre carica, di
##     fronte para i colpi col tamburo che gira; da dietro, o mentre frusta, è scoperto.

const U := 29.0
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")

@export var specie := "manutentore"
var vita := 4
var vita_max := 4
var attivo := true
var danno_contatto := 12.0
var premio := ""
var boss: Node = null
# manutentore: la sua fune
var fune_a := Vector2.ZERO  # pixel
var fune_b := Vector2.ZERO
var fune_sag := 20.0
var t_min := 0.1
var t_max := 0.9
var velocita := 2.2 * U
# rocchetto: dove cammina (pixel)
var x_min := -INF
var x_max := INF

var stato := ""
var verso := -1.0
var _t := 0.0
var _tf := 0.5  # parametro sulla fune
var _attesa := 0.0
var _ricarica := 0.0
var _frusta := 0.0  # 0..1 quanto è fuori il cavo
var _lampo := 0.0
var _forma: CollisionShape2D
var _colpo: Area2D  # il cavo del rocchetto
var _nives: Node2D
var _sprite: AnimatedSprite2D
# manutentore: il corpo pende dalla ruota e oscilla; la ruota gira sulla fune
var _pendolo: Node2D
var _ruota: Sprite2D
var _ang := 0.0
var _vang := 0.0
var _x_prima := 0.0
var _vx := 0.0
const RUOTA_C := Vector2(29.5, 12.0)  # centro della ruota nella cella 61x61 della tavola
const RUOTA_R := 8.5
# rocchetto: quanto avanza a ogni fotogramma della camminata (media 1)
const PASSO_ROCCHETTO := [0.3, 0.5, 1.0, 2.0, 1.9, 0.3]

const VITA := {"manutentore": 4, "rocchetto": 7}
const PUNTI := {"manutentore": 250, "rocchetto": 350}
const DANNO := {"manutentore": 10.0, "rocchetto": 14.0}
const PORTATA := 2.3  # rocchetto: lunghezza del cavo (unità)


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("creatura")
	LuceMostri.accendi(self, specie)
	collision_layer = 4
	collision_mask = 2
	vita_max = Partita.vita_mostro(VITA[specie])
	vita = vita_max
	danno_contatto = DANNO[specie]
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	_forma.shape = r
	add_child(_forma)
	Sagoma.segui(self)
	_t = randf() * 3.0
	if specie == "manutentore":
		# la ruota del carrello sta sulla fune, il corpo pende sotto
		# il perno è il centro della ruota, sull'origine (la fune)
		_pendolo = Node2D.new()
		add_child(_pendolo)
		_sprite = Teleferica.sprite(_pendolo, "manutentore", Vector2(0.5, 18.5))
		_sprite.speed_scale = Partita.ritmo
		_ruota = Sprite2D.new()
		_ruota.texture = _tex_ruota(_sprite.sprite_frames.get_frame_texture("scorre", 0))
		_ruota.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_ruota)
		r.size = Vector2(28, 26)
		_forma.position.y = 0.85 * U
		_tf = clampf(Teleferica.t_di_x(fune_a, fune_b, position.x), t_min, t_max)
		position = Teleferica.punto(fune_a, fune_b, fune_sag, _tf)
		stato = "scorre"
		_x_prima = position.x
	else:
		_sprite = Teleferica.sprite(self, "rocchetto", Vector2(0, -24))
		_sprite.speed_scale = Partita.ritmo
		r.size = Vector2(36, 38)
		_forma.position.y = -19
		stato = "cammina"
		_colpo = Area2D.new()
		_colpo.collision_layer = 0
		_colpo.collision_mask = 2
		var f := CollisionShape2D.new()
		var rc := RectangleShape2D.new()
		rc.size = Vector2(PORTATA * U, 10)
		f.shape = rc
		_colpo.add_child(f)
		_colpo.monitoring = false
		add_child(_colpo)


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_t += delta
	_attesa -= delta
	_ricarica -= delta
	_lampo = maxf(_lampo - delta * 3.0, 0.0)
	if not attivo:
		return
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		if _nives == null:
			return
	if specie == "manutentore":
		_manutentore(delta)
		_oscilla(delta)
	else:
		_rocchetto(delta)
	for b in get_overlapping_bodies():
		if Sagoma.tocca(self, b):
			_su_corpo(b)
	_anima()
	Vista.ridisegna(self, 900.0)


func _anima() -> void:
	var nome := stato
	if specie == "manutentore" and stato == "mira" and _attesa < 0.15:
		nome = "lascia"
	if _sprite.animation != nome or not _sprite.is_playing():
		if _sprite.animation != nome:
			_sprite.play(nome)
	_sprite.flip_h = verso > 0.0


# --- Manutentore -------------------------------------------------------------------

## Ritaglia la ruota (un disco) dal primo fotogramma: girando sopra il corpo fa vedere
## che il carrello rotola sulla fune invece di scivolare.
static func _tex_ruota(cella: Texture2D) -> Texture2D:
	var img := cella.get_image()
	if img.is_compressed():
		img.decompress()
	var lato := int(ceil(RUOTA_R * 2.0)) + 1
	var r := Image.create(lato, lato, false, Image.FORMAT_RGBA8)
	var c := Vector2(lato, lato) * 0.5
	for y in lato:
		for x in lato:
			if Vector2(x + 0.5, y + 0.5).distance_to(c) <= RUOTA_R:
				var sx := int(RUOTA_C.x - c.x + x)
				var sy := int(RUOTA_C.y - c.y + y)
				if sx >= 0 and sy >= 0 and sx < img.get_width() and sy < img.get_height():
					r.set_pixel(x, y, img.get_pixel(sx, sy))
	return ImageTexture.create_from_image(r)


## Il corpo pende dalla ruota come un pendolo: quando va si inclina all'indietro, quando
## si ferma o gira oscilla in avanti; la ruota gira quanto ha percorso.
func _oscilla(delta: float) -> void:
	var dx := position.x - _x_prima
	_x_prima = position.x
	_vx = lerpf(_vx, dx / maxf(delta, 0.001), 0.5)
	var meta := clampf(-_vx / (velocita * 1.0), -1.0, 1.0) * 0.16
	_vang += (-(_ang - meta) * 38.0 - _vang * 2.6) * delta
	_ang += _vang * delta
	_pendolo.rotation = _ang + sin(_t * 2.3) * 0.025
	_ruota.rotation -= dx / RUOTA_R  # rotola sul bordo alto, sotto la fune
	var specchio := _sprite.flip_h
	# la ruota della tavola non sta proprio al centro della cella
	var cx := 0.5 + (RUOTA_C.x - 30.5) * (-1.0 if specchio else 1.0)
	_ruota.position = Vector2(cx, 18.5 + RUOTA_C.y - 30.5)
	_pendolo.position = _ruota.position
	_sprite.position = Vector2(0.5, 18.5) - _ruota.position
	_ruota.flip_h = specchio


func _manutentore(delta: float) -> void:
	var d := _nives.global_position - global_position
	match stato:
		"scorre":
			var passo := velocita * delta / maxf(absf(fune_b.x - fune_a.x), 1.0)
			_tf += passo * verso
			if _tf <= t_min:
				_tf = t_min
				verso = 1.0
			elif _tf >= t_max:
				_tf = t_max
				verso = -1.0
			position = Teleferica.punto(fune_a, fune_b, fune_sag, _tf)
			# Nives sotto, in un raggio: si ferma e prende la mira
			if _ricarica <= 0.0 and absf(d.x + verso * 0.6 * U) < 1.4 * U and d.y > 1.5 * U and d.y < 14.0 * U:
				stato = "mira"
				_attesa = 0.45
				Suoni.suona("carica", -10.0, 1.6)
				_segno(d)
		"mira":
			_lampo = 1.0
			if _attesa <= 0.0:
				_lascia_bullone()
				stato = "scorre"
				_ricarica = 2.0


## Dove cadrà il bullone: il punto del terreno sotto il drone (un raggio verso il basso).
func _segno(_d: Vector2) -> void:
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, 1.35 * U), global_position + Vector2(0, 20.0 * U), 1)
	var r := get_world_2d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return
	var s := SegnoBullone.new()
	s.position = r["position"] - get_parent().global_position
	s.durata = 0.45 + sqrt(2.0 * (r["position"].y - global_position.y - 1.35 * U) / (24.0 * U))
	get_parent().add_child(s)


func _lascia_bullone() -> void:
	var p := ProiettileNemico.new()
	p.aspetto = "dardo"
	p.velocita = Vector2(0, 2.0 * U)
	p.gravita = 24.0 * U
	p.danno = 12.0
	p.durata = 2.5
	p.position = position + Vector2(0, 1.35 * U)
	get_parent().add_child(p)
	# il bullone rovente della tavola della Cabina Madre al posto del dardo
	p._sprite.sprite_frames = Teleferica.fotogrammi("colpi_cabina")
	p._sprite.play("bullone")
	_sprite.play("lascia")


# --- Rocchetto ---------------------------------------------------------------------

func _rocchetto(delta: float) -> void:
	var d := _nives.global_position - global_position
	match stato:
		"cammina":
			# avanza solo mentre il piede è alzato (fotogrammi 2-4 della tavola): così i
			# piedi non strisciano sul terreno
			var f := _sprite.frame if _sprite.animation == "cammina" else 0
			position.x += verso * PASSO_ROCCHETTO[f] * 1.05 * U * delta
			if position.x < x_min:
				position.x = x_min
				verso = 1.0
			elif position.x > x_max:
				position.x = x_max
				verso = -1.0
			if _ricarica <= 0.0 and absf(d.y) < 1.5 * U and absf(d.x) < 3.6 * U:
				verso = signf(d.x) if d.x != 0.0 else verso
				stato = "carica"
				_attesa = 0.55
				Suoni.suona("carica", -8.0, 0.8)
		"carica":
			_lampo = 1.0
			if _attesa <= 0.0:
				stato = "frusta"
				_attesa = 0.5
				Suoni.suona("filo", -2.0, 0.6)
		"frusta":
			# il cavo esce in fretta, resta un attimo e torna
			var k := 1.0 - _attesa / 0.5
			_frusta = clampf(k * 3.0, 0.0, 1.0) if k < 0.6 else clampf((1.0 - k) / 0.4, 0.0, 1.0)
			_colpo.monitoring = _frusta > 0.5
			_colpo.position = Vector2(verso * (0.5 + PORTATA * 0.5 * _frusta) * U, -0.35 * U)
			if _colpo.monitoring:
				for b in _colpo.get_overlapping_bodies():
					if b.is_in_group("giocatrice"):
						b.ferisci(danno_contatto, global_position)
			if _attesa <= 0.0:
				_frusta = 0.0
				_colpo.monitoring = false
				stato = "cammina"
				_ricarica = 1.6


# --- Contatti e danni ----------------------------------------------------------------

func _su_corpo(corpo: Node) -> void:
	if attivo and corpo.has_method("tocca_nemico"):
		corpo.tocca_nemico(self)


## Il rocchetto che carica para di fronte: il tamburo che gira devia i colpi.
func guscio_chiuso() -> bool:
	return attivo and specie == "rocchetto" and stato == "carica" and _nives and signf(_nives.global_position.x - global_position.x) == verso


func colpisci(danno: int) -> void:
	if not attivo:
		return
	if guscio_chiuso() and not DatiArmi.trapassa:
		Suoni.suona("parata", -8.0)
		return
	_ferisci(danno)


func urto(danno: int) -> void:
	if attivo:
		_ferisci(danno)


func _ferisci(danno: int) -> void:
	vita -= danno
	Suoni.suona("colpo_boss", -12.0, 1.6)
	_sprite.modulate = Color(2.2, 2.0, 2.0)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)
	if vita <= 0:
		_abbatti()


func _abbatti() -> void:
	attivo = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if _colpo:
		_colpo.set_deferred("monitoring", false)
	if _nives:
		_nives.bersagli_abbattuti += 1
	Partita.punti(Partita.vale(PUNTI[specie]))
	var centro := global_position + _forma.position
	Effetti.testo(get_parent(), centro + Vector2(0, -20), str(Partita.vale(PUNTI[specie])))
	Effetti.esplosione(get_parent(), centro, Color(1.0, 0.6, 0.35), 0.6)
	Suoni.suona("abbattuto")
	if premio != "":
		var p: Node2D = load("res://scripts/premio.gd").new()
		p.tipo = premio
		p.position = position + _forma.position + Vector2(0, -16)
		get_parent().add_child.call_deferred(p)
		p.lancia.call_deferred()
		premio = ""
	_frusta = 0.0
	queue_redraw()
	_sprite.play("distruzione")
	if _ruota:
		_ruota.visible = false
	var t := create_tween()
	if specie == "manutentore":
		# si sfascia e i pezzi cadono giù dalla fune
		t.tween_interval(0.25)
		t.tween_property(self, "position:y", position.y + 12.0 * U, 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.parallel().tween_property(self, "modulate:a", 0.0, 0.8)
	else:
		t.tween_interval(0.5)
		t.tween_property(self, "modulate:a", 0.0, 0.3)
	await t.finished
	queue_free()


# --- Disegno: il cavo del rocchetto quando frusta -------------------------------------

func _draw() -> void:
	if specie != "rocchetto" or _frusta <= 0.0:
		return
	var c := Vector2(0, -22)
	var fine := Vector2(verso * (0.5 + PORTATA * _frusta) * U, -0.35 * U)
	draw_line(c + Vector2(verso * 10, 6), fine, Teleferica.BORDO, 3.0)
	draw_line(c + Vector2(verso * 10, 6), fine, Color(0.62, 0.6, 0.66), 1.0)
	draw_arc(fine + Vector2(0, 3), 4.0, -PI * 0.2, PI * 1.1, 8, Color(0.8, 0.78, 0.82), 2.0)


## Segno a terra dove cadrà il bullone del manutentore.
class SegnoBullone extends Node2D:
	var durata := 1.0
	var _t := 0.0

	func _ready() -> void:
		z_index = 1

	func _process(delta: float) -> void:
		delta = Partita.passo(delta)
		_t += delta
		self_modulate.a = Partita.segno(_t / durata)
		if _t > durata + 0.05:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var k := clampf(_t / durata, 0.0, 1.0)
		var lampo := 0.5 + 0.5 * sin(_t * (10.0 + 16.0 * k))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
		draw_arc(Vector2.ZERO, 10.0 + 4.0 * k, 0.0, TAU, 20, Color(1.0, 0.6, 0.3, 0.4 + 0.5 * lampo), 3.0)
