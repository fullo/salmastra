extends RefCounted
## Grafica del Gipeto delle Frane dalle tavole di Francesco (assets/b_4_gipeto, ritagliate da
## tools/ritaglia_gipeto.py): strisce di fotogrammi, effetti e aspetto dei proiettili.

static var _man := {}


static func manifesto() -> Dictionary:
	if _man.is_empty():
		_man = JSON.parse_string(FileAccess.get_file_as_string("res://assets/b_4_gipeto/gipeto.json"))
	return _man


## Strisce di fotogrammi di una voce del manifesto, come SpriteFrames (anche per massi ed effetti).
static func strisce(nomi: Array) -> SpriteFrames:
	var sf := SpriteFrames.new()
	var man := manifesto()
	for nome in nomi:
		var a: Dictionary = man[nome]
		var tex: Texture2D = load("res://assets/b_4_gipeto/" + a["file"])
		sf.add_animation(nome)
		sf.set_animation_speed(nome, a["fps"])
		sf.set_animation_loop(nome, a["loop"])
		for i in int(a["frames"]):
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * a["frame_w"], 0, a["frame_w"], a["frame_h"])
			sf.add_frame(nome, at)
	return Cicli.chiudi(sf)



## Un effetto della tavola che si gioca una volta e sparisce.
static func effetto(padre: Node, nome: String, pos: Vector2, scala := 1.0) -> void:
	if not ResourceLoader.exists("res://assets/b_4_gipeto/gipeto.json"):
		return
	var s := AnimatedSprite2D.new()
	s.sprite_frames = strisce([nome])
	s.sprite_frames.set_animation_loop(nome, false)
	s.scale = Vector2(scala, scala)
	s.z_index = 2
	padre.add_child(s)
	s.global_position = pos
	s.play(nome)
	s.animation_finished.connect(s.queue_free)


## Mette ai proiettili comuni l'aspetto della tavola del gipeto (penna, sasso, onda di polvere).
static func veste(p: Node2D, nome: String) -> void:
	if not ResourceLoader.exists("res://assets/b_4_gipeto/gipeto.json"):
		return
	p.ready.connect(func():
		var vecchio: Node = p.get("_sprite")
		if vecchio:
			vecchio.visible = false
		var s := AnimatedSprite2D.new()
		s.sprite_frames = strisce([nome])
		s.play(nome)
		var v: Vector2 = p.get("velocita")
		if nome == "penna":
			s.rotation = v.angle() + PI  # la penna della tavola punta a sinistra
			s.flip_v = v.x > 0.0
			s.rotation = v.angle() if v.x > 0.0 else v.angle() + PI
			s.flip_h = v.x > 0.0
		elif nome == "sasso":
			s.frame = 1
			s.pause()
		elif nome == "onda_terra":
			s.flip_h = v.x < 0.0
			s.position.y = -14
		p.add_child(s), CONNECT_ONE_SHOT)


