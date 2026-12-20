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
	_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new() if not sospeso else null
	if sospeso:
		var pm := PrismMesh.new()
		pm.size = Vector3(0.9, altezza, 0.9)
		_mesh.mesh = pm
	else:
		bm.size = Vector3(0.9, altezza, 0.9)
		_mesh.mesh = bm
	_mat = Colori.materiale(Colori.VIOLA, 0.6)
	_mesh.material_override = _mat
	_mesh.position.y = altezza * 0.5
	add_child(_mesh)
	var cresta := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.95, 0.15, 0.95)
	cresta.mesh = cm
	cresta.material_override = Colori.materiale(Colori.SALE)
	cresta.position.y = altezza
	add_child(cresta)
	body_entered.connect(_su_corpo)
	_origine = position


func _physics_process(delta: float) -> void:
	_t += delta
	if sospeso and attivo:
		position.y = _origine.y + sin(_t * 2.0) * 0.25
	if _lampo > 0.0:
		_lampo -= delta
		_mat.albedo_color = Colori.SALE if _lampo > 0.0 else Colori.VIOLA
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
