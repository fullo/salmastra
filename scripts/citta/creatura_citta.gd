extends Area2D
## Nemici del bioma E (la città riemersa). Sprite in assets/e_1_citta/nemici (manifesto animazioni.json, strisce
## rivolte a sinistra). Stessa interfaccia delle altre creature: gruppi "bersaglio" e "creatura", colpisci(),
## urto(), attivo, specie, danno_contatto, premio. I leggeri (`leggero`) li attira la Calamita.
##   Piccione d'ottone: a molla. Fermo sul suo appoggio finché Nives non si avvicina, poi vola avanti e indietro
##     sopra di lei; quando le è sopra si ferma un attimo (la chiave gira: preavviso) e lascia cadere il bullone.
##   Topo caldaia: corre; davanti a Nives si ferma e si gonfia (preavviso), poi soffia un getto di vapore che
##     spinge e scotta. Mentre è gonfio i colpi gli fanno il doppio; scoppiando ferisce le creature vicine.
##   Ragno rammendatore: appeso al soffitto, scende dal cavo quando Nives passa o un nemico è ferito. A terra
##     raggiunge i nemici feriti e li ripara; se non ce ne sono si avvicina a Nives.
##   Gargolla: statua di pietra (para tutto) finché Nives non è vicina; trema, si sveglia e sputa un getto di
##     sabbia davanti a sé. Dopo due getti balza verso Nives.

const U := 29.0
const CARTELLA := "res://assets/e_1_citta/nemici/"
const Proiettile := preload("res://scripts/proiettile_nemico.gd")
static var _manifesto := {}
static var _cache := {}

@export var specie := "topo"
var vita := 4
var vita_max := 4
var attivo := true
var leggero := false
var danno_contatto := 12.0
var premio := ""
var verso := -1  # -1 guarda a sinistra (come le tavole), 1 a destra
var raggio_pascolo := 4.0  # topo e gargolla: quanto si allontanano dal punto di partenza (unità)
var ferma := false  # gargolla: resta sul suo cornicione, non balza

var _sprite: AnimatedSprite2D
var _forma: CollisionShape2D
var _stato := ""
var _attesa := 0.0
var _ricarica := 0.0
var _t := 0.0
var _vel := Vector2.ZERO
var _origine := Vector2.ZERO
var _nives: Node2D
var _bullone: Sprite2D
var _getto := 0.0  # lunghezza del getto in corso, in pixel (topo e gargolla)
var _preso := false
var _volte := 0
var _tex_getto: Texture2D
var _cavo := 0.0  # ragno: lunghezza del cavo
var _malato: Node2D  # ragno: chi sta riparando

const VITA := {"piccione": 3, "topo": 6, "ragno": 4, "gargolla": 9}
const PUNTI := {"piccione": 200, "topo": 250, "ragno": 300, "gargolla": 400}
const DANNO := {"piccione": 8.0, "topo": 10.0, "ragno": 10.0, "gargolla": 14.0}
const FORMA := {"piccione": Vector2(32, 24), "topo": Vector2(40, 28), "ragno": Vector2(38, 26), "gargolla": Vector2(50, 40)}
const GETTO := {"topo": 2.9 * U, "gargolla": 4.6 * U}
const BOCCA := {"topo": Vector2(22, -15), "gargolla": Vector2(26, -29)}


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("creatura")
	LuceMostri.accendi(self, specie)
	add_to_group("creatura_citta")
	collision_layer = 4
	collision_mask = 2
	vita_max = Partita.vita_mostro(VITA[specie])
	vita = vita_max
	leggero = specie in ["piccione", "ragno"]
	danno_contatto = DANNO[specie]
	_origine = position
	_sprite = AnimatedSprite2D.new()
	_sprite.speed_scale = Partita.ritmo
	_sprite.sprite_frames = fotogrammi(specie)
	_sprite.offset.y = -float(_carica()[specie]["frame_h"]) * 0.5 + 1.0  # ruota sui piedi
	add_child(_sprite)
	Passo.lega(_sprite, specie)
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = FORMA[specie]
	_forma.shape = r
	_forma.position.y = -r.size.y * 0.5
	add_child(_forma)
	Sagoma.segui(self)
	_t = randf() * 4.0
	match specie:
		"piccione":
			_bullone = Sprite2D.new()
			_bullone.texture = load(CARTELLA + "bullone.png")
			_bullone.position.y = 3
			_bullone.visible = false
			add_child(_bullone)
			_anima("ferma")
		"topo":
			_anima("corre")
		"ragno":
			_anima("scende")
			_stato = "attesa"
			_sprite.offset.y = float(_carica()["ragno"]["frame_h"]) * 0.5 - 6.0
			_forma.position.y = 20.0
		"gargolla":
			_tex_getto = load(CARTELLA + "getto.png")
			_anima("statua")
	_gira()


static func _carica() -> Dictionary:
	if _manifesto.is_empty():
		_manifesto = JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + "animazioni.json"))
	return _manifesto


static func fotogrammi(nome: String) -> SpriteFrames:
	if _cache.has(nome):
		return _cache[nome]
	var d: Dictionary = _carica()[nome]
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim in d["animations"]:
		var a: Dictionary = d["animations"][anim]
		var tex: Texture2D = load(CARTELLA + a["file"])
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


func stato() -> String:
	return _stato


func _anima(nome: String) -> void:
	_stato = nome
	_sprite.play(nome)


func _finita() -> bool:
	return not _sprite.is_playing()


func _gira() -> void:
	_sprite.flip_h = verso > 0


func _verso_nives() -> void:
	verso = 1 if _nives.global_position.x > global_position.x else -1
	_gira()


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
	# fuori schermo dorme, così i livelli lunghi restano leggeri
	if absf(_nives.global_position.x - global_position.x) > 26.0 * U:
		return
	call("_" + specie, delta)
	if monitoring and _stato != "statua":
		for b in get_overlapping_bodies():
			if Sagoma.tocca(self, b):
				_su_corpo(b)


# --- Terreno ------------------------------------------------------------------------

func _raggio(da: Vector2, a: Vector2) -> Dictionary:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(da, a, 1))


## Un passo di dx pixel seguendo il terreno; ritorna false davanti a un muro o a un orlo.
func _passo(dx: float) -> bool:
	if dx == 0.0:
		return true
	var lato := signf(dx)
	var y := global_position.y
	if not _raggio(Vector2(global_position.x, y - 0.7 * U), Vector2(global_position.x + lato * 0.9 * U, y - 0.7 * U)).is_empty():
		return false
	var nx := global_position.x + dx
	var s := _raggio(Vector2(nx + lato * 0.6 * U, y - 0.9 * U), Vector2(nx + lato * 0.6 * U, y + 1.2 * U))
	var qui := _raggio(Vector2(nx, y - 0.9 * U), Vector2(nx, y + 1.2 * U))
	if s.is_empty() or qui.is_empty():
		return false
	global_position = Vector2(nx, qui["position"].y)
	var n: Vector2 = qui["normal"]
	_sprite.rotation = lerp_angle(_sprite.rotation, atan2(n.x, -n.y), 0.2)
	return true


func _pascola(delta: float, velocita: float) -> void:
	var fuori := (global_position.x - _origine.x) * verso > raggio_pascolo * U
	if fuori or not _passo(verso * velocita * U * delta):
		verso = -verso
		_gira()


func _cade_o_poggia(delta: float) -> bool:
	if not _raggio(global_position + Vector2(0, -12), global_position + Vector2(0, 5)).is_empty():
		return false
	_vola(Vector2(0, _vel.y), delta)
	return true


## Moto balistico: ritorna true quando atterra.
func _vola(v: Vector2, delta: float, gravita := 30.0) -> bool:
	_vel = v
	_vel.y = minf(_vel.y + gravita * U * delta, 20.0 * U)
	var passo := _vel * delta
	if _vel.x != 0.0 and not _raggio(global_position + Vector2(0, -16), global_position + Vector2(signf(_vel.x) * 20.0 + passo.x, -16)).is_empty():
		passo.x = 0.0
		_vel.x = 0.0
	if _vel.y < 0.0 and not _raggio(global_position + Vector2(0, -20), global_position + Vector2(0, -30 + passo.y)).is_empty():
		_vel.y = 0.0
		passo.y = 0.0
	if _vel.y > 0.0:
		var s := _raggio(global_position + Vector2(passo.x, -14), global_position + passo + Vector2(0, 2))
		if not s.is_empty():
			global_position = Vector2(global_position.x + passo.x, s["position"].y)
			_vel = Vector2.ZERO
			return true
	global_position += passo
	if global_position.y > _origine.y + 30.0 * U:
		queue_free()
	return false


# --- Piccione d'ottone ------------------------------------------------------------------

func _piccione(delta: float) -> void:
	var d := _nives.global_position - global_position
	_bullone.visible = _stato == "vola" and _ricarica <= 0.0
	match _stato:
		"ferma":
			_bullone.visible = false
			if absf(d.x) < 7.5 * U and absf(d.y) < 9.0 * U:
				_verso_nives()
				_anima("vola")
				_vel = Vector2(0, -3.0 * U)
				_ricarica = 0.4
				Suoni.suona("piccione", -10.0)
		"vola", "mira":
			# avanti e indietro sopra Nives, tre unità e mezza sopra la sua testa
			var quota := _nives.global_position.y - 5.4 * U + sin(_t * 3.0) * 0.3 * U
			if d.x * verso < -4.5 * U:
				_verso_nives()
			var passa := 0.0 if _stato == "mira" else verso * 4.6 * U
			_vel.x = lerpf(_vel.x, passa, delta * (9.0 if _stato == "mira" else 3.0))
			_vel.y = lerpf(_vel.y, clampf((quota - global_position.y) * 2.0, -4.0 * U, 4.0 * U), delta * 4.0)
			if _vel.x != 0.0 and not _raggio(global_position + Vector2(0, -12), global_position + Vector2(signf(_vel.x) * 24.0, -12)).is_empty():
				verso = -verso
				_gira()
				_vel.x = verso * 2.0 * U
			if _vel.y < 0.0 and not _raggio(global_position + Vector2(0, -12), global_position + Vector2(0, -30)).is_empty():
				_vel.y = 0.0
			global_position += _vel * delta
			if _stato == "vola" and _ricarica <= 0.0 and absf(d.x) < 1.3 * U and d.y > 2.0 * U:
				_stato = "mira"
				_attesa = 0.38
				Suoni.suona("carica_molla", -8.0)
			elif _stato == "mira":
				_bullone.visible = true
				_bullone.position = Vector2(roundf(sin(_t * 60.0) * 1.5), 3)
				if _attesa <= 0.0:
					_lascia()


func _lascia() -> void:
	_stato = "vola"
	_ricarica = 2.4
	var p := Proiettile.new()
	p.aspetto = "bullone"
	p.velocita = Vector2(0, 1.5 * U)
	p.gravita = 22.0 * U
	p.danno = 10.0
	p.position = position + Vector2(0, 8)
	get_parent().add_child(p)
	Suoni.suona("piccione", -12.0, 1.3)


# --- Topo caldaia -------------------------------------------------------------------------

func _topo(delta: float) -> void:
	if _cade_o_poggia(delta):
		return
	var d := _nives.global_position - global_position
	match _stato:
		"corre":
			_pascola(delta, 2.6)
			if _ricarica <= 0.0 and absf(d.x) < 5.0 * U and absf(d.y) < 2.4 * U:
				_verso_nives()
				_anima("gonfia")
				_attesa = 0.95
				Suoni.suona("caldaia", -8.0)
		"gonfia":
			_sprite.position.x = roundf(sin(_t * 45.0) * 1.2) if _attesa < 0.45 else 0.0
			if _attesa <= 0.0:
				_sprite.position.x = 0.0
				_anima("soffia")
				_attesa = 0.75
				_preso = false
				Suoni.suona("vapore", -5.0)
				_nuvola()
		"soffia":
			_getto = GETTO["topo"] * clampf((0.75 - _attesa) / 0.2, 0.0, 1.0)
			_soffia(9.0, 9.0 * U)
			if _attesa <= 0.0:
				_getto = 0.0
				_anima("corre")
				_ricarica = 1.6
		"colpito":
			if _finita():
				_anima("corre")


func _nuvola() -> void:
	for i in 3:
		var s := AnimatedSprite2D.new()
		s.speed_scale = Partita.ritmo
		s.sprite_frames = fotogrammi("vapore")
		s.flip_h = verso < 0
		s.position = Vector2(verso * (BOCCA["topo"].x + 30.0 + i * 9.0), BOCCA["topo"].y - 6.0)
		s.scale = Vector2.ONE * (0.75 + 0.15 * i)
		s.z_index = 1
		s.visible = false
		add_child(s)
		var t := s.create_tween()
		t.tween_interval(0.14 * i)
		t.tween_callback(func():
			s.visible = true
			s.play("nuvola"))
		t.tween_interval(0.55)
		t.tween_callback(s.queue_free)


## Il getto davanti alla bocca: ferisce una volta sola e spinge. A sfera spinge soltanto.
func _soffia(danno: float, spinta: float) -> void:
	if _getto <= 0.0:
		return
	var da := global_position + Vector2(BOCCA[specie].x * verso, BOCCA[specie].y)
	var x := (_nives.global_position.x - da.x) * verso
	var alta := 32.0 if _nives.raccolta or _nives.accovacciata else 56.0
	if x < -6.0 or x > _getto + 8.0 or da.y - 9.0 > _nives.global_position.y or da.y + 9.0 < _nives.global_position.y - alta:
		return
	if _nives.raccolta:
		_nives.velocita_rotola = verso * maxf(absf(_nives.velocita_rotola), spinta) if _nives.velocita_rotola * verso >= 0.0 else _nives.velocita_rotola + verso * spinta * 0.12
	elif not _preso:
		_preso = true
		_nives.ferisci(danno, global_position)


# --- Ragno rammendatore ----------------------------------------------------------------------

func _ferito_vicino(entro: float) -> Node2D:
	var meglio: Node2D = null
	for c: Node2D in get_tree().get_nodes_in_group("creatura"):
		if c == self or not c.get("attivo") or c.get("vita_max") == null or c.vita >= c.vita_max or c.get("specie") == "ragno":
			continue
		var d := c.global_position.distance_to(global_position)
		if d < entro:
			entro = d
			meglio = c
	return meglio


func _ragno(delta: float) -> void:
	var d := _nives.global_position - global_position
	match _stato:
		"attesa":
			if absf(d.x) < 5.0 * U and d.y > 0.0 and d.y < 12.0 * U or _ferito_vicino(8.0 * U) != null:
				_stato = "scende"
				Suoni.suona("ragno", -9.0)
		"scende":
			var passo := 4.5 * U * delta
			_cavo += passo
			global_position.y += passo
			if not _raggio(global_position, global_position + Vector2(0, 38.0)).is_empty():
				global_position.y = _raggio(global_position, global_position + Vector2(0, 38.0))["position"].y
				_cavo = 0.0
				_sprite.offset.y = -float(_carica()["ragno"]["frame_h"]) * 0.5 + 1.0
				_forma.position.y = -FORMA["ragno"].y * 0.5
				_origine = position
				_anima("cammina")
			elif _cavo > 20.0 * U:
				queue_free()
			queue_redraw()
		"cammina":
			if _cade_o_poggia(delta):
				return
			_malato = _ferito_vicino(8.0 * U)
			var meta := _malato if _malato else _nives
			var dx := meta.global_position.x - global_position.x
			if _malato and absf(dx) < 1.5 * U and absf(meta.global_position.y - global_position.y) < 2.0 * U:
				verso = 1 if dx > 0.0 else -1
				_gira()
				_anima("ripara")
				_attesa = 0.7
			elif absf(dx) > 0.7 * U and (_malato or absf(dx) < 9.0 * U):
				verso = 1 if dx > 0.0 else -1
				_gira()
				_passo(verso * (3.0 if _malato else 1.9) * U * delta)
		"ripara":
			if not is_instance_valid(_malato) or not _malato.attivo or _malato.vita >= _malato.vita_max or absf(_malato.global_position.x - global_position.x) > 2.2 * U:
				_anima("cammina")
			elif _attesa <= 0.0:
				_attesa = 0.7
				_malato.vita = mini(_malato.vita + 2, _malato.vita_max)
				Suoni.suona("ragno", -10.0, 1.5)
				Effetti.testo(get_parent(), _malato.global_position + Vector2(0, -44), "+", Color(1.0, 0.7, 0.4))
				Effetti.scintille(get_parent(), _malato.global_position + Vector2(0, -14), Color(1.0, 0.6, 0.3))
		"colpito":
			if _finita():
				_anima("cammina")


# --- Gargolla -------------------------------------------------------------------------------------

func _gargolla(delta: float) -> void:
	var d := _nives.global_position - global_position
	match _stato:
		"statua":
			if absf(d.x) < 5.5 * U and absf(d.y) < 3.5 * U:
				_verso_nives()
				_anima("sveglia")
				_sprite.pause()
				_attesa = 0.7
				Suoni.suona("gargolla", -7.0)
		"sveglia":
			_sprite.position.x = roundf(sin(_t * 50.0) * 1.4)
			_sprite.frame = 0 if _attesa > 0.4 else (1 if _attesa > 0.2 else 2)
			if _attesa <= 0.0:
				_sprite.position.x = 0.0
				_sputa()
		"sputa":
			var t := 0.9 - _attesa
			_sprite.frame = 1
			_getto = GETTO["gargolla"] * clampf(t / 0.18, 0.0, 1.0)
			_soffia(12.0, 11.0 * U)
			if _attesa <= 0.0:
				_getto = 0.0
				_anima("cammina")
				_ricarica = 1.3
				_volte += 1
		"cammina":
			if _cade_o_poggia(delta):
				return
			if absf(d.x) > 0.8 * U and _ricarica < 1.0:
				_verso_nives()
				if not ferma and absf(global_position.x - _origine.x + verso * 4.0) < raggio_pascolo * U:
					_passo(verso * 1.5 * U * delta)  # le zampe si fermano con lei: ci pensa Passo
			if _ricarica <= 0.0 and absf(d.x) < 7.0 * U and absf(d.y) < 4.0 * U:
				_verso_nives()
				if _volte % 3 == 2 and not ferma:
					_volte += 1
					_anima("salto")
					_sprite.pause()
					_vel = Vector2(clampf(d.x / 0.8, -6.5 * U, 6.5 * U), -11.0 * U)
					Suoni.suona("gargolla", -9.0, 1.4)
				else:
					_anima("sveglia")
					_sprite.pause()
					_attesa = 0.6
		"salto":
			_sprite.frame = 0 if _vel.y < 0.0 else 1
			if _vola(_vel, delta):
				_anima("cammina")
				_ricarica = 1.0
				Suoni.suona("colpo_a_terra", -8.0, 0.9)
				Effetti.polvere(get_parent(), global_position)
	queue_redraw()


func _sputa() -> void:
	_anima("sputa")
	_sprite.pause()
	_attesa = 0.9
	_preso = false
	Suoni.suona("sabbia", -3.0, 0.9)


func _draw() -> void:
	if specie == "ragno" and _stato in ["attesa", "scende"]:
		draw_line(Vector2(0, -_cavo), Vector2(0, 8), Color(0.2, 0.17, 0.22), 3.0)
		draw_line(Vector2(0, -_cavo), Vector2(0, 8), Color(0.45, 0.43, 0.5), 1.0)
	if specie == "gargolla" and _getto > 2.0:
		var w := _tex_getto.get_width() / 3.0
		var h := float(_tex_getto.get_height())
		var b: Vector2 = BOCCA["gargolla"]
		# disegnato verso sinistra: la punta stretta sta alla bocca
		draw_set_transform(Vector2(b.x * verso, b.y), 0.0, Vector2(-verso, 1))
		draw_texture_rect_region(_tex_getto, Rect2(-_getto, -h * 0.5, _getto, h), Rect2((int(_t * 14.0) % 3) * w, 0, w, h))
		draw_set_transform(Vector2.ZERO)


# --- Contatti e danni --------------------------------------------------------------------------

func _su_corpo(corpo: Node) -> void:
	if attivo and corpo.has_method("tocca_nemico"):
		corpo.tocca_nemico(self)


func guscio_chiuso() -> bool:
	return attivo and _stato == "statua"


func colpisci(danno: int) -> void:
	if not attivo:
		return
	if guscio_chiuso() and not DatiArmi.trapassa:
		Suoni.suona("parata", -12.0, 0.8)
		Effetti.scintille(get_parent(), global_position + Vector2(0, -24), Color(0.8, 0.78, 0.8))
		return
	_ferisci(danno * (2 if specie == "topo" and _stato == "gonfia" else 1))


## Colpo a terra e mine: svegliano anche la statua.
func urto(danno: int) -> void:
	if _stato == "statua" and _nives:
		_verso_nives()
		_anima("sveglia")
		_sprite.pause()
		_attesa = 0.5
	colpisci(danno)


func _ferisci(danno: int) -> void:
	vita -= danno
	Suoni.suona("colpo_boss", -12.0, 1.6)
	if vita <= 0:
		_abbatti()
		return
	# chi sta attaccando o è in aria non si interrompe: lampeggia soltanto
	if specie in ["topo", "ragno"] and _stato in ["corre", "cammina"]:
		_anima("colpito")
	else:
		_sprite.modulate = Color(2.0, 1.9, 1.8)
		create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)


func _abbatti() -> void:
	attivo = false
	_getto = 0.0
	if _bullone:
		_bullone.visible = false
	remove_from_group("bersaglio")
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if _nives:
		_nives.bersagli_abbattuti += 1
	Partita.punti(Partita.vale(PUNTI[specie]))
	Effetti.testo(get_parent(), global_position + Vector2(0, -40), str(Partita.vale(PUNTI[specie])))
	Suoni.suona("sgretola" if specie == "gargolla" else "ferraglia", -4.0)
	if specie == "topo":  # la caldaia scoppia e ferisce chi le sta accanto
		Suoni.suona("esplosione", -9.0, 1.3)
		for c in get_tree().get_nodes_in_group("creatura"):
			if c != self and c.has_method("colpisci") and c.global_position.distance_to(global_position) < 2.2 * U:
				c.colpisci.call_deferred(5)
	if premio != "":
		var p: Node2D = load("res://scripts/premio.gd").new()
		p.tipo = premio
		p.position = position + Vector2(0, -30)
		get_parent().add_child.call_deferred(p)
		p.lancia.call_deferred()
	_sprite.position.x = 0.0
	if specie == "ragno" and _stato in ["attesa", "scende"]:
		_sprite.offset.y = 14.0
	_anima("distruzione")
	queue_redraw()
	await _sprite.animation_finished
	queue_free()
