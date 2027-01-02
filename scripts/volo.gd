class_name Volo
extends RefCounted
## Movimento dei mostri che volano: il terreno pieno li ferma, le piattaforme che si attraversano
## dal basso no. Chi vola si muove con passo(), così non finisce sotto il pavimento né nei muri.


## Quanto dello spostamento è libero, asse per asse: contro un ostacolo il mostro ci scivola lungo.
static func passo(mostro: Node2D, spostamento: Vector2, mezza: Vector2) -> Vector2:
	var libero := spostamento
	var da := mostro.global_position
	if libero.x != 0.0 and not suolo(mostro, da, da + Vector2(libero.x + signf(libero.x) * mezza.x, 0)).is_empty():
		libero.x = 0.0
	da.x += libero.x
	if libero.y != 0.0 and not suolo(mostro, da, da + Vector2(0, libero.y + signf(libero.y) * mezza.y)).is_empty():
		libero.y = 0.0
	return libero


## Primo terreno pieno fra due punti, saltando le piattaforme attraversabili; vuoto se non c'è.
static func suolo(mostro: Node2D, da: Vector2, a: Vector2) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(da, a, 1)
	var spazio := mostro.get_world_2d().direct_space_state
	for i in 4:
		var r := spazio.intersect_ray(q)
		if r.is_empty():
			return r
		var corpo := r["collider"] as CollisionObject2D
		if corpo == null or not corpo.is_shape_owner_one_way_collision_enabled(corpo.shape_find_owner(r["shape"])):
			return r
		q.exclude = q.exclude + [r["rid"]]
	return {}
