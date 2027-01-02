class_name LivelloBase
extends Node2D
## Base comune dei livelli: costruttori di terreno, creature, casse, lanterne,
## telecamera che segue Nives, interfaccia e vento.
## Le coordinate dei livelli sono in unità (U = 29 pixel) con la Y verso l'alto,
## e la funzione u() le converte in pixel dello schermo.

const U := 29.0
const Giocatrice := preload("res://scripts/giocatrice.gd")
const Mostro := preload("res://scripts/mostro.gd")
const Salvataggio := preload("res://scripts/salvataggio.gd")
const Cassa := preload("res://scripts/cassa.gd")
const Premio := preload("res://scripts/premio.gd")
const Hud := preload("res://scripts/hud.gd")
const Falsa := preload("res://scripts/falsa.gd")
const Passaggio := preload("res://scripts/passaggio.gd")
const Stormo := preload("res://scripts/stormo.gd")
const Segreto := preload("res://scripts/segreto.gd")
const Velo := preload("res://scripts/velo.gd")
const PassaggioArma := preload("res://scripts/passaggio_arma.gd")
const SogliaArma := preload("res://scripts/soglia_arma.gd")
const Argano := preload("res://scripts/argano.gd")
const Grata := preload("res://scripts/grata.gd")
const Vaso := preload("res://scripts/vaso.gd")
const Lanterna := preload("res://scripts/lanterna_segreta.gd")
const BloccoLanterna := preload("res://scripts/blocco_lanterna.gd")

var nives: CharacterBody2D
var camera: Camera2D
var hud: CanvasLayer
var sfondo: Node
var cartelli: Array = []
var ricompaiono := false  # nella zona di prova le creature tornano dopo 3 secondi
var partenza := Vector2.ZERO  # in unità
var limiti := Rect2(-100000, -100000, 200000, 200000)  # limiti della telecamera, in pixel
var arma_obbligatoria := ""  # l'arma del bioma che apre la strada al boss: finché manca, le lanterne spente brillano
var armi_da_trovare: Array = []  # armi i cui pezzi si trovano nei segreti da questo livello in poi
var massi := true  # massi di sale sugli spigoli del terreno (nel deserto di vetro no)
var massi_viola := false  # nella grotta i massi sugli spigoli sono grigio-viola come la roccia
var _materiali := {}
var _anticipo := 0.0
var _camera_vera := Vector2.ZERO  # posizione non arrotondata
var _camera_scritta := Vector2.INF
const SEGUE_BASSO := 0.4  # quota del salto seguita appena staccata da terra...
const SEGUE_ALTO := 0.0025  # ...e quanto cresce a ogni pixel di altezza
const TEMPO_IN_ARIA := 1.3  # secondi: oltre, non è più un salto (correnti, condotte, magneti) e si torna a seguirla
var _stacco_y := 0.0  # altezza dei piedi allo stacco del salto
var _quota := 0.0  # altezza dei piedi a cui si riferisce l'inquadratura
var _vel_quota := 0.0
var _t_aria := 0.0
var _insegue := false  # in aria senza un salto normale: la si segue per intero finché non atterra
const PAVIMENTO_A_DITA := 56.0  # distanza minima dei piedi dal fondo dello schermo, coi comandi da toccare
var _alza := 0.0
var _alza_meta := 0.0
var _alza_in_arena := false
const DISSOLVENZA := 2.5  # secondi per passare dal fondale del livello a quello dell'arena, e viceversa
const ANTICIPO_ARENA := 17.0  # quante unità prima dell'arena comincia: di corsa finisce quando il boss si sveglia
const PLANATA := 1.4  # secondi in cui l'inquadratura raggiunge i limiti nuovi (boss che si sveglia, boss sconfitto)
var _k_fondale := -1.0  # -1: ancora da decidere
var _nives_prima := Vector2.INF
var _limiti_prima := Vector4.ZERO
var _vista_prima := Vector2.ZERO
var _stacco := Vector2.ZERO
var _t_stacco := PLANATA


static func u(x: float, y: float) -> Vector2:
	return Vector2(x * U, -y * U)


func _ready() -> void:
	if not Partita.in_gioco():
		Partita.nuova_partita()
	sfondo = _crea_sfondo()
	sfondo.process_mode = Node.PROCESS_MODE_ALWAYS
	sfondo.process_priority = 110  # i piani si spostano quando l'inquadratura è decisa
	add_child(sfondo)
	_costruisci()
	_rifinisci_blocchi()
	registra_in_partita()
	nives = Giocatrice.new()
	nives.name = "Nives"
	add_child(nives)
	nives.global_position = u(partenza.x, partenza.y)
	nives.punto_ripartenza = nives.global_position
	_dopo_nives()
	camera = Camera2D.new()
	add_child(camera)
	camera.global_position = nives.global_position
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	camera.limit_top = int(limiti.position.y)
	camera.limit_bottom = int(limiti.end.y)
	add_child(Operatore.new())
	sfondo.camera = camera
	_vento()
	hud = Hud.new()
	hud.layer = 5
	hud.nives = nives
	hud.cartelli = cartelli
	hud.sigla = load("res://scripts/gioco.gd").sigla(scene_file_path)
	add_child(hud)
	Preparazione.livello(self)


## Dice a Partita quanti segreti ha il livello e quali armi vi si ricompongono.
## Va richiamata anche dopo Partita.nuova_partita() (dalla schermata del titolo).
func registra_in_partita() -> void:
	Partita.ripartisci_punti(_valore_dei_mostri(), scene_file_path.get_file().get_basename())
	var segreti := get_children().filter(func(n): return n.is_in_group("segreto") or n.is_in_group("lanterna_con_premio") or n.is_in_group("vaso_segreto")).filter(func(n): return Partita.ripartenza > 0 or not n.is_in_group("solo_ripartenza")).size()
	Partita.inizia_livello(scene_file_path if scene_file_path != "" else String(name), segreti, armi_da_trovare)


## I punti che si fanno abbattendo tutti i mostri comuni del livello, stormi compresi.
func _valore_dei_mostri() -> int:
	var n := 0
	for c in get_children():
		if c is Stormo:
			n += c.quante * Mostro.PUNTI["rondine"]
		elif c.is_in_group("creatura") and c.get("specie") != null and c.get("sentinella") != true:
			n += c.PUNTI.get(c.specie, 0)
	return n


## Da ridefinire: costruisce il livello.
func _costruisci() -> void:
	pass


## Da ridefinire: dopo aver creato Nives (per esempio per regolare il limite di caduta).
func _dopo_nives() -> void:
	pass


func _crea_sfondo() -> Node:
	return Sfondo.new()


func _physics_process(_delta: float) -> void:
	pass  # la telecamera si muove dopo Nives: vedi _segui


## Telecamera: segue Nives con un po' di anticipo nella direzione di corsa. Viene chiamata quando Nives si è già
## mossa e resta a un numero intero di pixel da lei: se le due posizioni si arrotondano ognuna per conto suo,
## in corsa Nives trema di un pixel avanti e indietro.
func _segui(delta: float) -> void:
	if camera.global_position != _camera_scritta:
		_camera_vera = camera.global_position  # qualcuno l'ha spostata: si riparte da lì
		_stacco_y = nives.global_position.y
		_quota = _stacco_y
		_vel_quota = 0.0
	_anticipo = lerpf(_anticipo, nives.verso * 2.0 * U + nives.velocity.x * 0.15, delta * 2.0)
	_camera_vera.x = lerpf(_camera_vera.x, nives.global_position.x + _anticipo, clampf(delta * 6.0, 0.0, 1.0))
	var ferma := _aggiorna_quota(delta)
	_raggiungi_quota(delta)
	var intera := (nives.global_position + Vector2(0.5, 0.5)).floor()
	var riposta := camera.global_position != _camera_scritta
	camera.global_position = intera + (_camera_vera - nives.global_position).round()
	if ferma:  # l'inquadratura non segue Nives in verticale: non deve prendere il suo arrotondamento
		camera.global_position.y = roundf(_camera_vera.y)
	_camera_scritta = camera.global_position
	camera.offset = Vector2(0, roundf(_alza_pavimento(delta))) + _plana(delta, riposta).round()
	if Effetti.scossa > 0.0:
		camera.offset += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * Effetti.scossa * 8.0
		Effetti.scossa = maxf(Effetti.scossa - delta * 2.0, 0.0)


## Seguire per intero ogni salto faceva andare su e giù tutta la scena e dava nausea; tenerla ferma toglieva slancio e
## nascondeva ciò che sta in alto (Francesco). Nei salti l'inquadratura sale quindi solo in parte: circa metà in un
## salto semplice, di più col doppio, che serve a guardare in alto. Dice se sta seguendo Nives solo in parte.
func _aggiorna_quota(delta: float) -> bool:
	var y := nives.global_position.y
	_t_aria = 0.0 if nives.is_on_floor() else _t_aria + delta
	if nives.is_on_floor():
		_insegue = false
	elif nives._t_salto_muro > 0.0 or _t_aria > TEMPO_IN_ARIA:
		_insegue = true
	if nives.is_on_floor() or _insegue or y > _stacco_y:
		_stacco_y = y
		_quota = y
		return false
	_quota = _stacco_y - quanto_sale(_stacco_y - y)
	return true


## Di quanti pixel sale l'inquadratura quando Nives è `h` pixel sopra lo stacco.
static func quanto_sale(h: float) -> float:
	var piena := (1.0 - SEGUE_BASSO) / (2.0 * SEGUE_ALTO)  # da qui in su la segue passo per passo
	var k := minf(h, piena)
	return SEGUE_BASSO * k + SEGUE_ALTO * k * k + h - k


## Molla senza rimbalzo: parte e si ferma con dolcezza; in caduta è più pronta.
func _raggiungi_quota(delta: float) -> void:
	var meta := _quota - 1.6 * U
	var w := 2.0 / (0.17 if meta > _camera_vera.y else 0.22)
	var scarto := _camera_vera.y - meta
	var spinta := (_vel_quota + w * scarto) * delta
	var e := exp(-w * delta)
	_vel_quota = (_vel_quota - w * spinta) * e
	_camera_vera.y = meta + (scarto + spinta) * e


## Quando un livello cambia i limiti della telecamera (l'arena si chiude, o si riapre) l'inquadratura salterebbe in un
## fotogramma anche di 200 pixel, e con lei il fondale. Qui parte da dov'era e raggiunge il posto nuovo planando.
## `riposta`: qualcuno ha spostato la telecamera (ripartenza da una lanterna), quindi lo stacco è voluto.
func _plana(delta: float, riposta: bool) -> Vector2:
	var nuovi := Vector4(camera.limit_left, camera.limit_top, camera.limit_right, camera.limit_bottom)
	var vista := _vista_nei_limiti()
	_t_stacco = minf(_t_stacco + delta, PLANATA)
	if riposta:
		_t_stacco = PLANATA
	elif nuovi != _limiti_prima:
		_stacco = _vista_prima + _resto_stacco() - vista
		_t_stacco = 0.0
	_limiti_prima = nuovi
	_vista_prima = vista
	return _resto_stacco()


## I limiti possono cambiare anche fra un passo di fisica e il disegno (la fine di un boss la decide spesso un tween):
## senza questo per un fotogramma si vedrebbe il salto.
func _limiti_cambiati_dopo() -> void:
	if Vector4(camera.limit_left, camera.limit_top, camera.limit_right, camera.limit_bottom) == _limiti_prima or camera.global_position != _camera_scritta:
		return
	camera.offset -= _resto_stacco().round()
	camera.offset += _plana(0.0, false).round()


func _resto_stacco() -> Vector2:
	return _stacco * (1.0 - smoothstep(0.0, 1.0, _t_stacco / PLANATA))


## Il centro dell'inquadratura dentro i limiti, come lo calcola Camera2D (senza offset).
func _vista_nei_limiti() -> Vector2:
	var mezza := get_viewport_rect().size * 0.5 / camera.zoom
	var c := camera.global_position
	c.x = minf(maxf(c.x, camera.limit_left + mezza.x), camera.limit_right - mezza.x)
	c.y = maxf(minf(c.y, camera.limit_bottom - mezza.y), camera.limit_top + mezza.y)
	return c


## Quanto si vede il fondale dell'arena (da 0 a 1). Va chiamata a ogni passo: `dentro` dice da che parte sta Nives, poi
## la dissolvenza va a tempo, così dura uguale di corsa e rotolando e non resta a metà se lei si ferma. Quando Nives
## riparte da una lanterna o passa da una porta il fondale è subito quello giusto.
func _sfuma_fondale(delta: float, dentro: bool) -> float:
	var meta := 1.0 if dentro else 0.0
	if _k_fondale < 0.0 or nives.global_position.distance_to(_nives_prima) > 3.0 * U:
		_k_fondale = meta
	_nives_prima = nives.global_position
	_k_fondale = move_toward(_k_fondale, meta, delta / DISSOLVENZA)
	return smoothstep(0.0, 1.0, _k_fondale)


## Sui telefoni in basso ci sono le armi da toccare. Dove la telecamera si ferma con il pavimento a filo dello schermo
## (soprattutto nelle arene) l'inquadratura scende, così il pavimento sta più in alto dei pulsanti (Francesco).
func _alza_pavimento(delta: float) -> float:
	if not Comandi.tocco:
		return 0.0
	var arena := camera.limit_bottom - camera.limit_top <= 361
	if nives.is_on_floor():
		var mezza := 180.0 / camera.zoom.y
		var fondo := minf(maxf(camera.global_position.y, camera.limit_top + mezza) + mezza, camera.limit_bottom)
		var meta := maxf(0.0, nives.global_position.y + PAVIMENTO_A_DITA / camera.zoom.y - fondo)
		# in un'arena, salendo su una sporgenza, l'inquadratura non torna giù
		_alza_meta = maxf(_alza_meta, meta) if arena and _alza_in_arena else meta
		_alza_in_arena = arena
	_alza = move_toward(_alza, _alza_meta, delta * 60.0)
	return _alza


class Operatore extends Node:
	## Muove la telecamera dopo tutti gli altri nodi.
	func _init() -> void:
		process_physics_priority = 100
		process_priority = 100

	func _physics_process(delta: float) -> void:
		get_parent()._segui(delta)

	func _process(_delta: float) -> void:
		get_parent()._limiti_cambiati_dopo()


# --- Costruttori --------------------------------------------------------------

## Un tratto di terreno da x0 a x1 con la cima a quota y; scende in profondità
## così sotto non si vede il vuoto.
func _suolo(x0: float, x1: float, y: float, tipo := "sabbia", profondita := 14.0) -> StaticBody2D:
	return _blocco(Vector2((x0 + x1) * 0.5, y - profondita * 0.5), Vector2(x1 - x0, profondita), tipo)


## Blocco dato per bordi: da x0 a x1, da y0 (sotto) a y1 (sopra).
func _rett(x0: float, y0: float, x1: float, y1: float, tipo := "sale") -> StaticBody2D:
	return _blocco(Vector2((x0 + x1) * 0.5, (y0 + y1) * 0.5), Vector2(absf(x1 - x0), absf(y1 - y0)), tipo)


func _blocco(centro: Vector2, misura: Vector2, tipo := "sabbia", angolo := 0.0) -> StaticBody2D:
	var corpo := StaticBody2D.new()
	corpo.position = u(centro.x, centro.y)
	corpo.rotation = -angolo
	var forma := CollisionShape2D.new()
	var rett := RectangleShape2D.new()
	rett.size = misura * U
	forma.shape = rett
	corpo.add_child(forma)
	var poli := Polygon2D.new()
	var m := misura * U * 0.5
	var mat: ShaderMaterial = _materiale(tipo, m.y).duplicate()
	mat.set_shader_parameter("mezza", m)
	mat.set_shader_parameter("seme", fmod(absf(centro.x * 7.31 + centro.y * 3.17), 97.0))
	poli.material = mat
	corpo.add_child(poli)
	# i fianchi sporgono solo dove non tocca un altro blocco (lo decide _rifinisci_blocchi)
	var lati := MARGINE_LATI if angolo == 0.0 else 0.0
	if angolo != 0.0:
		mat.set_shader_parameter("locale", true)
		poli.z_index = -1  # le rampe passano dietro i blocchi piani: le loro punte non si vedono
	corpo.set_meta("blocco", poli)
	corpo.set_meta("tipo", tipo)
	_margini(poli, m, Vector3(lati, lati, MARGINE_SU))
	if tipo.begins_with("fragile"):
		corpo.add_to_group("fragile")
	add_child(corpo)
	return corpo


const MARGINE_LATI := 5.0
const MARGINE_SU := 6.0

func _margini(poli: Polygon2D, m: Vector2, mg: Vector3) -> void:
	poli.polygon = PackedVector2Array([Vector2(-m.x - mg.x, -m.y - mg.z), Vector2(m.x + mg.y, -m.y - mg.z), Vector2(m.x + mg.y, m.y), Vector2(-m.x - mg.x, m.y)])
	(poli.material as ShaderMaterial).set_shader_parameter("margine", mg)


## Dopo la costruzione: dove due blocchi si toccano di fianco, niente sporgenza né contorno,
## così il terreno continua senza giunture disegnate.
func _rifinisci_blocchi() -> void:
	var blocchi: Array = []
	var vicini: Array = []  # anche le rampe contano come vicini (col loro riquadro)
	for n in get_children():
		if n is StaticBody2D and n.has_meta("blocco"):
			var r: RectangleShape2D = n.get_child(0).shape
			if n.rotation == 0.0:
				blocchi.append([n, Rect2(n.position - r.size * 0.5, r.size)])
				vicini.append(blocchi[-1])
			else:
				var h := r.size * 0.5
				var box := Rect2(n.position, Vector2.ZERO)
				for c in [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(h.x, h.y), Vector2(-h.x, h.y)]:
					box = box.expand(n.position + c.rotated(n.rotation))
				vicini.append([n, box])
	for v in vicini:
		var poli_v: Polygon2D = v[0].get_meta("blocco")
		var liberi := _angoli_liberi(v[0], vicini)
		(poli_v.material as ShaderMaterial).set_shader_parameter("smusso", liberi)
		if v[0].rotation != 0.0:  # anche la testata di una rampa che resta scoperta è irregolare
			_margini(poli_v, v[0].get_child(0).shape.size * 0.5, Vector3(MARGINE_LATI if liberi.x > 0.0 else 0.0, MARGINE_LATI if liberi.y > 0.0 else 0.0, MARGINE_SU))
	for a in blocchi:
		var ra: Rect2 = a[1]
		var sx := MARGINE_LATI
		var dx := MARGINE_LATI
		var fino_sx := 1e6  # un vicino più basso che tocca il fianco: sotto la sua cima niente sporgenza né contorno
		var fino_dx := 1e6
		for b in vicini:
			if b[0] == a[0]:
				continue
			var rb: Rect2 = b[1]
			# un vicino che copre la parte alta del fianco
			var alto := rb.position.y <= ra.position.y + 4.0 and rb.end.y > ra.position.y + 2.0
			if not alto:
				if rb.position.y < ra.end.y and rb.end.y > ra.position.y:
					var giu := rb.position.y - ra.position.y
					if absf(rb.end.x - ra.position.x) < 3.0:
						fino_sx = minf(fino_sx, giu)
					if absf(rb.position.x - ra.end.x) < 3.0:
						fino_dx = minf(fino_dx, giu)
				continue
			if absf(rb.end.x - ra.position.x) < 3.0 or (rb.position.x < ra.position.x - 1.0 and rb.end.x > ra.position.x + 1.0):
				sx = 0.0
			if absf(rb.position.x - ra.end.x) < 3.0 or (rb.position.x < ra.end.x - 1.0 and rb.end.x > ra.end.x + 1.0):
				dx = 0.0
		var poli: Polygon2D = a[0].get_meta("blocco")
		_margini(poli, ra.size * 0.5, Vector3(sx, dx, MARGINE_SU))
		(poli.material as ShaderMaterial).set_shader_parameter("libero_fino", Vector2(fino_sx, fino_dx))
		# massi di sale sugli spigoli liberi e sulle giunture: rompono il profilo dritto
		if not massi or ra.size.y < 0.9 * U:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = int(ra.position.x * 13.0 + ra.position.y * 7.0)
		var cima := ra.position.y
		var minerale: bool = massi_viola or a[0].get_meta("tipo", "") == "miniera"
		for lato in [[ra.position.x, sx, 1.0], [ra.end.x, dx, -1.0]]:
			var libero: bool = lato[1] > 0.0
			if rng.randf() < (0.75 if libero else 0.5):
				var d := Masso.new()
				d.rng_seme = rng.randi()
				d.viola = minerale
				d.position = Vector2(lato[0] + float(lato[2]) * rng.randf_range(4.0, 12.0) * (1.0 if libero else 0.0), cima + 2.0)
				d.larghezza = rng.randf_range(12.0, 22.0)
				add_child(d)
		# lungo le cime più larghe, ogni tanto un masso più piccolo
		var x := ra.position.x + rng.randf_range(4.0, 9.0) * U
		while x < ra.end.x - 3.0 * U:
			if rng.randf() < 0.35:
				var d := Masso.new()
				d.rng_seme = rng.randi()
				d.viola = minerale
				d.position = Vector2(x, cima + 2.0)
				d.larghezza = rng.randf_range(9.0, 15.0)
				add_child(d)
			x += rng.randf_range(6.0, 12.0) * U


const SMUSSO := 13.0  # raggio (pixel) degli angoli consumati, solo nel disegno: la collisione non cambia

## Raggio dello smusso per ogni angolo del blocco (alto-sx, alto-dx, basso-dx, basso-sx): zero dove
## l'angolo tocca un altro blocco, così il terreno continuo resta senza tacche.
func _angoli_liberi(blocco: Node2D, vicini: Array) -> Vector4:
	var m: Vector2 = blocco.get_child(0).shape.size * 0.5
	var r := minf(SMUSSO, minf(m.x, m.y) * 0.8)
	var esito := [0.0, 0.0, 0.0, 0.0]
	var segni := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for i in 4:
		var s: Vector2 = segni[i]
		var libero := true
		for d in [Vector2(5, -5), Vector2(-5, 5), Vector2(5, 5)]:
			var p: Vector2 = blocco.position + ((m + d) * s).rotated(blocco.rotation)
			for v in vicini:
				if v[0] != blocco and (v[1] as Rect2).grow(1.0).has_point(p):
					var h: Vector2 = v[0].get_child(0).shape.size * 0.5
					var q: Vector2 = (p - v[0].position).rotated(-v[0].rotation)
					if absf(q.x) <= h.x + 1.0 and absf(q.y) <= h.y + 1.0:
						libero = false
						break
			if not libero:
				break
		if libero:
			esito[i] = r
	return Vector4(esito[0], esito[1], esito[2], esito[3])


## Piattaforma sottile che si attraversa da sotto (si sale saltando).
func _piattaforma(x0: float, x1: float, y: float, tipo := "relitto") -> StaticBody2D:
	var corpo := _blocco(Vector2((x0 + x1) * 0.5, y - 0.25), Vector2(x1 - x0, 0.5), tipo)
	var forma: CollisionShape2D = corpo.get_child(0)
	forma.one_way_collision = true
	forma.one_way_collision_margin = 6.0
	var nome: String = TAVOLE.get(tipo, "")
	if nome != "" and ResourceLoader.exists("res://assets/a_1_salina/terreno/%s_piattaforma.png" % nome):
		# la piattaforma disegnata da Francesco, in tre parti (estremità e centro ripetuto)
		var poli: Polygon2D = corpo.get_meta("blocco")
		corpo.remove_meta("blocco")  # niente sporgenze né massi: ha già le sue estremità
		var tex: Texture2D = load("res://assets/a_1_salina/terreno/%s_piattaforma.png" % nome)
		var mat: ShaderMaterial = poli.material
		mat.set_shader_parameter("piattaforma", true)
		mat.set_shader_parameter("tex_cima", tex)
		var bordo: float = _tavole()[nome].get("piattaforma_bordo", 2)
		mat.set_shader_parameter("cima_bordo", bordo)
		mat.set_shader_parameter("estremi", minf(14.0, (x1 - x0) * U * 0.25))
		var m := Vector2((x1 - x0) * U * 0.5, 0.25 * U)
		poli.polygon = PackedVector2Array([Vector2(-m.x, -m.y - bordo), Vector2(m.x, -m.y - bordo), Vector2(m.x, -m.y - bordo + tex.get_height()), Vector2(-m.x, -m.y - bordo + tex.get_height())])
	return corpo


## Le tavole di terreno di Francesco: materiale del gioco -> nome nelle texture.
const TAVOLE := {"sale": "sale", "sabbia": "sale", "relitto": "relitto", "miniera": "miniera", "pietra": "pietra", "fragile": "fragile", "fragile_sale": "sale"}
static var _info_tavole := {}

static func _tavole() -> Dictionary:
	if _info_tavole.is_empty() and FileAccess.file_exists("res://assets/a_1_salina/terreno/terreno.json"):
		_info_tavole = JSON.parse_string(FileAccess.get_file_as_string("res://assets/a_1_salina/terreno/terreno.json"))
	return _info_tavole


func _materiale(tipo: String, mezza: float, crosta := true) -> ShaderMaterial:
	var chiave := "%s_%d_%s" % [tipo, int(mezza), crosta]
	if _materiali.has(chiave):
		return _materiali[chiave]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/roccia.gdshader")
	mat.set_shader_parameter("mezza_altezza", mezza)
	if not crosta:
		mat.set_shader_parameter("crosta", 0.0)
	match tipo:
		"relitto", "fragile":
			# assi e lamiere dei relitti, con verderame e chiodi
			mat.set_shader_parameter("stile", 1)
			mat.set_shader_parameter("col_chiaro", Color(0.66, 0.48, 0.34))
			mat.set_shader_parameter("col_medio", Color(0.5, 0.34, 0.25))
			mat.set_shader_parameter("col_scuro", Color(0.3, 0.2, 0.16))
			mat.set_shader_parameter("col_crepa", Color(0.16, 0.1, 0.09))
			if tipo == "fragile":
				# assi marce: più scure e incrinate
				mat.set_shader_parameter("col_chiaro", Color(0.56, 0.42, 0.32))
				mat.set_shader_parameter("col_medio", Color(0.42, 0.3, 0.23))
				mat.set_shader_parameter("crepe", 1.0)
		"fragile_sale":
			mat.set_shader_parameter("crepe", 1.0)
			mat.set_shader_parameter("cella", 0.6)
		"miniera":
			# sale grigio violaceo delle miniere, al buio
			mat.set_shader_parameter("col_chiaro", Color(0.62, 0.55, 0.66))
			mat.set_shader_parameter("col_medio", Color(0.46, 0.4, 0.52))
			mat.set_shader_parameter("col_scuro", Color(0.3, 0.26, 0.36))
			mat.set_shader_parameter("col_crepa", Color(0.14, 0.11, 0.18))
			mat.set_shader_parameter("cella", 0.65)
		"pietra":
			# conci della torre del faro, coi colori del parapetto della terrazza
			mat.set_shader_parameter("stile", 2)
			mat.set_shader_parameter("col_chiaro", Color(0.84, 0.73, 0.6))
			mat.set_shader_parameter("col_medio", Color(0.64, 0.55, 0.46))
			mat.set_shader_parameter("col_scuro", Color(0.43, 0.36, 0.29))
			mat.set_shader_parameter("col_crepa", Color(0.25, 0.19, 0.17))
			mat.set_shader_parameter("cella", 0.5)
		_:
			# "sale" e "sabbia": rupi di arenaria a colonne, come nell'immagine di riferimento
			mat.set_shader_parameter("cella", 0.75)
	var nome: String = TAVOLE.get(tipo, "")
	if nome != "" and _tavole().has(nome):
		mat.set_shader_parameter("usa_tavole", true)
		mat.set_shader_parameter("tex_cima", load("res://assets/a_1_salina/terreno/%s_cima.png" % nome))
		var pieno := "fragile_sale" if tipo == "fragile_sale" else nome
		mat.set_shader_parameter("tex_pieno", load("res://assets/a_1_salina/terreno/%s_pieno.png" % pieno))
		mat.set_shader_parameter("cima_bordo", float(_tavole()[nome]["cima_bordo"]))
	_materiali[chiave] = mat
	return mat


## Piano inclinato la cui superficie va da `da` ad `a` (unità, Y in alto).
func _rampa(da: Vector2, a: Vector2, spessore := 12.0, tipo := "sabbia") -> void:
	var dir := a - da
	var ang := dir.angle()
	var normale := Vector2(-sin(ang), cos(ang))
	# la superficie scende di un pixel: così il bordo del terreno vicino non fa da gradino
	var centro := (da + a) * 0.5 - normale * (spessore * 0.5 + 0.03)
	# il blocco ruotato si vede intero: lo spigolo in cima fa da trampolino (vedi il livello 1, x 596-599)
	_blocco(centro, Vector2(dir.length() + 0.05, spessore), tipo, ang)
	# riempimento sotto la rampa, in verticale: il blocco ruotato lascia dei cunei vuoti
	# alle due estremità, dove la rampa incontra i blocchi piani
	var sotto := Polygon2D.new()
	var basso := minf(da.y, a.y) - spessore
	# un pixel in più per lato: sotto i blocchi piani accanto, così fra i due non resta una riga vuota
	var e := 0.05 * signf(a.x - da.x)
	sotto.polygon = PackedVector2Array([u(da.x - e, da.y - 0.3), u(a.x + e, a.y - 0.3), u(a.x + e, basso), u(da.x - e, basso)])
	var mat: ShaderMaterial = _materiale(tipo, 29.0, false).duplicate()
	mat.set_shader_parameter("riempimento", true)
	var p0 := u(da.x, da.y)
	var p1 := u(a.x, a.y)
	mat.set_shader_parameter("linea_cima", Vector4(p0.x, p0.y, p1.x, p1.y))
	sotto.material = mat
	sotto.z_index = -2
	add_child(sotto)


func _mostro(specie: String, pos: Vector2, opzioni := {}) -> Node2D:
	var m := Mostro.new()
	m.specie = specie
	m.ricompare = ricompaiono
	for k in opzioni:
		m.set(k, opzioni[k])
	m.position = u(pos.x, pos.y)
	add_child(m)
	return m


## Nemico comune del bioma B (montagna): "ariete", "riccio" o "gracchio" (vedi montagna/creatura_montagna.gd).
func _montanaro(specie: String, pos: Vector2, opzioni := {}) -> Node2D:
	var c: Node2D = load("res://scripts/montagna/creatura_montagna.gd").new()
	c.specie = specie
	for k in opzioni:
		c.set(k, opzioni[k])
	c.position = u(pos.x, pos.y)
	add_child(c)
	return c


## Nemico comune del bioma C (grotta): "nottola", "grillo" o "chiocciola" (vedi grotta/creatura_grotta.gd).
## Per la nottola la posizione è il punto della volta a cui è appesa.
func _cavernicolo(specie: String, pos: Vector2, opzioni := {}) -> Node2D:
	var c: Node2D = load("res://scripts/grotta/creatura_grotta.gd").new()
	c.specie = specie
	for k in opzioni:
		c.set(k, opzioni[k])
	c.position = u(pos.x, pos.y)
	add_child(c)
	return c


## Cassa di potenziamento: si apre sparandole e lascia un premio.
func _cassa(pos: Vector2, contenuto: String) -> Node2D:
	var c := Cassa.new()
	c.contenuto = contenuto
	c.position = u(pos.x, pos.y)
	add_child(c)
	return c


## Premio già libero (per esempio in un nascondiglio).
func _premio(pos: Vector2, tipo: String) -> Node2D:
	var p := Premio.new()
	p.tipo = tipo
	p.position = u(pos.x, pos.y)
	add_child(p)
	return p


## Segreto: scrigno nascosto (vedi segreto.gd). `premio` è ciò che dà quando non mancano pezzi d'arma.
func _segreto(pos: Vector2, id: String, premio := "rosa") -> Node2D:
	var s := Segreto.new()
	s.id = id
	s.premio = premio
	s.position = u(pos.x, pos.y)
	add_child(s)
	return s


## Segreto dell'Eco: tre piattaforme di cristallo a scala sopra un punto piano, e in cima una mensola col premio. Sono
## solide solo finché suonano, e qui non c'è un diapason: le fa suonare l'onda dell'Eco, dal livello II. La mensola sta
## più in alto di un doppio salto. Sempre facoltativo. `pos` è il punto a terra, al centro della scala; con `verso` -1 la
## mensola sta a sinistra.
func _scala_d_eco(pos: Vector2, id: String, tipo := "legno", premio := "eco", verso := 1.0) -> Node2D:
	for i in 3:
		var p: Node2D = load("res://scripts/c3_piattaforma.gd").new()
		p.misura = "piccola"
		p.muta = true
		p.position = u(pos.x + (1.3 if i % 2 == 0 else -1.3), pos.y + 2.3 * (i + 1))
		add_child(p)
	_piattaforma(pos.x + (-0.2 if verso > 0.0 else -3.0), pos.x + (3.0 if verso > 0.0 else 0.2), pos.y + 9.1, tipo)
	return _segreto(Vector2(pos.x + 2.0 * verso, pos.y + 9.1), id, premio)


# --- Segreti della ripartenza (docs/gameplay/ripartenza.md) ------------------------------------------
# Chi gioca la prima volta li vede ma non può aprirli: l'arma che serve si trova più avanti. Nel conto del livello entrano
# solo per chi ha ricominciato.

func _per_chi_riparte(segreto: Node2D) -> Node2D:
	segreto.add_to_group("solo_ripartenza")
	return segreto


## Meccanismo della Folgore (argano.gd). `pos` è il piede dell'argano, le altre posizioni sono in unità.
func _argano(forma: String, pos: Vector2, da: Vector2, a: Vector2, aggancio: Vector2, id: String, scrigno: Variant = null, rinvii := []) -> Node2D:
	var m := Argano.new()
	m.forma = forma
	m.position = u(pos.x, pos.y)
	m.da = u(da.x, da.y)
	m.a = u(a.x, a.y)
	m.aggancio = u(aggancio.x, aggancio.y)
	m.rinvii = rinvii.map(func(r): return u(r.x, r.y))
	m.segreto = _per_chi_riparte(_segreto(scrigno if scrigno != null else a, id, "folgore"))
	add_child(m)
	return m


## Palo con un braccio a cui appendere ciò che l'argano muove: da `x` a `fino`, alto `alto` unità sopra `y`. È solo disegno.
func _forca(x: float, fino: float, y: float, alto: float) -> void:
	var palo: Texture2D = load("res://assets/a_3_tempesta/oggetti/fusto.png")
	var r := PortoOggetti.tre_pezzi(self, palo, u(x, y + alto) - Vector2(10, 6), Vector2(21, alto * U + 8.0), 8, true)
	r.z_index = -2
	_trave_di_forca(x, fino, y + alto)


func _trave_di_forca(x: float, fino: float, y: float) -> void:
	var trave: Texture2D = load("res://assets/a_2_porto/scena/trave_bassa.png")
	var b := PortoOggetti.tre_pezzi(self, trave, u(minf(x, fino) - 0.5, y) - Vector2(0, 10), Vector2((absf(fino - x) + 1.0) * U, 20), 12)
	b.z_index = -2


## Vano chiuso da una grata, per la Calamita (grata.gd). `pos` è il centro in alto del vano: a filo del pavimento, o del soffitto
## del vano se questo si apre sul fianco sinistro di un gradino (`di_fianco`).
func _grata(pos: Vector2, id: String, tipo: String, misura := Vector2(2.4, 1.75), di_fianco := false) -> Node2D:
	var x0 := pos.x - misura.x * 0.5
	_scava(x0, pos.y - misura.y, x0 + misura.x, pos.y)
	_fondo(x0, pos.y - misura.y, x0 + misura.x, pos.y, tipo, 0.35)
	_per_chi_riparte(_segreto(Vector2(pos.x, pos.y - misura.y), id, "calamita"))
	var g := Grata.new()
	g.misura = misura * U
	g.di_fianco = di_fianco
	g.position = u(pos.x, pos.y)
	add_child(g)
	return g


## Toglie un rettangolo dal blocco dritto che lo contiene, rifacendolo a pezzi.
func _scava(x0: float, y0: float, x1: float, y1: float) -> void:
	# a pixel interi e pari, se no fra un pezzo e l'altro resta una fessura chiara
	x0 = snappedf(x0, 2.0 / U)
	x1 = snappedf(x1, 2.0 / U)
	y0 = snappedf(y0, 2.0 / U)
	y1 = snappedf(y1, 2.0 / U)
	for n in get_children():
		if not n is StaticBody2D or not n.has_meta("blocco") or n.rotation != 0.0:
			continue
		var m: Vector2 = n.get_child(0).shape.size * 0.5 / U
		var b := Rect2(Vector2(n.position.x / U - m.x, -n.position.y / U - m.y), m * 2.0)
		if not b.grow(0.01).encloses(Rect2(x0, y0, x1 - x0, y1 - y0)):
			continue
		var tipo: String = n.get_meta("tipo")
		_dimentica_blocco(n)
		n.free()
		for r in [[b.position.x, b.position.y, x0, b.end.y], [x1, b.position.y, b.end.x, b.end.y], [x0, b.position.y, x1, y0], [x0, y1, x1, b.end.y]]:
			if r[2] - r[0] > 0.02 and r[3] - r[1] > 0.02:
				var pezzo := _rett(r[0], r[1], r[2], r[3], tipo)
				if is_equal_approx(r[3], y0) and not "_blocchi" in self:  # il fondo del vano è roccia viva, senza la crosta di sale del terreno
					var poli: Polygon2D = pezzo.get_meta("blocco")
					var mat: ShaderMaterial = _materiale(tipo, (r[3] - r[1]) * 0.5 * U, false).duplicate()
					for k in ["mezza", "seme"]:
						mat.set_shader_parameter(k, poli.material.get_shader_parameter(k))
					poli.material = mat
		return
	push_warning("Niente da scavare in %s, %s" % [x0, y0])


## I livelli che tengono un loro elenco dei blocchi tolgono da lì quello scavato.
func _dimentica_blocco(corpo: Node) -> void:
	var elenco = get("_blocchi")
	if elenco is Array:
		for i in range(elenco.size() - 1, -1, -1):
			if elenco[i][0] == corpo:
				elenco.remove_at(i)


## Lanterna segreta: la accendono la Torcia e, da vicino, l'Eco (vedi lanterna_segreta.gd). `pos` è il centro del vetro.
## Conta fra i segreti del livello e segue la loro regola: pezzo d'arma mancante, altrimenti `premio`.
## `appesa`: "boa" (sospesa in aria), "catena" (al soffitto, lunga `catena` unità) o "terra" (centro a 0,5
## unità dal suolo). Deve stare a meno di 10 unità (la Torcia al livello I) da un punto da cui Nives può mirarla.
func _lanterna(pos: Vector2, id: String, premio := "rosa", appesa := "boa", catena := 1.0) -> Node2D:
	var l := Lanterna.new()
	l.id = id
	l.premio = premio
	l.appesa = appesa
	l.catena = catena
	l.position = u(pos.x, pos.y)
	add_child(l)
	return l


## Lanterna segreta murata in un blocco incrinato di `lato` unità: prima lo si rompe (colpi, mina o
## colpo a terra), poi la si accende. `tipo` è il materiale fragile del livello.
func _lanterna_nel_blocco(pos: Vector2, id: String, premio := "rosa", tipo := "fragile_sale", lato := 1.5, appesa := "boa") -> Node2D:
	var b := _blocco(pos, Vector2(lato, lato), tipo)
	b.add_to_group("fragile")
	b.set_script(BloccoLanterna)
	var l := Lanterna.new()
	l.id = id
	l.premio = premio
	l.appesa = appesa
	l.blocco = b
	l.position = u(pos.x, pos.y)
	add_child(l)
	return l


## Lanterna che sveglia dei mostri. `mostri` è una lista di [costruttore, specie, posizione, opzioni], per
## esempio [[_mostro, "falena", Vector2(10, 4), {}]]. Battuti tutti, arriva `premio`. Non conta fra i segreti.
func _lanterna_mostri(pos: Vector2, mostri: Array, premio := "energia", appesa := "boa", catena := 1.0) -> Node2D:
	var l := Lanterna.new()
	l.mostri = mostri
	l.premio = premio
	l.appesa = appesa
	l.catena = catena
	l.position = u(pos.x, pos.y)
	add_child(l)
	return l


## Segreto chiuso in un oggetto che rompe una sola arma: il vaso della Valanga, il cristallo muto dell'Eco (vedi vaso.gd).
func _vaso(pos: Vector2, id: String, premio := "energia", arma := "valanga") -> Node2D:
	var v := Vaso.new()
	v.arma = arma
	v.id = id
	v.premio = premio
	v.position = u(pos.x, pos.y)
	add_child(v)
	return v


## Passaggio obbligato verso il boss di fine bioma, sotto un arco di roccia alto fino a `cima` e troppo alto per scavalcarlo. Chi
## arriva senza l'arma rifà il livello al contrario, a piedi: la strada del ritorno deve restare percorribile (tests/prova_vasi.gd).
func _passaggio_d_arma(arma: String, pos: Vector2, tipo: String, cima := 31.0, largo := 2.6) -> Node2D:
	arma_obbligatoria = arma
	var si_rompe := Vaso.FORME.has(arma)
	_rett(pos.x - largo * 0.5, pos.y + (4.9 if si_rompe else PassaggioArma.ALTO - 0.05), pos.x + largo * 0.5, pos.y + cima, tipo)
	if si_rompe:
		return _vaso(pos, "", "", arma)
	var p := PassaggioArma.new()
	p.arma = arma
	p.position = u(pos.x, pos.y)
	add_child(p)
	return p


## L'ombra guida che mostra un'arma nuova: compare solo quando Nives l'ha con sé, e sparisce a cosa fatta.
func _lezione_arma(arma: String, pos: Vector2, imparata: Callable) -> void:
	var o: Node2D = load("res://scripts/ombra_guida.gd").new()
	o.mossa = arma
	o.quando = func() -> bool: return Partita.porta(arma) and Partita.ripartenza == 0  # chi ricomincia la conosce già
	o.imparata = imparata
	o.soglia = SogliaArma.new()
	o.soglia.arma = arma
	o.position = u(pos.x, pos.y)
	add_child(o)


## Velo d'ombra sulla soglia dell'arena: lo scioglie solo la Torcia (vedi velo.gd). `x0` è l'inizio dell'arena: il velo
## sta dove poi si chiude il cancello. `y` è il pavimento da cui si tira,
## `scende` quanto più in basso arriva quello dell'arena.
func _velo(x0: float, y: float, scende := 0.0) -> Node2D:
	var v := Velo.new()
	v.scende = scende
	v.position = u(x0 - 0.5, y)
	add_child(v)
	return v


## Officina nascosta: un banco dove ricomporre l'arsenale (vedi officina.gd). Mai nel primo livello di un bioma.
## `in_vista`: quella all'inizio dei livelli dei primi due biomi, spenta finché non serve.
func _officina(pos: Vector2, in_vista := false) -> Node2D:
	var o: Node2D = load("res://scripts/officina.gd").new()
	o.in_vista = in_vista
	o.position = u(pos.x, pos.y)
	add_child(o)
	return o


func _salvataggio(pos: Vector2) -> Node2D:
	var s := Salvataggio.new()
	s.position = u(pos.x, pos.y)
	add_child(s)
	return s


## Le indicazioni compaiono in alto quando Nives arriva in x (unità) e restano
## per `tratto` unità (0 = finché non arriva l'indicazione successiva).
var tratto_cartelli := 0.0

func _cartello(x: float, testo: String) -> void:
	var fine := INF if tratto_cartelli <= 0.0 else (x + tratto_cartelli) * U
	cartelli.append([x * U - 4.0 * U, testo, fine])


## Parete di fondo (senza collisioni) per l'interno di miniere e scafi: stesso materiale, più scuro.
func _fondo(x0: float, y0: float, x1: float, y1: float, tipo := "miniera", scuro := 0.42) -> Polygon2D:
	var poli := Polygon2D.new()
	var m := Vector2(absf(x1 - x0), absf(y1 - y0)) * U * 0.5
	poli.polygon = PackedVector2Array([Vector2(-m.x, -m.y), Vector2(m.x, -m.y), Vector2(m.x, m.y), Vector2(-m.x, m.y)])
	poli.position = u((x0 + x1) * 0.5, (y0 + y1) * 0.5)
	var mat: ShaderMaterial = _materiale(tipo, m.y, false).duplicate()
	mat.set_shader_parameter("tinta", Color(scuro, scuro * 0.92, scuro * 1.08))
	poli.material = mat
	poli.z_index = -4
	add_child(poli)
	return poli


## Rompe il bordo di una parete di fondo sui lati che danno sul cielo: profilo irregolare e contorno scuro, come i
## fianchi dei blocchi. Senza, la parete finisce con un taglio dritto che sembra un errore di grafica.
func _sbreccia(poli: Polygon2D, sinistra: bool, destra: bool, quanto := 16.0) -> void:
	var m := poli.polygon[2]
	var sx := quanto if sinistra else 0.0
	var dx := quanto if destra else 0.0
	poli.polygon = PackedVector2Array([Vector2(-m.x - sx, -m.y), Vector2(m.x + dx, -m.y), Vector2(m.x + dx, m.y), Vector2(-m.x - sx, m.y)])
	var mat := poli.material as ShaderMaterial
	mat.set_shader_parameter("mezza", m)
	mat.set_shader_parameter("margine", Vector3(sx, dx, 0.0))


## Parete falsa: si rivela con la Torcia dal livello II, o cede ai colpi.
func _falsa(x0: float, y0: float, x1: float, y1: float, tipo := "sale") -> StaticBody2D:
	var b := _rett(x0, y0, x1, y1, tipo)
	b.set_script(Falsa)
	b._ready()
	return b


## Galleria verso un altro punto (si entra rotolando).
func _passaggio(da: Vector2, a: Vector2) -> Node2D:
	var p := Passaggio.new()
	p.position = u(da.x, da.y)
	p.destinazione = u(a.x, a.y)
	add_child(p)
	return p


## Baratro: chi ci cade perde una vita e torna all'ultima lanterna.
## Il fondo si perde nel buio, così si capisce che è un vuoto e non una buca con un pavimento.
func _baratro(x0: float, x1: float, y: float) -> void:
	# su un suo strato, davanti alle rocce in primo piano in fondo allo schermo (che sembrerebbero un pavimento)
	var strato := CanvasLayer.new()
	strato.layer = 3
	strato.follow_viewport_enabled = true
	add_child(strato)
	var buio := Abisso.new()
	buio.rett = Rect2(u(x0, y + 11.0), Vector2((x1 - x0) * U, 40.0 * U))
	strato.add_child(buio)
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = 2
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2((x1 - x0) * U, 2.0 * U)
	f.shape = r
	a.add_child(f)
	a.position = u((x0 + x1) * 0.5, y)
	a.add_to_group("baratro")
	var bocca := Rect2(u(x0 - 1.0, y + 1.5), Vector2((x1 - x0 + 2.0) * U, 6.0 * U))
	a.body_entered.connect(func(b):
		# il segnale può arrivare in ritardo, a pausa finita, quando Nives è già tornata alla lanterna
		if b.is_in_group("giocatrice") and bocca.has_point(b.position):
			Suoni.suona("caduta")
			Partita.precipita())
	add_child(a)


func _stormo(x: float, y: float, quante := 10, da_destra := true) -> void:
	var s := Stormo.new()
	s.quante = quante
	s.da_destra = da_destra
	s.position = u(x, y)
	add_child(s)


## Cristalli viola che brillano al buio (sono anche luci per le miniere).
func _cristalli_luce(pos: Vector2, scala := 1.0) -> void:
	var c := Cristalli.new()
	c.scala = scala
	c.position = u(pos.x, pos.y)
	c.add_to_group("luce")
	c.set_meta("raggio", 46.0 * scala)
	c.set_meta("intensita", 0.75)
	add_child(c)


class Cristalli extends Node2D:
	var scala := 1.0
	var _t := randf() * 5.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_t += delta
		modulate = Color(1, 1, 1).lerp(Color(1.3, 1.2, 1.5), 0.5 + 0.5 * sin(_t * 2.0))

	func _draw() -> void:
		draw_circle(Vector2(0, -10 * scala), 16 * scala, Color(0.7, 0.5, 1.0, 0.12))
		# i cristalli disegnati da Francesco: il gruppo grande o quello piccolo secondo la scala
		if scala >= 0.8:
			Scenario.disegna(self, "cristalli_grandi", 0, Vector2(0, 2), Color.WHITE, scala)
		else:
			Scenario.disegna(self, "cristalli_piccoli", 0, Vector2(0, 2), Color.WHITE, scala * 1.3)


## Oggetto di scena dalla tavola dei decori di Francesco (assets/a_1_salina/decori), appoggiato
## sul terreno in x (unità) a quota y. Davanti=true lo mette davanti al percorso (primo piano).
func _decoro(nome: String, x: float, y: float, scala := 0.8, specchia := false, davanti := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/a_1_salina/decori/%s.png" % nome)
	s.offset = Vector2(0, -s.texture.get_height() * 0.5 + 3)
	s.position = u(x, y)
	s.scale = Vector2(scala, scala)
	s.flip_h = specchia
	s.z_index = 2 if davanti else -3  # dietro al terreno e ai riempimenti delle rampe
	# dietro al percorso: un po' smorzato e più freddo, perché si stacchi dal terreno su cui si cammina
	s.modulate = Color(0.55, 0.45, 0.5) if davanti else Color(0.86, 0.8, 0.84)
	add_child(s)
	return s


## Masso di sale sul bordo del terreno (solo decoro, senza collisioni).
class Masso extends Node2D:
	var rng_seme := 0
	var larghezza := 16.0
	var viola := false

	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = rng_seme
		var n := 9
		var pts := PackedVector2Array()
		var h := larghezza * rng.randf_range(0.45, 0.7)
		for i in n + 1:
			var t := float(i) / n
			var ang := PI + t * PI
			var r := rng.randf_range(0.8, 1.1)
			pts.append(Vector2(cos(ang) * larghezza * 0.5 * r, sin(ang) * h * r).round())
		var bordo := Color(0.24, 0.15, 0.12) if not viola else Color(0.14, 0.11, 0.18)
		var corpo := Color(0.68, 0.5, 0.36) if not viola else Color(0.46, 0.4, 0.52)
		var luce := Color(0.85, 0.68, 0.5) if not viola else Color(0.62, 0.55, 0.66)
		draw_colored_polygon(pts, bordo)
		var dentro := PackedVector2Array()
		for q in pts:
			dentro.append((q * 0.86).round() + Vector2(0, 1))
		draw_colored_polygon(dentro, corpo)
		var faccia := PackedVector2Array()
		for i in range(0, n / 2 + 1):
			faccia.append((dentro[i] * 0.9).round() + Vector2(-1, 0))
		faccia.append(Vector2(0, 0))
		draw_colored_polygon(faccia, luce)
		# cappello di sale
		var sale := PackedVector2Array()
		for i in range(2, n - 1):
			sale.append(pts[i] + Vector2(0, -1))
		for i in range(n - 2, 1, -1):
			sale.append((pts[i] * 0.7).round())
		draw_colored_polygon(sale, Color(0.93, 0.92, 0.88))
		if viola and rng.randf() < 0.6:
			Sfondo.cristalli(self, Vector2(rng.randf_range(-4, 4), -h * 0.5), 0.45, rng)


## Sabbia trasportata dal vento, davanti a tutto.
func _vento() -> void:
	var strato := CanvasLayer.new()
	strato.layer = 3
	add_child(strato)
	var v := CPUParticles2D.new()
	v.position = Vector2(700, 180)
	v.amount = 70
	v.lifetime = 1.4
	v.preprocess = 1.4
	v.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	v.emission_rect_extents = Vector2(40, 190)
	v.direction = Vector2(-1, 0.06)
	v.spread = 4.0
	v.gravity = Vector2.ZERO
	v.initial_velocity_min = 420.0
	v.initial_velocity_max = 620.0
	v.scale_amount_min = 1.0
	v.scale_amount_max = 2.0
	v.color = Color(1.0, 0.88, 0.66, 0.55)
	v.color_ramp = Cicli.dissolvenza()
	strato.add_child(v)


## Il buio in fondo a un baratro: sfuma dal fondale al nero in sei unità, poi resta nero.
class Abisso extends Node2D:
	var rett: Rect2

	func _draw() -> void:
		var c := Color(0.05, 0.015, 0.04)
		var sfuma := 6.0 * 29.0
		var a := rett.position
		var w := rett.size.x
		draw_polygon(PackedVector2Array([a, a + Vector2(w, 0), a + Vector2(w, sfuma), a + Vector2(0, sfuma)]),
			PackedColorArray([Color(c, 0.0), Color(c, 0.0), Color(c, 1.0), Color(c, 1.0)]))
		draw_rect(Rect2(a + Vector2(0, sfuma), Vector2(w, rett.size.y - sfuma)), c)
