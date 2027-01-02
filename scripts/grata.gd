extends StaticBody2D
## Grata di ferro sopra un vano nel pavimento: lo scrigno si vede fra le sbarre, ma ci si cammina sopra. La Calamita la tira su
## (gruppo "metallo", piega()), come le saracinesche della città riemersa, e resta aperta. La costruisce LivelloBase._grata().
## L'origine è al centro dell'apertura, a filo del pavimento.

var misura := Vector2(70, 50)  # del vano, in pixel
var di_fianco := false  # si entra da sinistra invece che dall'alto
var aperta := false
var _s: Sprite2D
var _forma: CollisionShape2D


func _ready() -> void:
	add_to_group("metallo")
	_forma = CollisionShape2D.new()
	_forma.shape = RectangleShape2D.new()
	_forma.shape.size = Vector2(8, misura.y) if di_fianco else Vector2(misura.x, 8)
	_forma.position = Vector2(4 - misura.x * 0.5, misura.y * 0.5) if di_fianco else Vector2(0, 4)
	add_child(_forma)
	_s = Sprite2D.new()
	_s.texture = load("res://assets/e_1_citta/oggetti/saracinesca.png")
	_s.hframes = 2
	_s.scale = Vector2((misura.x + 14.0) / 84.0, (misura.y + 3.0) / 92.0)
	_s.position.y = misura.y * 0.5 - 1.5
	_s.z_index = 2  # davanti allo scrigno
	add_child(_s)


func piega() -> void:
	if aperta:
		return
	aperta = true
	Suoni.suona("saracinesca", -2.0)
	Effetti.scuoti(0.3)
	var t := create_tween()
	for i in 5:
		t.tween_property(_s, "position:x", 2.0 if i % 2 == 0 else -2.0, 0.05)
	t.tween_property(_s, "position:x", 0.0, 0.05)
	t.tween_callback(func():
		_s.frame = 1
		_s.z_index = -1
		_forma.set_deferred("disabled", true)
		Effetti.scintille(get_parent(), global_position, Color(1.0, 0.8, 0.4)))
