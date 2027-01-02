extends Node2D
## Torcia: raggio continuo che si orienta a 360 gradi. Ha un tasto suo e si usa insieme all'arma in mano.
## Consuma la carica della lanterna, che si ricarica da sola. A ogni livello arriva più lontano. Dal livello II rivela le pareti
## false; al livello III la carica dura il 25% in più e si ricarica più in fretta.

const U := 29.0
const CONSUMO := [22.0, 22.0, 17.6]  # carica al secondo, per livello: 17,6 = 25% di durata in più
const RICARICA := [18.0, 18.0, 27.0]
const GITTATA := [10.0, 15.0, 18.0]  # unità, per livello (valori di Francesco)
const LIVELLO_RIVELA := 2  # da qui in poi mostra le pareti false
var nives: Node2D
var attivo := false
var angolo := 0.0  # in radianti, sullo schermo
var lunghezza := 0.0
var _danni := {}  # danno accumulato per nemico (il fascio fa danno continuo)
var _t := 0.0


func _ready() -> void:
	z_index = 2
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m


## Metà di com'era fino alla 0.8 (Francesco, 2026-12-24): la Torcia serve soprattutto a scoprire i segreti.
static func danno_al_secondo(livello: int) -> float:
	return 2.5 + 1.5 * livello


func _physics_process(delta: float) -> void:
	_t += delta
	var livello: int = Partita.livelli_armi["fascio"]
	var era_attivo := visible
	if not attivo:
		visible = false
		Partita.lanterna = minf(Partita.lanterna + RICARICA[livello - 1] * delta, Partita.lanterna_max)
		var m: Vector2 = nives.mira
		angolo = Vector2(m.x, -m.y).angle()
		return
	visible = true
	Partita.lanterna = maxf(Partita.lanterna - CONSUMO[livello - 1] * delta, 0.0)
	# il raggio ruota verso la direzione premuta, senza scatti: si può girare a 360 gradi
	var m: Vector2 = nives.mira
	var meta := Vector2(m.x, -m.y).angle()
	if not era_attivo:
		angolo = meta
	angolo = rotate_toward(angolo, meta, deg_to_rad(260.0) * delta)
	var origine: Vector2 = nives.origine_colpo()  # la bocca del fucile
	var dir := Vector2.RIGHT.rotated(angolo)
	var portata: float = GITTATA[livello - 1] * U
	var q := PhysicsRayQueryParameters2D.create(origine, origine + dir * portata, 1 | 4)
	q.collide_with_areas = true
	q.exclude = [nives.get_rid()]
	var colpo := get_world_2d().direct_space_state.intersect_ray(q)
	# le falene del Paguro seguono la luce senza fermarla: il fascio le attraversa
	var giri := 0
	while colpo and colpo["collider"].is_in_group("creatura") and colpo["collider"].get("boss") != null and giri < 8:
		q.exclude = q.exclude + [colpo["rid"]]
		colpo = get_world_2d().direct_space_state.intersect_ray(q)
		giri += 1
	var fine := origine + dir * portata
	if colpo:
		fine = colpo["position"]
		var c: Object = colpo["collider"]
		if c.has_method("colpisci"):
			var acc: float = _danni.get(c.get_instance_id(), 0.0) + danno_al_secondo(livello) * delta
			if acc >= 1.0:
				DatiArmi.colpisci(c, int(acc), "fascio")
				acc -= int(acc)
			_danni[c.get_instance_id()] = acc
		elif livello >= LIVELLO_RIVELA and c.is_in_group("falsa"):
			c.rivela()
	global_position = origine
	lunghezza = origine.distance_to(fine)
	rotation = angolo
	queue_redraw()


func _draw() -> void:
	var livello: int = Partita.livelli_armi["fascio"]
	var largo := 3.0 + livello * 2.0
	var tremo := 1.0 + 0.15 * sin(_t * 40.0)
	draw_line(Vector2.ZERO, Vector2(lunghezza, 0), Color(1.0, 0.55, 0.15, 0.45), largo * 2.2 * tremo)
	draw_line(Vector2.ZERO, Vector2(lunghezza, 0), Color(1.0, 0.8, 0.4, 0.8), largo * tremo)
	draw_line(Vector2.ZERO, Vector2(lunghezza, 0), Color(1.0, 1.0, 0.85), maxf(1.0, largo * 0.35))
	draw_circle(Vector2(lunghezza, 0), largo * 1.4 * tremo, Color(1.0, 0.75, 0.35, 0.6))
