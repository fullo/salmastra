extends Node3D
## Costruisce la zona di prova: un percorso a stazioni, ognuna dedicata a un movimento.
## Tutta la geometria è fatta di scatole segnaposto, così si modifica qui in un punto solo.

const Giocatrice := preload("res://scripts/giocatrice.gd")
const Bersaglio := preload("res://scripts/bersaglio.gd")
const Salvataggio := preload("res://scripts/salvataggio.gd")
const Telecamera := preload("res://scripts/telecamera.gd")
const Hud := preload("res://scripts/hud.gd")

const PROFONDITA := 4.0  # spessore dei blocchi sul piano di gioco (asse Z)

var nives: CharacterBody3D


func _ready() -> void:
	_ambiente()
	_percorso()
	_sfondo()
	nives = Giocatrice.new()
	nives.name = "Nives"
	add_child(nives)
	nives.global_position = Vector3(-8, 0.05, 0)
	nives.punto_ripartenza = nives.global_position
	var cam := Telecamera.new()
	cam.bersaglio = nives
	add_child(cam)
	# Filtro finale a 16 bit sopra la scena, sotto le scritte.
	var filtro_strato := CanvasLayer.new()
	filtro_strato.layer = 0
	var filtro := ColorRect.new()
	filtro.set_anchors_preset(Control.PRESET_FULL_RECT)
	filtro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/sedici_bit.gdshader")
	filtro.material = fm
	filtro_strato.add_child(filtro)
	add_child(filtro_strato)
	var hud := Hud.new()
	hud.layer = 2
	hud.nives = nives
	hud.cartelli = cartelli
	add_child(hud)


# --- Ambiente: cielo color rame, luce calda, foschia di polvere --------------------

func _ambiente() -> void:
	var cielo_mat := ShaderMaterial.new()
	cielo_mat.shader = load("res://shaders/cielo.gdshader")
	var cielo := Sky.new()
	cielo.sky_material = cielo_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = cielo
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.45, 0.42)  # ombre calde, appena violacee
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.85
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.95
	env.adjustment_contrast = 1.08
	# Foschia di polvere: i piani lontani si sciolgono nel colore dell'orizzonte.
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.46, 0.42)
	env.fog_density = 0.005
	env.fog_sky_affect = 0.0
	env.fog_height = -4.0
	env.fog_height_density = 0.04
	# Bagliore: lanterne, cristalli, proiettili ed esplosioni.
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# Sole basso e radente davanti alla telecamera, quasi controluce.
	var sole := DirectionalLight3D.new()
	sole.light_color = Color(1.0, 0.82, 0.6)
	sole.light_energy = 0.8
	sole.shadow_enabled = true
	sole.directional_shadow_max_distance = 60.0
	sole.rotation_degrees = Vector3(-40, -20, 0)  # da davanti a sinistra, come nel riferimento
	add_child(sole)
	# Luce di taglio fredda da dietro la telecamera, per staccare le figure dallo sfondo.
	var taglio := DirectionalLight3D.new()
	taglio.light_color = Color(0.55, 0.55, 1.0)
	taglio.light_energy = 0.2
	taglio.rotation_degrees = Vector3(-35, -15, 0)
	add_child(taglio)


# --- Percorso di prova ---------------------------------------------------------

func _percorso() -> void:
	# Stazione 1: corsa, salto, mira in 8 direzioni.
	_blocco(Vector3(2.5, -1, 0), Vector3(35, 2, PROFONDITA))
	_blocco(Vector3(-15.5, 5, 0), Vector3(1, 14, PROFONDITA), Colori.SALE)  # muro di inizio
	_cartello(Vector3(-6, 3.2, 0), "1. Corri, salta (tieni premuto per saltare più in alto), spara.\nTieni Mira ferma per mirare in 8 direzioni da fermo.")
	_bersaglio(Vector3(6, 0, 0))
	_bersaglio(Vector3(11, 4.0, 0), true)
	_bersaglio(Vector3(2, 6.5, 0), true)
	_bersaglio(Vector3(16, 1.6, 0), true)
	_salvataggio(Vector3(-11, 0, 0))

	# Stazione 2: la duna. In forma raccolta si accelera in discesa.
	_rampa(Vector2(20, 0), Vector2(34, -6))
	_blocco(Vector3(27, -10, 0), Vector3(14, 8, PROFONDITA), Colori.SABBIA_SCURA)
	_cartello(Vector3(17, 3.2, 0), "2. Tieni premuto Rotola: in discesa la sfera accelera.")

	# Stazione 3: il cunicolo, alto mezzo personaggio. Si passa solo rotolando.
	_blocco(Vector3(46, -7, 0), Vector3(24, 2, PROFONDITA))
	_blocco(Vector3(46, -1.4, 0), Vector3(8, 6.8, PROFONDITA), Colori.SALE)
	_bersaglio(Vector3(38, -6, 0))
	_cartello(Vector3(37, -2.0, 0), "3. Il cunicolo: si passa solo in forma raccolta.\nRotolando travolgi i nemici senza subire danno.")
	_salvataggio(Vector3(36, -6, 0))

	# Stazione 4: rampa e fossato. Con lo slancio della duna si salta dall'altra parte.
	_rampa(Vector2(58, -6), Vector2(62, -3.2))
	_blocco(Vector3(60, -10, 0), Vector3(4, 8, PROFONDITA), Colori.SABBIA_SCURA)
	_salvataggio(Vector3(53, -6, 0))
	_cartello(Vector3(54, -2.4, 0), "4. Slancio: arriva sulla rampa a tutta velocità.\nSe cadi, riparti dall'ultima lanterna.")
	_blocco(Vector3(85, -4.2, 0), Vector3(22, 2, PROFONDITA))  # atterraggio, da x 74 a x 96

	# Stazione 5: il pozzo. Scivola sulla parete e salta da un muro all'altro.
	_salvataggio(Vector3(78, -3.2, 0))
	_blocco(Vector3(93, 5.0, 0), Vector3(1, 12, PROFONDITA), Colori.SALE)  # muro sinistro, da y -1 a 11 (pozzo largo 2,5)
	_blocco(Vector3(97, 2.9, 0), Vector3(2, 12.2, PROFONDITA), Colori.SALE)  # muro destro, fino a y 9
	_cartello(Vector3(84, 1.5, 0), "5. Nel pozzo: spingi contro il muro per scivolare,\npoi salta per rimbalzare sull'altro. In aria hai un secondo salto,\norientabile in 8 direzioni.")

	# Stazione 6: colpo a terra. In alto il pavimento è fragile.
	_blocco(Vector3(99.5, 8.5, 0), Vector3(3, 1, PROFONDITA), Colori.SALE)
	_blocco(Vector3(108.25, 8.5, 0), Vector3(8.5, 1, PROFONDITA), Colori.SALE)
	_fragile(Vector3(102.5, 8.5, 0), Vector3(3, 1, PROFONDITA))
	_salvataggio(Vector3(99.5, 9, 0))
	_blocco(Vector3(112.5, 7.4, 0), Vector3(1, 15.2, PROFONDITA), Colori.SALE)  # muro della camera, da y -0.2 a 15
	_cartello(Vector3(104, 12.5, 0), "6. Colpo a terra: in aria e in forma raccolta premi Giù.\nIl sale incrinato si sfonda.")
	_bersaglio(Vector3(107, -3.2, 0))

	# Stazione 7: mine. In forma raccolta Sparo lascia una mina che apre il muro incrinato.
	_fragile(Vector3(112.5, -1.7, 0), Vector3(1, 3, PROFONDITA))
	_blocco(Vector3(124, -4.2, 0), Vector3(22, 2, PROFONDITA))
	_cartello(Vector3(106, 2.0, 0), "7. In forma raccolta, Sparo lascia una mina:\nesplode dopo 2 secondi e apre il muro incrinato.")
	_salvataggio(Vector3(116, -3.2, 0))
	_blocco(Vector3(135.5, 3, 0), Vector3(1, 16, PROFONDITA), Colori.SALE)
	_cartello(Vector3(124, 3.0, 0), "Fine del percorso. Prova a rifarlo più in fretta.")
	for p in [Vector3(120, -3.2, 0), Vector3(125, 1.0, 0), Vector3(129, 4.0, 0), Vector3(131, -3.2, 0)]:
		_bersaglio(p, p.y > -3)

	# Il pavimento sotto il colpo a terra è la camera bassa, già coperta dall'atterraggio
	# della stazione 4 (x 74..96) e da questo tratto (x 96..112).
	_blocco(Vector3(105, -4.2, 0), Vector3(16, 2, PROFONDITA))


func _blocco(pos: Vector3, misura: Vector3, colore := Colori.SABBIA, angolo := 0.0) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	corpo.position = pos
	corpo.rotation.z = angolo
	var forma := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = misura
	forma.shape = box
	corpo.add_child(forma)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = misura
	bm.material = _materiale_per(colore, misura.y * 0.5)
	mesh.mesh = bm
	corpo.add_child(mesh)
	add_child(corpo)
	return corpo


func _materiale_per(colore: Color, mezza: float) -> Material:
	if colore == Colori.SALE:
		return Materiali.sale(mezza)
	if colore == Colori.SALE_FRAGILE:
		return Materiali.sale_incrinato(mezza)
	if colore == Colori.SABBIA_SCURA:
		return Materiali.sabbia(mezza, 0.0)
	return Materiali.sabbia(mezza)


## Piano inclinato la cui superficie va da `da` ad `a` (coordinate X, Y).
func _rampa(da: Vector2, a: Vector2, spessore := 6.0) -> void:
	var dir := a - da
	var lung := dir.length()
	var ang := dir.angle()
	var normale := Vector2(-sin(ang), cos(ang))
	# La superficie scende di 2 cm: così il bordo del terreno vicino non fa da gradino.
	var centro := (da + a) * 0.5 - normale * (spessore * 0.5 + 0.02)
	_blocco(Vector3(centro.x, centro.y, 0), Vector3(lung + 0.05, spessore, PROFONDITA), Colori.SABBIA, ang)


func _fragile(pos: Vector3, misura: Vector3) -> void:
	var c := _blocco(pos, misura, Colori.SALE_FRAGILE)
	c.add_to_group("fragile")


func _bersaglio(pos: Vector3, sospeso := false) -> void:
	var b := Bersaglio.new()
	b.sospeso = sospeso
	b.position = pos  # prima di add_child: il bersaglio sospeso oscilla intorno a questo punto
	add_child(b)


func _salvataggio(pos: Vector3) -> void:
	var s := Salvataggio.new()
	add_child(s)
	s.global_position = pos


## Le indicazioni delle stazioni compaiono in alto quando Nives ci arriva
## (a 480x270 le scritte nel mondo 3D non si leggerebbero).
var cartelli: Array = []


func _cartello(pos: Vector3, testo: String) -> void:
	cartelli.append([pos.x - 4.0, testo.replace("\n", " ")])


# --- Piani di profondità: relitti, scheletri di navi, cristalli, il faro spento ---

func _sfondo() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var sabbia := Materiali.sabbia(5.0, 0.0)
	var lontano := Colori.materiale(Color(0.34, 0.2, 0.2))  # mese lontane, color malva scuro
	var sale := Materiali.sabbia(4.0)

	# Piano 3 (z -10): scafi incagliati, coste di sale e cristalli vicini.
	for i in 8:
		var x := -6.0 + i * 20.0 + rng.randf_range(-4, 4)
		_scafo(Vector3(x, -7.0 + rng.randf_range(-1, 1), -11), rng.randf_range(0.8, 1.3), rng.randf_range(-0.35, 0.35), rng)
	for i in 14:
		var x := -12.0 + i * 11.0 + rng.randf_range(-3, 3)
		_grappolo_cristalli(Vector3(x, -6.5 + rng.randf_range(-1, 2), -6.5 + rng.randf_range(-1.5, 1)), rng.randf_range(0.6, 1.4), rng)
	for i in 10:
		var x := -10.0 + i * 16.0 + rng.randf_range(-3, 3)
		var h := rng.randf_range(5, 12)
		_decoro_mat(Vector3(x, -9 + h * 0.5, -16), Vector3(rng.randf_range(2, 4), h, 3), sale, rng.randf_range(-0.1, 0.1))

	# Piano 2 (z -40): scheletri di grandi navi, le costole contro il cielo.
	for i in 5:
		_scheletro(Vector3(-10 + i * 38.0 + rng.randf_range(-6, 6), -6, -42), rng.randf_range(1.3, 2.0), rng)
	_decoro_mat(Vector3(60, -14, -45), Vector3(500, 10, 40), sabbia)

	# Piano 1 (z -110): dune lontane e mesa di sale.
	for i in 16:
		var x := -80.0 + i * 22.0 + rng.randf_range(-8, 8)
		var h := rng.randf_range(8, 26)
		var w := rng.randf_range(14, 30)
		_decoro_mat(Vector3(x, -12 + h * 0.5, -110), Vector3(w, h, 10), lontano)
		_decoro_mat(Vector3(x + rng.randf_range(-3, 3), -12 + h + 1.5, -110), Vector3(w * 0.55, 3, 10), lontano)  # gradino della mesa

	# Il faro spento all'orizzonte, controluce.
	_faro(Vector3(170, -10, -95))

	# Primo piano (z +5): catene e cristalli scuri che passano davanti alla telecamera.
	for i in 6:
		var x := 6.0 + i * 24.0 + rng.randf_range(-4, 4)
		_decoro_mat(Vector3(x, -8, 5.0), Vector3(0.35, 10, 0.35), Materiali.metallo(0.9), rng.randf_range(-0.25, 0.25))
		_grappolo_cristalli(Vector3(x + 3, -6.5, 5.5), 1.6, rng)

	# Sabbia trasportata dal vento, sempre intorno alla telecamera.
	var vento := CPUParticles3D.new()
	vento.amount = 260
	vento.lifetime = 2.5
	vento.preprocess = 2.5
	vento.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	vento.emission_box_extents = Vector3(30, 12, 8)
	vento.direction = Vector3(-1, -0.08, 0)
	vento.spread = 6.0
	vento.gravity = Vector3.ZERO
	vento.initial_velocity_min = 14.0
	vento.initial_velocity_max = 24.0
	vento.scale_amount_min = 0.5
	vento.scale_amount_max = 1.4
	var granello := QuadMesh.new()
	granello.size = Vector2(0.35, 0.03)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(1.0, 0.85, 0.6, 0.55)
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	granello.material = gm
	vento.mesh = granello
	vento.local_coords = false
	vento.name = "Vento"
	add_child(vento)


## Uno scafo incagliato, inclinato nella sabbia: chiglia, fianco a pannelli, cristalli sopra.
func _scafo(pos: Vector3, scala: float, inclinazione: float, rng: RandomNumberGenerator) -> void:
	var nave := Node3D.new()
	nave.position = pos
	nave.rotation.z = inclinazione
	nave.scale = Vector3.ONE * scala
	add_child(nave)
	var lam := Materiali.metallo(rng.randf_range(0.3, 0.8))
	_parte(nave, Vector3(0, 2.0, 0), Vector3(12, 4, 3), lam)
	_parte(nave, Vector3(6.6, 2.6, 0), Vector3(2.5, 3.2, 2.6), lam, 0.0, 0.5)  # prua
	_parte(nave, Vector3(-2, 4.6, 0), Vector3(5, 1.4, 2.4), lam)  # cassero
	_parte(nave, Vector3(-1.2, 7.5, 0), Vector3(0.3, 6, 0.3), lam, 0.15)  # albero spezzato
	for k in 5:
		_parte(nave, Vector3(-5 + k * 2.4, 2.8, 1.55), Vector3(0.4, 0.4, 0.1), Materiali.cristallo(1.2))  # oblò con riflessi
	_grappolo_cristalli(pos + Vector3(rng.randf_range(-3, 3), 4.0 * scala, 0.5), 0.8, rng)


## Le costole di una grande nave, ad arco, come lo scheletro di un animale.
func _scheletro(pos: Vector3, scala: float, rng: RandomNumberGenerator) -> void:
	var lam := Materiali.metallo(0.85)
	var lunghezza := 26.0 * scala
	_parte(self, pos + Vector3(0, 0.5, 0), Vector3(lunghezza, 1.0 * scala, 1.2), lam, rng.randf_range(-0.04, 0.04))
	var costole := 9
	for c in costole:
		var cx := pos.x - lunghezza * 0.45 + c * lunghezza * 0.9 / (costole - 1)
		var altezza := scala * (7.0 + 3.0 * sin(PI * c / (costole - 1)))
		var spezzata := rng.randf() < 0.3
		var segmenti := 6 if not spezzata else 3
		for sgm in segmenti:
			var t := float(sgm) / 6.0
			var ang := lerpf(0.0, PI * 0.42, t)
			var lung := altezza / 6.0 * 1.15
			var px := cx - sin(ang) * altezza * 0.35 * t
			var py := pos.y + 1.0 + altezza * t
			_parte(self, Vector3(px, py, pos.z), Vector3(0.45 * scala, lung, 0.6), lam, ang * 0.6)


func _grappolo_cristalli(pos: Vector3, scala: float, rng: RandomNumberGenerator) -> void:
	var mat := Materiali.cristallo(rng.randf_range(1.6, 2.8))
	for k in rng.randi_range(3, 6):
		var m := MeshInstance3D.new()
		var pr := PrismMesh.new()
		var h := rng.randf_range(0.8, 2.2) * scala
		pr.size = Vector3(0.45 * scala, h, 0.45 * scala)
		pr.material = mat
		m.mesh = pr
		m.position = pos + Vector3(rng.randf_range(-0.6, 0.6) * scala, h * 0.5, rng.randf_range(-0.3, 0.3))
		m.rotation = Vector3(0, rng.randf_range(0, TAU), rng.randf_range(-0.5, 0.5))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


func _faro(pos: Vector3) -> void:
	var mat := Colori.materiale(Color(0.16, 0.08, 0.1))
	var torre := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 2.6
	cil.bottom_radius = 4.5
	cil.height = 52
	cil.material = mat
	torre.mesh = cil
	torre.position = pos + Vector3(0, 26, 0)
	add_child(torre)
	var lanterna := MeshInstance3D.new()
	var lc := CylinderMesh.new()
	lc.top_radius = 2.0
	lc.bottom_radius = 3.2
	lc.height = 5
	lc.material = mat
	lanterna.mesh = lc
	lanterna.position = pos + Vector3(0, 54.5, 0)
	add_child(lanterna)
	# la grande lente manca: al suo posto un vuoto che lascia passare il cielo
	var anello := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.2
	tm.outer_radius = 3.0
	tm.material = mat
	anello.mesh = tm
	anello.position = pos + Vector3(0, 57.5, 0)
	add_child(anello)


func _parte(padre: Node3D, pos: Vector3, misura: Vector3, mat: Material, ang := 0.0, conico := 0.0) -> void:
	var m := MeshInstance3D.new()
	if conico > 0.0:
		var pr := PrismMesh.new()
		pr.size = misura
		pr.left_to_right = 0.0
		pr.material = mat
		m.mesh = pr
		m.rotation.z = -PI * 0.5
	else:
		var bm := BoxMesh.new()
		bm.size = misura
		bm.material = mat
		m.mesh = bm
		m.rotation.z = ang
	m.position = pos
	padre.add_child(m)


func _decoro_mat(pos: Vector3, misura: Vector3, mat: Material, angolo := 0.0) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = misura
	bm.material = mat
	m.mesh = bm
	m.position = pos
	m.rotation.z = angolo
	add_child(m)


func _decoro(pos: Vector3, misura: Vector3, colore: Color, angolo := 0.0) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = misura
	bm.material = Colori.materiale(colore)
	m.mesh = bm
	m.position = pos
	m.rotation.z = angolo
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
