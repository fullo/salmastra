extends RefCounted
## Grafica della Piovra di Ruggine e del Cimitero delle Macchine, dalle tavole ritagliate da
## tools/ritaglia_piovra.py (assets/e_4_piovra): strisce di fotogrammi, effetti, aspetto dei proiettili.

const CARTELLA := "res://assets/e_4_piovra/"
static var _man := {}
static var _immagini := {}  # chi disegna in _draw() deve tenere viva la texture


static func manifesto() -> Dictionary:
	if _man.is_empty():
		_man = JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + "piovra.json"))
	return _man


static func strisce(nomi: Array) -> SpriteFrames:
	var sf := SpriteFrames.new()
	for nome in nomi:
		var a: Dictionary = manifesto()[nome]
		var tex: Texture2D = load(CARTELLA + a["file"])
		sf.add_animation(nome)
		sf.set_animation_speed(nome, a["fps"])
		sf.set_animation_loop(nome, a["loop"])
		for i in int(a["frames"]):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * a["frame_w"], 0, a["frame_w"], a["frame_h"])
			sf.add_frame(nome, at)
	return Cicli.chiudi(sf)


## Uno sprite con la base del disegno nell'origine del nodo.
static func sprite(nome: String) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = strisce([nome])
	s.animation = nome
	s.offset.y = -float(manifesto()[nome]["frame_h"]) * 0.5 + 3.0
	return s


## Un effetto che si gioca una volta e sparisce. Con `base` il disegno poggia sul punto dato.
static func effetto(padre: Node, nome: String, pos: Vector2, base := true, scala := 1.0) -> AnimatedSprite2D:
	var s := sprite(nome)
	if not base:
		s.offset = Vector2.ZERO
	s.sprite_frames.set_animation_loop(nome, false)
	s.scale = Vector2(scala, scala)
	s.z_index = 2
	padre.add_child(s)
	s.global_position = pos
	s.play(nome)
	s.animation_finished.connect(s.queue_free)
	return s


## Veste un proiettile comune con un disegno della tavola.
static func veste(p: Node2D, nome: String) -> void:
	p.ready.connect(func():
		var vecchio: Node = p.get("_sprite")
		if vecchio:
			vecchio.visible = false
		var s := sprite(nome)
		if not p.get("raso_terra"):
			s.offset = Vector2.ZERO
		s.play(nome)
		s.flip_h = p.get("velocita").x < 0.0
		p.add_child(s), CONNECT_ONE_SHOT)


static func immagine(nome: String) -> Texture2D:
	if not _immagini.has(nome):
		_immagini[nome] = load(CARTELLA + manifesto()[nome]["file"])
	return _immagini[nome]


## Un punto annotato nel ritaglio (presa, punta, perno), rispetto al centro del disegno.
static func punto(nome: String, quale: String) -> Vector2:
	var p: Array = manifesto()[nome][quale]
	return Vector2(p[0], p[1])
