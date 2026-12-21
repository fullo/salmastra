class_name LivelloBase
extends Node2D
## Base comune dei livelli: costruttori di terreno, creature, casse, lanterne,
## telecamera che segue Nives, interfaccia e vento.
## Le coordinate dei livelli sono in unità (U = 29 pixel) con la Y verso l'alto,
## e la funzione u() le converte in pixel dello schermo.

const U := 29.0
const Giocatrice := preload("res://scripts/giocatrice.gd")
const Mostro := preload("res://scripts/mostro.gd")
const Salvataggio := preload("res://scripts/salvataggio.gd")
const Cassa := preload("res://scripts/cassa.gd")
const Premio := preload("res://scripts/premio.gd")
const Hud := preload("res://scripts/hud.gd")
const Falsa := preload("res://scripts/falsa.gd")
const Passaggio := preload("res://scripts/passaggio.gd")
const Stormo := preload("res://scripts/stormo.gd")
const Segreto := preload("res://scripts/segreto.gd")

var nives: CharacterBody2D
var camera: Camera2D
var hud: CanvasLayer
var sfondo: Node
var cartelli: Array = []
var ricompaiono := false  # nella zona di prova le creature tornano dopo 3 secondi
var partenza := Vector2.ZERO  # in unità
var limiti := Rect2(-100000, -100000, 200000, 200000)  # limiti della telecamera, in pixel
var armi_da_trovare: Array = []  # armi i cui pezzi si trovano nei segreti da questo livello in poi
var _materiali := {}
var _anticipo := 0.0


static func u(x: float, y: float) -> Vector2:
	return Vector2(x * U, -y * U)


func _ready() -> void:
	if not Partita.in_gioco():
		Partita.nuova_partita()
	sfondo = _crea_sfondo()
	sfondo.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sfondo)
	_costruisci()
	registra_in_partita()
	nives = Giocatrice.new()
	nives.name = "Nives"
	add_child(nives)
	nives.global_position = u(partenza.x, partenza.y)
	nives.punto_ripartenza = nives.global_position
	_dopo_nives()
	camera = Camera2D.new()
	add_child(camera)
	camera.global_position = nives.global_position
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	camera.limit_top = int(limiti.position.y)
	camera.limit_bottom = int(limiti.end.y)
	sfondo.camera = camera
	_vento()
	hud = Hud.new()
	hud.layer = 5
	hud.nives = nives
	hud.cartelli = cartelli
	add_child(hud)


## Dice a Partita quanti segreti ha il livello e quali armi vi si ricompongono.
## Va richiamata anche dopo Partita.nuova_partita() (dalla schermata del titolo).
func registra_in_partita() -> void:
	var segreti := get_children().filter(func(n): return n.is_in_group("segreto")).size()
	Partita.inizia_livello(scene_file_path if scene_file_path != "" else String(name), segreti, armi_da_trovare)


## Da ridefinire: costruisce il livello.
func _costruisci() -> void:
	pass


## Da ridefinire: dopo aver creato Nives (per esempio per regolare il limite di caduta).
func _dopo_nives() -> void:
	pass


func _crea_sfondo() -> Node:
	return Sfondo.new()


func _physics_process(delta: float) -> void:
	# Telecamera: segue Nives con un po' di anticipo nella direzione di corsa.
	_anticipo = lerpf(_anticipo, nives.verso * 2.0 * U + nives.velocity.x * 0.15, delta * 2.0)
	var meta := nives.global_position + Vector2(_anticipo, -1.6 * U)
	camera.global_position = camera.global_position.lerp(meta, clampf(delta * 6.0, 0.0, 1.0))
	camera.offset = Vector2.ZERO
	if Effetti.scossa > 0.0:
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * Effetti.scossa * 8.0
		Effetti.scossa = maxf(Effetti.scossa - delta * 2.0, 0.0)


# --- Costruttori --------------------------------------------------------------

## Un tratto di terreno da x0 a x1 con la cima a quota y; scende in profondità
## così sotto non si vede il vuoto.
func _suolo(x0: float, x1: float, y: float, tipo := "sabbia", profondita := 14.0) -> StaticBody2D:
	return _blocco(Vector2((x0 + x1) * 0.5, y - profondita * 0.5), Vector2(x1 - x0, profondita), tipo)


## Blocco dato per bordi: da x0 a x1, da y0 (sotto) a y1 (sopra).
func _rett(x0: float, y0: float, x1: float, y1: float, tipo := "sale") -> StaticBody2D:
	return _blocco(Vector2((x0 + x1) * 0.5, (y0 + y1) * 0.5), Vector2(absf(x1 - x0), absf(y1 - y0)), tipo)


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


## Piattaforma sottile che si attraversa da sotto (si sale saltando).
func _piattaforma(x0: float, x1: float, y: float, tipo := "relitto") -> StaticBody2D:
	var corpo := _blocco(Vector2((x0 + x1) * 0.5, y - 0.25), Vector2(x1 - x0, 0.5), tipo)
	var forma: CollisionShape2D = corpo.get_child(0)
	forma.one_way_collision = true
	forma.one_way_collision_margin = 6.0
	return corpo


func _materiale(tipo: String, mezza: float, crosta := true) -> ShaderMaterial:
	var chiave := "%s_%d_%s" % [tipo, int(mezza), crosta]
	if _materiali.has(chiave):
		return _materiali[chiave]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/roccia.gdshader")
	mat.set_shader_parameter("mezza_altezza", mezza)
	if not crosta:
		mat.set_shader_parameter("crosta", 0.0)
	match tipo:
		"sale":
			mat.set_shader_parameter("col_chiaro", Color(0.86, 0.80, 0.72))
			mat.set_shader_parameter("col_medio", Color(0.74, 0.66, 0.58))
			mat.set_shader_parameter("col_scuro", Color(0.56, 0.48, 0.42))
			mat.set_shader_parameter("col_crepa", Color(0.3, 0.22, 0.2))
			mat.set_shader_parameter("cella", 0.6)
		"fragile":
			mat.set_shader_parameter("col_chiaro", Color(0.84, 0.72, 0.64))
			mat.set_shader_parameter("col_medio", Color(0.72, 0.6, 0.54))
			mat.set_shader_parameter("crepe", 1.0)
			mat.set_shader_parameter("cella", 0.5)
		"relitto":
			# legno e ferro dei relitti, con verderame
			mat.set_shader_parameter("col_chiaro", Color(0.42, 0.56, 0.5))
			mat.set_shader_parameter("col_medio", Color(0.4, 0.3, 0.24))
			mat.set_shader_parameter("col_scuro", Color(0.27, 0.19, 0.16))
			mat.set_shader_parameter("col_crepa", Color(0.14, 0.09, 0.08))
			mat.set_shader_parameter("cella", 0.9)
		"miniera":
			# sale grigio violaceo delle miniere, al buio
			mat.set_shader_parameter("col_chiaro", Color(0.66, 0.6, 0.7))
			mat.set_shader_parameter("col_medio", Color(0.48, 0.42, 0.52))
			mat.set_shader_parameter("col_scuro", Color(0.32, 0.27, 0.36))
			mat.set_shader_parameter("col_crepa", Color(0.16, 0.12, 0.2))
			mat.set_shader_parameter("cella", 0.55)
		"pietra":
			# mattoni della torre del faro
			mat.set_shader_parameter("col_chiaro", Color(0.78, 0.6, 0.5))
			mat.set_shader_parameter("col_medio", Color(0.6, 0.44, 0.38))
			mat.set_shader_parameter("col_scuro", Color(0.42, 0.3, 0.27))
			mat.set_shader_parameter("col_crepa", Color(0.22, 0.14, 0.13))
			mat.set_shader_parameter("cella", 0.45)
	_materiali[chiave] = mat
	return mat


## Piano inclinato la cui superficie va da `da` ad `a` (unità, Y in alto).
func _rampa(da: Vector2, a: Vector2, spessore := 12.0, tipo := "sabbia") -> void:
	var dir := a - da
	var ang := dir.angle()
	var normale := Vector2(-sin(ang), cos(ang))
	# la superficie scende di un pixel: così il bordo del terreno vicino non fa da gradino
	var centro := (da + a) * 0.5 - normale * (spessore * 0.5 + 0.03)
	_blocco(centro, Vector2(dir.length() + 0.05, spessore), tipo, ang)


func _mostro(specie: String, pos: Vector2, opzioni := {}) -> Node2D:
	var m := Mostro.new()
	m.specie = specie
	m.ricompare = ricompaiono
	for k in opzioni:
		m.set(k, opzioni[k])
	m.position = u(pos.x, pos.y)
	add_child(m)
	return m


## Cassa di potenziamento: si apre sparandole e lascia un premio.
func _cassa(pos: Vector2, contenuto: String) -> Node2D:
	var c := Cassa.new()
	c.contenuto = contenuto
	c.position = u(pos.x, pos.y)
	add_child(c)
	return c


## Premio già libero (per esempio in un nascondiglio).
func _premio(pos: Vector2, tipo: String) -> Node2D:
	var p := Premio.new()
	p.tipo = tipo
	p.position = u(pos.x, pos.y)
	add_child(p)
	return p


## Segreto: scrigno nascosto (vedi segreto.gd). `premio` è ciò che dà quando non mancano pezzi d'arma.
func _segreto(pos: Vector2, id: String, premio := "rosa") -> Node2D:
	var s := Segreto.new()
	s.id = id
	s.premio = premio
	s.position = u(pos.x, pos.y)
	add_child(s)
	return s


func _salvataggio(pos: Vector2) -> Node2D:
	var s := Salvataggio.new()
	s.position = u(pos.x, pos.y)
	add_child(s)
	return s


## Le indicazioni compaiono in alto quando Nives arriva in x (unità) e restano
## per `tratto` unità (0 = finché non arriva l'indicazione successiva).
var tratto_cartelli := 0.0

func _cartello(x: float, testo: String) -> void:
	var fine := INF if tratto_cartelli <= 0.0 else (x + tratto_cartelli) * U
	cartelli.append([x * U - 4.0 * U, testo, fine])


## Parete di fondo (senza collisioni) per l'interno di miniere e scafi: stesso materiale, più scuro.
func _fondo(x0: float, y0: float, x1: float, y1: float, tipo := "miniera", scuro := 0.42) -> Polygon2D:
	var poli := Polygon2D.new()
	var m := Vector2(absf(x1 - x0), absf(y1 - y0)) * U * 0.5
	poli.polygon = PackedVector2Array([Vector2(-m.x, -m.y), Vector2(m.x, -m.y), Vector2(m.x, m.y), Vector2(-m.x, m.y)])
	poli.position = u((x0 + x1) * 0.5, (y0 + y1) * 0.5)
	var mat: ShaderMaterial = _materiale(tipo, m.y, false).duplicate()
	mat.set_shader_parameter("tinta", Color(scuro, scuro * 0.92, scuro * 1.08))
	poli.material = mat
	poli.z_index = -2
	add_child(poli)
	return poli


## Parete falsa: si rivela col Fascio.
func _falsa(x0: float, y0: float, x1: float, y1: float, tipo := "sale") -> StaticBody2D:
	var b := _rett(x0, y0, x1, y1, tipo)
	b.set_script(Falsa)
	b._ready()
	return b


## Galleria verso un altro punto (si entra rotolando).
func _passaggio(da: Vector2, a: Vector2) -> Node2D:
	var p := Passaggio.new()
	p.position = u(da.x, da.y)
	p.destinazione = u(a.x, a.y)
	add_child(p)
	return p


## Baratro: chi ci cade perde un po' di energia e torna all'ultima lanterna.
func _baratro(x0: float, x1: float, y: float) -> void:
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = 2
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2((x1 - x0) * U, 2.0 * U)
	f.shape = r
	a.add_child(f)
	a.position = u((x0 + x1) * 0.5, y)
	a.body_entered.connect(func(b):
		if b.is_in_group("giocatrice"):
			Suoni.suona("caduta")
			if not Partita.danno(25.0):
				b.riparti())
	add_child(a)


func _stormo(x: float, y: float, quante := 10, da_destra := true) -> void:
	var s := Stormo.new()
	s.quante = quante
	s.da_destra = da_destra
	s.position = u(x, y)
	add_child(s)


## Cristalli viola che brillano al buio (sono anche luci per le miniere).
func _cristalli_luce(pos: Vector2, scala := 1.0) -> void:
	var c := Cristalli.new()
	c.scala = scala
	c.position = u(pos.x, pos.y)
	c.add_to_group("luce")
	c.set_meta("raggio", 46.0 * scala)
	c.set_meta("intensita", 0.75)
	add_child(c)


class Cristalli extends Node2D:
	var scala := 1.0
	var _t := randf() * 5.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_t += delta
		modulate = Color(1, 1, 1).lerp(Color(1.3, 1.2, 1.5), 0.5 + 0.5 * sin(_t * 2.0))

	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(position.x * 7.0 + position.y)
		Sfondo.cristalli(self, Vector2.ZERO, scala, rng)
		draw_circle(Vector2(0, -10 * scala), 16 * scala, Color(0.7, 0.5, 1.0, 0.12))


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
