extends Node2D
## L'Agarico Vecchio, boss intermedio del livello 2 della grotta («Il Bosco Pallido»), a una sola fase.
## Fungo colossale che cammina sulle radici. Il punto debole sono le lamelle sotto il cappello: si
## scoprono ogni volta che lo solleva; a cappello calato para tutto. Mosse, a giro:
##   Soffio: solleva il cappello (preavviso) e soffia tre nubi, bassa, alta, bassa: la prima e la
##     terza si saltano, sotto la seconda si resta a terra; un colpo le disperde. Poi resta ad
##     ansimare a cappello alzato: è il momento buono.
##   Schianto: alza le braccia e il cappello (preavviso), poi lo batte a terra davanti a sé: due onde
##     corrono sul pavimento, si saltano; dalle spore nascono vesce.
##   Pioggia: scuote il cappello; segni a terra mostrano dove cadranno i semi.
## Una vescia che gli scoppia addosso lo fa tossire: solleva il cappello prima del tempo. È un aiuto,
## non serve per vincere. I due cappelli elastici ai lati della radura permettono di scavalcarlo:
## lui non li supera, così non può inchiodare Nives alla parete.
## Sprite: assets/c_2_bosco/agarico (rivolto a sinistra).

signal sconfitto

const U := 29.0
const CreaturaBosco := preload("res://scripts/grotta2/creatura_bosco.gd")
const PROLE_MAX := 2
const MARGINE := 5.2 * U  # quanto resta lontano dalle pareti (i cappelli elastici stanno lì)
const PIEDI := 175.0  # riga dei piedi nello sprite 218x184
const LAMELLE_Y := 120.0  # centro del punto debole sopra il pavimento
const SEQUENZA := ["soffio", "schianto", "pioggia", "soffio", "schianto"]

var nome_boss := "L'Agarico Vecchio"
var livello: Node
var x_sinistra := 0.0  # bordi dell'arena (pixel)
var x_destra := 0.0
var suolo := 0.0
var vita := 90
var vita_max := 90
var stato := ""
var durezza := 0.75  # quota di danno dei suoi colpi (vedi giocatrice.gd): deve costare una vita al giocatore medio
var aperto := false  # cappello sollevato: le lamelle si feriscono
var verso := -1.0

var _t := 0.0
var _durata := 0.0
var _mosse := 0
var _fatti := 0  # nubi o semi già lanciati nella mossa in corso
var _orologio := 0.0
var _ultimo_colpo := 0.0
var _lampo := 0.0
var _vinto := false
var _nives: CharacterBody2D
var _sprite: AnimatedSprite2D
var _lamelle: Parte
var _corpo: Parte
var _segnale: Segnale


func _ready() -> void:
	add_to_group("boss")
	vita_max = Partita.vita_mostro(vita_max)
	vita = vita_max
	_nives = get_tree().get_first_node_in_group("giocatrice")
	_sprite = Bosco.sprite(self, "agarico", "cammina")
	_sprite.speed_scale = Partita.ritmo
	Passo.lega(_sprite, "agarico")
	_sprite.centered = false
	_corpo = _parte(false, Vector2(54, 74), Vector2(0, -37))
	Sagoma.segui(_corpo, _sprite, func(): return aperto)
	_lamelle = _parte(true, Vector2(112, 58), Vector2(0, -LAMELLE_Y))
	_segnale = Segnale.new()
	_segnale.boss = self
	add_child(_segnale)
	position = Vector2(x_destra - MARGINE, suolo)
	_cambia("ingresso", 1.6)
	Suoni.suona("ruggito", -4.0, 0.7)


func _parte(debole: bool, misura: Vector2, pos: Vector2) -> Parte:
	var p := Parte.new()
	p.boss = self
	p.debole = debole
	Bosco.forma(p, misura, Vector2.ZERO)
	p.position = pos
	add_child(p)
	return p


func _cambia(s: String, durata := 0.0) -> void:
	stato = s
	_t = 0.0
	_durata = durata
	_fatti = 0


## Sotto metà vita si affretta un poco: pause più corte, passo più svelto.
func _in_fretta() -> bool:
	return vita * 2 < vita_max


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_orologio += delta
	if _vinto or _nives == null:
		return
	_t += delta
	_lampo = maxf(_lampo - delta, 0.0)
	var finito := _t >= _durata
	match stato:
		"ingresso":
			if finito:
				_cambia("pausa", 0.4)
		"pausa":
			_guarda()
			if finito:
				_cambia("cammina", 1.7)
		"cammina":
			_guarda()
			var d := _nives.global_position.x - position.x
			if absf(d) > 3.4 * U:
				var v := (3.2 if _in_fretta() else 2.5) * U
				position.x = clampf(position.x + verso * v * delta, x_sinistra + MARGINE, x_destra - MARGINE)
			if finito or absf(d) <= 3.4 * U and _t > 0.7:
				_scelta()
		"soffio_carica":
			if finito:
				_cambia("soffio", 1.45)
		"soffio":
			if _fatti < 3 and _t > 0.05 + _fatti * 0.55:
				_soffia(_fatti == 1)
				_fatti += 1
			if finito:
				_cambia("ansima", 1.9)
		"ansima", "tosse":
			if finito:
				_chiudi()
				_cambia("pausa", 0.35 if _in_fretta() else 0.6)
		"schianto_alza":
			if finito:
				_chiudi()
				_cambia("schianto_cala", 0.16)
		"schianto_cala":
			if finito:
				_colpo_a_terra()
				_cambia("schianto_giu", 1.0)
		"schianto_giu":
			if finito:
				_cambia("pausa", 0.35 if _in_fretta() else 0.6)
		"pioggia":
			if _fatti == 0:
				_fatti = 1
				_semina()
			if finito:
				_cambia("pausa", 0.5)
	_lamelle.attivo = aperto
	_contatto()
	_anima()


func _guarda() -> void:
	var d := _nives.global_position.x - position.x
	if absf(d) > 0.6 * U:
		verso = signf(d)


func _scelta() -> void:
	var mossa: String = SEQUENZA[_mosse % SEQUENZA.size()]
	_mosse += 1
	match mossa:
		"soffio":
			_apri()
			_cambia("soffio_carica", 0.75)
			Suoni.suona("carica", -4.0, 0.7)
		"schianto":
			_apri()
			_cambia("schianto_alza", 0.8)
			Suoni.suona("carica", -4.0, 0.5)
		"pioggia":
			_cambia("pioggia", 1.7)
			Suoni.suona("stormo", -6.0, 0.8)


func _apri() -> void:
	aperto = true


func _chiudi() -> void:
	aperto = false
	Suoni.suona("cancello", -12.0, 0.7)


# --- Le mosse -------------------------------------------------------------------------

func _soffia(alta: bool) -> void:
	var s := Soffio.new()
	s.position = Vector2(position.x + verso * 1.6 * U, suolo - (3.0 if alta else 0.75) * U)
	s.velocita = Vector2(verso * 7.0 * U, 0)
	s.x_min = x_sinistra
	s.x_max = x_destra
	get_parent().add_child(s)
	Suoni.suona("soffione", -5.0, 0.9)


func _colpo_a_terra() -> void:
	Effetti.scuoti(0.8)
	Suoni.suona("schianto", 0.0, 0.8)
	var punto := Vector2(position.x + verso * 1.9 * U, suolo)
	var p := _nives.global_position
	if absf(p.x - punto.x) < 1.6 * U and p.y > suolo - 2.6 * U:
		_nives.ferisci(18.0, punto + Vector2(0, -20))
	for lato in [-1.0, 1.0]:
		var o := Onda.new()
		o.position = punto + Vector2(lato * 0.6 * U, 0)
		o.verso = lato
		o.x_min = x_sinistra
		o.x_max = x_destra
		get_parent().add_child(o)
	_semina_vescia(punto.x)


## Una vescia spunta fra il boss e il centro della radura, mai addosso a Nives.
func _semina_vescia(_x: float) -> void:
	var vive := get_tree().get_nodes_in_group("agarico_prole").filter(func(n): return n is CreaturaBosco and n.attivo)
	if vive.size() >= PROLE_MAX:
		return
	var x := position.x - verso * 2.2 * U
	if absf(_nives.global_position.x - x) < 2.0 * U:
		x = position.x + verso * 3.6 * U
	x = clampf(x, x_sinistra + 5.0 * U, x_destra - 5.0 * U)
	var v := CreaturaBosco.new()
	v.specie = "vescia"
	v.boss = self
	v.x_min = x_sinistra + 4.6 * U
	v.x_max = x_destra - 4.6 * U
	v.verso = signf(_nives.global_position.x - x)
	v.position = Vector2(x, suolo)
	v.add_to_group("agarico_prole")
	get_parent().add_child(v)
	v.scale = Vector2(0.2, 0.2)
	v.create_tween().tween_property(v, "scale", Vector2.ONE, 0.35)
	Effetti.polvere(get_parent(), v.global_position)


## Cinque semi dall'alto: uno sopra Nives, gli altri a passi regolari. Fra due semi ci si sta.
func _semina() -> void:
	var passo := 3.8 * U
	var x0 := _nives.global_position.x
	for i in 5:
		var x := x0 + (i - 2) * passo
		if x < x_sinistra + 0.5 * U or x > x_destra - 0.5 * U:
			continue
		var s := Seme.new()
		s.position = Vector2(x, suolo)
		s.ritardo = 0.9 + absf(i - 2) * 0.12
		get_parent().add_child(s)


## Una vescia è scoppiata: se era addosso a lui e il cappello era calato, tossisce e lo solleva.
func spore_addosso(centro: Vector2) -> void:
	if _vinto or aperto or absf(centro.x - position.x) > 3.0 * U or stato in ["ingresso", "schianto_cala"]:
		return
	_apri()
	_cambia("tosse", 2.0)
	Suoni.suona("gorgoglio", 0.0, 0.7)


func _contatto() -> void:
	if _nives.raccolta:
		return
	var p := _nives.global_position
	if absf(p.x - position.x) < 27.0 + 9.0 and p.y > suolo - 100.0 and Sagoma.tocca(self, _nives):
		_nives.ferisci(16.0, Vector2(position.x, suolo - 40.0))


# --- Danni ---------------------------------------------------------------------------------

func ferisci(danno: int, debole: bool, dove: Vector2) -> void:
	if _vinto:
		return
	if not debole or not aperto:
		Suoni.suona("parata", -10.0)
		_segnale.parata(dove)
		return
	if _orologio - _ultimo_colpo < 0.05:
		return
	_ultimo_colpo = _orologio
	vita -= danno
	_lampo = 0.08
	Suoni.suona("colpo_boss", -3.0)
	Partita.punti(10 * danno)
	if vita <= 0:
		vita = 0
		_sconfitta()


func _sconfitta() -> void:
	_vinto = true
	aperto = false
	_lamelle.attivo = false
	for n in get_tree().get_nodes_in_group("agarico_prole"):
		n.queue_free()
	Suoni.musica("")
	Suoni.suona("ruggito", 0.0, 0.5)
	Partita.punti(Partita.vale(10000))
	_sprite.modulate = Color.WHITE
	_sprite.play("sconfitta")
	for i in 5:
		Effetti.esplosione(get_parent(), global_position + Vector2(randf_range(-2, 2) * U, randf_range(-4, -1) * U), Color(1.0, 0.75, 0.4), 0.7)
		Effetti.scuoti(0.4)
		Suoni.suona("abbattuto", -4.0)
		await get_tree().create_timer(0.24).timeout
	Suoni.suona("vittoria")
	await get_tree().create_timer(0.8).timeout
	sconfitto.emit()


# --- Aspetto ------------------------------------------------------------------------------------

func _anima() -> void:
	var nome := "cammina"
	var f := 0
	match stato:
		"ingresso":
			nome = "soffia"
			f = 1 if _t > 0.4 and _t < 1.3 else 0
		"cammina":
			f = -1 if absf(_nives.global_position.x - position.x) > 3.4 * U else 0
		"soffio_carica":
			nome = "soffia"
			f = 1
		"soffio":
			nome = "soffia"
			f = 2
		"ansima", "tosse":
			nome = "soffia"
			f = 1 + int(_t * 5.0) % 2
		"schianto_alza":
			nome = "schianto"
			f = 1
		"schianto_cala":
			nome = "schianto"
			f = 2 if _t < 0.08 else 3
		"schianto_giu":
			nome = "schianto"
			f = 4 if _t < 0.3 else (3 if _t < 0.85 else 5)
		"pioggia":
			nome = "soffia"
	if f < 0:
		if _sprite.animation != nome or not _sprite.is_playing():
			_sprite.play(nome)
	else:
		_sprite.animation = nome
		_sprite.stop()
		_sprite.frame = f
	_sprite.flip_h = verso > 0.0
	# nello sprite i piedi stanno 0,5 pixel a sinistra del centro
	_sprite.offset = Vector2(-109, -PIEDI)
	var scosso := stato == "pioggia" and _t < 0.9 or stato == "tosse"
	_sprite.position = Vector2(roundf(sin(_t * 45.0) * 2.0) if scosso else 0.0, 0)
	_sprite.modulate = Color(1.9, 1.7, 1.5) if _lampo > 0.0 else Color.WHITE


## Un punto colpibile (le lamelle o il gambo): gira i colpi all'Agarico.
class Parte extends Area2D:
	var boss: Node
	var debole := false
	var attivo := true

	func _ready() -> void:
		add_to_group("bersaglio")
		collision_layer = 4
		collision_mask = 0

	func colpisci(danno: int) -> void:
		boss.ferisci(danno, debole and attivo, global_position)

	func urto(danno: int) -> void:
		colpisci(danno)


## Anello che pulsa sulle lamelle scoperte; scintille grigie quando para.
class Segnale extends Node2D:
	var boss: Node2D
	var _t := 0.0
	var _parate: Array = []

	func _ready() -> void:
		z_index = 4

	func parata(p: Vector2) -> void:
		if _parate.size() < 6:
			_parate.append([p, 0.0])

	func _process(delta: float) -> void:
		_t += delta
		for q in _parate:
			q[1] += delta
		_parate = _parate.filter(func(q): return q[1] < 0.25)
		queue_redraw()

	func _draw() -> void:
		if boss._vinto:
			return
		if boss.aperto:
			var k := 0.5 + 0.5 * sin(_t * 9.0)
			var c := Vector2(0, -boss.LAMELLE_Y)
			draw_arc(c, 26.0 + 4.0 * k, 0, TAU, 32, Color(1.0, 0.85, 0.35, 0.55 + 0.35 * k), 2.5)
			draw_arc(c, 35.0 + 6.0 * k, 0, TAU, 32, Color(1.0, 0.85, 0.35, 0.25 * (1.0 - k)), 1.5)
		for q in _parate:
			var p := to_local(q[0])
			var a: float = 1.0 - q[1] / 0.25
			for i in 4:
				var d: Vector2 = Vector2.RIGHT.rotated(i * PI / 2 + PI / 4) * (8.0 + 22.0 * float(q[1]))
				draw_line(p + d * 0.5, p + d, Color(0.85, 0.8, 0.9, a), 1.5)


## Nube soffiata: corre dritta per la radura. Un colpo la disperde.
class Soffio extends Bosco.Nube:
	var x_min := -INF
	var x_max := INF

	func _init() -> void:
		vita = 1
		danno = 12.0
		dura = 3.0
		scala = 0.62

	func _ready() -> void:
		super._ready()
		add_to_group("agarico_prole")

	func _physics_process(delta: float) -> void:
		super._physics_process(delta)
		if attivo and (position.x < x_min + 0.6 * U or position.x > x_max - 0.6 * U):
			disperdi()


## Onda dello schianto: corre sul pavimento fino alla parete. Si salta.
class Onda extends Area2D:
	var verso := 1.0
	var x_min := -INF
	var x_max := INF
	var _t := 0.0

	func _ready() -> void:
		add_to_group("proiettile_nemico")
		collision_layer = 0
		collision_mask = 2
		z_index = 1
		Bosco.forma(self, Vector2(26, 18), Vector2(0, -9))
		var s := Bosco.sprite(self, "oggetti", "onda")
		s.speed_scale = Partita.ritmo
		s.centered = false
		s.offset = Vector2(-35, -25)
		s.flip_h = verso < 0.0
		s.scale = Vector2(1.0, 1.3)
		s.play("onda")

	func _physics_process(delta: float) -> void:
		delta = Partita.passo(delta)
		_t += delta
		position.x += verso * 8.0 * U * delta
		if position.x < x_min + 0.4 * U or position.x > x_max - 0.4 * U:
			Effetti.polvere(get_parent(), global_position)
			queue_free()
			return
		for b in get_overlapping_bodies():
			if b.is_in_group("giocatrice"):
				b.ferisci(12.0, global_position)


## Seme che cade: prima il segno a terra, poi il seme. L'origine è il punto d'arrivo.
class Seme extends Area2D:
	const ALTO := 11.0 * U
	const CADUTA := 0.45
	var ritardo := 0.9
	var _t := 0.0
	var _sprite: AnimatedSprite2D

	func _ready() -> void:
		add_to_group("proiettile_nemico")
		collision_layer = 0
		collision_mask = 2
		z_index = 3
		Bosco.forma(self, Vector2(16, 16), Vector2.ZERO).position.y = -ALTO
		_sprite = Bosco.sprite(self, "oggetti", "seme", Vector2(0, -ALTO))
		_sprite.speed_scale = Partita.ritmo
		_sprite.rotation = PI * 0.5
		_sprite.visible = false
		_sprite.play("seme")

	func _physics_process(delta: float) -> void:
		delta = Partita.passo(delta)
		_t += delta
		queue_redraw()
		if _t < ritardo:
			return
		_sprite.visible = true
		var y := -ALTO * (1.0 - (_t - ritardo) / CADUTA)
		_sprite.position.y = y - 8.0
		get_child(0).position.y = y - 8.0
		for b in get_overlapping_bodies():
			if b.is_in_group("giocatrice"):
				b.ferisci(12.0, global_position + Vector2(0, -20))
				queue_free()
				return
		if y >= 0.0:
			Effetti.scintille(get_parent(), global_position, Color(1.0, 0.75, 0.35))
			Suoni.suona("sgretola", -14.0, 1.5)
			queue_free()

	func _draw() -> void:
		var k := clampf(_t / ritardo, 0.0, 1.0)
		var lampo := 0.5 + 0.5 * sin(_t * (10.0 + 14.0 * k))
		# lama di luce: il segno a terra da solo si perde nel micelio
		var chiaro := Color(1.0, 0.7, 0.35, 0.10 + 0.22 * k)
		var spento := Color(1.0, 0.7, 0.35, 0.0)
		draw_polygon(PackedVector2Array([Vector2(-9, 0), Vector2(9, 0), Vector2(5, -90), Vector2(-5, -90)]), PackedColorArray([chiaro, chiaro, spento, spento]))
		draw_set_transform(Vector2(0, -5), 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 14.0 * k, Color(1.0, 0.65, 0.3, 0.3))
		draw_arc(Vector2.ZERO, 14.0 + 3.0 * k, 0.0, TAU, 20, Color(1.0, 0.72, 0.35, 0.55 + 0.45 * lampo), 4.0)
