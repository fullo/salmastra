extends Area2D
## Creature della Salina, animate con le strisce di assets/a_1_salina/mostri (rivolte a sinistra).
##   Scarabeo di sale: cammina, si chiude nella corazza quando è colpito (chiuso è immune);
##     travolto rotolando o dal colpo a terra si ribalta.
##   Falena lanterna: vola lenta, attratta dalla Torcia; vicina si lancia in picchiata.
##     Se scoppia accanto a un'altra creatura la danneggia.
##   Cristallo cannoniere: torretta che mira e spara raffiche di cristalli.
##   Verme delle dune: sotto la sabbia; quando Nives passa, la sabbia si gonfia e poi morde.
##     Si colpisce solo quando è fuori.
##   Rondini di polvere: arrivano a stormi (vedi stormo.gd), passano in picchiata e se ne vanno.
##   Corazza vuota: con lo scudo para i colpi davanti e lancia onde di sale col colpo di scudo;
##     il colpo a terra o una mina vicina le strappano lo scudo (anche troppi colpi parati).
##     Nives a sfera contro lo scudo rimbalza via, senza danni per nessuno.
##     Senza scudo è più veloce, tira pugni e lancia dardi di cristallo.

const U := 29.0
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
static var _manifesto := {}
static var _cache := {}

@export var specie := "scarabeo"
var vita_max := 4
var vita := 4
var attivo := true
var sospeso := false
var ricompare := false  # solo nella zona di prova
var premio := ""  # premio lasciato quando viene abbattuto
var danno_contatto := 15.0
var stormo := false  # rondine che fa parte di un'ondata
var raggio_azione := 13.0  # in unità: oltre questa distanza da Nives la creatura aspetta
var con_scudo := true
var sentinella := false  # boss intermedio del livello 1: una Corazza gigante incrostata di sale
var nome_boss := ""
var _scudo_t := 0.0
var _evocati := false
var _ultimo_colpo := -1.0
var _ultimo_contatto := -1.0
var boss: Node = null  # falene evocate dal Paguro: senza la Torcia tornano alla sua lente

var _sprite: AnimatedSprite2D
var _passo: Passo
var _forma: CollisionShape2D
const ALTO_VERME := {"uscita": [34.0, 50.0, 60.0, 68.0, 70.0], "rientro": [62.0, 50.0, 36.0, 24.0]}  # per fotogramma
var _dati: Dictionary
var _origine := Vector2.ZERO
var _t := 0.0
var _dir := -1.0
var _stato := ""
var _attesa := 0.0
var _ricarica := 0.0
var _colpi_parati := 0
var _vel := Vector2.ZERO
var _esposto := true
var _nives: Node2D

const VITA := {"scarabeo": 3, "falena": 2, "cannoniere": 7, "verme": 9, "rondine": 1, "corazza": 16}
const PUNTI := {"scarabeo": 100, "falena": 150, "cannoniere": 400, "verme": 600, "rondine": 50, "corazza": 1500}
const DANNO := {"scarabeo": 12.0, "falena": 10.0, "cannoniere": 15.0, "verme": 25.0, "rondine": 8.0, "corazza": 20.0}
const RIPOSO := {"scarabeo": "camminata", "falena": "volo", "cannoniere": "attesa", "verme": "preavviso", "rondine": "volo", "corazza": "camminata"}


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("creatura")
	LuceMostri.accendi(self, specie)
	collision_layer = 4
	collision_mask = 2
	_dati = _carica()[specie]
	vita_max = Partita.vita_mostro(VITA.get(specie, 4))
	vita = vita_max
	danno_contatto = DANNO.get(specie, 15.0)
	if sentinella:
		vita_max = Partita.vita_mostro(100)
		vita = vita_max
		danno_contatto = 25.0
		raggio_azione = 30.0
		nome_boss = "La Sentinella di Sale"
		scale = Vector2(2.0, 2.0)
	_sprite = AnimatedSprite2D.new()
	if sentinella:
		Sagoma.appoggia(_sprite, ["camminata", "colpo_di_scudo", "pugno_a_terra"])
	_sprite.speed_scale = Partita.ritmo
	_sprite.sprite_frames = _fotogrammi(specie)
	add_child(_sprite)
	_passo = Passo.lega(_sprite, specie)
	var w: float = _dati["frame_w"]
	var h: float = _dati["frame_h"]
	var a_terra: bool = _dati["pivot"] == "bottom-center"
	_sprite.position.y = -h * 0.5 if a_terra else 0.0
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	match specie:
		"verme": r.size = Vector2(52, 70)
		"corazza": r.size = Vector2(34, 56)
		"rondine": r.size = Vector2(16, 12)
		_: r.size = Vector2(w * 0.6, h * 0.7)
	_forma.shape = r
	_forma.position.y = -r.size.y * 0.5 if a_terra else 0.0
	add_child(_forma)
	Sagoma.segui(self)
	_origine = position
	_t = randf() * 6.0
	if specie == "verme":
		_nascondi_verme(randf_range(0.2, 1.0))
	else:
		_anima(RIPOSO[specie] if specie != "corazza" else "attesa")


static func _carica() -> Dictionary:
	if _manifesto.is_empty():
		_manifesto = JSON.parse_string(FileAccess.get_file_as_string("res://assets/a_1_salina/mostri/animazioni.json"))
	return _manifesto


static func _fotogrammi(nome: String) -> SpriteFrames:
	if _cache.has(nome):
		return _cache[nome]
	var d: Dictionary = _carica()[nome]
	var sf := SpriteFrames.new()
	for anim in d["animations"]:
		var a: Dictionary = d["animations"][anim]
		var tex: Texture2D = load("res://assets/a_1_salina/mostri/" + a["file"])
		sf.add_animation(anim)
		sf.set_animation_speed(anim, a["fps"])
		sf.set_animation_loop(anim, a["loop"])
		for i in int(a["frames"]):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * d["frame_w"], 0, d["frame_w"], d["frame_h"])
			sf.add_frame(anim, at)
	_cache[nome] = sf
	return Cicli.chiudi(sf)


## La Corazza senza scudo usa la sua tavola (corazza_senza_scudo): gli stati "ns_*".
const SENZA_SCUDO := {"ns_attesa": "attesa", "ns_camminata": "camminata", "ns_pugno": "pugno_a_terra",
	"ns_colpita": "colpita", "ns_stordita": "stordita", "ns_distruzione": "distruzione"}

## La Sentinella ha le sue tavole, disegnate al doppio: lo sprite si riduce a metà
## perché il nodo è già a scala 2 (forma e colpi restano quelli della Corazza grande).
const SENTINELLA_SENZA_SCUDO := {"ns_attesa": "stordita", "ns_camminata": "camminata", "ns_pugno": "pugno_a_terra",
	"ns_colpita": "colpita", "ns_stordita": "stordita", "ns_distruzione": "distruzione"}

func _usa_tavola(tavola: String) -> void:
	if _sprite.sprite_frames == _fotogrammi(tavola):
		return
	_sprite.sprite_frames = _fotogrammi(tavola)
	_passo.chiave = tavola
	var meta := 0.5 if sentinella else 1.0
	_sprite.scale = Vector2(meta, meta)
	_sprite.position.y = -float(_carica()[tavola]["frame_h"]) * 0.5 * meta


func _anima(nome: String) -> void:
	_stato = nome
	if sentinella:
		if SENTINELLA_SENZA_SCUDO.has(nome):
			_usa_tavola("sentinella_senza_scudo")
			_sprite.play(SENTINELLA_SENZA_SCUDO[nome])
		else:
			_usa_tavola("sentinella")
			_sprite.play(nome if _sprite.sprite_frames.has_animation(nome) else "attesa")
		return
	if SENZA_SCUDO.has(nome):
		_usa_tavola("corazza_senza_scudo")
		_sprite.play(SENZA_SCUDO[nome])
		return
	if specie == "corazza":
		_usa_tavola("corazza")
	_sprite.play(nome)


func _finita() -> bool:
	return not _sprite.is_playing()


func _verso_nives() -> Vector2:
	return _nives.global_position + Vector2(0, -1.0 * U) - global_position


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_t += delta
	if not attivo:
		return
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		if _nives == null:
			return
	_ricarica -= delta
	_attesa -= delta
	var lontano := absf(_nives.global_position.x - global_position.x) > raggio_azione * U or absf(_nives.global_position.y - global_position.y) > 9.0 * U
	if lontano and not stormo:
		return
	match specie:
		"scarabeo": _scarabeo(delta)
		"falena": _falena(delta)
		"cannoniere": _cannoniere(delta)
		"verme": _verme(delta)
		"rondine": _rondine(delta)
		"corazza": _corazza(delta)
	_sprite.flip_h = _dir > 0.0
	if specie == "verme":
		_forma.position.x = _dir * 14.0
		# il riquadro cresce e cala col corpo che si vede; sotto la sabbia i colpi passano
		var alto: float = ALTO_VERME[_stato][mini(_sprite.frame, ALTO_VERME[_stato].size() - 1)] if ALTO_VERME.has(_stato) else 70.0
		(_forma.shape as RectangleShape2D).size.y = alto
		_forma.position.y = -alto * 0.5
		collision_layer = 4 if _esposto else 0
	if _esposto:
		for b in get_overlapping_bodies():
			if Sagoma.tocca(self, b):
				_su_corpo(b)


# --- Camminatori: si girano davanti ai muri e ai bordi ------------------------

func _cammina(vel: float, delta: float) -> void:
	var spazio := get_world_2d().direct_space_state
	var davanti := global_position + Vector2(_dir * 14.0, -6.0)
	var suolo := PhysicsRayQueryParameters2D.create(davanti, davanti + Vector2(0, 20), 1)
	var muro := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -12), global_position + Vector2(_dir * 20.0, -12), 1)
	if spazio.intersect_ray(suolo).is_empty() or not spazio.intersect_ray(muro).is_empty():
		_dir = -_dir
		return
	position.x += _dir * vel * delta


func _scarabeo(delta: float) -> void:
	match _stato:
		"camminata":
			_cammina(1.1 * U, delta)
			if fmod(_t, 5.0) < delta:
				_anima("attesa")
				_attesa = 1.0
		"attesa":
			if _attesa <= 0.0:
				_dir = signf(_verso_nives().x)
				_anima("camminata")
		"chiusura", "parata":
			if _finita() and _attesa <= 0.0:
				_anima("camminata")
		"ribaltato":
			if _attesa <= 0.0:
				_anima("camminata")
		"colpito":
			if _finita():
				_anima("chiusura")
				_attesa = 0.8


func _falena(delta: float) -> void:
	var fascio_acceso: bool = _nives.get("_fascio") != null and _nives._fascio.visible
	var d := _verso_nives()
	match _stato:
		"volo", "attratta":
			var meta: Vector2
			if fascio_acceso and d.length() < 11.0 * U:
				# attratta dalla luce: va verso la punta del fascio
				if _stato != "attratta":
					_anima("attratta")
				var f: Node2D = _nives._fascio
				var portata: float = f.lunghezza if boss else minf(f.lunghezza, 5.0 * U)  # quelle del Paguro vanno fino in fondo al fascio
				meta = f.global_position + Vector2.RIGHT.rotated(f.angolo) * portata - global_position
				_vel = _vel.lerp(meta.normalized() * 4.5 * U, delta * 2.0)
				_cerca_altre_creature()
				if boss and is_instance_valid(boss) and attivo and boss.lente_globale().distance_to(global_position) < 1.2 * U:
					boss.ferisci(5, "falena")
					colpisci(vita)
			elif boss and is_instance_valid(boss):
				# evocata dal Paguro: senza la luce della Torcia punta dritta su Nives
				if _stato != "attratta":
					_anima("attratta")
				meta = d
				_vel = _vel.lerp(meta.normalized() * 4.0 * U, delta * 2.0)
			else:
				if _stato != "volo":
					_anima("volo")
				meta = _origine + Vector2(sin(_t * 0.7) * 2.0 * U, sin(_t * 1.8) * 0.5 * U) - position
				_vel = _vel.lerp(meta * 1.5, delta * 2.0)
				if d.length() < 4.5 * U and _ricarica <= 0.0:
					_anima("picchiata")
					_vel = d.normalized() * 9.0 * U
					_ricarica = 3.0
			position += _vel * delta if boss else Volo.passo(self, _vel * delta, Vector2(10, 10))
			_dir = signf(_vel.x) if absf(_vel.x) > 2.0 else _dir
		"picchiata":
			position += _vel * delta if boss else Volo.passo(self, _vel * delta, Vector2(10, 10))
			_vel *= 1.0 - delta * 1.2
			if _finita() and _vel.length() < 3.0 * U:
				_anima("volo")
		"colpita":
			if _finita():
				_anima("volo")


## Attratta dalla Torcia, la falena può scontrarsi con un'altra creatura e scoppiarle addosso.
func _cerca_altre_creature() -> void:
	for c in get_tree().get_nodes_in_group("creatura"):
		if c != self and c.attivo and c.specie != "falena" and c.global_position.distance_to(global_position) < 1.2 * U:
			colpisci(vita)
			return


func _cannoniere(_delta: float) -> void:
	var d := _verso_nives()
	_dir = 1.0 if d.x > 0.0 else -1.0
	match _stato:
		"attesa":
			if _ricarica <= 0.0 and d.length() < 12.0 * U:
				_anima("mira")
				_sprite.pause()
				_attesa = 0.6
		"mira":
			# il fotogramma della mira segue l'altezza di Nives (da orizzontale a quasi verticale)
			var alto := clampf(-d.y / maxf(absf(d.x), 1.0), 0.0, 2.0)
			_sprite.frame = int(roundf(alto * 2.0))
			if _attesa <= 0.0:
				_anima("raffica")
				_attesa = 0.0
				_spari = 0
		"raffica":
			if _sprite.frame >= 1 + _spari * 2 and _spari < 3:
				_spari += 1
				var p := ProiettileNemico.new()
				p.aspetto = "cristallo"
				p.velocita = d.normalized() * 9.0 * U
				p.danno = 12.0
				p.position = position + Vector2(_dir * 22.0, -26.0)
				get_parent().add_child(p)
			if _finita():
				_anima("attesa")
				_ricarica = 2.2
		"colpito":
			if _finita():
				_anima("attesa")

var _spari := 0


func _nascondi_verme(pausa: float) -> void:
	_stato = "sotto"
	_esposto = false
	_sprite.visible = false
	_attesa = pausa


func _verme(_delta: float) -> void:
	var dx := _nives.global_position.x - global_position.x
	match _stato:
		"sotto":
			if _attesa <= 0.0 and absf(dx) < 4.5 * U and absf(_nives.global_position.y - global_position.y) < 2.0 * U:
				_sprite.visible = true
				_dir = signf(dx) if dx != 0.0 else _dir
				_anima("preavviso")
				Suoni.suona("sabbia", -4.0)
		"preavviso":
			# il rigonfiamento della sabbia segue i passi di Nives (se lei si ferma, si ferma anche lui),
			# ma non si allontana troppo dalla tana
			var meta := clampf(_nives.global_position.x, _origine.x - 3.0 * U, _origine.x + 3.0 * U)
			if absf(_nives.velocity.x) > 0.5 * U:
				position.x = move_toward(position.x, meta, 5.0 * U * Partita.passo(get_physics_process_delta_time()))
			if _finita():
				_esposto = true
				_anima("uscita")
				Suoni.suona("morso")
		"uscita":
			if _finita():
				_anima("morso")
		"morso", "colpito":
			if _finita():
				_anima("rientro")
		"rientro":
			if _sprite.frame >= 2:
				_esposto = false
			if _finita():
				_nascondi_verme(1.6)


func _rondine(delta: float) -> void:
	if not stormo:
		# rondine solitaria (zona di prova): gira intorno al suo punto
		position = _origine + Vector2(sin(_t * 1.3) * 3.0 * U, sin(_t * 2.6) * 0.6 * U)
		_dir = signf(cos(_t * 1.3)) if cos(_t * 1.3) != 0.0 else _dir
		return
	var d := _verso_nives()
	match _stato:
		"volo":
			# avanza verso Nives ondeggiando; vicina, si lancia
			var meta := Vector2(signf(d.x) * 7.0 * U, d.y - 2.0 * U + sin(_t * 4.0) * 0.8 * U)
			_vel = _vel.lerp(meta, delta * 1.5)
			if absf(d.x) < 4.0 * U and _ricarica <= 0.0:
				_anima("picchiata")
				_vel = d.normalized() * 11.0 * U
				_ricarica = 99.0
		"picchiata":
			if _finita():
				_anima("virata")
		"virata":
			_vel = _vel.lerp(Vector2(_vel.x, -5.0 * U), delta * 2.0)
	position += _vel * delta
	_dir = signf(_vel.x) if absf(_vel.x) > 2.0 else _dir
	if d.length() > 26.0 * U:
		queue_free()


func _corazza(delta: float) -> void:
	var d := _verso_nives()
	if _stato in ["camminata", "attesa", "ns_camminata", "ns_attesa"]:
		_dir = 1.0 if d.x > 0.0 else -1.0
	if con_scudo:
		match _stato:
			"attesa", "camminata":
				if absf(d.x) < 2.6 * U or (_ricarica <= 0.0 and absf(d.x) < 10.0 * U):
					_anima("colpo_di_scudo")
					_spari = 0
				elif absf(d.x) > 1.5 * U:
					if _stato != "camminata":
						_anima("camminata")
					_cammina(0.7 * U, delta)
			"colpo_di_scudo":
				if _sprite.frame >= 3 and _spari == 0:
					_spari = 1
					var o := ProiettileNemico.new()
					o.aspetto = "onda"
					o.raso_terra = true
					o.velocita = Vector2(_dir * 8.0 * U, 0)
					o.danno = 18.0
					o.durata = 2.2
					o.position = position + Vector2(_dir * 30.0 * scale.x, 0)
					o.scale = scale
					get_parent().add_child(o)
					Effetti.scuoti(0.3)
				if _finita():
					_anima("attesa")
					_ricarica = 3.0
			"parata":
				if _finita():
					_anima("camminata")
			"scudo_strappato":
				if _finita():
					con_scudo = false
					_anima("ns_stordita")
					_attesa = 3.0 if sentinella else 1.5
					_scudo_t = 7.0
	else:
		# la Sentinella ricompone lo scudo col sale dopo qualche secondo
		_scudo_t -= delta
		if sentinella and _scudo_t <= 0.0 and _stato in ["ns_attesa", "ns_camminata"]:
			con_scudo = true
			_colpi_parati = 0
			_anima("attesa")
			Suoni.suona("scudo", -6.0, 0.7)
			Effetti.testo(get_parent(), global_position + Vector2(0, -130), "Lo scudo si ricompone")
			return
		match _stato:
			"ns_attesa", "ns_stordita":
				if _attesa <= 0.0:
					_anima("ns_camminata")
			"ns_camminata":
				if absf(d.x) < 2.6 * U:
					_anima("ns_pugno")
					_spari = 0
				elif _ricarica <= 0.0 and absf(d.x) < 9.0 * U:
					_lancia_dardo(d)
					_ricarica = 2.4
				else:
					_cammina(1.5 * U, delta)
			"ns_pugno":
				if _sprite.frame == 3 and _spari == 0:
					_spari = 1
					var o := ProiettileNemico.new()
					o.aspetto = "onda"
					o.raso_terra = true
					o.velocita = Vector2(_dir * 7.0 * U, 0)
					o.danno = 15.0
					o.durata = 1.0
					o.position = position + Vector2(_dir * 20.0 * scale.x, 0)
					o.scale = scale
					get_parent().add_child(o)
					Effetti.scuoti(0.3)
				if _finita():
					_anima("ns_attesa")
					_attesa = 0.5
			"ns_colpita":
				if _finita():
					_anima("ns_camminata")


func _lancia_dardo(d: Vector2) -> void:
	for i in 3:
		var p := ProiettileNemico.new()
		p.aspetto = "dardo"
		p.velocita = d.normalized().rotated(deg_to_rad((i - 1) * 12.0)) * 10.0 * U
		p.danno = 14.0
		p.position = position + Vector2(_dir * 10.0, -36.0) * scale.x
		get_parent().add_child(p)


# --- Contatti e danni ------------------------------------------------------------

func _su_corpo(corpo: Node) -> void:
	if sentinella and corpo.get("raccolta") and not para_la_sfera():
		# la sfera che le rimbalza addosso conta al più un colpo ogni 0,7 s
		if _t - _ultimo_contatto < 0.7:
			return
		_ultimo_contatto = _t
	if attivo and _esposto and corpo.has_method("tocca_nemico"):
		corpo.tocca_nemico(self)


## Da che lato arriva il colpo? Si usa la posizione di Nives (i colpi partono da lei).
func _da_davanti() -> bool:
	if _nives == null:
		return true
	return signf(_nives.global_position.x - global_position.x) == _dir


## Riparato dietro lo scudo o nella corazza: vedi DatiArmi.CONTRO.
func guscio_chiuso() -> bool:
	if not attivo or not _esposto:
		return false
	if specie == "scarabeo":
		return _stato in ["chiusura", "parata"]
	return specie == "corazza" and con_scudo and _stato != "scudo_strappato" and _da_davanti()


## La sfera di Nives che arriva contro lo scudo rimbalza via: vedi Giocatrice.tocca_nemico().
func para_la_sfera() -> bool:
	return specie == "corazza" and guscio_chiuso()


func colpisci(danno: int) -> void:
	if not attivo or not _esposto:
		return
	if sentinella:
		# un colpo ogni 0,08 s: la Rosa al massimo non la scioglie in un attimo
		if _t - _ultimo_colpo < 0.08:
			return
		_ultimo_colpo = _t
	match specie:
		"scarabeo":
			if guscio_chiuso() and not DatiArmi.trapassa:
				# il guscio chiuso para, ma sotto i colpi si incrina e lo scarabeo si ribalta
				_colpi_parati += 1
				Suoni.suona("parata", -4.0)
				if _colpi_parati >= 5:
					_colpi_parati = 0
					_anima("ribaltato")
					_attesa = 1.5
				else:
					_anima("parata")
				return
		"corazza":
			if guscio_chiuso() and not DatiArmi.trapassa:
				_colpi_parati += 1
				Suoni.suona("parata", -4.0)
				if _colpi_parati >= 30 and not sentinella:
					_strappa_scudo()
				elif _stato != "colpo_di_scudo":
					_anima("parata")
				return
	vita -= danno
	Suoni.suona("colpo_boss", -12.0, 1.6)
	if sentinella and not _evocati and vita < vita_max / 2:
		# a metà energia chiama due scarabei di sale dai lati
		_evocati = true
		for lato in [-1.0, 1.0]:
			var sc: Node2D = get_script().new()
			sc.specie = "scarabeo"
			sc.position = position + Vector2(lato * 7.0 * U, 0)
			get_parent().add_child.call_deferred(sc)
	_lampeggia()
	if vita <= 0:
		_abbatti()
		return
	match specie:
		"scarabeo":
			_anima("colpito")
		"falena":
			_anima("colpita")
		"cannoniere":
			if _stato == "attesa":
				_anima("colpito")
		"verme":
			if _stato == "morso":
				_anima("colpito")
		"corazza":
			if not con_scudo and _stato != "ns_pugno" and not sentinella:
				_anima("ns_colpita")  # la Sentinella non si ferma sotto i colpi, lampeggia soltanto


## Colpo a terra e mine: ribaltano lo scarabeo e strappano lo scudo alla Corazza.
func urto(danno: int) -> void:
	if not attivo:
		return
	if specie == "corazza" and con_scudo:
		_strappa_scudo()
		return
	if specie == "scarabeo":
		_anima("ribaltato")
		_attesa = 2.0
		vita -= danno
		if vita <= 0:
			_abbatti()
		return
	colpisci(danno)


func _strappa_scudo() -> void:
	if _stato == "scudo_strappato":
		return
	_anima("scudo_strappato")
	Suoni.suona("scudo")
	Effetti.scuoti(0.4)
	Effetti.testo(get_parent(), global_position + Vector2(0, -70), "Scudo strappato!")


func _lampeggia() -> void:
	_sprite.modulate = Color(2.2, 2.0, 2.0)
	var tw := create_tween()
	tw.tween_property(_sprite, "modulate", Color.WHITE, 0.12)


func _abbatti() -> void:
	attivo = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if _nives:
		_nives.bersagli_abbattuti += 1
	Partita.punti(Partita.vale(PUNTI.get(specie, 100)))
	Effetti.testo(get_parent(), global_position + Vector2(0, -20), str(Partita.vale(PUNTI.get(specie, 100))))
	Suoni.suona("abbattuto")
	if specie == "falena":
		# scoppio di luce: ferisce le creature vicine
		for c in get_tree().get_nodes_in_group("creatura"):
			if c != self and c.attivo and c.global_position.distance_to(global_position) < 1.8 * U:
				c.colpisci(4)
	if premio != "":
		var p: Node2D = load("res://scripts/premio.gd").new()
		p.tipo = premio
		p.position = position + Vector2(0, -16)
		get_parent().add_child.call_deferred(p)
		p.lancia.call_deferred()
		premio = ""
	_sprite.visible = true
	_sprite.modulate = Color.WHITE
	var fine := {"scarabeo": "distruzione", "falena": "scoppio", "cannoniere": "distruzione", "verme": "distruzione", "rondine": "distruzione", "corazza": "ns_distruzione"}
	_anima(fine[specie])
	await _sprite.animation_finished
	visible = false
	if not ricompare:
		queue_free()
		return
	await get_tree().create_timer(3.0).timeout
	vita = vita_max
	con_scudo = true
	_colpi_parati = 0
	position = _origine
	attivo = true
	visible = true
	monitoring = true
	monitorable = true
	if specie == "verme":
		_nascondi_verme(1.0)
	else:
		_anima(RIPOSO[specie])
