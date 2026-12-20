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
	var hud := Hud.new()
	hud.nives = nives
	add_child(hud)


# --- Ambiente: cielo color rame, luce calda, foschia di polvere --------------------

func _ambiente() -> void:
	var cielo_mat := ProceduralSkyMaterial.new()
	cielo_mat.sky_top_color = Color(0.55, 0.3, 0.2)
	cielo_mat.sky_horizon_color = Colori.RAME.lightened(0.35)
	cielo_mat.ground_horizon_color = Colori.SABBIA
	cielo_mat.ground_bottom_color = Colori.SABBIA_SCURA
	var cielo := Sky.new()
	cielo.sky_material = cielo_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = cielo
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Colori.RAME.lightened(0.3)
	env.fog_density = 0.008
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sole := DirectionalLight3D.new()
	sole.light_color = Color(1.0, 0.85, 0.65)
	sole.light_energy = 0.85
	sole.shadow_enabled = true
	sole.rotation_degrees = Vector3(-50, -30, 0)
	add_child(sole)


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
	bm.material = Colori.materiale(colore)
	mesh.mesh = bm
	corpo.add_child(mesh)
	add_child(corpo)
	return corpo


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


func _cartello(pos: Vector3, testo: String) -> void:
	var l := Label3D.new()
	l.text = testo
	l.position = pos + Vector3(0, 0, -2.2)
	l.font_size = 40
	l.pixel_size = 0.01
	l.modulate = Colori.SALE
	l.outline_modulate = Color(0.2, 0.12, 0.08)
	l.outline_size = 10
	add_child(l)


# --- Piani di profondità: relitti, pareti di sale, il faro spento --------------

func _sfondo() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# piano 3: scafi e pareti di sale vicine
	for i in 9:
		var x := -10.0 + i * 17.0 + rng.randf_range(-3, 3)
		var h := rng.randf_range(4, 9)
		_decoro(Vector3(x, -6 + h * 0.5, -9), Vector3(rng.randf_range(5, 9), h, 3), Colori.LEGNO.lerp(Colori.SALE, rng.randf() * 0.4), rng.randf_range(-0.25, 0.25))
	# piano 2: pianura di sale con relitti lontani
	for i in 7:
		var x := -20.0 + i * 28.0 + rng.randf_range(-5, 5)
		_decoro(Vector3(x, -8, -32), Vector3(rng.randf_range(8, 14), rng.randf_range(4, 7), 4), Colori.SALE.darkened(0.15), rng.randf_range(-0.3, 0.3))
	_decoro(Vector3(60, -12, -40), Vector3(400, 4, 60), Colori.SALE.darkened(0.1))
	# il faro spento all'orizzonte
	var faro := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 2.2
	cil.bottom_radius = 3.5
	cil.height = 40
	cil.material = Colori.materiale(Colori.BRONZO.darkened(0.3))
	faro.mesh = cil
	faro.position = Vector3(150, 8, -90)
	add_child(faro)
	# primo piano: sartiame spezzato, davanti alla scena
	for i in 4:
		_decoro(Vector3(8 + i * 38.0, -4, 4.5), Vector3(0.12, 7, 0.12), Colori.LEGNO.darkened(0.4), rng.randf_range(-0.15, 0.15))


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
