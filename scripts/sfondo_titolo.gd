extends Node2D
## Lo sfondo della schermata del titolo: il mare asciutto col faro spento, Nives di spalle col mantello al vento e la
## scritta SALMASTRA. Resta anche dietro le pagine che si aprono dal titolo (opzioni, modalità, conferme), senza scritta.
## Grafica da tools/prepara_apertura.py.

const CARTELLA := "res://assets/apertura/"
const POSTO_SCRITTA := Vector2(20, 16)

var _scritta := Node2D.new()
var _ombra := ColorRect.new()
var _t := 0.0


func _ready() -> void:
	_immagine("titolo_fondale", self)
	# ombra a sinistra, dove stanno i menu: sfuma verso l'alto e verso Nives, che le sta davanti
	var m_ombra := ShaderMaterial.new()
	m_ombra.shader = Shader.new()
	m_ombra.shader.code = "shader_type canvas_item;\nvoid fragment(){ COLOR = vec4(0.1, 0.03, 0.09, 0.76 * smoothstep(0.0, 0.16, UV.y) * (1.0 - smoothstep(0.6, 1.0, UV.x))); }"
	_ombra.material = m_ombra
	_ombra.position = Vector2(0, 84)
	_ombra.size = Vector2(520, 276)
	add_child(_ombra)
	add_child(_polvere())
	var nives := _immagine("titolo_primo_piano", self)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/mantello.gdshader")
	m.set_shader_parameter("quanto", load(CARTELLA + "titolo_mantello.png"))
	nives.material = m
	add_child(_scritta)
	_immagine("titolo_scritta", _scritta)
	_scritta.add_child(LuceRadiale.crea(Vector2(210, 40), 34.0, 0.5))


func _immagine(nome: String, dove: Node) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(CARTELLA + nome + ".png")
	s.centered = false
	dove.add_child(s)
	return s


## Sale nel vento, verso destra come il mantello.
func _polvere() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 36
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.position = Vector2(300, 250)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(360, 100)
	p.direction = Vector2.RIGHT
	p.spread = 12.0
	p.gravity = Vector2(0, -1)
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 26.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = Color(1.0, 0.95, 0.88, 0.6)
	p.color_ramp = Cicli.dissolvenza()
	return p


## `con_scritta`: vero nella pagina del titolo, falso nelle altre.
func mostra(con_scritta: bool) -> void:
	if not visible:
		_t = 0.0
	visible = true
	_scritta.visible = con_scritta
	_ombra.visible = con_scritta


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var k := clampf(_t / 0.7, 0.0, 1.0)
	_scritta.position = POSTO_SCRITTA - Vector2(0, roundf(24.0 * (1.0 - k) * (1.0 - k)))
	_scritta.modulate.a = k
