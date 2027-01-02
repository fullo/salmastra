extends SceneTree
## Gli sfondi che si muovono non ripartono mai di colpo: nei cicli di fotogrammi il passaggio dall'ultimo al primo
## non cambia più degli altri, e le nuvole fanno un numero intero di giri prima che Godot riporti TIME a zero.
var errori := 0

func controlla(ok: bool, cosa: String) -> void:
	print(("ok    " if ok else "ERRORE ") + cosa)
	if not ok:
		errori += 1

func differenza(a: Image, b: Image) -> float:
	var s := 0.0
	for y in range(0, a.get_height(), 4):
		for x in range(0, a.get_width(), 4):
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			s += absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)
	return s

func cicli(nodo: Node, nome: String) -> void:
	for a in nodo.find_children("*", "AnimatedSprite2D", true, false):
		var sf: SpriteFrames = a.sprite_frames
		var n := sf.get_frame_count(a.animation)
		if n < 2:
			continue
		var img := []
		for i in n:
			img.append(sf.get_frame_texture(a.animation, i).get_image())
		var salti := []
		for i in n:
			salti.append(differenza(img[i], img[(i + 1) % n]))
		var ultimo: float = salti.pop_back()
		controlla(ultimo <= salti.max() * 1.05, "%s: ciclo di %d fotogrammi, ripartenza %.0f, passo più grande %.0f" % [nome, n, ultimo, salti.max()])

func _initialize():
	await process_frame
	assert(ProjectSettings.get_setting("rendering/limits/time/time_rollover_secs") == 3600.0)
	var s: Node = load("res://scripts/sfondo.gd").new()
	var c := Camera2D.new()
	root.add_child(c)
	s.camera = c
	root.add_child(s)
	cicli(s, "Salina")
	var cielo: AnimatedSprite2D = s.get_child(0).get_child(0)
	controlla(cielo.sprite_frames.get_frame_count("default") == 1 and cielo.material is ShaderMaterial, "Salina: cielo fermo, nuvole nello shader")
	for nome in ["nuvole", "cumuli", "davanti"]:
		controlla(cielo.material.get_shader_parameter(nome) != null, "Salina: tavola " + nome)
	var faro: AnimatedSprite2D = s._interno.get_child(0)
	controlla(faro.sprite_frames.get_frame_count("default") == 1 and faro.material is ShaderMaterial, "Faro: sala ferma, polvere e cristalli nello shader")
	for nome in ["spento", "polvere"]:
		controlla(faro.material.get_shader_parameter(nome) != null, "Faro: tavola " + nome)
	faro.sprite_frames = SpriteFrames.new()
	controlla(faro.material == null, "il quadro di un'altra tappa non prende la polvere del faro")
	for p in ["fondali/montagna/cielo", "monte2/fondali/cielo", "b3/fondali/cielo", "fondali/citta/cielo", "d3/fondali/tramonto", "fondali/deserto/cielo", "vetro2/fondali/tempesta"]:
		for v in [3.0, 7.0]:
			var m: ShaderMaterial = s.call("_cielo_mosso", "res://assets/" + p, v)
			var vera: float = m.get_shader_parameter("velocita")
			var giri: float = vera * 3600.0 / m.get_shader_parameter("nuvole").get_width()
			controlla(absf(giri - roundf(giri)) < 0.001 and absf(vera - v) < 0.25, "%s: %.3f pixel al secondo, %.2f giri in un'ora" % [p, vera, giri])
	print("RISULTATO: %s" % ("TUTTO OK" if errori == 0 else "%d ERRORI" % errori))
	quit(1 if errori else 0)
