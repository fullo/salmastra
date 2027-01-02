class_name Scenario
## Oggetti di scena dalle tavole di Francesco (assets/a_1_salina/oggetti, ritagliati da
## tools/ritaglia_scenario.py): ogni oggetto è una striscia di pose della stessa misura,
## allineate sulla base. disegna() mette la posa i con la base centrata in `piede`.

static var _info := {}
static var _tex := {}


static func info(nome: String) -> Dictionary:
	if _info.is_empty():
		_info = JSON.parse_string(FileAccess.get_file_as_string("res://assets/a_1_salina/oggetti/oggetti.json"))
	return _info.get(nome, {})


static func texture(nome: String) -> Texture2D:
	if not _tex.has(nome):
		_tex[nome] = load("res://assets/a_1_salina/oggetti/%s.png" % nome)
	return _tex[nome]


static func disegna(tela: CanvasItem, nome: String, i: int, piede := Vector2.ZERO, colore := Color.WHITE, scala := 1.0) -> void:
	var d := info(nome)
	var w: float = d["w"]
	var h: float = d["h"]
	i = clampi(i, 0, int(d["fotogrammi"]) - 1)
	var dest := Rect2(piede + Vector2(-w * 0.5 * scala, -h * scala), Vector2(w, h) * scala)
	tela.draw_texture_rect_region(texture(nome), dest, Rect2(i * w, 0, w, h), colore)


## Sprite fermo (per oggetti che non cambiano posa): base centrata nell'origine del nodo.
static func sprite(nome: String, i := 0) -> Sprite2D:
	var d := info(nome)
	var s := Sprite2D.new()
	s.texture = texture(nome)
	s.region_enabled = true
	s.region_rect = Rect2(i * float(d["w"]), 0, d["w"], d["h"])
	s.offset = Vector2(0, -float(d["h"]) * 0.5)
	return s
