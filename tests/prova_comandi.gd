extends SceneTree
## Prove dei comandi rivisti dopo la prova di Francesco: accovacciarsi, mina o tiro basso,
## secondo salto, origine dei colpi dalla bocca del fucile.
##   godot --headless --path . --fixed-fps 60 -s tests/prova_comandi.gd

const U := 29.0
const AZIONI := ["destra", "sinistra", "su", "giu", "salto", "sparo", "rotola", "mira_ferma"]
var nives: CharacterBody2D
var livello: Node
var falliti := 0
var Partita: Node:
	get:
		return root.get_node("/root/Partita")


func _initialize() -> void:
	livello = load("res://scenes/palestra.tscn").instantiate()
	root.add_child(livello)
	await _attendi(5)
	nives = livello.nives
	for c in get_nodes_in_group("creatura"):
		c.queue_free()
	await _accovacciarsi()
	await _secondo_salto()
	await _bocca_del_fucile()
	await _levetta_inclinata()
	await _margine_coi_boss()
	print("\nRISULTATO: %s (%d prove fallite)" % ["OK" if falliti == 0 else "ERRORI", falliti])
	quit(1 if falliti else 0)


func _accovacciarsi() -> void:
	await _metti(Vector2(-10, 0.05))
	Input.action_press("giu"); await _attendi(4)
	var forma: CollisionShape2D = nives._forma_piedi
	_verifica("Giù da ferma accovaccia e abbassa il corpo", nives.accovacciata and forma.shape.height < 40.0, forma.shape.height)
	# un proiettile all'altezza della testa passa sopra
	var e0: float = Partita.energia
	await _proiettile(44.0)
	_verifica("da accovacciata il colpo alto passa sopra", Partita.energia == e0, Partita.energia)
	Input.action_release("giu"); await _attendi(4)
	_verifica("rilasciando Giù si rialza", not nives.accovacciata and forma.shape.height > 50.0, forma.shape.height)
	await _proiettile(44.0)
	_verifica("in piedi lo stesso colpo ferisce", Partita.energia < e0, Partita.energia)
	await _attendi(80)
	# un tocco: mina; tenendo premuto: spari
	await _metti(Vector2(-10, 0.05))
	Input.action_press("giu"); await _attendi(4)
	Input.action_press("sparo"); await _attendi(4); Input.action_release("sparo"); await _attendi(3)
	_verifica("un tocco di Sparo posa la mina senza sparare", nives._mine.size() == 1 and _colpi().is_empty(), [nives._mine.size(), _colpi().size()])
	await _attendi(140)
	Input.action_press("sparo"); await _attendi(20)
	var c := _colpi()
	nives._mine = nives._mine.filter(func(m): return is_instance_valid(m))
	_verifica("tenendo premuto spara da accovacciata, niente mina", c.size() > 0 and nives._mine.is_empty() and nives.accovacciata, [c.size(), nives._mine.size()])
	Input.action_release("sparo")
	Input.action_press("sinistra"); await _attendi(5)
	_verifica("da accovacciata ci si gira senza muoversi", nives.verso == -1 and absf(nives.velocity.x) < 5.0, [nives.verso, nives.velocity.x])
	# in corsa Giù non blocca
	await _metti(Vector2(-10, 0.05))
	Input.action_press("destra"); await _attendi(10)
	Input.action_press("giu"); await _attendi(10)
	_verifica("premendo Giù in corsa si continua a correre", nives.velocity.x > 5.0 * U, nives.velocity.x / U)


func _secondo_salto() -> void:
	# tocco brevissimo, fermi
	await _metti(Vector2(-10, 0.05))
	await _salta(12)
	await _attendi(4)
	var y0 := P().y
	Input.action_press("salto"); await _attendi(1); Input.action_release("salto")
	var alto := await _vetta()
	_verifica("secondo salto con un tocco breve: sale per intero", alto - y0 > 1.7, alto - y0)
	# correndo in avanti
	await _metti(Vector2(-12, 0.05))
	Input.action_press("destra"); await _attendi(10)
	await _salta(12)
	await _attendi(10)
	y0 = P().y
	Input.action_press("salto"); await _attendi(1); Input.action_release("salto")
	alto = await _vetta()
	_verifica("secondo salto correndo in avanti: sale", alto - y0 > 1.0, alto - y0)
	# accanto a una parete, mentre si sale
	var muro: StaticBody2D = livello._rett(-6.0, 0.0, -5.0, 9.0)
	await _metti(Vector2(-6.6, 0.05))
	Input.action_press("destra"); await _attendi(3)
	Input.action_press("salto"); await _attendi(8); Input.action_release("salto"); Input.action_press("salto")
	await _attendi(12)
	_verifica("salendo accanto a una parete il secondo salto va in alto, non via dal muro", not nives.balzo_disponibile and P().x > -7.0, [nives.balzo_disponibile, P()])
	# scivolando sul muro resta il salto dal muro
	Input.action_release("salto")
	for i in 90:
		await physics_frame
		if nives.scivola:
			break
	Input.action_press("salto"); await _attendi(2)
	_verifica("scivolando sulla parete resta il salto dal muro", nives.velocity.x < -3.0 * U, nives.velocity / U)
	muro.queue_free()


func _margine_coi_boss() -> void:
	await _metti(Vector2(-10, 0.05))
	Partita.energia = Partita.ENERGIA_MAX
	nives._invulnerabile = 0.0
	nives.ferisci(20.0, nives.global_position + Vector2(20, 0))
	_verifica("fuori dagli scontri un colpo toglie per intero", is_equal_approx(Partita.energia, Partita.ENERGIA_MAX - 20.0), Partita.energia)
	var finto := Node2D.new()
	livello.add_child(finto)
	livello.hud.boss = finto
	Partita.energia = Partita.ENERGIA_MAX
	nives._invulnerabile = 0.0
	nives.ferisci(20.0, nives.global_position + Vector2(20, 0))
	_verifica("contro un boss toglie metà", is_equal_approx(Partita.energia, Partita.ENERGIA_MAX - 10.0), Partita.energia)
	finto.free()
	_verifica("caduto il boss si torna al danno intero", not nives.contro_un_boss(), nives.contro_un_boss())
	livello.hud.boss = null


## Con la levetta il pollice non è mai dritto: qualche grado in avanti o indietro non deve cambiare il comando.
func _levetta_inclinata() -> void:
	# la mina: gradi dalla verticale (più: verso destra), e quanto è spinta la levetta
	for spinta in [1.0, 0.7]:
		for gradi in [0, 15, -15, 30, -30, 45, -45]:
			await _metti(Vector2(-10, 0.05))
			nives.verso = 1
			await _leva(gradi - 90, spinta)
			await _attendi(4)
			Input.action_press("sparo"); await _attendi(4); Input.action_release("sparo"); await _attendi(3)
			_verifica("levetta in giù a %d gradi, spinta %.1f: posa la mina" % [gradi, spinta], _mine() == 1 and _colpi().is_empty(), [_mine(), _colpi().size()])
			if absi(gradi) <= 30:
				_verifica("  e resta voltata dov'era", nives.verso == 1, nives.verso)
			await _leva(0, 0.0)
			await _attendi(140)
	# accovacciarsi, anche con la levetta non a fondo
	for spinta in [1.0, 0.7]:
		for gradi in [0, 30, -30]:
			await _metti(Vector2(-10, 0.05))
			await _leva(gradi - 90, spinta)
			await _attendi(6)
			_verifica("levetta in giù a %d gradi, spinta %.1f: si accovaccia" % [gradi, spinta], nives.accovacciata and absf(nives.velocity.x) < 5.0, nives.velocity.x)
			await _leva(0, 0.0)
	# correndo col pollice un po' basso si spara in avanti, niente mine
	for gradi in [-20, -35]:
		await _metti(Vector2(-10, 0.05))
		await _leva(gradi, 1.0)
		await _attendi(10)
		Input.action_press("sparo"); await _attendi(4); Input.action_release("sparo")
		_verifica("in corsa con la levetta a %d gradi: spara, non posa mine" % gradi, _mine() == 0 and not _colpi().is_empty() and nives.mira == Vector2(1, 0), [_mine(), nives.mira])
		await _leva(0, 0.0)
	# mira ferma nelle 8 direzioni, con 15 gradi di errore da una parte e dall'altra
	for ottavo in 8:
		for errore in [-15, 0, 15]:
			await _metti(Vector2(-10, 0.05))
			Input.action_press("mira_ferma")
			await _leva(ottavo * 45 + errore, 1.0)
			await _attendi(4)
			var attesa := Vector2.from_angle(ottavo * PI / 4.0)
			_verifica("mira a %d gradi con errore di %d" % [ottavo * 45, errore], nives.mira.distance_to(attesa) < 0.01, nives.mira)
			await _leva(0, 0.0)


## Spinge la levetta sinistra: gradi da destra in senso antiorario, come sul cerchio.
func _leva(gradi: float, spinta: float) -> void:
	var v := Vector2.from_angle(deg_to_rad(gradi)) * spinta
	for asse in [[JOY_AXIS_LEFT_X, v.x], [JOY_AXIS_LEFT_Y, -v.y]]:
		var ev := InputEventJoypadMotion.new()
		ev.axis = asse[0]
		ev.axis_value = asse[1]
		Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await _attendi(1)


func _mine() -> int:
	return nives._mine.filter(func(m): return is_instance_valid(m)).size()


func _bocca_del_fucile() -> void:
	# in ogni posa il colpo nasce dalla punta del fucile disegnato
	var prove := {
		"ferma, avanti": [["mira_ferma"], false], "ferma, su": [["su"], false],
		"ferma, diagonale": [["mira_ferma", "su", "destra"], false], "ferma, giù-avanti": [["mira_ferma", "giu", "destra"], false],
		"in corsa": [["destra"], false], "in corsa, diagonale": [["destra", "su"], false],
		"in aria, su": [["su"], true], "in aria, giù": [["giu"], true], "in aria, avanti": [["destra"], true],
	}
	for nome in prove:
		for lato in [1, -1]:
			await _metti(Vector2(-10, 0.05))
			nives.verso = lato
			for a in prove[nome][0]:
				Input.action_press("sinistra" if a == "destra" and lato < 0 else a)
			await _attendi(12)
			if prove[nome][1]:
				Input.action_press("salto"); await _attendi(12)
			for c in _colpi():
				c.free()
			nives._ricarica = 0.0
			Input.action_press("sparo")
			await _attendi(2)
			# il colpo ha già fatto un passo: si torna indietro lungo la sua direzione
			var minimo := INF
			var punta := _punta_disegnata()
			for c in _colpi():
				var d: Vector2 = c.global_position - punta
				minimo = minf(minimo, absf(d.dot(Vector2(c.direzione).orthogonal())))
			_verifica("%s (%s): il colpo parte dal fucile" % [nome, "destra" if lato > 0 else "sinistra"], minimo < 7.0, minimo)
	# contro una parete il colpo non nasce dall'altra parte
	var muro: StaticBody2D = livello._rett(-8.9, 0.0, -8.7, 4.0)
	await _metti(Vector2(-9.5, 0.05))
	nives.verso = 1
	_verifica("a ridosso di una parete il colpo nasce di qua", nives.origine_colpo().x < -8.9 * U + 1.0, nives.origine_colpo().x / U)
	muro.queue_free()


## La punta del fucile letta dai pixel dello sprite mostrato (non dalla tabella del gioco).
func _punta_disegnata() -> Vector2:
	var sp: AnimatedSprite2D = nives._sprite
	var at: AtlasTexture = sp.sprite_frames.get_frame_texture(sp.animation, sp.frame)
	var img: Image = at.atlas.get_image().get_region(Rect2i(at.region))
	if img.is_compressed():
		img.decompress()
	var dir := Vector2(absf(nives.mira.x), -nives.mira.y)
	if dir.y > 0.1:
		return nives.bocca()  # in basso i piedi coprono la punta: vale la misura fatta sulla tavola
	var meglio := Vector2.ZERO
	var max_d := -INF
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				var q := Vector2(x + 0.5 - img.get_width() * 0.5, y + 0.5 - img.get_height() * 0.5)
				if q.dot(dir) > max_d:
					max_d = q.dot(dir)
					meglio = q
	meglio.x *= -1.0 if sp.flip_h else 1.0
	return sp.global_position + meglio * sp.scale


func _colpi() -> Array:
	return livello.get_children().filter(func(n): return n.get_script() == load("res://scripts/proiettile.gd") and not n.is_queued_for_deletion())


func _proiettile(alto: float) -> void:
	var p = load("res://scripts/proiettile_nemico.gd").new()
	p.velocita = Vector2(-12 * U, 0)
	p.position = nives.global_position + Vector2(5 * U, -alto)
	livello.add_child(p)
	await _attendi(45)


func _salta(frame: int) -> void:
	Input.action_press("salto"); await _attendi(frame); Input.action_release("salto")


func _vetta() -> float:
	var y := P().y
	for i in 50:
		await physics_frame
		y = maxf(y, P().y)
	return y


func P() -> Vector2:
	return Vector2(nives.global_position.x / U, -nives.global_position.y / U)


func _metti(p: Vector2) -> void:
	for a in AZIONI:
		Input.action_release(a)
	await _attendi(4)
	nives.global_position = Vector2(p.x * U, -p.y * U)
	nives.velocity = Vector2.ZERO
	await _attendi(12)


func _attendi(n: int) -> void:
	for i in n:
		await physics_frame


func _verifica(nome: String, ok: bool, valore) -> void:
	print("%s  %s  [%s]" % ["OK  " if ok else "NO  ", nome, str(valore)])
	if not ok:
		falliti += 1
