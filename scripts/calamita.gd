extends Node2D
## Calamita (arma del bioma E): una palla di ferro lanciata piano. Dopo un breve volo, o appena tocca un muro o
## un nemico, si ferma e per un istante attira a sé i colpi nemici (gruppo "proiettile_nemico"), che si
## spengono sulla palla, e i nemici leggeri (bersagli con `leggero` = true); poi scoppia in schegge.
## Piega le saracinesche di metallo (gruppo "metallo", metodo piega()).

const U := 29.0
const Proiettile := preload("res://scripts/proiettile.gd")
const VELOCITA := 13.0 * U
## Per livello, in unità: quanto vola, da quanto lontano attira, fin dove arrivano le schegge dello scoppio.
const GITTATA := [3.0, 3.8, 4.9]
const ATTRAZIONE := [3.0, 4.0, 5.1]
const SCOPPIO := [3.0, 3.6, 4.2]
const TIRA := 0.75  # secondi di attrazione
const FORZA := 11.0 * U  # velocità con cui i colpi vengono attirati

var direzione := Vector2.RIGHT
var livello := 1
var presi := 0  # colpi nemici spenti, per le prove
var _t := 0.0
var _ferma := false
var _scoppio := -1.0
var _tex: Texture2D


func _ready() -> void:
	add_to_group("colpo_calamita")
	z_index = 2
	_tex = load("res://assets/e_1_citta/oggetti/calamita.png")


func raggio() -> float:
	return ATTRAZIONE[livello - 1] * U


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _scoppio >= 0.0:
		_scoppio += delta
		if _scoppio > 0.26:
			queue_free()
		return
	if not _ferma:
		var passo := direzione * VELOCITA * delta
		var q := PhysicsRayQueryParameters2D.create(global_position, global_position + passo + direzione * 9.0, 1 | 4)
		q.collide_with_areas = true
		q.hit_from_inside = true
		var urto := get_world_2d().direct_space_state.intersect_ray(q)
		if urto.is_empty():
			global_position += passo
		elif urto["collider"].has_method("incrina"):
			urto["collider"].incrina(2 + livello)
		if not urto.is_empty() or _t >= GITTATA[livello - 1] * U / VELOCITA:
			_ferma = true
			_t = 0.0
			Suoni.suona("calamita_tira", -8.0)
		return
	_attira(delta)
	if _t >= TIRA:
		_scoppia()


func _attira(delta: float) -> void:
	for p: Node2D in get_tree().get_nodes_in_group("proiettile_nemico"):
		var d := global_position - p.global_position
		if d.length() > raggio():
			continue
		if d.length() < 16.0:
			presi += 1
			Effetti.scintille(get_parent(), p.global_position, Color(1.0, 0.8, 0.4))
			p.queue_free()
			continue
		p.global_position += d.normalized() * FORZA * delta
		if p.get("velocita") is Vector2:
			p.velocita = p.velocita.lerp(d.normalized() * FORZA * 0.5, minf(1.0, delta * 9.0))
	for b: Node2D in get_tree().get_nodes_in_group("bersaglio"):
		if b.get("leggero") != true or b.get("attivo") == false:
			continue
		var d := global_position - b.global_position
		if d.length() > raggio() or d.length() < 14.0:
			continue
		var passo := d.normalized() * 6.0 * U * delta
		var q := PhysicsRayQueryParameters2D.create(b.global_position + Vector2(0, -12), b.global_position + Vector2(0, -12) + passo * 4.0, 1)
		if get_world_2d().direct_space_state.intersect_ray(q).is_empty():
			b.global_position += passo
	for m: Node2D in get_tree().get_nodes_in_group("metallo"):
		if m.global_position.distance_to(global_position) < raggio():
			m.piega()


func _scoppia() -> void:
	_scoppio = 0.0
	Suoni.suona("calamita_scoppio", -5.0)
	Effetti.scuoti(0.2)
	for b in get_tree().get_nodes_in_group("bersaglio"):
		if b.has_method("colpisci") and b.global_position.distance_to(global_position) < 1.9 * U:
			DatiArmi.colpisci(b, 2 + livello, "calamita")
	var n := 8 + 2 * livello
	for i in n:
		var p := Proiettile.new()
		p.arma = "calamita"
		p.direzione = Vector2.RIGHT.rotated(TAU * i / n)
		p.durata = SCOPPIO[livello - 1] * U / p.velocita
		get_parent().add_child(p)
		p.global_position = global_position


func _draw() -> void:
	var w := _tex.get_width() / 6.0
	var h := float(_tex.get_height())
	var posa := 0
	if _scoppio >= 0.0:
		posa = 3 + mini(int(_scoppio * 12.0), 2)
	elif _ferma:
		posa = 1 if _t < TIRA - 0.15 else 2
		# linee di forza che si stringono verso la palla
		for i in 3:
			var k := 1.0 - fmod(_t * 2.2 + i / 3.0, 1.0)
			draw_arc(Vector2.ZERO, 10.0 + (raggio() - 10.0) * k, 0, TAU, 40, Color(1.0, 0.75, 0.35, 0.4 * (1.0 - k)), 1.5)
	draw_set_transform(Vector2.ZERO, _t * 9.0 if _ferma and _scoppio < 0.0 else 0.0)
	draw_texture_rect_region(_tex, Rect2(-w * 0.5, -h * 0.5, w, h), Rect2(posa * w, 0, w, h))
	draw_set_transform(Vector2.ZERO)
