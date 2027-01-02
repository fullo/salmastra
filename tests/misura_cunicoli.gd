extends SceneTree
## Tutti i passaggi in cui si sta solo in forma raccolta, tappa per tappa, con quanto ci vuole ad attraversarli:
## devono restare ben sotto i 15 secondi della corazza (docs/gameplay/forma-raccolta.md).
##   STAGE=c_livello1 godot --headless --path . --fixed-fps 60 -s tests/misura_cunicoli.gd
## La velocità di confronto è 6 unità al secondo: un terzo della massima, sotto quella della corsa.

const U := 29.0
const PASSO := 0.25
const LENTA := 6.0
const LIMITE := 7.5  # secondi: metà del tempo a disposizione


func _initialize() -> void:
	var stage := OS.get_environment("STAGE")
	var liv: Node = load("res://scenes/%s.tscn" % stage).instantiate()
	root.add_child(liv)
	for i in 20:
		await physics_frame
	var nives: CharacterBody2D = liv.nives
	var spazio := nives.get_world_2d().direct_space_state
	var x0 := INF
	var x1 := -INF
	for f in liv.find_children("*", "CollisionShape2D", true, false):
		var c: Node = f.get_parent()
		if c is PhysicsBody2D and c.collision_layer & 1 and f.shape != null and not f.disabled:
			var r: Rect2 = f.global_transform * f.shape.get_rect()
			x0 = minf(x0, r.position.x)
			x1 = maxf(x1, r.end.x)
	var sfera := CircleShape2D.new()
	sfera.radius = 14.0
	var corpo := CapsuleShape2D.new()
	corpo.radius = 10.0
	corpo.height = nives.ALTEZZA - 3.0
	var aperti := []  # [x iniziale, x finale, y finale]
	var chiusi := []
	var x := x0
	while x <= x1:
		var bassi := []
		var y := -120.0 * U
		for giro in 40:
			var q := PhysicsRayQueryParameters2D.create(Vector2(x, y), Vector2(x, 80.0 * U), 1, [nives.get_rid()])
			var urto := spazio.intersect_ray(q)
			if urto.is_empty():
				break
			var s: float = urto["position"].y
			if urto["normal"].y < -0.5 and _libero(spazio, nives, sfera, Vector2(x, s - 17.0)) and not _libero(spazio, nives, corpo, Vector2(x, s - nives.ALTEZZA * 0.5 - 2.5)):
				bassi.append(s)
			# si scende fino a uscire dal blocco
			y = s + 4.0
			while y < 80.0 * U and _pieno(spazio, nives, Vector2(x, y)):
				y += 6.0
		for a in aperti.duplicate():
			var trovato := false
			for s in bassi:
				if absf(s - a[2]) < 0.6 * U:
					a[1] = x
					a[2] = s
					bassi.erase(s)
					trovato = true
					break
			if not trovato and x - a[1] > 3.0 * PASSO * U:
				aperti.erase(a)
				chiusi.append(a)
		for s in bassi:
			aperti.append([x, x, s])
		x += PASSO * U
	chiusi.append_array(aperti)
	var peggio := 0.0
	for a in chiusi:
		var lungo: float = (a[1] - a[0]) / U
		if lungo < 1.5:
			continue  # l'angolo di una roccia, non un passaggio
		peggio = maxf(peggio, lungo / LENTA)
		print("  %s  x %.0f..%.0f  quota %.1f  lungo %.1f  %.1f s" % [stage, a[0] / U, a[1] / U, -a[2] / U, lungo, lungo / LENTA])
	print("%s: il più lungo si fa in %.1f s  %s" % [stage, peggio, "OK" if peggio < LIMITE else "TROPPO LUNGO"])
	quit(0 if peggio < LIMITE else 1)


func _libero(spazio: PhysicsDirectSpaceState2D, nives: CharacterBody2D, forma: Shape2D, p: Vector2) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = forma
	q.transform = Transform2D(0.0, p)
	q.collision_mask = 1
	q.exclude = [nives.get_rid()]
	return spazio.intersect_shape(q, 1).is_empty()


func _pieno(spazio: PhysicsDirectSpaceState2D, nives: CharacterBody2D, p: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = p
	q.collision_mask = 1
	q.exclude = [nives.get_rid()]
	return not spazio.intersect_point(q, 1).is_empty()
