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

## Le strisce rimesse in ordine da scripts/cicli.gd si richiudono davvero.
func strisce_chiuse() -> void:
	var cicli_gd: GDScript = load("res://scripts/cicli.gd")
	var ordine: Dictionary = cicli_gd.ORDINE
	for f in ordine:
		var tex: Texture2D = load("res://assets/" + f)
		var n := {"onda_terra": 4, "attratta": 4, "soffio": 3, "fronte": 4, "olio": 4}.get(f.get_file().get_basename(), 6) as int
		var largo := tex.get_width() / float(n)
		var sf := SpriteFrames.new()
		for i in n:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * largo, 0, largo, tex.get_height())
			sf.add_frame("default", at)
		cicli_gd.chiudi(sf)
		controlla(sf.get_frame_count("default") == ordine[f].size(), "%s: %d fotogrammi in ordine" % [f, ordine[f].size()])
		if f.ends_with("topo/soffia.png"):
			continue  # non si ripete: il soffio finisce prima
		var d := []
		for i in ordine[f].size():
			d.append(differenza(sf.get_frame_texture("default", i).get_image(), sf.get_frame_texture("default", (i + 1) % ordine[f].size()).get_image()))
		var ultimo: float = d.pop_back()
		controlla(ultimo <= d.max() * 1.05, "%s: ripartenza %.0f, passo più grande %.0f" % [f, ultimo, d.max()])


## Chi mette nell'aria polvere, sabbia o spore che durano le fa comparire e svanire piano.
func granelli() -> void:
	for f in DirAccess.get_files_at("res://scripts"):
		var t := FileAccess.get_file_as_string("res://scripts/" + f)
		if f.ends_with(".gd") and "CPUParticles2D.new()" in t and not "one_shot = true" in t and not f == "preparazione.gd":
			controlla("dissolvenza()" in t, f + ": granelli che svaniscono piano")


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
	for p in ["b_1_montagna/fondali/cielo", "b_2_monte/fondali/cielo", "b_3_cresta/fondali/cielo", "e_1_citta/fondali/cielo", "d_3_cattedrale/fondali/tramonto", "d_1_deserto/fondali/cielo", "d_2_fulmini/fondali/tempesta"]:
		for v in [3.0, 7.0]:
			var m: ShaderMaterial = s.call("_cielo_mosso", "res://assets/" + p, v)
			var vera: float = m.get_shader_parameter("velocita")
			var giri: float = vera * 3600.0 / m.get_shader_parameter("nuvole").get_width()
			controlla(absf(giri - roundf(giri)) < 0.001 and absf(vera - v) < 0.25, "%s: %.3f pixel al secondo, %.2f giri in un'ora" % [p, vera, giri])
	strisce_chiuse()
	granelli()
	print("RISULTATO: %s" % ("TUTTO OK" if errori == 0 else "%d ERRORI" % errori))
	quit(1 if errori else 0)
