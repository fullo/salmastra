extends Area2D
## Creature del Bosco Pallido (bioma C, livello 2). Stessa interfaccia delle altre: gruppi
## "bersaglio" e "creatura", colpisci(), urto(), attivo, specie, danno_contatto.
##   Vescia: fungo a palla che passeggia. Colpita si ferma, si gonfia per quasi un secondo
##     (preavviso) e scoppia: ferisce chi è vicino, Nives, le altre creature e la roccia incrinata,
##     e lascia una nube di spore.
##   Larva dei fili: appesa alla volta (l'origine è il soffitto), cala fili appiccicosi. In piedi ci si
##     resta impigliati e dopo un attimo si viene feriti; a sfera o accovacciata ci si passa sotto.
##     Il soffitto va messo ALTEZZA_VOLTA unità sopra il pavimento.

const U := 29.0
const ALTEZZA_VOLTA := 3.9
const RAGGIO_SCOPPIO := 1.9 * U
const GONFIA := 0.85  # secondi dal primo colpo allo scoppio
const PRESA := 0.7  # secondi fra i fili prima di essere feriti
const VITA := {"vescia": 1, "larva": 4}
const PUNTI := {"vescia": 200, "larva": 300}
const DANNO := {"vescia": 10.0, "larva": 10.0}

@export var specie := "vescia"
var vita := 1
var vita_max := 1
var attivo := true
var danno_contatto := 10.0
var premio := ""
var boss: Node = null
var x_min := -INF  # vescia: dove passeggia (pixel)
var x_max := INF
var stato := ""
var verso := -1.0
var _t := 0.0
var _presa := 0.0
var _sprite: AnimatedSprite2D
var _forma: CollisionShape2D
var _fili: Area2D
var _nives: CharacterBody2D


func _ready() -> void:
	add_to_group("bersaglio")
	add_to_group("creatura")
	LuceMostri.accendi(self, specie)
	collision_layer = 4
	collision_mask = 2
	vita_max = Partita.vita_mostro(VITA[specie])
	vita = vita_max
	danno_contatto = DANNO[specie]
	Sagoma.segui(self)
	if specie == "vescia":
		_sprite = Bosco.sprite(self, "vescia", "cammina")
		_sprite.speed_scale = Partita.ritmo
		Passo.lega(_sprite, "vescia")
		_sprite.centered = false
		_sprite.offset = Vector2(-32, -49)
		_forma = Bosco.forma(self, Vector2(28, 30), Vector2(0, -15))
		_stato("cammina")
	else:
		_sprite = Bosco.sprite(self, "larva", "riposo")
		_sprite.speed_scale = Partita.ritmo
		_sprite.centered = false
		_sprite.offset = Vector2(-39, -2)
		_forma = Bosco.forma(self, Vector2(44, 24), Vector2(0, 14))
		_fili = Area2D.new()
		_fili.collision_layer = 0
		_fili.collision_mask = 2
		Bosco.forma(_fili, Vector2(32, 38), Vector2(0, 45))
		add_child(_fili)
		add_to_group("luce")
		set_meta("raggio", 52.0)
		set_meta("intensita", 0.7)
		_stato("riposo")
		_t = randf() * 0.8


func _stato(s: String) -> void:
	stato = s
	_t = 0.0
	_sprite.play(s)


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	if not attivo:
		return
	_t += delta
	if _nives == null or not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
		if _nives == null:
			return
	if specie == "vescia":
		_vescia(delta)
	else:
		_larva(delta)
	if attivo:
		for b in get_overlapping_bodies():
			if Sagoma.tocca(self, b):
				_su_corpo(b)


# --- Vescia ------------------------------------------------------------------------

func _vescia(delta: float) -> void:
	if stato == "cammina":
		position.x += verso * 1.5 * U * delta
		if position.x < x_min:
			position.x = x_min
			verso = 1.0
		elif position.x > x_max:
			position.x = x_max
			verso = -1.0
		_sprite.flip_h = verso > 0.0
	elif stato == "gonfia":
		_sprite.position.x = roundf(sin(_t * 55.0) * _t * 1.6)
		if _t >= GONFIA:
			_scoppia()


func _scoppia() -> void:
	attivo = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	var centro := global_position + Vector2(0, -16)
	Partita.punti(Partita.vale(PUNTI[specie]))
	Effetti.testo(get_parent(), centro + Vector2(0, -20), str(Partita.vale(PUNTI[specie])))
	Effetti.scuoti(0.4)
	Suoni.suona("esplosione", -6.0, 1.4)
	Rumori.fai(global_position)
	_nives.bersagli_abbattuti += 1
	_lascia_premio()
	if (_nives.global_position + Vector2(0, -28)).distance_to(centro) < RAGGIO_SCOPPIO:
		_nives.ferisci(14.0, centro)
	for c in get_tree().get_nodes_in_group("creatura"):
		if c != self and c.attivo and c.global_position.distance_to(global_position) < RAGGIO_SCOPPIO:
			c.colpisci(4)
	for f in get_tree().get_nodes_in_group("fragile"):
		if _nives._distanza_da_blocco(f, centro) < RAGGIO_SCOPPIO:
			_nives.sfonda(f)
	if is_instance_valid(boss) and boss.has_method("spore_addosso"):
		boss.spore_addosso(centro)
	var n := Bosco.Nube.new()
	n.position = position + Vector2(0, -0.8 * U)
	n.dura = 1.8
	n.scala = 0.75
	get_parent().add_child.call_deferred(n)
	_sprite.position.x = 0.0
	_sprite.play("scoppia")
	await _sprite.animation_finished
	_sprite.play("guscio")
	var t := create_tween()
	t.tween_interval(1.2)
	t.tween_property(self, "modulate:a", 0.0, 0.5)
	t.tween_callback(queue_free)


# --- Larva dei fili ------------------------------------------------------------------

func _larva(delta: float) -> void:
	match stato:
		"riposo":
			if _t > 1.6:
				_stato("cala")
				Suoni.suona("tessitore", -18.0, 1.3)
		"cala":
			if _t > 0.6:
				_stato("fili")
		"fili":
			if _t > 2.4 and _presa <= 0.0:
				_stato("ritira")
		"ritira":
			if _t > 0.3:
				_stato("riposo")
	var presa := false
	if stato == "fili" and not _nives.raccolta and not _nives.accovacciata and _fili.overlaps_body(_nives):
		presa = true
		# impigliata: si muove a fatica finché non esce, si abbassa o abbatte la larva
		_nives.velocity.x = clampf(_nives.velocity.x, -0.8 * U, 0.8 * U)
		_nives.velocity.y = maxf(_nives.velocity.y, -3.0 * U)
	if not presa:
		_presa = 0.0
		return
	if _presa == 0.0:
		Suoni.suona("filo", -8.0, 1.2)
	_presa += delta
	if _presa > PRESA:
		_presa = 0.0
		_nives.ferisci(danno_contatto, global_position)
		_stato("ritira")


# --- Contatti e danni ------------------------------------------------------------------

func _su_corpo(corpo: Node) -> void:
	if attivo and stato != "gonfia" and corpo.has_method("tocca_nemico"):
		corpo.tocca_nemico(self)


func colpisci(danno: int) -> void:
	if not attivo:
		return
	if specie == "vescia":
		if stato != "gonfia":
			_stato("gonfia")
			Suoni.suona("gorgoglio", -4.0, 1.5)
		return
	vita -= danno
	Suoni.suona("colpo_boss", -12.0, 1.6)
	_sprite.modulate = Color(2.0, 1.9, 2.0)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)
	if vita <= 0:
		_abbatti()


func urto(danno: int) -> void:
	colpisci(danno)


func _abbatti() -> void:
	attivo = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	remove_from_group("luce")
	_nives.bersagli_abbattuti += 1
	Partita.punti(Partita.vale(PUNTI[specie]))
	Effetti.testo(get_parent(), global_position + Vector2(0, 10), str(Partita.vale(PUNTI[specie])))
	Effetti.esplosione(get_parent(), global_position + Vector2(0, 14), Color(1.0, 0.75, 0.4), 0.5)
	Suoni.suona("abbattuto")
	_lascia_premio()
	_sprite.play("distruzione")
	var t := create_tween()
	t.tween_interval(0.4)
	t.tween_property(self, "modulate:a", 0.0, 0.4)
	t.tween_callback(queue_free)


func _lascia_premio() -> void:
	if premio == "":
		return
	var p: Node2D = load("res://scripts/premio.gd").new()
	p.tipo = premio
	p.position = position + Vector2(0, -16 if specie == "vescia" else 50)
	get_parent().add_child.call_deferred(p)
	if specie == "vescia":
		p.lancia.call_deferred()
	premio = ""
