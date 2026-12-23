extends LivelloBase
## Bioma D (il deserto di vetro), livello 2: «Il Bosco dei Fulmini», alberi di folgorite sotto un
## temporale secco.
##   1. I rami a punta          (x -14..118)  gli alberi che attirano il fulmine, la sabbia che fonde in
##                                             piattaforme, l'albero da colpire per chiamare la saetta
##   2. Le colonne di sabbia    (x 118..226)  di lastra in lastra sopra il vuoto, la salita, la discesa
##   3. Il cuore del temporale  (x 226..326)  fulmini che inseguono Nives, ripari, il passaggio basso
## Poi lo spiazzo (x 330..352) con lo Scorpione Parafulmine, a una sola fase.
## Ogni mossa nuova si vede prima in un punto dove sbagliare non costa una vita.
## Sette segreti: nessun passaggio obbligato né il boss chiede un'arma da assemblare.
## Oggetti in scripts/vetro2/folgoriti.gd, creature in creatura_folgoriti.gd, boss in scorpione.gd.
## Prove: tests/prova_d_livello2.gd, tests/prova_d_boss2.gd.

const CreaturaFolgoriti := preload("res://scripts/vetro2/creatura_folgoriti.gd")
const Scorpione := preload("res://scripts/vetro2/scorpione.gd")

const ARENA_X0 := 330.0
const ARENA_X1 := 352.0
const ARENA_Y := 15.0
const FONDO := -16.0  # quota di morte dei baratri

const ZONE := [
	[-100.0, "I rami a punta"],
	[118.0, "Le colonne di sabbia"],
	[226.0, "Il cuore del temporale"],
]

var nome_livello := "Il Bosco dei Fulmini"
var titolo_vittoria := "IL TEMPORALE SI ALLONTANA"
var boss: Node2D
var combattimento := false
var vinto := false
var temporale: Node2D
var _alberi_arena: Array = []
var _zona := -1
var _cancello: StaticBody2D
var _riarmo := 0.0
var _blocchi: Array = []  # [corpo, misura in unità, tipo]


func _costruisci() -> void:
	partenza = Vector2(-7, 0)
	tratto_cartelli = 18.0
	limiti = Rect2(-14 * U, -100000, 200000, 200000)
	temporale = Folgoriti.Temporale.new()
	add_child(temporale)
	_zona1()
	_zona2()
	_zona3()
	_arena()


func _crea_sfondo() -> Node:
	return SfondoTemporale.new()


func _dopo_nives() -> void:
	nives.limite_caduta = 40.0 * U
	Partita.vita_persa.connect(_azzera_arena)
	Partita.fine_partita.connect(_azzera_arena)


func inizio() -> void:
	_zona = -1


# --- Zona 1: i rami a punta ------------------------------------------------------------------

func _zona1() -> void:
	_rett(-22, -14, -14, 26, "sabbia")
	_suolo(-14, 18, 0, "sabbia", 30.0)
	_salvataggio(Vector2(-3, 0))
	# segreto: il ceppo cavo alle spalle della partenza porta alla tana sotto le radici
	_ceppo_cavo(-11, 0, Vector2(421, 0))
	_tana()
	_scena("cartello", 2.6, 0)
	_cartello(2, "Gli alberi a punta attirano i fulmini. Quando la cima si accende, stai lontana.")
	_albero(9.5, 0, 5.0)
	_scena("corallo", 14.5, 0)
	_suolo(18, 34, 2.4, "sabbia", 32.0)
	_istrice(28, 2.4, 22.5, 32.5)
	_cartello(20, "L'istrice accende gli aculei prima di scagliarli. Poi resta spelato.")
	_scena("palo", 20.5, 2.4)
	# il primo mucchio di sabbia, su un vuoto corto
	_cartello(31, "Il fulmine fonde la sabbia in vetro. Regge pochi secondi: sali e riparti.")
	_baratro(34, 45, FONDO)
	_sabbia(39.5, 2.6, 6.0, 1.5)
	_premio(Vector2(39.5, 5.2), "punti")
	_suolo(45, 62, 2.4, "sabbia", 32.0)
	_salvataggio(Vector2(47, 2.4))
	# l'albero da colpire: chiama il fulmine sulla lastra che serve
	_cartello(48, "Questo albero dorme: colpiscilo tre volte e il fulmine arriva quando vuoi tu.")
	_chiama(52, 2.4, [_sabbia(57.6, 5.2, 0.0, 0.0, 6.0, false)])
	_rett(62, -26, 71, 8, "sabbia")
	_cartello(64, "Le lucciole tendono un arco in due. Abbattine una e si spegne.")
	_lucciole(Vector2(70, 9.0), Vector2(70, 12.6), 0.0)
	_cassa(Vector2(66, 10.6), "energia")
	_rett(71, -26, 80, 3.6, "sabbia")
	_rett(71, 7.0, 80, 8, "sabbia")
	_fondo(71, 3.6, 80, 7.0, "sabbia", 0.42)
	_tarantola(75.5, 8, 71.5, 79.5)
	# segreto: la porta di folgorite sotto il gradino, accesa dall'albero di fronte
	var porta := _porta(78.6, 3.6)
	_segreto(Vector2(73, 3.6), "porta_di_folgorite", "rosa")
	_premio(Vector2(75.4, 4.4), "punti")
	_suolo(80, 100, 3.6, "sabbia", 32.0)
	# segreto: lo stesso albero fonde le due lastre che portano al ramo alto
	var l1 := _sabbia(90.6, 6.4, 0.0, 0.0, 6.5, false)
	var l2 := _sabbia(95.2, 9.2, 0.0, 0.0, 6.5, false)
	_chiama(86, 3.6, [porta, l1, l2])
	_cartello(80, "Un fulmine può riaccendere anche la folgorite spenta. Guardati intorno.")
	_ramo(98, 102, 12.2)
	_segreto(Vector2(100.6, 12.2), "ramo_alto", "dischi")
	_istrice(96, 3.6, 91, 99)
	_scena("bobina", 83, 3.6)
	_rampa(Vector2(100, 3.6), Vector2(108, 1), 12.0, "sabbia")
	_suolo(108, 119, 1, "sabbia", 30.0)


# --- Zona 2: le colonne di sabbia -------------------------------------------------------------

func _zona2() -> void:
	_salvataggio(Vector2(111, 1))
	_scena("palo", 115, 1)
	_cartello(112, "Le lastre si fondono una dopo l'altra: segui i fulmini, senza correre avanti.")
	_baratro(119, 150, FONDO)
	# i fulmini cadono in fila, uno ogni secondo e un quarto
	_sabbia(123, 1.4, 6.5, 5.0)
	_sabbia(127.8, 2.6, 6.5, 3.75)
	_sabbia(132.6, 3.8, 6.5, 2.5)
	_ramo(135.6, 139.4, 5.0)
	_premio(Vector2(137.5, 7.6), "punti")
	_lucciole(Vector2(140.6, 6.6), Vector2(140.6, 10.2), 0.4)
	_sabbia(142.6, 5.8, 6.5, 3.75)
	_sabbia(147, 6.6, 6.5, 2.5)
	# segreto: un ramo sotto la terza lastra, si vede cadendo; si risale con due lastre
	_ramo(130.8, 134.4, -3.2)
	_segreto(Vector2(131.6, -3.2), "sotto_le_colonne", "valanga")
	_sabbia(136.4, -0.4, 5.5, 3.0, 2.6)
	_sabbia(140.4, 2.2, 5.5, 1.7, 2.6)
	_suolo(150, 168, 7, "sabbia", 38.0)
	_salvataggio(Vector2(152, 7))
	_albero(156.5, 7, 5.5, 1.0)
	_scena("corallo", 160, 7)
	# la salita: quattro lastre a scala, accese dal basso verso l'alto
	_cartello(156, "In salita, aspetta che si fonda la prima lastra e poi non fermarti.")
	_sabbia(161, 9.7, 7.5, 6.3, 3.6, false)
	_sabbia(165.2, 12.3, 7.5, 5.1, 3.6, false)
	_sabbia(161, 14.9, 7.5, 3.9, 3.6, false)
	_sabbia(165.2, 17.5, 7.5, 2.7, 3.6, false)
	# il pianoro: qui il temporale comincia a seguire Nives. Sotto, la camera del segreto
	_rett(168, -26, 184, 9, "sabbia")
	_rett(168, 9, 176, 11.8, "sabbia")
	_rett(168, 11.8, 184, 19.6, "sabbia")
	_fondo(176, 9, 183, 11.8, "sabbia", 0.42)
	_falsa(183, 9, 184, 11.8, "sabbia")
	_segreto(Vector2(178, 9), "parete_falsa", "eco")
	_salvataggio(Vector2(170, 19.6))
	_cartello(170, "Il temporale ti ha vista. Muoviti, o riparati sotto un tronco.")
	temporale.tratti.append(Vector2(171.5, 184) * U)
	_riparo(175.6, 179.6, 19.6)
	_istrice(181, 19.6, 177, 183.4)
	# la discesa
	_baratro(184, 212, FONDO)
	_ramo(186.4, 190.2, 17.2)
	_sabbia(194.6, 15.6, 6.0, 1.0)
	_ramo(198, 202.4, 14.4)
	_lucciole(Vector2(203.6, 15.4), Vector2(203.6, 19.0), 0.9)
	_sabbia(206.4, 12.8, 6.0, 3.0)
	_premio(Vector2(206.4, 15.6), "punti")
	# dal segreto si torna su con due lastre
	_ramo(184.2, 187.4, 8.6)
	_sabbia(191.6, 11.2, 5.5, 4.0, 2.6)
	_sabbia(187.4, 14.0, 5.5, 2.7, 2.6, false)
	_suolo(212, 226, 11.5, "sabbia", 40.0)
	_salvataggio(Vector2(214.5, 11.5))
	_tarantola(220, 11.5, 215, 225.5)


# --- Zona 3: il cuore del temporale -------------------------------------------------------------

func _zona3() -> void:
	_rampa(Vector2(226, 11.5), Vector2(234, 8), 12.0, "sabbia")
	_suolo(234, 281, 8, "sabbia", 40.0)
	_cartello(228, "Da qui i fulmini ti seguono. Corri da un riparo all'altro.")
	temporale.tratti.append(Vector2(231, 268) * U)
	_riparo(239, 243.5, 8)
	_istrice(249, 8, 245, 252)
	_riparo(253, 257.5, 8)
	_tarantola(262, 8, 258, 267)
	_scena("bobina", 236.6, 8)
	_scena("corallo", 247, 8)
	_cassa(Vector2(255.2, 10.6), "energia")
	# il passaggio basso: solo a sfera
	_rett(268.5, 9.4, 273.5, 20, "sabbia")
	_cartello(264, "Il passaggio è basso: raccogliti a sfera.")
	_salvataggio(Vector2(275.4, 8))
	# segreto: il fulmine spacca la roccia incrinata accanto all'albero
	_chiama(279.4, 8, [])
	_rett(281, -26, 298, 8, "sabbia")
	_rett(281, 10.9, 298, 12.2, "sabbia")
	_rett(287, 8, 298, 10.9, "sabbia")
	_rett(281, 8, 282, 10.9, "fragile_sabbia")
	_fondo(282, 8, 287, 10.9, "sabbia", 0.42)
	_segreto(Vector2(285.4, 8), "roccia_incrinata", "eco")
	_ramo(275.6, 278.4, 10.4)
	# la terrazza, allo scoperto
	temporale.tratti.append(Vector2(282, 298) * U)
	_riparo(287.4, 291, 12.2)
	_lucciole(Vector2(294.4, 13.2), Vector2(294.4, 16.8), 0.2)
	# l'ultimo vuoto
	_baratro(298, 314, FONDO)
	_sabbia(302, 12.6, 6.5, 5.0)
	_sabbia(306.6, 13.6, 6.5, 3.75)
	_ramo(309.8, 312.8, 14.6)
	_suolo(314, ARENA_X1, ARENA_Y, "sabbia", 44.0)
	_salvataggio(Vector2(316, ARENA_Y))
	# segreto: l'ultimo albero fonde la scala che porta al ramo sopra lo spiazzo
	_chiama(319, ARENA_Y, [_sabbia(323, 17.8, 0.0, 0.0, 7.0, false), _sabbia(326.8, 20.5, 0.0, 0.0, 7.0, false)])
	_ramo(320.6, 323.8, 23.2)
	_segreto(Vector2(321.6, 23.2), "ramo_dello_spiazzo", "rosa")


## Fuori dalla mappa: ci si arriva solo dal ceppo cavo della partenza.
func _tana() -> void:
	_rett(396, -14, 456, 0, "sabbia")
	_rett(396, 0, 412, 20, "sabbia")
	_rett(438, 0, 456, 20, "sabbia")
	_rett(412, 7, 438, 20, "sabbia")
	_fondo(412, 0, 438, 7, "sabbia", 0.42)
	_ceppo_cavo(415.2, 0, Vector2(-7.6, 0))
	_tarantola(428, 0, 420, 434)
	for q in [[419.0, 0], [424.5, 1], [431.0, 2], [435.0, 0]]:
		_radice(q[0], 7, q[1])
	_scena("corallo", 424, 0)
	_premio(Vector2(431, 1.0), "lente")
	_segreto(Vector2(436, 0), "tana_delle_radici", "rosa")


# --- Lo spiazzo e il boss -------------------------------------------------------------------------

func _arena() -> void:
	_rett(ARENA_X1, ARENA_Y - 40, ARENA_X1 + 12, ARENA_Y + 26, "sabbia")
	for x in [ARENA_X0 + 2.0, ARENA_X1 - 2.0]:
		var a := Folgoriti.Albero.new()
		a.solo_cima = true
		a.position = u(x, ARENA_Y)
		add_child(a)
		_alberi_arena.append(a)


func _inizia_boss() -> void:
	combattimento = true
	_cancello = _rett(ARENA_X0 - 1.0, ARENA_Y, ARENA_X0, ARENA_Y + 12, "sabbia")
	_vesti(_cancello, Vector2(1, 12), "sabbia")
	var quota := _cancello.position.y
	_cancello.position.y -= 13 * U
	create_tween().tween_property(_cancello, "position:y", quota, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Suoni.suona("schianto", -4.0)
	camera.limit_left = int((ARENA_X0 - 0.5) * U)
	camera.limit_right = int((ARENA_X1 + 0.5) * U)
	camera.limit_bottom = int(-(ARENA_Y - 2.4) * U)
	camera.limit_top = camera.limit_bottom - 360
	boss = Scorpione.new()
	boss.livello = self
	boss.alberi = _alberi_arena
	boss.x_sinistra = ARENA_X0 * U
	boss.x_destra = ARENA_X1 * U
	boss.suolo = u(0, ARENA_Y).y
	add_child(boss)
	boss.sconfitto.connect(_su_boss_sconfitto)
	hud.boss = boss
	hud.avviso(boss.nome_boss, 2.5)
	Suoni.musica("opilione")


func _azzera_arena() -> void:
	if not combattimento or vinto:
		return
	combattimento = false
	_riarmo = 1.0
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	hud.boss = null
	for a in _alberi_arena:
		a.richiamo = false
		a.queue_redraw()
	for gruppo in ["proiettile_nemico", "scorpione_prole"]:
		for n in get_tree().get_nodes_in_group(gruppo):
			n.queue_free()
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	camera.limit_top = int(limiti.position.y)
	camera.limit_bottom = int(limiti.end.y)
	Suoni.musica("")
	_zona = -1


func _su_boss_sconfitto() -> void:
	vinto = true
	hud.boss = null
	hud.avviso("Il temporale si allontana", 4.0)
	await get_tree().create_timer(1.5).timeout
	Partita.vinci()


# --- Andamento: zone, musica -------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var x := nives.global_position.x / U
	var z := 0
	for i in ZONE.size():
		if x >= ZONE[i][0]:
			z = i
	if x > 400.0:
		z = _zona  # nella tana il cartello della zona non cambia
	if z != _zona and not combattimento and not vinto:
		_zona = z
		hud.avviso("%d · %s" % [z + 1, ZONE[z][1]], 3.0)
		if Partita.in_gioco():
			Suoni.musica("temporale")
	sfondo.interno(clampf((x - 325.0) / 4.0, 0.0, 1.0) if x < 400.0 else 0.0)
	_riarmo -= delta
	var dentro := nives.global_position.y > -(ARENA_Y + 4.0) * U
	if _riarmo <= 0.0 and not combattimento and not vinto and dentro and x > ARENA_X0 + 1.2 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_boss()


# --- Costruttori del bosco ------------------------------------------------------------------------------

## Albero a punta. `periodo` 0: dorme finché non lo si colpisce tre volte.
func _albero(x: float, y: float, periodo := 0.0, scarto := 0.0) -> Node2D:
	var a := Folgoriti.Albero.new()
	a.periodo = periodo
	a.scarto = scarto
	a.position = u(x, y)
	add_child(a)
	return a


## Albero dormiente collegato alle cose che il suo fulmine accende.
func _chiama(x: float, y: float, cose: Array) -> Node2D:
	var a := _albero(x, y)
	a.collegati = cose
	return a


## Mucchio di sabbia da fondere: y è la quota della lastra. `sul_vuoto`: lo regge un tronco.
func _sabbia(x: float, y: float, periodo := 0.0, scarto := 0.0, dura := 3.0, sul_vuoto := true) -> Node2D:
	var s := Folgoriti.Sabbia.new()
	s.periodo = periodo
	s.scarto = scarto
	s.dura = dura
	s.gambo = (y - FONDO + 6.0) * U if sul_vuoto else 0.0
	s.position = u(x, y)
	add_child(s)
	return s


func _porta(x: float, y: float) -> Node2D:
	var p := Folgoriti.Porta.new()
	p.position = u(x, y)
	add_child(p)
	return p


## Tronco coricato su cui si cammina: regge sempre, si attraversa da sotto e ripara dai fulmini.
func _ramo(x0: float, x1: float, y: float) -> StaticBody2D:
	var c := StaticBody2D.new()
	c.position = u(x0, y)
	var w := (x1 - x0) * U
	var f := Folgoriti.forma(c, Vector2(w, 0.5 * U), Vector2(w * 0.5, 0.25 * U))
	f.one_way_collision = true
	f.one_way_collision_margin = 6.0
	_striscia(c, "ramo", Vector2(16, -4), Vector2(w - 28, 28))
	for p in [["ramo_sx", -6.0], ["ramo_dx", w - 14.0]]:
		var s := Sprite2D.new()
		s.texture = Folgoriti.tex(p[0])
		s.centered = false
		s.position = Vector2(p[1], -4)
		c.add_child(s)
	add_child(c)
	return c


## Riparo: un tronco coricato retto da due ceppi, dietro al percorso.
func _riparo(x0: float, x1: float, y: float) -> void:
	for x in [x0 + 0.6, x1 - 0.6]:
		var t := TextureRect.new()
		t.texture = Folgoriti.tex("tronco")
		t.stretch_mode = TextureRect.STRETCH_TILE
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.position = u(x, y + 3.5) + Vector2(-18, 8)
		t.size = Vector2(36, 3.5 * U - 8 - 44)
		t.modulate = Color(0.66, 0.58, 0.64)
		t.z_index = -2
		add_child(t)
		_scena("tronco_piede", x, y).modulate = Color(0.66, 0.58, 0.64)
	_ramo(x0, x1, y + 3.5)


## Oggetto di scena appoggiato al suolo, dietro a Nives.
func _scena(nome: String, x: float, y: float, specchia := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Folgoriti.tex(nome)
	s.centered = false
	s.flip_h = specchia
	s.position = u(x, y) + Vector2(-s.texture.get_width() * 0.5, -s.texture.get_height() + 3.0)
	s.z_index = -2
	add_child(s)
	return s


## Radice che pende da una volta a quota y.
func _radice(x: float, y: float, quale: int) -> void:
	var s := Sprite2D.new()
	s.texture = Folgoriti.tex("radice_%d" % quale)
	s.centered = false
	s.position = u(x, y) + Vector2(-s.texture.get_width() * 0.5, -4)
	s.z_index = -2
	add_child(s)


## Ceppo cavo: galleria in cui si entra rotolando.
func _ceppo_cavo(x: float, y: float, arrivo: Vector2) -> void:
	_scena("ceppo", x, y)
	var p := _passaggio(Vector2(x, y), arrivo)
	p.self_modulate.a = 0.0  # l'arco di roccia non si disegna: c'è il ceppo


func _istrice(x: float, y: float, x0: float, x1: float) -> Node2D:
	return _creatura("istrice", Vector2(x, y), {"x_min": x0 * U, "x_max": x1 * U})


func _tarantola(x: float, y: float, x0: float, x1: float) -> Node2D:
	return _creatura("tarantola", Vector2(x, y), {"x_min": x0 * U, "x_max": x1 * U})


func _lucciole(a: Vector2, b: Vector2, scarto: float) -> Array:
	var l1 := _creatura("lucciola", a, {"guida": true, "scarto": scarto})
	var l2 := _creatura("lucciola", b)
	l1.compagna = l2
	l2.compagna = l1
	return [l1, l2]


func _creatura(specie: String, pos: Vector2, opzioni := {}) -> Node2D:
	var c := CreaturaFolgoriti.new()
	c.specie = specie
	for k in opzioni:
		c.set(k, opzioni[k])
	c.position = u(pos.x, pos.y)
	add_child(c)
	return c


# --- Terreno: le tavole delle folgoriti -------------------------------------------------------------------------
# I blocchi nascono coi costruttori comuni; a livello costruito prendono i terreni ritagliati
# (assets/vetro2/scena): riempimento scuro, una fila di sabbia rossa con le vene di folgorite sotto la
# cima, la cima di sabbia che sporge, i fianchi di sassi dove il blocco è scoperto, l'orlo sotto le volte.
# Le collisioni non cambiano. Stesso metodo del livello 2 della grotta.

func _blocco(centro: Vector2, misura: Vector2, tipo := "sabbia", angolo := 0.0) -> StaticBody2D:
	var corpo := super._blocco(centro, misura, tipo, angolo)
	corpo.set_meta("angolo", angolo)
	_blocchi.append([corpo, misura, tipo])
	return corpo


func _falsa(x0: float, y0: float, x1: float, y1: float, tipo := "sabbia") -> StaticBody2D:
	var b := super._falsa(x0, y0, x1, y1, tipo)
	b.z_index = 1
	return b


func _rifinisci_blocchi() -> void:
	for b in _blocchi:
		if is_instance_valid(b[0]):
			_vesti(b[0], b[1], b[2])


func _fondo(x0: float, y0: float, x1: float, y1: float, tipo := "sabbia", scuro := 0.45) -> Polygon2D:
	var poli := super._fondo(x0, y0, x1, y1, tipo, scuro)
	_riempi(poli, poli.position)
	poli.color = Color(scuro, scuro * 0.92, scuro * 1.05)
	return poli


func _riempi(poli: Polygon2D, scarto: Vector2) -> void:
	poli.material = null
	poli.texture = Folgoriti.tex("pieno")
	poli.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	poli.texture_offset = scarto


func _rampa(da: Vector2, a: Vector2, spessore := 12.0, tipo := "sabbia") -> void:
	super._rampa(da, a, spessore, tipo)
	var sotto: Polygon2D = get_child(get_child_count() - 1)
	_riempi(sotto, Vector2.ZERO)
	sotto.color = Color(0.92, 0.88, 0.94)


## Una striscia che ripete la sua immagine e si ferma dove finisce il riquadro.
static func _striscia(padre: Node, nome: String, pos: Vector2, misura: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Folgoriti.tex(nome)
	r.stretch_mode = TextureRect.STRETCH_TILE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = pos
	r.size = misura
	padre.add_child(r)
	return r


## Il punto (pixel, del livello) sta dentro un altro blocco dritto?
func _coperto(p: Vector2, tranne: Node2D) -> bool:
	for b in _blocchi:
		if b[0] == tranne or not is_instance_valid(b[0]) or b[0].is_in_group("falsa") or b[2].begins_with("fragile"):
			continue
		var m: Vector2 = b[1] * U * 0.5
		var q: Vector2 = (p - b[0].position).rotated(-b[0].rotation)
		if absf(q.x) <= m.x and absf(q.y) <= m.y:
			return true
	return false


func _vesti(corpo: StaticBody2D, misura: Vector2, tipo: String) -> void:
	var poli: Polygon2D = corpo.get_child(1)
	var w := misura.x * U
	var h := misura.y * U
	var m := Vector2(w, h) * 0.5
	poli.material = null
	if tipo.begins_with("fragile"):
		poli.color = Color(1, 1, 1, 0)
		_striscia(poli, "fragile_1", -m, Vector2(w, h))
		return
	_riempi(poli, corpo.position)
	# il riempimento scurisce in profondità: l'occhio resta sulla cima, dove si cammina
	var fondo := clampf(h / (9.0 * U), 0.0, 1.0)
	var chiaro := Color(0.95, 0.88, 0.95)
	var scuro := chiaro.lerp(Color(0.3, 0.27, 0.34), fondo)
	var a_meta := minf(h, 9.0 * U)
	poli.polygon = PackedVector2Array([Vector2(-m.x, -m.y), Vector2(m.x, -m.y), Vector2(m.x, -m.y + a_meta), Vector2(m.x, m.y), Vector2(-m.x, m.y), Vector2(-m.x, -m.y + a_meta)])
	poli.vertex_colors = PackedColorArray([chiaro, chiaro, scuro, scuro, scuro, scuro])
	poli.polygons = [PackedInt32Array([0, 1, 2, 5]), PackedInt32Array([5, 2, 3, 4])]
	var dritto := corpo.rotation == 0.0
	var libero_sx := dritto and not _coperto(corpo.position + Vector2(-m.x - 4, -m.y + 6), corpo)
	var libero_dx := dritto and not _coperto(corpo.position + Vector2(m.x + 4, -m.y + 6), corpo)
	var cima_libera := not dritto or not _coperto(corpo.position + Vector2(0, -m.y - 4), corpo)
	# una rampa continua un po' sotto terra dal lato più basso (sta dietro al blocco vicino): così
	# all'attacco col piano non resta un cuneo buio
	var sx := 0.0
	var dx := 0.0
	if corpo.rotation > 0.0:
		dx = 44.0
	elif corpo.rotation < 0.0:
		sx = 44.0
	if cima_libera and h > 40.0:
		_striscia(poli, "vene", Vector2(-m.x - sx, -m.y + 18), Vector2(w + sx + dx, minf(48.0, h - 18))).modulate = Color(0.82, 0.72, 0.76)
	# fianchi, fin dove sono scoperti
	for lato in [[libero_sx, -1.0, "lato_sx"], [libero_dx, 1.0, "lato_dx"]]:
		if not lato[0]:
			continue
		var fino := 0.0
		while fino < h and not _coperto(corpo.position + Vector2(lato[1] * (m.x + 4), -m.y + fino + 6), corpo):
			fino += 10.0
		fino = minf(fino, h)
		_striscia(poli, lato[2], Vector2(-m.x - 4 if lato[1] < 0.0 else m.x - 18, -m.y), Vector2(22, fino))
	# sotto: un orlo di sassi e gocce di vetro
	if dritto and not _coperto(corpo.position + Vector2(0, m.y + 4), corpo) and h < 16.0 * U:
		_striscia(poli, "orlo", Vector2(-m.x, m.y - 17), Vector2(w, 27))
	if cima_libera:
		_striscia(poli, "cima", Vector2(-m.x - sx, -m.y - 4), Vector2(w + sx + dx, 26))
		if libero_sx and w > 90.0:
			_striscia(poli, "cima_sx", Vector2(-m.x - 5, -m.y - 3), Vector2(24, 30))
		if libero_dx and w > 90.0:
			_striscia(poli, "cima_dx", Vector2(m.x - 19, -m.y - 3), Vector2(24, 30))


## Granelli portati dal vento secco, scuri e veloci.
func _vento() -> void:
	super._vento()
	var v: CPUParticles2D = get_child(get_child_count() - 1).get_child(0)
	v.amount = 40
	v.color = Color(0.86, 0.66, 0.56, 0.4)


## Cielo di tempesta che lampeggia piano coi fulmini, bosco di folgoriti velato, radici in primo piano;
## nell'arena il quadro dello spiazzo.
class SfondoTemporale extends Sfondo:
	const DIR := "res://assets/vetro2/fondali/"
	var _luce := 0.0

	func _ready() -> void:
		super._ready()
		add_to_group("cielo_dei_fulmini")
		get_child(0).get_child(0).visible = false
		_sostituisci(0, "tempesta", 0.05, 0.0, 0.0)
		_sostituisci(1, "folgoriti", 0.25, 0.05, 28.0)
		_piani[2][0].visible = false
		_sostituisci(3, "primo_piano", 1.25, 0.0, 292.0)
		_quadro(_interno.get_child(0), "arena")
		_tinte()

	## Un fulmine vicino schiarisce il cielo per un attimo (senza abbagliare).
	func bagliore() -> void:
		_luce = 1.0

	func _process(delta: float) -> void:
		super._process(delta)
		if _luce > 0.0:
			_luce = maxf(_luce - delta * 3.5, 0.0)
			_tinte()

	func _tinte() -> void:
		var k := _luce * 0.35
		_piani[0][0].modulate = Color(0.8, 0.76, 0.82).lerp(Color(1.25, 1.12, 1.05), k)
		# velato e scuro: non deve sembrare terreno su cui camminare
		_piani[1][0].modulate = Color(0.44, 0.36, 0.45).lerp(Color(0.8, 0.66, 0.66), k)
		_piani[3][0].modulate = Color(0.6, 0.55, 0.62)
		_interno.get_child(0).self_modulate = Color(0.82, 0.78, 0.84).lerp(Color(1.15, 1.05, 1.0), k)

	func _quadro(sp: AnimatedSprite2D, nome: String) -> void:
		var sf := SpriteFrames.new()
		sf.add_frame("default", load(DIR + nome + ".png"))
		sp.sprite_frames = sf
		sp.play("default")

	func _sostituisci(i: int, nome: String, fx: float, fy: float, quota: float) -> void:
		var nodo: Node2D = _piani[i][0]
		var sp: Sprite2D = nodo.get_child(0)
		var tex: Texture2D = load(DIR + nome + ".png")
		sp.texture = tex
		sp.region_rect = Rect2(0, 0, tex.get_width() * 3, tex.get_height())
		nodo.modulate = Color.WHITE
		_fondo_piano(nodo, tex)
		_piani[i] = [nodo, fx, fy, float(tex.get_width()), quota]
