extends SceneTree
## Fluidità: lo scarabeo guarda dalla parte giusta, le zampe seguono la strada fatta, la telecamera non trema.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_fluidita.gd

var falliti := 0
var passo: GDScript  # caricato dopo l'avvio: usa Partita, che qui non esiste ancora


func _init() -> void:
	_vai.call_deferred()


func _vai() -> void:
	passo = load("res://scripts/passo.gd")
	_cadenze()
	_scarabeo()
	_due_passi_uguali()
	await _legame()
	await _telecamera()
	print("RISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "FALLITO", falliti])
	quit(1 if falliti else 0)


func _cadenze() -> void:
	_verifica("da ferma le zampe stanno ferme", passo.cadenza(1.0, 60.0, 8) == 0.0)
	_verifica("un ciclo copre la sua strada", is_equal_approx(passo.cadenza(60.0, 60.0, 8), 8.0))
	_verifica("la cadenza ha un massimo", passo.cadenza(9000.0, 60.0, 8) == passo.FPS_MAX)


## Ogni fotogramma della camminata dello scarabeo somiglia al primo più di quanto somigli al primo specchiato.
func _scarabeo() -> void:
	var im: Image = (load("res://assets/a_1_salina/mostri/scarabeo/camminata.png") as Texture2D).get_image()
	im.decompress()
	var w := im.get_width() / 6
	for i in range(1, 6):
		var dritto := 0.0
		var specchiato := 0.0
		for y in im.get_height():
			for x in w:
				var c := _su_nero(im.get_pixel(i * w + x, y))
				dritto += absf(c - _su_nero(im.get_pixel(x, y)))
				specchiato += absf(c - _su_nero(im.get_pixel(w - 1 - x, y)))
		_verifica("scarabeo, passo %d: guarda dalla stessa parte" % i, dritto < specchiato, [dritto, specchiato])


func _su_nero(c: Color) -> float:
	return c.get_luminance() * c.a


## Nives non zoppica: nelle corse la sagoma del secondo passo è quella del primo (cambia solo quale gamba è più scura).
func _due_passi_uguali() -> void:
	for nome in ["corsa", "corsa_salita", "corsa_su"]:
		var im: Image = (load("res://assets/nives/%s.png" % nome) as Texture2D).get_image()
		im.decompress()
		var w := im.get_width() / 12
		var peggio := 0.0
		for i in 6:
			var diversi := 0
			var pieni := 0
			for y in im.get_height():
				for x in w:
					var a := im.get_pixel(i * w + x, y).a > 0.5
					var b := im.get_pixel((i + 6) * w + x, y).a > 0.5
					pieni += int(a)
					diversi += int(a != b)
			peggio = maxf(peggio, float(diversi) / pieni)
		_verifica("Nives, %s: i due passi sono uguali" % nome, peggio < 0.12, peggio)


## Una creatura spostata a velocità nota: la velocità dello sprite deve corrispondere alla strada.
func _legame() -> void:
	var sf := SpriteFrames.new()
	sf.add_animation("camminata")
	sf.set_animation_speed("camminata", 8.0)
	for i in 8:
		sf.add_frame("camminata", PlaceholderTexture2D.new())
	var corpo := Node2D.new()
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = sf
	corpo.add_child(spr)
	root.add_child(corpo)
	passo.lega(spr, "corazza")
	spr.play("camminata")
	for v in [20.0, 40.0]:
		for i in 60:
			corpo.position.x += v / 60.0
			await physics_frame
		var fps: float = spr.speed_scale * 8.0
		_verifica("a %d px al secondo la strada per ciclo resta %d" % [v, passo.STRADA["corazza/camminata"]],
			absf(v * 8.0 / fps - passo.STRADA["corazza/camminata"]) < 3.0, fps)
	for i in 60:
		await physics_frame
	_verifica("chi si ferma ferma le zampe", spr.speed_scale == 0.0, spr.speed_scale)
	corpo.queue_free()


## In corsa Nives sullo schermo può spostarsi, ma non avanti e indietro di un pixel a ogni fotogramma.
func _telecamera() -> void:
	var liv: Node2D = load("res://scenes/livello1.tscn").instantiate()
	root.add_child(liv)
	for i in 60:
		await physics_frame
	Input.action_press("destra")
	var ritorni := 0
	var prima := INF
	var verso := 0
	var x0: float = liv.nives.global_position.x
	for i in 90:
		await physics_frame
		await process_frame
		var x: float = roundf(floorf(liv.nives.global_position.x + 0.5) - liv.camera.global_position.x)
		if prima != INF and x != prima:
			var v := signi(int(x - prima))
			if verso != 0 and v != verso:
				ritorni += 1
			verso = v
		prima = x
	Input.action_release("destra")
	_verifica("Nives ha corso", liv.nives.global_position.x - x0 > 100.0, liv.nives.global_position.x - x0)
	_verifica("la telecamera non trema mentre corre", ritorni <= 2, ritorni)


func _verifica(cosa: String, esito: bool, dato = "") -> void:
	if not esito:
		falliti += 1
	print("%s  %s  %s" % ["ok " if esito else "NO ", cosa, "" if esito else str(dato)])
