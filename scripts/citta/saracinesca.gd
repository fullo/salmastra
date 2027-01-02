extends StaticBody2D
## Saracinesca di ferro (bioma E): chiude certi segreti. La Calamita la piega (gruppo "metallo", piega()).
## L'origine è a terra; `alta` è l'altezza in pixel.

signal piegata

var alta := 90.0
var aperta := false
var _s: Sprite2D


func _ready() -> void:
	add_to_group("metallo")
	collision_layer = 8  # ferma Nives ma non gli spari: la tocca solo la Calamita
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(22, alta)
	f.shape = r
	f.position.y = -alta * 0.5
	add_child(f)
	_s = Sprite2D.new()
	_s.texture = load("res://assets/e_1_citta/oggetti/saracinesca.png")
	_s.hframes = 2
	_s.scale = Vector2(0.62, alta / _s.texture.get_height())
	_s.position.y = -alta * 0.5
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
	t.tween_callback(func():
		_s.position.x = 0.0
		_s.frame = 1
		_s.z_index = -1
		(get_child(0) as CollisionShape2D).set_deferred("disabled", true)
		Effetti.scintille(get_parent(), global_position + Vector2(0, -alta * 0.4), Color(1.0, 0.8, 0.4))
		piegata.emit())
