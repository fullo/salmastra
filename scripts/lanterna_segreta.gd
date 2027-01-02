extends Area2D
## Lanterna segreta: si accende se la Torcia la illumina per un attimo, o se la raggiunge l'onda dell'Eco (che però
## arriva solo a 6 unità, 8 al livello III); gli altri colpi la fanno tintinnare e basta. Accesa, libera un premio che vola da Nives (vale come segreto: dà il pezzo d'arma
## mancante, se c'è) oppure fa comparire dei mostri; battuti tutti, il premio arriva lo stesso.
## È sempre facoltativa; quella che apre la strada ai boss è lanterna_del_velo.gd.
## Si crea con LivelloBase._lanterna(), _lanterna_nel_blocco() o _lanterna_mostri().

const U := 29.0
const Premio := preload("res://scripts/premio.gd")
const Segreto := preload("res://scripts/segreto.gd")
const SPENTA := preload("res://assets/a_3_tempesta/mostri/fanale/spento.png")
const ACCESA := preload("res://assets/a_3_tempesta/mostri/fanale/acceso.png")
const TEMPO_LUCE := 0.35  # secondi nella luce della Torcia per accenderla
const TOLLERANZA := 16.0  # pixel fra il centro del raggio e il vetro
const PREAVVISO := 0.9  # secondi fra le braci e la comparsa dei mostri
const AIUTO := "Forse ti serve una torcia per accenderla: torna più tardi."
const AIUTO_ECO := "L'onda dell'Eco può accenderla, se le arrivi vicino."

var id := ""
var premio := "rosa"
var mostri: Array = []  # [costruttore, specie, posizione in unità, opzioni]; vuoto = lanterna col premio
var appesa := "boa"  # "boa": sospesa a un galleggiante; "catena": appesa a un soffitto; "terra": appoggiata
var catena := 1.0  # in unità, solo per "catena"
var blocco: StaticBody2D  # il blocco che la nasconde, se c'è

var accesa := false
var luce := 0.0
var _t := 0.0
var _tinta := 0.0  # lampo del tintinnio
var _da_creare: Array = []
var _creati: Array = []
var _attesa := 0.0
var _nives: Node2D


func _ready() -> void:
	add_to_group("lanterna_segreta")
	if mostri.is_empty():
		add_to_group("lanterna_con_premio")  # queste si contano fra i segreti del livello
	collision_layer = 4  # ferma i colpi, che la fanno tintinnare; non è un "bersaglio" per mine e Folgore
	collision_mask = 0
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(16, 26)
	f.shape = r
	add_child(f)
	z_index = 1
	_t = randf() * 4.0
	# al buio un barlume la lascia intravedere anche da spenta (murata, meno)
	add_to_group("luce")
	set_meta("raggio", 16.0 if nascosta() else 34.0)
	set_meta("intensita", 0.45 if nascosta() else 0.6)
	if nascosta():
		collision_layer = 0


func nascosta() -> bool:
	return is_instance_valid(blocco) and blocco.is_in_group("fragile")


## Colpita da un'arma qualunque: un tintinnio dice che lì c'è qualcosa, ma serve la luce.
func colpisci(_danno: int) -> void:
	if accesa or _nel_fascio():
		return
	_tinta = 0.12
	Suoni.suona("tintinnio", -4.0, 1.3)
	_aiuta()


## Chi non ha con sé la Torcia non può sapere che cosa manca: glielo dice il primo colpo in ogni livello.
func _aiuta() -> void:
	var livello := get_parent()
	if Partita.porta("fascio") or livello.has_meta("aiuto_lanterna"):
		return
	var hud: Variant = livello.get("hud")
	if hud == null:
		return
	livello.set_meta("aiuto_lanterna", true)
	hud.suggerisci(AIUTO_ECO if Partita.porta("eco") else AIUTO)


func _nel_fascio() -> bool:
	if not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
	var f: Node2D = _nives.get("_fascio") if _nives else null
	if f == null or not f.visible:
		return false
	var dir := Vector2.RIGHT.rotated(f.angolo)
	var v := global_position - f.global_position
	var lungo := v.dot(dir)
	return lungo > 0.0 and lungo < f.lunghezza + 14.0 and absf(v.cross(dir)) < TOLLERANZA


func _physics_process(delta: float) -> void:
	_t += delta
	_tinta = maxf(_tinta - delta, 0.0)
	if _da_creare.is_empty():
		Vista.ridisegna(self, 320.0 + catena * U)
	else:
		queue_redraw()  # le braci compaiono lontano da qui
	if accesa:
		_evoca(delta)
		return
	if nascosta():
		return
	if collision_layer == 0:  # blocco appena rotto
		collision_layer = 4
		set_meta("raggio", 34.0)
		set_meta("intensita", 0.6)
	if Partita.segreti_livello.has(id):
		_illumina()  # già scoperta prima di ricominciare dall'ultimo salvataggio
	elif _nel_fascio():
		luce += delta
		if luce >= TEMPO_LUCE:
			accendi()
	else:
		luce = maxf(luce - delta * 0.5, 0.0)


## Manca l'arma che apre la strada al boss, e questa lanterna può darne un pezzo: si fa notare di più (solo luce, niente
## suono: Francesco, 2027-01-02).
func _chiama() -> bool:
	var arma: Variant = get_parent().get("arma_obbligatoria")
	return arma != null and arma != "" and mostri.is_empty() and not accesa and not Partita.possiede(arma)


func _bagliore() -> void:
	var k := 0.6 + 0.4 * sin(_t * 2.6)
	for i in 5:
		draw_circle(Vector2.ZERO, 16.0 + i * 15.0 + k * 8.0, Color(1.0, 0.82, 0.45, 0.10 - i * 0.014))
	for i in 6:  # il filo di luce che sale, come sugli scrigni ma più alto: si vede da lontano
		draw_rect(Rect2(-3 - i * 2, -190, 6 + i * 4, 180), Color(1.0, 0.85, 0.45, (0.13 - i * 0.02) * (0.6 + 0.4 * k)))


func _illumina() -> void:
	if not is_instance_valid(_nives):
		_nives = get_tree().get_first_node_in_group("giocatrice")
	accesa = true
	collision_layer = 0
	set_meta("raggio", 80.0)
	set_meta("intensita", 0.9)


func accendi() -> void:
	if accesa:
		return
	_illumina()
	Suoni.suona("fanale")
	Effetti.scintille(get_parent(), global_position, Color(1.0, 0.85, 0.45))
	if mostri.is_empty():
		_dai_premio()
	else:
		_da_creare = mostri.duplicate()
		_attesa = PREAVVISO
		Suoni.suona("stridio", -6.0)
		Effetti.testo(get_parent(), global_position + Vector2(0, -30), "La luce ha svegliato qualcosa!", Color(1.0, 0.6, 0.45))


func _dai_premio() -> void:
	var esito: Dictionary = Partita.scopri_segreto(id, premio)
	if esito.is_empty():
		return
	Suoni.suona("segreto")
	# la scritta sta vicino a Nives: la lanterna può essere in cima allo schermo
	Effetti.testo(get_parent(), _nives.global_position + Vector2(0, -78), Segreto.annuncio(esito), Color(1.0, 0.92, 0.6))
	if esito.get("tipo") == "premio":
		_lancia(esito["premio"])


## Il premio vola da Nives: anche dalle lanterne che non si possono raggiungere.
func _lancia(tipo: String) -> void:
	var p := Premio.new()
	p.tipo = tipo
	p.position = position
	p.segue = _nives
	get_parent().add_child.call_deferred(p)


# --- Mostri ------------------------------------------------------------------------------------

func _evoca(delta: float) -> void:
	if _attesa > 0.0:
		_attesa -= delta
		return
	if not _da_creare.is_empty():
		for m in _da_creare.duplicate():
			var pos := Vector2(m[2].x * U, -m[2].y * U)
			if _nives.global_position.distance_to(pos) < 2.2 * U:
				continue  # mai addosso a Nives: aspetta che si sposti
			_da_creare.erase(m)
			Effetti.esplosione(get_parent(), pos + Vector2(0, -12), Color(0.75, 0.4, 0.75), 0.6)
			var c: Node = m[0].call(m[1], m[2], m[3])
			if has_meta("esemplari"):  # il suo numero per l'Enciclopedia
				c.set_meta("esemplare", get_meta("esemplari")[mostri.find(m)])
			_creati.append(c)
		return
	if _creati.is_empty():
		return
	_creati = _creati.filter(func(c): return is_instance_valid(c) and c.get("attivo") != false)
	if _creati.is_empty():
		Suoni.suona("segreto")
		_lancia(premio)


# --- Disegno -------------------------------------------------------------------------------------

func _draw() -> void:
	if _chiama():
		_bagliore()
	if nascosta():
		_crepe_di_luce()
		return
	var dondolo := 0.0 if appesa == "terra" else sin(_t * 1.6) * 0.07
	var su := Vector2.ZERO
	match appesa:
		"boa":
			su.y = roundf(sin(_t * 1.8) * 2.0)
			Scenario.disegna(self, "cassa", 4, su + Vector2(0, -11))
		"catena":
			var n := int(catena * U / 4.0)
			for i in n:
				draw_rect(Rect2(-1 if i % 2 else 0, -15 - (i + 1) * 4, 2 if i % 2 else 1, 4), Color(0.28, 0.19, 0.15))
	if accesa:
		var k := 0.85 + 0.15 * sin(_t * 9.0)
		draw_circle(su, 24.0 * k, Color(1.0, 0.8, 0.4, 0.14))
		draw_circle(su, 13.0 * k, Color(1.0, 0.9, 0.6, 0.2))
	draw_set_transform(su, dondolo)
	if accesa:
		draw_texture_rect_region(ACCESA, Rect2(-9, -15, 18, 30), Rect2(int(_t * 8.0) % 4 * 18, 0, 18, 30))
	else:
		# vetro viola fumo: non si confonde con i fanali della flotta né con le lanterne di salvataggio
		var c := Color(0.86, 0.66, 0.92).lerp(Color(1.9, 1.6, 1.1), clampf(luce / TEMPO_LUCE, 0.0, 1.0))
		draw_texture_rect_region(SPENTA, Rect2(-9, -15, 18, 30), Rect2(0, 0, 18, 30), c.lightened(0.6) if _tinta > 0.0 else c)
		# il riflesso che la fa notare: una stella breve ogni tre secondi
		var b := maxf(0.0, sin(_t * 2.1) - 0.8) * 5.0
		if b > 0.0:
			var s := roundf(5.0 * b)
			draw_rect(Rect2(3 - s, -5, s * 2 + 1, 1), Color(1.0, 0.92, 0.75, b))
			draw_rect(Rect2(3, -5 - s, 1, s * 2 + 1), Color(1.0, 0.92, 0.75, b))
	draw_set_transform(Vector2.ZERO)
	# braci dove stanno per comparire i mostri
	for m in _da_creare:
		var q := Vector2(m[2].x * U, -m[2].y * U) - position
		for i in 5:
			var a := _t * 5.0 + i * TAU / 5.0
			draw_rect(Rect2((q + Vector2(cos(a) * 12.0, -12.0 + sin(a) * 9.0)).round(), Vector2(2, 2)), Color(1.0, 0.5, 0.4, 0.9))


## Ancora murata: dalle fessure del blocco filtra un barlume.
func _crepe_di_luce() -> void:
	var a := 0.6 + 0.35 * sin(_t * 2.2)
	for l in [[-9, -6, 5, 1], [-5, -5, 1, 5], [2, 3, 7, 1], [2, -2, 1, 6], [-3, 9, 4, 1], [6, -10, 1, 5]]:
		draw_rect(Rect2(l[0], l[1], l[2], l[3]), Color(1.0, 0.82, 0.45, a))
