extends Node2D
## La Talpa della Stella, mega boss del bioma C (la grotta), in tre fasi.
## Cieca e colossale: la stella di cristallo sul muso è il suo udito e il suo punto debole. Si colpisce
## solo quando è scoperta (anello che pulsa); gli altri colpi sono parati (scintilla grigia).
##   Fase 1, sotto il pavimento: un cumulo di terra insegue Nives, si ferma e si gonfia (preavviso),
##     poi la talpa emerge. Mentre annusa la stella è scoperta. Varianti: zolle lanciate da lontano,
##     tre artigliate in fila prima di emergere. Una mina o un colpo a terra sul cumulo la stanano.
##   Fase 2, in ascolto: al buio, aggrappata alla parete, balza dove ha sentito l'ultimo rumore
##     (spari e mine: vedi grotta/rumori.gd). Un cristallo che suona copre tutto il resto: ci si schianta sopra
##     e resta confusa, ma al turno dopo non si fida più dei cristalli (restano spenti) e ascolta solo Nives.
##     In silenzio scuote la volta (tre sassi segnati), poi tira a indovinare e sbaglia.
##     A metà energia ascolta meno e, dopo il colpo a terra, balza subito una seconda volta.
##   Fase 3, il muro: ferita, carica da una parete all'altra. Ogni testata la stordisce, fa cadere
##     sassi e apre una lama di luce; se ci passa dentro resta abbagliata.
##     Sfinita, si travolge a sfera: vola contro il muro di fondo e lo sfonda.

signal sconfitto

const U := 29.0
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
const Gipeto := preload("res://scripts/gipeto.gd")  # preavvisi a terra e anello del punto debole
const Grafica := preload("res://scripts/talpa_grafica.gd")
const VITA_FASI := {1: 110, 2: 110, 3: 100}
const MOSSE := {
	1: ["emerge", "zolle", "emerge", "artigli", "zolle", "artigli"],
	3: ["carica", "colpo", "carica", "carica", "colpo"],
}
const ANIMAZIONI := ["f1_cumulo", "f1_emerge", "f1_annusa", "f1_scava", "f2_parete", "f2_balzo", "f2_colpo",
	"f2_confusa", "f3_carica", "f3_schianto", "f3_abbagliata", "f3_sconfitta"]
const PARETE := 63.0  # aggrappata: distanza fra il centro del disegno e la parete
const QUOTA_PARETE := 2.4 * U  # aggrappata: altezza dal pavimento
const MEZZA := 96.0  # mezza lunghezza a quattro zampe
const PREAVVISO_EMERGE := 0.85
const COLPO := 0.95  # da quando si alza sulle zampe a quando batte a terra
const BLOCCA_UDITO := 1.7  # dopo tanto ascolto sceglie il bersaglio e non lo cambia più
const BLOCCA_UDITO_FURIA := 1.3  # lo stesso, a metà energia
const CONFUSA := 2.6  # quanto resta confusa dopo lo schianto su un cristallo
const SCOPERTA := 2.5  # quanto resta a terra dopo il colpo: è il premio di chi schiva senza cristalli
const PREAVVISO_BALZO2 := 0.9  # il secondo balzo di fila: il segno è già fermo

var nome_boss := "La Talpa della Stella"
var livello: Node  # StageBossC
var x_sinistra := 0.0  # pareti dell'arena (pixel)
var x_destra := 0.0
var fase := 1
var vita := 110
var vita_max := 110
var ingannata := 0  # quante volte un cristallo l'ha ingannata

var stato := ""
var cristallo_aperto := false  # la stella è scoperta (il nome serve al Segnale in comune col Gipeto)
var _t := 0.0
var _orologio := 0.0
var _attesa := 0.0
var _mossa := 0
var _corrente := ""
var _dir := -1.0  # verso cui guarda (i disegni guardano a sinistra)
var _nives: CharacterBody2D
var _da := Vector2.ZERO
var _a := Vector2.ZERO
var _durata := 1.0
var _segno: Node2D
var _fatti := 0
var _contatto := false
var _vinto := false
var _velocita := 0.0
var _doppia := false  # fase 3: la seconda carica di fila
var _sentito := Vector2.INF  # l'ultimo rumore, in pixel (INF: silenzio)
var _bersaglio: Node2D = null  # il cristallo contro cui sta balzando
var _t_onda := 0.0
var _diffidente := false  # fase 2: appena ingannata, per un turno i cristalli non la attirano
var _ritardo := 0.0  # fase 2: attesa in più prima del balzo
var _secondo := false  # fase 2: ha già fatto il secondo balzo di fila
var _ultimo_colpo := {}
var _spiegato := {}
var _sprite: AnimatedSprite2D
var _cristallo: Area2D
var _corpo: Area2D
var _urto: Area2D
var _segnale: Node2D


func _ready() -> void:
	add_to_group("boss")
	z_index = -1
	_nives = get_tree().get_first_node_in_group("giocatrice")
	_sprite = AnimatedSprite2D.new()
	_sprite.speed_scale = Partita.ritmo
	_sprite.sprite_frames = Grafica.strisce(ANIMAZIONI)
	add_child(_sprite)
	Passo.lega(_sprite, "talpa")
	_cristallo = _area(Vector2(54, 54), true, "cristallo")
	_cristallo.add_to_group("luce")  # nella fase 2 la stella fa luce
	_corpo = _area(Vector2(100, 74), false, "corpo")
	Sagoma.segui(_corpo, _sprite, func(): return cristallo_aperto)
	_urto = Area2D.new()
	_urto.collision_layer = 0
	_urto.collision_mask = 2
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(120, 70)  # più stretto del disegno: zampe e coda non feriscono
	f.shape = r
	f.position.y = -40
	_urto.add_child(f)
	add_child(_urto)
	_segnale = Gipeto.Segnale.new()
	_segnale.boss = self
	add_child(_segnale)
	vita_max = Partita.vita_mostro(VITA_FASI[fase])
	vita = vita_max
	match fase:
		1:
			_cambia("ingresso")
			Suoni.suona("ruggito", -4.0, 0.7)
			Effetti.scuoti(0.6)
		2: _inizia_fase2()
		3: _inizia_fase3()
	_posa()


func _area(misura: Vector2, cerchio: bool, parte: String) -> Area2D:
	var a := Parte.new()
	a.boss = self
	a.parte = parte
	var f := CollisionShape2D.new()
	if cerchio:
		var c := CircleShape2D.new()
		c.radius = misura.x * 0.5
		f.shape = c
	else:
		var r := RectangleShape2D.new()
		r.size = misura
		f.shape = r
	a.add_child(f)
	add_child(a)
	return a


func _cambia(s: String) -> void:
	stato = s
	_t = 0.0


func suolo(x: float) -> float:
	return livello.quota(x)


func cristallo_globale() -> Vector2:
	return _cristallo.global_position


## Vero quando un cristallo può ingannarla.
func in_ascolto() -> bool:
	return stato == "ascolto" and not _diffidente


## Fase 2, a metà energia: ascolta meno e balza due volte di fila.
func furiosa() -> bool:
	return fase == 2 and vita * 2 <= vita_max


func blocca_udito() -> float:
	return BLOCCA_UDITO_FURIA if furiosa() else BLOCCA_UDITO


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_t += delta
	_orologio += delta
	queue_redraw()
	if _vinto:
		_volo_finale()
		_posa()
		return
	_attesa -= delta
	match fase:
		1: _fase1(delta)
		2: _fase2(delta)
		3: _fase3(delta)
	_posa()
	_parti()
	if _contatto:
		for b in _urto.get_overlapping_bodies():
			if b.is_in_group("giocatrice") and not b.raccolta and Sagoma.tocca(self, b):
				b.ferisci(20.0, global_position + Vector2(0, -40))
	if stato == "sfinito" and _t > 0.6:
		var n := _nives
		if n.raccolta and absf(n.velocita_rotola) > 8.0 * U and absf(n.global_position.x - global_position.x) < 1.9 * U \
				and n.global_position.y > global_position.y - 3.0 * U:
			_finale()


# --- Posa e parti colpibili --------------------------------------------------------

## Sceglie il disegno secondo lo stato. `fermo` blocca un fotogramma preciso.
func _posa() -> void:
	var nome := "f1_annusa"
	var fermo := -1
	match stato:
		"ingresso", "sotto":
			nome = "f1_cumulo"
			fermo = int(_orologio * 9.0) % 4
		"affiora", "artigli_avviso":
			nome = "f1_cumulo"
			fermo = 4 + int(_t * 14.0) % 2
		"artigli":
			nome = "f1_emerge"
			fermo = 0
		"emerge": nome = "f1_emerge"
		"annusa", "zolle": nome = "f1_annusa"
		"scava", "scava2": nome = "f1_scava"
		"arrampica":
			nome = "f2_parete"
			fermo = 0
		"ascolto": nome = "f2_parete"
		"balzo":
			nome = "f2_balzo"
			fermo = clampi(int(_t / _durata * 6.0), 0, 5)
		"colpo":
			nome = "f2_colpo"
			fermo = (0 if fmod(_t, 0.3) < 0.15 else 1) if _t < COLPO - 0.07 else (2 if _t < COLPO else 3)
		"balzo2_avviso":
			nome = "f2_colpo"
			fermo = 0 if fmod(_t, 0.2) < 0.1 else 5
		"dopo_colpo":
			nome = "f2_colpo"
			fermo = 4 if _t < 0.3 else 5
		"confusa":
			nome = "f2_confusa"
			fermo = int(_t * 7.0) % 5
		"attesa3":
			nome = "f3_carica"
			fermo = 0
		"rincorsa":
			nome = "f3_carica"
			fermo = 5 if fmod(_t, 0.22) < 0.11 else 0
		"carica": nome = "f3_carica"
		"stordita":
			nome = "f3_schianto"
			fermo = [0, 1, 2][clampi(int(_t * 8.0), 0, 2)] if _t < 0.5 else 3 + int(_t * 5.0) % 2
		"abbagliata":
			# si copre il muso, ma la stella accesa le sfugge fra le zampe
			nome = "f3_abbagliata"
			fermo = [0, 1, 4, 5, 4, 1][int(_t * 5.0) % 6]
		"sfinito":
			nome = "f3_abbagliata"
			fermo = 2 + int(_t * 4.0) % 2
		"volo_finale":
			nome = "f3_schianto"
			fermo = 2
		"finita":
			nome = "f3_sconfitta"
	if _sprite.animation != nome:
		_sprite.play(nome)
	if fermo >= 0:
		_sprite.pause()
		_sprite.frame = fermo
	elif not _sprite.is_playing() and _sprite.sprite_frames.get_animation_loop(nome):
		_sprite.play(nome)
	_sprite.flip_h = _dir > 0.0
	_sprite.position = Vector2(0, -float(Grafica.manifesto()[nome]["frame_h"]) * 0.5 + 3.0)
	if stato in ["rincorsa", "affiora"]:
		_sprite.position.x = randf_range(-1.5, 1.5)


func _parti() -> void:
	var lista: Array = Grafica.manifesto()[_sprite.animation].get("stella", [])
	var s = lista[_sprite.frame] if _sprite.frame < lista.size() else null
	if s != null:
		var meta := Vector2(-s[0] if _dir > 0.0 else s[0], float(s[1]) + 3.0)
		_cristallo.position = _cristallo.position.lerp(meta, 0.5) if _cristallo.position != Vector2.ZERO else meta
	# sotto terra non c'è niente da colpire, tranne il cumulo (con mine e colpi a terra)
	var sotto := stato in ["ingresso", "sotto", "affiora", "artigli_avviso", "artigli"]
	_cristallo.collision_layer = 0 if sotto else 4
	_corpo.collision_layer = 0 if sotto else 4
	_cristallo.attivo = not sotto
	_corpo.attivo = not sotto
	_corpo.position = Vector2(-_dir * 26.0, -46.0)
	if stato in ["arrampica", "ascolto"]:
		_corpo.position = Vector2(-_dir * 22.0, -76.0)
	# al buio la stella si vede sempre: è lì che si guarda per capire dove sta
	_cristallo.set_meta("raggio", 105.0 if cristallo_aperto else 80.0)
	_cristallo.set_meta("intensita", 1.0)


func _guarda(x: float) -> void:
	if absf(x - global_position.x) > 4.0:
		_dir = signf(x - global_position.x)


func _guarda_nives() -> void:
	_guarda(_nives.global_position.x)


func _avviso_una_volta(chiave: String, testo: String, durata := 2.5) -> void:
	if _spiegato.has(chiave):
		return
	_spiegato[chiave] = true
	livello.hud.avviso(testo, durata)


func _dentro(x: float, margine := MEZZA) -> float:
	return clampf(x, x_sinistra + margine, x_destra - margine)


func _nuovo_segno(tipo: String, x: float, preavviso: float, largo := false) -> Node2D:
	_togli_segno()
	_segno = Gipeto.Segno.new()
	_segno.tipo = tipo
	_segno.preavviso = preavviso
	_segno.largo = largo
	_segno.add_to_group("luce")
	_segno.set_meta("raggio", 80.0)
	_segno.set_meta("intensita", 0.8)
	livello.add_child(_segno)
	_segno.global_position = Vector2(x, suolo(x))
	return _segno


func _togli_segno() -> void:
	if is_instance_valid(_segno):
		_segno.queue_free()
	_segno = null


## Colpo ravvicinato di zampe e artigli: a sfera Nives è immune, come per ogni contatto.
func _colpisci_vicino(raggio: float, alto: float, danno: float) -> void:
	var n := _nives
	if not n.raccolta and absf(n.global_position.x - global_position.x) < raggio and n.global_position.y > suolo(0) - alto:
		n.ferisci(danno, global_position)


# --- Fase 1: sotto il pavimento ------------------------------------------------------

func _fase1(delta: float) -> void:
	position.y = suolo(position.x)
	match stato:
		"ingresso":
			position.x += sin(_t * 5.0) * 0.8
			if _t > 1.6:
				_nuova_mossa1()
		"sotto":
			var meta := _nives.global_position.x
			if _corrente == "zolle":
				# lontano da Nives, vicino a una parete
				meta = x_destra - 4.5 * U if _nives.global_position.x < (x_sinistra + x_destra) * 0.5 else x_sinistra + 4.5 * U
			meta = _dentro(meta, 2.0 * U)
			position.x = move_toward(position.x, meta, (11.0 if _corrente == "zolle" else 8.5) * U * delta)
			if fmod(_t, 0.4) < delta:
				Suoni.suona("scava", -12.0)
				Effetti.polvere(livello, global_position)
			if (absf(position.x - meta) < 0.4 * U and _t > 1.1) or _t > 3.2:
				if _corrente == "artigli":
					_fatti = 0
					_cambia("artigli_avviso")
					_nuovo_segno("lama", position.x, 0.6)
				else:
					_affiora()
		"artigli_avviso":
			if _t > 0.6:
				_cambia("artigli")
				_fatti += 1
				_scoppia(0.8)
				Grafica.effetto(livello, "artigliata", global_position + Vector2(0, -44), false)
				_colpisci_vicino(1.4 * U, 2.6 * U, 16.0)
				_togli_segno()
		"artigli":
			if _t > 0.35:
				if _fatti >= 3:
					_affiora()
				else:
					# la prossima artigliata un passo più in là, verso Nives
					var x := _dentro(move_toward(position.x, _nives.global_position.x, 4.5 * U), 2.0 * U)
					position.x = x
					_cambia("artigli_avviso")
					_nuovo_segno("lama", x, 0.6)
		"affiora":
			if _t > PREAVVISO_EMERGE:
				_emerge()
				_colpisci_vicino(2.0 * U, 3.4 * U, 22.0)
		"emerge":
			if _t > 0.5:
				_cambia("zolle" if _corrente == "zolle" else "annusa")
				cristallo_aperto = true
				_fatti = 0
				_avviso_una_volta("annusa", "La stella è il suo orecchio: colpiscila mentre annusa!")
		"annusa":
			if _t > (3.6 if _corrente == "stanata" else 2.5):
				_scava()
		"zolle":
			_guarda_nives()
			if _fatti < 3 and _t > 0.5 + _fatti * 0.85:
				_fatti += 1
				_lancia_zolla()
			if _t > 3.1:
				_scava()
		"scava":
			if _t > 0.66:
				_nuova_mossa1()


func _nuova_mossa1() -> void:
	_corrente = MOSSE[1][_mossa % MOSSE[1].size()]
	_mossa += 1
	_cambia("sotto")
	_avviso_una_volta("cumulo", "Il cumulo ti segue: quando si ferma, spostati!")


func _affiora() -> void:
	_cambia("affiora")
	_nuovo_segno("lama", position.x, PREAVVISO_EMERGE, true)
	Suoni.suona("scava", -4.0, 0.8)


func _scoppia(scala := 1.4) -> void:
	Grafica.effetto(livello, "scoppio", global_position, true, scala)
	Effetti.scuoti(0.6)
	Suoni.suona("schianto", -4.0)


func _emerge() -> void:
	_togli_segno()
	_guarda_nives()
	_cambia("emerge")
	_cristallo.position = Vector2.ZERO
	_scoppia()


func _scava() -> void:
	cristallo_aperto = false
	_cambia("scava")
	Suoni.suona("scava", -4.0)


## Zolla lanciata in arco sul punto dove si trova Nives; un segno a terra dice dove cadrà.
func _lancia_zolla() -> void:
	var x := clampf(_nives.global_position.x, x_sinistra + 10.0, x_destra - 10.0)
	var da := global_position + Vector2(_dir * 60.0, -70.0)
	var volo := 1.05
	var p := Zolla.new()
	p.aspetto = "mortaio"
	p.gravita = 24.0 * U
	p.velocita = Vector2((x - da.x) / volo, (suolo(x) - da.y) / volo - 0.5 * p.gravita * volo)
	p.danno = 16.0
	p.durata = 3.0
	Grafica.veste(p, "zolla")
	livello.add_child(p)
	p.global_position = da
	var s := Gipeto.Segno.new()
	s.tipo = "lama"
	s.preavviso = volo
	s.fine = volo
	livello.add_child(s)
	s.global_position = Vector2(x, suolo(x))
	Grafica.effetto(livello, "artigliata", da, false, 0.8).flip_h = _dir > 0.0


## Una mina o un colpo a terra sul cumulo: la talpa salta fuori stordita, senza ferire.
func _stana() -> void:
	_corrente = "stanata"
	_emerge()
	livello.hud.avviso("Stanata!", 1.2)


# --- Fase 2: in ascolto ----------------------------------------------------------------

func _inizia_fase2() -> void:
	fase = 2
	vita_max = Partita.vita_mostro(VITA_FASI[2])
	vita = vita_max
	cristallo_aperto = false
	_mossa = 0
	_diffidente = false
	_secondo = false
	_cambia("scava2")
	livello.fai_buio(true)
	livello.mostra_guida()
	livello.hud.avviso("La sala si fa buia: la talpa ascolta", 2.5)
	Suoni.suona("ruggito", -4.0, 0.7)


func _fase2(delta: float) -> void:
	match stato:
		"scava2":
			position.y = suolo(position.x)
			_sprite.visible = _t < 0.66
			if _t > 1.3:
				_sale()
		"sale":
			# dalla sala torna alla parete con un balzo all'indietro
			if _in_arco(3.0 * U):
				_aggrappa()
		"arrampica":
			position = _da.lerp(_a, clampf(_t / _durata, 0.0, 1.0))
			if _t > _durata:
				_aggrappa()
		"ascolto":
			_ascolta(delta)
		"balzo":
			if _in_arco(1.6 * U):
				_atterra()
		"colpo":
			_colpo_a_terra()
		"dopo_colpo":
			if furiosa() and not _secondo:
				_prepara_secondo_balzo()
				return
			if _t > 0.3:
				cristallo_aperto = true
			if _t > SCOPERTA:
				_diffidente = false
				_torna_su()
		"balzo2_avviso":
			if _t > PREAVVISO_BALZO2:
				_salta_su(_a.x)
		"confusa":
			if _t > CONFUSA:
				_diffidente = true
				_torna_su()
				_avviso_una_volta("diffidente", "I cristalli tacciono: ora ascolta solo te!", 2.5)


## Avanza lungo un arco da _da ad _a; vero all'arrivo.
func _in_arco(alto: float) -> bool:
	var k := clampf(_t / _durata, 0.0, 1.0)
	position = _da.lerp(_a, k) + Vector2(0, -alto * sin(k * PI))
	return k >= 1.0


## La parete più lontana da Nives, e il punto in cui ci si aggrappa.
func _punto_parete() -> Vector2:
	var destra := _nives.global_position.x < (x_sinistra + x_destra) * 0.5
	_dir = -1.0 if destra else 1.0
	return Vector2(x_destra - PARETE if destra else x_sinistra + PARETE, suolo(0) - QUOTA_PARETE)


## Prima volta: sbuca dal pavimento accanto alla parete e si arrampica.
func _sale() -> void:
	_a = _punto_parete()
	_da = Vector2(_a.x, suolo(0) + 60.0)
	position = _da
	_durata = 0.6
	_sprite.visible = true
	_cristallo.position = Vector2.ZERO
	_cambia("arrampica")
	Grafica.effetto(livello, "scoppio", Vector2(_a.x, suolo(0)), true, 1.4)
	Suoni.suona("schianto", -6.0)


func _torna_su() -> void:
	cristallo_aperto = false
	_da = position
	_a = _punto_parete()
	_durata = 0.8
	_cambia("sale")
	Suoni.suona("balzo", -4.0, 0.7)


func _aggrappa() -> void:
	position = _a
	_cambia("ascolto")
	cristallo_aperto = true  # ascoltando apre la stella: si può colpire, ma sparare fa rumore
	_sentito = Vector2.INF
	_bersaglio = null
	_secondo = false
	_ritardo = 0.0
	_avviso_una_volta("ascolto", "Balza dove sente rumore: fai suonare un cristallo e allontanati!", 3.5)


## Il rumore di questo istante: un cristallo che suona copre tutto, poi viene Nives.
func _ascolta(delta: float) -> void:
	var n := _nives
	if _t < blocca_udito():
		_bersaglio = null
		for c in livello.cristalli:
			if c.suona > 0.0 and (_bersaglio == null or c.suona > _bersaglio.suona):
				_bersaglio = c
		if _bersaglio:
			_sentito = _bersaglio.global_position
		else:
			# le stesse regole di tutta la grotta: spari e mine si sentono, i passi no
			var rumore = Rumori.recente(global_position, 60.0 * U, 0.05)
			if rumore != null:
				_sentito = rumore
			elif n._fascio.visible:
				_sentito = n.global_position  # anche il raggio continuo della Torcia ronza
		# un'onda che torna al muso dal punto in cui ha sentito qualcosa
		_t_onda -= delta
		if _sentito != Vector2.INF:
			if not is_instance_valid(_segno):
				_nuovo_segno("lama", _sentito.x, 2.4, true)
			_segno.global_position = Vector2(_dentro(_sentito.x), suolo(0))
			if _t_onda <= 0.0 and _bersaglio == null:
				_t_onda = 0.5
				Grafica.effetto(livello, "onda_suono", _sentito + Vector2(0, -30), false, 0.6)
		return
	if _sentito == Vector2.INF:
		# silenzio: tira a indovinare, e sbaglia di qualche passo
		var lato := 1.0 if n.global_position.x < (x_sinistra + x_destra) * 0.5 else -1.0
		_sentito = Vector2(n.global_position.x + lato * 4.5 * U, suolo(0))
		_nuovo_segno("lama", _dentro(_sentito.x), 1.8, true)
		_ritardo = 0.5  # i sassi devono essere caduti quando atterra
		_avviso_una_volta("silenzio", "Non ti sente e scuote la volta: attenta ai sassi!", 2.0)
		Suoni.suona("schianto", -6.0)
		Effetti.scuoti(0.5)
		_sassi()
	if _t > blocca_udito() + 0.75 + _ritardo:
		_salta_su(_dentro(_sentito.x))


func _salta_su(x: float) -> void:
	cristallo_aperto = false
	_da = position
	_a = Vector2(x, suolo(0))
	_durata = 0.6
	_guarda(x)
	_cambia("balzo")
	Suoni.suona("balzo", -2.0, 0.7)


## A metà energia non torna subito alla parete: così da vicino sente anche i passi e balza dove si trova
## Nives adesso. Il segno non si sposta più: basta togliersi di lì.
func _prepara_secondo_balzo() -> void:
	_secondo = true
	_bersaglio = null
	_a = Vector2(_dentro(_nives.global_position.x), suolo(0))
	_guarda(_a.x)
	_cambia("balzo2_avviso")
	_nuovo_segno("lama", _a.x, PREAVVISO_BALZO2 + 0.6, true)
	Suoni.suona("carica", -5.0)
	_avviso_una_volta("secondo", "Da vicino sente i passi: balza di nuovo!", 2.0)


func _atterra() -> void:
	_togli_segno()
	Effetti.scuoti(0.9)
	Effetti.polvere(livello, global_position)
	_colpisci_vicino(2.0 * U, 3.0 * U, 20.0)
	if _bersaglio and _bersaglio.intero():
		_bersaglio.spezza()
		ingannata += 1
		cristallo_aperto = true
		_cambia("confusa")
		Suoni.suona("stridio", -4.0, 0.6)
		_avviso_una_volta("ingannata", "Il cristallo l'ha ingannata: colpisci la stella!", 2.0)
		return
	Suoni.suona("schianto", -2.0)
	_guarda_nives()
	_inizia_colpo()


func _inizia_colpo() -> void:
	_cambia("colpo")
	_fatti = 0
	_nuovo_segno("onde", global_position.x + _dir * 50.0, COLPO)


## Si alza sulle zampe di dietro e batte a terra: due onde corrono sul pavimento, si saltano.
func _colpo_a_terra() -> void:
	if _t > COLPO and _fatti == 0:
		_fatti = 1
		_togli_segno()
		Effetti.scuoti(0.9)
		Suoni.suona("schianto")
		var punto := Vector2(global_position.x + _dir * 50.0, suolo(0))
		Grafica.effetto(livello, "scoppio", punto, true, 0.9)
		_colpisci_vicino(2.2 * U, 2.0 * U, 18.0)
		for verso in [-1.0, 1.0]:
			var p := ProiettileNemico.new()
			p.aspetto = "onda"
			p.raso_terra = true
			p.velocita = Vector2(verso * 8.5 * U, 0)
			p.danno = 16.0
			p.durata = 2.0
			Grafica.veste(p, "onda_terra")
			livello.add_child(p)
			p.global_position = punto + Vector2(verso * 12.0, -2)
	if _t > COLPO + 0.3:
		_cambia("dopo_colpo")


# --- Fase 3: il muro ---------------------------------------------------------------------

func _inizia_fase3() -> void:
	fase = 3
	vita_max = Partita.vita_mostro(VITA_FASI[3])
	vita = vita_max
	cristallo_aperto = false
	_sprite.visible = true
	_mossa = 0
	_velocita = 0.0
	livello.fai_buio(false)
	_da = position
	_a = Vector2(_dentro(position.x, MEZZA + 10.0), suolo(0))
	_durata = 0.5 if absf(position.y - suolo(0)) > 4.0 else 0.05
	_cambia("cade")
	livello.hud.avviso("Ferita, carica alla cieca: attirala nelle lame di luce!", 3.5)
	Suoni.suona("ruggito", -2.0, 0.8)


func _fase3(delta: float) -> void:
	match stato:
		"cade":
			if _in_arco(0.5 * U):
				Effetti.scuoti(0.8)
				Suoni.suona("schianto", -3.0)
				_cambia("attesa3")
				_attesa = 1.0
		"attesa3":
			position.y = suolo(0)
			_guarda_nives()
			if _attesa <= 0.0:
				_corrente = MOSSE[3][_mossa % MOSSE[3].size()]
				_mossa += 1
				if _corrente == "colpo":
					_inizia_colpo()
				else:
					_cambia("rincorsa")
					Suoni.suona("carica", -3.0)
					_avviso_una_volta("carica", "Saltala o attraversala a sfera!", 2.0)
		"rincorsa":
			# raspa il pavimento; le frecce a terra (vedi _draw) dicono da che parte va
			if fmod(_t, 0.25) < delta:
				Effetti.polvere(livello, global_position - Vector2(_dir * 70.0, 0))
			if _t > 0.95:
				_cambia("carica")
				_contatto = true
				_velocita = 5.0 * U
		"carica":
			_velocita = move_toward(_velocita, 16.0 * U, 26.0 * U * delta)
			var prima := position.x
			position.x += _dir * _velocita * delta
			for l in livello.lame:
				var xl: float = l.global_position.x
				if l.accesa and (prima - xl) * (position.x - xl) <= 0.0:
					_contatto = false
					_doppia = false
					l.accesa = false
					position.x = xl
					cristallo_aperto = true
					_cambia("abbagliata")
					Suoni.suona("stridio", -3.0, 0.6)
					Effetti.polvere(livello, global_position)
					_avviso_una_volta("abbagliata", "La luce l'acceca: colpisci la stella!", 2.0)
					return
			var muro := x_destra - MEZZA if _dir > 0.0 else x_sinistra + MEZZA
			if (position.x - muro) * _dir >= 0.0:
				position.x = muro
				_contatto = false
				Effetti.scuoti(1.0)
				Suoni.suona("schianto")
				livello.incrina()
				if vita * 2 <= vita_max and not _doppia:
					# a metà energia rimbalza sulla parete e riparte subito dall'altra parte
					_doppia = true
					_dir = -_dir
					_cambia("rincorsa")
					Suoni.suona("carica", -3.0)
					return
				_doppia = false
				_cambia("stordita")
				_sassi()
		"stordita":
			if _t > 0.5:
				cristallo_aperto = true
			if _t > 2.8:
				_riprende(0.7)
		"abbagliata":
			if _t > 3.4:
				_riprende(0.7)
		"colpo":
			_colpo_a_terra()
		"dopo_colpo":
			if _t > 0.3:
				cristallo_aperto = true
			if _t > 1.6:
				_riprende(0.6)


func _riprende(attesa: float) -> void:
	cristallo_aperto = false
	_cambia("attesa3")
	_attesa = attesa


## La testata fa cadere tre sassi dalla volta: uno su Nives, gli altri lontani fra loro.
func _sassi() -> void:
	var xs := [_nives.global_position.x]
	for tentativo in 60:
		if xs.size() >= 3:
			break
		var x := randf_range(x_sinistra + 1.5 * U, x_destra - 1.5 * U)
		if xs.all(func(y): return absf(x - y) > 4.0 * U):
			xs.append(x)
	for i in xs.size():
		var s := Sasso.new()
		s.preavviso = 1.2 + i * 0.15
		livello.add_child(s)
		s.global_position = Vector2(xs[i], suolo(0))


# --- Danni -------------------------------------------------------------------------------

func ferisci(danno: int, parte: String) -> void:
	if _vinto or stato in ["ingresso", "sotto", "affiora", "scava2", "arrampica", "cade"]:
		return
	if _orologio - float(_ultimo_colpo.get(parte, -1.0)) < 0.05:
		return
	_ultimo_colpo[parte] = _orologio
	if stato == "sfinito" or not (parte == "cristallo" and cristallo_aperto):
		Suoni.suona("parata", -6.0)
		_segnale.parata(_cristallo.global_position if parte == "cristallo" else _corpo.global_position)
		return
	vita -= danno
	_sprite.modulate = Color(2.0, 1.8, 2.2)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)
	Suoni.suona("colpo_boss", -3.0)
	Partita.punti(10 * danno)
	if vita <= 0:
		vita = 0
		_fine_fase()


## Mine e colpi a terra: sul cumulo la stanano, sulla stella scoperta feriscono.
func urto(danno: int, parte: String) -> void:
	if fase == 1 and stato == "sotto":
		if parte == "corpo":
			_stana()
		return
	ferisci(danno, parte)


func _fine_fase() -> void:
	Partita.punti(Partita.vale(5000))
	cristallo_aperto = false
	_contatto = false
	_togli_segno()
	for n in get_tree().get_nodes_in_group("proiettile_nemico"):
		n.queue_free()
	if fase == 1:
		livello.fase_boss = 2
		_inizia_fase2()
	elif fase == 2:
		livello.fase_boss = 3
		_inizia_fase3()
	else:
		_cambia("sfinito")
		vita = 1
		livello.hud.avviso("Prendi la rincorsa e travolgila a sfera!", 3.0)
		Suoni.suona("stridio", -4.0, 0.6)


## Travolta a sfera vola all'indietro contro il muro di fondo, che cede: entra il deserto.
func _finale() -> void:
	_vinto = true
	vita = 0
	_da = position
	_a = livello.u(livello.CENTRO, livello.PAVIMENTO + 1.6)
	_durata = 0.75
	_cambia("volo_finale")
	for a in [_cristallo, _corpo]:
		a.collision_layer = 0
	livello.hud.avviso("", 0.0)
	Suoni.musica("")
	Suoni.suona("colpo_boss")
	Effetti.scuoti(0.8)
	Partita.punti(Partita.vale(20000))


func _volo_finale() -> void:
	if stato == "volo_finale":
		var k := clampf(_t / _durata, 0.0, 1.0)
		_sprite.rotation = -_dir * k * 0.5
		scale = Vector2.ONE * lerpf(1.0, 0.85, k)  # si allontana verso il fondo della sala
		if _in_arco(2.2 * U):
			_sprite.rotation = 0.0
			livello.apri_muro()
			Suoni.suona("vittoria")
			_da = position
			_a = livello.u(livello.CENTRO + 3.2, livello.PAVIMENTO)
			_durata = 0.5
			_cambia("finita")
	elif stato == "finita":
		if _t <= _durata:
			_in_arco(0.0)
		if _t > 1.6 and _attesa < 900.0:
			_attesa = 999.0
			Suoni.suona("sgretola")
			sconfitto.emit()


func _draw() -> void:
	# ombra a terra quando è in aria
	var dy := suolo(global_position.x) - global_position.y
	if stato in ["balzo", "sale", "cade"] and dy > 4.0:
		draw_set_transform(Vector2(0, dy - 2), 0.0, Vector2(1.0, 0.2))
		draw_circle(Vector2.ZERO, 70.0 * (1.0 - clampf(dy / (12.0 * U), 0.0, 0.6)), Color(0.05, 0.02, 0.08, 0.4))
		draw_set_transform(Vector2.ZERO)
	# rincorsa: frecce lungo il pavimento fino alla parete
	if stato == "rincorsa":
		var k := clampf(_t / 0.95, 0.0, 1.0)
		var lampo := 0.5 + 0.5 * sin(_t * 22.0)
		var lungo := (x_destra - global_position.x) if _dir > 0.0 else (global_position.x - x_sinistra)
		var i := 0
		var x := 100.0
		while x < lungo:
			var a := clampf(k * 9.0 - i * 0.6, 0.0, 1.0) * (0.45 + 0.45 * lampo)
			draw_colored_polygon(PackedVector2Array([Vector2(_dir * (x - 9), -22), Vector2(_dir * (x + 9), -12), Vector2(_dir * (x - 9), -2)]), Color(1.0, 0.68, 0.34, a))
			x += 34.0
			i += 1


# --- Parti e proiettili ------------------------------------------------------------------

## Parte colpibile (stella, corpo): gira i colpi alla talpa.
class Parte extends Area2D:
	var boss: Node
	var parte := "corpo"
	var attivo := true  # sotto terra le mine non esplodono al suo passaggio, ma la stanano se scoppiano

	func _ready() -> void:
		add_to_group("bersaglio")
		collision_layer = 4
		collision_mask = 0

	func colpisci(danno: int) -> void:
		boss.ferisci(danno, parte)

	func urto(danno: int) -> void:
		boss.urto(danno, parte)


## Zolla di terra lanciata in arco.
class Zolla extends "res://scripts/proiettile_nemico.gd":
	func _fine() -> void:
		if is_queued_for_deletion():
			return
		Effetti.polvere(get_parent(), global_position)
		Grafica.effetto(get_parent(), "zolla_rotta", global_position, false)
		Suoni.suona("sgretola", -8.0)
		queue_free()


## Sasso che si stacca dalla volta: prima cola la polvere e si accende il segno, poi cade.
class Sasso extends "res://scripts/gipeto.gd".Segno:
	func _ready() -> void:
		super._ready()
		tipo = "sasso"

	func _physics_process(delta: float) -> void:
		if _t + Partita.passo(delta) > preavviso and not _fatto:
			_fatto = true
			var p := Zolla.new()
			p.aspetto = "mortaio"
			p.velocita = Vector2(0, 17.0 * U)
			p.danno = 15.0
			p.durata = 2.0
			Grafica.veste(p, "sasso")
			get_parent().add_child(p)
			p.global_position = global_position + Vector2(0, -11.0 * U)
		super._physics_process(delta)
