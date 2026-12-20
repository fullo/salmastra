class_name Effetti
## Effetti visivi brevi: scintille, esplosioni, crolli, scossa della telecamera.

static var scossa := 0.0  # letta dalla telecamera


static func scuoti(forza: float) -> void:
	scossa = maxf(scossa, forza)


static func _materiale(c: Color, energia: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c * energia
	return m


static func _scoppio(padre: Node, pos: Vector3, mesh: Mesh, quanti: int, vel: float, durata: float, gravita := -20.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = quanti
	p.lifetime = durata
	p.explosiveness = 1.0
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.gravity = Vector3(0, gravita, 0)
	p.initial_velocity_min = vel * 0.4
	p.initial_velocity_max = vel
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.mesh = mesh
	padre.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	return p


## Scintille quando un colpo tocca qualcosa.
static func scintille(padre: Node, pos: Vector3, c: Color) -> void:
	var q := BoxMesh.new()
	q.size = Vector3(0.06, 0.06, 0.06)
	q.material = _materiale(c, 3.0)
	_scoppio(padre, pos, q, 8, 7.0, 0.25)


## Esplosione con lampo di luce, schegge e polvere.
static func esplosione(padre: Node, pos: Vector3, c: Color, scala := 1.0) -> void:
	var sch := PrismMesh.new()
	sch.size = Vector3(0.15, 0.3, 0.1) * scala
	sch.material = _materiale(c, 1.0)
	_scoppio(padre, pos, sch, 24, 11.0 * scala, 0.7)
	var luce_m := SphereMesh.new()
	luce_m.radius = 0.25 * scala
	luce_m.height = 0.5 * scala
	luce_m.material = _materiale(Colori.AMBRA, 4.0)
	_scoppio(padre, pos, luce_m, 14, 6.0 * scala, 0.3, 0.0)
	var luce := OmniLight3D.new()
	luce.light_color = Colori.AMBRA
	luce.light_energy = 8.0
	luce.omni_range = 7.0 * scala
	padre.add_child(luce)
	luce.global_position = pos + Vector3(0, 0.5, 1.0)
	var tw := luce.create_tween()
	tw.tween_property(luce, "light_energy", 0.0, 0.35)
	tw.tween_callback(luce.queue_free)


## Un blocco di sale che si sbriciola.
static func crollo(padre: Node, blocco: Node3D) -> void:
	var forma: BoxShape3D = blocco.get_child(0).shape
	var pezzo := BoxMesh.new()
	pezzo.size = Vector3(0.35, 0.35, 0.35)
	pezzo.material = Materiali.sale_incrinato()
	var p := _scoppio(padre, blocco.global_position, pezzo, 30, 8.0, 1.0, -30.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = forma.size * 0.5
	scuoti(0.6)
