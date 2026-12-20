extends Node2D
## Zona di prova in 2D: un percorso a stazioni, ognuna dedicata a un movimento.
## Le coordinate del percorso sono in unità (U = 29 pixel) con la Y verso l'alto,
## e la funzione u() le converte in pixel dello schermo.

const U := 29.0
const Giocatrice := preload("res://scripts/giocatrice.gd")
const Mostro := preload("res://scripts/mostro.gd")
const Salvataggio := preload("res://scripts/salvataggio.gd")
const Hud := preload("res://scripts/hud.gd")

var nives: CharacterBody2D
var camera: Camera2D
var cartelli: Array = []
var _materiali := {}
var _anticipo := 0.0


static func u(x: float, y: float) -> Vector2:
	return Vector2(x * U, -y * U)


func _ready() -> void:
	var sfondo := Sfondo.new()
	add_child(sfondo)
	_percorso()
	nives = Giocatrice.new()
	nives.name = "Nives"
	add_child(nives)
	nives.global_position = u(-8, 0)
	nives.punto_ripartenza = nives.global_position
	camera = Camera2D.new()
	add_child(camera)
	camera.global_position = nives.global_position
	sfondo.camera = camera
	_vento()
	var hud := Hud.new()
	hud.layer = 5
	hud.nives = nives
	hud.cartelli = cartelli
	add_child(hud)


func _physics_process(delta: float) -> void:
	# Telecamera: segue Nives con un po' di anticipo nella direzione di corsa.
	_anticipo = lerpf(_anticipo, nives.verso * 2.0 * U + nives.velocity.x * 0.15, delta * 2.0)
	var meta := nives.global_position + Vector2(_anticipo, -1.6 * U)
	camera.global_position = camera.global_position.lerp(meta, clampf(delta * 6.0, 0.0, 1.0))
	camera.offset = Vector2.ZERO
	if Effetti.scossa > 0.0:
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * Effetti.scossa * 8.0
		Effetti.scossa = maxf(Effetti.scossa - delta * 2.0, 0.0)


# --- Percorso di prova (stesse stazioni del prototipo 3D) ------------------------

func _percorso() -> void:
	# Stazione 1: corsa, salto, mira in 8 direzioni.
	_suolo(-15, 20, 0)
	_blocco(Vector2(-15.5, 5), Vector2(1, 14), "sale")
	_cartello(-6, "1. Corri, salta (tieni premuto per saltare più in alto), spara. Tieni Mira ferma per mirare in 8 direzioni da fermo.")
	_mostro("scarabeo", Vector2(6, 0))
	_mostro("falena", Vector2(11, 4.0))
	_mostro("falena", Vector2(2, 6.5))
	_mostro("falena", Vector2(16, 2.0))
	for i in 5:
		_mostro("rondine", Vector2(4 + i * 1.2, 8.5 + (i % 2) * 0.6))
	_salvataggio(Vector2(-11, 0))

	# Stazione 2: la duna. In forma raccolta si accelera in discesa.
	_rampa(Vector2(20, 0), Vector2(34, -6))
	_cartello(17, "2. Tieni premuto Rotola: in discesa la sfera accelera.")

	# Stazione 3: il cunicolo, alto meno di Nives in piedi. Si passa solo rotolando.
	_suolo(34, 58, -6)
	_blocco(Vector2(46, -1.35), Vector2(8, 6.7), "sale")
	_mostro("scarabeo", Vector2(38, -6))
	_cartello(37, "3. Il cunicolo: si passa solo in forma raccolta. Rotolando travolgi i nemici senza subire danno.")
	_salvataggio(Vector2(36, -6))

	# Stazione 4: rampa e fossato.
	_rampa(Vector2(58, -6), Vector2(62, -3.2))
	_salvataggio(Vector2(53, -6))
	_cartello(54, "4. Slancio: arriva sulla rampa a tutta velocità. Se cadi, riparti dall'ultima lanterna.")
	_suolo(74, 96, -3.2)

	# Stazione 5: il pozzo.
	_salvataggio(Vector2(78, -3.2))
	_blocco(Vector2(93, 5.0), Vector2(1, 12), "sale")
	_blocco(Vector2(97, 2.9), Vector2(2, 12.2), "sale")
	_cartello(84, "5. Nel pozzo: spingi contro il muro per scivolare, poi salta per rimbalzare sull'altro. In aria hai un secondo salto, orientabile in 8 direzioni.")

	# Stazione 6: colpo a terra.
	_blocco(Vector2(99.5, 8.5), Vector2(3, 1), "sale")
	_blocco(Vector2(108.25, 8.5), Vector2(8.5, 1), "sale")
	_blocco(Vector2(102.5, 8.5), Vector2(3, 1), "fragile")
	_salvataggio(Vector2(99.5, 9))
	_blocco(Vector2(112.5, 7.4), Vector2(1, 15.2), "sale")
	_cartello(98, "6. Colpo a terra: in aria e in forma raccolta premi Giù. Il sale incrinato si sfonda.")
	_mostro("cannoniere", Vector2(108, -3.2))
	_suolo(96, 113, -3.2)

	# Stazione 7: mine.
	_blocco(Vector2(112.5, -1.7), Vector2(1, 3), "fragile")
	_cartello(104, "7. In forma raccolta, Sparo lascia una mina: esplode dopo 2 secondi e apre il muro incrinato.")
	_suolo(113, 135, -3.2)
	_salvataggio(Vector2(116, -3.2))
	_blocco(Vector2(135.5, 3), Vector2(1, 16), "sale")
	_cartello(118, "Fine del percorso. Prova a rifarlo più in fretta.")
	_mostro("verme", Vector2(121, -3.2))
	_mostro("falena", Vector2(125, 1.5))
	_mostro("corazza", Vector2(130, -3.2))
	_mostro("scarabeo", Vector2(84, -3.2))


## Un tratto di terreno da x0 a x1 con la cima a quota y; scende in profondità
## così sotto non si vede il vuoto.
func _suolo(x0: float, x1: float, y: float) -> void:
	_blocco(Vector2((x0 + x1) * 0.5, y - 7.0), Vector2(x1 - x0, 14.0), "sabbia")


func _blocco(centro: Vector2, misura: Vector2, tipo := "sabbia", angolo := 0.0) -> StaticBody2D:
	var corpo := StaticBody2D.new()
	corpo.position = u(centro.x, centro.y)
	corpo.rotation = -angolo
	var forma := CollisionShape2D.new()
	var rett := RectangleShape2D.new()
	rett.size = misura * U
	forma.shape = rett
	corpo.add_child(forma)
	var poli := Polygon2D.new()
	var m := misura * U * 0.5
	poli.polygon = PackedVector2Array([Vector2(-m.x, -m.y), Vector2(m.x, -m.y), Vector2(m.x, m.y), Vector2(-m.x, m.y)])
	poli.material = _materiale(tipo, m.y)
	corpo.add_child(poli)
	if tipo == "fragile":
		corpo.add_to_group("fragile")
	add_child(corpo)
	return corpo


func _materiale(tipo: String, mezza: float) -> ShaderMaterial:
	var chiave := "%s_%d" % [tipo, int(mezza)]
	if _materiali.has(chiave):
		return _materiali[chiave]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/roccia.gdshader")
	mat.set_shader_parameter("mezza_altezza", mezza)
	if tipo == "sale":
		mat.set_shader_parameter("col_chiaro", Color(0.86, 0.80, 0.72))
		mat.set_shader_parameter("col_medio", Color(0.74, 0.66, 0.58))
		mat.set_shader_parameter("col_scuro", Color(0.56, 0.48, 0.42))
		mat.set_shader_parameter("col_crepa", Color(0.3, 0.22, 0.2))
		mat.set_shader_parameter("cella", 0.6)
	elif tipo == "fragile":
		mat.set_shader_parameter("col_chiaro", Color(0.84, 0.72, 0.64))
		mat.set_shader_parameter("col_medio", Color(0.72, 0.6, 0.54))
		mat.set_shader_parameter("crepe", 1.0)
		mat.set_shader_parameter("cella", 0.5)
	_materiali[chiave] = mat
	return mat


## Piano inclinato la cui superficie va da `da` ad `a` (unità, Y in alto).
func _rampa(da: Vector2, a: Vector2, spessore := 12.0) -> void:
	var dir := a - da
	var ang := dir.angle()
	var normale := Vector2(-sin(ang), cos(ang))
	# la superficie scende di un pixel: così il bordo del terreno vicino non fa da gradino
	var centro := (da + a) * 0.5 - normale * (spessore * 0.5 + 0.03)
	_blocco(centro, Vector2(dir.length() + 0.05, spessore), "sabbia", ang)


func _mostro(specie: String, pos: Vector2) -> void:
	var m := Mostro.new()
	m.specie = specie
	m.position = u(pos.x, pos.y)
	add_child(m)


func _salvataggio(pos: Vector2) -> void:
	var s := Salvataggio.new()
	s.position = u(pos.x, pos.y)
	add_child(s)


## Le indicazioni delle stazioni compaiono in alto quando Nives ci arriva.
func _cartello(x: float, testo: String) -> void:
	cartelli.append([x * U - 4.0 * U, testo])


## Sabbia trasportata dal vento, davanti a tutto.
func _vento() -> void:
	var strato := CanvasLayer.new()
	strato.layer = 3
	add_child(strato)
	var v := CPUParticles2D.new()
	v.position = Vector2(700, 180)
	v.amount = 70
	v.lifetime = 1.4
	v.preprocess = 1.4
	v.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	v.emission_rect_extents = Vector2(40, 190)
	v.direction = Vector2(-1, 0.06)
	v.spread = 4.0
	v.gravity = Vector2.ZERO
	v.initial_velocity_min = 420.0
	v.initial_velocity_max = 620.0
	v.scale_amount_min = 1.0
	v.scale_amount_max = 2.0
	v.color = Color(1.0, 0.88, 0.66, 0.55)
	strato.add_child(v)
