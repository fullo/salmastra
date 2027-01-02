extends LivelloBase
## Bioma B (la montagna), livello 2: «Le Teleferiche». Impianti minerari abbandonati in quota.
## Tre zone e la stazione di vetta con il boss intermedio:
##   1. La stazione di valle  (x -14..137)  salite, il primo pilone da scalare, la prima cabina sopra
##                                           il burrone, la discesa ripida: a sfera si prende lo
##                                           slancio per il salto lungo in fondo
##   2. Le funi sospese       (x 137..262)  cabina, pinnacolo col pilone, benne che si rovesciano
##                                           sotto i manutentori, il pianale lungo nel vento
##   3. Le creste del vento   (x 262..392)  raffiche contro, guglie, la seconda discesa col salto
##                                           lungo, l'ultimo pilone fino alla terrazza di vetta
## Poi la stazione di vetta (x 396..422) con la Cabina Madre, a una sola fase.
## Le raffiche (Teleferica.Raffiche) soffiano a cicli: le maniche a vento le annunciano.
## Grafica dalle tavole di Francesco (assets/b_2_monte, ritagliate da tools/ritaglia_monte2.py).
## Prove: tests/prova_b_livello2.gd, tests/prova_b_boss2.gd; partita dimostrativa tests/video_b2.gd.

const CabinaMadre := preload("res://scripts/cabina_madre.gd")
const CreaturaMonte2 := preload("res://scripts/creatura_monte2.gd")

const ARENA_X0 := 396.0
const ARENA_X1 := 422.0
const ARENA_Y := 13.0

const ZONE := [
	[-100.0, "La stazione di valle"],
	[137.0, "Le funi sospese"],
	[262.0, "Le creste del vento"],
]

var nome_livello := "Le Teleferiche"
var titolo_vittoria := "LA STAZIONE DI VETTA È LIBERA"
var _zona := -1
var boss: Node2D
var combattimento := false
var vinto := false
var raffiche: Teleferica.Raffiche
var vagoni: Array = []
var _cancello: StaticBody2D
var _riarmo := 0.0


func _costruisci() -> void:
	partenza = Vector2(-7, 0)
	tratto_cartelli = 20.0
	limiti = Rect2(-14 * U, -100000, 200000, 200000)
	raffiche = Teleferica.Raffiche.new()
	add_child(raffiche)
	_zona1()
	_zona2()
	_zona3()
	_arena()
	_vesti_tutto()
	_lanterne()
	_segreti_della_ripartenza()


## Ciò che si apre solo ricominciando con le armi trovate più avanti (docs/gameplay/ripartenza.md).
func _segreti_della_ripartenza() -> void:
	_grata(Vector2(148, 4), "r_grata_della_stazione", "roccia", Vector2(2.4, 1.7))
	_trave_di_forca(180, 185.4, 9.7)
	_argano("cabina", Vector2(178.1, 5.8), Vector2(185.4, -1.2), Vector2(185.4, 5.8), Vector2(185.4, 9.7), "r_cabina_in_piu", null, [Vector2(180, 9.7)])
	_per_chi_riparte(_scala_d_eco(Vector2(353, -0.4), "r_scala_del_pilone", "relitto", "eco", -1.0))


## Lanterne segrete (docs/gameplay/lanterne-segrete.md): le accende solo la Torcia e sono tutte facoltative.
func _lanterne() -> void:
	_lanterna(Vector2(34.5, 9.6), "lanterna_rilievo", "rosa")
	_lanterna_nel_blocco(Vector2(-11.25, 6), "lanterna_partenza", "dischi", "fragile_roccia")  # alle spalle della partenza
	_lanterna(Vector2(63.5, 21.2), "lanterna_stazione", "energia")  # in alto, fuori portata
	var y := _quota_fine_discesa()
	_lanterna_mostri(Vector2(350.5, y + 4.6), [[_montanaro, "gracchio", Vector2(354, y + 4.5), {"quota_volo": 0.0}],
		[_montanaro, "gracchio", Vector2(346.5, y + 5.0), {"quota_volo": 0.0}]], "lampo")


func _crea_sfondo() -> Node:
	return SfondoMonte.new()


func _dopo_nives() -> void:
	nives.limite_caduta = 40.0 * U
	Partita.vita_persa.connect(_azzera_arena)
	Partita.fine_partita.connect(_azzera_arena)


func inizio() -> void:
	_zona = -1


# --- Materiali: le tavole di roccia di Francesco ---------------------------------------------
# I blocchi nascono col materiale dello shader comune (tinto di grigio violaceo, resta per ciò che
# non si veste); a livello costruito prendono i terreni ritagliati da tools/ritaglia_monte2.py
# (assets/b_2_monte/scena): riempimento ripetuto in due varianti, cima con la neve che sporge, lati
# sbriciolati dove il blocco è scoperto, qualche decoro sopra. Le collisioni non cambiano.
# Stesso metodo del livello 2 del bioma A (livello2.gd).

const DECORI := [0, 1, 1, 2, 3, 3, 4, 5, 6, 7, 8, 8]
var _blocchi: Array = []  # [corpo, misura in unità, tipo]


func _materiale(tipo: String, mezza: float, crosta := true) -> ShaderMaterial:
	var nuovo := not _materiali.has("%s_%d_%s" % [tipo, int(mezza), crosta])
	var mat := super._materiale(tipo, mezza, crosta)
	if nuovo and tipo in ["roccia", "fragile_roccia"]:
		mat.set_shader_parameter("col_chiaro", Color(0.62, 0.55, 0.66))
		mat.set_shader_parameter("col_medio", Color(0.47, 0.4, 0.52))
		mat.set_shader_parameter("col_scuro", Color(0.31, 0.25, 0.35))
		mat.set_shader_parameter("col_crepa", Color(0.14, 0.1, 0.16))
		mat.set_shader_parameter("col_sale_ombra", Color(0.72, 0.7, 0.84))
		mat.set_shader_parameter("cella", 0.7)
		if tipo == "fragile_roccia":
			mat.set_shader_parameter("crepe", 1.0)
			mat.set_shader_parameter("col_chiaro", Color(0.56, 0.5, 0.6))
	return mat


func _blocco(centro: Vector2, misura: Vector2, tipo := "roccia", angolo := 0.0) -> StaticBody2D:
	var corpo := super._blocco(centro, misura, tipo, angolo)
	_blocchi.append([corpo, misura, tipo])
	return corpo


## Niente massi né margini dello shader: i blocchi hanno i loro bordi (vedi _vesti).
func _rifinisci_blocchi() -> void:
	pass


func _riempimento(tipo: String, x: float) -> String:
	var m := "fragile" if tipo.begins_with("fragile") else "roccia"
	return m + ("_a" if posmod(int(x / (7.0 * U)), 2) == 0 else "_b")


func _fondo(x0: float, y0: float, x1: float, y1: float, tipo := "roccia", scuro := 0.42) -> Polygon2D:
	var poli := super._fondo(x0, y0, x1, y1, tipo, scuro)
	poli.material = null
	poli.texture = Teleferica.tex(_riempimento(tipo, poli.position.x))
	poli.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	poli.texture_offset = poli.position
	var k := clampf(scuro * 1.25, 0.0, 1.0)
	poli.color = Color(k, k * 0.92, k * 1.05)
	return poli


## Sotto la rampa, la stessa roccia del blocco (lo shader comune la disegnerebbe a celle).
func _rampa(da: Vector2, a: Vector2, spessore := 12.0, tipo := "roccia") -> void:
	super._rampa(da, a, spessore, tipo)
	var sotto: Polygon2D = get_child(get_child_count() - 1)
	sotto.material = null
	sotto.texture = Teleferica.tex(_riempimento(tipo, sotto.polygon[0].x))
	sotto.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	sotto.color = Color(0.86, 0.82, 0.88)


func _vesti_tutto() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	for b in _blocchi:
		if is_instance_valid(b[0]):
			_vesti(b[0], b[1], b[2], rng)


## Una striscia che ripete la sua immagine.
static func striscia(padre: Node, tex: Texture2D, pos: Vector2, misura: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_TILE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.position = pos
	r.size = misura
	padre.add_child(r)
	return r


## Quanto del lato del blocco resta scoperto in alto (pixel): i blocchi vicini lo coprono.
func _scoperto(corpo: StaticBody2D, misura: Vector2, verso: float) -> float:
	var bordo := corpo.position.x + verso * misura.x * U * 0.5
	var cima := corpo.position.y - misura.y * U * 0.5
	var fondo := corpo.position.y + misura.y * U * 0.5
	var coperto := fondo
	for b in _blocchi:
		var c: StaticBody2D = b[0]
		if c == corpo or not is_instance_valid(c) or c.rotation != 0.0 or b[1].y < 0.6:
			continue
		var m: Vector2 = b[1] * U * 0.5
		if bordo < c.position.x - m.x - 2.0 or bordo > c.position.x + m.x + 2.0:
			continue
		var ccima := c.position.y - m.y
		if ccima > fondo or c.position.y + m.y < cima:
			continue
		coperto = minf(coperto, maxf(ccima, cima))
	return coperto - cima


func _vesti(corpo: StaticBody2D, misura: Vector2, tipo: String, rng: RandomNumberGenerator) -> void:
	if corpo.get_child_count() < 2 or not (corpo.get_child(1) is Polygon2D):
		return
	var poli: Polygon2D = corpo.get_child(1)
	var forma: CollisionShape2D = corpo.get_child(0)
	var w := misura.x * U
	var h := misura.y * U
	var mezzo := Vector2(w, h) * 0.5
	poli.material = null
	# traverse dei piloni e passerelle: la trave di ferro
	if h <= 0.6 * U + 0.1 and (tipo == "relitto" or forma.one_way_collision):
		poli.color = Color(1, 1, 1, 0)
		var t := Teleferica.tex("trave" if w < 5.0 * U else "passerella")
		striscia(poli, t, Vector2(-mezzo.x - 2.0, -mezzo.y - 2.0), Vector2(w + 4.0, t.get_height()))
		return
	poli.texture = Teleferica.tex(_riempimento(tipo, corpo.position.x))
	poli.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	poli.texture_offset = corpo.position
	var fragile := tipo.begins_with("fragile")
	var sx := 0.0
	var dx := 0.0
	var lato_sx := Teleferica.tex("roccia_sx")
	var lato_dx := Teleferica.tex("roccia_dx")
	var alto_lato := float(lato_sx.get_height())
	if corpo.rotation == 0.0 and h > 0.6 * U:
		sx = minf(_scoperto(corpo, misura, -1.0), alto_lato - 4.0)
		dx = minf(_scoperto(corpo, misura, 1.0), alto_lato - 4.0)
	var dentro := 14.0
	var p := PackedVector2Array()
	var colori := PackedColorArray()
	var scuro := Color(0.56, 0.52, 0.6)
	var a_fondo := scuro if h > 6.0 * U else Color(1, 1, 1).lerp(scuro, h / (6.0 * U))
	p.append(Vector2(-mezzo.x + (dentro if sx > 6.0 else 0.0), -mezzo.y))
	p.append(Vector2(mezzo.x - (dentro if dx > 6.0 else 0.0), -mezzo.y))
	if dx > 6.0:
		p.append(Vector2(mezzo.x - dentro, -mezzo.y + dx))
		p.append(Vector2(mezzo.x, -mezzo.y + dx))
	p.append(Vector2(mezzo.x, mezzo.y))
	p.append(Vector2(-mezzo.x, mezzo.y))
	if sx > 6.0:
		p.append(Vector2(-mezzo.x, -mezzo.y + sx))
		p.append(Vector2(-mezzo.x + dentro, -mezzo.y + sx))
	for v in p:
		colori.append(Color(1, 1, 1).lerp(a_fondo, clampf((v.y + mezzo.y) / maxf(h, 1.0), 0.0, 1.0)))
	poli.polygon = p
	poli.vertex_colors = colori
	# cima: roccia con la neve che sporge di qualche pixel
	var cima := Teleferica.tex("roccia_cima_" + ["a", "b", "c"][rng.randi() % 3])
	var su := 5.0
	var c := striscia(poli, cima, Vector2(-mezzo.x - 3.0, -mezzo.y - su), Vector2(w + 6.0, cima.get_height()))
	if fragile:
		c.modulate = Color(0.9, 0.86, 0.9)
	if sx > 6.0:
		var r := striscia(poli, lato_sx, Vector2(-mezzo.x - 5.0, -mezzo.y - su * 0.5), Vector2(lato_sx.get_width(), sx + su))
		r.stretch_mode = TextureRect.STRETCH_KEEP
		r.clip_contents = true
	if dx > 6.0:
		var r := striscia(poli, lato_dx, Vector2(mezzo.x + 5.0 - lato_dx.get_width(), -mezzo.y - su * 0.5), Vector2(lato_dx.get_width(), dx + su))
		r.stretch_mode = TextureRect.STRETCH_KEEP
		r.clip_contents = true
	# qualche decoro sopra, dietro a Nives e ai nemici
	if corpo.rotation == 0.0 and w >= 3.0 * U and not fragile:
		var n := int(w / (7.0 * U)) + (1 if rng.randf() < 0.4 else 0)
		for i in n:
			var d := Sprite2D.new()
			d.texture = Teleferica.tex("decoro_%02d" % DECORI[rng.randi() % DECORI.size()])
			d.centered = false
			d.flip_h = rng.randf() < 0.5
			var x := rng.randf_range(-mezzo.x + 10.0, mezzo.x - 10.0 - d.texture.get_width())
			d.position = Vector2(x, -mezzo.y - d.texture.get_height() + 3.0)
			d.z_index = -1
			poli.add_child(d)


## Polvere di sale portata dal vento, più rada e chiara della sabbia del bioma A.
func _vento() -> void:
	var strato := CanvasLayer.new()
	strato.layer = 3
	add_child(strato)
	var v := CPUParticles2D.new()
	v.position = Vector2(700, 180)
	v.amount = 40
	v.lifetime = 1.6
	v.preprocess = 1.6
	v.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	v.emission_rect_extents = Vector2(40, 190)
	v.direction = Vector2(-1, 0.1)
	v.spread = 6.0
	v.gravity = Vector2.ZERO
	v.initial_velocity_min = 300.0
	v.initial_velocity_max = 480.0
	v.scale_amount_min = 1.0
	v.scale_amount_max = 2.0
	v.color = Color(0.92, 0.9, 1.0, 0.45)
	v.color_ramp = Cicli.dissolvenza()
	strato.add_child(v)


# --- Costruttori delle teleferiche ----------------------------------------------------

## Una fune da `da` ad `a` (unità) con la freccia `sag` (unità) al centro.
## Ogni fune va da un sostegno a un altro: `capi` sono le loro x, e fuori da lì non si disegna (se no finisce nel vuoto).
func _fune(da: Vector2, a: Vector2, sag := 1.2, doppia := true, capi := Vector2(-INF, INF)) -> Dictionary:
	var f := Teleferica.Fune.new()
	f.a = u(da.x, da.y)
	f.b = u(a.x, a.y)
	f.sag = sag * U
	f.doppia = doppia
	f.capi = capi * U
	add_child(f)
	return {"a": f.a, "b": f.b, "sag": f.sag}


## Quota (unità) della fune sopra la x data.
func _quota_fune(f: Dictionary, x: float) -> float:
	return -Teleferica.punto(f["a"], f["b"], f["sag"], Teleferica.t_di_x(f["a"], f["b"], x * U)).y / U


## Pilone di sostegno, che non si scala: in testa ha i rulli all'altezza della fune. Va creato dopo la fune, che gli passa dietro.
func _sostegno(f: Dictionary, x: float, y: float) -> void:
	_pilone(x, y, _quota_fune(f, x) - y + 0.55, [])


## Quota (unità) del tetto di un vagone appeso alla fune quando sta sopra la x data.
func _tetto(f: Dictionary, x: float, stile := "cabina") -> float:
	var t := Teleferica.t_di_x(f["a"], f["b"], x * U)
	var p := Teleferica.punto(f["a"], f["b"], f["sag"], t)
	return -(p.y + Teleferica.APPESO[stile] * U) / U


## Vagone che va e viene sulla fune fra x0 e x1 (unità).
func _vagone(f: Dictionary, stile: String, x0: float, x1: float, opzioni := {}) -> Teleferica.Vagone:
	var v := Teleferica.Vagone.new()
	v.a = f["a"]
	v.b = f["b"]
	v.sag = f["sag"]
	v.stile = stile
	v.t0 = Teleferica.t_di_x(f["a"], f["b"], x0 * U)
	v.t1 = Teleferica.t_di_x(f["a"], f["b"], x1 * U)
	for k in opzioni:
		v.set(k, opzioni[k])
	add_child(v)
	vagoni.append(v)
	return v


## Pilone a traliccio dalla base (x, y) alto `alto`: le traverse (quote sopra la base) sono
## piattaforme che si passano da sotto, per salire saltando.
func _pilone(x: float, y: float, alto: float, traverse: Array, larghe := 3.0, rulli := []) -> void:
	var p := Teleferica.Pilone.new()
	p.position = u(x, y)
	p.alto = alto
	p.traverse = traverse
	p.rulli = rulli
	add_child(p)
	for q in traverse:
		var w := larghe * 0.5
		_piattaforma(x - w, x + w, y + float(q), "relitto")


## Contrappeso chiodato che cade sul passaggio a intervalli (alto: unità sopra il suolo).
func _maglio(x: float, y: float, alto: float, scarto: float) -> void:
	var m := Teleferica.Maglio.new()
	m.position = u(x, y)
	m.alto = alto
	m.scarto = scarto
	add_child(m)


func _passerella(x: float, y: float) -> void:
	var p := Teleferica.Passerella.new()
	p.position = u(x, y)
	add_child(p)


## Oggetto di scena dalla tavola in più, appoggiato al suolo, dietro a Nives.
func _oggetto(nome: String, x: float, y: float) -> void:
	var sp := Sprite2D.new()
	sp.texture = Teleferica.tex(nome)
	sp.centered = false
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.position = u(x, y) + Vector2(-sp.texture.get_width() * 0.5, -sp.texture.get_height() + 2.0)
	sp.z_index = -1
	add_child(sp)


func _manica(x: float, y: float) -> void:
	var m := Teleferica.Manica.new()
	m.position = u(x, y)
	add_child(m)


func _raffiche(x0: float, x1: float, verso := -1.0) -> void:
	raffiche.tratti.append([x0 * U, x1 * U, verso])


func _creatura(specie: String, pos: Vector2, opzioni := {}) -> Node2D:
	var c := CreaturaMonte2.new()
	c.specie = specie
	for k in opzioni:
		c.set(k, opzioni[k])
	c.position = u(pos.x, pos.y)
	add_child(c)
	return c


## Manutentore sulla fune `f`, fra x0 e x1 (unità).
func _manutentore(f: Dictionary, x: float, x0: float, x1: float) -> Node2D:
	return _creatura("manutentore", Vector2(x, 0), {"fune_a": f["a"], "fune_b": f["b"], "fune_sag": f["sag"],
		"t_min": Teleferica.t_di_x(f["a"], f["b"], x0 * U), "t_max": Teleferica.t_di_x(f["a"], f["b"], x1 * U)})


func _rocchetto(x: float, y: float, x0: float, x1: float) -> Node2D:
	return _creatura("rocchetto", Vector2(x, y), {"x_min": x0 * U, "x_max": x1 * U})


## Gracchio dei sassi e Riccio di pietra: i nemici comuni del bioma (scripts/montagna).
## Il gracchio vola alla quota data (pos è già la quota di volo).
func _gracchio(pos: Vector2) -> Node2D:
	return _montanaro("gracchio", pos, {"quota_volo": 0.0})


func _riccio(pos: Vector2, raggio := 3.0) -> Node2D:
	return _montanaro("riccio", pos, {"raggio_pascolo": raggio})


## Nicchia nascosta dietro una parete di roccia incrinata (si apre con colpi, mina o colpo a terra).
## Il pavimento è a quota y, la nicchia va da x0 a x1, la parete incrinata sta dal lato `lato`.
func _nicchia(x0: float, x1: float, y: float, id: String, premio: String, lato := -1.0) -> void:
	_rett(x0, y + 2.6, x1, y + 3.6, "roccia")
	if lato < 0.0:
		_rett(x0, y, x0 + 1, y + 2.6, "fragile_roccia")
		_rett(x1 - 1, y, x1, y + 2.6, "roccia")
	else:
		_rett(x0, y, x0 + 1, y + 2.6, "roccia")
		_rett(x1 - 1, y, x1, y + 2.6, "fragile_roccia")
	_fondo(x0 + 1, y, x1 - 1, y + 2.6, "roccia", 0.35)
	_segreto(Vector2((x0 + x1) * 0.5, y), id, premio)


# --- Zona 1: la stazione di valle --------------------------------------------------------

var fune1: Dictionary

func _zona1() -> void:
	_rett(-20, -12, -12, 26, "roccia")
	_suolo(-14, 16, 0, "roccia")
	_oggetto("cancello_lucchetto", 1.5, 0)
	_salvataggio(Vector2(-3, 0))
	_officina(Vector2(5, 0), true)
	_cartello(-6, "La teleferica della miniera sale fino alla vetta. Le funi reggono ancora: le cabine vanno e vengono.")
	# segreto: la biglietteria murata, nel fianco del primo rilievo
	_rocchetto(10, 0, 4, 15)
	_rampa(Vector2(16, 0), Vector2(26, 5), 12.0, "roccia")
	_suolo(26, 44, 5, "roccia")
	_gracchio(Vector2(32, 9))
	_cassa(Vector2(38.5, 7.6), "rosa")
	_maglio(29.5, 5, 4.0, 0.0)
	# il primo pilone: si sale di traversa in traversa fino al terrazzo della stazione
	_pilone(42, 5, 13.0, [2.4, 4.8, 7.2, 9.6, 12.0])
	_cartello(36, "Il pilone si scala saltando di traversa in traversa.")
	_rett(44.5, 5, 47, 15, "roccia")
	# la stazione: a metà una passerella di assi che si spezza poco dopo che ci si sale
	_suolo(44.5, 53.6, 15, "roccia", 10.0)
	_suolo(56.8, 66, 15, "roccia", 10.0)
	_baratro(53.6, 56.8, 0)
	_passerella(55.2, 15)
	# segreto: dalla testa del pilone, a sinistra, uno spuntone con lo scrigno di un manutentore
	_rett(33, 16.8, 37.5, 17.8, "roccia")
	_segreto(Vector2(34.5, 17.8), "spuntone_del_pilone", "dischi")
	_premio(Vector2(36.3, 18.6), "punti")
	_salvataggio(Vector2(50, 15))
	_manica(61.5, 15)
	_raffiche(50, 61, -1.0)  # sul bordo da cui si sale in cabina non soffia
	# la prima cabina sopra il burrone, fino alla piattaforma di monte
	fune1 = _fune(Vector2(58, 18.5), Vector2(104, 22.5), 1.6, true, Vector2(58.6, 103.5))
	_fune(Vector2(42, 17.4), Vector2(58.6, _quota_fune(fune1, 58.6)), 0.3)  # fra il pilone da scalare e la stazione
	_sostegno(fune1, 58.6, 15)
	var arrivo := _tetto(fune1, 95.0)
	_vagone(fune1, "cabina", 67.4, 93.4, {"periodo": 10.0, "sosta": 1.6})
	_cartello(60, "Sali sul tetto della cabina quando arriva al bordo.")
	_baratro(66, 94.5, -14)
	_rett(66, -26, 67, 15, "roccia")
	_gracchio(Vector2(80, 24))
	# la piattaforma di monte e la discesa ripida
	_rett(94.6, -26, 96, arrivo, "roccia")
	_suolo(94.6, 110, arrivo, "roccia", arrivo + 26.0)
	_sostegno(fune1, 103.5, arrivo)
	_salvataggio(Vector2(99, arrivo))
	_cartello(100, "La discesa è ripida. Raccolta a sfera prendi slancio e, in fondo, salta: il burrone è largo.")
	_rampa(Vector2(110, arrivo), Vector2(124, arrivo - 14.0), 12.0, "roccia")
	_rett(110, -26, 129, arrivo - 14.0, "roccia")
	# in fondo un ripiano per staccare il salto; il burrone (quasi 9 unità, l'altra sponda più
	# bassa) si passa con lo slancio della sfera (o, in piedi, solo col balzo al momento giusto)
	_baratro(129.2, 138, -14)


# --- Zona 2: le funi sospese ---------------------------------------------------------------

func _zona2() -> void:
	# la stazione è una lastra sopra una stanza nascosta (il capanno degli attrezzi):
	# ci si entra rotolando nella galleria in fondo alla stazione
	_suolo(137.8, 154, 4, "roccia", 2.6)
	_rett(137.8, -26, 154, -2.2, "roccia")
	_rett(137.8, -2.2, 138.8, 1.4, "roccia")
	_rett(144.6, -2.2, 154, 1.4, "roccia")
	_nicchia(138.8, 144.6, -2.2, "capanno_degli_attrezzi", "rosa", -1.0)
	_salvataggio(Vector2(143, 4))
	# l'imboccatura sta su una mensola: chi passa rotolando sulla stazione non ci entra per sbaglio
	_piattaforma(150.8, 153.6, 6.4, "relitto")
	_passaggio(Vector2(152.4, 6.4), Vector2(143.4, -2.2))
	_passaggio(Vector2(140.6, -2.2), Vector2(148.4, 4))
	_manica(150, 4)
	_cartello(146, "Le funi sospese. Sotto c'è solo il vuoto: le benne reggono poco, non fermarti.")
	_baratro(154.2, 262, -16)
	# la cabina fino al primo pinnacolo
	var f2 := _fune(Vector2(146, 7.4), Vector2(184, 7.8), 1.2, true, Vector2(146, 180))
	_sostegno(f2, 146.2, 4)
	_vagone(f2, "cabina", 156.0, 175.6, {"periodo": 8.0, "sosta": 1.3})
	_rett(154.2, -28, 155, 4, "roccia")
	# il pinnacolo col pilone
	var p1 := _tetto(f2, 177.0)
	_rett(177, -28, 183, p1, "roccia")
	_gracchio(Vector2(172, 11))
	# le benne: si rovesciano poco dopo che ci si sale; sopra corrono i manutentori
	var f3 := _fune(Vector2(176, p1 + 9.0), Vector2(222, p1 + 7.0), 1.4, true, Vector2(180, 216.5))
	var alto := p1 + 7.2
	for x in [187.5, 193.5, 199.5, 205.5, 211.5]:
		_vagone(f3, "benna", x, x, {"fermo": true, "ribalta": true})
	var f4 := _fune(Vector2(176, p1 + 13.0), Vector2(224, p1 + 13.0), 0.8, false, Vector2(180, 216.5))
	# la fune delle benne gli passa a mezza altezza, quella dei manutentori in testa
	_pilone(180, p1, _quota_fune(f4, 180) - p1 + 0.55, [2.4, 4.8, 7.2], 3.0, [_quota_fune(f3, 180) - p1])
	_manutentore(f4, 192, 186, 214)
	_raffiche(184, 216, -1.0)
	_cartello(181, "In cima al pilone, salta di benna in benna: si rovesciano poco dopo che ci sali.")
	# il secondo pinnacolo, con la lanterna
	var p2 := alto - 0.6
	_rett(214.5, -28, 221, p2, "roccia")
	_salvataggio(Vector2(217.5, p2))
	_manica(220, p2)
	# segreto: sopra il pinnacolo un pianale dimenticato sulla fune alta, si raggiunge col balzo
	var f5 := _fune(Vector2(205, p2 + 9.6), Vector2(232, p2 + 9.8), 0.5, false, Vector2(216.5, 232))
	_vagone(f5, "pianale", 219.2, 219.2, {"fermo": true})
	_segreto(Vector2(219.8, _tetto(f5, 219.2, "pianale")), "pianale_dimenticato", "dischi")
	# il pianale lungo, in discesa, fino alle creste
	var f6 := _fune(Vector2(218, p2 + 4.2), Vector2(268, 9.6), 1.6, true, Vector2(216.5, 263.6))
	var fine6 := _tetto(f6, 258.0, "pianale")
	_pilone(216.5, p2, _quota_fune(f5, 216.5) - p2 + 0.55, [2.4, 4.8])
	_sostegno(f5, 232, -24)  # sale dal fondo del burrone
	_vagone(f6, "pianale", 225.6, 258.0, {"periodo": 12.0, "sosta": 1.8})
	_cartello(221, "Il pianale scende fino alle creste. Nel vento tieniti al centro.")
	_raffiche(222, 260, -1.0)
	raffiche.vuoti.append([154.2 * U, 262.0 * U])
	_gracchio(Vector2(236, p2 + 4))
	_gracchio(Vector2(250, 12))
	_rett(261.8, -28, 263, fine6, "roccia")
	_suolo(261.8, 272, fine6, "roccia", fine6 + 28.0)
	_sostegno(f6, 263.6, fine6)


# --- Zona 3: le creste del vento ------------------------------------------------------------

func _zona3() -> void:
	var y0 := _quota_inizio_creste()
	_salvataggio(Vector2(265, y0))
	_manica(266.4, y0)
	_maglio(268.0, y0, 4.0, 0.5)
	_cartello(264, "Le creste del vento. Quando la manica si gonfia arriva la raffica: aspettala ferma su un piano sicuro e avanza nelle pause.")
	_raffiche(262, 392, -1.0)
	_rampa(Vector2(272, y0), Vector2(282, y0 + 5.0), 12.0, "roccia")
	var y1 := y0 + 5.0
	_suolo(282, 293, y1, "roccia", 30.0)
	_rocchetto(288, y1, 283, 292)
	# le guglie sopra il vuoto
	_baratro(293.2, 307, -16)
	_rett(295.5, -28, 298.5, y1, "roccia")
	_rett(301.5, -28, 304.5, y1 + 1.0, "roccia")
	raffiche.vuoti.append([293.2 * U, 307.0 * U])
	_gracchio(Vector2(300, y1 + 5))
	# segreto: il nido dei gracchi, una stanza sotto la cresta; ci si entra rotolando
	_suolo(307, 318, y1, "roccia", 1.0)
	_rett(307, -28, 318, y1 - 4.6, "roccia")
	_rett(307, y1 - 4.6, 308.5, y1 - 1.0, "roccia")
	_rett(313.5, y1 - 4.6, 318, y1 - 1.0, "roccia")
	_nicchia(308.5, 313.5, y1 - 4.6, "nido_dei_gracchi", "rosa", 1.0)
	_piattaforma(314.0, 316.8, y1 + 2.4, "relitto")
	_passaggio(Vector2(315.6, y1 + 2.4), Vector2(312.4, y1 - 4.6))
	_passaggio(Vector2(309.4, y1 - 4.6), Vector2(316.9, y1))
	_riccio(Vector2(311, y1))
	_cassa(Vector2(312.5, y1 + 2.6), "energia")
	# la seconda discesa ripida, verso il secondo salto lungo
	_rampa(Vector2(318, y1), Vector2(330, y1 - 12.0), 12.0, "roccia")
	var yb := y1 - 12.0
	_rett(318, -28, 336, yb, "roccia")
	_cartello(318, "Un'altra discesa: a sfera, e salta in fondo.")
	_baratro(336.2, 344.2, -20)
	raffiche.vuoti.append([336.2 * U, 344.2 * U])
	var yc := yb - 1.5  # l'altra sponda, più bassa
	_rett(344, -28, 346, yc, "roccia")
	_suolo(344, 367.5, yc, "roccia", 30.0)
	_salvataggio(Vector2(348, yc))
	_rocchetto(355, yc, 350, 360)
	# segreto: il cunicolo dei cavi, sotto la terrazza di vetta: ci si entra rotolando
	_piattaforma(359.8, 362.6, yc + 2.4, "relitto")
	_passaggio(Vector2(361.4, yc + 2.4), Vector2(612, 1))
	_sala_dell_argano()
	# l'ultimo pilone fino alla terrazza di vetta
	var cima := ARENA_Y
	var salita := cima - yc
	var traverse: Array = []
	var q := 2.4
	while q < salita - 0.5:
		traverse.append(q)
		q += 2.4
	_rett(367.5, yc, 369, cima, "roccia")
	_suolo(367.5, ARENA_X1, cima, "roccia", 14.0)
	_salvataggio(Vector2(372, cima))
	var f7 := _fune(Vector2(366, cima + 6.0), Vector2(394, cima + 6.0), 0.6, false, Vector2(366, 392.6))
	_pilone(365, yc, _quota_fune(f7, 366) - yc + 0.55, traverse)
	_manutentore(f7, 380, 372, 390)
	_cassa(Vector2(377, cima + 2.6), "energia")
	_oggetto("tubo_vapore", 386.0, cima)
	_cartello(372, "La stazione di vetta. Dentro, qualcosa fa girare ancora la ruota dell'argano.")
	cartelli[-1][2] = (ARENA_X0 + 1.0) * U


func _quota_inizio_creste() -> float:
	return _tetto(fune6_dummy(), 258.0, "pianale")


## La fune del pianale lungo (zona 2) serve anche a sapere a che quota partono le creste.
func fune6_dummy() -> Dictionary:
	var p2 := _quota_benne() + 7.2 - 0.6
	return {"a": u(218, p2 + 4.2), "b": u(268, 9.6), "sag": 1.6 * U}


func _quota_benne() -> float:
	var f2 := {"a": u(146, 7.4), "b": u(184, 7.8), "sag": 1.2 * U}
	return _tetto(f2, 177.0)


## La sala dell'argano, fuori dalla mappa: ci si arriva dal cunicolo sotto la terrazza.
func _sala_dell_argano() -> void:
	_rett(596, -6, 624, 1, "roccia")
	_rett(596, 1, 598, 8, "roccia")
	_rett(622, 1, 624, 8, "roccia")
	_rett(596, 6.5, 624, 8, "roccia")
	_fondo(598, 1, 622, 6.5, "roccia", 0.4)
	_cartello(600, "La sala dell'argano di riserva. Nessuno ci scende da secoli.")
	_oggetto("ruota_argano", 601.5, 1)
	_oggetto("armadio_cristallo", 613.5, 1)
	_oggetto("carrello_cristalli", 617.0, 1)
	_segreto(Vector2(608, 1), "sala_dell_argano", "dischi")
	_premio(Vector2(604, 1.9), "punti")
	_premio(Vector2(606, 1.9), "punti")
	_premio(Vector2(611, 1.9), "lente")
	_passaggio(Vector2(620, 1), Vector2(357, _quota_fine_discesa()))
	var lume := Node2D.new()
	lume.position = u(608, 4)
	lume.add_to_group("luce")
	lume.set_meta("raggio", 90.0)
	add_child(lume)


func _quota_fine_discesa() -> float:
	return _quota_inizio_creste() + 5.0 - 12.0 - 1.5  # l'altra sponda del secondo burrone


# --- La stazione di vetta e il boss -------------------------------------------------------

func _arena() -> void:
	_velo(ARENA_X0, ARENA_Y)
	_rett(ARENA_X1, ARENA_Y, ARENA_X1 + 12, ARENA_Y + 24, "roccia")
	# le due funi di servizio su cui corre la Cabina Madre
	var quota: float = ARENA_Y + CabinaMadre.FUNE_SU
	var f := _fune(Vector2(ARENA_X0 - 6.0, quota), Vector2(ARENA_X1 + 8.0, quota), 0.15, true, Vector2(392.6, INF))
	_sostegno(f, 392.6, ARENA_Y)  # prima dell'arena: regge anche la fune dei manutentori
	# segreto: la vecchia biglietteria della stazione di valle, murata, a sinistra della partenza
	_nicchia(-12, -8, 0, "biglietteria_murata", "rosa", 1.0)


func _inizia_boss() -> void:
	combattimento = true
	_cancello = _rett(ARENA_X0 - 1.0, ARENA_Y, ARENA_X0, ARENA_Y + 10, "roccia")
	var quota := _cancello.position.y
	_cancello.position.y -= 12 * U
	create_tween().tween_property(_cancello, "position:y", quota, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Suoni.suona("schianto", -4.0)
	camera.limit_left = int((ARENA_X0 - 1.0) * U)
	camera.limit_right = int(ARENA_X1 * U)
	camera.limit_bottom = int(-(ARENA_Y - 2.4) * U)
	camera.limit_top = camera.limit_bottom - 360
	boss = CabinaMadre.new()
	boss.livello = self
	boss.x_sinistra = ARENA_X0 * U
	boss.x_destra = ARENA_X1 * U
	boss.suolo = u(0, ARENA_Y).y
	add_child(boss)
	boss.sconfitto.connect(_su_boss_sconfitto)
	hud.boss = boss
	hud.avviso(boss.nome_boss, 2.5)
	Suoni.musica("montagna_boss")


func _azzera_arena() -> void:
	if not combattimento or vinto:
		return
	combattimento = false
	_riarmo = 1.0
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	hud.boss = null
	for n in get_tree().get_nodes_in_group("proiettile_nemico"):
		n.queue_free()
	for n in get_tree().get_nodes_in_group("masso_boss"):
		n.queue_free()
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	camera.limit_top = int(limiti.position.y)
	camera.limit_bottom = int(limiti.end.y)
	Suoni.musica("")


func _su_boss_sconfitto() -> void:
	vinto = true
	hud.boss = null
	hud.avviso("La stazione di vetta è libera", 4.0)
	await get_tree().create_timer(1.5).timeout
	Partita.vinci()


# --- Andamento: zone, musica -----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var x := nives.global_position.x / U
	var z := 0
	for i in ZONE.size():
		if x >= ZONE[i][0]:
			z = i
	if z != _zona:
		_zona = z
		hud.zona(z + 1, ZONE[z][1])
	# anche dopo una vita persa col boss: il tema riprende da qui
	if Partita.in_gioco() and not combattimento and not vinto:
		Suoni.musica("montagna")
	# entrando nella stazione di vetta compare il suo interno
	sfondo.interno(_sfuma_fondale(delta, x > ARENA_X0 - ANTICIPO_ARENA))
	_riarmo -= delta
	var dentro := nives.global_position.y > -(ARENA_Y + 3.0) * U
	if _riarmo <= 0.0 and not combattimento and not vinto and dentro and x > ARENA_X0 + 1.5 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_boss()


## Sfondo provvisorio della montagna (tools/genera_monte2_provvisorio.py): cielo d'alta quota,
## vette lontane, impianti minerari; l'interno della stazione di vetta è il quadro dell'arena.
class SfondoMonte extends Sfondo:
	const DIR := "res://assets/b_2_monte/fondali/"

	func _ready() -> void:
		super._ready()
		var cielo: AnimatedSprite2D = get_child(0).get_child(0)
		var sf := SpriteFrames.new()
		sf.add_frame("default", load(DIR + "cielo.png"))
		cielo.sprite_frames = sf
		cielo.position.y = 0.0
		cielo.play("default")
		cielo.material = _cielo_mosso(DIR + "cielo", 3.0)
		_sostituisci(0, "vette", 0.03, 0.03, 60.0)
		# gli impianti lontani stanno bassi e velati: non devono sembrare terreno su cui saltare
		_sostituisci(1, "impianti", 0.22, 0.12, 165.0)
		_piani[1][0].modulate = Color(0.8, 0.78, 0.9)
		_piani[2][0].visible = false
		_piani[3][0].visible = false
		var si := SpriteFrames.new()
		si.add_frame("default", load(DIR + "stazione.png"))
		_interno.get_child(0).sprite_frames = si
		_interno.get_child(0).play("default")

	func _sostituisci(i: int, nome: String, fx: float, fy: float, quota: float) -> void:
		var nodo: Node2D = _piani[i][0]
		var sp: Sprite2D = nodo.get_child(0)
		var tex: Texture2D = load(DIR + nome + ".png")
		sp.texture = tex
		sp.region_rect = Rect2(0, 0, tex.get_width() * 3, tex.get_height())
		nodo.modulate = Color.WHITE
		_fondo_piano(nodo, tex)
		_piani[i] = [nodo, fx, fy, float(tex.get_width()), quota]
