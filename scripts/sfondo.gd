class_name Sfondo
extends Node
## Sfondo della Salina a piani di parallasse, dai fondali di Francesco (assets/fondali,
## preparati da tools/prepara_fondali.py). Dal più lontano: cielo al tramonto con le nuvole che scorrono,
## orizzonte con le mese e il faro spento, scheletri di navi, relitti di bronzo con cristalli,
## e la striscia di rocce con catene in primo piano, bassa e scura.
## Ogni piano si sposta di una frazione del movimento della telecamera e si ripete in orizzontale.
## L'interno del faro (animato) compare nell'arena del boss.

var camera: Camera2D
var _piani: Array = []  # [nodo, fattore x, fattore y, larghezza, quota]
var _interno: CanvasLayer
var _interno_k := 0.0
var _dietro: Array = []  # gli strati che l'interno del faro copre
var _terrazza: CanvasLayer
var _terrazza_x := 0.0  # punto del livello (pixel) in cui il sole sta al centro dello schermo


func _ready() -> void:
	var cielo := _cielo()
	cielo.get_child(0).position.y = -70.0  # il sole resta sopra l'orizzonte delle mese
	_piano(-9, "mese_e_faro", 0.02, 0.03, -110.0)
	_piano(-8, "scheletri", 0.16, 0.08, -55.0)
	_piano(-7, "relitti", 0.4, 0.2, 80.0)
	_piani[-1][0].modulate = Color(0.86, 0.8, 0.84)  # un po' smorzati, per staccarli dal piano di gioco
	_dietro = get_children()
	_interno = _animato(-6, "interno_faro")
	_interno.visible = false
	_terrazza = CanvasLayer.new()
	_terrazza.layer = -6
	_terrazza.visible = false
	add_child(_terrazza)
	var pan := Sprite2D.new()
	pan.texture = load("res://assets/fondali/terrazza.png")
	pan.centered = false
	_terrazza.add_child(pan)
	_piano(2, "primo_piano", 1.05, 0.0, 205.0)


## Il cielo fermo, con le nuvole che scorrono senza mai ricominciare (tavole di tools/cielo_salina.py).
func _cielo() -> CanvasLayer:
	const DIR_CIELO := "res://assets/fondali/cielo/"
	var cl := CanvasLayer.new()
	cl.layer = -10
	add_child(cl)
	var sf := SpriteFrames.new()
	sf.add_frame("default", load(DIR_CIELO + "sgombro.png"))
	var a := AnimatedSprite2D.new()  # non uno Sprite2D: le altre tappe ne cambiano i fotogrammi
	a.sprite_frames = sf
	a.centered = false
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/cielo_salina.gdshader")
	for nome in ["nuvole", "cumuli", "davanti"]:
		m.set_shader_parameter(nome, load(DIR_CIELO + nome + ".png"))
	a.material = m
	cl.add_child(a)
	return cl


## I fotogrammi vanno avanti e poi tornano indietro: ripartendo dal primo, polvere e cristalli cambiavano di colpo.
func _animato(strato: int, nome: String) -> CanvasLayer:
	var cl := CanvasLayer.new()
	cl.layer = strato
	add_child(cl)
	var sf := SpriteFrames.new()
	sf.set_animation_speed("default", 10.0)
	var i := 0
	while ResourceLoader.exists("res://assets/fondali/%s/%02d.png" % [nome, i]):
		sf.add_frame("default", load("res://assets/fondali/%s/%02d.png" % [nome, i]))
		i += 1
	for k in range(i - 2, 0, -1):
		sf.add_frame("default", sf.get_frame_texture("default", k))
	var a := AnimatedSprite2D.new()
	a.sprite_frames = sf
	a.centered = false
	a.play("default")
	cl.add_child(a)
	return cl


func _piano(strato: int, nome: String, fx: float, fy: float, quota: float) -> void:
	var cl := CanvasLayer.new()
	cl.layer = strato
	add_child(cl)
	var tex: Texture2D = load("res://assets/fondali/%s.png" % nome)
	var nodo := Node2D.new()
	cl.add_child(nodo)
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sp.region_enabled = true
	sp.region_rect = Rect2(0, 0, tex.get_width() * 3, tex.get_height())
	nodo.add_child(sp)
	_fondo_piano(nodo, tex)
	muovi_cielo(sp, "res://assets/fondali/" + nome)
	_piani.append([nodo, fx, fy, float(tex.get_width()), quota])


## Se accanto a un cielo ci sono le tavole separate da tools/cieli_mossi.py, le sue nuvole scorrono piano (o, con
## `stelle`, palpitano le stelle). `percorso` è quello del cielo intero, senza .png.
static func muovi_cielo(sp: Sprite2D, percorso: String, velocita := 3.0, stelle := false) -> void:
	if ResourceLoader.exists(percorso + "_sgombro.png"):
		sp.material = _cielo_mosso(percorso, velocita, stelle)


static func _cielo_mosso(percorso: String, velocita: float, stelle := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/nuvole.gdshader")
	m.set_shader_parameter("sgombro", load(percorso + "_sgombro.png"))
	m.set_shader_parameter("nuvole", load(percorso + "_nuvole.png"))
	m.set_shader_parameter("davanti", load(percorso + "_davanti.png"))
	# un numero intero di giri nell'ora dopo cui Godot riporta TIME a zero: così nemmeno lì le nuvole saltano
	var giro: float = m.get_shader_parameter("nuvole").get_width() / 3600.0
	m.set_shader_parameter("velocita", roundf(velocita / giro) * giro)
	m.set_shader_parameter("stelle", stelle)
	return m


## Sotto la striscia di un piano, il colore della sua ultima riga che scurisce in basso: così,
## guardando giù in un baratro, il fondale non finisce con una fascia piatta.
func _fondo_piano(nodo: Node2D, tex: Texture2D) -> void:
	if nodo.get_child_count() > 1:
		nodo.get_child(1).free()
	var img := tex.get_image()
	var fondo := Polygon2D.new()
	var c0 := img.get_pixel(img.get_width() / 2, img.get_height() - 1)
	var c1 := Color(0.05, 0.015, 0.04)
	var w := float(tex.get_width() * 3)
	var h := float(tex.get_height())
	fondo.polygon = PackedVector2Array([Vector2(0, h), Vector2(w, h), Vector2(w, h + 140), Vector2(0, h + 140), Vector2(0, h + 900), Vector2(w, h + 900)])
	fondo.polygons = [PackedInt32Array([0, 1, 2, 3]), PackedInt32Array([3, 2, 5, 4])]
	fondo.vertex_colors = PackedColorArray([c0, c0, c1, c1, c1, c1])
	nodo.add_child(fondo)


## Tempesta di sabbia: i piani lontani spariscono nella polvere (k da 0 a 1).
func polvere(k: float) -> void:
	for p in _piani:
		if p[1] < 1.0:
			var quanto: float = k * (1.0 - float(p[1]))
			p[0].modulate = Color(1, 1, 1).lerp(Color(1.0, 0.82, 0.6, 1.0 - quanto * 0.9), quanto)


## Interno del faro (k da 0 a 1): copre gli altri piani lontani.
func interno(k: float) -> void:
	_interno_k = k
	_interno.visible = k > 0.0
	_interno.get_child(0).modulate.a = k
	for strato in _dietro:  # coperti del tutto: non si disegnano
		strato.visible = k < 1.0


## Terrazza in cima al faro (k da 0 a 1): il panorama al tramonto dietro il pianerottolo.
func terrazza(k: float, centro_x: float) -> void:
	_terrazza_x = centro_x
	_terrazza.visible = k > 0.0
	_terrazza.get_child(0).modulate.a = k


func _process(_delta: float) -> void:
	if camera == null:
		return
	var c := camera.get_screen_center_position()
	if _terrazza.visible:
		var pan: Sprite2D = _terrazza.get_child(0)
		var w := float(pan.texture.get_width())
		# il sole (a tre quarti del panorama) passa al centro quando la telecamera è su centro_x
		pan.position.x = clampf(320.0 - w * 0.74 - (c.x - _terrazza_x) * 0.3, 640.0 - w, 0.0)
	for p in _piani:
		var w: float = p[3]
		var x := -fposmod(c.x * float(p[1]), w)
		p[0].position = Vector2(x, float(p[4]) - (c.y + 46.0) * float(p[2]))


# --- Utilità di disegno ---------------------------------------------------------

static func poligono(n: Node2D, punti: PackedVector2Array, colore: Color, bordo := Color(0, 0, 0, 0), spessore := 2.0) -> void:
	n.draw_colored_polygon(punti, colore)
	if bordo.a > 0.0:
		var chiuso := punti.duplicate()
		chiuso.append(punti[0])
		n.draw_polyline(chiuso, bordo, spessore)


static func cristalli(n: Node2D, base: Vector2, scala: float, rng: RandomNumberGenerator) -> void:
	for k in rng.randi_range(3, 5):
		var h := rng.randf_range(10, 26) * scala
		var w := rng.randf_range(4, 7) * scala
		var x := base.x + rng.randf_range(-10, 10) * scala
		var inc := rng.randf_range(-0.4, 0.4)
		var cima := Vector2(x + inc * h, base.y - h)
		var pts := PackedVector2Array([Vector2(x - w, base.y), Vector2(x - w * 0.8 + inc * h * 0.8, base.y - h * 0.8), cima, Vector2(x + w * 0.8 + inc * h * 0.8, base.y - h * 0.8), Vector2(x + w, base.y)])
		poligono(n, pts, Color(0.58, 0.36, 0.82), Color(0.25, 0.12, 0.3), 1.5)
		n.draw_colored_polygon(PackedVector2Array([Vector2(x - w * 0.2, base.y), cima, Vector2(x + w * 0.8 + inc * h * 0.8, base.y - h * 0.8), Vector2(x + w, base.y)]), Color(0.8, 0.62, 1.0))


static func duna(n: Node2D, x0: float, x1: float, base: float, altezza: float, colore: Color, seme: int, fondo := 400.0) -> void:
	var pts := PackedVector2Array()
	var passi := int((x1 - x0) / 8.0)
	for i in passi + 1:
		var x := x0 + i * 8.0
		var y := base - altezza * (0.5 + 0.3 * sin(x * 0.011 + seme) + 0.2 * sin(x * 0.027 + seme * 2.0))
		pts.append(Vector2(x, y))
	pts.append(Vector2(x1, base + fondo))
	pts.append(Vector2(x0, base + fondo))
	n.draw_colored_polygon(pts, colore)


## Costole di una nave come lo scheletro di un animale.
static func scheletro(n: Node2D, base: Vector2, lunghezza: float, altezza: float, colore: Color, bordo: Color, spessore: float) -> void:
	n.draw_line(base + Vector2(-lunghezza * 0.5, 0), base + Vector2(lunghezza * 0.5, -altezza * 0.08), bordo, spessore + 2)
	n.draw_line(base + Vector2(-lunghezza * 0.5, 0), base + Vector2(lunghezza * 0.5, -altezza * 0.08), colore, spessore)
	var costole := 8
	for c in costole:
		var t := float(c) / (costole - 1)
		var x := base.x - lunghezza * 0.42 + t * lunghezza * 0.84
		var h := altezza * (0.55 + 0.45 * sin(PI * t))
		var pts := PackedVector2Array()
		for s in 7:
			var k := float(s) / 6.0
			pts.append(Vector2(x - sin(k * 1.3) * h * 0.28, base.y - k * h))
		n.draw_polyline(pts, bordo, spessore + 2)
		n.draw_polyline(pts, colore, spessore)


# --- I piani -------------------------------------------------------------------

