extends Node2D
## Il Siluro delle Condotte, boss intermedio del livello 2 della città riemersa, a una sola fase: un pesce
## siluro enorme che striscia nei tubi asciutti. La corazza para tutto. Il punto debole è la sacca accesa
## sul fianco, scoperta solo quando è gonfio d'aria. Mosse, a giro:
##   Risucchio: si affaccia a una bocca bassa (preavviso), balza a terra e risucchia l'aria. Si resiste correndo
##     via o passandogli dietro; intanto arrivano rottami raso terra, da saltare. Poi resta gonfio.
##   Panciata: da una bocca alta. Il segno a terra insegue Nives e poi si ferma: lì cade, e due onde corrono
##     sul pavimento. Resta gonfio, un po' meno a lungo.
##   Sputo: resta nella bocca e sputa tre palle, ognuna su un segno; poi balza giù per il risucchio.
## Una mina lasciata a terra durante il risucchio finisce inghiottita: gli fa male e lo tiene gonfio più a lungo.
## È un aiuto, non serve per vincere.
## Atterra sempre lontano dalle pareti: non può inchiodare Nives.
## Sprite: assets/e_2_condotte/siluro (rivolto a sinistra).

signal sconfitta

const U := 29.0
const CreaturaCondotte := preload("res://scripts/condotte/creatura_condotte.gd")
const PIEDI := 148.0  # riga dei piedi nello sprite 246x151
const CENTRO := 123.0
const SACCA := Vector2(-29, -62)  # rispetto al centro, x positiva verso il muso
const FAUCI := 72.0  # dalla metà del corpo alla bocca
## Le quattro bocche del fondale, in pixel dello schermo (l'arena sta ferma): basse, poi alte.
const BOCCHE := [Vector2(161, 248), Vector2(478, 248), Vector2(160, 100), Vector2(483, 100)]
const MARGINE := 5.4 * U
const FERMO := 0.45  # ultimi secondi in cui il segno della panciata non si muove più
const SEQUENZA := ["risucchio", "panciata", "sputo", "panciata", "risucchio", "panciata"]

var nome_boss := "Il Siluro delle Condotte"
var livello: Node
var x_sinistra := 0.0  # bordi dell'arena (pixel)
var x_destra := 0.0
var suolo := 0.0
var vita := 120
var vita_max := 120
var stato := ""
var durezza := 1.0  # quota di danno dei suoi colpi (vedi giocatrice.gd): deve costare una vita al giocatore medio
var mossa := ""
var aperto := false  # gonfio: la sacca si ferisce
var verso := -1.0
var bocca := 0
var punto := 0.0  # dove atterra
var inghiottite := 0

var _t := 0.0
var _durata := 0.0
var _mosse := 0
var _fatti := 0
var _orologio := 0.0
var _ultimo_colpo := 0.0
var _lampo := 0.0
var _vinto := false
var _pieno := 0.0  # quanto durerà la prossima apertura
var _nives: CharacterBody2D
var _sprite: AnimatedSprite2D
var _fronte: AnimatedSprite2D
var _sacca: Parte
var _corpo: Parte
var _segnale: Segnale
var _da := Vector2.ZERO
var _a := Vector2.ZERO


func _ready() -> void:
	add_to_group("boss")
	vita_max = Partita.vita_mostro(vita_max)
	vita = vita_max
	_nives = get_tree().get_first_node_in_group("giocatrice")
	_sprite = Condotte.sprite(self, "siluro", "striscia")
	_sprite.speed_scale = Partita.ritmo
	_sprite.visible = false
	_fronte = Condotte.sprite(get_parent(), "fronte", "fronte")
	_fronte.speed_scale = Partita.ritmo
	_fronte.offset = Vector2(-47, -43)
	_fronte.visible = false
	_fronte.z_index = -3
	_corpo = _parte(false, Vector2(150, 70), Vector2(0, -36))
	Sagoma.segui(_corpo, _sprite, func(): return aperto)
	_sacca = _parte(true, Vector2(62, 84), Vector2.ZERO)
	_segnale = Segnale.new()
	_segnale.boss = self
	add_child(_segnale)
	position = Vector2((x_sinistra + x_destra) * 0.5, suolo)
	_cambia("dorme")


func _exit_tree() -> void:
	if is_instance_valid(_fronte):
		_fronte.queue_free()


func sveglia() -> void:
	_cambia("pausa", 1.4)
	Suoni.suona("siluro", 0.0, 0.8)
	Effetti.scuoti(0.5)


func _parte(debole: bool, misura: Vector2, pos: Vector2) -> Parte:
	var p := Parte.new()
	p.boss = self
	p.debole = debole
	Condotte.forma(p, misura, Vector2.ZERO)
	p.position = pos
	add_child(p)
	return p


func _cambia(s: String, durata := 0.0) -> void:
	stato = s
	_t = 0.0
	_durata = durata
	_fatti = 0


## Sotto metà vita si affretta un poco: pause più corte, risucchio più forte.
func _in_fretta() -> bool:
	return vita * 2 < vita_max


## Posizione nel livello di una bocca del fondale.
func _posto(i: int) -> Vector2:
	return Vector2(x_sinistra - 15.0, suolo + 2.4 * U - 360.0) + BOCCHE[i]


func _limita(x: float) -> float:
	return clampf(x, x_sinistra + MARGINE, x_destra - MARGINE)


func fuori() -> bool:
	return stato in ["atterra", "inspira", "risucchio", "gonfia", "gonfio", "sgonfia"]


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_orologio += delta
	if _nives == null:
		_nives = get_tree().get_first_node_in_group("giocatrice")
	if _vinto or _nives == null:
		return
	_t += delta
	_lampo = maxf(_lampo - delta, 0.0)
	var finito := _t >= _durata
	match stato:
		"pausa":
			if finito:
				_scelta()
		"affaccio":
			if _fatti == 0:
				_fatti = 1
				Effetti.polvere(get_parent(), _posto(bocca) + Vector2(0, 34))
				Suoni.suona("siluro", -5.0, 1.1)
			if mossa == "panciata" and _t < _durata - FERMO:
				punto = _limita(move_toward(punto, _nives.global_position.x, 8.0 * U * delta))
			if finito:
				if mossa == "sputo":
					_cambia("sputa", 2.1)
				else:
					_balza()
		"sputa":
			if _fatti < 3 and _t > _fatti * 0.6:
				_fatti += 1
				_sputa()
			if finito:
				mossa = "risucchio"
				_balza()
		"balza":
			var k := minf(_t / _durata, 1.0)
			position = _da.lerp(_a, k) + Vector2(0, -90.0 * sin(k * PI) * (0.5 if mossa == "panciata" else 1.0))
			scale = Vector2.ONE * lerpf(0.4, 1.0, k)
			if finito:
				_atterra()
		"atterra":
			if finito:
				if mossa == "panciata":
					_pieno = 2.1
					_cambia("gonfia", 0.3)
				else:
					verso = signf(_nives.global_position.x - position.x) if _nives.global_position.x != position.x else verso
					_cambia("inspira", 0.6)
					Suoni.suona("siluro", -4.0, 1.3)
		"inspira":
			if finito:
				_pieno = 2.7
				_cambia("risucchio", 2.4)
				Suoni.suona("risucchio", -2.0)
		"risucchio":
			_risucchia(delta)
			if finito and stato == "risucchio":
				_cambia("gonfia", 0.4)
		"gonfia":
			if finito:
				aperto = true
				_cambia("gonfio", _pieno)
		"gonfio":
			if finito:
				aperto = false
				_cambia("sgonfia", 0.5)
				Suoni.suona("rutto", -3.0)
				Effetti.polvere(get_parent(), position + Vector2(verso * FAUCI, -40))
		"sgonfia":
			if finito:
				_da = position
				bocca = _piu_vicina(position.x)
				_a = _posto(bocca) + Vector2(0, 26)
				_cambia("rientra", 0.5)
				Suoni.suona("tubo_entra", -4.0, 0.7)
		"rientra":
			var k := minf(_t / _durata, 1.0)
			position = _da.lerp(_a, k) + Vector2(0, -70.0 * sin(k * PI))
			scale = Vector2.ONE * lerpf(1.0, 0.4, k)
			if finito:
				_cambia("pausa", 0.5 if _in_fretta() else 0.8)
	_sacca.attivo = aperto
	_sacca.position = Vector2(SACCA.x * verso, SACCA.y)
	# gonfio, il corpo non ferma i colpi: quelli dritti arrivano alla sacca da tutt'e due i lati
	_sacca.collision_layer = 4 if aperto else 0
	_corpo.collision_layer = 4 if fuori() and not aperto else 0
	_contatto()
	_anima()


func _piu_vicina(x: float) -> int:
	return 0 if x < (x_sinistra + x_destra) * 0.5 else 1


func _scelta() -> void:
	mossa = SEQUENZA[_mosse % SEQUENZA.size()]
	_mosse += 1
	# dalla parte opposta a Nives: si vede arrivare
	var lontana := 1 - _piu_vicina(_nives.global_position.x)
	bocca = lontana + (2 if mossa == "panciata" else 0)
	punto = _limita(_nives.global_position.x if mossa == "panciata" else _posto(bocca).x)
	verso = signf(_nives.global_position.x - punto) if mossa != "panciata" else (1.0 if lontana == 0 else -1.0)
	if verso == 0.0:
		verso = 1.0
	_cambia("affaccio", (1.25 if mossa == "panciata" else 0.95) - (0.1 if _in_fretta() else 0.0))


# --- Le mosse -------------------------------------------------------------------------

func _balza() -> void:
	_da = _posto(bocca) + Vector2(0, 26)
	_a = Vector2(punto, suolo)
	position = _da
	_cambia("balza", 0.4 if mossa == "panciata" else 0.55)
	Suoni.suona("tubo_spara", -3.0, 0.7)


func _atterra() -> void:
	position = _a
	scale = Vector2.ONE
	_cambia("atterra", 0.2)
	Effetti.scuoti(0.8 if mossa == "panciata" else 0.5)
	Suoni.suona("schianto", -2.0, 0.8)
	for lato in [-1.0, 1.0]:
		Effetti.polvere(get_parent(), Vector2(position.x + lato * 60.0, suolo))
	var p := _nives.global_position
	if absf(p.x - position.x) < 2.3 * U and p.y > suolo - 3.0 * U:
		_nives.ferisci(20.0, Vector2(position.x, suolo - 20.0))
	if mossa == "panciata":
		for lato in [-1.0, 1.0]:
			_rottame(Vector2(position.x + lato * 2.2 * U, suolo), lato * 7.0 * U, 0.4, true)


func _rottame(da: Vector2, vel: float, attesa: float, onda := false) -> void:
	var r := Rottame.new()
	r.vel = vel
	r.attesa = attesa
	r.onda = onda
	r.boss = self
	r.position = da
	get_parent().add_child(r)


## Tira a sé Nives, le mine e i rottami. La sfera, pesante, resiste meglio; chi gli sta dietro non sente nulla.
func _risucchia(delta: float) -> void:
	var gola := position.x + verso * FAUCI
	var d := (_nives.global_position.x - gola) * verso
	if _t > 0.15 and d > -20.0:
		var tiro := (5.4 if _in_fretta() else 4.6) * U * minf(_t * 3.0, 1.0)
		if _nives.raccolta:
			tiro *= 0.55
		elif not _nives.is_on_floor():
			tiro *= 0.6  # se no il salto viaggerebbe insieme al rottame, senza mai scavalcarlo
		_nives.move_and_collide(Vector2(-verso * tiro * delta, 0))
		if d < 0.9 * U and _nives.global_position.y > suolo - 3.4 * U:
			_nives.ferisci(16.0, Vector2(gola, suolo - 40.0))
			_nives.velocity.x = verso * 9.0 * U
			_cambia("gonfia", 0.4)
			_pieno = 2.2
			return
	if _fatti < 2 and _t > 0.1 + _fatti * 0.95:
		_fatti += 1
		var x := (x_destra - 12.0) if verso > 0.0 else (x_sinistra + 12.0)
		_rottame(Vector2(x, suolo), -verso * 10.0 * U, 0.55)
	for m in _nives._mine:
		if not is_instance_valid(m) or m.is_queued_for_deletion():
			continue
		var dm: float = (m.global_position.x - gola) * verso
		if dm > 14.0:
			m.global_position.x -= verso * minf(9.0 * U * delta, dm)
		elif dm > -60.0:
			m.queue_free()
			_inghiotte_mina()
			return


func _inghiotte_mina() -> void:
	inghiottite += 1
	_pieno = 3.8
	_cambia("gonfia", 0.4)
	Suoni.suona("esplosione", -4.0, 0.7)
	Suoni.suona("rutto", 0.0, 0.7)
	Effetti.scuoti(0.6)
	vita = maxi(vita - 6, 1)
	_lampo = 0.12
	if livello and livello.hud:
		livello.hud.avviso("Ha inghiottito la mina!", 1.6)


func _sputa() -> void:
	Suoni.suona("sparo_nemico", -3.0, 0.6)
	var s := Sputo.new()
	s.da = _posto(bocca) + Vector2(0, 8)
	s.a = Vector2(clampf(_nives.global_position.x, x_sinistra + 0.6 * U, x_destra - 0.6 * U), suolo)
	get_parent().add_child(s)


func _contatto() -> void:
	if _nives.raccolta or not fuori():
		return
	var p := _nives.global_position
	var mezza := 44.0 if stato in ["gonfio", "gonfia", "sgonfia"] else 62.0
	if absf(p.x - position.x) < mezza + 9.0 and p.y > suolo - 78.0 and Sagoma.tocca(self, _nives):
		_nives.ferisci(14.0, Vector2(position.x, suolo - 40.0))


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
	_sacca.collision_layer = 0
	_corpo.collision_layer = 0
	for n in get_tree().get_nodes_in_group("siluro_prole"):
		n.queue_free()
	Suoni.musica("")
	Suoni.suona("siluro", 0.0, 0.6)
	Partita.punti(Partita.vale(10000))
	_sprite.modulate = Color.WHITE
	_sprite.position.x = 0.0
	_sprite.play("sconfitta")
	for i in 5:
		Effetti.esplosione(get_parent(), global_position + Vector2(randf_range(-2.5, 2.5) * U, randf_range(-3.5, -1) * U), Color(1.0, 0.7, 0.35), 0.7)
		Effetti.scuoti(0.4)
		Suoni.suona("abbattuto", -4.0)
		await get_tree().create_timer(0.24).timeout
	Suoni.suona("vittoria")
	await get_tree().create_timer(0.8).timeout
	sconfitta.emit()


# --- Aspetto ------------------------------------------------------------------------------------

func _anima() -> void:
	# il muso che si affaccia dal buio della bocca
	_fronte.visible = stato in ["affaccio", "sputa"]
	if _fronte.visible:
		var k := clampf(_t / 0.5, 0.0, 1.0) if stato == "affaccio" else 1.0
		_fronte.position = _posto(bocca) + Vector2(roundf(sin(_t * 40.0) * 1.2), 0)
		_fronte.scale = Vector2.ONE * (0.88 if bocca < 2 else 0.8)
		_fronte.modulate = Color(0.2, 0.16, 0.22, k).lerp(Color(1.1, 1.0, 1.0), k)
	_sprite.visible = fuori() or stato in ["balza", "rientra"]
	z_index = -1 if stato == "rientra" or (stato == "balza" and _t < _durata * 0.5) else 0
	var nome := "striscia"
	var f := 0
	match stato:
		"balza", "rientra":
			f = 1
		"atterra":
			f = 0
		"inspira":
			nome = "inspira"
			f = mini(int(_t / _durata * 3.0), 2)
		"risucchio":
			nome = "inspira" if _t < _durata * 0.7 else "gonfia"
			f = 2 if _t < _durata * 0.7 else 1
		"gonfia":
			nome = "gonfia"
			f = 0 if _t < _durata * 0.5 else 2
		"gonfio":
			nome = "gonfio"
			f = int(_t * 5.0) % 3
		"sgonfia":
			nome = "sgonfia"
			f = 0 if _t < _durata * 0.5 else 1
	_sprite.animation = nome
	_sprite.stop()
	_sprite.frame = f
	_sprite.flip_h = verso > 0.0
	_sprite.offset = Vector2(-CENTRO, -PIEDI)
	var scosso := stato in ["inspira", "risucchio"] or stato == "gonfio" and _t > _durata - 0.5
	_sprite.position.x = roundf(sin(_t * 45.0) * 2.0) if scosso else 0.0
	_sprite.modulate = Color(1.9, 1.7, 1.5) if _lampo > 0.0 else Color.WHITE


## Un punto colpibile (la sacca o la corazza): gira i colpi al Siluro.
class Parte extends Area2D:
	var boss: Node
	var debole := false
	var attivo := true

	func _ready() -> void:
		add_to_group("bersaglio")
		collision_layer = 0
		collision_mask = 0

	func colpisci(danno: int) -> void:
		if collision_layer != 0:
			boss.ferisci(danno, debole and attivo, global_position)

	func urto(danno: int) -> void:
		colpisci(danno)


## Segno dove cadrà la panciata, aria risucchiata, anello sulla sacca scoperta, scintille quando para.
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
		if boss.mossa == "panciata" and boss.stato in ["affaccio", "balza"]:
			var fermo: bool = boss.stato == "balza" or boss._t > boss._durata - boss.FERMO
			var c := Color(1.0, 0.35, 0.2) if fermo else Color(1.0, 0.75, 0.35)
			var p: Vector2 = Vector2(boss.punto, boss.suolo)
			draw_set_transform_matrix(get_global_transform().affine_inverse() * Transform2D(0.0, p))
			draw_polygon(PackedVector2Array([Vector2(-60, 0), Vector2(60, 0), Vector2(44, -150), Vector2(-44, -150)]),
				PackedColorArray([Color(c, 0.3), Color(c, 0.3), Color(c, 0.0), Color(c, 0.0)]))
			draw_set_transform_matrix(get_global_transform().affine_inverse() * Transform2D(0.0, Vector2(1.0, 0.22), 0.0, p + Vector2(0, -4)))
			draw_arc(Vector2.ZERO, 64.0, 0.0, TAU, 32, Color(c, 0.95), 7.0)
			draw_set_transform(Vector2.ZERO)
		if boss.stato in ["inspira", "risucchio"]:
			# righe d'aria che corrono verso la bocca
			var lungo := 300.0 if boss.stato == "risucchio" else 110.0
			for i in 11:
				var k := fposmod(_t * 1.5 + i * 0.173, 1.0)
				var x: float = boss.verso * (boss.FAUCI + (1.0 - k) * lungo)
				var y := lerpf(-14.0 - (i * 37) % 108, -66.0, k * k)
				draw_line(Vector2(x, y), Vector2(x + boss.verso * (10.0 + 22.0 * (1.0 - k)), y), Color(0.95, 0.9, 0.9, 0.5 * sin(k * PI)), 2.0)
		if boss.aperto:
			var k := 0.5 + 0.5 * sin(_t * 9.0)
			var c := Vector2(boss.SACCA.x * boss.verso, -75)
			draw_arc(c, 26.0 + 4.0 * k, 0, TAU, 32, Color(1.0, 0.85, 0.35, 0.55 + 0.35 * k), 2.5)
			draw_arc(c, 36.0 + 6.0 * k, 0, TAU, 32, Color(1.0, 0.85, 0.35, 0.25 * (1.0 - k)), 1.5)
		for q in _parate:
			var p := to_local(q[0])
			var a: float = 1.0 - q[1] / 0.25
			for i in 4:
				var d: Vector2 = Vector2.RIGHT.rotated(i * PI / 2 + PI / 4) * (8.0 + 22.0 * float(q[1]))
				draw_line(p + d * 0.5, p + d, Color(0.85, 0.8, 0.9, a), 1.5)


## Rottame trascinato dal risucchio, o onda di detriti della panciata: raso terra, si salta.
## Prima di partire trema sul posto senza far male: nasce anche accanto a Nives, serve il tempo di saltare.
class Rottame extends Area2D:
	var vel := 0.0
	var attesa := 0.0
	var onda := false
	var boss: Node2D
	var _t := 0.0
	var _s: Sprite2D

	func _ready() -> void:
		add_to_group("proiettile_nemico")
		add_to_group("siluro_prole")
		collision_layer = 0
		collision_mask = 2
		z_index = 2
		Condotte.forma(self, Vector2(26, 20), Vector2(0, -10))
		_s = Sprite2D.new()
		_s.texture = Condotte.tex("attrezzi")
		_s.scale = Vector2(0.62, 0.62)
		_s.position.y = -11
		add_child(_s)

	func _physics_process(delta: float) -> void:
		delta = Partita.passo(delta)
		_t += delta
		if _t < attesa:
			_s.position = Vector2(roundf(sin(_t * 60.0) * 2.0), -11.0)
			_s.modulate = Color.WHITE.lerp(Color(1.6, 1.0, 0.7), _t / attesa)
			return
		_s.modulate = Color.WHITE
		position.x += vel * delta
		_s.position.y = -11.0 - absf(sin(_t * 14.0)) * 4.0
		_s.rotation = sin(_t * 17.0) * 0.18
		if fmod(_t, 0.12) < delta:
			Effetti.scintille(get_parent(), global_position + Vector2(0, -3), Color(0.8, 0.65, 0.5))
		var fine: bool = position.x < boss.x_sinistra + 8.0 or position.x > boss.x_destra - 8.0
		if not onda:  # ingoiato quando arriva alla bocca
			fine = _t > attesa + 0.3 and (fine or (position.x - boss.position.x) * signf(-vel) < boss.FAUCI or not boss.stato in ["risucchio"])
		if fine:
			Effetti.polvere(get_parent(), global_position)
			queue_free()
			return
		for b in get_overlapping_bodies():
			if b.is_in_group("giocatrice"):
				b.ferisci(11.0, global_position)


## Palla sputata ad arco su un segno a terra.
class Sputo extends Node2D:
	const VOLO := 1.15
	var da := Vector2.ZERO
	var a := Vector2.ZERO
	var _t := 0.0
	var _s: AnimatedSprite2D

	func _ready() -> void:
		add_to_group("proiettile_nemico")
		add_to_group("siluro_prole")
		z_index = 3
		position = a
		_s = Condotte.sprite(self, "palla", "palla")
		_s.speed_scale = Partita.ritmo
		_s.offset = Vector2(-8, -8)

	func _physics_process(delta: float) -> void:
		delta = Partita.passo(delta)
		_t += delta
		var k := minf(_t / VOLO, 1.0)
		_s.position = (da - a).lerp(Vector2.ZERO, k) + Vector2(0, -120.0 * sin(k * PI))
		_s.scale = Vector2.ONE * lerpf(0.7, 1.7, k)
		queue_redraw()
		if _t >= VOLO:
			var n := Condotte.nives(self)
			if n and absf(n.global_position.x - a.x) < 1.0 * U and n.global_position.y > a.y - 1.6 * U:
				n.ferisci(12.0, a)
			Effetti.esplosione(get_parent(), a + Vector2(0, -8), Color(1.0, 0.55, 0.25), 0.5)
			Suoni.suona("esplosione", -14.0, 1.5)
			queue_free()

	func _draw() -> void:
		var k := clampf(_t / VOLO, 0.0, 1.0)
		draw_set_transform(Vector2(0, -3), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 26.0 * k, Color(1.0, 0.4, 0.2, 0.35))
		draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 24, Color(1.0, 0.5, 0.25, 0.9), 4.0)
		draw_set_transform(Vector2.ZERO)
