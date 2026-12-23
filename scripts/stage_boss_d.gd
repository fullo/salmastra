extends LivelloBase
## Stage del boss del bioma D (il deserto di vetro): l'Ultima Duna, nell'occhio della tempesta.
## La Vipera Cornuta (tre fasi, vedi vipera.gd). Nella fase 2 il suo soffio spinge verso le punte di
## vetro alle pareti e ci si ripara dietro le onde di vetro; nella fase 3 le gocce di vetro fuso
## coprono la sabbia che tiene. Sconfitta, la duna crolla e appare la città riemersa.
## Coordinate in unità (U = 29 px), Y verso l'alto.

const Vipera := preload("res://scripts/vipera.gd")
const Grafica := preload("res://scripts/vipera_grafica.gd")
const SfondoDuna := preload("res://scripts/sfondo_duna.gd")
const OmbraGuida := preload("res://scripts/ombra_guida.gd")

const ARENA_X0 := 700.0  # parete sinistra (dietro il cancello)
const ARENA_X1 := 728.0  # parete destra
const PAVIMENTO := 30.0
const CENTRO := 714.0  # la colonna, davanti alla duna
const VOLTA := 36.5  # soffitto del varco d'ingresso
const SABBIA := [[703.5, 707.5], [712.0, 716.0], [720.5, 724.5]]  # qui i piedi tengono; il resto è vetro
const RIPARI := [706.5, 721.5]  # le due onde di vetro, una per lato
const SCIA := 3.0  # quanto è lungo il tratto riparato dietro un'onda
const FORZA_SOFFIO := 13.0 * U  # accelerazione del vento, pixel/s²

var nome_livello := "L'ultima duna"
var boss: Node2D
var fase_boss := 1  # fase raggiunta: dopo una vita persa la vipera riprende da qui
var combattimento := false
var vinto := false
var duna_crollata := false
var uscita := false
var ripari: Array = []
var punte: Array = []
var soffio := 0.0  # verso del vento della vipera (0: calma)
var _guida: Node2D
var _colonna: AnimatedSprite2D
var _annuncio := 0.0
var _verso_annuncio := 0.0
var _sabbia_in_volo: CPUParticles2D
var _x_camera := 0.0  # durante lo scontro la telecamera tiene in vista anche la vipera
var _cancello: StaticBody2D
var _riarmo := 0.0  # dopo una vita persa il varco si riarma solo quando Nives è tornata alla lanterna


func _crea_sfondo() -> Node:
	var s := SfondoDuna.new()
	s.centro = u(CENTRO, PAVIMENTO)
	return s


func _costruisci() -> void:
	partenza = Vector2(684, PAVIMENTO)
	tratto_cartelli = 22.0
	# la telecamera tiene il pavimento ben sopra la barra del boss: i segnali a terra restano visibili
	limiti = Rect2(674 * U, -(PAVIMENTO - 2.2) * U - 360, (ARENA_X1 + 1.0 - 674) * U, 360)
	# il varco fra le onde di vetro
	_rett(660, 18, ARENA_X0, PAVIMENTO, "duna_sabbia")
	_rett(660, PAVIMENTO, 676, 60, "duna_vetro")
	_rett(676, VOLTA, ARENA_X0, VOLTA + 6.0, "duna_vetro")
	_fondo(676, PAVIMENTO, ARENA_X0, VOLTA, "duna_vetro", 0.3)
	_salvataggio(Vector2(690, PAVIMENTO))
	_cartello(686, "L'ultima duna. Il vetro scivola, la sabbia tiene; e qualcosa di grande striscia là fuori.")
	cartelli[-1][2] = (ARENA_X0 + 1.0) * U
	_arredo("lampione", 696.5, false, 0.8)
	# il pavimento dell'arena: lastre di vetro con tre chiazze di sabbia
	var x := ARENA_X0
	for s in SABBIA:
		_vetro(x, s[0])
		_rett(s[0], 18, s[1], PAVIMENTO, "duna_sabbia")
		x = s[1]
	_vetro(x, ARENA_X1)
	_rett(ARENA_X1, 18, ARENA_X1 + 12, 60, "duna_vetro")
	_arredo("macerie_1", 702.0, false, 0.8)
	_arredo("macerie_2", 726.2, true, 0.8)
	for i in RIPARI.size():
		var r := Riparo.new()
		r.verso = signf(RIPARI[i] - CENTRO)
		r.position = u(RIPARI[i], PAVIMENTO)
		add_child(r)
		ripari.append(r)
	for i in 2:
		var p := Punte.new()
		p.livello = self
		p.position = u([ARENA_X0 + 0.9, ARENA_X1 - 0.9][i], PAVIMENTO)
		add_child(p)
		punte.append(p)
	mostra_colonna("colonna_intera")


## Lastra di vetro lucido: si scivola.
func _vetro(x0: float, x1: float) -> void:
	_rett(x0, 18, x1, PAVIMENTO, "duna_vetro")


func _arredo(nome: String, x: float, girato: bool, luce := 1.0) -> void:
	var s: AnimatedSprite2D = Grafica.sprite(nome)
	s.position = u(x, PAVIMENTO)
	s.flip_h = girato
	s.z_index = -3
	s.modulate = Color(luce, luce * 0.95, luce)
	add_child(s)


## Vetro e sabbia dell'ultima duna, dalla tavola dell'arena.
func _materiale(tipo: String, mezza: float, crosta := true) -> ShaderMaterial:
	var mat := super._materiale(tipo, mezza, crosta)
	if tipo.begins_with("duna_"):
		var nome := tipo.trim_prefix("duna_")
		mat.set_shader_parameter("usa_tavole", true)
		mat.set_shader_parameter("tex_cima", load("res://assets/vipera/arena/%s_cima.png" % nome))
		mat.set_shader_parameter("tex_pieno", load("res://assets/vipera/arena/%s_pieno.png" % nome))
		mat.set_shader_parameter("cima_bordo", 5.0)
	return mat


## Nell'occhio della tempesta l'aria è quasi ferma: granelli di sabbia che girano piano.
func _vento() -> void:
	var v := CPUParticles2D.new()
	v.position = u(CENTRO, PAVIMENTO + 6.0)
	v.amount = 50
	v.lifetime = 6.0
	v.preprocess = 6.0
	v.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	v.emission_rect_extents = Vector2(15.0 * U, 6.0 * U)
	v.gravity = Vector2.ZERO
	v.direction = Vector2(1, 0.15)
	v.initial_velocity_min = 8.0
	v.initial_velocity_max = 26.0
	v.color = Color(1.0, 0.82, 0.58, 0.55)
	v.z_index = -2
	add_child(v)
	# la sabbia del soffio
	_sabbia_in_volo = CPUParticles2D.new()
	_sabbia_in_volo.amount = 150
	_sabbia_in_volo.lifetime = 0.8
	_sabbia_in_volo.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sabbia_in_volo.emission_rect_extents = Vector2(4.0 * U, 2.2 * U)
	_sabbia_in_volo.spread = 5.0
	_sabbia_in_volo.gravity = Vector2.ZERO
	_sabbia_in_volo.initial_velocity_min = 420.0
	_sabbia_in_volo.initial_velocity_max = 620.0
	_sabbia_in_volo.scale_amount_min = 1.0
	_sabbia_in_volo.scale_amount_max = 3.0
	_sabbia_in_volo.color = Color(0.97, 0.8, 0.56, 0.75)
	_sabbia_in_volo.emitting = false
	_sabbia_in_volo.z_index = 2
	add_child(_sabbia_in_volo)


func _dopo_nives() -> void:
	nives.limite_caduta = 50.0 * U
	hud_senza_aiuto.call_deferred()
	Partita.vita_persa.connect(_azzera_arena)
	Partita.fine_partita.connect(_azzera_arena)


func hud_senza_aiuto() -> void:
	hud.mostra_aiuto = false


func inizio() -> void:
	pass


func quota(_x: float) -> float:
	return -PAVIMENTO * U


## La colonna al centro: intera, monca (mentre la vipera è caduta), spezzata, o nessuna.
func mostra_colonna(nome: String) -> void:
	if is_instance_valid(_colonna):
		_colonna.queue_free()
	_colonna = null
	if nome == "":
		return
	_colonna = Grafica.sprite(nome)
	_colonna.position = u(CENTRO, PAVIMENTO)
	_colonna.z_index = -3
	_colonna.modulate = Color(0.86, 0.8, 0.84)
	add_child(_colonna)


# --- Fase 2: vento, ripari, punte ----------------------------------------------------

func prepara_bufera() -> void:
	for p in punte:
		p.fuori = true
	for r in ripari:
		r.ricresci()


func finisce_bufera() -> void:
	ferma_vento()
	for p in punte:
		p.fuori = false


## Il soffio sta per arrivare: strisce di sabbia corrono nel verso in cui spingerà.
func annuncia_vento(verso: float, durata: float) -> void:
	_verso_annuncio = verso
	_annuncio = durata


func soffia(verso: float) -> void:
	soffio = verso
	_annuncio = 0.0
	_sabbia_in_volo.position = u(CENTRO + verso * 5.0, PAVIMENTO + 2.0)
	_sabbia_in_volo.direction = Vector2(verso, 0)
	_sabbia_in_volo.emitting = true
	Suoni.suona("raffica", -2.0)


func ferma_vento() -> void:
	soffio = 0.0
	_annuncio = 0.0
	if _sabbia_in_volo:
		_sabbia_in_volo.emitting = false
	if nives:
		nives.vento = 0.0
	Suoni.vento(0.0)


## Il punto è nella scia di un'onda di vetro intera?
func al_riparo(p: Vector2) -> bool:
	for r in ripari:
		var d: float = (p.x - r.global_position.x) * soffio
		if r.intero() and r.verso == soffio and d > -0.8 * U and d < SCIA * U and p.y > quota(0) - 2.6 * U:
			return true
	return false


## Una scheggia del soffio incontra un'onda di vetro: si ferma lì e la consuma.
func riparo_ferma(p: Vector2, verso: float) -> bool:
	for r in ripari:
		if r.intero() and r.verso == verso and absf(p.x - r.global_position.x) < 14.0:
			r.colpita()
			return true
	return false


func _soffio_su_nives() -> void:
	if not combattimento:
		return
	var v := 0.0
	if soffio != 0.0 and (nives.global_position.x - CENTRO * U) * soffio > 0.0 and not al_riparo(nives.global_position):
		v = soffio * FORZA_SOFFIO
	nives.vento = v
	Suoni.vento(0.9 if soffio != 0.0 else 0.0)


## L'ombra guida mostra dove ripararsi, finché la vipera non cade una volta.
func mostra_guida() -> void:
	if is_instance_valid(_guida):
		return
	_guida = OmbraGuida.new()
	_guida.mossa = "ripara"
	_guida.position = u(RIPARI[0] + 2.5, PAVIMENTO)
	_guida.imparata = func(): return not is_instance_valid(boss) or boss.fase != 2 or boss.cadute > 0
	add_child(_guida)


# --- Fase 3: vetro fuso --------------------------------------------------------------

func nuova_pozza(x: float) -> void:
	var p := Pozza.new()
	p.livello = self
	p.position = Vector2(x, quota(x))
	add_child(p)


# --- Scontro -----------------------------------------------------------------------

func _inizia_boss() -> void:
	combattimento = true
	_cancello = _rett(ARENA_X0 - 1.0, PAVIMENTO, ARENA_X0, VOLTA + 0.5, "duna_vetro")
	var y := _cancello.position.y
	_cancello.position.y -= 7.0 * U
	create_tween().tween_property(_cancello, "position:y", y, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Suoni.suona("schianto", -4.0)
	camera.limit_left = int((ARENA_X0 - 1.0) * U)
	boss = Vipera.new()
	boss.livello = self
	boss.fase = fase_boss
	boss.x_sinistra = ARENA_X0 * U
	boss.x_destra = ARENA_X1 * U
	boss.position = u(CENTRO + (6.0 if fase_boss == 1 else 0.0), PAVIMENTO)
	add_child(boss)
	boss.sconfitto.connect(_su_boss_sconfitto)
	hud.boss = boss
	hud.avviso("La Vipera Cornuta", 2.5)
	Suoni.musica("boss")


## Dopo una vita persa (o un continue) l'arena torna com'era: la vipera riprenderà dalla fase raggiunta.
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
	finisce_bufera()
	for r in ripari:
		r.ricresci()
	mostra_colonna("colonna_intera" if fase_boss < 3 else "colonna_spezzata")
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	camera.limit_left = int(limiti.position.x)
	Suoni.musica("")


## I pezzi della statua colpiscono la duna: la sabbia frana e lascia vedere la città.
func crolla_duna() -> void:
	duna_crollata = true
	sfondo.crolla(3.2)
	Effetti.scuoti(1.0)
	Suoni.suona("schianto")
	Suoni.suona("sgretola", -2.0, 0.7)
	var cade := CPUParticles2D.new()
	cade.position = u(CENTRO, PAVIMENTO + 5.0)
	cade.amount = 260
	cade.lifetime = 1.4
	cade.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	cade.emission_rect_extents = Vector2(9.0 * U, 2.5 * U)
	cade.direction = Vector2(0, 1)
	cade.spread = 25.0
	cade.gravity = Vector2(0, 260)
	cade.initial_velocity_min = 20.0
	cade.initial_velocity_max = 90.0
	cade.scale_amount_min = 1.0
	cade.scale_amount_max = 3.0
	cade.color = Color(0.93, 0.72, 0.5, 0.8)
	cade.z_index = -5
	add_child(cade)
	for i in 7:
		get_tree().create_timer(0.4 * i + 0.2).timeout.connect(func():
			Effetti.scuoti(0.6)
			Suoni.suona("sabbia", -4.0, randf_range(0.6, 0.9))
			for k in 4:
				Effetti.polvere(self, u(CENTRO + randf_range(-9.0, 9.0), PAVIMENTO + randf_range(0.0, 1.5))))
	get_tree().create_timer(3.4).timeout.connect(func():
		cade.emitting = false
		Suoni.suona("vittoria"))


func _su_boss_sconfitto() -> void:
	vinto = true
	hud.boss = null
	nives.vento = 0.0
	hud.avviso("Sotto la duna c'era una città", 3.0)


# --- Andamento -------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var x := nives.global_position.x / U
	if not combattimento and not vinto:
		Suoni.musica("")
	_soffio_su_nives()
	if _annuncio > 0.0:
		_annuncio -= delta
	queue_redraw()
	if is_instance_valid(boss) or vinto:
		var altro: float = boss.global_position.x if is_instance_valid(boss) else nives.global_position.x
		var meta := clampf((nives.global_position.x + altro) * 0.5, nives.global_position.x - 230.0, nives.global_position.x + 230.0)
		_x_camera = lerpf(_x_camera, meta, clampf(delta * 3.0, 0.0, 1.0))
		camera.global_position.x = _x_camera
	else:
		_x_camera = camera.global_position.x
	_riarmo -= delta
	if _riarmo <= 0.0 and not combattimento and not vinto and x > ARENA_X0 + 1.5 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_boss()
	if vinto and not uscita and absf(x - CENTRO) < 1.4 and nives.is_on_floor():
		_esce()


func _draw() -> void:
	if _annuncio <= 0.0:
		return
	# preavviso del soffio: strisce che partono dalla bocca verso la parete
	var t := Time.get_ticks_msec() / 1000.0
	for i in 12:
		var y := quota(0) - 10.0 - i * 9.0
		var k := fposmod(t * 1.1 + i * 0.37, 1.0)
		var x := (CENTRO + _verso_annuncio * (3.0 + k * 10.0)) * U
		draw_line(Vector2(x, y), Vector2(x + _verso_annuncio * 46.0, y), Color(1.0, 0.9, 0.7, 0.6 * sin(k * PI)), 2.0)


## Nives si incammina fra le dune aperte, verso la città.
func _esce() -> void:
	uscita = true
	nives.set_physics_process(false)
	nives.velocity = Vector2.ZERO
	var tw := create_tween()
	tw.tween_property(nives, "position:y", nives.position.y - 22.0, 1.6)
	tw.parallel().tween_property(nives, "scale", Vector2(0.45, 0.45), 1.6)
	tw.parallel().tween_property(nives, "modulate", Color(1.3, 0.95, 0.7, 0.0), 1.6).set_ease(Tween.EASE_IN)
	await tw.finished
	hud.avviso("Nives entra nella città riemersa", 2.0)
	await get_tree().create_timer(1.0).timeout
	Partita.vinci()


## Onda di vetro: dietro non arriva il soffio. Le schegge la consumano; rotta, dopo un po' si riforma.
class Riparo extends Node2D:
	const TENUTA := 9  # schegge che ferma prima di rompersi (un soffio ne porta sei)
	const RICRESCE := 9.0

	var verso := 1.0  # da che parte sta la scia
	var tenuta := TENUTA
	var rotto := 0.0
	var _vista: AnimatedSprite2D

	func _ready() -> void:
		z_index = -2
		_vista = Grafica.sprite("riparo")
		_vista.flip_h = verso < 0.0
		add_child(_vista)

	func intero() -> bool:
		return rotto <= 0.0

	func colpita() -> void:
		tenuta -= 1
		_vista.modulate = Color(1.6, 1.4, 1.4)
		create_tween().tween_property(_vista, "modulate", Color.WHITE, 0.15)
		Suoni.suona("prisma", -10.0, 1.2)
		if tenuta <= 0:
			rotto = RICRESCE
			Suoni.suona("geode")
			Grafica.effetto(get_parent(), "scaglia_rotta", global_position, true, 1.8)

	func ricresci() -> void:
		rotto = 0.0
		tenuta = TENUTA

	func _physics_process(delta: float) -> void:
		if rotto > 0.0:
			rotto -= delta
			if rotto <= 0.0:
				ricresci()
				Suoni.suona("prisma", -8.0)
		_vista.frame = 0 if intero() else 1
		# quasi consumata trema
		_vista.position.x = randf_range(-1.0, 1.0) if intero() and tenuta <= 3 else 0.0


## Punte di vetro alle pareti: spuntano con la bufera. Il soffio ci spinge contro chi non è al riparo.
class Punte extends Node2D:
	var livello: Node
	var fuori := false
	var _k := 0.0
	var _vista: AnimatedSprite2D

	func _ready() -> void:
		z_index = 0
		_vista = Grafica.sprite("macerie_0")
		add_child(_vista)

	func _physics_process(delta: float) -> void:
		_k = move_toward(_k, 1.0 if fuori else 0.0, delta * 1.2)
		visible = _k > 0.0
		_vista.scale = Vector2(1.0, _k)
		var n: Node2D = livello.nives
		if fuori and _k >= 1.0 and livello.combattimento and not n.raccolta \
				and absf(n.global_position.x - global_position.x) < 1.0 * U and n.global_position.y > global_position.y - 0.7 * U:
			n.ferisci(14.0, Vector2(global_position.x * 2.0 - livello.CENTRO * U, global_position.y))


## Vetro fuso: prima scotta (non a sfera), poi si raffredda e resta una chiazza su cui si scivola.
class Pozza extends Node2D:
	const SCOTTA := 1.6
	const FREDDA := 3.2  # da qui è vetro lucido
	const DURATA := 11.0
	const MEZZA := 1.4  # mezza larghezza, in unità

	var livello: Node
	var t := 0.0
	var _vista: AnimatedSprite2D

	func _ready() -> void:
		add_to_group("boss_pezzo")
		z_index = -1
		_vista = Grafica.sprite("pozza")
		_vista.offset = Vector2(0, 0)
		_vista.position.y = 3
		_vista.scale = Vector2(1.0, 0.5)  # vista di taglio, come il pavimento
		add_child(_vista)

	func scotta() -> bool:
		return t < SCOTTA

	func lucida() -> bool:
		return t >= FREDDA and t < DURATA

	func _physics_process(delta: float) -> void:
		t += delta
		_vista.frame = clampi(int(t / SCOTTA * 3.0), 0, 2) if scotta() else clampi(3 + int((t - SCOTTA) / (FREDDA - SCOTTA) * 4.0), 3, 7)
		var n: CharacterBody2D = livello.nives
		if scotta() and livello.combattimento and not n.raccolta and n.is_on_floor() \
				and absf(n.global_position.x - global_position.x) < MEZZA * U:
			n.ferisci(12.0, global_position)
		if t > DURATA:
			modulate.a = 1.0 - (t - DURATA) / 0.6
			if t > DURATA + 0.6:
				queue_free()
