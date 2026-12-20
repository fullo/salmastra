extends Area3D
## Punto di salvataggio: una piccola lanterna. Passandoci si accende e diventa il punto di ripartenza.

var _luce: OmniLight3D
var _fiamma: MeshInstance3D
var acceso := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.5, 3, 2)
	f.shape = b
	f.position.y = 1.5
	add_child(f)
	var palo := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.06
	pm.bottom_radius = 0.08
	pm.height = 1.6
	palo.mesh = pm
	palo.material_override = Colori.materiale(Colori.LEGNO)
	palo.position = Vector3(0, 0.8, -1.2)
	add_child(palo)
	_fiamma = MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.3, 0.35, 0.3)
	_fiamma.mesh = fm
	_fiamma.material_override = Colori.materiale(Colori.SALE.darkened(0.4))
	_fiamma.position = Vector3(0, 1.75, -1.2)
	add_child(_fiamma)
	_luce = OmniLight3D.new()
	_luce.light_color = Colori.AMBRA
	_luce.omni_range = 4.0
	_luce.light_energy = 0.0
	_luce.position = Vector3(0, 1.8, -0.8)
	add_child(_luce)
	body_entered.connect(_su_corpo)


func _su_corpo(corpo: Node) -> void:
	if corpo.is_in_group("giocatrice"):
		corpo.punto_ripartenza = global_position + Vector3(0, 0.05, 0)
		if not acceso:
			acceso = true
			_fiamma.material_override = Colori.materiale(Colori.AMBRA, 4.0)
			_luce.light_energy = 2.0
