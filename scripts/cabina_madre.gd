extends Node2D
## La Cabina Madre, boss intermedio del livello 2 del bioma B («Le Teleferiche»), a una sola fase.
## È la grande cabina di servizio della stazione di vetta, rianimata dai cristalli cresciuti nel
## motore. Corre su due funi sotto il tetto dell'arena. Mosse, a giro:
##   Benna: si mette sopra Nives, le braccia scuotono una benna (preavviso e segno a terra),
##     la lasciano cadere: dalla benna rotola un masso di sale lungo il pavimento verso Nives.
##     Il masso si salta, o si spacca a colpi. Dopo la benna apre le porte: il nucleo è scoperto.
##   Bulloni: attraversa l'arena e lascia cadere bulloni roventi, ognuno annunciato da un segno.
##   Pendolo: trema e sbuffa vapore (preavviso), poi si sgancia in basso e spazza l'arena con le
##     braccia a un'unità e mezza dal suolo: in piedi si viene colpiti, a sfera ci si passa sotto.
##     Alla fine resta giù, intontita, a porte aperte.
## Il nucleo di cristallo dietro le porte è l'unico punto debole: le placche parano il resto.
## La Torcia tenuta sui finestrini la abbaglia: apre le porte e i colpi valgono il doppio
## (non è necessario: le porte si aprono comunque dopo la benna e dopo il pendolo).
## Sprite dalla tavola di Francesco (assets/b_2_monte/cabina_madre e colpi_cabina).

signal sconfitto

const U := 29.0
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
const CreaturaMonte2 := preload("res://scripts/creatura_monte2.gd")
const LARGA := 4.8  # unità
const ALTA := 3.0  # corpo, unità
const FUNE_SU := 9.6  # la fune sta 9,6 unità sopra il pavimento
const APPESA := 1.5  # dal carrello al tetto della cabina
const BRACCIA := 1.1  # sotto il fondo della cabina
const BASSO_PENDOLO := 1.5  # nel pendolo la punta delle braccia passa a questa quota dal suolo

var nome_boss := "La Cabina Madre"
var livello: Node
var x_sinistra := 0.0  # bordi dell'arena (pixel)
var x_destra := 0.0
var suolo := 0.0  # quota del pavimento (pixel)
var vita := 76
var vita_max := 76
var stato := ""
var durezza := 0.95  # quota di danno dei suoi colpi (vedi giocatrice.gd): deve costare una vita al giocatore medio
var aperta := false  # porte aperte: il nucleo si può ferire
var calo := 0.0  # quanto è scesa sotto la sua quota normale (pixel)
var inclina := 0.0
# oscillazione da cabina appesa: quando parte resta indietro, quando frena va avanti
var _ondeggia := 0.0
var _v_ondeggia := 0.0
var _x_prima := NAN

var _t := 0.0
var _attesa := 0.0
var _mosse := 0
var _x_meta := 0.0
var _x_da := 0.0
var _bulloni := 0
var _benna_x := 0.0
var _porte := 0.0  # 0 chiuse, 1 aperte (disegno)
var _abbaglio := 0.0
var _ricarica_abbaglio := 0.0
var _forte := false  # abbagliata: colpi doppi
var _orologio := 0.0
var _ultimo_colpo := 0.0
var _vinto := false
var _nives: Node2D
var _nucleo: Parte
var _corpo: Parte  # a sinistra della porta
var _corpo_dx: Parte  # a destra della porta
var _scheletro: Node2D  # segue il corpo e la sua inclinazione: le parti colpibili ci stanno dentro
var _benna_giu: Node2D
var _segnale: Segnale
var _sequenza := ["benna", "bulloni", "benna", "pendolo"]
var _sprite: AnimatedSprite2D
var _era_aperta := false
var _lampo := 0.0  # colpo sul nucleo: un attimo il fotogramma «colpito»
# nello sprite (218x202) la fune passa alla riga 20, il corpo va dalla riga 64 alla 150,
# la porta col nucleo sta 22 pixel a destra del centro
const RIGA_FUNE := 20.0
const NUCLEO_X := 22.0


func _ready() -> void:
	add_to_group("boss")
	vita_max = Partita.vita_mostro(vita_max)
	vita = vita_max
	z_index = 1
	_nives = get_tree().get_first_node_in_group("giocatrice")
	_sprite = Teleferica.sprite(self, "cabina_madre", Vector2.ZERO)
	_sprite.speed_scale = Partita.ritmo
	_sprite.centered = false
	_sprite.play("corsa")
	# il corpo in due pezzi ai lati della porta: davanti alla porta c'è solo il nucleo, così a porte
	# aperte un colpo nella porta arriva al nucleo (a porte chiuse lo para l'anta)
	_scheletro = Node2D.new()
	add_child(_scheletro)
	var w := LARGA * U
	var porta := 1.5 * U
	var sx := w * 0.5 + NUCLEO_X - porta * 0.5  # larghezza a sinistra della porta
	var dx := w - sx - porta
	_corpo = _parte(false, Vector2(sx, ALTA * U))
	_corpo.position.x = -w * 0.5 + sx * 0.5
	_corpo_dx = _parte(false, Vector2(dx, ALTA * U))
	_corpo_dx.position.x = w * 0.5 - dx * 0.5
	_nucleo = _parte(true, Vector2(porta, ALTA * U))
	_nucleo.position.x = NUCLEO_X
	_segnale = Segnale.new()
	_segnale.boss = self
	add_child(_segnale)
	position = Vector2(x_destra + 4.0 * U, suolo - FUNE_SU * U)
	_x_meta = (x_sinistra + x_destra) * 0.5 + 3.0 * U
	_cambia("ingresso")


func _parte(nucleo: bool, misura: Vector2) -> Parte:
	var p := Parte.new()
	p.boss = self
	p.nucleo = nucleo
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = misura
	f.shape = r
	p.add_child(f)
	_scheletro.add_child(p)
	return p


func _cambia(s: String) -> void:
	stato = s
	_t = 0.0


## Centro del corpo della cabina (pixel, globale).
func centro() -> Vector2:
	return global_position + Vector2(0, (APPESA + ALTA * 0.5) * U + calo)


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_orologio += delta
	if _vinto:
		_sprite.position = Vector2(0, calo)
		return
	_t += delta
	_attesa -= delta
	_ricarica_abbaglio -= delta
	match stato:
		"ingresso":
			_vai_verso(_x_meta, 6.0 * U, delta)
			if absf(position.x - _x_meta) < 2.0:
				Suoni.suona("frenata", -2.0, 0.7)
				_cambia("pausa")
				_attesa = 1.0
		"pausa":
			calo = move_toward(calo, 0.0, 3.0 * U * delta)
			if _attesa <= 0.0 and calo <= 0.0:
				_scelta()
		"sposta":
			if _vai_verso(_x_meta, 6.5 * U, delta):
				_arrivata()
		"benna_scuote":
			if _t > 0.75:
				_lascia_benna()
				_cambia("aperta")
				_attesa = 2.6
				_apri()
		"aperta":
			if _attesa <= 0.0:
				_chiudi()
				_cambia("pausa")
				_attesa = 0.6
		"bulloni":
			if _vai_verso(_x_meta, 4.5 * U, delta):
				_cambia("pausa")
				_attesa = 0.8
			elif _t > 0.42:
				_t = 0.0
				_bullone()
		"pendolo_carica":
			inclina = sin(_t * 40.0) * 0.04
			if _t > 1.1:
				_cambia("pendolo")
				Suoni.suona("schianto", -4.0, 0.6)
		"pendolo":
			# scende e spazza tutta l'arena fino all'altro capo
			var giu := FUNE_SU * U - (APPESA + ALTA + BRACCIA) * U - BASSO_PENDOLO * U
			calo = move_toward(calo, giu, 10.0 * U * delta)
			inclina = lerpf(inclina, -0.18 * signf(_x_meta - position.x), delta * 5.0)
			if _vai_verso(_x_meta, 9.0 * U, delta) and calo >= giu - 1.0:
				inclina = 0.0
				Effetti.scuoti(0.6)
				_cambia("intontita")
				_attesa = 2.8
				_apri()
		"intontita":
			inclina = sin(_t * 3.0) * 0.05
			if _attesa <= 0.0:
				inclina = 0.0
				_chiudi()
				_cambia("pausa")
				_attesa = 0.5
		"abbagliata":
			inclina = sin(_t * 18.0) * 0.03
			if _attesa <= 0.0:
				_forte = false
				_chiudi()
				_cambia("pausa")
				_attesa = 0.5
	_oscilla(delta)
	_porte = move_toward(_porte, 1.0 if aperta else 0.0, delta * 4.0)
	_controlla_fascio(delta)
	_aggiorna_parti()
	_contatto()
	_anima(delta)
	queue_redraw()


var _dopo_sposta := ""


## La cabina pende dal carrello: segue la velocità con una molla smorzata, così si vede che
## è appesa e non scivola rigida sulla fune. Nel pendolo l'inclinazione è già disegnata.
func _oscilla(delta: float) -> void:
	if is_nan(_x_prima):
		_x_prima = position.x
	var vx := (position.x - _x_prima) / maxf(delta, 0.001)
	_x_prima = position.x
	var meta := 0.0
	if stato in ["pendolo", "pendolo_carica"]:
		_ondeggia = move_toward(_ondeggia, 0.0, delta)
		_v_ondeggia = 0.0
		return
	meta = clampf(-vx / (6.5 * U), -1.2, 1.2) * 0.09
	_v_ondeggia += (-(_ondeggia - meta) * 22.0 - _v_ondeggia * 2.2) * delta
	_ondeggia += _v_ondeggia * delta


func _vai_verso(x: float, v: float, delta: float) -> bool:
	position.x = move_toward(position.x, x, v * delta)
	return absf(position.x - x) < 1.0


func _x_valida(x: float) -> float:
	var m := LARGA * 0.5 * U + 0.5 * U
	return clampf(x, x_sinistra + m, x_destra - m)


func _scelta() -> void:
	var mossa: String = _sequenza[_mosse % _sequenza.size()]
	_mosse += 1
	var nx: float = _nives.global_position.x if _nives else position.x
	match mossa:
		"benna":
			# sopra Nives, un po' in anticipo verso dove guarda
			_x_meta = _x_valida(nx)
			_dopo_sposta = "benna_scuote"
			_cambia("sposta")
			_benna_x = _x_meta
		"bulloni":
			# da un capo all'altro, partendo dal capo più vicino
			var da_sinistra := position.x < (x_sinistra + x_destra) * 0.5
			_x_meta = _x_valida(x_destra if da_sinistra else x_sinistra)
			_bulloni = 0
			_cambia("bulloni")
		"pendolo":
			# va al capo lontano da Nives e spazza verso l'altro
			var lontano := x_sinistra if nx > (x_sinistra + x_destra) * 0.5 else x_destra
			_x_meta = _x_valida(lontano)
			_dopo_sposta = "pendolo_prepara"
			_cambia("sposta")


## Arrivata sopra il punto scelto: comincia la mossa vera, col suo preavviso.
func _arrivata() -> void:
	match _dopo_sposta:
		"benna_scuote":
			_cambia("benna_scuote")
			_segno(_benna_x, 0.75 + _caduta(suolo - _quota_braccia()))
			Suoni.suona("carica", -6.0, 1.2)
		"pendolo_prepara":
			var altro := x_destra if position.x < (x_sinistra + x_destra) * 0.5 else x_sinistra
			_x_meta = _x_valida(altro)
			_cambia("pendolo_carica")
			Suoni.suona("carica", -2.0, 0.6)
			Effetti.polvere(get_parent(), centro() + Vector2(0, ALTA * 0.5 * U))


func _quota_braccia() -> float:
	return global_position.y + (APPESA + ALTA + BRACCIA) * U + calo


func _caduta(h: float) -> float:
	return sqrt(2.0 * maxf(h, 1.0) / (24.0 * U))


func _segno(x: float, durata: float) -> void:
	var s := CreaturaMonte2.SegnoBullone.new()
	s.position = Vector2(x, suolo) - get_parent().global_position
	s.durata = durata
	get_parent().add_child(s)


func _lascia_benna() -> void:
	var b := BennaCadente.new()
	b.position = Vector2(_benna_x, _quota_braccia()) - get_parent().global_position
	b.suolo = suolo - get_parent().global_position.y
	b.boss = self
	get_parent().add_child(b)
	Suoni.suona("frenata", -6.0, 1.5)


## La benna caduta: dove tocca il suolo nasce un masso che rotola verso Nives.
func benna_a_terra(x: float) -> void:
	Effetti.scuoti(0.4)
	Suoni.suona("schianto", -4.0)
	Effetti.polvere(get_parent(), Vector2(x, suolo))
	if _vinto:
		return
	var m := Masso.new()
	m.position = Vector2(x, suolo) - get_parent().global_position
	m.verso = signf(_nives.global_position.x - x) if _nives and absf(_nives.global_position.x - x) > 4.0 else (1.0 if x < (x_sinistra + x_destra) * 0.5 else -1.0)
	m.x_min = x_sinistra
	m.x_max = x_destra
	get_parent().add_child(m)


func _bullone() -> void:
	_bulloni += 1
	var x := position.x
	_segno(x, _caduta(suolo - _quota_braccia()) + 0.05)
	var p := ProiettileNemico.new()
	p.aspetto = "dardo"
	p.velocita = Vector2(0, 0.5 * U)
	p.gravita = 24.0 * U
	p.danno = 12.0
	p.durata = 3.0
	p.position = Vector2(x, _quota_braccia()) - get_parent().global_position
	get_parent().add_child(p)
	p._sprite.sprite_frames = Teleferica.fotogrammi("colpi_cabina")
	p._sprite.play("bullone")


func _apri() -> void:
	aperta = true
	Suoni.suona("cancello", -6.0, 1.4)


func _chiudi() -> void:
	aperta = false
	Suoni.suona("cancello", -8.0, 1.0)


## La Torcia tenuta sui finestrini (davanti al corpo) per un po': la cabina resta abbagliata.
func _controlla_fascio(delta: float) -> void:
	if aperta or stato in ["ingresso", "pendolo", "pendolo_carica"] or _ricarica_abbaglio > 0.0 or _nives == null:
		_abbaglio = 0.0
		return
	var f: Node2D = _nives.get("_fascio")
	if f == null or not f.visible or not f.get("attivo"):
		_abbaglio = maxf(_abbaglio - delta, 0.0)
		return
	var da: Vector2 = _nives.bocca() if _nives.has_method("bocca") else _nives.global_position
	var dir: Vector2 = Vector2(_nives.mira.x, -_nives.mira.y).normalized()
	var c := centro()
	var verso_c := c - da
	var lungo := verso_c.dot(dir)
	var lontano := (verso_c - dir * lungo).length()
	if lungo > 0.0 and lungo < 12.0 * U and lontano < LARGA * 0.5 * U:
		_abbaglio += delta
		if _abbaglio > 0.8:
			_abbaglio = 0.0
			_ricarica_abbaglio = 7.0
			_forte = true
			Suoni.suona("abbaglio", -2.0)
			_apri()
			_cambia("abbagliata")
			_attesa = 2.4
	else:
		_abbaglio = maxf(_abbaglio - delta, 0.0)


func _aggiorna_parti() -> void:
	var c := centro() - global_position
	_scheletro.position = c
	_scheletro.rotation = 0.0 if stato == "pendolo" else inclina + _ondeggia
	_nucleo.attivo = aperta


func _contatto() -> void:
	if _nives == null or _nives.raccolta:
		return
	var p: Vector2 = _nives.global_position + Vector2(0, -0.9 * U)
	var c := centro()
	var giu := (ALTA * 0.5 + BRACCIA) * U
	if absf(p.x - c.x) < LARGA * 0.5 * U + 6.0 and p.y > c.y - ALTA * 0.5 * U - 4.0 and p.y < c.y + giu + 0.9 * U and Sagoma.tocca(self, _nives):
		_nives.ferisci(18.0, c)


# --- Danni ------------------------------------------------------------------------

func ferisci(danno: int, sul_nucleo: bool, dove: Vector2) -> void:
	if _vinto:
		return
	if not sul_nucleo or not aperta:
		Suoni.suona("parata", -8.0)
		_segnale.parata(dove)
		return
	if _orologio - _ultimo_colpo < 0.05:
		return
	_ultimo_colpo = _orologio
	var vale := danno * (2 if _forte else 1)
	vita -= vale
	_segnale.colpo = 0.12
	_lampo = 0.1
	Suoni.suona("colpo_boss", -3.0)
	Partita.punti(10 * vale)
	if vita <= 0:
		vita = 0
		_sconfitta()


func _sconfitta() -> void:
	_vinto = true
	aperta = true
	for n in get_tree().get_nodes_in_group("proiettile_nemico"):
		n.queue_free()
	for n in get_tree().get_nodes_in_group("masso_boss"):
		n.queue_free()
	Suoni.musica("")
	Suoni.suona("stridio", 0.0, 0.6)
	inclina = 0.0
	_sprite.rotation = 0.0
	_sprite.play("sconfitta")
	Partita.punti(Partita.vale(10000))
	for i in 6:
		Effetti.esplosione(get_parent(), centro() + Vector2(randf_range(-2, 2), randf_range(-1, 1)) * U, Color(0.8, 0.6, 1.0), 0.7)
		Effetti.scuoti(0.4)
		Suoni.suona("abbattuto", -4.0)
		await get_tree().create_timer(0.2).timeout
	# si stacca dalle funi e precipita sul pavimento
	var t := create_tween()
	t.tween_property(self, "calo", FUNE_SU * U - (APPESA + ALTA) * U, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await t.finished
	Effetti.esplosione(get_parent(), centro(), Color(1.0, 0.75, 0.5), 1.4, "boss_grande")
	Effetti.scuoti(1.0)
	Suoni.suona("vittoria")
	var t2 := create_tween()
	t2.tween_property(self, "modulate:a", 0.0, 0.8)
	await t2.finished
	sconfitto.emit()


# --- Aspetto ---------------------------------------------------------------------------

## Sceglie l'animazione dallo stato; lo sprite scende con la cabina, il carrello resta sulla fune.
func _anima(delta: float) -> void:
	_lampo = maxf(_lampo - delta, 0.0)
	if aperta != _era_aperta:
		_era_aperta = aperta
		if aperta:
			_sprite.play("apertura")
		else:
			_sprite.play_backwards("apertura")
	var nome := "corsa"
	var fermo := -1
	match stato:
		"benna_scuote":
			nome = "benna"
			fermo = int(_t * 16.0) % 2 if _t < 0.6 else 2
		"sposta":
			if _dopo_sposta == "benna_scuote":
				nome = "benna"
				fermo = 0
		"pendolo_carica":
			nome = "rabbia"
		"pendolo":
			nome = "pendolo"
	if aperta:
		nome = "colpito" if _lampo > 0.0 else "aperta"
	if _vinto:
		pass
	elif _sprite.animation == "apertura" and _sprite.is_playing():
		pass  # le porte si stanno aprendo o chiudendo
	elif fermo >= 0:
		_sprite.animation = nome
		_sprite.stop()
		_sprite.frame = fermo
	elif _sprite.animation != nome or not _sprite.is_playing():
		_sprite.play(nome)
	var w := _sprite.sprite_frames.get_frame_texture(_sprite.animation, 0).get_width()
	# il pendolo ha già l'inclinazione disegnata
	_sprite.rotation = 0.0 if stato == "pendolo" or _vinto else inclina + _ondeggia
	_sprite.offset = Vector2(-w * 0.5, -RIGA_FUNE)
	_sprite.position = Vector2(0, calo)


func _draw() -> void:
	# quando la cabina scende sotto la fune, due tiranti la tengono al carrello
	if calo < 2.0 or _vinto:
		return
	for dx in [-0.75, 0.75]:
		var su := Vector2(dx * U, 0)
		var giu := Vector2(dx * U, calo + 6.0)
		draw_line(su, giu, Teleferica.BORDO, 4.0)
		draw_line(su, giu, Color(0.42, 0.36, 0.4), 2.0)
	draw_rect(Rect2(Vector2(-1.1 * U, -6), Vector2(2.2 * U, 9)), Teleferica.BORDO)
	draw_rect(Rect2(Vector2(-1.0 * U, -5), Vector2(2.0 * U, 6)), Teleferica.FERRO_SCURO)


## Un punto colpibile (il nucleo o il corpo): gira i colpi alla cabina.
class Parte extends Area2D:
	var boss: Node
	var nucleo := false
	var attivo := true

	func _ready() -> void:
		add_to_group("bersaglio")
		collision_layer = 4
		collision_mask = 0

	func colpisci(danno: int) -> void:
		boss.ferisci(danno, nucleo and attivo, global_position)

	func urto(danno: int) -> void:
		boss.ferisci(danno, nucleo and attivo, global_position)


## Anello che pulsa sul nucleo a porte aperte; scintilla grigia quando le placche parano.
class Segnale extends Node2D:
	var boss: Node2D
	var colpo := 0.0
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
		colpo = maxf(colpo - delta, 0.0)
		for q in _parate:
			q[1] += delta
		_parate = _parate.filter(func(q): return q[1] < 0.25)
		queue_redraw()

	func _draw() -> void:
		if boss._vinto:
			return
		var k := 0.5 + 0.5 * sin(_t * 9.0)
		if boss.aperta:
			var c := to_local(boss.centro() + Vector2(boss.NUCLEO_X, 0.1 * U))
			var col := Color(1.0, 0.85, 0.35) if not boss._forte else Color(1.0, 0.45, 0.3)
			draw_arc(c, 24.0 + 4.0 * k, 0, TAU, 32, Color(col, 0.55 + 0.35 * k), 2.5)
			draw_arc(c, 32.0 + 6.0 * k, 0, TAU, 32, Color(col, 0.25 * (1.0 - k)), 1.5)
		for q in _parate:
			var p := to_local(q[0])
			var a: float = 1.0 - q[1] / 0.25
			for i in 4:
				var d: Vector2 = Vector2.RIGHT.rotated(i * PI / 2 + PI / 4) * (6.0 + 20.0 * float(q[1]))
				draw_line(p + d * 0.5, p + d, Color(0.75, 0.8, 0.9, a), 1.5)


## La benna che cade dalle braccia: tocca il suolo e lì nasce il masso.
class BennaCadente extends Node2D:
	var suolo := 0.0  # pixel, coordinate del padre
	var boss: Node
	var _v := 0.0

	func _ready() -> void:
		z_index = 1
		Teleferica.sprite(self, "colpi_cabina", Vector2(0, 2)).play("benna")

	func _physics_process(delta: float) -> void:
		delta = Partita.passo(delta)
		_v += 24.0 * U * delta
		position.y += _v * delta
		if position.y >= suolo - 8.0:
			if is_instance_valid(boss):
				boss.benna_a_terra(global_position.x)
			queue_free()
		queue_redraw()



## Masso di sale che rotola sul pavimento dell'arena. Fa male anche a sfera (è un proiettile):
## si salta, o si spacca a colpi (5). Contro il muro si sbriciola.
class Masso extends Area2D:
	var verso := 1.0
	var x_min := -INF
	var x_max := INF
	var vita := 5
	var velocita := 6.5 * U
	const R := 0.7 * U
	var _giro := 0.0
	var _sp: AnimatedSprite2D

	func _ready() -> void:
		add_to_group("bersaglio")
		add_to_group("masso_boss")
		collision_layer = 4
		collision_mask = 2
		var f := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = R - 3.0
		f.shape = c
		f.position.y = -R
		add_child(f)
		body_entered.connect(_su_corpo)
		_sp = Teleferica.sprite(self, "colpi_cabina", Vector2(0, -R - 1.5))
		_sp.speed_scale = Partita.ritmo
		_sp.play("masso")
		_sp.flip_h = verso < 0.0
		Suoni.suona("sgretola", -6.0, 0.7)

	func _physics_process(delta: float) -> void:
		delta = Partita.passo(delta)
		position.x += verso * velocita * delta
		_giro += verso * velocita * delta / R
		var gx := global_position.x
		if gx < x_min + R or gx > x_max - R:
			_rompi()
			return
		for b in get_overlapping_bodies():
			_su_corpo(b)
		queue_redraw()

	func _su_corpo(b: Node) -> void:
		if b.is_in_group("giocatrice"):
			b.ferisci(14.0, global_position + Vector2(0, -R))

	func colpisci(danno: int) -> void:
		vita -= danno
		Suoni.suona("parata", -10.0, 1.4)
		if vita <= 0:
			Partita.punti(100)
			_rompi()

	func urto(danno: int) -> void:
		colpisci(danno)

	func _rompi() -> void:
		if is_queued_for_deletion():
			return
		Effetti.esplosione(get_parent(), global_position + Vector2(0, -R), Color(0.95, 0.92, 0.96), 0.7)
		Suoni.suona("sgretola", -4.0)
		queue_free()
