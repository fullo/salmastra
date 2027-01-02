extends Node2D
## La Scolopendra di Quarzo, boss intermedio del livello 2 (il porto arenato), a una sola fase.
## Vive sotto la crosta di sale del bacino di carenaggio. È una catena di segmenti
## (testa, nove placche, coda) che seguono la scia della testa: animata a pezzi.
##   Salto: la sabbia si gonfia vicino a Nives, poi la scolopendra esce ad arco e rientra
##     dall'altra parte. Si schiva correndo via o rotolando (a sfera il contatto non fa male).
##   Corsa: esce da un lato e corre rasoterra fino al muro opposto; ci sbatte e resta
##     stordita a mandibole aperte. Si salta col balzo o si passa rotolando.
##   Sputo: alza la testa da un buco al centro e sputa ventagli di cristalli a mandibole aperte.
## Le placche parano i colpi; la testa si ferisce solo a mandibole aperte.
## La Torcia tenuta sugli occhi la abbaglia: si ferma e apre le mandibole (poi per un po' non ci ricasca).

signal sconfitto

const U := 29.0
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
const CreaturaPorto := preload("res://scripts/creatura_porto.gd")
const TESTA_CHIUSA := 15.0  # raggi del bersaglio (pixel)
const TESTA_APERTA := 28.0
const SEGMENTI := 10  # nove placche e la coda
const PASSO := 25.0  # distanza fra un segmento e l'altro (pixel)
const SOTTO := 70.0  # profondità a cui nuota sotto la crosta (pixel)

var nome_boss := "La Scolopendra di Quarzo"
var livello: Node
var x_sinistra := 0.0  # bordi del bacino (pixel)
var x_destra := 0.0
var suolo := 0.0  # quota del fondo del bacino (pixel)
var vita := 55
var vita_max := 55
var stato := ""
## Mandibole aperte: la testa si può ferire. Il bersaglio allora si allarga: si mira in otto direzioni, e con una o due
## schegge sole una testa piccola non si prende quasi mai.
var aperta := false:
	set(v):
		aperta = v
		if _testa:
			((_testa.get_child(1) as CollisionShape2D).shape as CircleShape2D).radius = TESTA_APERTA if v else TESTA_CHIUSA
var testa := Vector2.ZERO  # posizione della testa (pixel, globale)

var _t := 0.0
var _attesa := 0.0
var _mossa := 0
var _salti := 0
var _da := Vector2.ZERO
var _a := Vector2.ZERO
var _scia: Array[Vector2] = []
var _parti: Array[Parte] = []
var _testa: Parte
var _abbaglio := 0.0
var _ricarica_abbaglio := 0.0
var _orologio := 0.0
var _ultimo_colpo := 0.0
var _vinto := false
var _nives: Node2D
var _buchi: Array = []  # [x, tempo] buchi nella crosta, solo disegno
var _gonfio := Vector2.INF  # dove la sabbia si gonfia prima del salto
var _sputi := 0
var _segnale: Segnale


func _ready() -> void:
	add_to_group("boss")
	vita_max = Partita.vita_mostro(vita_max)
	vita = vita_max
	z_index = 1
	_nives = get_tree().get_first_node_in_group("giocatrice")
	var sf := CreaturaPorto.fotogrammi("scolopendra")
	_testa = _parte(sf, "testa", 0)
	for i in SEGMENTI:
		_parti.append(_parte(sf, "coda" if i == SEGMENTI - 1 else "segmento", i + 1))
	_segnale = Segnale.new()
	_segnale.boss = self
	add_child(_segnale)
	# parte sotto la crosta, al centro del bacino
	testa = Vector2((x_sinistra + x_destra) * 0.5, suolo + SOTTO)
	for i in 400:
		_scia.append(testa + Vector2(i * 2.0, 0))
	_cambia("ingresso")
	_attesa = 1.2


func _parte(sf: SpriteFrames, anim: String, indice: int) -> Parte:
	var p := Parte.new()
	p.boss = self
	p.indice = indice
	p.testa = indice == 0
	p.sprite = AnimatedSprite2D.new()
	p.sprite.speed_scale = Partita.ritmo
	p.sprite.sprite_frames = sf
	p.sprite.play(anim)
	p.sprite.frame = indice % 4
	p.add_child(p.sprite)
	var f := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = TESTA_CHIUSA if indice == 0 else 12.0
	f.shape = c
	p.add_child(f)
	Sagoma.segui(p, p.sprite, func(): return aperta)
	p.z_index = 2 if indice == 0 else 1
	add_child(p)
	return p


func _cambia(s: String) -> void:
	stato = s
	_t = 0.0


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	if _vinto:
		return
	_t += delta
	_orologio += delta
	_attesa -= delta
	_ricarica_abbaglio -= delta
	match stato:
		"ingresso": _ingresso()
		"scelta": _scelta()
		"gonfio": _gonfio_sabbia(delta)
		"salto": _salto(delta)
		"emersione": _emersione(delta)
		"corsa": _corsa(delta)
		"stordita": _stordita()
		"sputo": _sputo(delta)
		"rientro": _rientro(delta)
		"abbagliata": _abbagliata()
	_controlla_fascio(delta)
	_aggiorna_corpo()
	_contatto()
	for b in _buchi:
		b[1] += delta
	_buchi = _buchi.filter(func(b): return b[1] < 6.0)
	queue_redraw()


# --- Mosse ------------------------------------------------------------------------

func _ingresso() -> void:
	if _t > 0.2 and _t < 0.25:
		Suoni.suona("stridio")
		Effetti.scuoti(0.6)
	if _attesa <= 0.0:
		_cambia("scelta")


func _scelta() -> void:
	aperta = false
	var mosse := ["salto", "corsa", "salto", "sputo"]
	var m: String = mosse[_mossa % mosse.size()]
	_mossa += 1
	match m:
		"salto":
			_salti = 0
			_prepara_salto()
		"corsa":
			# esce dal lato più lontano da Nives e corre verso l'altro
			var da_sinistra := _nives.global_position.x > (x_sinistra + x_destra) * 0.5
			_da = Vector2(x_sinistra + 1.5 * U if da_sinistra else x_destra - 1.5 * U, suolo + SOTTO)
			_a = Vector2(x_destra - 1.0 * U if da_sinistra else x_sinistra + 1.0 * U, suolo - 15.0)
			_porta_sotto(_da)
			_gonfio = Vector2(_da.x, suolo)
			_cambia("gonfio")
			_attesa = 0.9
			set_meta("dopo", "emersione")
		"sputo":
			_da = Vector2((x_sinistra + x_destra) * 0.5 + randf_range(-3, 3) * U, suolo + SOTTO)
			_porta_sotto(_da)
			_gonfio = Vector2(_da.x, suolo)
			_cambia("gonfio")
			_attesa = 0.8
			set_meta("dopo", "sputo")


func _prepara_salto() -> void:
	# la sabbia si gonfia sotto Nives (un po' davanti), poi la scolopendra salta verso l'altro lato
	var x := clampf(_nives.global_position.x, x_sinistra + 3.0 * U, x_destra - 3.0 * U)
	var verso := 1.0 if x < (x_sinistra + x_destra) * 0.5 else -1.0
	_da = Vector2(x - verso * 1.0 * U, suolo + SOTTO)
	_a = Vector2(clampf(_da.x + verso * 10.0 * U, x_sinistra + 1.0 * U, x_destra - 1.0 * U), suolo + SOTTO)
	_porta_sotto(_da)
	_gonfio = Vector2(_da.x, suolo)
	_cambia("gonfio")
	_attesa = 0.9
	set_meta("dopo", "salto")


## Sotto la crosta la scolopendra si sposta in un istante (non si vede).
func _porta_sotto(p: Vector2) -> void:
	testa = p
	_scia.clear()
	for i in 400:
		_scia.append(p + Vector2(0, i * 2.0))


func _gonfio_sabbia(_delta: float) -> void:
	if _t < 0.02:
		Suoni.suona("sabbia", -2.0)
	if fmod(_t, 0.25) < 0.02:
		Effetti.polvere(get_parent(), _gonfio)
	if _attesa <= 0.0:
		_gonfio = Vector2.INF
		_buchi.append([_da.x, 0.0])
		Effetti.polvere(get_parent(), Vector2(_da.x, suolo))
		Effetti.scuoti(0.4)
		Suoni.suona("schianto", -8.0)
		var dopo: String = get_meta("dopo")
		_cambia(dopo)
		if dopo == "sputo":
			_sputi = 0
			Suoni.suona("stridio", -4.0)


func _salto(delta: float) -> void:
	var durata := 1.5
	var k := clampf(_t / durata, 0.0, 1.0)
	var alto := 6.5 * U
	if k < 1.0:
		testa = Vector2(lerpf(_da.x, _a.x, k), suolo + SOTTO - sin(k * PI) * (alto + SOTTO))
	if _t > 0.1 and _t < 0.12:
		Suoni.suona("zampe", -4.0)
	if k >= 1.0 and _affonda(delta):
		_buchi.append([_a.x, 0.0])
		Effetti.polvere(get_parent(), Vector2(_a.x, suolo))
		_salti += 1
		if _salti < 2:
			_prepara_salto()
		else:
			_cambia("scelta")


func _coda_sotto() -> bool:
	return _parti[-1].global_position.y > suolo + 20.0


## Sotto la crosta la testa continua a scendere, così il corpo la segue giù; vero quando è tutta sotto.
func _affonda(delta: float) -> bool:
	testa.y += 9.0 * U * delta
	return _coda_sotto()


func _emersione(delta: float) -> void:
	# sale in diagonale dal buco fino al pelo della crosta, poi corre
	var meta := Vector2(_da.x + signf(_a.x - _da.x) * 2.5 * U, suolo - 15.0)
	testa = testa.move_toward(meta, 9.0 * U * delta)
	if testa.distance_to(meta) < 2.0:
		_cambia("corsa")
		Suoni.suona("stridio", -6.0)


func _corsa(delta: float) -> void:
	var v := 11.0 * U
	testa.x = move_toward(testa.x, _a.x, v * delta)
	testa.y = suolo - 15.0 - absf(sin(_t * 9.0)) * 3.0
	if fmod(_t, 0.3) < delta:
		Suoni.suona("zampe", -10.0)
	if absf(testa.x - _a.x) < 1.0:
		# sbatte contro il muro del bacino
		Effetti.scuoti(0.8)
		Suoni.suona("schianto", -2.0)
		Effetti.scintille(get_parent(), testa + Vector2(signf(_a.x - _da.x) * 14.0, 0), Color(0.9, 0.8, 1.0))
		_cambia("stordita")
		aperta = true
		_attesa = 3.2


func _stordita() -> void:
	testa.y = suolo - 15.0 + sin(_t * 20.0) * 1.0
	if _attesa <= 0.0:
		aperta = false
		_cambia("rientro")


func _sputo(delta: float) -> void:
	# la testa si alza dal buco, dritta
	var meta := Vector2(_da.x, suolo - 3.2 * U)
	testa = testa.move_toward(meta, 8.0 * U * delta)
	if testa.distance_to(meta) > 2.0:
		return
	aperta = true
	# tre salve di tre cristalli lanciati a parabola: ognuno cade su un segno acceso a terra,
	# uno dove sta Nives e due a 2,4 unità. Chi esce dal segno prima che arrivino li evita.
	if _sputi < 3 and _t > 0.9 + _sputi * 1.4:
		_sputi += 1
		var volo := 1.3  # arco alto: i cristalli scendono quasi dritti sul segno
		var g := 26.0 * U
		for i in 3:
			var arrivo := Vector2(clampf(_nives.global_position.x + (i - 1) * 2.4 * U, x_sinistra + 0.5 * U, x_destra - 0.5 * U), suolo)
			var p := ProiettileNemico.new()
			p.aspetto = "cristallo"
			var da := testa + Vector2(0, -10)
			p.velocita = Vector2((arrivo.x - da.x) / volo, (arrivo.y - da.y) / volo - 0.5 * g * volo)
			p.gravita = g
			p.danno = 10.0
			p.durata = volo + 1.0
			p.position = da
			get_parent().add_child(p)
			var segno := Segno.new()
			segno.durata = volo
			segno.position = arrivo
			get_parent().add_child(segno)
		Suoni.suona("sparo_nemico", -2.0)
	if _sputi >= 3 and _t > 5.6:
		aperta = false
		_cambia("rientro")


func _rientro(delta: float) -> void:
	# si rituffa sotto la crosta: la testa scende in un buco e il corpo la segue
	var meta := Vector2(testa.x, suolo + SOTTO)
	if not _buchi.any(func(b): return absf(b[0] - testa.x) < 20.0):
		_buchi.append([testa.x, 0.0])
	if testa.distance_to(meta) > 2.0 and testa.y < meta.y:
		testa = testa.move_toward(meta, 8.0 * U * delta)
	elif _affonda(delta):
		_cambia("scelta")
		_attesa = 0.3


func _abbagliata() -> void:
	if _attesa <= 0.0:
		aperta = false
		_cambia("rientro" if testa.y < suolo else "scelta")


## La Torcia sugli occhi: se ci resta mezzo secondo la scolopendra si ferma abbagliata.
func _controlla_fascio(delta: float) -> void:
	if stato in ["abbagliata", "stordita", "ingresso"] or _ricarica_abbaglio > 0.0 or testa.y > suolo:
		_abbaglio = 0.0
		return
	var f: Node2D = _nives.get("_fascio")
	if f == null or not f.visible:
		_abbaglio = maxf(_abbaglio - delta, 0.0)
		return
	var dir := Vector2.RIGHT.rotated(f.angolo)
	var v := testa - f.global_position
	var lungo := v.dot(dir)
	if lungo > 0.0 and lungo < f.lunghezza + TESTA_APERTA + 5.0 and absf(v.cross(dir)) < 20.0:
		_abbaglio += delta
		if _abbaglio > 0.5:
			_abbaglio = 0.0
			_ricarica_abbaglio = 7.0
			_cambia("abbagliata")
			aperta = true
			_attesa = 2.2
			Suoni.suona("abbaglio")
			Effetti.testo(get_parent(), testa + Vector2(0, -34), "Abbagliata!", Color(1.0, 0.95, 0.7))
	else:
		_abbaglio = maxf(_abbaglio - delta, 0.0)


# --- Corpo --------------------------------------------------------------------------

## I segmenti seguono la scia della testa a distanza fissa.
func _aggiorna_corpo() -> void:
	if _scia.is_empty() or _scia[0].distance_to(testa) > 1.0:
		_scia.push_front(testa)
		if _scia.size() > 600:
			_scia.resize(600)
	var punti: Array[Vector2] = [testa]
	var di := 0
	var resto := 0.0
	var prec := testa
	for i in SEGMENTI:
		var serve := PASSO
		while di < _scia.size() - 1:
			var l := prec.distance_to(_scia[di + 1])
			if l >= serve:
				prec = prec.move_toward(_scia[di + 1], serve)
				break
			serve -= l
			prec = _scia[di + 1]
			di += 1
		punti.append(prec)
	_metti(_testa, punti[0], punti[0] - punti[1])
	for i in SEGMENTI:
		_metti(_parti[i], punti[i + 1], punti[i] - punti[i + 1])
	# la testa cambia aspetto
	var anim := "testa"
	if stato == "abbagliata":
		anim = "testa_abbagliata"
	elif aperta:
		anim = "testa_aperta"
	if _testa.sprite.animation != anim:
		_testa.sprite.play(anim)
	var in_moto := stato in ["salto", "corsa", "emersione", "rientro"]
	for p in _parti:
		if p.sprite.animation == "segmento":
			p.sprite.speed_scale = Partita.ritmo * (1.6 if in_moto else 0.3)


func _metti(p: Parte, pos: Vector2, dir: Vector2) -> void:
	p.global_position = pos
	if dir.length() > 0.01:
		# le tavole guardano a sinistra: verso destra si specchia invece di capovolgere
		if dir.x >= 0.0:
			p.sprite.flip_h = true
			p.sprite.rotation = dir.angle()
		else:
			p.sprite.flip_h = false
			p.sprite.rotation = (-dir).angle()
	# sotto la crosta non si vede e non si tocca
	var sotto := pos.y > suolo + 8.0
	p.visible = not sotto
	p.attivo = not sotto and not _vinto


func _contatto() -> void:
	if _nives == null:
		return
	for p in [_testa] + _parti:
		if p.attivo and p.global_position.distance_to(_nives.global_position + Vector2(0, -0.9 * U)) < 1.05 * U:
			if not _nives.raccolta and Sagoma.tocca(self, _nives):
				_nives.ferisci(18.0, p.global_position)
			return


# --- Danni ------------------------------------------------------------------------

func ferisci(danno: int, testa_colpita: bool, dove: Vector2) -> void:
	if _vinto:
		return
	if not testa_colpita or not aperta:
		Suoni.suona("parata", -8.0)
		_segnale.parata(dove)
		return
	if _orologio - _ultimo_colpo < 0.05:
		return
	_ultimo_colpo = _orologio
	var vale := danno * (2 if stato == "abbagliata" else 1)
	vita -= vale
	_testa.sprite.modulate = Color(2.0, 1.8, 2.0)
	create_tween().tween_property(_testa.sprite, "modulate", Color.WHITE, 0.12)
	Suoni.suona("colpo_boss", -3.0)
	Partita.punti(10 * vale)
	if vita <= 0:
		vita = 0
		_sconfitta()


func _sconfitta() -> void:
	_vinto = true
	aperta = false
	for n in get_tree().get_nodes_in_group("proiettile_nemico"):
		n.queue_free()
	_testa.sprite.play("testa_vinta")
	Suoni.musica("")
	Suoni.suona("stridio", 0.0, 0.7)
	Partita.punti(Partita.vale(10000))
	# le placche scoppiano una dopo l'altra, dalla coda alla testa
	for i in range(SEGMENTI - 1, -1, -1):
		var p := _parti[i]
		if p.visible:
			p.sprite.play("scoppio")
			Suoni.suona("abbattuto", -4.0)
			Effetti.esplosione(get_parent(), p.global_position, Color(0.8, 0.6, 1.0), 0.6)
			Effetti.scuoti(0.3)
		await get_tree().create_timer(0.16).timeout
	Effetti.esplosione(get_parent(), _testa.global_position, Color(1.0, 0.8, 0.5), 1.3, "boss_grande")
	Effetti.scuoti(1.0)
	Suoni.suona("vittoria")
	var t := create_tween()
	t.tween_property(_testa, "modulate:a", 0.0, 0.8)
	await t.finished
	sconfitto.emit()


func _draw() -> void:
	# buchi nella crosta da cui esce e rientra
	for b in _buchi:
		var c := Vector2(b[0], suolo + 1.0) - global_position
		var a: float = clampf(1.0 - (float(b[1]) - 5.0), 0.0, 1.0)
		draw_set_transform(c, 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 26.0, Color(0.55, 0.46, 0.5, 0.8 * a))
		draw_circle(Vector2.ZERO, 20.0, Color(0.1, 0.04, 0.08, a))
		draw_set_transform(Vector2.ZERO)
	# la sabbia che si gonfia: il preavviso
	if _gonfio != Vector2.INF:
		var c := _gonfio - global_position
		var k := clampf(_t / 0.9, 0.0, 1.0)
		var pts := PackedVector2Array()
		for i in 13:
			var x := -40.0 + i * 80.0 / 12.0
			pts.append(c + Vector2(x, -cos(x / 40.0 * PI * 0.5) * 12.0 * k - sin(_t * 30.0 + i) * 1.5))
		pts.append(c + Vector2(40, 2))
		pts.append(c + Vector2(-40, 2))
		draw_colored_polygon(pts, Color(0.86, 0.78, 0.8))


## Un segmento colpibile (la testa o una placca): gira i colpi al boss.
class Parte extends Area2D:
	var boss: Node
	var indice := 0
	var testa := false
	var attivo := true
	var sprite: AnimatedSprite2D

	func _ready() -> void:
		add_to_group("bersaglio")
		collision_layer = 4
		collision_mask = 0

	func colpisci(danno: int) -> void:
		if attivo:
			boss.ferisci(danno, testa, global_position)

	func urto(danno: int) -> void:
		if attivo:
			boss.ferisci(danno, testa, global_position)


## Rende leggibile il punto debole: un anello che pulsa sulla testa a mandibole aperte,
## e una scintilla grigia quando una placca para un colpo.
class Segnale extends Node2D:
	var boss: Node2D
	var _t := 0.0
	var _parate: Array = []

	func _ready() -> void:
		z_index = 4
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m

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
		var k := 0.5 + 0.5 * sin(_t * 9.0)
		if boss.aperta:
			var c := to_local(boss.testa)
			var forte: bool = boss.stato == "abbagliata"
			var col := Color(1.0, 0.85, 0.35) if not forte else Color(1.0, 0.45, 0.3)
			draw_arc(c, 24.0 + 4.0 * k, 0, TAU, 32, Color(col, 0.55 + 0.35 * k), 2.5)
			draw_arc(c, 32.0 + 6.0 * k, 0, TAU, 32, Color(col, 0.25 * (1.0 - k)), 1.5)
		for q in _parate:
			var p := to_local(q[0])
			var a: float = 1.0 - q[1] / 0.25
			for i in 4:
				var d: Vector2 = Vector2.RIGHT.rotated(i * PI / 2 + PI / 4) * (6.0 + 20.0 * float(q[1]))
				draw_line(p + d * 0.5, p + d, Color(0.75, 0.8, 0.9, a), 1.5)


## Segno a terra dove cadrà un cristallo: un anello che pulsa sempre più in fretta.
class Segno extends Node2D:
	var durata := 1.0
	var _t := 0.0

	func _ready() -> void:
		z_index = 1
		add_to_group("segno_cristallo")

	func _process(delta: float) -> void:
		delta = Partita.passo(delta)
		_t += delta
		self_modulate.a = Partita.segno(_t / durata)
		if _t > durata + 0.1:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var k := clampf(_t / durata, 0.0, 1.0)
		var lampo := 0.5 + 0.5 * sin(_t * (8.0 + 16.0 * k))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 14.0 + 6.0 * k, Color(0.12, 0.02, 0.14, 0.2 + 0.3 * k))
		draw_arc(Vector2.ZERO, 16.0 + 6.0 * k, 0.0, TAU, 24, Color(1.0, 0.6, 0.85, 0.4 + 0.5 * lampo), 3.0)
		# una freccia che punta il segno, sopra il pavimento: si vede anche se il primo piano lo copre
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var punta := -1.6 * 29.0 - 4.0 * sin(_t * 6.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-7, punta - 9), Vector2(7, punta - 9), Vector2(0, punta)]), Color(1.0, 0.6, 0.85, 0.5 + 0.4 * lampo))
