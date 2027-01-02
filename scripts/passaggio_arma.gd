extends Node2D
## Passaggio obbligato verso il boss di fine bioma, per le armi che non rompono ma azionano (docs/gameplay/armi-di-bioma.md):
## - Folgore: una porta di pietra con davanti la sua folgorite spenta, come quella de Le Dune Lucide;
## - Calamita: una saracinesca, come quella de I Tetti Sepolti.
## Ferma Nives e non gli spari. I vasi e i cristalli, che invece si rompono, sono in vaso.gd.

const U := 29.0
const SogliaArma := preload("res://scripts/soglia_arma.gd")
const ALTO := 2.9  # unità: il varco sotto l'arco di roccia
const DAVANTI := 2.6  # unità fra la folgorite e la porta

var arma := "folgore"
var aperto := false
var bersaglio: Node2D  # la folgorite o la saracinesca
var _soglia := SogliaArma.new()
var _muro: StaticBody2D


func _ready() -> void:
	add_to_group("vaso_obbligatorio")
	_soglia.arma = arma
	_soglia.obbligatoria = true
	if arma == "calamita":
		bersaglio = load("res://scripts/citta/saracinesca.gd").new()
		bersaglio.alta = ALTO * U
		bersaglio.piegata.connect(_apri)
		add_child(bersaglio)
		return
	var porta := Sprite2D.new()
	porta.texture = load("res://assets/d_1_deserto/oggetti/porta.png")
	porta.hframes = 3
	porta.offset.y = -porta.texture.get_height() * 0.5 + 1.0
	porta.z_index = -1
	add_child(porta)
	_muro = StaticBody2D.new()
	_muro.collision_layer = 8  # ferma Nives ma non gli spari
	_muro.collision_mask = 0
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(36, ALTO * U)
	f.shape = r
	f.position.y = -r.size.y * 0.5
	_muro.add_child(f)
	add_child(_muro)
	bersaglio = load("res://scripts/deserto/folgorite.gd").new()
	bersaglio.porta = porta
	bersaglio.position.x = -DAVANTI * U
	bersaglio.accesa.connect(func():
		await get_tree().create_timer(0.7).timeout  # il tempo che la porta ci mette ad aprirsi
		_muro.queue_free()
		_apri())
	add_child(bersaglio)


func _process(_delta: float) -> void:
	if aperto:
		return
	if Partita.presi_livello.has(SogliaArma.ID):  # partita ripresa: era già aperto
		aperto = true
		if arma == "calamita":
			bersaglio.piega()
		else:
			bersaglio.accendi()
		return
	_soglia.guarda(self)


func _apri() -> void:
	if aperto:
		return
	aperto = true
	SogliaArma.aperta()
