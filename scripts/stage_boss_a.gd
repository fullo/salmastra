extends LivelloBase
## Stage del boss dell'ecosistema A (il mare prosciugato): la lanterna del faro di Salmastra.
## Dopo i livelli 1, 2 e 3 Nives entra nella lanterna, dove l'aspetta il Paguro della Lente (tre fasi).
## Coordinate in unità (U = 29 px), Y verso l'alto.

const Tempesta := preload("res://scripts/tempesta.gd")
const Paguro := preload("res://scripts/paguro.gd")

const ARENA_X0 := 714.0
const ARENA_X1 := 738.0
const ARENA_Y := 23.0

var nome_livello := "La lanterna del faro"
var tempesta: Node
var boss: Node2D
var fase_boss := 1  # fase raggiunta: dopo una vita persa il paguro riprende da qui
var combattimento := false
var vinto := false
var _cancello: StaticBody2D
var _pilastri: Array[StaticBody2D] = []
var cornicione: StaticBody2D
var corda: Node2D
var _riarmo := 0.0  # dopo una vita persa il varco si riarma solo quando Nives è tornata alla lanterna


func _costruisci() -> void:
	partenza = Vector2(700, 23)
	tratto_cartelli = 22.0
	limiti = Rect2(696 * U, -(ARENA_Y - 0.7) * U - 360, (ARENA_X1 - 696) * U, 360)
	# l'ingresso della lanterna e l'arena
	_rett(690, 21, 696, 60, "pietra")
	_rett(696, 21, ARENA_X1, 23, "pietra")
	_salvataggio(Vector2(703, 23))
	_velo(ARENA_X0, ARENA_Y)
	_cartello(698, "La porta della lanterna. Dentro, qualcosa respira.")
	cartelli[-1][2] = (ARENA_X0 - 1.0) * U  # dentro l'arena il cartello sparisce
	_rett(ARENA_X1, 21, ARENA_X1 + 12, 60, "pietra")
	# due cornicioni di pietra ai lati e una corda che pende dal centro: nella terza fase il paguro
	# salta da un cornicione all'altro appendendosi alla corda
	for lato in [-1.0, 1.0]:
		var x0: float = ARENA_X1 - 6.5 if lato > 0.0 else ARENA_X0
		var c := _piattaforma(x0, x0 + 6.5, ARENA_Y + 4.5, "pietra")
		c.z_index = -1
		c.collision_layer = 8  # solo per i piedi: spari e raggio ci passano attraverso
		if lato > 0.0:
			cornicione = c
		for x in [x0 + 1.0, x0 + 4.5]:
			var mensola := Scenario.sprite("staffa")
			mensola.position = u(x, ARENA_Y + 4.5) + Vector2(0, 34)
			mensola.flip_h = lato < 0.0
			mensola.z_index = -1
			add_child(mensola)
	corda = Corda.new()
	corda.position = u((ARENA_X0 + ARENA_X1) * 0.5, ARENA_Y + 15.0)
	corda.lunghezza = 5.0 * U
	add_child(corda)


func _dopo_nives() -> void:
	nives.limite_caduta = 45.0 * U
	hud_senza_aiuto.call_deferred()
	tempesta = Tempesta.new()
	tempesta.livello = self  # qui soffia solo quando il paguro la evoca (attiva)
	add_child(tempesta)
	Partita.vita_persa.connect(_azzera_arena)
	Partita.fine_partita.connect(_azzera_arena)


func hud_senza_aiuto() -> void:
	hud.mostra_aiuto = false


func inizio() -> void:
	pass


## Si entra nella lanterna: il cancello si chiude alle spalle e il paguro esce dalla sabbia.
func _inizia_boss() -> void:
	combattimento = true
	_cancello = _rett(ARENA_X0 - 1.0, ARENA_Y, ARENA_X0, ARENA_Y + 14, "pietra")
	var quota_cancello := _cancello.position.y
	_cancello.position.y += 14 * U
	create_tween().tween_property(_cancello, "position:y", quota_cancello, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Suoni.suona("schianto", -4.0)
	camera.limit_left = int(ARENA_X0 * U - U)
	camera.limit_right = int(ARENA_X1 * U)
	camera.limit_bottom = int(-(ARENA_Y - 0.7) * U)
	camera.limit_top = camera.limit_bottom - 360
	boss = Paguro.new()
	boss.livello = self
	boss.fase = fase_boss
	boss.x_sinistra = ARENA_X0 * U
	boss.x_destra = ARENA_X1 * U
	boss.suolo = u(0, ARENA_Y).y
	boss.position = u(ARENA_X1 - 5.0, ARENA_Y)
	if fase_boss == 2:
		boss.position = u((ARENA_X0 + ARENA_X1) * 0.5, ARENA_Y)
	add_child(boss)
	boss.sconfitto.connect(_su_boss_sconfitto)
	hud.boss = boss
	hud.avviso("Il Paguro della Lente", 2.5)
	Suoni.musica("salina_boss")


## Dopo una vita persa (o un continue) durante lo scontro l'arena torna com'era:
## il paguro sparisce e riprenderà dalla fase raggiunta.
func _azzera_arena() -> void:
	if not combattimento or vinto:
		return
	combattimento = false
	_riarmo = 1.0
	if is_instance_valid(boss):
		fase_boss = maxi(fase_boss, boss.fase)
		boss.queue_free()
	boss = null
	hud.boss = null
	for g in ["proiettile_nemico", "boss_pezzo"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	for c in get_tree().get_nodes_in_group("creatura"):
		if c.global_position.x > (ARENA_X0 - 1.0) * U:
			c.queue_free()
	for p in _pilastri:
		if is_instance_valid(p):
			p.queue_free()
	_pilastri.clear()
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	tempesta.attiva = false
	tempesta.velo_max = 0.42
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	camera.limit_top = int(limiti.position.y)
	camera.limit_bottom = int(limiti.end.y)
	Suoni.musica("")


## Fase 3: due pilastri di pietra cadono dall'alto, riparo dal raggio della lente.
func pilastri() -> void:
	for x in [ARENA_X0 + 7.0, ARENA_X0 + 14.0]:
		var p := _rett(x - 0.6, ARENA_Y, x + 0.6, ARENA_Y + 2.2, "pietra")
		p.add_to_group("boss_pezzo")
		p.get_meta("blocco").visible = false  # al posto dei conci, il pilastro disegnato da Francesco
		var vista := Scenario.sprite("pilastro")
		vista.position.y = 1.1 * U
		p.add_child(vista)
		var quota := p.position.y
		p.position.y -= 12 * U
		var tw := create_tween()
		tw.tween_interval(0.3 if x < ARENA_X0 + 10.0 else 0.7)
		tw.tween_property(p, "position:y", quota, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): Effetti.scuoti(0.6); Suoni.suona("schianto", -6.0))
		_pilastri.append(p)


## La lente torna al suo posto: il faro si riaccende e il livello è superato.
func faro_acceso() -> void:
	vinto = true
	hud.boss = null
	var luce := Node2D.new()
	luce.position = u((ARENA_X0 + ARENA_X1) * 0.5, ARENA_Y + 9.0)
	luce.add_to_group("luce")
	luce.set_meta("raggio", 400.0)
	add_child(luce)
	hud.avviso("Il faro di Salmastra è di nuovo acceso", 4.0)
	await get_tree().create_timer(1.5).timeout
	Partita.vinci()


func _su_boss_sconfitto() -> void:
	tempesta.attiva = false


# --- Andamento -------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var x := nives.global_position.x / U
	if sfondo and sfondo.has_method("interno"):
		sfondo.interno(1.0)  # siamo dentro la lanterna
	if not combattimento and not vinto:
		Suoni.musica("")
	_riarmo -= delta
	if _riarmo <= 0.0 and not combattimento and not vinto and x > ARENA_X0 + 1.5 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_boss()


## La corda che pende dal soffitto della lanterna: oscilla piano, e tesa segue il paguro.
class Corda extends Node2D:
	var lunghezza := 200.0
	var angolo := 0.0
	var presa := false
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if not presa:
			angolo = lerpf(angolo, sin(_t * 1.3) * 0.04, clampf(delta * 2.0, 0.0, 1.0))
		queue_redraw()

	func _draw() -> void:
		var fine := Vector2(sin(angolo), cos(angolo)) * lunghezza
		var curva := Vector2(-fine.y, fine.x).normalized() * (0.0 if presa else 6.0 * sin(_t * 1.3))
		var punti := PackedVector2Array()
		for i in 13:
			var k := i / 12.0
			punti.append(fine * k + curva * sin(k * PI))
		draw_polyline(punti, Color(0.2, 0.12, 0.08), 6.0)
		draw_polyline(punti, Color(0.56, 0.4, 0.26), 3.0)
		draw_circle(fine, 4.0, Color(0.42, 0.3, 0.2))
