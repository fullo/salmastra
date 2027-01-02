extends SceneTree
## argomenti: scena, poi riquadri nome,x0,y0,x1,y1 in unità (y0 basso, y1 alto)
const U := 29.0
const K := 1.0 / 3.0
func tutti(n: Node, out: Array) -> void:
	for c in n.get_children():
		out.append(c)
		tutti(c, out)
func _initialize():
	var arg := OS.get_cmdline_user_args()
	RenderingServer.render_loop_enabled = false  # serve --fixed-fps; si disegna solo per le foto
	RenderingServer.viewport_set_active(root.get_viewport_rid(), false)
	var liv = load("res://scenes/%s.tscn" % arg[0]).instantiate()
	root.add_child(liv)
	for i in 6: await physics_frame
	print("caricato ", Time.get_ticks_msec())
	paused = true
	var nodi := []
	tutti(liv, nodi)
	for n in nodi:
		if n is CanvasLayer or n is CanvasModulate: n.visible = false
		if n is Camera2D: n.enabled = false
		if n is Node2D and n.get_script() and n.get_script().resource_path.get_file() in ["buio.gd", "velo.gd", "giocatrice.gd", "raffiche.gd", "bufera.gd"]: n.visible = false
		if n is CanvasItem and (n.get_class() == "GPUParticles2D" or n.get_class() == "CPUParticles2D"): n.visible = false
	for c in liv.sfondo.get_children():
		if "visible" in c: c.visible = false
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.world_2d = liv.get_world_2d()
	root.add_child(vp)
	print("vp ", Time.get_ticks_msec())
	for a in arg.slice(1):
		var r: PackedStringArray = a.split(",")
		var x0 := float(r[1]); var y0 := float(r[2]); var x1 := float(r[3]); var y1 := float(r[4])
		var w := int(ceil((x1 - x0) * U * K)); var h := int(ceil((y1 - y0) * U * K))
		vp.size = Vector2i(1000, h)
		var tot := Image.create(w, h, false, Image.FORMAT_RGBA8)
		var px := 0
		while px < w:
			vp.canvas_transform = Transform2D(0.0, Vector2(K, K), 0.0, Vector2(-x0 * U * K - px, y1 * U * K))
			var da := x0 * U + px / K
			for n in nodi:
				if is_instance_valid(n) and n is Node2D and n.global_position.x > da - 1500 and n.global_position.x < da + 5500: n.queue_redraw()
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			print("a ", Time.get_ticks_msec())
			await process_frame
			print("b ", Time.get_ticks_msec())
			RenderingServer.force_draw(false)
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			RenderingServer.force_draw(false)
			var img := vp.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			tot.blit_rect(img, Rect2i(0, 0, mini(1000, w - px), h), Vector2i(px, 0))
			print(px, " ", Time.get_ticks_msec())
			px += 1000
		tot.save_png("/tmp/mappa/img/%s.png" % r[0])
	quit()
