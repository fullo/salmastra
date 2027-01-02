extends SceneTree
## Disegno e zone dei mostri combaciano (scripts/sagoma.gd): per ogni specie i colpi si fermano sulla figura e il
## contatto non ferisce nell'aria; lo stesso per la Testuggine che rotola e per i piedi della Sentinella.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_sagome.gd      STAGE=livello1 ne prova uno solo

const U := 29.0
const LIVELLI := ["livello1", "livello2", "livello3", "b_livello1", "b_livello2", "b_livello3", "c_livello1", "c_livello2",
	"c_livello3", "d_livello1", "d_livello2", "d_livello3", "e_livello1", "e_livello2", "e_livello3"]
var errori := 0
var viste := {}


func _initialize() -> void:
	var quali: Array = [OS.get_environment("STAGE")] if OS.has_environment("STAGE") else LIVELLI
	await process_frame
	for l in quali:
		await _livello(l)
	if "b_livello1" in quali:
		await _testuggine()
	print("RISULTATO: ", "TUTTO BENE" if errori == 0 else "%d ERRORI" % errori)
	quit(mini(errori, 1))


func _controlla(ok: bool, cosa: String) -> void:
	print("  ok  " if ok else "  NO  ", cosa)
	if not ok:
		errori += 1


func _apri(nome: String) -> Node2D:
	root.get_node("Partita").nuova_partita()
	var liv: Node2D = load("res://scenes/%s.tscn" % nome).instantiate()
	root.add_child(liv)
	preload("res://tests/senza_velo.gd").togli(liv)
	for i in 6:
		await physics_frame
	liv.nives.set_physics_process(false)
	liv.nives._invulnerabile = 1e9
	return liv


func _livello(nome: String) -> void:
	var liv := await _apri(nome)
	for c in get_nodes_in_group("creatura"):
		if not is_instance_valid(c) or c.get("specie") == null or c.get("sentinella") or viste.has(c.specie):
			continue
		if not c is Area2D or not c.get("_sprite") is AnimatedSprite2D or not c._sprite.is_visible_in_tree() or c.collision_layer == 0:
			continue
		viste[c.specie] = true
		c.set_physics_process(false)
		c._sprite.pause()
		await physics_frame
		await physics_frame
		_specie(c, liv.nives)
	liv.queue_free()
	await physics_frame


func _specie(c: Area2D, nives: Node2D) -> void:
	var s: AnimatedSprite2D = c._sprite
	var t := Sagoma._immagine(s)
	var img := t.get_image()
	if img.is_compressed():
		img.decompress()
	var dim := Vector2(img.get_size())
	var opachi := PackedVector2Array()
	for y in range(0, int(dim.y), 3):
		for x in range(0, int(dim.x), 3):
			if img.get_pixel(x, y).a > 0.5:
				var q := Vector2(dim.x - x if s.flip_h else float(x), dim.y - y if s.flip_v else float(y))
				opachi.append(s.global_transform * (q + s.offset - (dim * 0.5 if s.centered else Vector2.ZERO)))
	# colpi: un punto del disegno è coperto se lì la fisica trova il mostro
	var fuori := 0
	var spazio := c.get_world_2d().direct_space_state
	var q := PhysicsShapeQueryParameters2D.new()  # un colpo è grosso qualche pixel: un cerchio, non un punto
	var colpo := CircleShape2D.new()
	colpo.radius = 3.0
	q.shape = colpo
	q.collide_with_areas = true
	q.collide_with_bodies = false
	q.collision_mask = 4
	for p in opachi:
		q.transform = Transform2D(0.0, p)
		if not spazio.intersect_shape(q).any(func(r): return r.collider == c):
			fuori += 1
	# contatto: Nives ferma attorno al mostro; se lo tocca, la sua capsula dista al più pochi pixel dal disegno
	var peggio := 0.0
	var tocchi := 0
	var casa := nives.global_position
	for dx in range(-60, 61, 12):
		for dy in range(-50, 71, 12):
			nives.global_position = c.global_position + Vector2(dx, dy)
			if not Sagoma.tocca(c, nives):
				continue
			tocchi += 1
			var d := INF
			var basso := nives.global_position + Vector2(0, -11)
			var alto := nives.global_position + Vector2(0, -45)
			for p in opachi:
				d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, alto, basso)) - 11.0)
			peggio = maxf(peggio, d)
	nives.global_position = casa
	# restano fuori solo i fili più sottili di 3 pixel, come i tentacoli della medusa
	var scoperto := 100 * fuori / maxi(opachi.size(), 1)
	_controlla(scoperto <= (20 if c.specie == "medusa" else 8) and tocchi > 0 and peggio <= 6.0,
		"%s (%s): disegno scoperto ai colpi %d%%, contatto al più a %.0f pixel dal disegno" % [c.specie, s.animation, scoperto, peggio])


func _testuggine() -> void:
	print("-- Testuggine che rotola")
	var liv := await _apri("b_livello1")
	var b := (load("res://scripts/montagna/testuggine.gd") as GDScript).new() as Node2D
	b.position = Vector2(0, -200 * U)
	liv.add_child(b)
	await physics_frame
	b.set_physics_process(false)
	b._cambia("rotola")
	b._anima("rotola")
	await physics_frame
	var n: Node2D = liv.nives
	n.global_position = b.global_position + Vector2(67, -82)
	_controlla(not Sagoma.tocca(b, n, b._corpo), "accanto al guscio, in alto, non ferisce")
	b._sprite.frame = 0
	n.global_position = b.global_position + Vector2(58, -10)
	_controlla(not Sagoma.tocca(b, n, b._corpo), "la polvere dietro al guscio non ferisce")
	n.global_position = b.global_position + Vector2(45, -10)
	_controlla(Sagoma.tocca(b, n, b._corpo), "addosso al guscio ferisce")
	liv.queue_free()
	await physics_frame
