extends Node2D
## Folgorite spenta: il tubo di vetro lasciato da un fulmine. La Folgore la riaccende (accendi()) e allora
## emette `accesa`. Un fulmine vero può accenderla allo stesso modo. Se ha una `porta`, la apre: il segreto
## che la porta nasconde compare solo allora.

signal accesa

const U := 29.0
var accesa_ora := false
var spenta: Texture2D  # al posto del tubo di vetro, un altro disegno (la lampada del campo): spenta e accesa
var lume: Texture2D
var porta: Sprite2D
var segreto: Node2D
var _t := 0.0
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group("folgorite")
	z_index = -1
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/d_1_deserto/oggetti/folgorite.png")
	_sprite.hframes = 4
	if spenta:
		_sprite.texture = spenta
		_sprite.hframes = 1
	_sprite.offset.y = -_sprite.texture.get_height() * 0.5 + 2
	add_child(_sprite)
	# solo per dare un centro all'arco: non è un ostacolo
	var f := CollisionShape2D.new()
	f.position.y = -22 if spenta else -40
	add_child(f)
	if segreto:
		segreto.visible = false
		segreto.set_deferred("monitoring", false)
		segreto.process_mode = Node.PROCESS_MODE_DISABLED


func accendi() -> void:
	if accesa_ora:
		return
	accesa_ora = true
	_t = 0.0
	add_to_group("luce")
	set_meta("raggio", 60.0)
	set_meta("intensita", 0.8)
	Suoni.suona("folgorite", -3.0)
	Effetti.scintille(get_parent(), global_position + Vector2(0, -50), Color(1.0, 0.85, 0.5))
	if lume:
		_sprite.texture = lume
	accesa.emit()
	if porta:
		porta.frame = 1
		await get_tree().create_timer(0.7).timeout
		if not is_instance_valid(porta):
			return
		porta.frame = 2
		Suoni.suona("cancello", -6.0)
		if is_instance_valid(segreto):
			segreto.visible = true
			segreto.monitoring = true
			segreto.process_mode = Node.PROCESS_MODE_INHERIT


func _process(delta: float) -> void:
	_t += delta
	if spenta:
		_sprite.modulate = Color(1.6, 1.5, 1.2) if not accesa_ora and fmod(_t, 3.2) < 0.18 else Color.WHITE
	elif accesa_ora:
		_sprite.frame = 2 if _t < 0.25 else 3
		_sprite.modulate = Color.WHITE.lerp(Color(1.25, 1.15, 1.0), 0.5 + 0.5 * sin(_t * 5.0))
	else:
		# ogni tanto una scintilla in punta: si capisce che aspetta la corrente
		_sprite.frame = 1 if fmod(_t, 3.2) < 0.18 else 0
