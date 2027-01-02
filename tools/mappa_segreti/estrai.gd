extends SceneTree
const U := 29.0
const K := 1.0 / 3.0
func tutti(n: Node, out: Array) -> void:
	for c in n.get_children():
		out.append(c)
		tutti(c, out)
func _initialize():
	var nome := OS.get_cmdline_user_args()[0]
	var liv = load("res://scenes/%s.tscn" % nome).instantiate()
	root.add_child(liv)
	for i in 6: await physics_frame
	paused = true
	var nodi := []
	tutti(liv, nodi)
	var d := {"id": nome, "nome": liv.nome_livello, "oggetti": []}
	var P = root.get_node("Partita")
	d["segreti"] = P.segreti_totali
	d["zone"] = liv.zone_nomi if "zone_nomi" in liv and not liv.zone_nomi.is_empty() else liv.ZONE
	d["partenza"] = [liv.partenza.x, liv.partenza.y]
	d["fine"] = {}
	for k in ["ARENA_X0", "ARENA_X1", "FINE_X"]:
		var costanti: Dictionary = liv.get_script().get_script_constant_map()
		if costanti.has(k): d["fine"][k] = costanti[k]
	for n in nodi:
		if not n is Node2D: continue
		var t := ""
		var e := {}
		if n.is_in_group("segreto"): t = "segreto"; e = {"id": n.id, "premio": n.premio}
		elif n.is_in_group("lanterna_segreta"):
			t = "lanterna" if n.mostri.is_empty() else "lanterna_mostri"
			e = {"id": n.id, "premio": n.premio, "murata": n.nascosta(), "appesa": n.appesa}
		elif n.is_in_group("velo"): t = "velo"
		elif n.is_in_group("officina"): t = "officina"
		elif n.is_in_group("cassa"): t = "cassa"; e = {"premio": n.contenuto}
		elif n.is_in_group("premio"): t = "premio"; e = {"premio": n.tipo}
		elif n.is_in_group("falsa"): t = "falsa"
		elif n.is_in_group("folgorite"): t = "folgorite"
		elif n.is_in_group("metallo") and n.has_method("piega"): t = "saracinesca"
		elif n.is_in_group("piattaforma_risonante"): t = "cristallo"
		elif n.get_script() and n.get_script().resource_path.ends_with("salvataggio.gd"): t = "salvataggio"
		elif n.get_script() and n.get_script().resource_path.ends_with("passaggio.gd"): t = "passaggio"; e = {"a": [snappedf(n.destinazione.x / U, 0.1), snappedf(-n.destinazione.y / U, 0.1)]}
		elif n.is_in_group("creatura"): t = "creatura"; e = {"specie": str(n.get("specie"))}
		if t != "":
			e["t"] = t
			e["x"] = snappedf(n.global_position.x / U, 0.1)
			e["y"] = snappedf(-n.global_position.y / U, 0.1)
			d["oggetti"].append(e)
	# ingombro del livello e pavimenti
	var x0 := -14.0
	var x1: float = d["fine"].get("FINE_X", d["fine"].get("ARENA_X1", 440.0)) + 6.0
	for o in d["oggetti"]: x1 = maxf(x1, o["x"] + 6.0)
	d["x0"] = x0; d["x1"] = x1
	var sp: PhysicsDirectSpaceState2D = liv.get_world_2d().direct_space_state
	var suoli := []
	var alto := -999.0
	var basso := 999.0
	var x := x0
	while x < x1:
		var y := 90.0
		var giri := 0
		while y > -90.0 and giri < 14:
			giri += 1
			var q := PhysicsRayQueryParameters2D.create(Vector2(x * U, -y * U), Vector2(x * U, 90 * U), 1)
			q.hit_from_inside = false
			var r := sp.intersect_ray(q)
			if r.is_empty(): break
			var fy: float = -r["position"].y / U
			var q2 := PhysicsRayQueryParameters2D.create(r["position"] + Vector2(0, -3), r["position"] + Vector2(0, -40 * U), 1)
			var r2 := sp.intersect_ray(q2)
			var luce: float = 40.0 if r2.is_empty() else (r["position"].y - r2["position"].y) / U
			if absf(r["normal"].x) < 0.9: suoli.append([snappedf(x, 0.1), snappedf(fy, 0.1), snappedf(luce, 0.1), snappedf(r["normal"].x, 0.01)])
			alto = maxf(alto, fy); basso = minf(basso, fy)
			# scendi fin sotto il blocco
			var yy := fy - 0.3
			var pq := PhysicsPointQueryParameters2D.new()
			pq.collision_mask = 1
			while yy > -90.0:
				pq.position = Vector2(x * U, -yy * U)
				if sp.intersect_point(pq, 1).is_empty(): break
				yy -= 0.3
			y = yy
		x += 1.0
	for o in d["oggetti"]: alto = maxf(alto, o["y"]); basso = minf(basso, o["y"])
	d["alto"] = alto + 5.0
	d["basso"] = basso - 4.0
	d["suoli"] = suoli
	d["k"] = K * U
	var f := FileAccess.open("/tmp/mappa/%s.json" % nome, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	if DisplayServer.get_name() == "headless": quit(); return
	quit()
