extends Area3D
## Scheggia della Rosa di schegge: vola dritta, si ferma sui muri, danneggia i bersagli.

var direzione := Vector3.RIGHT
var velocita := 26.0
var durata := 0.7


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 4  # mondo e bersagli
	var f := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.15
	f.shape = s
	add_child(f)
	# Scheggia allungata nella direzione di volo, con un nucleo chiaro.
	var m := MeshInstance3D.new()
	var sm := CapsuleMesh.new()
	sm.radius = 0.09
	sm.height = 0.7
	m.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.75, 0.35) * 4.0
	m.material_override = mat
	m.rotation.z = atan2(direzione.y, direzione.x) - PI * 0.5
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	body_entered.connect(func(_b): _fine())
	area_entered.connect(_su_area)


func _su_area(a: Area3D) -> void:
	if a.has_method("colpisci"):
		a.colpisci(1)
		_fine()


func _fine() -> void:
	Effetti.scintille(get_parent(), global_position, Colori.AMBRA)
	queue_free()


func _physics_process(delta: float) -> void:
	global_position += direzione * velocita * delta
	durata -= delta
	if durata <= 0.0:
		queue_free()
