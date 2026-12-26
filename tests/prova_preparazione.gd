extends SceneTree
## Mentre si gioca non si apre nessuna immagine e nessun suono nuovo: ogni apertura è uno scatto. Percorre la tappa,
## boss compreso, sparando, e guarda che cosa entra in memoria dopo i primi fotogrammi. Se fallisce, la cartella che
## manca va aggiunta in scripts/preparazione.gd (TAPPE).
##   STAGE=livello1 godot --headless --path . --fixed-fps 60 -s tests/prova_preparazione.gd

const U := 29.0
var _tutte: Array = []


func _elenca(dove: String) -> void:
	for f in DirAccess.get_files_at(dove):
		if f.ends_with(".png") or f.ends_with(".wav"):
			_tutte.append(dove + "/" + f)
	for s in DirAccess.get_directories_at(dove):
		if s != "originali":
			_elenca(dove + "/" + s)


func _initialize() -> void:
	_elenca("res://assets")
	var stage := OS.get_environment("STAGE") if OS.get_environment("STAGE") != "" else "livello1"
	seed(1)
	var liv = load("res://scenes/%s.tscn" % stage).instantiate()
	root.add_child(liv)
	for i in 30: await process_frame
	var da_aprire := _tutte.filter(func(f): return not ResourceLoader.has_cached(f))
	var partita = root.get_node("/root/Partita")
	var nives = liv.nives
	var x0: float = nives.global_position.x
	var fine := x0
	if liv.get("ARENA_X0") != null:  # la costante: in alcune tappe la variabile arena_x0 è infinita finché il boss non arriva
		fine = float(liv.get("ARENA_X0")) * U
	var spazio: PhysicsDirectSpaceState2D = liv.get_world_2d().direct_space_state
	var boss := stage.begins_with("stage")
	Input.action_press("sparo")
	if boss:
		Input.action_press("destra")
	var aperte := {}
	for tappa in 40:
		if not boss and tappa < 30:
			var x := lerpf(x0, fine + 90.0, tappa / 29.0)
			nives.global_position.x = x
			var y: float = nives.global_position.y
			var r := spazio.intersect_ray(PhysicsRayQueryParameters2D.create(Vector2(x, y - 250), Vector2(x, y + 700), 1))
			if not r.is_empty():
				nives.global_position.y = r.position.y - 4
		for i in 100:
			partita.energia = 50.0
			partita.vite = 9
			partita.stato = partita.Stato.GIOCO
			paused = false
			await process_frame
			if i % 20 == 0:
				for f in da_aprire:
					if ResourceLoader.has_cached(f):
						aperte[f] = true
	print("%s %s: niente si apre a metà partita %s" % ["ok  " if aperte.is_empty() else "NO  ", stage, "" if aperte.is_empty() else str(aperte.keys())])
	print("RISULTATO: %s" % ("OK" if aperte.is_empty() else "FALLITO"))
	quit(0 if aperte.is_empty() else 1)
