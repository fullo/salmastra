extends Node2D
## Lo Scorpione Parafulmine, boss intermedio del livello 2 del deserto di vetro, a una sola fase.
## La corazza para tutto. Il punto debole è il bulbo della coda, che si raggiunge solo quando il
## pungiglione resta piantato nella sabbia. Mosse, a giro:
##   Pungiglione: un segno a terra insegue Nives e poi si ferma (preavviso): lì cade il pungiglione,
##     che resta bloccato. È il momento buono.
##   Scarica: alza la coda (preavviso), il fulmine la carica e due scintille per lato corrono a terra,
##     una dopo l'altra: si saltano. Subito dopo pianta il pungiglione.
##   Pinze: le pinze si arroventano (preavviso), poi carica in avanti: si scavalca il pericolo a sfera.
##   Temporale: a coda alta chiama quattro fulmini, uno alla volta, dove si trova Nives.
## I due alberi a punta ai lati attirano il fulmine: colpiti in cima (la cima pulsa) mentre lui carica la coda, gliela rubano e
## lui resta stordito, col bulbo a terra più a lungo. È un aiuto, non serve per vincere.
## Non si avvicina alle pareti: non può inchiodare Nives.
## Sprite: assets/d_2_fulmini/scorpione (rivolto a sinistra).

signal sconfitta

const U := 29.0
const MARGINE := 4.4 * U
const PIEDI := 182.0  # riga dei piedi nello sprite 240x187
const BULBO := Vector2(67, -28)  # bulbo piantato, davanti al centro (x verso il muso)
const BULBO_ALTO := Vector2(14, -140)
const MIRA := 0.75
const PASSO_SCINTILLE := 1.05  # fra la prima e la seconda: il tempo di atterrare e risaltare
const FERMO := 0.32  # ultimi secondi della mira: il segno non si muove più
const SEQUENZA := ["pungiglione", "scarica", "pinze", "pungiglione", "temporale", "scarica"]

var nome_boss := "Lo Scorpione Parafulmine"
var livello: Node
var x_sinistra := 0.0  # bordi dell'arena (pixel)
var x_destra := 0.0
var suolo := 0.0
var alberi: Array = []
var vita := 110
var vita_max := 110
var stato := ""
var durezza := 0.95  # quota di danno dei suoi colpi (vedi giocatrice.gd): deve costare una vita al giocatore medio
var aperto := false  # pungiglione piantato: il bulbo si ferisce
var verso := -1.0
var punto := 0.0  # dove cadrà il pungiglione

var _t := 0.0
var _durata := 0.0
var _mosse := 0
var _fatti := 0
var _orologio := 0.0
var _ultimo_colpo := 0.0
var _lampo := 0.0
var _vinto := false
var _nives: CharacterBody2D
var _sprite: AnimatedSprite2D
var _bulbo: Parte
var _corpo: Parte
var _segnale: Segnale
var _fulmini_alberi := 0


func _ready() -> void:
	add_to_group("boss")
	vita_max = Partita.vita_mostro(vita_max)
	vita = vita_max
	_nives = get_tree().get_first_node_in_group("giocatrice")
	_sprite = Folgoriti.sprite(self, "scorpione", "cammina")
	_sprite.speed_scale = Partita.ritmo
	Passo.lega(_sprite, "scorpione")
	_corpo = _parte(false, Vector2(110, 70), Vector2(0, -38))
	Sagoma.segui(_corpo, _sprite, func(): return aperto)
	_bulbo = _parte(true, Vector2(40, 46), Vector2.ZERO)
	_segnale = Segnale.new()
	_segnale.boss = self
	add_child(_segnale)
	position = Vector2(x_destra - MARGINE, suolo)
	_fulmini_alberi = _conta_alberi()
	_cambia("dorme")


func sveglia() -> void:
	_fulmini_alberi = _conta_alberi()
	_cambia("ingresso", 1.6)
	Suoni.suona("scorpione", 0.0, 0.7)


func _parte(debole: bool, misura: Vector2, pos: Vector2) -> Parte:
	var p := Parte.new()
	p.boss = self
	p.debole = debole
	Folgoriti.forma(p, misura, Vector2.ZERO)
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


## Punto davanti (o dietro) al centro, specchiato secondo il verso.
func _davanti(p: Vector2) -> Vector2:
	return Vector2(p.x * verso, p.y)


func _limita(x: float) -> float:
	return clampf(x, x_sinistra + MARGINE, x_destra - MARGINE)


func _conta_alberi() -> int:
	var n := 0
	for a in alberi:
		n += a.fulmini
	return n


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
	var rubato := _conta_alberi() > _fulmini_alberi
	_fulmini_alberi = _conta_alberi()
	match stato:
		"ingresso":
			if finito:
				_cambia("pausa", 0.4)
		"pausa":
			_guarda()
			if finito:
				_cambia("cammina", 1.4)
		"cammina":
			_guarda()
			var d := absf(_nives.global_position.x - position.x)
			if d > 4.0 * U:
				position.x = _limita(position.x + verso * (3.6 if _in_fretta() else 2.9) * U * delta)
			if finito or d <= 4.0 * U and _t > 0.5:
				_scelta()
		"mira":
			if _t < _durata - FERMO:
				_guarda()
				_segui(delta)
			if finito:
				_cambia("pianta", 0.12)
				Suoni.suona("raffica", -8.0, 1.8)
		"pianta":
			if finito:
				_piantato()
		"bloccato":
			if finito:
				aperto = false
				_cambia("strappa", 0.45)
		"strappa":
			if finito:
				_cambia("pausa", 0.3 if _in_fretta() else 0.55)
		"carica":
			if rubato:
				_ruba()
			elif _fatti == 0:
				_fatti = 1
				var f := Folgoriti.Fulmine.new()
				f.avviso = _durata
				f.segno = false
				f.ferisce = false
				f.position = position + _davanti(BULBO_ALTO)
				f.add_to_group("scorpione_prole")
				get_parent().add_child(f)
				Suoni.suona("crepitio", -3.0, 0.8)
			if finito and stato == "carica":
				_cambia("scarica", 1.35)
		"scarica":
			if _fatti < 2 and _t > 0.05 + _fatti * PASSO_SCINTILLE:
				_fatti += 1
				_scintille()
			if finito:
				_mira()
		"pinze_carica":
			_guarda()
			if finito:
				_cambia("pinze", 0.75)
				Suoni.suona("zampe", -2.0, 0.8)
		"pinze":
			position.x = _limita(position.x + verso * 11.5 * U * delta)
			if finito:
				_cambia("pausa", 0.5 if _in_fretta() else 0.8)
		"temporale":
			_guarda()
			if _fatti < 4 and _t > 0.7 + _fatti * 0.7:
				_fatti += 1
				_chiama_fulmine()
			if finito:
				_mira()
	for a in alberi:
		if a.richiamo != (stato == "carica"):
			a.richiamo = stato == "carica"
			a.queue_redraw()
	_bulbo.attivo = aperto
	_bulbo.position = _davanti(BULBO if aperto else BULBO_ALTO)
	_contatto()
	_anima()


func _guarda() -> void:
	var d := _nives.global_position.x - position.x
	if absf(d) > 0.8 * U:
		verso = signf(d)


func _scelta() -> void:
	var mossa: String = SEQUENZA[_mosse % SEQUENZA.size()]
	_mosse += 1
	match mossa:
		"pungiglione":
			_mira()
		"scarica":
			_cambia("carica", 1.15)
			Suoni.suona("scorpione", -4.0, 0.9)
		"pinze":
			_cambia("pinze_carica", 0.7)
			Suoni.suona("chela", -2.0, 0.8)
		"temporale":
			_cambia("temporale", 3.6)
			Suoni.suona("scorpione", -2.0, 1.2)


# --- Le mosse -------------------------------------------------------------------------

func _mira() -> void:
	_cambia("mira", MIRA + (0.0 if _in_fretta() else 0.1))
	punto = position.x + _davanti(BULBO).x
	Suoni.suona("carica", -4.0, 0.8)


## Si sposta perché il pungiglione cada su Nives.
func _segui(delta: float) -> void:
	position.x = _limita(move_toward(position.x, _nives.global_position.x - verso * BULBO.x, 6.5 * U * delta))
	punto = position.x + _davanti(BULBO).x


func _piantato() -> void:
	aperto = true
	_cambia("bloccato", 2.3)
	Effetti.scuoti(0.6)
	Effetti.polvere(get_parent(), Vector2(punto, suolo))
	Suoni.suona("schianto", -2.0, 1.1)
	var p := _nives.global_position
	if absf(p.x - punto) < 1.05 * U and p.y > suolo - 3.2 * U:
		_nives.ferisci(18.0, Vector2(punto - verso * 4.0, suolo - 20))


## Il fulmine è caduto su un albero: la coda resta scarica e il pungiglione finisce a terra.
func _ruba() -> void:
	for f in get_tree().get_nodes_in_group("scorpione_prole"):
		if f is Folgoriti.Fulmine:
			f.queue_free()
	punto = position.x + _davanti(BULBO).x
	aperto = true
	_cambia("bloccato", 3.4)
	Suoni.suona("scorpione", 0.0, 0.6)
	if livello and livello.hud:
		livello.hud.avviso("L'albero gli ha rubato il fulmine!", 1.6)


func _scintille() -> void:
	Suoni.suona("tuono", -9.0, 1.6)
	for lato in [-1.0, 1.0]:
		var o := Scintilla.new()
		o.position = Vector2(position.x + lato * 1.4 * U, suolo)
		o.verso = lato
		o.x_min = x_sinistra
		o.x_max = x_destra
		o.add_to_group("scorpione_prole")
		get_parent().add_child(o)


func _chiama_fulmine() -> void:
	var f := Folgoriti.Fulmine.new()
	f.avviso = 0.95
	f.danno = 12.0
	f.position = Vector2(clampf(_nives.global_position.x, x_sinistra + 0.6 * U, x_destra - 0.6 * U), suolo)
	f.add_to_group("scorpione_prole")
	get_parent().add_child(f)


func _contatto() -> void:
	if _nives.raccolta or stato in ["dorme", "ingresso"]:
		return
	var p := _nives.global_position
	var mezza := 62.0 if stato == "pinze" else 38.0
	if absf(p.x - position.x) < mezza + 9.0 and p.y > suolo - 78.0 and Sagoma.tocca(self, _nives):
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
	_bulbo.attivo = false
	for a in alberi:
		a.richiamo = false
		a.queue_redraw()
	for n in get_tree().get_nodes_in_group("scorpione_prole"):
		n.queue_free()
	Suoni.musica("")
	Suoni.suona("scorpione", 0.0, 0.5)
	Partita.punti(Partita.vale(10000))
	_sprite.modulate = Color.WHITE
	_sprite.position.x = 0.0
	_sprite.play("sconfitta")
	for i in 5:
		Effetti.esplosione(get_parent(), global_position + Vector2(randf_range(-2, 2) * U, randf_range(-3.5, -1) * U), Color(1.0, 0.75, 0.4), 0.7)
		Effetti.scuoti(0.4)
		Suoni.suona("abbattuto", -4.0)
		await get_tree().create_timer(0.24).timeout
	Suoni.suona("vittoria")
	await get_tree().create_timer(0.8).timeout
	sconfitta.emit()


# --- Aspetto ------------------------------------------------------------------------------------

func _anima() -> void:
	var nome := "cammina"
	var f := 0
	match stato:
		"ingresso":
			nome = "carica"
			f = 2 if _t > 0.4 and _t < 1.3 else 0
		"cammina":
			f = -1 if absf(_nives.global_position.x - position.x) > 4.0 * U else 0
		"mira":
			nome = "pungiglione"
			f = 0 if _t < 0.2 else 1
		"pianta":
			nome = "pungiglione"
			f = 1
		"bloccato":
			nome = "pungiglione"
			f = 2 if _t < 0.12 else (3 if _t < 0.4 else 4 + int(_t * 6.0) % 2)
		"strappa":
			nome = "pungiglione"
			f = 3 if _t < 0.25 else 1
		"carica":
			nome = "carica"
			f = mini(int(_t / _durata * 5.0), 4)
		"scarica":
			nome = "carica"
			f = 5 if _t < 0.2 or _t > PASSO_SCINTILLE and _t < PASSO_SCINTILLE + 0.2 else 3
		"temporale":
			nome = "carica"
			f = 2 + int(_t * 6.0) % 2
		"pinze_carica", "pinze":
			nome = "rovente"
			f = int(_t * 12.0) % 2
	if f < 0:
		if _sprite.animation != nome or not _sprite.is_playing():
			_sprite.play(nome)
	else:
		_sprite.animation = nome
		_sprite.stop()
		_sprite.frame = f
	_sprite.flip_h = verso > 0.0
	_sprite.offset = Vector2(-120, -PIEDI)
	var scosso := stato == "pinze_carica" or stato == "strappa" or stato == "bloccato" and _t > _durata - 0.5
	_sprite.position = Vector2(roundf(sin(_t * 45.0) * 2.0) if scosso else 0.0, 0)
	_sprite.modulate = Color(1.9, 1.7, 1.5) if _lampo > 0.0 else Color.WHITE


## Un punto colpibile (il bulbo o la corazza): gira i colpi allo Scorpione.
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


## Segno a terra dove cadrà il pungiglione; anello sul bulbo scoperto; scintille grigie quando para.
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
		if boss.stato == "mira" or boss.stato == "pianta":
			var fermo: bool = boss.stato == "pianta" or boss._t > boss._durata - boss.FERMO
			var x: float = boss.punto - boss.position.x
			var c := Color(1.0, 0.35, 0.2) if fermo else Color(1.0, 0.75, 0.35)
			draw_polygon(PackedVector2Array([Vector2(x - 12, 0), Vector2(x + 12, 0), Vector2(x + 7, -110), Vector2(x - 7, -110)]),
				PackedColorArray([Color(c, 0.35), Color(c, 0.35), Color(c, 0.0), Color(c, 0.0)]))
			draw_set_transform(Vector2(x, -4), 0.0, Vector2(1.0, 0.32))
			draw_arc(Vector2.ZERO, 27.0, 0.0, TAU, 24, Color(c, 0.95), 5.0)
			draw_set_transform(Vector2.ZERO)
		if boss.aperto:
			var k := 0.5 + 0.5 * sin(_t * 9.0)
			var c: Vector2 = boss._davanti(boss.BULBO)
			draw_arc(c, 24.0 + 4.0 * k, 0, TAU, 32, Color(1.0, 0.85, 0.35, 0.55 + 0.35 * k), 2.5)
			draw_arc(c, 33.0 + 6.0 * k, 0, TAU, 32, Color(1.0, 0.85, 0.35, 0.25 * (1.0 - k)), 1.5)
		for q in _parate:
			var p := to_local(q[0])
			var a: float = 1.0 - q[1] / 0.25
			for i in 4:
				var d: Vector2 = Vector2.RIGHT.rotated(i * PI / 2 + PI / 4) * (8.0 + 22.0 * float(q[1]))
				draw_line(p + d * 0.5, p + d, Color(0.85, 0.8, 0.9, a), 1.5)


## Scintilla che corre sul pavimento fino alla parete. Si salta.
class Scintilla extends Area2D:
	var verso := 1.0
	var x_min := -INF
	var x_max := INF

	func _ready() -> void:
		add_to_group("proiettile_nemico")
		collision_layer = 0
		collision_mask = 2
		z_index = 2
		Folgoriti.forma(self, Vector2(26, 18), Vector2(0, -9))
		var s := Folgoriti.sprite(self, "saetta", "scintilla", 1.0)
		s.speed_scale = Partita.ritmo
		s.play("scintilla")

	func _physics_process(delta: float) -> void:
		delta = Partita.passo(delta)
		position.x += verso * 7.0 * U * delta
		if position.x < x_min + 0.4 * U or position.x > x_max - 0.4 * U:
			Effetti.scintille(get_parent(), global_position, Color(1.0, 0.85, 0.5))
			queue_free()
			return
		for b in get_overlapping_bodies():
			if b.is_in_group("giocatrice"):
				b.ferisci(12.0, global_position)
