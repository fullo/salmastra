extends LivelloBase
## Stage del boss del bioma E (la città riemersa) e del gioco: il Cimitero delle Macchine.
## La Piovra di Ruggine (tre fasi, vedi piovra.gd) difende l'ultima draga accesa. Nella fase 2 la si
## porta contro i pistoni alle pareti; nella fase 3 il pavimento diventa un nastro che scorre verso gli
## ingranaggi e le benne della draga fanno da piattaforme. Sconfitta, finisce con le braccia nella
## ruota: da lì parte la scena finale (gioco.gd legge `porta_al_finale`).
## Coordinate in unità (U = 29 px), Y verso l'alto.

const Piovra := preload("res://scripts/piovra.gd")
const Grafica := preload("res://scripts/piovra_grafica.gd")
const SfondoCimitero := preload("res://scripts/sfondo_cimitero.gd")

const ARENA_X0 := 700.0  # parete sinistra (dietro il cancello)
const ARENA_X1 := 728.0  # parete destra
const PAVIMENTO := 30.0
const CENTRO := 714.0
const VOLTA := 36.5  # soffitto del varco d'ingresso
const NASTRO := 2.4 * U  # velocità del pavimento nella fase 3 (pixel al secondo, verso destra)
const NASTRO_SVELTO := 3.2 * U  # quando la Piovra è a metà energia
const QUOTA_BENNE := 3.0
const PASSO_BENNE := 9.0  # distanza fra una benna e l'altra
const BATTITO := 1.6  # secondi fra due battiti della draga

var nome_livello := "Il cimitero delle macchine"
var porta_al_finale := true  # vinto questo stage si passa subito alla scena finale
var boss: Node2D
var fase_boss := 1  # fase raggiunta: dopo una vita persa la Piovra riprende da qui
var combattimento := false
var vinto := false
var uscita := false
var nastro := 0.0  # velocità attuale del pavimento
var pistoni: Array = []
var benne: Array = []
var macina: Node2D
var _nastro_voluto := 0.0
var _pavimento: StaticBody2D
var _vista_nastro: Node2D
var _x_camera := 0.0  # durante lo scontro la telecamera tiene in vista anche la Piovra
var _cancello: StaticBody2D
var _lanterna_fossa: Node2D  # accesa con la Torcia durante lo scontro, acceca la Piovra una volta
var _luce_usata := false
var _riarmo := 0.0  # dopo una vita persa il varco si riarma solo quando Nives è tornata alla lanterna
var _t_battito := 0.0


func _crea_sfondo() -> Node:
	var s := SfondoCimitero.new()
	s.centro = u(CENTRO, PAVIMENTO)
	return s


func _costruisci() -> void:
	partenza = Vector2(684, PAVIMENTO)
	massi = false
	tratto_cartelli = 22.0
	# la telecamera tiene il pavimento ben sopra la barra del boss: i segnali a terra restano visibili
	limiti = Rect2(674 * U, -(PAVIMENTO - 2.2) * U - 360, (ARENA_X1 + 1.0 - 674) * U, 360)
	# il cunicolo fra i rottami
	_rett(660, 18, ARENA_X0, PAVIMENTO, "metallo")
	_rett(660, PAVIMENTO, 676, 60, "metallo")
	_rett(676, VOLTA, ARENA_X0, VOLTA + 6.0, "metallo")
	_sbreccia(_fondo(676, PAVIMENTO, ARENA_X0 - 0.4, VOLTA, "metallo", 0.6), false, true)
	_salvataggio(Vector2(690, PAVIMENTO))
	_velo(ARENA_X0, PAVIMENTO)
	_cartello(686, "Il cimitero delle macchine. L'ultima draga non si è mai fermata.")
	cartelli[-1][2] = (ARENA_X0 + 1.0) * U
	_arredo("mucchio_1", 680.5, false, 0.75)
	_arredo("pompa", 686.0, false, 0.75)
	_arredo("lanterna", 694.5, false, 1.0)
	_arredo("mucchio_0", 697.8, true, 0.75)
	for x in [683.0, 692.5]:
		var c: AnimatedSprite2D = Grafica.sprite("catena")
		c.position = u(x, VOLTA) + Vector2(0, 109)
		c.z_index = -3
		c.modulate = Color(0.7, 0.64, 0.7)
		add_child(c)
	# segreti, facoltativi: una lanterna murata sotto la volta, alle spalle di chi arriva, e una appesa in
	# alto sopra la fossa, che se la si accende durante lo scontro acceca la Piovra per un momento
	_lanterna_nel_blocco(Vector2(680.0, VOLTA - 0.75), "e_boss_volta", "energia", "metallo", 1.5, "catena")
	_lanterna_fossa = _lanterna(Vector2(707.0, PAVIMENTO + 8.0), "e_boss_fossa", "rosa", "catena", 6.0)
	# la fossa: il pavimento è un corpo a sé, perché nella fase 3 scorre
	_pavimento = _rett(ARENA_X0, 18, ARENA_X1, PAVIMENTO, "metallo")
	_rett(ARENA_X1, 18, ARENA_X1 + 12, 60, "metallo")
	_arredo("mucchio_1", 703.0, false, 0.6)
	_arredo("mucchio_2", 724.6, true, 0.6)
	_vista_nastro = Nastro.new()
	_vista_nastro.livello = self
	_vista_nastro.position = u(ARENA_X0, PAVIMENTO)
	add_child(_vista_nastro)
	for lato in [-1.0, 1.0]:
		var p := Pistone.new()
		p.verso = lato
		p.position = u(ARENA_X0 if lato < 0.0 else ARENA_X1, PAVIMENTO + 2.6)
		add_child(p)
		pistoni.append(p)
	macina = Macina.new()
	macina.livello = self
	macina.position = u(ARENA_X1 - 0.3, PAVIMENTO)
	add_child(macina)


## Lastre di metallo e pietra, dalla tavola degli elementi.
func _materiale(tipo: String, mezza: float, crosta := true) -> ShaderMaterial:
	var mat := super._materiale(tipo, mezza, crosta)
	if tipo == "metallo":
		mat.set_shader_parameter("usa_tavole", true)
		mat.set_shader_parameter("tex_cima", load("res://assets/e_4_piovra/arena/metallo_cima.png"))
		mat.set_shader_parameter("tex_pieno", load("res://assets/e_4_piovra/arena/metallo_pieno.png"))
		mat.set_shader_parameter("cima_bordo", 4.0)
	return mat


func _arredo(nome: String, x: float, girato: bool, luce := 1.0) -> void:
	var s: AnimatedSprite2D = Grafica.sprite(nome)
	s.position = u(x, PAVIMENTO)
	s.flip_h = girato
	s.z_index = -3
	s.modulate = Color(luce, luce * 0.93, luce)
	add_child(s)


## Fuliggine e faville che salgono piano dalla draga.
func _vento() -> void:
	var v := CPUParticles2D.new()
	v.position = u(CENTRO, PAVIMENTO + 2.0)
	v.amount = 36
	v.lifetime = 6.0
	v.preprocess = 6.0
	v.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	v.emission_rect_extents = Vector2(15.0 * U, 2.0 * U)
	v.gravity = Vector2(0, -6)
	v.direction = Vector2(0.3, -1)
	v.initial_velocity_min = 8.0
	v.initial_velocity_max = 26.0
	v.color = Color(1.0, 0.55, 0.25, 0.6)
	v.color_ramp = Cicli.dissolvenza()
	v.z_index = -4
	add_child(v)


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


# --- Fase 2: i pistoni -----------------------------------------------------------------

func prepara_pistoni() -> void:
	for p in pistoni:
		p.fuori = true
		p.ricarica = 0.0


func ritira_pistoni() -> void:
	for p in pistoni:
		p.fuori = false


func pistone(verso: float) -> Node2D:
	return pistoni[0] if verso < 0.0 else pistoni[1]


# --- Fase 3: il nastro, gli ingranaggi, le benne -----------------------------------------

func accendi_draga() -> void:
	_nastro_voluto = NASTRO
	macina.accesa = true
	sfondo.gira(1.6)
	Suoni.suona("sfiato", -2.0, 0.7)
	if benne.is_empty():
		for i in 4:
			var b := Benna.new()
			b.livello = self
			b.position = u(ARENA_X1 + 3.0 + i * PASSO_BENNE, PAVIMENTO + QUOTA_BENNE)
			add_child(b)
			benne.append(b)


## A ogni fase vinta la Piovra perde una scorta d'energia, che vola da Nives.
func lascia_energia(da: Vector2) -> void:
	var p := Premio.new()
	p.tipo = "energia"
	p.position = da
	p.segue = nives
	add_child.call_deferred(p)


func svuota_nastro() -> void:
	_nastro_voluto = 0.0
	macina.accesa = false
	for n in get_tree().get_nodes_in_group("boss_pezzo"):
		n.queue_free()


func _spegni_draga() -> void:
	svuota_nastro()
	nastro = 0.0
	sfondo.gira(0.35)
	for b in benne:
		b.queue_free()
	benne.clear()


func nuova_pozza(x: float) -> void:
	var p := Pozza.new()
	p.livello = self
	p.position = Vector2(x, quota(x))
	add_child(p)


# --- Scontro -----------------------------------------------------------------------

func _inizia_boss() -> void:
	combattimento = true
	_cancello = _rett(ARENA_X0 - 1.0, PAVIMENTO, ARENA_X0, VOLTA + 0.5, "metallo")
	var y := _cancello.position.y
	_cancello.position.y -= 7.0 * U
	create_tween().tween_property(_cancello, "position:y", y, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Suoni.suona("ferraglia_piovra", -3.0)
	camera.limit_left = int((ARENA_X0 - 1.0) * U)
	boss = Piovra.new()
	boss.livello = self
	boss.fase = fase_boss
	boss.x_sinistra = ARENA_X0 * U
	boss.x_destra = ARENA_X1 * U
	boss.position = u(CENTRO + (3.0 if fase_boss == 1 else 0.0), PAVIMENTO)
	add_child(boss)
	boss.sconfitto.connect(_su_boss_sconfitto)
	hud.boss = boss
	hud.avviso("La Piovra di Ruggine", 2.5)
	Suoni.musica("citta_boss")


## Dopo una vita persa (o un continue) l'arena torna com'era: la Piovra riprenderà dalla fase raggiunta.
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
	for n in get_tree().get_nodes_in_group("proiettile_nemico"):
		n.queue_free()
	ritira_pistoni()
	_spegni_draga()
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	camera.limit_left = int(limiti.position.x)
	Suoni.musica("")


## La Piovra è nella ruota: un velo nero, poi la scena finale riparte da qui.
func _su_boss_sconfitto() -> void:
	uscita = true
	var strato := CanvasLayer.new()
	strato.layer = 9
	var velo := ColorRect.new()
	velo.size = Vector2(640, 360)
	velo.color = Color(0, 0, 0, 0)
	strato.add_child(velo)
	add_child(strato)
	var tw := create_tween()
	tw.tween_property(velo, "color:a", 1.0, 0.5)
	await tw.finished
	Partita.vinci()


# --- Andamento -------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var x := nives.global_position.x / U
	# il battito della draga: accompagna tutto lo stage
	_t_battito -= delta
	if _t_battito <= 0.0:
		_t_battito = BATTITO * (0.6 if macina.accesa else 1.0)
		Suoni.suona("battito_draga", -9.0 if combattimento else -5.0)
	if not combattimento and not vinto:
		Suoni.musica("")
	if is_instance_valid(boss) and boss._vinto:
		if not vinto:
			vinto = true
			hud.boss = null
			for b in benne:  # le benne si sfilano verso l'alto: la scena resta alla ruota
				b.create_tween().tween_property(b, "position:y", b.position.y - 14.0 * U, 1.6).set_ease(Tween.EASE_IN)
	if macina.accesa and is_instance_valid(boss) and boss.fase == 3:
		_nastro_voluto = NASTRO_SVELTO if boss.infuriata() else NASTRO
	nastro = move_toward(nastro, _nastro_voluto, 2.5 * U * delta)
	_pavimento.constant_linear_velocity = Vector2(nastro, 0)
	if vinto:
		_x_camera = lerpf(_x_camera, CENTRO * U, clampf(delta * 2.5, 0.0, 1.0))
		camera.global_position.x = _x_camera
	elif is_instance_valid(boss):
		var meta := clampf((nives.global_position.x + boss.global_position.x) * 0.5, nives.global_position.x - 230.0, nives.global_position.x + 230.0)
		_x_camera = lerpf(_x_camera, meta, clampf(delta * 3.0, 0.0, 1.0))
		camera.global_position.x = _x_camera
	else:
		_x_camera = camera.global_position.x
	if _lanterna_fossa.accesa and not _luce_usata:
		_luce_usata = true  # già accesa prima dello scontro (o in una vita precedente): niente effetto
		if is_instance_valid(boss):
			boss.abbaglia()
	_riarmo -= delta
	if _riarmo <= 0.0 and not combattimento and not vinto and x > ARENA_X0 + 1.5 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_boss()


## Il pavimento che scorre: compare sopra le lastre quando la draga si mette in moto.
class Nastro extends Node2D:
	var livello: Node
	var _k := 0.0
	var _corsa := 0.0
	var _tex: Texture2D = load("res://assets/e_4_piovra/arena/nastro.png")

	func _ready() -> void:
		z_index = 0

	func _physics_process(delta: float) -> void:
		_k = move_toward(_k, 1.0 if livello.macina.accesa or livello.vinto and _k > 0.0 else 0.0, delta * 1.5)
		_corsa = fposmod(_corsa + livello.nastro * delta, 64.0)
		visible = _k > 0.0
		queue_redraw()

	func _draw() -> void:
		var largo: float = (livello.ARENA_X1 - livello.ARENA_X0) * U
		var alto := 26.0 * _k  # sale dal pavimento
		var x := -64.0 + _corsa
		while x < largo:
			var a := maxf(x, 0.0)
			var b := minf(x + 64.0, largo)
			if b > a:
				draw_texture_rect_region(_tex, Rect2(a, 24.0 - alto - 1.0, b - a, 26.0), Rect2(a - x, 0, b - a, 26.0))
			x += 64.0


## Pistone alla parete (fase 2). Lampada bianca: carico, respinge la cabina e la incrina.
## Lampada rossa: scarico, si ricarica dopo un po' o quando scatta l'altro.
class Pistone extends Node2D:
	const RICARICA := 9.0

	var verso := 1.0  # la parete su cui sta: -1 sinistra, 1 destra
	var fuori := false
	var ricarica := 0.0
	var _k := 0.0
	var _colpo := 0.0
	var _vista: Sprite2D
	var _lampada: AnimatedSprite2D

	func _ready() -> void:
		z_index = -2
		_vista = Sprite2D.new()
		_vista.flip_h = verso > 0.0
		add_child(_vista)
		_lampada = Grafica.sprite("lampada")
		_lampada.flip_h = verso > 0.0
		_lampada.position = Vector2(-verso * 20.0, -26.0)
		add_child(_lampada)

	func carico() -> bool:
		return fuori and ricarica <= 0.0

	## La cabina gli finisce contro. Ritorna true se era carico.
	func scatta() -> bool:
		if not carico():
			return false
		ricarica = RICARICA
		_colpo = 0.25
		for p in get_parent().pistoni:
			if p != self:
				p.ricarica = 0.0
		return true

	func _physics_process(delta: float) -> void:
		_k = move_toward(_k, 1.0 if fuori else 0.0, delta * 2.0)
		if ricarica > 0.0:
			ricarica -= delta
			if ricarica <= 0.0:
				Suoni.suona("sfiato", -10.0, 1.4)
		_colpo -= delta
		visible = _k > 0.0
		var lungo := _colpo > 0.0
		_vista.texture = Grafica.immagine("pistone_fuori" if lungo else "pistone_dentro")
		# il fondo del cilindro resta alla parete
		var mezza := _vista.texture.get_width() * 0.5
		_vista.position.x = -verso * (mezza * (2.0 * _k - 1.0) - (0.0 if carico() or lungo else 50.0))
		_lampada.frame = 2 if carico() else 1
		_lampada.modulate.a = _k


## Gli ingranaggi in fondo al nastro (fase 3): feriscono chi ci finisce contro in piedi.
class Macina extends Node2D:
	var livello: Node
	var accesa := false
	var _k := 0.0
	var _ruote: Array = []

	func _ready() -> void:
		z_index = 1
		for d in [["ingranaggio", Vector2(8, -22), 0.72], ["ingranaggio_piccolo", Vector2(-6, -76), 0.8]]:
			var s := Sprite2D.new()
			s.texture = Grafica.immagine(d[0])
			s.scale = Vector2.ONE * d[2]
			s.set_meta("posto", d[1])
			add_child(s)
			_ruote.append(s)

	func _physics_process(delta: float) -> void:
		_k = move_toward(_k, 1.0 if accesa else 0.0, delta)
		visible = _k > 0.0
		for i in 2:
			_ruote[i].position = _ruote[i].get_meta("posto") + Vector2((1.0 - _k) * 90.0, 0)
			_ruote[i].rotation += delta * [-4.0, 7.0][i] * _k
		if _k < 1.0:
			return
		if Engine.get_physics_frames() % 14 == 0:
			Effetti.scintille(livello, global_position + Vector2(-30, -6), Color(1.0, 0.65, 0.3))
		var n: Node2D = livello.nives
		if livello.combattimento and not n.raccolta and n.global_position.x > global_position.x - 1.5 * U and n.global_position.y > global_position.y - 3.0 * U:
			n.ferisci(16.0, global_position + Vector2(40, 0))


## Benna della draga: attraversa la sala controcorrente. Ci si sale saltando, anche da sotto.
class Benna extends AnimatableBody2D:
	const VELOCITA := 2.0 * U

	var livello: Node

	func _ready() -> void:
		collision_layer = 8  # ci si sta in piedi ma non ferma gli spari
		collision_mask = 0
		sync_to_physics = false
		z_index = -3
		var f := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(84, 10)
		f.shape = r
		f.position.y = 5.0
		f.one_way_collision = true
		f.one_way_collision_margin = 6.0
		add_child(f)
		var s := Sprite2D.new()
		s.texture = Grafica.immagine("tazza")
		s.scale = Vector2.ONE * 0.8
		s.position.y = 18.0
		s.flip_h = true
		add_child(s)
		draw.connect(_catena)

	func _physics_process(delta: float) -> void:
		position.x -= VELOCITA * delta
		var giro: float = livello.PASSO_BENNE * 4.0 * U
		if position.x < (livello.ARENA_X0 - 4.0) * U:
			position.x += giro

	## Le due catene che la reggono, fin sopra lo schermo.
	func _catena() -> void:
		for x in [-44.0, 40.0]:
			for i in 26:
				var y := -8.0 - i * 13.0
				draw_rect(Rect2(x - 2.0, y - 8.0, 4.0, 10.0), Color(0.16, 0.1, 0.13))
				draw_rect(Rect2(x - 1.0, y - 7.0, 2.0, 8.0), Color(0.42, 0.3, 0.27))


## Olio sul nastro: prima si vede una fiammella (preavviso), poi brucia. A sfera ci si passa.
class Pozza extends Node2D:
	const ACCENDE := 1.1
	const BRUCIA := 2.6
	const FINE := 3.6
	const MEZZA := 1.35  # mezza larghezza, in unità

	var livello: Node
	var t := 0.0
	var _vista: AnimatedSprite2D

	func _ready() -> void:
		add_to_group("boss_pezzo")
		z_index = 1
		_vista = Grafica.sprite("fuoco")
		_vista.position.y = 6.0
		add_child(_vista)

	func scotta() -> bool:
		return t >= ACCENDE and t < BRUCIA

	func _physics_process(delta: float) -> void:
		t += delta
		position.x += livello.nastro * delta
		if t < ACCENDE:
			_vista.frame = 0 if t < ACCENDE * 0.7 else 1
		elif t < BRUCIA:
			_vista.frame = 2 + int(t * 8.0) % 3
			if t - delta < ACCENDE:
				Suoni.suona("fiamma", -6.0)
		else:
			_vista.frame = clampi(5 + int((t - BRUCIA) * 3.0), 5, 7)
		var n: CharacterBody2D = livello.nives
		if scotta() and livello.combattimento and not n.raccolta \
				and absf(n.global_position.x - global_position.x) < MEZZA * U and n.global_position.y > global_position.y - 1.5 * U:
			n.ferisci(12.0, global_position)
		if t > FINE or position.x > (livello.ARENA_X1 - 1.0) * U:
			queue_free()
