extends Node
## Il vento del deserto di vetro: raffiche a intervalli. Prima un avviso (le bandiere si alzano, le prime
## strisce di sabbia corrono basse), poi il soffio, poi la calma.
##   Pericolo: sul vetro lucido e in aria la raffica trascina; sulla sabbia opaca quasi non si sente.
##   Vantaggio: col vento alle spalle si corre, si rotola e si salta più lontano.
## Soffia solo nelle `zone`; dietro le onde di vetro (`ripari`) no. Gli altri lo leggono dal gruppo
## "raffiche": vento_in(punto), intensita, avviso, verso.

const U := 29.0
const FORZA := 14.0 * U  # accelerazione, pixel/s²
const SULLA_SABBIA := 0.15  # quota che si sente in piedi sulla sabbia opaca
const SFERA_SULLA_SABBIA := 0.4
const IN_ARIA := 0.6

var livello: Node  # LivelloBase
## [x0, x1, verso] in unità; verso -1 sinistra, +1 destra, 0 = si alterna a ogni raffica.
var zone: Array = []
var ripari: Array[Rect2] = []  # in pixel
var calma := 5.0
var preavviso := 1.7
var soffio := 3.4
var spinta_extra := 0.0  # aggiunta dai boss (pixel/s²), sentita per intero ovunque
var ferme := false  # niente raffiche a intervalli (per esempio durante un boss)
var comando := 0.0  # vento comandato da un boss: forza 0..1.5 (vedi comanda())
var verso := 1.0
var intensita := 0.0  # 0..1, la forza attuale del soffio
var avviso := 0.0  # 0..1, quanto manca al soffio
var _t := 0.0
var _zona := -1
var _alterna := 1.0
var _prep := 0.0
var _prep_tot := 1.0
var _annunciata := false
var _strato: CanvasLayer
var _sabbia: CPUParticles2D
var _strisce: Array = []  # [sprite, velocità, ritardo]


func _ready() -> void:
	add_to_group("raffiche")
	_strato = CanvasLayer.new()
	_strato.layer = 3
	add_child(_strato)
	_sabbia = CPUParticles2D.new()
	_sabbia.position = Vector2(320, 190)
	_sabbia.amount = 150
	_sabbia.lifetime = 0.8
	_sabbia.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sabbia.emission_rect_extents = Vector2(420, 190)
	_sabbia.spread = 4.0
	_sabbia.gravity = Vector2.ZERO
	_sabbia.initial_velocity_min = 620.0
	_sabbia.initial_velocity_max = 950.0
	_sabbia.scale_amount_min = 1.0
	_sabbia.scale_amount_max = 2.0
	_sabbia.color = Color(0.98, 0.82, 0.6, 0.6)
	_sabbia.color_ramp = Cicli.dissolvenza()
	_sabbia.emitting = false
	_strato.add_child(_sabbia)
	for i in 8:
		var s := Sprite2D.new()
		s.texture = load("res://assets/d_1_deserto/oggetti/vento.png")
		s.hframes = 6
		s.visible = false
		_strato.add_child(s)
		_strisce.append([s, 0.0, randf() * 0.8])


## Il vento lo decide chi chiama (un boss): verso -1 o +1, forza 0..1.5 (1 = una raffica normale), senza badare
## alle zone. Con preparazione > 0 prima si alzano bandiere e strisce per quei secondi. Finisce con smetti().
func comanda(nuovo_verso: float, forza := 1.0, preparazione := 0.0) -> void:
	verso = nuovo_verso
	comando = forza
	_prep = preparazione
	_prep_tot = maxf(preparazione, 0.01)
	Suoni.suona("raffica", -8.0)


func smetti() -> void:
	comando = 0.0


## Secondi di un ciclo intero.
func ciclo() -> float:
	return calma + preavviso + soffio


func zona_in(x: float) -> int:
	for i in zone.size():
		if x >= zone[i][0] * U and x < zone[i][1] * U:
			return i
	return -1


func al_riparo(p: Vector2) -> bool:
	for r in ripari:
		if r.has_point(p):
			return true
	return false


## Qui può soffiare? (dentro una zona, o ovunque se comanda un boss)
func soffia_in(x: float) -> bool:
	return ferme or comando > 0.0 or zona_in(x) >= 0


## Accelerazione del vento in un punto, in pixel/s² (0 fuori dalle zone e dietro i ripari).
func vento_in(p: Vector2) -> float:
	if intensita <= 0.0 or not soffia_in(p.x) or al_riparo(p):
		return 0.0
	return verso * FORZA * intensita


func _physics_process(delta: float) -> void:
	var n: CharacterBody2D = livello.nives
	if n == null:
		return
	var z := zona_in(n.global_position.x)
	if z != _zona:
		_zona = z
		_t = 0.0  # entrando in una zona ventosa c'è sempre prima un po' di calma
		_annunciata = false
	var meta := 0.0
	avviso = 0.0
	if comando > 0.0:
		_prep -= delta
		if _prep > 0.0:
			avviso = 1.0 - _prep / _prep_tot
		else:
			meta = comando
	elif z >= 0 and not ferme:
		_t = fmod(_t + delta, ciclo())
		if _t < calma:
			_annunciata = false
		elif _t < calma + preavviso:
			if not _annunciata:
				_annunciata = true
				var v: float = zone[z][2]
				_alterna = -_alterna
				verso = v if v != 0.0 else _alterna
				Suoni.suona("raffica", -8.0)
			avviso = (_t - calma) / preavviso
		else:
			meta = 1.0
	intensita = move_toward(intensita, meta, delta * 2.6)
	var v := vento_in(n.global_position)
	if n.is_on_floor() and not n.sul_vetro:
		v *= SFERA_SULLA_SABBIA if n.raccolta else SULLA_SABBIA
	elif not n.is_on_floor():
		v *= IN_ARIA
	n.vento = v + spinta_extra


func _process(delta: float) -> void:
	_sabbia.emitting = intensita > 0.25
	_sabbia.direction = Vector2(verso, 0.03)
	Suoni.vento(maxf(intensita, avviso * 0.35))
	var forza := maxf(intensita, avviso * 0.55)
	for s in _strisce:
		var sp: Sprite2D = s[0]
		if not sp.visible:
			s[2] -= delta * (1.0 if forza > 0.05 else 0.0)
			if s[2] <= 0.0:
				sp.visible = true
				sp.flip_h = verso < 0.0
				sp.position = Vector2(-60.0 if verso > 0.0 else 700.0, randf_range(60, 330) if intensita > 0.2 else randf_range(240, 330))
				s[1] = verso * randf_range(520.0, 820.0) * (0.6 + 0.4 * forza)
				s[2] = randf_range(0.05, 0.7)
			continue
		sp.position.x += s[1] * delta
		sp.frame = clampi(int(forza * 5.0 + sin(sp.position.x * 0.02)), 0, 5)
		sp.modulate.a = 0.35 + 0.45 * forza
		if sp.position.x < -80.0 or sp.position.x > 720.0:
			sp.visible = false


func _exit_tree() -> void:
	Suoni.vento(0.0)
