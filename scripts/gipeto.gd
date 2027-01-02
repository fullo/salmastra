extends Node2D
## Il Gipeto delle Frane, mega boss del bioma B (la montagna), in tre fasi.
## Un avvoltoio colossale con le penne di ardesia e un cristallo viola nel petto: il punto debole.
## Il cristallo si colpisce solo quando è scoperto (anello che pulsa); gli altri colpi sono parati
## (scintilla grigia). Grafica provvisoria disegnata dal codice, a pezzi (corpo, testa, ali, zampe):
## le tavole di Francesco prenderanno il posto dei pezzi.
##   Fase 1, il nido: grida (cristallo scoperto) e lascia cadere massi su un ripiano, che rotolano
##     giù dal pendio e attraversano l'arena (si saltano o si passano a sfera); picchiata col becco
##     sul punto segnato a terra, poi resta piantato e stordito (cristallo scoperto, niente contatto).
##   Fase 2, il vento: il nido crolla e il gipeto vola. Ventaglio di penne di pietra lungo linee
##     segnate, raffica che spinge Nives con penne all'altezza della testa (a sfera si resiste e
##     ci si passa sotto), masso preso e lasciato cadere sull'ombra.
##   Fase 3, la frana: con l'ala rotta resta a terra. Balzi sull'ombra, martellata col becco che
##     manda due onde lungo il pavimento (poi resta piantato), grido che fa cadere sassi dal
##     soffitto della grotta e un masso dal ripiano. Sfinito, si abbatte travolgendolo a sfera.

signal sconfitto

const U := 29.0
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
const SCALA := 0.85  # le tavole sono ritagliate a metà; in gioco il gipeto è alto circa 105 px
const Grafica := preload("res://scripts/gipeto_grafica.gd")
const VITA_FASI := {1: 90, 2: 80, 3: 50}

var nome_boss := "Il Gipeto delle Frane"
var livello: Node  # StageBossB
var x_sinistra := 0.0  # pareti dell'arena (pixel)
var x_destra := 0.0
var nido := Vector2.ZERO  # dove poggiano i piedi sul nido (pixel)
var fase := 1
var vita := 90
var vita_max := 90

var stato := ""
var cristallo_aperto := false
var _t := 0.0
var _attesa := 0.0
var _mossa := 0
var _dir := -1.0  # verso cui guarda (disegnato verso sinistra)
var _contatto := false
var _nives: Node2D
var _da := Vector2.ZERO  # spostamenti in volo: da, a, durata
var _a := Vector2.ZERO
var _durata := 1.0
var _bersaglio := Vector2.ZERO
var _segno: Node2D
var _sparati := 0
var _ripeti := 0
var _vinto := false
var _orologio := 0.0
var _ultimo_colpo := {}
var _spiegato := {}
var _lampo := 0.0
# posa per il disegno a pezzi
var _ali := 0.0  # -1 abbassate, 0 chiuse, 1 alzate
var _ali_aperte := 0.0  # 0 chiuse sul corpo, 1 spalancate
var _becco := 0.0
var _collo := 0.0  # rotazione della testa: negativa alzata, positiva in giù
var _inclina := 0.0  # rotazione del corpo
var _volo := false
var _ala_rotta := false
var _sdraiato := 0.0
var _masso_in_presa := false
var _sbriciola := 0.0
var _cristallo: Area2D
var _corpo: Area2D
var _urto: Area2D
var _segnale: Segnale
var _sprite: AnimatedSprite2D  # le tavole di Francesco (assets/b_4_gipeto); senza, il disegno provvisorio
var _misure := {}
var _cristalli := {}  # animazione -> posizione del cristallo in ogni fotogramma (o null)

const CRISTALLO := Vector2(-22, -60)  # posizione nel disegno (verso sinistra, piedi in 0,0)


func _ready() -> void:
	add_to_group("boss")
	z_index = -1
	_nives = get_tree().get_first_node_in_group("giocatrice")
	_cristallo = _area(Vector2(40, 40), true, "cristallo")
	_corpo = _area(Vector2(60, 64), false, "corpo")  # la schiena: non copre il cristallo sul petto
	_urto = Area2D.new()
	_urto.collision_layer = 0
	_urto.collision_mask = 2
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(84, 96)
	f.shape = r
	f.position.y = -52
	_urto.add_child(f)
	add_child(_urto)
	vita_max = Partita.vita_mostro(VITA_FASI[fase])
	vita = vita_max
	if ResourceLoader.exists("res://assets/b_4_gipeto/gipeto.json"):
		_sprite = AnimatedSprite2D.new()
		_sprite.speed_scale = Partita.ritmo
		_sprite.sprite_frames = _fotogrammi()
		_sprite.scale = Vector2(SCALA, SCALA)
		add_child(_sprite)
		move_child(_sprite, 0)
		Sagoma.segui(_corpo, _sprite, func(): return cristallo_aperto)
	_segnale = Segnale.new()
	_segnale.boss = self
	add_child(_segnale)
	if fase == 1:
		_cambia("ingresso")
		_attesa = 1.6
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.8)
	elif fase == 2:
		_inizia_fase2()
	else:
		_inizia_fase3()


func _fotogrammi() -> SpriteFrames:
	var nomi := []
	var man := Grafica.manifesto()
	for nome in man:
		if nome.begins_with("f"):
			nomi.append(nome)
			_misure[nome] = Vector2(man[nome]["frame_w"], man[nome]["frame_h"])
			_cristalli[nome] = man[nome]["cristallo"]
	return Grafica.strisce(nomi)


## Sceglie l'animazione delle tavole secondo lo stato.
func _posa() -> void:
	var nome := "f1_attesa"
	var fermo := -1  # fotogramma fisso
	match stato:
		"ingresso", "attesa": nome = "f1_attesa"
		"grido": nome = "f1_grido"
		"decollo", "via": nome = "f1_decollo"
		"ritorno":
			nome = "f2_volo" if fase == 2 else "f1_picchiata"
			if fase == 1:
				fermo = 3 if fmod(_orologio, 0.4) < 0.2 else 0
		"mira":
			nome = "f1_grido"
			fermo = 2
		"picchiata":
			nome = "f1_picchiata"
			fermo = 2
		"piantato": nome = "f1_impatto" if _t < 0.25 else "f1_piantato"
		"decollo2", "volo", "verso_ventaglio", "verso_raffica", "presa_su", "presa_sopra", "presa_mira": nome = "f2_volo"
		"ventaglio": nome = "f2_ventaglio"
		"raffica_avviso", "raffica": nome = "f2_raffica"
		"caduta": nome = "f2_caduta"
		"attesa3": nome = "f3_cammina"
		"accovaccia":
			nome = "f3_balzo"
			fermo = 0
		"balzo": nome = "f3_balzo"
		"martello": nome = "f3_grido" if _t < 0.9 else "f3_martello"
		"piantato3", "inciampa":
			nome = "f3_sfinito"
			fermo = 0
		"frana": nome = "f3_ultimo_grido"
		"sfinito": nome = "f3_sfinito"
	if _vinto:
		nome = "f3_sconfitta"
	if _sprite.animation != nome:
		_sprite.play(nome)
	if fermo >= 0:
		_sprite.pause()
		_sprite.frame = fermo
	elif not _sprite.is_playing() and _sprite.sprite_frames.get_animation_loop(nome):
		_sprite.play(nome)
	_sprite.flip_h = _dir > 0.0
	var m: Vector2 = _misure.get(nome, Vector2(150, 140))
	_sprite.position = Vector2(0, (-m.y * 0.5 + 2.0) * SCALA)
	_sprite.rotation = 0.0


## Il cristallo nel fotogramma attuale (coordinate locali), se la tavola lo mostra.
func _cristallo_sprite() -> Variant:
	var lista: Array = _cristalli.get(_sprite.animation, [])
	if _sprite.frame < lista.size() and lista[_sprite.frame] != null:
		var c: Array = lista[_sprite.frame]
		return Vector2(-c[0] if _dir > 0.0 else c[0], c[1] + 2.0) * SCALA
	return null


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


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_t += delta
	_orologio += delta
	_lampo = maxf(_lampo - delta * 6.0, 0.0)
	queue_redraw()
	if _vinto:
		_sbriciola = minf(_sbriciola + delta * 0.6, 1.0)
		if _sprite:
			_posa()
		return
	_attesa -= delta
	match fase:
		1: _fase1(delta)
		2: _fase2(delta)
		3: _fase3(delta)
	# le parti colpibili seguono la posa (con le tavole, il cristallo che si vede nel fotogramma)
	var c := _punto(CRISTALLO)
	if _sprite:
		_posa()
		var cs = _cristallo_sprite()
		if cs != null:
			c = _cristallo.position.lerp(cs, 0.5) if _cristallo.position != Vector2.ZERO else cs
	_cristallo.position = c
	# la schiena: dietro il petto a terra, sopra il petto in volo (i colpi da sotto trovano il cristallo)
	_corpo.position = _punto(Vector2(30, -66)) if not _volo else _punto(Vector2(40, -118))
	_urto.position = Vector2(0, 0) if not _volo else Vector2(0, -10)
	# contatto: in piedi fa male, in forma raccolta Nives è immune; da piantato o sfinito non fa male
	if _contatto and not (stato in ["piantato", "piantato3", "sfinito", "inciampa"]):
		for b in _urto.get_overlapping_bodies():
			if b.is_in_group("giocatrice") and not b.raccolta and Sagoma.tocca(self, b):
				b.ferisci(20.0, global_position + Vector2(0, -40))
	# sfinito: solo travolgerlo a sfera, di slancio, lo abbatte
	if stato == "sfinito" and _t > 0.6:
		var n: CharacterBody2D = _nives
		if n.raccolta and absf(n.velocita_rotola) > 8.0 * U and n.global_position.distance_to(_cristallo.global_position) < 1.7 * U:
			_finale()


## Un punto del disegno (verso sinistra) nella posa attuale, in coordinate locali.
func _punto(p: Vector2) -> Vector2:
	var q := p
	if _sdraiato > 0.0:
		q = q.lerp(Vector2(q.x * 1.1, q.y * 0.45), _sdraiato)
	q = q.rotated(_inclina)
	if _dir > 0.0:
		q.x = -q.x
	return q


func _guarda_nives() -> void:
	_dir = -1.0 if _nives.global_position.x < global_position.x else 1.0


func _avviso_una_volta(chiave: String, testo: String, durata := 2.5) -> void:
	if _spiegato.has(chiave):
		return
	_spiegato[chiave] = true
	livello.hud.avviso(testo, durata)


func _vola_verso(a: Vector2, durata: float) -> void:
	_da = position
	_a = a
	_durata = maxf(durata, 0.05)


## Avanza lungo lo spostamento in corso (morbido); vero a destinazione.
func _avanza() -> bool:
	var k := clampf(_t / _durata, 0.0, 1.0)
	position = _da.lerp(_a, k * k * (3.0 - 2.0 * k))
	return k >= 1.0


func _battito(velocita := 7.0) -> void:
	_ali = sin(_orologio * velocita)
	_ali_aperte = 1.0


# --- Fase 1: il nido -------------------------------------------------------------

func _fase1(delta: float) -> void:
	match stato:
		"ingresso":
			_ali_aperte = move_toward(_ali_aperte, 0.0, delta * 2.0)
			if _attesa <= 0.0:
				_cambia("attesa")
				_attesa = 0.6
				Suoni.suona("stridio")
		"attesa":
			_guarda_nives()
			_contatto = true
			_ali_aperte = move_toward(_ali_aperte, 0.0, delta * 3.0)
			_becco = move_toward(_becco, 0.0, delta * 4.0)
			_collo = sin(_orologio * 1.3) * 0.12
			if _attesa <= 0.0:
				var mosse := ["massi", "picchiata", "massi", "picchiata", "picchiata"]
				var m: String = mosse[_mossa % mosse.size()]
				_mossa += 1
				if m == "massi":
					_cambia("grido")
					_ripeti = 1 if _mossa <= 1 else 2
					cristallo_aperto = true
					Suoni.suona("stridio")
				else:
					_cambia("mira")
					cristallo_aperto = true
					_segno = Segno.new()
					_segno.tipo = "lama"
					_segno.preavviso = 1.1
					livello.add_child(_segno)
					_segno.global_position = Vector2(_x_pavimento(_nives.global_position.x), suolo(_nives.global_position.x))
		"grido":
			# grido d'avviso: ali spalancate, cristallo acceso; poi prende un masso e vola via
			_ali_aperte = 1.0
			_ali = 0.6 + 0.2 * sin(_t * 20.0)
			_becco = 1.0
			_collo = -0.4
			if _t > 1.2:
				cristallo_aperto = false
				_becco = 0.0
				_collo = 0.0
				_cambia("decollo")
				_volo = true
				_masso_in_presa = true
				_vola_verso(nido + Vector2(0, -7.0 * U), 0.6)
				Suoni.suona("raffica", -6.0)
		"decollo":
			_battito(10.0)
			if _avanza():
				_cambia("via")
				_sparati = 0
				# i massi arrivano sul ripiano lontano da Nives e rotolano verso di lei
				_bersaglio.x = -1.0 if _nives.global_position.x > (x_sinistra + x_destra) * 0.5 else 1.0
				_avviso_una_volta("massi", "Massi dal pendio: saltali o passagli attraverso a sfera!")
		"via":
			# fuori dallo schermo: i massi cadono sul ripiano dopo il preavviso
			var lato: float = _bersaglio.x
			var x := (x_sinistra + 1.8 * U) if lato < 0.0 else (x_destra - 1.8 * U)
			if _sparati < _ripeti and _t > 0.2 + _sparati * 1.4:
				_sparati += 1
				var m := Masso.new()
				m.livello = livello
				m.preavviso = 1.2
				m.spinta = -lato * 4.0 * U
				livello.add_child(m)
				m.global_position = Vector2(x, suolo(x))
			if _t > 0.2 + _ripeti * 1.4 + 0.6:
				_masso_in_presa = false
				_cambia("ritorno")
				_vola_verso(nido, 1.0)
		"ritorno":
			_battito(8.0)
			_contatto = false
			if _avanza():
				_volo = false
				_cambia("attesa")
				_attesa = 1.2
		"mira":
			# il segno a terra segue Nives per un po', poi si ferma: lì arriverà il becco
			_guarda_nives()
			_becco = 0.6
			_collo = 0.3
			_ali_aperte = 0.5
			if _t < 0.65 and is_instance_valid(_segno):
				_segno.global_position = Vector2(_x_pavimento(_nives.global_position.x), suolo(_nives.global_position.x))
			if _t > 1.1:
				cristallo_aperto = false
				_bersaglio = _segno.global_position if is_instance_valid(_segno) else Vector2(_nives.global_position.x, suolo(_nives.global_position.x))
				_dir = signf(_bersaglio.x - position.x) if absf(_bersaglio.x - position.x) > 4.0 else _dir
				_cambia("picchiata")
				_volo = true
				_contatto = false  # in picchiata fa male solo dove atterra (il segno a terra)
				_vola_verso(_bersaglio, 0.42)
				Suoni.suona("raffica", -4.0)
		"picchiata":
			_ali_aperte = 0.1
			_inclina = 0.6 * _dir
			_collo = 0.5
			var k := clampf(_t / _durata, 0.0, 1.0)
			position = _da.lerp(_a, k * k)  # accelera verso terra
			if k >= 1.0:
				_inclina = 0.5 * (-_dir)
				_volo = false
				Effetti.scuoti(0.9)
				Suoni.suona("schianto")
				Effetti.polvere(livello, global_position)
				var n: CharacterBody2D = _nives
				if not n.raccolta and absf(n.global_position.x - global_position.x) < 1.3 * U and n.global_position.y > global_position.y - 2.5 * U:
					n.ferisci(25.0, global_position)
				if is_instance_valid(_segno):
					_segno.queue_free()
				_cambia("piantato")
				cristallo_aperto = true
				_avviso_una_volta("piantato", "Il becco è piantato nella roccia: colpisci il cristallo!", 2.0)
		"piantato":
			# piegato in avanti col becco nella roccia: il petto scende all'altezza degli spari
			_inclina = (0.35 + 0.05 * sin(_t * 18.0)) * (-_dir)
			_sdraiato = move_toward(_sdraiato, 0.7, delta * 4.0)
			_collo = 0.9
			if _t > 2.6:
				cristallo_aperto = false
				_sdraiato = 0.0
				_inclina = 0.0
				_collo = 0.0
				_cambia("ritorno")
				_volo = true
				_vola_verso(nido, 0.9)


func _x_pavimento(x: float) -> float:
	return clampf(x, (livello.PENDIO_SX.y + 0.5) * U, (livello.PENDIO_DX.x - 0.5) * U)


# --- Fase 2: il vento --------------------------------------------------------------

func _inizia_fase2() -> void:
	fase = 2
	vita_max = Partita.vita_mostro(VITA_FASI[2])
	vita = vita_max
	cristallo_aperto = false
	_inclina = 0.0
	_sdraiato = 0.0
	_collo = 0.0
	_volo = true
	_mossa = 0
	_contatto = true
	_cambia("decollo2")
	_vola_verso(Vector2((x_sinistra + x_destra) * 0.5, suolo(position.x) - 7.0 * U), 1.0)
	if position.y > nido.y + 10.0:
		_da = position
	livello.crolla_nido()
	livello.hud.avviso("Il gipeto prende il volo: il nido crolla", 2.5)
	Suoni.suona("stridio")


func _quota_volo() -> float:
	return -(livello.PAVIMENTO + 6.3) * U


func _fase2(delta: float) -> void:
	_battito(6.0 if stato != "raffica" else 14.0)
	if stato not in ["raffica", "ventaglio"]:
		_guarda_nives()
	match stato:
		"decollo2":
			if _avanza():
				_cambia("volo")
				_attesa = 0.8
		"volo":
			# ondeggia piano sopra l'arena, poi sceglie la mossa
			position.y = lerpf(position.y, _quota_volo() + sin(_orologio * 1.7) * 10.0, delta * 2.0)
			if _attesa <= 0.0:
				var mosse := ["ventaglio", "raffica", "presa", "ventaglio", "presa", "raffica"]
				var m: String = mosse[_mossa % mosse.size()]
				_mossa += 1
				_ripeti = 1 if _mossa <= 3 else 2
				_sparati = 0
				match m:
					"ventaglio":
						# si mette di lato a Nives, verso il centro dell'arena
						var lato := 1.0 if _nives.global_position.x < (x_sinistra + x_destra) * 0.5 else -1.0
						var x := clampf(_nives.global_position.x + lato * 5.0 * U, x_sinistra + 3.0 * U, x_destra - 3.0 * U)
						_cambia("verso_ventaglio")
						_vola_verso(Vector2(x, _quota_volo()), 0.7)
					"raffica":
						# dal lato opposto a Nives soffia verso di lei
						var lato := 1.0 if _nives.global_position.x < (x_sinistra + x_destra) * 0.5 else -1.0
						var x := x_destra - 3.0 * U if lato > 0.0 else x_sinistra + 3.0 * U
						_cambia("verso_raffica")
						_vola_verso(Vector2(x, suolo(x) - 4.2 * U), 0.9)
					"presa":
						_cambia("presa_su")
						_vola_verso(Vector2(position.x, _quota_volo() - 6.0 * U), 0.5)
		"verso_ventaglio":
			if _avanza():
				_cambia("ventaglio")
				cristallo_aperto = true
				_guarda_nives()
				_mira_ventaglio()
		"ventaglio":
			# linee di mira per 1 secondo (cristallo scoperto), poi cinque penne lungo le linee
			if _t > 1.0 and _sparati < _ripeti:
				_sparati += 1
				for d in _segno.direzioni:
					var p := ProiettileNemico.new()
					p.aspetto = "dardo"
					p.velocita = d * 13.0 * U
					p.danno = 14.0
					p.durata = 2.2
					Grafica.veste(p, "penna")
					livello.add_child(p)
					p.global_position = global_position + _punto(Vector2(-10, -70))
				Suoni.suona("raffica", -5.0)
				if _sparati < _ripeti:
					_t = 0.25
					_mira_ventaglio()
				else:
					_segno.queue_free()
			if _sparati >= _ripeti and _t > 1.6:
				cristallo_aperto = false
				_cambia("volo")
				_attesa = 0.9
		"verso_raffica":
			if _avanza():
				_cambia("raffica_avviso")
				_guarda_nives()
				_segno = Segno.new()
				_segno.tipo = "vento"
				_segno.verso = _dir
				_segno.preavviso = 0.9
				livello.add_child(_segno)
				_segno.global_position = Vector2((x_sinistra + x_destra) * 0.5, suolo((x_sinistra + x_destra) * 0.5))
				_avviso_una_volta("raffica", "Raffica: raccogliti a sfera e passa sotto le penne!", 2.5)
				Suoni.suona("vento", -4.0)
		"raffica_avviso":
			if _t > 0.9:
				_cambia("raffica")
				cristallo_aperto = true
				_segno.attivo = true
		"raffica":
			# spinge Nives lontano e le manda contro penne all'altezza della testa
			_nives.vento = _dir * 15.0 * U
			if _t > 0.15 + _sparati * 0.5 and _t < 2.6:
				_sparati += 1
				var p := ProiettileNemico.new()
				p.aspetto = "dardo"
				p.velocita = Vector2(_dir * 15.0 * U, 0)
				p.danno = 12.0
				p.durata = 2.0
				Grafica.veste(p, "penna")
				livello.add_child(p)
				p.global_position = Vector2(global_position.x + _dir * 40.0, -(livello.PAVIMENTO + 1.55) * U)
			if _t > 2.8:
				_nives.vento = 0.0
				cristallo_aperto = false
				if is_instance_valid(_segno):
					_segno.queue_free()
				_cambia("volo")
				_vola_verso(Vector2(position.x, _quota_volo()), 0.6)
				_attesa = 1.0
		"presa_su":
			if _avanza():
				_masso_in_presa = true
				_cambia("presa_sopra")
				var x := _x_pavimento(_nives.global_position.x)
				position.x = x - _dir * 3.0 * U
				_vola_verso(Vector2(x, _quota_volo() + 0.5 * U), 0.7)
		"presa_sopra":
			if _avanza():
				_cambia("presa_mira")
				_segno = Segno.new()
				_segno.tipo = "lama"
				_segno.preavviso = 1.25
				livello.add_child(_segno)
				_segno.global_position = Vector2(global_position.x, suolo(global_position.x))
				_avviso_una_volta("presa", "Il masso cade sull'ombra, poi rotola: spostati e saltalo!")
		"presa_mira":
			if _t > 0.8 and _masso_in_presa:
				_masso_in_presa = false
				var m := Masso.new()
				m.livello = livello
				m.preavviso = 0.0
				m.in_caduta = true
				m.spinta = (1.0 if _nives.global_position.x > global_position.x else -1.0) * 5.5 * U
				livello.add_child(m)
				m.global_position = global_position + Vector2(0, -6)
				if is_instance_valid(_segno):
					_segno.fine = 0.5
			if _t > 1.5:
				_cambia("volo")
				_attesa = 1.4


func _mira_ventaglio() -> void:
	if is_instance_valid(_segno):
		_segno.queue_free()
	_segno = Segno.new()
	_segno.tipo = "ventaglio"
	_segno.preavviso = 1.0
	var origine := global_position + _punto(Vector2(-10, -70))
	var verso := (_nives.global_position + Vector2(0, -20) - origine).normalized()
	for i in 5:
		_segno.direzioni.append(verso.rotated((i - 2) * 0.34))
	livello.add_child(_segno)
	_segno.global_position = origine


# --- Fase 3: la frana ------------------------------------------------------------

func _inizia_fase3() -> void:
	fase = 3
	vita_max = Partita.vita_mostro(VITA_FASI[3])
	vita = vita_max
	cristallo_aperto = false
	_ala_rotta = true
	_mossa = 0
	_contatto = true
	_volo = false
	_inclina = 0.0
	_sdraiato = 0.0
	if position.y < suolo(position.x) - 10.0:
		# cade dal cielo con l'ala rotta
		_cambia("caduta")
		_volo = true
		position.x = clampf(position.x, (livello.PENDIO_SX.y + 1.5) * U, (livello.PENDIO_DX.x - 1.5) * U)
		_vola_verso(Vector2(position.x, suolo(position.x)), 0.7)
		livello.hud.avviso("L'ala si spezza: il gipeto precipita!", 2.0)
	else:
		_cambia("attesa3")
		_attesa = 1.2
		position.y = suolo(position.x)
	Suoni.suona("stridio")


func _fase3(delta: float) -> void:
	_ali_aperte = move_toward(_ali_aperte, 0.4, delta * 2.0)
	_ali = 0.2 * sin(_orologio * 2.0)
	match stato:
		"caduta":
			_inclina = sin(_t * 9.0) * 0.4
			var k := clampf(_t / _durata, 0.0, 1.0)
			position = _da.lerp(_a, k * k)
			if k >= 1.0:
				_inclina = 0.0
				_volo = false
				Effetti.scuoti(1.0)
				Suoni.suona("schianto")
				Effetti.polvere(livello, global_position)
				_cambia("attesa3")
				_attesa = 1.4
		"attesa3":
			_guarda_nives()
			_becco = move_toward(_becco, 0.0, delta * 4.0)
			_collo = move_toward(_collo, 0.0, delta * 3.0)
			# zoppica piano verso Nives, senza salire sui pendii
			var meta := _x_pavimento(_nives.global_position.x)
			if absf(meta - position.x) > 2.5 * U:
				position.x = move_toward(position.x, meta, 2.2 * U * delta)
			_inclina = sin(_orologio * 6.0) * 0.06
			position.y = suolo(position.x)
			# un colpo della Valanga che rotola fra le zampe lo fa inciampare: il cristallo scende a terra
			for v in get_tree().get_nodes_in_group("colpo_valanga"):
				if v.global_position.distance_to(global_position + Vector2(0, -12)) < 1.3 * U:
					_cambia("inciampa")
					cristallo_aperto = true
					Suoni.suona("stridio", -6.0)
					Effetti.polvere(livello, global_position)
					_avviso_una_volta("inciampa", "La Valanga lo fa inciampare: colpisci il cristallo!", 2.0)
					return
			if _attesa <= 0.0:
				var mosse := ["balzo", "martello", "balzo", "frana", "martello", "balzo", "frana"]
				var m: String = mosse[_mossa % mosse.size()]
				_mossa += 1
				_inclina = 0.0
				match m:
					"balzo":
						_cambia("accovaccia")
						var x := _x_pavimento(_nives.global_position.x)
						_bersaglio = Vector2(x, suolo(x))
						_segno = Segno.new()
						_segno.tipo = "lama"
						_segno.largo = true
						_segno.preavviso = 1.2
						livello.add_child(_segno)
						_segno.global_position = _bersaglio
					"martello":
						_cambia("martello")
						_segno = Segno.new()
						_segno.tipo = "onde"
						_segno.preavviso = 0.9
						livello.add_child(_segno)
						_segno.global_position = Vector2(global_position.x + _punto(Vector2(-60, 0)).x, global_position.y)
						_avviso_una_volta("martello", "Il becco si alza: salta le onde lungo il pavimento!", 2.0)
					"frana":
						_cambia("frana")
						cristallo_aperto = true
						Suoni.suona("stridio")
						_frana()
		"accovaccia":
			_sdraiato = 0.25 * clampf(_t / 0.4, 0.0, 1.0)
			if _t > 0.4:
				_sdraiato = 0.0
				_cambia("balzo")
				_da = position
				_a = _bersaglio
				_durata = 0.8
				_dir = signf(_a.x - _da.x) if absf(_a.x - _da.x) > 4.0 else _dir
				Suoni.suona("balzo", -3.0)
		"balzo":
			_volo = true
			_ali_aperte = 1.0
			_ali = sin(_orologio * 16.0)
			var k := clampf(_t / _durata, 0.0, 1.0)
			position = _da.lerp(_a, k) + Vector2(0, -4.0 * U * sin(k * PI))
			if k >= 1.0:
				_volo = false
				Effetti.scuoti(0.8)
				Suoni.suona("schianto", -3.0)
				Effetti.polvere(livello, global_position)
				var n: CharacterBody2D = _nives
				if n.is_on_floor() and absf(n.global_position.x - global_position.x) < 1.8 * U:
					n.ferisci(18.0, global_position)
				if is_instance_valid(_segno):
					_segno.queue_free()
				_cambia("attesa3")
				_attesa = 0.9
		"martello":
			# la testa si alza (preavviso), poi il becco batte: due onde corrono sul pavimento
			_collo = -0.9 * clampf(_t / 0.6, 0.0, 1.0)
			_becco = 0.5
			if _t > 0.9:
				_collo = 1.0
				_inclina = 0.45 * (-_dir)
				Effetti.scuoti(0.9)
				Suoni.suona("schianto")
				var punto := global_position + _punto(Vector2(-60, 0))
				punto.y = suolo(punto.x)
				Effetti.polvere(livello, punto)
				for verso in [-1.0, 1.0]:
					var p := ProiettileNemico.new()
					p.aspetto = "onda"
					p.raso_terra = true
					p.velocita = Vector2(verso * 10.5 * U, 0)
					p.danno = 16.0
					p.durata = 1.6
					Grafica.veste(p, "onda_terra")
					livello.add_child(p)
					p.global_position = punto + Vector2(verso * 10.0, -2)
				if is_instance_valid(_segno):
					_segno.queue_free()
				_cambia("piantato3")
				cristallo_aperto = true
		"piantato3":
			_inclina = (0.35 + 0.04 * sin(_t * 18.0)) * (-_dir)
			_sdraiato = move_toward(_sdraiato, 0.7, delta * 4.0)
			if _t > 2.2:
				cristallo_aperto = false
				_sdraiato = 0.0
				_inclina = 0.0
				_collo = 0.0
				_cambia("attesa3")
				_attesa = 1.0
		"frana":
			_becco = 1.0
			_collo = -0.5
			_ali_aperte = 1.0
			_ali = 0.5 + 0.2 * sin(_t * 20.0)
			if _t > 1.6:
				cristallo_aperto = false
				_cambia("attesa3")
				_attesa = 1.4
		"inciampa":
			_sdraiato = move_toward(_sdraiato, 0.7 if _t < 1.6 else 0.0, delta * 3.0)
			_ali = 0.6 * sin(_t * 18.0)
			if _t > 1.9:
				cristallo_aperto = false
				_sdraiato = 0.0
				_cambia("attesa3")
				_attesa = 0.8
		"sfinito":
			_sdraiato = move_toward(_sdraiato, 1.0, delta * 2.0)
			_becco = 0.3
			_collo = 0.4
			_ali_aperte = 0.0


## Il grido fa tremare la montagna: sassi dal soffitto della grotta (uno sopra Nives, gli altri
## lontani fra loro) e un masso dal ripiano lontano da Nives.
func _frana() -> void:
	Effetti.scuoti(0.7)
	var xs := _posti_liberi(3, [_nives.global_position.x])
	xs.push_front(_nives.global_position.x)
	for i in xs.size():
		var s := Segno.new()
		s.tipo = "sasso"
		s.preavviso = 1.3 + i * 0.12
		livello.add_child(s)
		s.global_position = Vector2(xs[i], suolo(xs[i]))
	var lato := -1.0 if _nives.global_position.x > (x_sinistra + x_destra) * 0.5 else 1.0
	var x := (x_sinistra + 1.8 * U) if lato < 0.0 else (x_destra - 1.8 * U)
	var m := Masso.new()
	m.livello = livello
	m.preavviso = 1.8
	m.spinta = -lato * 4.0 * U
	livello.add_child(m)
	m.global_position = Vector2(x, suolo(x))


func _posti_liberi(n: int, presi: Array) -> Array:
	var xs := []
	for tentativo in 60:
		if xs.size() >= n:
			break
		var x := randf_range(x_sinistra + 2.0 * U, x_destra - 2.0 * U)
		var ok := true
		for y in presi + xs:
			if absf(x - y) < 3.5 * U:
				ok = false
		if ok:
			xs.append(x)
	return xs


# --- Danni ------------------------------------------------------------------------

## Colpo sul cristallo o sul corpo (dalle aree Parte).
func ferisci(danno: int, parte: String) -> void:
	if OS.has_environment("DEBUG_GIPETO"): print("colpo ", parte, " ", stato, " ", cristallo_aperto)
	if _vinto or stato in ["ingresso", "decollo2", "caduta"]:
		return
	if stato == "sfinito":
		_segnale.parata(_cristallo.global_position)
		Suoni.suona("parata", -8.0)
		return  # ora conta solo travolgerlo a sfera
	if _orologio - float(_ultimo_colpo.get(parte, -1.0)) < 0.05:
		return
	_ultimo_colpo[parte] = _orologio
	if not (parte == "cristallo" and cristallo_aperto):
		Suoni.suona("parata", -6.0)
		_segnale.parata(_cristallo.global_position if parte == "cristallo" else _corpo.global_position)
		return
	vita -= danno
	_lampo = 1.0
	if _sprite:
		_sprite.modulate = Color(2.2, 2.0, 2.2)
		create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)
	Suoni.suona("colpo_boss", -3.0)
	Partita.punti(10 * danno)
	if vita <= 0:
		vita = 0
		_fine_fase()


func _fine_fase() -> void:
	Partita.punti(Partita.vale(5000))
	cristallo_aperto = false
	_nives.vento = 0.0
	for n in get_tree().get_nodes_in_group("proiettile_nemico"):
		n.queue_free()
	if is_instance_valid(_segno):
		_segno.queue_free()
	_masso_in_presa = false
	if fase == 1:
		livello.fase_boss = 2
		_inizia_fase2()
	elif fase == 2:
		livello.fase_boss = 3
		_inizia_fase3()
	else:
		_cambia("sfinito")
		_contatto = false
		vita = 1
		livello.hud.avviso("Prendi la rincorsa e travolgilo a sfera!", 3.0)
		Suoni.suona("stridio", -4.0)


func _finale() -> void:
	_vinto = true
	vita = 0
	cristallo_aperto = false
	_contatto = false
	Suoni.musica("")
	Suoni.suona("vittoria")
	Suoni.suona("sgretola")
	Effetti.scuoti(1.0)
	Effetti.lampo_schermo(get_parent())
	Partita.punti(Partita.vale(20000))
	for i in 8:
		Effetti.polvere(livello, global_position + Vector2(randf_range(-60, 60), randf_range(-60, 0)))
	await get_tree().create_timer(1.8).timeout
	sconfitto.emit()


# --- Disegno provvisorio a pezzi ----------------------------------------------------

func _draw() -> void:
	var a := 1.0 - _sbriciola
	if a <= 0.0 and not _sprite:
		_disegna_cristallo_spento()
		return
	var lampo := Color(1, 1, 1, _lampo * 0.8)
	var ardesia := Color(0.4, 0.42, 0.48, a)
	var ardesia_s := Color(0.27, 0.27, 0.33, a)
	var ruggine := Color(0.66, 0.3, 0.18, a)
	var ocra := Color(0.78, 0.6, 0.32, a)
	var sale := Color(0.93, 0.92, 0.88, a)
	var osso := Color(0.9, 0.86, 0.74, a)
	var bordo := Color(0.16, 0.09, 0.08, a)
	var sx := -1.0 if _dir > 0.0 else 1.0
	var caduta := _sbriciola * 40.0
	# ombra a terra (anche in volo, schiacciata, sul terreno sotto)
	if livello and not (_vinto and _sprite):
		var dy := suolo(global_position.x) - global_position.y
		var w := 90.0 * (1.0 - clampf(-dy / (12.0 * U), 0.0, 0.7))
		draw_set_transform(Vector2(0, dy - 2), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, w * 0.5, Color(0.08, 0.02, 0.08, 0.35 * a))
	if _sprite:
		draw_set_transform(Vector2.ZERO)
		return
	draw_set_transform(Vector2(0, caduta), 0.0, Vector2(sx, 1.0))
	var ruota := func(p: Vector2) -> Vector2:
		var q := p
		if _sdraiato > 0.0:
			q = q.lerp(Vector2(q.x * 1.1, q.y * 0.45), _sdraiato)
		return q.rotated(_inclina * sx)
	# ala lontana
	_ala(ruota.call(Vector2(4, -80)), true, ardesia_s, bordo, a)
	# coda
	_poli([Vector2(30, -66), Vector2(96, -44), Vector2(92, -30), Vector2(30, -52)], ruota, ardesia_s, bordo)
	# zampe (in volo raccolte)
	if not _volo or stato == "balzo":
		for zx in [-8.0, 12.0]:
			var p0: Vector2 = ruota.call(Vector2(zx, -40))
			var p1: Vector2 = ruota.call(Vector2(zx - 2, -2))
			draw_line(p0, p1, bordo, 8.0)
			draw_line(p0, p1, ocra, 5.0)
			draw_line(p1, p1 + Vector2(-10, 2), bordo, 3.0)
			draw_line(p1, p1 + Vector2(6, 2), bordo, 3.0)
	else:
		for zx in [-4.0, 12.0]:
			draw_line(ruota.call(Vector2(zx, -44)), ruota.call(Vector2(zx + 14, -36)), ocra, 5.0)
	# masso fra gli artigli
	if _masso_in_presa:
		var pm: Vector2 = ruota.call(Vector2(4, -26))
		draw_circle(pm, 20, bordo)
		draw_circle(pm, 18, Color(0.6, 0.38, 0.28, a))
		draw_arc(pm, 18, PI * 1.1, PI * 1.6, 6, sale, 2.0)
	# corpo
	var corpo := PackedVector2Array()
	for i in 20:
		var ang := TAU * i / 20.0
		corpo.append(ruota.call(Vector2(6, -64) + Vector2(cos(ang) * 44.0, sin(ang) * 28.0)))
	draw_colored_polygon(corpo, ardesia)
	draw_polyline(corpo + PackedVector2Array([corpo[0]]), bordo, 2.0)
	# scaglie di ardesia orlate di sale
	for i in 6:
		var p: Vector2 = ruota.call(Vector2(-4 + i * 9, -80 + (i % 2) * 8))
		draw_line(p, p + Vector2(10, 6).rotated(_inclina * sx), sale, 2.0)
	# petto ruggine col cristallo
	var petto := PackedVector2Array()
	for i in 16:
		var ang := TAU * i / 16.0
		petto.append(ruota.call(Vector2(-20, -62) + Vector2(cos(ang) * 20.0, sin(ang) * 24.0)))
	draw_colored_polygon(petto, ruggine)
	# collo e testa
	var spalla: Vector2 = ruota.call(Vector2(-24, -80))
	var testa := spalla + Vector2(-16, -22).rotated(_collo + _inclina * sx)
	draw_line(spalla, testa, bordo, 18.0)
	draw_line(spalla, testa, ruggine, 14.0)
	draw_circle(testa, 14.0, bordo)
	draw_circle(testa, 12.0, Color(0.78, 0.42, 0.26, a))
	var avanti := Vector2(-1, 0).rotated(_collo * 0.8 + _inclina * sx)
	var giu := Vector2(0, 1).rotated(_collo * 0.8 + _inclina * sx)
	var b0 := testa + avanti * 8.0
	var apertura := _becco * 7.0
	_poli_assoluto([b0 - giu * 5.0, b0 + avanti * 22.0 - giu * 2.0, b0 + avanti * 26.0 + giu * 6.0, b0 + avanti * 18.0 + giu * 2.0, b0 + giu * 1.0], osso, bordo)
	_poli_assoluto([b0 + giu * (3.0 + apertura), b0 + avanti * 16.0 + giu * (4.0 + apertura), b0 + giu * (8.0 + apertura)], osso, bordo)
	# barba nera e occhio cerchiato di rosso
	_poli_assoluto([b0 + giu * 6.0, b0 + giu * 18.0 + avanti * 2.0, b0 + giu * 8.0 - avanti * 6.0], Color(0.1, 0.08, 0.08, a), Color(0, 0, 0, 0))
	var occhio := testa + avanti * 3.0 - giu * 4.0
	draw_circle(occhio, 4.0, Color(0.85, 0.2, 0.15, a))
	draw_circle(occhio, 2.2, Color(1.0, 0.95, 0.8, a))
	# ala vicina
	_ala(ruota.call(Vector2(4, -80)), false, ardesia, bordo, a)
	# cristallo nel petto
	var c: Vector2 = ruota.call(CRISTALLO)
	var luce := 0.35
	if cristallo_aperto:
		luce = 0.75 + 0.25 * sin(_orologio * 12.0)
	if stato == "sfinito":
		luce = 0.5 + 0.5 * sin(_orologio * 16.0)
	var r := 10.0
	_poli_assoluto([c + Vector2(0, -r * 1.3), c + Vector2(r, 0), c + Vector2(0, r * 1.3), c + Vector2(-r, 0)], Color(0.45, 0.25, 0.7, a).lerp(Color(0.85, 0.7, 1.0, a), luce), bordo)
	if stato == "sfinito":
		draw_line(c + Vector2(-4, -8), c + Vector2(3, 6), bordo, 1.5)
	# lampo bianco al colpo
	if _lampo > 0.0:
		draw_colored_polygon(corpo, lampo)
	draw_set_transform(Vector2.ZERO)


func _disegna_cristallo_spento() -> void:
	var c := Vector2(-30 if _dir < 0.0 else 30, -6)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -12), c + Vector2(9, 0), c + Vector2(0, 12), c + Vector2(-9, 0)]), Color(0.3, 0.2, 0.4))


func _ala(spalla: Vector2, lontana: bool, colore: Color, bordo: Color, a: float) -> void:
	var sx := -1.0 if _dir > 0.0 else 1.0
	if _ala_rotta and not lontana:
		# ala vicina rotta: penzola lungo il fianco
		_poli_assoluto([spalla, spalla + Vector2(30, 40), spalla + Vector2(14, 70), spalla + Vector2(-6, 30)], colore.darkened(0.15), bordo)
		draw_line(spalla + Vector2(10, 30), spalla + Vector2(24, 48), Color(0.95, 0.9, 0.85, a), 1.5)
		return
	var chiusa := [Vector2(0, 0), Vector2(70, 10), Vector2(96, 22), Vector2(40, 22), Vector2(-10, 12)]
	var ang := (-0.9 - 0.5 * _ali) if _ali_aperte > 0.0 else 0.0
	if lontana:
		ang -= 0.25
	var aperta := [Vector2(0, 0), Vector2(60, -14), Vector2(150, -4), Vector2(138, 10), Vector2(110, 6), Vector2(96, 18), Vector2(70, 12), Vector2(50, 22), Vector2(-8, 14)]
	var punti := PackedVector2Array()
	var k := _ali_aperte
	for i in aperta.size():
		var pc: Vector2 = chiusa[mini(i, chiusa.size() - 1)]
		var pa: Vector2 = aperta[i].rotated(ang)
		punti.append(spalla + pc.lerp(pa, k).rotated(_inclina * sx))
	_poli_assoluto(punti, colore, bordo)
	# orli di sale sulle penne
	for i in range(2, punti.size() - 1):
		draw_line(punti[i], punti[i].lerp(spalla, 0.18), Color(0.93, 0.92, 0.88, a * 0.8), 1.5)


func _poli(punti: Array, ruota: Callable, colore: Color, bordo: Color) -> void:
	var pp := PackedVector2Array()
	for p in punti:
		pp.append(ruota.call(p))
	_poli_assoluto(pp, colore, bordo)


func _poli_assoluto(punti, colore: Color, bordo: Color) -> void:
	var pp := PackedVector2Array(punti)
	if Geometry2D.triangulate_polygon(pp).is_empty():
		return
	draw_colored_polygon(pp, colore)
	if bordo.a > 0.0:
		draw_polyline(pp + PackedVector2Array([pp[0]]), bordo, 1.5)


# --- Parti, massi, segni -------------------------------------------------------------

## Parte colpibile del gipeto (cristallo, corpo): gira i colpi al boss.
class Parte extends Area2D:
	var boss: Node
	var parte := "corpo"

	func _ready() -> void:
		add_to_group("bersaglio")
		collision_layer = 4
		collision_mask = 0

	func colpisci(danno: int) -> void:
		boss.ferisci(danno, parte)

	func urto(danno: int) -> void:
		boss.ferisci(danno, parte)


## Masso che rotola lungo il terreno dell'arena: giù dai pendii accelera, in salita rallenta.
## Quando si ferma o torna indietro si sbriciola. Si salta, si attraversa a sfera, o si spacca
## a colpi (6). Prima di cadere, un segno sul ripiano e le frecce del percorso.
class Masso extends Area2D:
	var livello: Node
	var preavviso := 1.2
	var spinta := 0.0  # velocità iniziale lungo x (pixel/s)
	var in_caduta := false  # lasciato cadere dall'alto (fase 2)
	var raggio := 19.0
	var vita := 6
	var _t := 0.0
	var _v := Vector2.ZERO
	var _ang := 0.0
	var _rotola := false
	var _strada := 0.0
	var _arrivo := Vector2.ZERO
	var _vista: AnimatedSprite2D

	func _ready() -> void:
		if ResourceLoader.exists("res://assets/b_4_gipeto/gipeto.json"):
			_vista = AnimatedSprite2D.new()
			_vista.speed_scale = Partita.ritmo
			_vista.sprite_frames = Grafica.strisce(["masso"])
			_vista.animation = "masso"
			_vista.visible = false
			add_child(_vista)
		add_to_group("proiettile_nemico")
		add_to_group("bersaglio")
		collision_layer = 4
		collision_mask = 2
		z_index = 2
		var f := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = raggio - 2.0
		f.shape = c
		f.position.y = -raggio
		add_child(f)
		if preavviso > 0.0:
			monitoring = false

	func colpisci(danno: int) -> void:
		if _t < preavviso:
			return
		vita -= danno
		if vita <= 0:
			_spacca()

	func _physics_process(delta: float) -> void:
		delta = Partita.passo(delta)
		if _arrivo == Vector2.ZERO:
			_arrivo = global_position  # il punto segnato: dove è stato messo
		_t += delta
		queue_redraw()
		if _t < preavviso:
			return
		if not monitoring:
			monitoring = true
			# cade dall'alto sul punto segnato
			global_position = _arrivo + Vector2(0, -10.0 * U)
			in_caduta = true
		if in_caduta:
			_v.y += 40.0 * U * delta
			global_position.y += _v.y * delta
			var s: float = livello.quota(global_position.x)
			if global_position.y >= s:
				global_position.y = s
				in_caduta = false
				_rotola = true
				_v = Vector2(spinta, 0)
				Effetti.scuoti(0.4)
				Suoni.suona("schianto", -9.0)
				Effetti.polvere(livello, global_position)
		elif _rotola:
			var x := global_position.x
			var pend: float = (livello.quota(x + 4.0) - livello.quota(x - 4.0)) / 8.0  # dy/dx (y in basso)
			var prima := signf(_v.x)
			_v.x += 30.0 * U * pend / (1.0 + pend * pend) * delta
			_v.x = move_toward(_v.x, 0.0, 0.6 * U * delta)
			global_position.x += _v.x * delta
			global_position.y = livello.quota(global_position.x)
			_strada += absf(_v.x) * delta
			_ang += _v.x * delta / raggio
			# torna indietro, si ferma o sbatte contro una parete: si sbriciola
			if (signf(_v.x) != prima and _strada > 2.0 * U) or absf(_v.x) < 0.3 * U and _strada > 1.0 * U \
					or global_position.x < livello.ARENA_X0 * U + raggio or global_position.x > livello.ARENA_X1 * U - raggio:
				_spacca()
				return
			if fmod(_t, 0.3) < delta:
				Suoni.suona("sgretola", -16.0)
		for b in get_overlapping_bodies():
			if b.is_in_group("giocatrice") and not b.raccolta:
				b.ferisci(18.0, global_position + Vector2(0, -raggio))
		if _t > preavviso + 9.0:
			_spacca()

	func _spacca() -> void:
		if is_queued_for_deletion():
			return
		Effetti.esplosione(livello, global_position + Vector2(0, -raggio), Color(0.75, 0.5, 0.35), 0.7)
		Suoni.suona("sgretola", -6.0)
		Grafica.effetto(livello, "masso_rotto", global_position + Vector2(0, -raggio))
		queue_free()

	func _draw() -> void:
		if _t < preavviso:
			# segno sul ripiano: anello che pulsa, lama di luce dall'alto e frecce lungo il percorso
			var k := clampf(_t / preavviso, 0.0, 1.0)
			var lampo := 0.5 + 0.5 * sin(_t * (8.0 + 14.0 * k))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
			draw_circle(Vector2.ZERO, raggio * (0.8 + 0.6 * k), Color(0.1, 0.02, 0.1, 0.3 + 0.35 * k))
			draw_arc(Vector2.ZERO, raggio * 1.5, 0.0, TAU, 28, Color(1.0, 0.6, 0.3, 0.45 + 0.45 * lampo), 3.0)
			draw_set_transform(Vector2.ZERO)
			draw_rect(Rect2(-8, -10.0 * U, 16, 10.0 * U), Color(1.0, 0.65, 0.35, 0.06 + 0.12 * k + 0.06 * lampo))
			var dirx := signf(spinta)
			for i in 5:
				var x := dirx * (1.2 + i * 1.1) * U
				var y: float = livello.quota(global_position.x + x) - global_position.y - 14.0
				var a := clampf(k * 5.0 - i * 0.6, 0.0, 1.0) * (0.5 + 0.4 * lampo)
				draw_colored_polygon(PackedVector2Array([Vector2(x - dirx * 7, y - 6), Vector2(x + dirx * 5, y), Vector2(x - dirx * 7, y + 6)]), Color(1.0, 0.72, 0.36, a))
			return
		var c := Vector2(0, -raggio)
		if _vista:
			# il masso di Francesco: otto fotogrammi di un giro completo
			_vista.visible = true
			_vista.position = c
			_vista.frame = int(fposmod(_ang / TAU * 8.0, 8.0))
			return
		draw_circle(c, raggio + 1.5, Color(0.16, 0.09, 0.08))
		draw_circle(c, raggio, Color(0.6, 0.38, 0.28))
		draw_circle(c + Vector2(-4, -5), raggio * 0.55, Color(0.7, 0.48, 0.34))
		for i in 3:
			var d := Vector2.RIGHT.rotated(_ang + i * TAU / 3.0)
			draw_line(c + d * 4.0, c + d * (raggio - 3.0), Color(0.36, 0.22, 0.18), 2.0)
		draw_arc(c, raggio, _ang, _ang + 1.2, 6, Color(0.93, 0.92, 0.88), 2.0)


## Preavvisi a terra e in aria: "lama" (anello che pulsa e lama di luce dall'alto: picchiata,
## masso dall'alto, balzo), "sasso" (polvere che cola dal soffitto, poi cade un sasso),
## "ventaglio" (linee di mira delle penne), "vento" (strisce della raffica), "onde" (le due onde
## della martellata lungo il pavimento).
class Segno extends Node2D:
	var tipo := "lama"
	var preavviso := 1.0
	var largo := false
	var direzioni: Array = []
	var verso := -1.0
	var attivo := false
	var fine := -1.0  # se >= 0, svanisce dopo questi secondi
	var _t := 0.0
	var _fatto := false

	func _ready() -> void:
		z_index = 3
		add_to_group("boss_pezzo")

	func _physics_process(delta: float) -> void:
		delta = Partita.passo(delta)
		_t += delta
		queue_redraw()
		if fine >= 0.0:
			fine -= delta
			if fine <= 0.0:
				queue_free()
		if tipo == "sasso" and _t > preavviso and not _fatto:
			_fatto = true
			var p := ProiettileNemico.new()
			p.aspetto = "mortaio"
			p.velocita = Vector2(0, 17.0 * U)
			p.danno = 15.0
			p.durata = 2.0
			Grafica.veste(p, "sasso")
			get_parent().add_child(p)
			p.global_position = global_position + Vector2(0, -12.0 * U)
		if tipo in ["lama", "sasso", "onde"]:
			self_modulate.a = Partita.segno(_t / preavviso)
		if tipo == "sasso" and _t > preavviso + 1.0:
			queue_free()
		if tipo in ["lama", "onde"] and _t > preavviso + 2.0:
			queue_free()

	func _draw() -> void:
		var k := clampf(_t / preavviso, 0.0, 1.0)
		var lampo := 0.5 + 0.5 * sin(_t * (8.0 + 14.0 * k))
		var arancio := Color(1.0, 0.62, 0.32)
		match tipo:
			"lama", "sasso":
				if tipo == "sasso" and _fatto:
					return
				var w := (2.4 if largo else 1.4) * U * (0.5 + 0.5 * k)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
				draw_circle(Vector2.ZERO, w * 0.5, Color(0.1, 0.02, 0.1, 0.25 + 0.35 * k))
				draw_arc(Vector2.ZERO, w * 0.55, 0.0, TAU, 28, Color(arancio, 0.45 + 0.45 * lampo), 3.0)
				draw_set_transform(Vector2.ZERO)
				var lw := (0.9 if largo else 0.5) * U * (0.6 + 0.4 * k)
				draw_rect(Rect2(-lw * 0.5, -10.0 * U, lw, 10.0 * U), Color(arancio, 0.06 + 0.12 * k + 0.06 * lampo))
				var punta := -1.6 * U - 4.0 * sin(_t * 6.0)
				draw_colored_polygon(PackedVector2Array([Vector2(-7, punta - 9), Vector2(7, punta - 9), Vector2(0, punta)]), Color(arancio, 0.5 + 0.4 * lampo))
				if tipo == "sasso":
					# polvere e sassolini che colano dall'alto
					for i in 6:
						var y := fmod(_t * 160.0 + i * 37.0, 9.0 * U) - 10.0 * U
						draw_rect(Rect2(randf_range(-6, 6), y, 2, 3), Color(0.9, 0.78, 0.6, 0.8))
			"ventaglio":
				for d in direzioni:
					draw_line(Vector2.ZERO, d * 12.0 * U, Color(arancio, 0.15 + 0.35 * k * lampo), 2.0)
			"vento":
				var a := 0.25 + 0.3 * lampo if not attivo else 0.55
				for i in 9:
					var y := -(0.6 + i * 0.7) * U
					var x := fposmod(_t * (900.0 if attivo else 300.0) * verso + i * 97.0, 20.0 * U) - 10.0 * U
					draw_line(Vector2(x, y), Vector2(x + verso * 60.0, y), Color(1.0, 0.92, 0.8, a), 2.0)
				if not attivo:
					# l'altezza delle penne: una linea a mezz'aria che lampeggia
					var y := -1.55 * U
					draw_line(Vector2(-11.0 * U, y), Vector2(11.0 * U, y), Color(arancio, 0.3 + 0.4 * lampo), 2.0)
			"onde":
				for verso_onda in [-1.0, 1.0]:
					for i in 4:
						var x: float = verso_onda * (1.0 + i * 1.4) * U * (0.4 + 0.6 * k)
						draw_colored_polygon(PackedVector2Array([Vector2(x - verso_onda * 8, -10), Vector2(x + verso_onda * 6, -3), Vector2(x - verso_onda * 8, 4)]), Color(arancio, (0.3 + 0.5 * lampo) * (1.0 - i * 0.18)))


## Rende leggibile il punto debole: un anello che pulsa sul cristallo scoperto, e una scintilla
## grigia quando un colpo viene parato.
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
		if boss.cristallo_aperto or boss.stato == "sfinito":
			var c := to_local(boss.cristallo_globale())
			var col := Color(1.0, 0.85, 0.35) if boss.stato != "sfinito" else Color(1.0, 0.45, 0.3)
			draw_arc(c, 20.0 + 4.0 * k, 0, TAU, 32, Color(col, 0.55 + 0.35 * k), 2.5)
			draw_arc(c, 30.0 + 6.0 * k, 0, TAU, 32, Color(col, 0.25 * (1.0 - k)), 1.5)
		for q in _parate:
			var p := to_local(q[0])
			var a: float = 1.0 - q[1] / 0.25
			for i in 4:
				var d: Vector2 = Vector2.RIGHT.rotated(i * PI / 2 + PI / 4) * (6.0 + 20.0 * float(q[1]))
				draw_line(p + d * 0.5, p + d, Color(0.75, 0.8, 0.9, a), 1.5)
