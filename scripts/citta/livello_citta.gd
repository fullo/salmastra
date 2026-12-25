class_name LivelloCitta
extends LivelloBase
## Base comune delle tappe del bioma E (la città riemersa).
##   Terreno: "terrazza" (pietra), "tegole" (tetti), "sabbia", "fragile", "muro", "fondo".
##     Una tappa aggiunge i suoi materiali in `materiali`, prima di costruire.
##   Oggetti: _oggetto, _piattaforma ("solaio" o "solaio_rotto"), _cede, _ruota, _ponte, _saracinesca, _lampione.
##   Nemici comuni: _della_citta("piccione" | "topo" | "ragno" | "gargolla", ...).
##   Zone col nome e arena del boss: si riempiono zone_nomi, arena_* e _nuovo_boss(); il resto lo fa la base.

const Creatura := preload("res://scripts/citta/creatura_citta.gd")
const RuotaSfera := preload("res://scripts/citta/ruota_sfera.gd")
const Ponte := preload("res://scripts/citta/ponte.gd")
const Saracinesca := preload("res://scripts/citta/saracinesca.gd")
const TER := "res://assets/citta/terreno/"
const OGG := "res://assets/citta/oggetti/"

## materiale -> [cartella, cima, riempimento, righe della cima sopra il bordo]
var materiali := {
	"terrazza": [TER, "terrazza", "terrazza", 5.0],
	"tegole": [TER, "tegole", "tegole", 1.0],
	"fragile": [TER, "fragile", "fragile", 5.0],
	"muro": [TER, "terrazza", "muro", 5.0],
	"fondo": [TER, "terrazza", "fondo", 5.0],
	"sabbia": ["res://assets/deserto/terreno/", "sabbia", "sabbia", 2.0],
}

# --- da riempire nelle tappe ---
var zone_nomi: Array = []  # [x, nome]
var musica_livello := "citta"
var musica_boss := "citta_boss"
var arena_x0 := INF  # arena del boss, in unità
var arena_x1 := INF
var arena_y := 0.0  # la quota più bassa inquadrata è una unità sotto
var arena_alta := 12.0  # altezza del cancello
var ingresso_boss := 1.5  # quanto si entra prima che il boss si svegli
var testo_vittoria := ""

var boss: Node2D
var combattimento := false
var vinto := false
var _zona_nome := -1
var _cancello: StaticBody2D
var _riarmo := 0.0


func _ready() -> void:
	massi = false
	super._ready()


func _crea_sfondo() -> Node:
	return SfondoCitta.new()


## In città non soffia la tempesta.
func _vento() -> void:
	pass


func _dopo_nives() -> void:
	Partita.vita_persa.connect(_azzera_arena)
	Partita.fine_partita.connect(_azzera_arena)


func inizio() -> void:
	_zona_nome = -1


# --- Terreno ----------------------------------------------------------------------------------

func _suolo(x0: float, x1: float, y: float, tipo := "terrazza", profondita := 14.0) -> StaticBody2D:
	return super._suolo(x0, x1, y, tipo, profondita)


func _rett(x0: float, y0: float, x1: float, y1: float, tipo := "terrazza") -> StaticBody2D:
	return super._rett(x0, y0, x1, y1, tipo)


func _materiale(tipo: String, mezza: float, crosta := true) -> ShaderMaterial:
	var mat := super._materiale(tipo, mezza, crosta)
	if not materiali.has(tipo):
		return mat
	var m: Array = materiali[tipo]
	mat.set_shader_parameter("usa_tavole", true)
	mat.set_shader_parameter("crepe", 0.0)
	mat.set_shader_parameter("tex_cima", load("%s%s_cima.png" % [m[0], m[1]]))
	mat.set_shader_parameter("tex_pieno", load("%s%s_pieno.png" % [m[0], m[2]]))
	mat.set_shader_parameter("cima_bordo", m[3])
	return mat


func _fondo(x0: float, y0: float, x1: float, y1: float, tipo := "fondo", scuro := 0.42) -> Polygon2D:
	return super._fondo(x0, y0, x1, y1, tipo, clampf(scuro * 1.8, 0.55, 0.95))


## Solaio sospeso, che si attraversa da sotto: "solaio" intero o "solaio_rotto" crepato.
func _piattaforma(x0: float, x1: float, y: float, tipo := "solaio") -> StaticBody2D:
	var corpo := _blocco(Vector2((x0 + x1) * 0.5, y - 0.25), Vector2(x1 - x0, 0.5), "terrazza")
	var forma: CollisionShape2D = corpo.get_child(0)
	forma.one_way_collision = true
	forma.one_way_collision_margin = 6.0
	var poli: Polygon2D = corpo.get_meta("blocco")
	corpo.remove_meta("blocco")
	var tex: Texture2D = load(TER + tipo + "_piattaforma.png")
	var mat: ShaderMaterial = poli.material
	mat.set_shader_parameter("piattaforma", true)
	mat.set_shader_parameter("tex_cima", tex)
	mat.set_shader_parameter("cima_bordo", 2.0)
	mat.set_shader_parameter("estremi", 20.0)
	var m := Vector2((x1 - x0) * U * 0.5, 0.25 * U)
	var sotto := -m.y - 2.0 + tex.get_height()
	poli.polygon = PackedVector2Array([Vector2(-m.x, -m.y - 2.0), Vector2(m.x, -m.y - 2.0), Vector2(m.x, sotto), Vector2(-m.x, sotto)])
	return corpo


## La piattaforma crolla dopo mezzo secondo sotto i piedi, poi torna.
func _cede(piattaforma: StaticBody2D) -> void:
	piattaforma.add_child(Cedevole.new())


# --- Oggetti ------------------------------------------------------------------------------------

func _oggetto(nome: String, pos: Vector2, specchia := false, cartella := OGG) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(cartella + nome + ".png")
	s.centered = false
	s.offset = Vector2(-roundf(s.texture.get_width() * 0.5), -s.texture.get_height() + 3)
	s.position = u(pos.x, pos.y)
	s.flip_h = specchia
	s.z_index = -3
	add_child(s)
	return s


## Lampione acceso (la fiamma trema e fa luce) o spento.
func _lampione(x: float, y: float, acceso := true, specchia := false) -> Sprite2D:
	var s := _oggetto("lampione", Vector2(x, y), specchia)
	s.hframes = 4
	s.offset.x = -26.0
	if acceso:
		s.frame = 1
		s.add_to_group("luce")
		s.set_meta("raggio", 70.0)
		s.set_meta("intensita", 0.8)
		var t := s.create_tween().set_loops()
		for f in [2, 3, 1, 3]:
			t.tween_interval(0.16)
			t.tween_callback(s.set_frame.bind(f))
	return s


## Ruota a sfera appoggiata a terra in `pos` (vedi ruota_sfera.gd per le opzioni e i segnali).
func _ruota(pos: Vector2, opzioni := {}) -> Node2D:
	var r := RuotaSfera.new()
	for k in opzioni:
		r.set(k, opzioni[k])
	r.position = u(pos.x, pos.y)
	add_child(r)
	return r


## Ponte mobile largo 6,3 unità: `giu` e `su` sono le due posizioni del centro del suo piano. Se si passa una
## ruota, è lei a muoverlo.
func _ponte(giu: Vector2, su: Vector2, ruota: Node2D = null) -> Node2D:
	var p := Ponte.new()
	p.giu = u(giu.x, giu.y)
	p.su = u(su.x, su.y)
	add_child(p)
	if ruota:
		ruota.mossa.connect(p.muovi)
	return p


## Saracinesca di ferro da terra (y0) fino a y1: la piega solo la Calamita.
func _saracinesca(x: float, y0: float, y1: float) -> Node2D:
	var s := Saracinesca.new()
	s.alta = (y1 - y0) * U
	s.position = u(x, y0)
	add_child(s)
	return s


## Nemico comune del bioma E: "piccione", "topo", "ragno" o "gargolla" (vedi creatura_citta.gd). Per il ragno la
## posizione è il punto del soffitto a cui è appeso il cavo.
func _della_citta(specie: String, pos: Vector2, opzioni := {}) -> Node2D:
	var c: Node2D = Creatura.new()
	c.specie = specie
	for k in opzioni:
		c.set(k, opzioni[k])
	c.position = u(pos.x, pos.y)
	add_child(c)
	return c


# --- Andamento e arena -----------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var x := nives.global_position.x / U
	var z := -1
	for i in zone_nomi.size():
		if x >= zone_nomi[i][0]:
			z = i
	if z != _zona_nome:
		_zona_nome = z
		if z >= 0:
			hud.avviso("%d · %s" % [z + 1, zone_nomi[z][1]], 3.0)
	# anche dopo una vita persa col boss: il tema riprende da qui
	if Partita.in_gioco() and not combattimento and not vinto:
		Suoni.musica(musica_livello)
	nives.limite_caduta = 30.0 * U
	if arena_x0 == INF:
		return
	if sfondo.has_method("sala"):
		sfondo.sala(clampf((x - (arena_x0 - 8.0)) / 6.0, 0.0, 1.0), (arena_x0 + arena_x1) * 0.5 * U)
	_riarmo -= delta
	if _riarmo <= 0.0 and not combattimento and not vinto and x > arena_x0 + ingresso_boss and x < arena_x1 and Partita.in_gioco():
		_inizia_boss()


## Da ridefinire: crea il boss già configurato (segnale `sconfitta`, metodo sveglia(), nome_boss, vita, vita_max).
func _nuovo_boss() -> Node2D:
	return null


func _crea_boss() -> void:
	boss = _nuovo_boss()
	if boss == null:
		return
	add_child(boss)
	boss.sconfitta.connect(_su_boss_sconfitto)


func _inizia_boss() -> void:
	combattimento = true
	_cancello = _rett(arena_x0 - 1.0, arena_y, arena_x0, arena_y + arena_alta, "terrazza")
	var quota := _cancello.position.y
	_cancello.position.y += (arena_alta + 1.0) * U  # il muro sale dal pavimento
	create_tween().tween_property(_cancello, "position:y", quota, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Suoni.suona("schianto", -4.0)
	camera.limit_left = int((arena_x0 - 0.5) * U)
	camera.limit_right = maxi(camera.limit_left + 666, int((arena_x1 + 0.5) * U))
	camera.limit_bottom = int(-(arena_y - 1.0) * U)
	camera.limit_top = camera.limit_bottom - 360
	if not is_instance_valid(boss):
		_crea_boss()
	if boss == null:
		return
	boss.sveglia()
	hud.boss = boss
	hud.avviso(boss.nome_boss, 2.5)
	Suoni.musica(musica_boss)


## Dopo una vita persa durante lo scontro l'arena torna com'era e il boss si riaddormenta.
func _azzera_arena() -> void:
	if not combattimento or vinto:
		return
	combattimento = false
	_riarmo = 1.0
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	hud.boss = null
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	camera.limit_top = int(limiti.position.y)
	camera.limit_bottom = int(limiti.end.y)
	Suoni.musica("")
	_crea_boss.call_deferred()


func _su_boss_sconfitto() -> void:
	vinto = true
	hud.boss = null
	if testo_vittoria != "":
		hud.avviso(testo_vittoria, 3.0)
	Suoni.musica("")
	await get_tree().create_timer(2.0).timeout
	Partita.vinci()


## Solaio crepato: dopo mezzo secondo sotto i piedi crolla, poi torna al suo posto.
class Cedevole extends Node:
	var _corpo: StaticBody2D
	var _peso := 0.0
	var _giu := false
	var _casa := Vector2.ZERO

	func _ready() -> void:
		_corpo = get_parent()
		_casa = _corpo.position

	func _physics_process(delta: float) -> void:
		var n := get_tree().get_first_node_in_group("giocatrice") as CharacterBody2D
		if _giu or n == null:
			return
		var mezza: Vector2 = _corpo.get_child(0).shape.size * 0.5
		var d := n.global_position - _corpo.global_position
		var sopra := absf(d.x) < mezza.x + 8.0 and absf(d.y + mezza.y) < 6.0 and n.is_on_floor()
		_peso = _peso + delta if sopra else maxf(_peso - delta * 0.5, 0.0)
		_corpo.position = _casa + (Vector2(randf_range(-1.5, 1.5), 0) if _peso > 0.1 else Vector2.ZERO)
		if _peso > 0.6:
			_cade()

	func _cade() -> void:
		_giu = true
		Suoni.suona("sgretola", -4.0)
		var forma: CollisionShape2D = _corpo.get_child(0)
		forma.set_deferred("disabled", true)
		_corpo.modulate.a = 0.0
		var pezzi := Sprite2D.new()
		pezzi.texture = load(OGG + "solaio_pezzi.png")
		pezzi.position = _casa + Vector2(0, 8)
		_corpo.get_parent().add_child(pezzi)
		var tp := pezzi.create_tween()
		tp.tween_property(pezzi, "position:y", _casa.y + 230.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tp.parallel().tween_property(pezzi, "modulate:a", 0.0, 0.8)
		tp.tween_callback(pezzi.queue_free)
		var t := _corpo.create_tween()
		t.tween_interval(3.0)
		t.tween_callback(func():
			_corpo.position = _casa
			forma.disabled = false
			_peso = 0.0
			_giu = false)
		t.tween_property(_corpo, "modulate:a", 1.0, 0.4)
