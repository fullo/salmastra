extends SceneTree
## Breve ripresa a 60 fotogrammi al secondo di Nives che corre, sale e scende la duna
## (per giudicare la fluidità della corsa):
##   xvfb-run godot --path . --rendering-driver opengl3 --write-movie /tmp/corsa.avi --fixed-fps 60 -s tests/clip_corsa.gd
func _initialize():
	var liv = load("res://scenes/livello1.tscn").instantiate()
	root.add_child(liv)
	for c in liv.get_children():
		if c.is_in_group("creatura"):
			c.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 40: await physics_frame
	Input.action_press("destra")
	for i in 60 * 7: await physics_frame
	Input.action_release("destra")
	for i in 40: await physics_frame
	# salita all'indietro: da x 64 si torna verso la cima della duna
	Input.action_press("sinistra")
	for i in 60 * 3: await physics_frame
	Input.action_release("sinistra")
	for i in 50: await physics_frame
	# due salti sul posto: stacco e atterraggio
	for k in 2:
		Input.action_press("salto")
		for i in 14: await physics_frame
		Input.action_release("salto")
		for i in 70: await physics_frame
	quit()
