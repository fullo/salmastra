extends Area3D
## Bersaglio segnaposto (bianco-sale e viola cristallo, come i nemici del concept).
## Si abbatte sparando, rotolandoci contro o con mine e colpo a terra; ricompare dopo 3 secondi.
## Toccarlo in piedi fa male.

var sospeso := false
var vita_max := 4
var vita := 4
var attivo := true
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _lampo := 0.0
var _origine := Vector3.ZERO
var _t := 0.0


func _ready() -> void:
	add_to_group("bersaglio")
	collision_layer = 4
	collision_mask = 2  # sente la giocatrice
	var altezza := 1.0 if sospeso else 1.4
	var f := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(0.9, altezza, 1.0)
	f.shape = b
	f.position.y = altezza * 0.5
	add_child(f)
	# Creatura di sale: guscio bianco a placche, nucleo di cristallo viola che pulsa.
	_mesh = MeshInstance3D.new()
	var nucleo := SphereMesh.new()
	nucleo.radius = 0.32
	nucleo.height = 0.64
	_mesh.mesh = nucleo
	_mat = Colori.materiale(Colori.VIOLA, 0.6)
	_mesh.material_override = Materiali.cristallo(3.0)
	_mesh.position.y = altezza * 0.5
	add_child(_mesh)
	var guscio := Materiali.sale()
	for k in 5:
		var placca := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.5, altezza * 0.75, 0.5)
		placca.mesh = pm
		placca.material_override = guscio
		var a := k * TAU / 5.0
		placca.position = Vector3(cos(a) * 0.32, altezza * 0.45, sin(a) * 0.32)
		placca.rotation = Vector3(sin(a) * 0.5, 0, -cos(a) * 0.5)
		add_child(placca)
	if sospeso:
		for k in 2:  # ali di cristallo
			var ala := MeshInstance3D.new()
			var am := PrismMesh.new()
			am.size = Vector3(0.9, 0.15, 0.5)
			ala.mesh = am
			ala.material_override = Materiali.cristallo(2.0)
			ala.position = Vector3(0.55 if k == 0 else -0.55, altezza * 0.65, 0)
			ala.rotation.z = -0.4 if k == 0 else 0.4
			add_child(ala)
	body_entered.connect(_su_corpo)
	_origine = position


func _physics_process(delta: float) -> void:
	_t += delta
	if sospeso and attivo:
		position.y = _origine.y + sin(_t * 2.0) * 0.25
	if _lampo > 0.0:
		_lampo -= delta
		_mesh.scale = Vector3.ONE * (1.4 if _lampo > 0.0 else 1.0)
	# Contatto continuo: se Nives resta dentro l'area, continua a contare.
	if attivo:
		for b in get_overlapping_bodies():
			_su_corpo(b)


func _su_corpo(corpo: Node) -> void:
	if attivo and corpo.has_method("tocca_nemico"):
		corpo.tocca_nemico(self)


func colpisci(danno: int) -> void:
	if not attivo:
		return
	vita -= danno
	_lampo = 0.08
	if vita <= 0:
		_abbatti()


func _abbatti() -> void:
	attivo = false
	Effetti.esplosione(get_parent(), global_position + Vector3(0, 0.6, 0), Colori.VIOLA, 0.9)
	visible = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	var nives := get_tree().get_first_node_in_group("giocatrice")
	if nives:
		nives.bersagli_abbattuti += 1
	await get_tree().create_timer(3.0).timeout
	vita = vita_max
	attivo = true
	visible = true
	monitoring = true
	monitorable = true
