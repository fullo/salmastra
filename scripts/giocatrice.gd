extends CharacterBody3D
## Nives Arcà. Si muove solo sul piano X/Y (asse Z bloccato): è il cuore del 2,5D.
## Due stati: in piedi (corre, salta, spara) e forma raccolta (rotola, sfonda, lascia mine).

const Proiettile := preload("res://scripts/proiettile.gd")
const Mina := preload("res://scripts/mina.gd")

# --- In piedi ---
@export var velocita_corsa := 7.5
@export var accel_terra := 70.0
@export var accel_aria := 40.0
@export var velocita_salto := 13.5
@export var taglio_salto := 0.45  # rilasciando il tasto in salita, il salto si accorcia
@export var gravita := 34.0
@export var caduta_max := 24.0
@export var velocita_balzo := 11.5  # secondo salto dei propulsori, in 8 direzioni
@export var scivolata_max := 3.0
@export var spinta_muro := 8.5
@export var tempo_coyote := 0.1
@export var memoria_salto := 0.12
@export var cadenza := 0.11

# --- Forma raccolta ---
@export var rotola_max := 18.0  # velocità massima con la sola spinta
@export var rotola_tetto := 32.0  # velocità massima assoluta (discese)
@export var rotola_accel := 26.0
@export var rotola_attrito := 5.0
@export var pendenza_discesa := 1.25
@export var pendenza_salita := 0.55
@export var rimbalzo_soglia := 9.0
@export var rimbalzo_resa := 0.8
@export var velocita_colpo := 30.0
@export var mine_max := 3

const RAGGIO_SFERA := 0.45
const ALTEZZA := 1.8

var raccolta := false
var velocita_rotola := 0.0
var verso := 1  # 1 destra, -1 sinistra
var balzo_disponibile := true
var colpo_a_terra := false
var mira := Vector2.RIGHT
var punto_ripartenza := Vector3.ZERO
var colpi_subiti := 0
var bersagli_abbattuti := 0
var scivola := false

var _coyote := 0.0
var _salto_in_memoria := 0.0
var _ricarica := 0.0
var _muro_dir := 0  # da che lato c'è un muro (per la scivolata), con tolleranza
var _muro_timer := 0.0
var _blocco_input := 0.0
var _invulnerabile := 0.0
var _mine: Array[Node] = []

var _forma_piedi: CollisionShape3D
var _forma_sfera: CollisionShape3D
var _corpo: Node3D
var _sfera: Node3D
var _cannone: Node3D
var _lanterna: OmniLight3D


func _ready() -> void:
	axis_lock_linear_z = true
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50)
	add_to_group("giocatrice")
	_costruisci()


func _costruisci() -> void:
	_forma_piedi = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = ALTEZZA
	_forma_piedi.shape = cap
	_forma_piedi.position.y = ALTEZZA * 0.5
	add_child(_forma_piedi)

	_forma_sfera = CollisionShape3D.new()
	var sf := SphereShape3D.new()
	sf.radius = RAGGIO_SFERA
	_forma_sfera.shape = sf
	_forma_sfera.position.y = RAGGIO_SFERA
	_forma_sfera.disabled = true
	add_child(_forma_sfera)

	# Segnaposto in piedi: corpo di bronzo, mantello sabbia, visiera ambra.
	_corpo = Node3D.new()
	add_child(_corpo)
	_mesh(_corpo, _capsula(0.38, 1.3), Colori.BRONZO, Vector3(0, 0.75, 0))
	_mesh(_corpo, _scatola(Vector3(0.5, 0.45, 0.5)), Colori.BRONZO.darkened(0.2), Vector3(0, 1.55, 0))
	_mesh(_corpo, _scatola(Vector3(0.12, 0.1, 0.42)), Colori.AMBRA, Vector3(0.24, 1.58, 0), 3.0)
	_mesh(_corpo, _scatola(Vector3(0.12, 0.9, 0.7)), Colori.SABBIA_SCURA, Vector3(-0.3, 1.0, 0))
	_cannone = Node3D.new()
	_cannone.position = Vector3(0, 1.2, 0)
	_corpo.add_child(_cannone)
	_mesh(_cannone, _scatola(Vector3(0.8, 0.18, 0.18)), Colori.BRONZO.lightened(0.2), Vector3(0.45, 0, 0))

	# Segnaposto in forma raccolta: sfera di scaglie con fascia luminosa.
	_sfera = Node3D.new()
	_sfera.position.y = RAGGIO_SFERA
	_sfera.visible = false
	add_child(_sfera)
	var sm := SphereMesh.new()
	sm.radius = RAGGIO_SFERA
	sm.height = RAGGIO_SFERA * 2
	sm.radial_segments = 12
	sm.rings = 6
	_mesh(_sfera, sm, Colori.BRONZO)
	_mesh(_sfera, _scatola(Vector3(0.95, 0.1, 0.5)), Colori.AMBRA, Vector3.ZERO, 3.0)
	_mesh(_sfera, _scatola(Vector3(0.1, 0.95, 0.5)), Colori.BRONZO.darkened(0.35))

	_lanterna = OmniLight3D.new()
	_lanterna.light_color = Colori.AMBRA
	_lanterna.light_energy = 1.2
	_lanterna.omni_range = 5.0
	_lanterna.position = Vector3(0, 1.2, 1.0)
	add_child(_lanterna)


func _physics_process(delta: float) -> void:
	var ix := Input.get_axis("sinistra", "destra")
	var iy := Input.get_axis("giu", "su")
	if _blocco_input > 0.0:
		ix = 0.0
		_blocco_input -= delta
	_ricarica -= delta
	_invulnerabile -= delta
	_salto_in_memoria -= delta
	if Input.is_action_just_pressed("salto"):
		_salto_in_memoria = memoria_salto

	var vuole_rotolare := Input.is_action_pressed("rotola")
	if vuole_rotolare and not raccolta:
		_raccogli()
	elif not vuole_rotolare and raccolta and puo_alzarsi():
		_alzati()

	if raccolta:
		_fisica_raccolta(delta, ix)
	else:
		_fisica_in_piedi(delta, ix, iy)

	if Input.is_action_just_pressed("ricomincia") or global_position.y < -25.0:
		riparti()
	_aggiorna_aspetto(delta)


# --- In piedi ----------------------------------------------------------------

func _fisica_in_piedi(delta: float, ix: float, iy: float) -> void:
	var a_terra := is_on_floor()
	if a_terra:
		_coyote = tempo_coyote
		balzo_disponibile = true
	else:
		_coyote -= delta

	var ferma := Input.is_action_pressed("mira_ferma") and a_terra
	var obiettivo := 0.0 if ferma else ix * velocita_corsa
	velocity.x = move_toward(velocity.x, obiettivo, (accel_terra if a_terra else accel_aria) * delta)
	if absf(ix) > 0.3:
		verso = 1 if ix > 0 else -1

	velocity.y -= gravita * delta

	# Muro accanto (con un attimo di tolleranza per il salto dal muro).
	_muro_timer -= delta
	if not a_terra and is_on_wall():
		var n := get_wall_normal()
		if absf(n.x) > 0.7:
			_muro_dir = -1 if n.x > 0 else 1
			_muro_timer = 0.12
	if _muro_timer <= 0.0:
		_muro_dir = 0
	scivola = false
	if _muro_dir != 0 and not a_terra and signf(ix) == _muro_dir and velocity.y < -scivolata_max:
		velocity.y = -scivolata_max
		scivola = true

	if _salto_in_memoria > 0.0:
		if _coyote > 0.0:
			velocity.y = velocita_salto
			_coyote = 0.0
			_salto_in_memoria = 0.0
		elif _muro_dir != 0:
			velocity.y = velocita_salto
			velocity.x = -_muro_dir * spinta_muro
			verso = -_muro_dir
			_muro_dir = 0
			_muro_timer = 0.0
			_blocco_input = 0.14
			_salto_in_memoria = 0.0
		elif balzo_disponibile:
			var d := _direzione_8(ix, iy)
			if d == Vector2.ZERO:
				d = Vector2(0, 1)  # in alto (qui Y cresce verso l'alto)
			velocity.x = d.x * velocita_balzo
			velocity.y = d.y * velocita_balzo
			balzo_disponibile = false
			_salto_in_memoria = 0.0

	if Input.is_action_just_released("salto") and velocity.y > 0.0:
		velocity.y *= taglio_salto
	velocity.y = maxf(velocity.y, -caduta_max)

	# Mira in 8 direzioni. A terra, giù da solo non mira in basso (serve Mira ferma).
	var my := iy
	if a_terra and my < 0.0 and not ferma:
		my = 0.0
	mira = _direzione_8(ix, my)
	if mira == Vector2.ZERO:
		mira = Vector2(verso, 0)
	if mira.x != 0.0:
		verso = 1 if mira.x > 0 else -1
	if Input.is_action_pressed("sparo") and _ricarica <= 0.0:
		_spara()

	move_and_slide()
	_controlla_contatti()


func _direzione_8(x: float, y: float) -> Vector2:
	var sx := 0.0 if absf(x) < 0.4 else signf(x)
	var sy := 0.0 if absf(y) < 0.4 else signf(y)
	return Vector2(sx, sy).normalized()


## Rosa di schegge, livello 1: un ventaglio di 3 colpi.
func _spara() -> void:
	_ricarica = cadenza
	var origine := global_position + Vector3(0, 1.2, 0) + Vector3(mira.x, mira.y, 0) * 0.8
	for gradi in [-8.0, 0.0, 8.0]:
		var d := mira.rotated(deg_to_rad(gradi))
		var p := Proiettile.new()
		p.direzione = Vector3(d.x, d.y, 0)
		get_parent().add_child(p)
		p.global_position = origine


# --- Forma raccolta ------------------------------------------------------------

func _raccogli() -> void:
	raccolta = true
	colpo_a_terra = false
	_forma_piedi.disabled = true
	_forma_sfera.disabled = false
	velocita_rotola = velocity.x
	floor_stop_on_slope = false
	floor_snap_length = 0.6  # la sfera resta incollata al suolo anche sui cambi di pendenza


func _alzati() -> void:
	raccolta = false
	colpo_a_terra = false
	_forma_piedi.disabled = false
	_forma_sfera.disabled = true
	velocity.x = clampf(velocity.x, -velocita_corsa * 1.3, velocita_corsa * 1.3)
	floor_stop_on_slope = true
	floor_snap_length = 0.3


## C'è spazio per tornare in piedi? (nel cunicolo no)
func puo_alzarsi() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = ALTEZZA - 0.1
	q.shape = cap
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0, ALTEZZA * 0.5 + 0.08, 0))
	q.collision_mask = 1
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _fisica_raccolta(delta: float, ix: float) -> void:
	var a_terra := is_on_floor()
	if a_terra:
		if colpo_a_terra:
			_atterraggio_colpo()
		balzo_disponibile = true
		var n := get_floor_normal()
		var t := Vector3(n.y, -n.x, 0)  # tangente al suolo, verso +X
		# La pendenza accelera in discesa e frena in salita.
		var spinta_pendenza := -gravita * t.y
		var in_discesa := signf(spinta_pendenza) == signf(velocita_rotola) or absf(velocita_rotola) < 0.5
		velocita_rotola += spinta_pendenza * (pendenza_discesa if in_discesa else pendenza_salita) * delta
		if absf(ix) > 0.3:
			if signf(ix) != signf(velocita_rotola) or absf(velocita_rotola) < rotola_max:
				velocita_rotola += ix * rotola_accel * delta
			verso = 1 if ix > 0 else -1
		else:
			velocita_rotola = move_toward(velocita_rotola, 0.0, rotola_attrito * delta)
		velocita_rotola = clampf(velocita_rotola, -rotola_tetto, rotola_tetto)
		velocity = t * velocita_rotola
		if _salto_in_memoria > 0.0:
			velocity.y += velocita_salto * 0.7
			_salto_in_memoria = 0.0
	else:
		velocity.y -= gravita * delta
		velocity.y = maxf(velocity.y, -(velocita_colpo if colpo_a_terra else caduta_max))
		if not colpo_a_terra:
			if absf(ix) > 0.3 and (signf(ix) != signf(velocity.x) or absf(velocity.x) < rotola_max):
				velocity.x += ix * rotola_accel * 0.5 * delta
			if Input.is_action_just_pressed("giu"):
				colpo_a_terra = true
				velocity = Vector3(0, -velocita_colpo, 0)
		velocita_rotola = velocity.x

	# Mine a scaglia: in forma raccolta Sparo lascia una mina.
	if Input.is_action_just_pressed("sparo"):
		_lascia_mina()

	var vx_prima := velocity.x
	move_and_slide()
	if is_on_wall():
		var nx := get_wall_normal().x
		if absf(nx) > 0.7 and signf(vx_prima) == -signf(nx):
			if absf(vx_prima) >= rimbalzo_soglia:
				velocita_rotola = -vx_prima * rimbalzo_resa
				velocity.x = velocita_rotola
			else:
				velocita_rotola = 0.0
	_controlla_contatti()


func _atterraggio_colpo() -> void:
	colpo_a_terra = false
	# Il pavimento appena toccato, se è sale incrinato, si sfonda.
	for i in get_slide_collision_count():
		var c := get_slide_collision(i).get_collider()
		if c and c.is_in_group("fragile"):
			sfonda(c)
	onda_urto(global_position, 2.5)
	velocity.y = 0.0


func _lascia_mina() -> void:
	_mine = _mine.filter(func(m): return is_instance_valid(m))
	if _mine.size() >= mine_max:
		return
	var m := Mina.new()
	get_parent().add_child(m)
	m.global_position = global_position + Vector3(0, 0.3, 0)
	_mine.append(m)


# --- Danni, contatti, ripartenza ----------------------------------------------

## Danneggia bersagli e sfonda il sale incrinato entro un raggio.
func onda_urto(centro: Vector3, raggio: float) -> void:
	for b in get_tree().get_nodes_in_group("bersaglio"):
		if b.global_position.distance_to(centro) < raggio + 0.8:
			b.colpisci(5)
	for f in get_tree().get_nodes_in_group("fragile"):
		if _distanza_da_blocco(f, centro) < raggio:
			sfonda(f)


func _distanza_da_blocco(blocco: Node3D, p: Vector3) -> float:
	var forma: BoxShape3D = blocco.get_child(0).shape
	var locale := blocco.global_transform.affine_inverse() * p
	var mezzo := forma.size * 0.5
	var vicino := locale.clamp(-mezzo, mezzo)
	return (locale - vicino).length()


func sfonda(blocco: Node) -> void:
	if blocco.is_in_group("fragile"):
		blocco.remove_from_group("fragile")
		blocco.queue_free()


func _controlla_contatti() -> void:
	# I bersagli sono aree: il contatto lo controlla il bersaglio stesso.
	pass


## Chiamata dai bersagli al contatto.
func tocca_nemico(nemico: Node3D) -> void:
	if raccolta:
		nemico.colpisci(10)  # immunità al contatto: in forma raccolta il danno lo subisce il nemico
		return
	if _invulnerabile > 0.0:
		return
	_invulnerabile = 1.0
	colpi_subiti += 1
	var lato := signf(global_position.x - nemico.global_position.x)
	if lato == 0.0:
		lato = -verso
	velocity = Vector3(lato * 8.0, 8.0, 0)
	_blocco_input = 0.25


func riparti() -> void:
	if raccolta:
		_alzati()
	global_position = punto_ripartenza
	velocity = Vector3.ZERO
	velocita_rotola = 0.0


# --- Aspetto -------------------------------------------------------------------

func _aggiorna_aspetto(delta: float) -> void:
	_corpo.visible = not raccolta
	_sfera.visible = raccolta
	_corpo.rotation.y = 0.0 if verso > 0 else PI
	_cannone.rotation.z = atan2(mira.y, absf(mira.x)) if mira.x != 0.0 else signf(mira.y) * PI * 0.5
	if raccolta:
		_sfera.rotate_z(-velocity.x / RAGGIO_SFERA * delta)
	var lampeggia := _invulnerabile > 0.0 and int(_invulnerabile * 12.0) % 2 == 0
	_corpo.visible = _corpo.visible and not lampeggia
	_sfera.visible = _sfera.visible and not lampeggia


func _mesh(padre: Node3D, m: Mesh, c: Color, pos := Vector3.ZERO, emissione := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Colori.materiale(c, emissione)
	mi.position = pos
	padre.add_child(mi)
	return mi


func _capsula(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	return c


func _scatola(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b
