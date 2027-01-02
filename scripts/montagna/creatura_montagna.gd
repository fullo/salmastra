extends Area2D
## Nemici comuni del bioma B (la montagna), usati da tutti i livelli del bioma.
## Sprite in assets/b_1_montagna/nemici (manifesto animazioni.json, strisce rivolte a sinistra).
## Stessa interfaccia delle altre creature: gruppi "bersaglio" e "creatura", colpisci(), urto(),
## attivo, specie, danno_contatto.
##   Ariete di sale: pascola avanti e indietro. Se vede Nives sulla sua quota raspa il terreno
##     (preavviso) e carica seguendo i pendii; si ferma sull'orlo dei baratri. Se sbatte contro
##     una parete resta stordito e prende danno doppio.
##   Riccio di pietra: cammina piano. Quando Nives è vicina si chiude a palla (para i colpi):
##     su un pendio rotola a valle sempre più veloce, in piano trema e poi si riapre stordito.
##     Il colpo a terra e le mine lo spaccano anche chiuso; Nives a sfera gli passa attraverso.
##   Gracchio dei sassi: vola alla sua quota con un sasso fra le zampe. Quando passa sopra Nives
##     lo lascia cadere (ombra a terra come preavviso), poi la attacca in picchiata e torna su a
##     prendere un altro sasso.

const U := 29.0
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
const MANIFESTO := "res://assets/b_1_montagna/nemici/animazioni.json"
static var _manifesto := {}
static var _cache := {}

@export var specie := "ariete"
var vita := 4
var vita_max := 4
var attivo := true
var danno_contatto := 12.0
var premio := ""
var boss: Node = null
var ricompare := false
var verso := -1  # -1 guarda a sinistra (come le tavole), 1 a destra
var raggio_pascolo := 3.0  # ariete e riccio: quanto si allontanano dal punto di partenza (unità)
var quota_volo := 5.0  # gracchio: altezza sul terreno di partenza (unità)

var _sprite: AnimatedSprite2D
var _forma: CollisionShape2D
var _stato := ""
var _attesa := 0.0
var _ricarica := 0.0
var _t := 0.0
var _vx := 0.0
var _vy := 0.0
const MEZZO_GRACCHIO := Vector2(14, 10)
var _origine := Vector2.ZERO
var _nives: Node2D
var _ombra := 0.0  # gracchio: tempo di preavviso del sasso

const VITA := {"ariete": 7, "riccio": 4, "gracchio": 2}
const PUNTI := {"ariete": 300, "riccio": 200, "gracchio": 150}
const DANNO := {"ariete": 16.0, "riccio": 12.0, "gracchio": 10.0}
const FORMA := {"ariete": Vector2(34, 26), "riccio": Vector2(22, 18), "gracchio": Vector2(26, 14)}


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("creatura")
	LuceMostri.accendi(self, specie)
	add_to_group("creatura_montagna")
	collision_layer = 4
	collision_mask = 2
	vita_max = Partita.vita_mostro(VITA[specie])
	vita = vita_max
	danno_contatto = DANNO[specie]
	_origine = position
	_sprite = AnimatedSprite2D.new()
	_sprite.speed_scale = Partita.ritmo
	_sprite.sprite_frames = fotogrammi(specie)
	add_child(_sprite)
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = FORMA[specie]
	_forma.shape = r
	add_child(_forma)
	Sagoma.segui(self)
	_t = randf() * 4.0
	if specie == "gracchio":
		_sprite.position = Vector2.ZERO
		position.y -= quota_volo * U
		_origine = position
		_anima("volo_sasso")
	else:
		var h: float = _carica()[specie]["frame_h"]
		_sprite.position.y = -h * 0.5
		_forma.position.y = -r.size.y * 0.5
		_anima("cammina")
		_vx = verso * _passo()
	_gira()


static func _carica() -> Dictionary:
	if _manifesto.is_empty():
		_manifesto = JSON.parse_string(FileAccess.get_file_as_string(MANIFESTO))
	return _manifesto


static func fotogrammi(nome: String) -> SpriteFrames:
	if _cache.has(nome):
		return _cache[nome]
	var d: Dictionary = _carica()[nome]
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim in d["animations"]:
		var a: Dictionary = d["animations"][anim]
		var tex: Texture2D = load("res://assets/b_1_montagna/nemici/" + a["file"])
		var fw: int = a.get("frame_w", d["frame_w"])
		var fh: int = a.get("frame_h", d["frame_h"])
		sf.add_animation(anim)
		sf.set_animation_speed(anim, a["fps"])
		sf.set_animation_loop(anim, a["loop"])
		for i in int(a["frames"]):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * fw, 0, fw, fh)
			sf.add_frame(anim, at)
	_cache[nome] = sf
	return sf


func stato() -> String:
	return _stato


func _anima(nome: String) -> void:
	_stato = nome
	if _sprite.sprite_frames.has_animation(nome):
		_sprite.play(nome)


func _finita() -> bool:
	return not _sprite.is_playing()


func _gira() -> void:
	_sprite.flip_h = verso > 0


## Le camminate delle tavole muovono le zampe quasi sul posto: a passo costante i piedi
## striscerebbero. Il corpo avanza soprattutto nei fotogrammi con meno zampe a terra
## (pesi per fotogramma, media 1) e la velocità è tarata sulla cadenza del passo.
const PESI_PASSO := {
	"ariete": [0.6, 1.2, 2.0, 1.0, 0.2, 1.0],
	"riccio": [1.3, 1.3, 0.7, 0.7, 0.7, 1.3],
}


func _passo() -> float:
	var v: float = {"ariete": 0.8, "riccio": 0.5}.get(specie, 0.0) * U
	if _sprite.animation == "cammina" and PESI_PASSO.has(specie):
		var pesi: Array = PESI_PASSO[specie]
		v *= pesi[_sprite.frame % pesi.size()]
	return v


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_t += delta
	_attesa -= delta
	_ricarica -= delta
	if not attivo:
		return
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		if _nives == null:
			return
	# fuori schermo dorme (come le altre creature), così i livelli lunghi restano leggeri
	if absf(_nives.global_position.x - global_position.x) > 26.0 * U:
		return
	match specie:
		"ariete":
			_ariete(delta)
		"riccio":
			_riccio(delta)
		"gracchio":
			_gracchio(delta)
	for b in get_overlapping_bodies():
		if Sagoma.tocca(self, b):
			_su_corpo(b)
	queue_redraw()


# --- Terreno: le creature di terra seguono il profilo (pendii compresi) ----------

func _suolo_sotto(x: float, da_y: float, fino := 1.5 * U) -> Variant:
	var spazio := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, da_y - 0.9 * U), Vector2(x, da_y + fino), 1)
	var r := spazio.intersect_ray(q)
	return r if not r.is_empty() else null


func _muro_davanti(lato: float) -> bool:
	var spazio := get_world_2d().direct_space_state
	var y := global_position.y - 0.5 * U
	var q := PhysicsRayQueryParameters2D.create(Vector2(global_position.x, y), Vector2(global_position.x + lato * 0.8 * U, y), 1)
	return not spazio.intersect_ray(q).is_empty()


## Muove la creatura di dx seguendo il terreno. Ritorna "muro", "orlo" o "" (e in quei casi non si muove).
func _cammina(dx: float, ferma_sull_orlo := true) -> String:
	if dx == 0.0:
		return ""
	var lato := signf(dx)
	if _muro_davanti(lato):
		return "muro"
	var nx := global_position.x + dx
	var s = _suolo_sotto(nx + lato * 6.0, global_position.y)
	if s == null:
		if ferma_sull_orlo:
			return "orlo"
		global_position.x = nx
		return ""
	global_position = Vector2(nx, s["position"].y)
	return ""


func _pendenza() -> float:
	var s = _suolo_sotto(global_position.x, global_position.y, 0.6 * U)
	if s == null:
		return 0.0
	return s["normal"].x  # > 0: il terreno scende verso destra


func _cade(delta: float) -> bool:
	var s = _suolo_sotto(global_position.x, global_position.y, 0.2 * U)
	if s != null:
		_vy = 0.0
		return false
	_vy = minf(_vy + 30.0 * U * delta, 18.0 * U)
	var s2 = _suolo_sotto(global_position.x, global_position.y, _vy * delta + 2.0)
	if s2 != null:
		global_position.y = s2["position"].y
		_vy = 0.0
	else:
		global_position.y += _vy * delta
	if global_position.y > _origine.y + 40.0 * U:
		queue_free()
	return true


func _vede_nives(distanza: float, dislivello: float) -> bool:
	var d := _nives.global_position - global_position
	return absf(d.x) < distanza and absf(d.y) < dislivello


func _pascola(delta: float) -> void:
	var esito := _cammina(verso * _passo() * delta)
	var fuori := (global_position.x - _origine.x) * verso > raggio_pascolo * U
	if esito != "" or fuori:
		verso = -verso
		_gira()


# --- Ariete ------------------------------------------------------------------------

func _ariete(delta: float) -> void:
	if _cade(delta):
		return
	match _stato:
		"cammina":
			_pascola(delta)
			if _ricarica <= 0.0 and _vede_nives(9.0 * U, 1.6 * U):
				verso = 1 if _nives.global_position.x > global_position.x else -1
				_gira()
				_anima("preparazione")
				_attesa = 0.7
				Suoni.suona("frenata", -6.0, 0.7)
		"preparazione":
			if _attesa <= 0.0:
				_anima("carica")
				_vx = verso * 5.0 * U
				Suoni.suona("carica", -4.0, 1.3)
		"carica":
			# in discesa prende velocità, in salita la perde
			_vx += verso * 7.0 * U * delta + _pendenza() * 14.0 * U * delta
			_vx = clampf(_vx, -11.0 * U, 11.0 * U)
			if _vx * verso < 2.0 * U:
				_vx = verso * 2.0 * U
			var esito := _cammina(_vx * delta)
			if esito == "muro":
				_anima("stordito")
				_attesa = 1.8
				Effetti.scuoti(0.25)
				Effetti.scintille(get_parent(), global_position + Vector2(verso * 14, -18), Color(0.95, 0.9, 1.0))
				Suoni.suona("schianto", -6.0)
			elif esito == "orlo" or absf(global_position.x - _origine.x) > 14.0 * U:
				_anima("cammina")
				_ricarica = 1.2
		"stordito", "colpito":
			if _stato == "colpito" and _finita():
				_anima("cammina")
			if _stato == "stordito" and _attesa <= 0.0:
				verso = -verso
				_gira()
				_anima("cammina")
				_ricarica = 1.5


# --- Riccio ------------------------------------------------------------------------

func chiuso() -> bool:
	return specie == "riccio" and _stato in ["chiusura", "palla", "rotola"]


func _riccio(delta: float) -> void:
	if _stato != "rotola" and _cade(delta):
		return
	match _stato:
		"cammina", "colpito":
			if _stato == "colpito" and not _finita():
				return
			if _stato == "colpito":
				_anima("cammina")
			_pascola(delta)
			if _ricarica <= 0.0 and _vede_nives(5.0 * U, 3.0 * U):
				_anima("chiusura")
				Suoni.suona("raccolta", -8.0, 0.8)
		"chiusura":
			if _finita():
				_anima("palla")
				_attesa = 1.1
				_vx = 0.0
		"palla":
			var p := _pendenza()
			if absf(p) > 0.15:
				_anima("rotola")
				_vx = signf(p) * 3.0 * U
			elif _attesa <= 0.0:
				_anima("apertura")
		"rotola":
			var p := _pendenza()
			_vx += p * 24.0 * U * delta
			if absf(p) < 0.1:
				_vx = move_toward(_vx, 0.0, 6.0 * U * delta)
			_vx = clampf(_vx, -12.0 * U, 12.0 * U)
			var esito := _cammina(_vx * delta, false)
			if esito == "muro" or (absf(_vx) < 0.5 * U and absf(p) < 0.1):
				_anima("apertura")
				_vx = 0.0
			elif _suolo_sotto(global_position.x, global_position.y, 0.2 * U) == null:
				_vy = minf(_vy + 30.0 * U * delta, 18.0 * U)
				var s = _suolo_sotto(global_position.x, global_position.y, _vy * delta + 2.0)
				if s != null:
					global_position.y = s["position"].y
					_vy = 0.0
				else:
					global_position.y += _vy * delta
				if global_position.y > _origine.y + 40.0 * U:
					queue_free()
			_sprite.rotation = 0.0
		"apertura":
			if _finita():
				_anima("cammina")
				_ricarica = 2.0


# --- Gracchio ----------------------------------------------------------------------

func _gracchio(delta: float) -> void:
	var d := _nives.global_position - global_position
	match _stato:
		"volo_sasso", "volo":
			# pattuglia sopra il punto di partenza, poi insegue Nives restando in quota
			var meta_x := _origine.x + sin(_t * 0.7) * 4.0 * U
			if absf(d.x) < 10.0 * U and d.y > 0.0:
				meta_x = _nives.global_position.x + _nives.velocity.x * 0.35
			var vx := clampf((meta_x - global_position.x) * 2.0, -4.0 * U, 4.0 * U)
			var su := move_toward(global_position.y, _origine.y + sin(_t * 2.2) * 4.0, 3.0 * U * delta) - global_position.y
			global_position += Volo.passo(self, Vector2(vx * delta, su), MEZZO_GRACCHIO)
			if absf(vx) > 4.0:
				verso = 1 if vx > 0 else -1
				_gira()
			if _stato == "volo_sasso" and _ricarica <= 0.0 and absf(d.x) < 1.2 * U and d.y > 1.0 * U and d.y < 12.0 * U:
				_anima("lascia")
				_ombra = 0.35
			elif _stato == "volo" and _ricarica <= 0.0:
				if absf(d.x) < 6.0 * U and d.y > 0.0 and d.y < 9.0 * U:
					_anima("picchiata")
					Suoni.suona("verso_gracchio", -6.0)
					var dir := (d + Vector2(0, -0.8 * U)).normalized()
					_vx = dir.x * 9.0 * U
					_vy = dir.y * 9.0 * U
					_attesa = 0.9
				else:
					_anima("volo_sasso")  # raccoglie un altro sasso
		"lascia":
			_ombra -= delta
			if _ombra <= 0.0 and _sprite.frame >= 1:
				var p := ProiettileNemico.new()
				p.aspetto = "sasso"
				p.velocita = Vector2(0, 1.0 * U)
				p.gravita = 22.0 * U
				p.danno = 12.0
				p.position = position + Vector2(0, 10)
				get_parent().add_child(p)
				_ombra = 99.0
			if _finita():
				_anima("verso")
		"verso":
			if _finita():
				_anima("volo")
				_ricarica = 0.8
		"picchiata":
			global_position += Volo.passo(self, Vector2(_vx, _vy) * delta, MEZZO_GRACCHIO)
			_vy -= 9.0 * U * delta  # risale in arco
			if _attesa <= 0.0:
				_anima("volo")
				_ricarica = 3.0
		"colpito":
			global_position.y = move_toward(global_position.y, _origine.y, 3.0 * U * delta)
			if _finita():
				_anima("volo")
				_ricarica = 1.0


func _draw() -> void:
	# preavviso del sasso del gracchio: un'ombra a terra sotto di lui
	if specie == "gracchio" and attivo and _stato in ["volo_sasso", "lascia"] and _nives:
		var s = _suolo_sotto(global_position.x, global_position.y, 14.0 * U)
		if s != null:
			var y: float = s["position"].y - global_position.y
			var a := 0.25 if _stato == "volo_sasso" else 0.55
			draw_circle(Vector2(0, y - 2), 6.0, Color(0.1, 0.05, 0.1, a))


# --- Contatti e danni ------------------------------------------------------------

func _su_corpo(corpo: Node) -> void:
	if attivo and corpo.has_method("tocca_nemico"):
		corpo.tocca_nemico(self)


func guscio_chiuso() -> bool:
	return attivo and chiuso()


func colpisci(danno: int) -> void:
	if not attivo:
		return
	if chiuso() and not DatiArmi.trapassa:
		Suoni.suona("parata", -6.0)
		return
	_ferisci(danno * (2 if _stato == "stordito" or (specie == "riccio" and _stato == "apertura") else 1))


## Colpo a terra e mine: spaccano anche il riccio chiuso.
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
		return
	if _stato in ["cammina", "volo", "volo_sasso", "apertura"] or (specie == "gracchio" and _stato == "picchiata"):
		_anima("colpito")


func _abbatti() -> void:
	attivo = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if _nives:
		_nives.bersagli_abbattuti += 1
	Partita.punti(Partita.vale(PUNTI[specie]))
	Effetti.testo(get_parent(), global_position + _sprite.position + Vector2(0, -20), str(Partita.vale(PUNTI[specie])))
	Suoni.suona("abbattuto")
	if premio != "":
		var p: Node2D = load("res://scripts/premio.gd").new()
		p.tipo = premio
		p.position = position + _sprite.position + Vector2(0, -16)
		get_parent().add_child.call_deferred(p)
		p.lancia.call_deferred()
		premio = ""
	_sprite.rotation = 0.0
	_anima("distruzione")
	await _sprite.animation_finished
	queue_free()
