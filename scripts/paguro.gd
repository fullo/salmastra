extends Node2D
## Il Paguro della Lente, boss del livello 1, in tre fasi.
## Usa le tavole di Francesco (assets/a_4_faro/paguro): animazioni intere per il corpo,
## e i pezzi separati per la lente che vola via, l'ancora piantata e i frammenti del guscio.
##   Fase 1, arena di sale: carica laterale (dopo l'urto resta stordito), mortai di cristallo
##     (la lente è scoperta mentre spara), chela radente (si passa sotto solo rotolando).
##   Fase 2, tempesta: il paguro si ritira sullo sfondo. Pugno dell'ancora sull'ombra (poi il
##     braccio resta piantato e si colpisce), onda di sabbia da saltare, nube di falene che,
##     a lanterna spenta, volano contro la sua lente.
##   Fase 3, la torre: il guscio si spacca, il paguro sale sulla parete. Raggio della lente
##     (ripararsi dietro i pilastri; dopo il raggio la lente è fragile), detriti.
##     Ultimo appiglio: cade a terra stordito, e una mina o un colpo a terra accanto alla lente lo sconfigge.
##     Chi non trova la mossa la vede fare dall'ombra guida, con i tasti (_insegna_finale).

signal sconfitto

const U := 29.0
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
const Mostro := preload("res://scripts/mostro.gd")
const OmbraGuida := preload("res://scripts/ombra_guida.gd")
const AIUTO_FINALE := "Gli spari non bastano: accanto alla lente tieni Giù e dai un tocco a J per posare una mina, oppure fai un colpo a terra."
const ATTESA_AIUTO := 4.0  # secondi nell'ultimo appiglio prima che arrivi l'aiuto
const SPARI_A_VUOTO := 3  # o tanti spari sulla lente, se arrivano prima

var nome_boss := "Il Paguro della Lente"
var livello: Node  # Livello1
var x_sinistra := 0.0  # bordi dell'arena (pixel)
var x_destra := 0.0
var suolo := 0.0  # quota del pavimento (pixel)
var fase := 1
var vita := 80
var vita_max := 80
const VITA_FASI := {1: 80, 2: 70, 3: 45}

var stato := ""
var lente_aperta := false
var corpo_vulnerabile := false
var _t := 0.0
var _attesa := 0.0
var _mossa := 0
var _dir := -1.0  # verso cui guarda (le tavole guardano a sinistra)
var _contatto := true
var _carica_spiegata := false  # la prima carica ha un avviso che insegna a passarle attraverso rotolando
var _sprite: AnimatedSprite2D
var _lente: Area2D
var _corpo: Area2D
var _urto: Area2D
var _nives: Node2D
var _misure := {}
var _raggio_mira := Vector2.ZERO
var _raggio: Node2D
var _aggrappato_y := 0.0
var _lato := 1.0  # fase 3: 1 = cornicione di destra, -1 = cornicione di sinistra
var _da := Vector2.ZERO  # salto da un cornicione all'altro passando per la corda
var _a := Vector2.ZERO
var _oscillazione := 0.0
var _vinto := false
var _scala := 1.0
var _ultimo_colpo := {}
var _orologio := 0.0
var _segnale: Segnale
var _a_vuoto := 0  # spari andati a vuoto nell'ultimo appiglio
var _guida: Node2D

const OFFSET_LENTE := {1: Vector2(1, -112), 2: Vector2(-3, -96), 3: Vector2(-17, -46)}


func _ready() -> void:
	add_to_group("boss")
	_nives = get_tree().get_first_node_in_group("giocatrice")
	_sprite = AnimatedSprite2D.new()
	_sprite.speed_scale = Partita.ritmo
	_sprite.sprite_frames = _fotogrammi()
	Sagoma.appoggia(_sprite, ["f1_attesa", "f1_carica", "f1_mortai", "f1_chela_radente", "f1_stordito"])
	add_child(_sprite)
	_lente = _area(Vector2(56, 56), true, "lente")
	_corpo = _area(Vector2(150, 90), false, "corpo")
	Sagoma.segui(_corpo, _sprite, func(): return lente_aperta)
	_urto = Area2D.new()
	_urto.collision_layer = 0
	_urto.collision_mask = 2
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(170, 3.4 * U)
	f.shape = r
	f.position.y = -1.7 * U
	_urto.add_child(f)
	add_child(_urto)
	vita_max = Partita.vita_mostro(VITA_FASI[fase])
	vita = vita_max
	_segnale = Segnale.new()
	_segnale.boss = self
	add_child(_segnale)
	_raggio = Raggio.new()
	_raggio.boss = self
	add_child(_raggio)
	if fase == 1:
		_cambia("ingresso")
		_anima("f1_attesa")
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.8)
		_sabbia(global_position, 3.0)
		_attesa = 1.6
	elif fase == 2:
		_inizia_fase2()
	else:
		_inizia_fase3()


func _fotogrammi() -> SpriteFrames:
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/a_4_faro/animazioni.json"))
	var d: Dictionary = man["paguro"]["animations"]
	var sf := SpriteFrames.new()
	for nome in d:
		var a: Dictionary = d[nome]
		var tex: Texture2D = load("res://assets/a_4_faro/" + a["file"])
		sf.add_animation(nome)
		sf.set_animation_speed(nome, a["fps"])
		sf.set_animation_loop(nome, a["loop"])
		for i in int(a["frames"]):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * a["frame_w"], 0, a["frame_w"], a["frame_h"])
			sf.add_frame(nome, at)
		_misure[nome] = Vector2(a["frame_w"], a["frame_h"])
	return sf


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


func _anima(nome: String, velocita := 1.0) -> void:
	_sprite.play(nome)
	_sprite.speed_scale = velocita * Partita.ritmo
	_appoggia()


## I piedi del disegno restano sul punto d'appoggio anche quando lo sprite è rimpicciolito.
func _appoggia() -> void:
	var m: Vector2 = _misure.get(_sprite.animation, Vector2(268, 212))
	var vuoto := 9.0 if fase == 3 and _sprite.animation in ["f3_aggrappato", "f3_carica_raggio", "f3_raggio"] else 0.0
	_sprite.position.y = (-m.y * 0.5 + vuoto) * _sprite.scale.y


## Ombra a terra sotto il paguro: lo tiene appoggiato al pavimento (o al cornicione).
func _draw() -> void:
	if (_vinto and stato == "") or stato in ["balzo", "corda", "atterraggio", "caduta"]:
		return  # in aria niente ombra sotto i piedi
	var w := 120.0 * _scala
	draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.0, 0.22))
	draw_circle(Vector2.ZERO, w * 0.5, Color(0.08, 0.02, 0.08, 0.35))
	draw_circle(Vector2.ZERO, w * 0.36, Color(0.08, 0.02, 0.08, 0.3))
	draw_set_transform(Vector2.ZERO)


func _cambia(s: String) -> void:
	stato = s
	_t = 0.0


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	if _vinto:
		return
	_t += delta
	_orologio += delta
	queue_redraw()
	_appoggia()
	_attesa -= delta
	_sprite.flip_h = _dir > 0.0
	# le parti colpibili seguono l'animazione
	var off: Vector2 = OFFSET_LENTE[fase] * _scala
	_lente.position = Vector2(-off.x if _dir > 0.0 else off.x, off.y)
	_corpo.position = Vector2(0, -60 * _scala)
	_corpo.scale = Vector2(_scala, _scala)
	_lente.scale = Vector2(_scala, _scala)
	# con la lente scoperta i colpi passano sul guscio e arrivano alla lente: chi mira giusto con poche schegge la prende
	_corpo.collision_layer = 0 if lente_aperta and not corpo_vulnerabile else 4
	match fase:
		1: _fase1(delta)
		2: _fase2(delta)
		3: _fase3(delta)
	# contatto: in piedi fa male, in forma raccolta Nives è immune
	# da stordito non fa male: chi è finito contro di lui vicino alla parete ha il tempo di colpirlo
	if _contatto and not stato.begins_with("stordit"):
		for b in _urto.get_overlapping_bodies():
			if b.is_in_group("giocatrice") and not b.raccolta and Sagoma.tocca(self, b):
				b.ferisci(22.0, global_position + Vector2(0, -30))


# --- Fase 1 ---------------------------------------------------------------------

func _fase1(delta: float) -> void:
	match stato:
		"ingresso", "attesa":
			_guarda_nives()
			if _sprite.animation != "f1_attesa":
				_anima("f1_attesa")
			if _attesa <= 0.0:
				var mosse := ["carica", "mortai", "chela", "mortai"]
				var m: String = mosse[_mossa % mosse.size()]
				_mossa += 1
				_cambia(m)
				match m:
					"carica":
						_dir = -1.0 if _nives.global_position.x < global_position.x else 1.0
						_anima("f1_carica", 0.5)
						Suoni.suona("scava")
						if not _carica_spiegata:
							_carica_spiegata = true
							livello.hud.avviso("Sta per caricare: raccogliti a sfera (K) e passale attraverso!", 2.5)
					"mortai":
						_anima("f1_mortai", 0.8)
						lente_aperta = true
						Suoni.suona("lente")
					"chela":
						_anima("f1_chela_radente", 0.7)
		"carica":
			# scava e solleva polvere (preavviso), poi corre verso la parete
			if _t < 1.0:
				if fmod(_t, 0.25) < delta:
					_sabbia(global_position + Vector2(-_dir * 60, 0), 1.0)
			else:
				if _sprite.animation != "f1_carica" or not _sprite.is_playing():
					_anima("f1_carica", 1.0)
				position.x += _dir * 15.0 * U * delta
				var limite := x_sinistra + 3.6 * U if _dir < 0.0 else x_destra - 3.6 * U
				if (_dir < 0.0 and position.x <= limite) or (_dir > 0.0 and position.x >= limite):
					position.x = limite
					Effetti.scuoti(1.0)
					Suoni.suona("schianto")
					_sabbia(global_position + Vector2(_dir * 80, 0), 2.0)
					_cambia("stordito")
					_anima("f1_stordito")
					corpo_vulnerabile = true
					_attesa = 2.2
		"stordito":
			if _attesa <= 0.0:
				corpo_vulnerabile = false
				_cambia("ritorno")
				_dir = 1.0 if position.x < (x_sinistra + x_destra) * 0.5 else -1.0
				_anima("f1_attesa", 2.0)
		"ritorno":
			# torna verso il lato più lontano da Nives
			var meta := x_destra - 5.0 * U if _nives.global_position.x < (x_sinistra + x_destra) * 0.5 else x_sinistra + 5.0 * U
			_dir = signf(meta - position.x)
			position.x = move_toward(position.x, meta, 6.0 * U * delta)
			if absf(position.x - meta) < 2.0:
				_cambia("attesa")
				_attesa = 0.8
		"mortai":
			if _sprite.frame == 3 and _t > 0.2 and not has_meta("sparato"):
				set_meta("sparato", true)
				_mortai(3)  # una sotto Nives e due lontane: si schiva spostandosi
			if not _sprite.is_playing():
				if _t > 2.6:
					remove_meta("sparato")
					lente_aperta = false
					_cambia("attesa")
					_attesa = 1.0
		"chela":
			if _sprite.frame >= 3 and not has_meta("chela"):
				set_meta("chela", true)
				var c := Chela.new()
				c.dir = _dir
				c.suolo = suolo
				get_parent().add_child(c)
				c.global_position = Vector2(global_position.x + _dir * 90, suolo)
				Suoni.suona("chela")
			if not _sprite.is_playing() and _t > 1.8:
				remove_meta("chela")
				_cambia("attesa")
				corpo_vulnerabile = false
				_attesa = 1.0
			elif not _sprite.is_playing():
				corpo_vulnerabile = true  # le zampe restano scoperte per un attimo


func _guarda_nives() -> void:
	_dir = -1.0 if _nives.global_position.x < global_position.x else 1.0


## Ombre a terra (una sotto Nives): dopo un preavviso vi cadono cristalli. Le altre cadono
## lontane da lei e fra loro, così chi si sposta dall'ombra sotto i piedi trova sempre un tratto libero.
func _mortai(n: int) -> void:
	var xs := _posti_liberi(n - 1, [_nives.global_position.x])
	xs.push_front(_nives.global_position.x)
	for x in xs:
		var o := Ombra.new()
		o.preavviso = 1.5
		o.position = Vector2(x, suolo)
		get_parent().add_child(o)


## Fino a n punti a caso nell'arena, almeno 3,5 unità lontani da quelli già presi.
func _posti_liberi(n: int, presi: Array) -> Array:
	var xs := []
	for tentativo in 40:
		if xs.size() >= n:
			break
		var x := randf_range(x_sinistra + 1.5 * U, x_destra - 1.5 * U)
		var ok := true
		for y in presi + xs:
			if absf(x - y) < 3.5 * U:
				ok = false
		if ok:
			xs.append(x)
	return xs


func _sabbia(p: Vector2, scala: float) -> void:
	var s := AnimatedSprite2D.new()
	s.speed_scale = Partita.ritmo
	s.sprite_frames = _sprite.sprite_frames
	s.play("sabbia")
	s.scale = Vector2(scala, scala)
	s.position = p + Vector2(0, -20 * scala)
	get_parent().add_child(s)
	s.animation_finished.connect(s.queue_free)


# --- Fase 2 ---------------------------------------------------------------------

func _inizia_fase2() -> void:
	fase = 2
	vita_max = Partita.vita_mostro(VITA_FASI[2])
	vita = vita_max
	lente_aperta = false
	corpo_vulnerabile = false
	_contatto = false
	_cambia("ritiro")
	_anima("f2_attesa")
	Suoni.suona("ruggito")
	livello.hud.avviso("Il paguro si ritira nella tempesta", 2.5)
	if livello.tempesta:
		livello.tempesta.velo_max = 0.1
		livello.tempesta.attiva = true
	# si ritira in fondo alla sala: i piedi sul pavimento del fondale, più piccolo e un po' in ombra
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "position", Vector2((x_sinistra + x_destra) * 0.5 + 2.0 * U, suolo - 1.35 * U), 1.5)
	tw.tween_property(self, "_scala", 0.6, 1.5)
	tw.tween_property(_sprite, "scale", Vector2(0.6, 0.6), 1.5)
	tw.tween_property(self, "modulate", Color(0.82, 0.76, 0.8), 1.5)
	z_index = -1
	_attesa = 2.0


func _fase2(_delta: float) -> void:
	_dir = -1.0
	match stato:
		"ritiro", "attesa":
			if _sprite.animation != "f2_attesa":
				_anima("f2_attesa")
			if _attesa <= 0.0:
				var mosse := ["pugno", "falene", "pugno", "onda"]
				var m: String = mosse[_mossa % mosse.size()]
				_mossa += 1
				_cambia(m)
				match m:
					"pugno":
						_anima("f2_pugno", 0.6)
						lente_aperta = true  # mentre alza la chela ad ancora la lente resta scoperta
						var o := Ombra.new()
						o.grande = true
						o.boss = self
						o.position = Vector2(clampf(_nives.global_position.x, x_sinistra + U, x_destra - U), suolo)
						get_parent().add_child(o)
						_attesa = 4.2
					"falene":
						_anima("f2_falene")
						lente_aperta = true
						_attesa = 5.0
						Suoni.suona("falene")
						livello.hud.avviso("Guida le falene sulla lente: tieni premuto I per la Torcia" if Partita.porta("fascio") else "Abbatti le falene e colpisci la lente scoperta", 3.0)
						for i in 5:
							var f := Mostro.new()
							f.specie = "falena"
							f.set("boss", self)
							f.raggio_azione = 40.0
							f.position = global_position + Vector2(randf_range(-60, 60), -60 + randf_range(-30, 30))
							get_parent().add_child(f)
					"onda":
						_anima("f2_attesa")
						lente_aperta = true
						_attesa = 4.0
						var o := ProiettileNemico.new()
						o.aspetto = "onda"
						o.raso_terra = true
						o.velocita = Vector2(9.0 * U, 0)
						o.danno = 20.0
						o.durata = 6.0
						o.scale = Vector2(2.0, 2.0)
						get_parent().add_child(o)
						o.global_position = Vector2(x_sinistra + 1.0 * U, suolo)
						Suoni.suona("vento")
						livello.hud.avviso("Onda di sabbia: salta!", 1.5)
		"pugno", "falene", "onda":
			if _attesa <= 0.0:
				lente_aperta = false
				_cambia("attesa")
				_attesa = 1.0


func lente_globale() -> Vector2:
	return _lente.global_position


# --- Fase 3 ---------------------------------------------------------------------

func _inizia_fase3() -> void:
	fase = 3
	vita_max = Partita.vita_mostro(VITA_FASI[3])
	vita = vita_max
	lente_aperta = false
	corpo_vulnerabile = false
	_contatto = false
	if livello.tempesta:
		livello.tempesta.attiva = false
		livello.tempesta.velo_max = 0.42
	z_index = 0
	_scala = 1.0
	_sprite.scale = Vector2.ONE
	modulate = Color.WHITE
	position = Vector2(x_destra - 4.0 * U, suolo)
	_dir = -1.0
	_cambia("guscio")
	_anima("f3_guscio_rotto")
	Suoni.suona("schianto")
	Effetti.scuoti(1.2)
	_frammenti_guscio()
	livello.pilastri.call_deferred()
	livello.hud.avviso("Il guscio si spacca!", 2.0)


func _frammenti_guscio() -> void:
	for i in 4:
		var s := Sprite2D.new()
		s.texture = load("res://assets/a_4_faro/paguro/pezzi/frammento_%d.png" % (i + 1))
		get_parent().add_child(s)
		s.global_position = global_position + Vector2(randf_range(-40, 40), -120)
		var meta := s.global_position + Vector2(randf_range(-260, 160), 120 + randf_range(0, 40))
		var tw := s.create_tween().set_parallel()
		tw.tween_property(s, "global_position:x", meta.x, 1.0)
		tw.tween_property(s, "global_position:y", meta.y - 140, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.chain().tween_property(s, "global_position:y", meta.y, 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(s, "rotation", randf_range(-3, 3), 1.0)
		tw.chain().tween_property(s, "modulate:a", 0.0, 1.5).set_delay(1.0)
		tw.chain().tween_callback(s.queue_free)


func _fase3(delta: float) -> void:
	match stato:
		"guscio":
			if not _sprite.is_playing():
				_cambia("salita")
				_anima("f3_salita")
				_dir = -1.0
				_aggrappato_y = suolo - 4.5 * U  # il cornicione di pietra sulla parete destra
		"salita":
			position.x = move_toward(position.x, _cornicione(1.0).x, 5.0 * U * delta)
			position.y = move_toward(position.y, _aggrappato_y, 3.0 * U * delta)
			if absf(position.y - _aggrappato_y) < 1.0:
				_cambia("aggrappato")
				_anima("f3_aggrappato")
				_attesa = 1.5
		"aggrappato":
			if _attesa <= 0.0:
				var mosse := ["raggio", "detriti", "raggio"]
				var m: String = mosse[_mossa % mosse.size()]
				_mossa += 1
				_cambia(m)
				if m == "raggio":
					_anima("f3_carica_raggio", 0.2)
					_raggio.carica()
					Suoni.suona("carica")
					livello.hud.avviso("La lente si carica: riparati dietro un pilastro!", 2.0)
				else:
					_anima("f3_aggrappato")
					# i detriti cadono dove prima compare un'ombra, come i mortai
					for x in _posti_liberi(3, []):
						var o := Ombra.new()
						o.preavviso = 1.5
						o.position = Vector2(x, suolo)
						get_parent().add_child(o)
					_attesa = 2.8
		"raggio":
			if _t > 2.0 and _sprite.animation == "f3_carica_raggio":
				_anima("f3_raggio")
				_raggio.spara()
				Suoni.suona("raggio")
				Effetti.scuoti(0.6)
			if _t > 2.9 and _raggio.attivo:
				_raggio.spegni()
				# dopo il raggio la lente è fragile
				lente_aperta = true
				_anima("f3_aggrappato")
				_attesa = 3.0
				_cambia("fragile")
		"fragile":
			if _attesa <= 0.0:
				lente_aperta = false
				# salta sull'altro cornicione: prima si appende alla corda al centro
				_cambia("balzo")
				_anima("f3_salita", 1.5)
				Suoni.suona("chela", -4.0)
				_da = position
				_dir = -_lato  # guarda verso il cornicione d'arrivo
				_oscillazione = -0.5 * _lato
				_a = _presa_corda(_oscillazione)
		"balzo":
			var k := clampf(_t / 0.6, 0.0, 1.0)
			position = _da.lerp(_a, k) + Vector2(0, -sin(k * PI) * 2.0 * U)
			if k >= 1.0:
				_cambia("corda")
				# appeso per la chela alzata: fotogramma della salita con la chela più in alto
				_anima("f3_salita")
				_sprite.stop()
				_sprite.frame = 3
				livello.corda.presa = true
				Suoni.suona("tintinnio", -6.0, 0.6)
		"corda":
			var k := clampf(_t / 1.1, 0.0, 1.0)
			var ang := lerpf(_oscillazione, -_oscillazione, (1.0 - cos(k * PI)) * 0.5)
			position = _presa_corda(ang)
			if k >= 1.0:
				livello.corda.presa = false
				_lato = -_lato
				_cambia("atterraggio")
				_anima("f3_salita", 1.5)
				_da = position
				_a = _cornicione(_lato)
		"atterraggio":
			var k := clampf(_t / 0.55, 0.0, 1.0)
			position = _da.lerp(_a, k) + Vector2(0, -sin(k * PI) * 1.5 * U)
			if k >= 1.0:
				Effetti.scuoti(0.6)
				Suoni.suona("schianto", -6.0)
				_dir = -_lato
				_cambia("aggrappato")
				_anima("f3_aggrappato")
				_attesa = 1.0
		"detriti":
			if _attesa <= 0.0:
				_cambia("aggrappato")
				_attesa = 1.0
		"caduta":
			livello.corda.presa = false
			position.y = move_toward(position.y, suolo, 14.0 * U * delta)
			if position.y >= suolo:
				Effetti.scuoti(1.0)
				Suoni.suona("schianto")
				_sabbia(global_position, 2.5)
				_cambia("appiglio")
				_anima("f3_aggrappato", 0.5)
				lente_aperta = true
				livello.hud.avviso("Finiscilo: una mina o un colpo a terra sulla lente!", 3.0)
		"appiglio":
			if _t > ATTESA_AIUTO or _a_vuoto >= SPARI_A_VUOTO:
				_insegna_finale()


## L'aiuto per il colpo finale: la scritta resta finché serve, e l'ombra posa una mina nel punto giusto,
## dalla parte del centro dell'arena.
func _insegna_finale() -> void:
	livello.hud.suggerisci(AIUTO_FINALE, 0.3)
	if _guida:
		return
	_guida = OmbraGuida.new()
	_guida.mossa = "mina_ferma"
	_guida.verso = _lato
	_guida.tinta = Color(2.2, 1.7, 0.9, 0.9)  # il paguro è ocra come lei: qui deve spiccare
	_guida.position = Vector2(lente_globale().x - _lato * 2.2 * U, suolo)
	_guida.imparata = func() -> bool: return _vinto
	_guida.add_to_group("boss_pezzo")
	get_parent().add_child(_guida)


## Dove stanno i piedi del paguro su un cornicione (1 destra, -1 sinistra).
func _cornicione(lato: float) -> Vector2:
	var x := x_destra - 3.0 * U if lato > 0.0 else x_sinistra + 3.0 * U
	return Vector2(x, suolo - 4.5 * U)


## Posizione dei piedi quando il paguro è appeso alla corda con l'angolo dato.
func _presa_corda(ang: float) -> Vector2:
	var c: Node2D = livello.corda
	var mano: Vector2 = c.position + Vector2(sin(ang), cos(ang)) * c.lunghezza
	c.angolo = ang
	return mano + Vector2(-18.0 * _dir, 181.0)  # dalla punta della chela ai piedi


# --- Danni ------------------------------------------------------------------------

## Colpo sulla lente o sul corpo (dalle aree Parte).
func ferisci(danno: int, parte: String) -> void:
	if _vinto or stato in ["ingresso", "ritiro", "guscio", "salita", "caduta", "balzo", "atterraggio"]:
		return
	# ogni parte accusa al più un colpo ogni 0,05 s: la Rosa al massimo non lo scioglie in un attimo
	if parte != "falena" and _orologio - float(_ultimo_colpo.get(parte, -1.0)) < 0.05:
		return
	_ultimo_colpo[parte] = _orologio
	if stato == "appiglio":  # ora contano solo la mina e il colpo a terra: gli spari rimbalzano, e si vede
		_a_vuoto += 1
		Suoni.suona("parata", -6.0)
		_segnale.parata(_lente.global_position)
		return
	var vale := 0
	if parte == "lente" and lente_aperta:
		vale = danno * (2 if stato == "fragile" else 1)
	elif parte == "corpo" and corpo_vulnerabile:
		vale = danno
	elif parte in ["ancora", "falena"]:
		vale = danno
	if vale <= 0:
		Suoni.suona("parata", -6.0)
		_segnale.parata(_lente.global_position if parte == "lente" else _corpo.global_position)
		return
	vita -= vale
	_sprite.modulate = Color(2.0, 1.8, 2.0)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)
	Suoni.suona("colpo_boss", -3.0)
	Partita.punti(10 * vale)
	if vita <= 0:
		vita = 0
		_fine_fase()


func _fine_fase() -> void:
	Partita.punti(Partita.vale(5000))
	lente_aperta = false
	corpo_vulnerabile = false
	for n in get_tree().get_nodes_in_group("proiettile_nemico"):
		n.queue_free()
	if fase == 1:
		_inizia_fase2()
		livello.fase_boss = 2
	elif fase == 2:
		livello.fase_boss = 3
		for c in get_tree().get_nodes_in_group("creatura"):
			c.queue_free()
		_inizia_fase3()
	else:
		_raggio.spegni()
		_cambia("caduta")
		_anima("f3_aggrappato", 2.0)
		vita = 1


## Colpo a terra (o mina) vicino alla lente: nell'ultimo appiglio è il colpo finale.
func urto_lente() -> void:
	if stato == "appiglio" and not _vinto:
		_finale()


func _finale() -> void:
	_vinto = true
	vita = 0
	lente_aperta = false
	_contatto = false
	_anima("f3_sconfitta")
	Suoni.musica("")
	Suoni.suona("vittoria")
	Effetti.scuoti(1.0)
	Partita.punti(Partita.vale(20000))
	await get_tree().create_timer(1.4).timeout
	# la lente torna al faro: vola verso l'alto, poi tutto si illumina
	var l := Sprite2D.new()
	l.texture = load("res://assets/a_4_faro/paguro/pezzi/lente.png")
	get_parent().add_child(l)
	l.global_position = _lente.global_position
	var tw := l.create_tween()
	tw.tween_property(l, "global_position", l.global_position + Vector2(0, -12 * U), 1.6).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(l, "scale", Vector2(1.6, 1.6), 1.6)
	await tw.finished
	Effetti.lampo_schermo(get_parent())
	l.queue_free()
	livello.faro_acceso()
	sconfitto.emit()


# --- Parti, ombre, chela, raggio ---------------------------------------------------

## Parte colpibile del boss (lente, corpo, ancora): gira i colpi al boss.
class Parte extends Area2D:
	var boss: Node
	var parte := "corpo"
	var attivo := true

	func _ready() -> void:
		add_to_group("bersaglio")
		collision_layer = 4
		collision_mask = 0

	func colpisci(danno: int) -> void:
		if is_instance_valid(boss):
			boss.ferisci(danno, parte)

	func urto(danno: int) -> void:
		if not is_instance_valid(boss):
			return
		if parte == "lente":
			boss.urto_lente()
		boss.ferisci(danno, parte)


## Ombra a terra: dopo un secondo vi cade un cristallo (o, grande, l'ancora del paguro).
class Ombra extends Node2D:
	var grande := false
	var preavviso := 1.0  # secondi fra l'ombra e il colpo (i mortai ne hanno di più)
	var boss: Node
	var _t := 0.0
	var _fatto := false
	var _ancora: Area2D

	func _ready() -> void:
		add_to_group("boss_pezzo")  # se Nives cade mentre l'ancora è piantata, sparisce col boss
		z_index = 1
		add_to_group("boss_pezzo")  # sparisce col paguro: l'ancora piantata inoltra i colpi a lui

	func _physics_process(delta: float) -> void:
		delta = Partita.passo(delta)
		_t += delta
		queue_redraw()
		self_modulate.a = Partita.segno(_t / preavviso)
		if _t > preavviso and not _fatto:
			_fatto = true
			if grande:
				_pianta_ancora()
			else:
				var p := ProiettileNemico.new()
				p.aspetto = "mortaio"
				p.velocita = Vector2(0, 16.0 * U)
				p.danno = 15.0
				p.durata = 2.0
				get_parent().add_child(p)
				p.global_position = global_position + Vector2(0, -12.0 * U)
		if _fatto and not grande and _t > preavviso + 1.0:
			queue_free()

	func _pianta_ancora() -> void:
		Effetti.scuoti(1.0)
		Suoni.suona("schianto")
		var n := get_tree().get_first_node_in_group("giocatrice")
		if n and absf(n.global_position.x - global_position.x) < 1.4 * U and n.global_position.y > global_position.y - 3.0 * U:
			n.ferisci(30.0, global_position)
		var s := AnimatedSprite2D.new()
		s.speed_scale = Partita.ritmo
		s.sprite_frames = boss._sprite.sprite_frames
		s.play("f2_chela_piantata")
		s.position = Vector2(0, -115)
		s.scale = Vector2(0.8, 0.8)
		add_child(s)
		# il braccio resta piantato: si può colpire
		_ancora = Parte.new()
		_ancora.boss = boss
		_ancora.parte = "ancora"
		var f := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(50, 150)
		f.shape = r
		f.position.y = -75
		_ancora.add_child(f)
		add_child(_ancora)
		var tw := create_tween()
		tw.tween_interval(2.6)
		tw.tween_property(self, "modulate:a", 0.0, 0.4)
		tw.tween_callback(queue_free)

	func _draw() -> void:
		if _fatto and grande:
			return
		var k := clampf(_t / preavviso, 0.0, 1.0)
		var w := (2.6 if grande else 1.4) * U * (0.5 + 0.5 * k)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, w * 0.5, Color(0.1, 0.02, 0.1, 0.25 + 0.35 * k))
		draw_circle(Vector2.ZERO, w * 0.3, Color(0.1, 0.02, 0.1, 0.3 + 0.4 * k))
		if not grande and not _fatto:
			# anello acceso che pulsa sempre più in fretta: dice dove e quando cade il cristallo
			var lampo := 0.5 + 0.5 * sin(_t * (8.0 + 14.0 * k))
			draw_arc(Vector2.ZERO, w * 0.55, 0.0, TAU, 28, Color(1.0, 0.6, 0.3, 0.45 + 0.45 * lampo), 3.0)
			# e una lama di luce dall'alto, che si vede anche quando il pavimento è coperto
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var lw := 0.5 * U * (0.6 + 0.4 * k)
			draw_rect(Rect2(-lw * 0.5, -10.0 * U, lw, 10.0 * U), Color(1.0, 0.65, 0.35, 0.06 + 0.12 * k + 0.06 * lampo))
			var punta := -1.6 * U - 4.0 * sin(_t * 6.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-7, punta - 9), Vector2(7, punta - 9), Vector2(0, punta)]), Color(1.0, 0.7, 0.35, 0.5 + 0.4 * lampo))


## Chela radente: spazza il terreno a mezz'altezza. Rotolando si passa sotto.
class Chela extends Area2D:
	var dir := -1.0
	var suolo := 0.0
	var _t := 0.0

	func _ready() -> void:
		collision_layer = 0
		collision_mask = 2
		var f := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(70, 1.9 * U)
		f.shape = r
		f.position.y = -(1.3 + 0.95) * U
		add_child(f)
		var s := Sprite2D.new()
		s.texture = load("res://assets/a_4_faro/paguro/pezzi/chela_piccola_aperta.png")
		s.flip_h = dir > 0.0
		s.position.y = -2.2 * U
		add_child(s)
		add_to_group("proiettile_nemico")

	func _physics_process(delta: float) -> void:
		delta = Partita.passo(delta)
		_t += delta
		position.x += dir * 12.0 * U * delta
		for b in get_overlapping_bodies():
			if b.is_in_group("giocatrice"):
				b.ferisci(20.0, global_position)
		if _t > 3.5:
			queue_free()


## Raggio della lente: si carica puntando Nives, poi spara in linea retta; i pilastri lo fermano.
class Raggio extends Node2D:
	var boss: Node2D
	var attivo := false
	var _carica := false
	var _da := Vector2.ZERO
	var _a := Vector2.ZERO
	var _t := 0.0

	func _ready() -> void:
		z_index = 3
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m

	func carica() -> void:
		_carica = true
		attivo = false

	func spara() -> void:
		_carica = false
		attivo = true

	func spegni() -> void:
		_carica = false
		attivo = false
		queue_redraw()

	func _physics_process(delta: float) -> void:
		delta = Partita.passo(delta)
		_t += delta
		if not (_carica or attivo):
			return
		var n: Node2D = boss._nives
		_da = boss.lente_globale()
		if _carica:
			# la mira si ferma poco prima dello sparo
			if boss._t < 1.7:
				var dir := (n.global_position + Vector2(0, -20) - _da).normalized()
				_a = _da + dir * 40.0 * U
		var q := PhysicsRayQueryParameters2D.create(_da, _a, 1)
		var colpo := get_world_2d().direct_space_state.intersect_ray(q)
		var fine := _a
		if colpo:
			fine = colpo["position"]
		_fine = fine
		if attivo:
			var p := n.global_position + Vector2(0, -20)
			var vicino := Geometry2D.get_closest_point_to_segment(p, _da, fine)
			if vicino.distance_to(p) < 22.0:
				n.ferisci(30.0, vicino)
		queue_redraw()

	var _fine := Vector2.ZERO

	func _draw() -> void:
		if not (_carica or attivo):
			return
		var da := to_local(_da)
		var a := to_local(_fine)
		if _carica:
			var k := 0.5 + 0.5 * sin(_t * 30.0)
			draw_line(da, a, Color(1.0, 0.7, 0.9, 0.25 + 0.2 * k), 1.0)
			draw_circle(da, 10.0 + 8.0 * boss._t, Color(1.0, 0.85, 0.95, 0.5))
		else:
			var tremo := 1.0 + 0.2 * sin(_t * 50.0)
			draw_line(da, a, Color(1.0, 0.35, 0.7, 0.5), 26.0 * tremo)
			draw_line(da, a, Color(1.0, 0.8, 0.92, 0.9), 14.0 * tremo)
			draw_line(da, a, Color(1, 1, 1), 5.0)
			draw_circle(a, 18.0 * tremo, Color(1.0, 0.85, 0.95, 0.8))
			draw_circle(da, 20.0, Color(1, 1, 1, 0.9))


## Rende leggibili i punti deboli: un anello che pulsa sulla lente scoperta o sul corpo
## vulnerabile, e una scintilla grigia quando un colpo viene parato.
class Segnale extends Node2D:
	var boss: Node2D
	var _t := 0.0
	var _parate: Array = []  # [posizione globale, tempo]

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
		if boss.lente_aperta or boss.stato == "appiglio":
			var c := to_local(boss.lente_globale())
			var r: float = 26.0 * boss._scala
			var forte: bool = boss.stato in ["fragile", "appiglio"]
			var col := Color(1.0, 0.85, 0.35) if not forte else Color(1.0, 0.45, 0.3)
			draw_arc(c, r + 4.0 * k, 0, TAU, 32, Color(col, 0.55 + 0.35 * k), 2.5)
			draw_arc(c, r + 10.0 + 6.0 * k, 0, TAU, 32, Color(col, 0.25 * (1.0 - k)), 1.5)
		if boss.corpo_vulnerabile:
			var c := to_local(boss._corpo.global_position)
			draw_arc(c, 60.0 + 6.0 * k, 0, TAU, 40, Color(1.0, 0.85, 0.35, 0.35 + 0.3 * k), 3.0)
		for q in _parate:
			var p := to_local(q[0])
			var a: float = 1.0 - q[1] / 0.25
			for i in 4:
				var d: Vector2 = Vector2.RIGHT.rotated(i * PI / 2 + PI / 4) * (6.0 + 20.0 * float(q[1]))
				draw_line(p + d * 0.5, p + d, Color(0.75, 0.8, 0.9, a), 1.5)
