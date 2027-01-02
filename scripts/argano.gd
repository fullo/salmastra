extends Node2D
## Meccanismo fermo che solo la Folgore rimette in moto: accanto all'argano c'è una folgorite, la stessa della lezione nelle
## Dune Lucide (bioma D). Ciò che si muove sta nella stessa inquadratura, così si vede subito che cosa si è aperto (richiesta di
## Francesco, 2027-01-02). Lo costruisce LivelloBase._argano(). L'origine è il piede dell'argano.
##   "mensola"     un pianale col suo scrigno, appeso troppo in alto: cala da `da` a `a`
##   "cassa"       una cassa chiusa al gancio: cala e si apre, dentro c'è lo scrigno
##   "cabina"      una cabina che sale dal vuoto fino al bordo, con lo scrigno dentro
##   "passerella"  un tavolato che si stende in orizzontale da `da` a `a`
##   "ponte"       un ponte levatoio che chiude una nicchia: si abbassa verso destra; `da` è il cardine
##   "nicchia"     niente argano: una lampada, e al suo lume si vede una nicchia in `a`

const U := 29.0
const Folgorite := preload("res://scripts/deserto/folgorite.gd")
const SCENA := "res://assets/b_2_monte/scena/"
const DURATA := 2.2
## Per i pezzi appesi: disegno, punto del disegno (dall'alto) dove si posano i piedi, larghezza del piano in unità (0 = niente piano).
const APPESI := {"mensola": [SCENA + "pianale.png", 73.0, 3.6], "cassa": ["res://assets/a_2_porto/scena/carico.png", 50.0, 0.0], "cabina": [SCENA + "cabina.png", 99.0, 2.4]}
const LAMPADE := ["res://assets/e_3_cantiere/oggetti/lampada_0.png", "res://assets/e_3_cantiere/oggetti/lampada_1.png"]

var forma := "mensola"
var da := Vector2.ZERO  # pixel, nel livello
var a := Vector2.ZERO
var aggancio := Vector2.ZERO  # dove la fune scende: la carrucola in cima
var rinvii: Array = []  # punti (pixel, nel livello) da cui la fune passa fra l'argano e l'aggancio
var segreto: Area2D
var folgorite: Node2D
var k := 0.0  # 0 fermo, 1 arrivato
var _parte := false
var _mobile: AnimatableBody2D
var _piano: CollisionShape2D
var _pezzo: Sprite2D
var _ruota: Sprite2D


func _ready() -> void:
	z_index = -1
	add_to_group("argano")
	folgorite = Folgorite.new()
	if forma == "nicchia":
		folgorite.spenta = load(LAMPADE[0])
		folgorite.lume = load(LAMPADE[1])
	else:
		_ruota = Sprite2D.new()
		_ruota.texture = load(SCENA + "ruota_argano.png")
		_ruota.offset.y = -38
		add_child(_ruota)
		folgorite.position.x = 1.7 * U
	add_child(folgorite)
	folgorite.accesa.connect(_avvia)
	if forma == "nicchia":
		_nascondi_segreto()
		return
	_mobile = AnimatableBody2D.new()
	_mobile.sync_to_physics = false
	_mobile.position = da - position
	_mobile.collision_mask = 0
	_piano = CollisionShape2D.new()
	_piano.shape = RectangleShape2D.new()
	_piano.one_way_collision = true
	_piano.one_way_collision_margin = 6.0
	_mobile.add_child(_piano)
	_pezzo = Sprite2D.new()
	_pezzo.centered = false
	_mobile.add_child(_pezzo)
	add_child(_mobile)
	if APPESI.has(forma):
		var d: Array = APPESI[forma]
		_pezzo.texture = load(d[0])
		_pezzo.position = Vector2(-_pezzo.texture.get_width() * 0.5, -d[1]).round()
		_piano.shape.size = Vector2(maxf(d[2], 0.1) * U, 10)
		_piano.position.y = 5
		_piano.disabled = d[2] == 0.0 or forma == "cabina"
		if forma != "mensola":
			_nascondi_segreto()
	else:
		_pezzo.texture = load(SCENA + "passerella_intera.png")
		_pezzo.region_enabled = true
		_piano.disabled = true
		if forma == "ponte":  # alzato è un portello: ferma Nives e i colpi
			var chiuso := CollisionShape2D.new()
			chiuso.shape = RectangleShape2D.new()
			chiuso.shape.size = Vector2(8, a.x - da.x)
			chiuso.position = Vector2(4, -(a.x - da.x) * 0.5)
			_mobile.add_child(chiuso)
	_posa()


func _nascondi_segreto() -> void:
	segreto.visible = false
	segreto.set_deferred("monitoring", false)
	segreto.process_mode = Node.PROCESS_MODE_DISABLED


func _mostra_segreto() -> void:
	segreto.visible = true
	segreto.monitoring = true
	segreto.process_mode = Node.PROCESS_MODE_INHERIT


func _avvia() -> void:
	_parte = true
	if forma == "nicchia":
		_mostra_segreto()
		segreto.modulate.a = 0.0
		segreto.create_tween().tween_property(segreto, "modulate:a", 1.0, DURATA * 0.5)
		return
	if forma == "cabina":
		_piano.disabled = false
	Suoni.suona("catena_gru", -4.0)


func _physics_process(delta: float) -> void:
	if not _parte or k >= 1.0:
		return
	k = minf(k + delta / DURATA, 1.0)
	if _ruota:  # la ruota ha i denti: a scatti piccoli sembra che giri
		_ruota.offset = Vector2(roundf(sin(k * 90.0)), -38)
	_posa()
	if k >= 1.0 and forma != "nicchia":
		_arrivato()


func _posa() -> void:
	queue_redraw()
	var s := smoothstep(0.0, 1.0, k)
	if APPESI.has(forma):
		_mobile.position = (da.lerp(a, s) - position).round()
		segreto.position = position + _mobile.position
	elif forma == "passerella":
		var lungo := (a.x - da.x) * s
		_srotola(absf(lungo))
		_pezzo.position = Vector2(minf(lungo, 0.0), -9)
	elif forma == "ponte":
		_srotola(a.x - da.x)
		_mobile.rotation = -PI * 0.5 * (1.0 - s * s)
		_pezzo.position = Vector2(0, -5)


## Il tavolato ha 95 pixel di disegno: quanto basta, per i nostri passaggi se ne mostra un pezzo o lo si allunga.
func _srotola(lungo: float) -> void:
	_pezzo.visible = lungo >= 1.0
	_pezzo.region_rect = Rect2(0, 0, minf(lungo, 95.0), 24)
	_pezzo.scale.x = maxf(lungo / 95.0, 1.0)


func _arrivato() -> void:
	Suoni.suona("ferraglia", -6.0)
	Effetti.scuoti(0.15)
	match forma:
		"cassa":
			_pezzo.visible = false
			Effetti.esplosione(get_parent(), a + Vector2(0, -12), Color(0.8, 0.6, 0.35), 0.6)
			_mostra_segreto()
		"cabina":
			_mostra_segreto()
		"passerella", "ponte":
			var lungo := a.x - da.x
			_mobile.rotation = 0.0
			_piano.shape.size = Vector2(absf(lungo), 10)
			_piano.position = Vector2(lungo * 0.5, 5)
			_piano.disabled = false
			if forma == "ponte":
				(_mobile.get_child(2) as CollisionShape2D).disabled = true


func _draw() -> void:
	if forma == "nicchia":
		var q := a - position
		var luce := minf(k * 2.0, 1.0)
		for o in [[20.0, Color(0.5, 0.42, 0.46, luce)], [16.0, Color(0.27, 0.19, 0.19, luce)]]:
			draw_rect(Rect2(q.x - o[0], q.y - 34, o[0] * 2, 34), o[1])
			draw_circle(q + Vector2(0, -34), o[0], o[1])
		return
	# la fune: dall'argano alla carrucola e da lì al pezzo che si muove
	var punti := PackedVector2Array([Vector2(0, -40)])
	for r in rinvii:
		punti.append(r - position)
	punti.append(aggancio - position)
	match forma:
		"passerella": punti.append(_mobile.position + Vector2((a.x - da.x) * smoothstep(0.0, 1.0, k), -6))
		"ponte": punti.append(_mobile.position + Vector2(a.x - da.x, 0).rotated(_mobile.rotation))
		_:
			if k < 1.0 or forma != "cassa":
				punti.append(_mobile.position + Vector2(0, -APPESI[forma][1] + 4))
	draw_polyline(punti, Color(0.13, 0.1, 0.12), 3.0)
	draw_polyline(punti, Color(0.5, 0.42, 0.36), 1.0)
