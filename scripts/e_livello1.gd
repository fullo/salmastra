extends LivelloCitta
## Bioma E (la città riemersa), livello 1: «I Tetti Sepolti». Dalla duna crollata alla cella campanaria.
##   1. Fuori dalla duna  (x -14..97)   i primi tetti, il piccione, il topo caldaia, la soffitta
##   2. Le ruote          (x 97..206)   la ruota a sfera e il ponte; la gargolla; la cupola
##   3. I campanili       (x 206..308)  torri sul vuoto e solai che cedono; l'orologio; il montacarichi
##   4. Verso la torre    (x 308..396)  topi e ragni insieme, l'ultima traversata, la saracinesca
## Quattro lanterne segrete, facoltative. Poi la cella del Battitore d'Ore (x 396..419).
## Si assembla la Calamita (3 pezzi) con i segreti. Coordinate in unità (U = 29 px), Y verso l'alto.

const Battitore := preload("res://scripts/citta/battitore.gd")
const Ombra := preload("res://scripts/ombra_guida.gd")

const ARENA_X0 := 396.0
const ARENA_X1 := 419.0
const ARENA_Y := 10.4

var nome_livello := "I Tetti Sepolti"
var ruota_ponte: Node2D
var ruota_montacarichi: Node2D
var ponte: Node2D
var montacarichi: Node2D
var _appesi: Array = []  # il balcone sotto il ponte: sale e scende con lui [nodo, scarto]


func _costruisci() -> void:
	partenza = Vector2(-10, 0)
	tratto_cartelli = 20.0
	armi_da_trovare = ["calamita"]
	limiti = Rect2(-14 * U, -100000, 200000, 200000)
	zone_nomi = [[-100.0, "Fuori dalla duna"], [97.0, "Le ruote"], [206.0, "I campanili"], [308.0, "Verso la torre"]]
	arena_x0 = ARENA_X0
	arena_x1 = ARENA_X1
	arena_y = ARENA_Y
	testo_vittoria = "Sotto il campanile si apre un pozzo: laggiù corrono le condotte"
	_zona1()
	_zona2()
	_zona3()
	_zona4()
	_arena()


# --- Zona 1: fuori dalla duna -----------------------------------------------------------------------

func _zona1() -> void:
	_rett(-28, -14, -14, 24, "sabbia")
	_suolo(-14, 10, 0, "sabbia")
	_salvataggio(Vector2(-4, 0))
	_cartello(-10, "I Tetti Sepolti. La duna è crollata e ha scoperto una città: si cammina sui suoi tetti.")
	_oggetto("cassa_campo", Vector2(1.5, 0))
	_oggetto("coperta", Vector2(3.4, 0))
	_oggetto("mappa", Vector2(5.2, 0))
	_oggetto("corallo", Vector2(8, 0))
	_rampa(Vector2(10, 0), Vector2(18, 2.5), 12.0, "tegole")
	_suolo(18, 30, 2.5, "tegole")
	_oggetto("comignolo", Vector2(24, 2.5))
	_della_citta("piccione", Vector2(24, 4.2))
	_cartello(12, "Il piccione d'ottone lascia cadere un bullone: quando si ferma sopra di te, spostati.")
	_oggetto("banderuola", Vector2(28, 2.5))
	_rampa(Vector2(30, 2.5), Vector2(38, 0), 12.0, "tegole")
	_suolo(38, 52, 0, "sabbia")
	_lampione(41, 0)
	_cartello(37, "Il topo caldaia si gonfia prima di soffiare: è allora che i colpi gli fanno più male.")
	_della_citta("topo", Vector2(47, 0))
	# segreto 1: il tetto rotto cede sotto i piedi; sotto c'è la soffitta
	_suolo(52, 66, -1.2, "muro")
	_rett(52, -1.2, 53, 1.7)
	_rett(65, -1.2, 66, 1.7)
	_rett(52, 1.7, 57, 2.6, "tegole")
	_cede(_piattaforma(57, 61, 2.6, "solaio_rotto"))
	_rett(61, 1.7, 66, 2.6, "tegole")
	_fondo(53, -1.2, 65, 1.7)
	_oggetto("tegole_rotte", Vector2(56, 2.6))
	_segreto(Vector2(54.6, -1.2), "e1_soffitta", "rosa")
	_suolo(66, 74, 0, "sabbia")
	_salvataggio(Vector2(69, 0))
	_oggetto("corallo", Vector2(72, 0), true)
	_rampa(Vector2(74, 0), Vector2(84, 3.4), 12.0, "tegole")
	_suolo(84, 97, 3.4, "tegole")
	_cassa(Vector2(86, 6.7), "rosa")
	_oggetto("comignolo", Vector2(89, 3.4))
	_della_citta("piccione", Vector2(89, 5.1))
	_della_citta("topo", Vector2(93, 3.4))


# --- Zona 2: le ruote ----------------------------------------------------------------------------------

func _zona2() -> void:
	_suolo(97, 126, 3.4)
	_salvataggio(Vector2(100, 3.4))
	_lampione(105, 3.4)
	_scala_d_eco(Vector2(108.6, 3.4), "e1_scala_d_eco", "solaio")
	# la ruota si impara qui, senza nemici accanto
	ruota_ponte = _ruota(Vector2(114, 3.4), {"fissa": true})
	_oggetto("contrappeso", Vector2(121, 3.4))
	_cartello(104, "Il ponte è calato nel buio. Entra nella ruota a sfera e continua a correre.")
	var o := Ombra.new()
	o.mossa = "ruota"
	o.imparata = func(): return ruota_ponte.carica >= 1.0
	o.position = u(114, 3.4)
	add_child(o)
	_baratro(126, 141, -16.5)
	ponte = _ponte(Vector2(133.5, -9.0), Vector2(133.5, 3.4), ruota_ponte)
	# segreto 2: il balcone è appeso sotto il ponte e sale con lui
	for n in [_piattaforma(130.0, 135.4, -13.2), _segreto(Vector2(133.5, -13.2), "e1_balcone", "dischi")]:
		_appesi.append([n, n.position - ponte.giu])
	_suolo(141, 160, 3.4)
	_salvataggio(Vector2(143, 3.4))
	_oggetto("colonna", Vector2(146, 3.4))
	_della_citta("gargolla", Vector2(152, 3.4))
	_della_citta("topo", Vector2(157, 3.4))
	_della_citta("piccione", Vector2(171, 7.7))
	_cartello(142, "Quella statua sul tetto ha gli occhi socchiusi. A sfera il suo getto di sabbia non ferisce.")
	# segreto 3: la cupola si sfonda col colpo a terra
	_suolo(160, 174, 2.2, "muro")
	_rett(160, 2.2, 161, 5.1)
	_rett(173, 2.2, 174, 5.1)
	_rett(160, 5.1, 165, 6, "tegole")
	_rett(165, 5.1, 169, 6, "fragile")
	_rett(169, 5.1, 174, 6, "tegole")
	_fondo(161, 2.2, 173, 5.1)
	_segreto(Vector2(171.6, 2.2), "e1_cupola", "rosa")
	_cartello(160, "La pietra qui è incrinata: in aria, a sfera, premi Giù.")
	_rampa(Vector2(174, 6), Vector2(186, 2), 12.0, "tegole")
	_suolo(186, 212, 2, "sabbia")
	_oggetto("corallo", Vector2(188, 2))
	_rett(193, 9, 204, 10.4, "muro")
	_oggetto("colonna", Vector2(194, 2))
	_oggetto("colonna", Vector2(203, 2), true)
	_della_citta("topo", Vector2(196, 2))
	_della_citta("ragno", Vector2(200, 9))
	_lanterna(Vector2(195.6, 6.9), "e1_lanterna_loggia", "rosa", "catena", 1.6)  # in vista
	_cartello(186, "Il ragno rammendatore ripara i compagni feriti: conviene abbatterlo per primo.")


# --- Zona 3: i campanili ----------------------------------------------------------------------------------

func _zona3() -> void:
	_salvataggio(Vector2(208, 2))
	_cartello(207, "Torri sul vuoto. I solai crepati reggono mezzo secondo: non fermarti.")
	_baratro(212, 246.5, -15)
	_rett(215.4, -20, 220, 3.6)
	_oggetto("banderuola", Vector2(218.6, 3.6))
	_cede(_piattaforma(223.2, 226.8, 4.6, "solaio_rotto"))
	_rett(230, -20, 237.4, 4.2)
	_della_citta("gargolla", Vector2(235.6, 4.2), {"ferma": true})
	_cede(_piattaforma(240.2, 243.6, 5.0, "solaio_rotto"))
	_suolo(246.5, 262, 4)
	_salvataggio(Vector2(248.5, 4))
	_lampione(252, 4)
	_della_citta("piccione", Vector2(257, 5.7))
	_oggetto("comignolo", Vector2(257, 4))
	# murata in un blocco, poco prima del gradino verso la terrazza alta
	_lanterna_nel_blocco(Vector2(259.4, 5.0), "e1_lanterna_murata", "dischi", "fragile", 2.0, "terra")
	_suolo(262, 300, 6.6)
	# segreto 4: la torre dell'orologio è cava; il fianco sinistro, all'altezza del quadrante, è falso
	_piattaforma(268, 271.4, 9.6)
	_rett(274, 9.7, 288, 10.6)
	_falsa(274, 10.6, 275, 13.4, "terrazza")
	_fondo(275, 10.6, 279.4, 13.4)
	_rett(279.4, 10.6, 288, 13.4)
	_rett(274, 13.4, 288, 19)
	_segreto(Vector2(278, 10.6), "e1_quadrante", "energia")
	var q := _oggetto("quadrante", Vector2(283.6, 11.0))
	q.z_index = 1
	_della_citta("topo", Vector2(281, 6.6))
	_della_citta("ragno", Vector2(286, 9.7))
	_oggetto("catena", Vector2(272.8, 6.6))
	_salvataggio(Vector2(290, 6.6))
	# il montacarichi: la ruota lo cala, il contrappeso lo riporta su con Nives sopra
	ruota_montacarichi = _ruota(Vector2(296, 6.6), {"resta": 1.4, "discesa": 4.5, "oltre": 2.4})
	_cartello(288, "Questa ruota cala il montacarichi; quando si ferma, il contrappeso lo riporta su.")
	montacarichi = _ponte(Vector2(304, 12.6), Vector2(304, 6.6), ruota_montacarichi)
	_suolo(300, 314, 3.4)
	# segreto 5: tenendo la ruota oltre il necessario si apre la stanza in fondo al pozzo
	_rett(309, 6.0, 314, 12.6)
	_rett(307.6, 6.0, 309, 12.6)
	var porta := _rett(307.6, 3.4, 308.6, 6.0, "fondo")
	_fondo(308.6, 3.4, 314, 6.0)
	_segreto(Vector2(312, 3.4), "e1_oltre_la_ruota", "lampo")
	ruota_montacarichi.oltre_giro.connect(func():
		Suoni.suona("saracinesca", -2.0)
		Effetti.crollo(self, porta)
		porta.queue_free())


# --- Zona 4: verso la torre ----------------------------------------------------------------------------------

func _zona4() -> void:
	_suolo(314, 330, 12.6, "terrazza", 24.0)
	_salvataggio(Vector2(311, 12.6))
	_rett(319, 19.4, 331, 20.8, "muro")
	_oggetto("colonna", Vector2(320, 12.6))
	_oggetto("colonna", Vector2(329.4, 12.6), true)
	_della_citta("topo", Vector2(323, 12.6))
	_della_citta("topo", Vector2(328, 12.6), {"premio": "energia"})
	_della_citta("ragno", Vector2(326, 19.4))
	_lanterna_mostri(Vector2(321.8, 17.2), [[_della_citta, "piccione", Vector2(326, 17.0), {}],
		[_della_citta, "topo", Vector2(317, 12.6), {}]], "energia", "catena", 1.7)
	_rampa(Vector2(330, 12.6), Vector2(340, 9), 12.0, "tegole")
	_suolo(340, 353, 9, "tegole")
	_cassa(Vector2(342, 12.3), "energia")
	_oggetto("comignolo", Vector2(344, 9))
	_della_citta("piccione", Vector2(344, 10.7))
	_della_citta("gargolla", Vector2(349, 9))
	_baratro(353, 366, -8)
	_cede(_piattaforma(355.8, 359, 9.8, "solaio_rotto"))
	_piattaforma(361.6, 363.8, 10.6)
	_lanterna(Vector2(362.7, 17.2), "e1_lanterna_alta", "energia")  # si vede dal solaio, non ci si arriva
	_suolo(366, ARENA_X0, ARENA_Y)
	_salvataggio(Vector2(368, ARENA_Y))
	# segreto 6: dietro la saracinesca, che solo la Calamita piega; la strada passa sul tetto
	_rett(373, 12.6, 383, 13.3, "tegole")
	_rett(382, ARENA_Y, 383, 12.6)
	_fondo(373, ARENA_Y, 382, 12.6)
	# è anche la lezione della Calamita
	var saracinesca := _saracinesca(373.5, ARENA_Y, 12.6)
	_segreto(Vector2(380.4, ARENA_Y), "e1_saracinesca", "calamita")
	_lezione_arma("calamita", Vector2(369.9, ARENA_Y), func() -> bool: return saracinesca.aperta)
	_della_citta("piccione", Vector2(378, 13.3))
	_lampione(386, ARENA_Y)
	_cassa(Vector2(388, ARENA_Y + 3.3), "energia")
	_salvataggio(Vector2(390.5, ARENA_Y))
	_cartello(387, "Il Battitore d'Ore. L'onda della campana si attraversa a sfera; quando il martello resta piantato, il petto è aperto.")


# --- La cella campanaria ----------------------------------------------------------------------------------------

func _arena() -> void:
	_velo(ARENA_X0, ARENA_Y)
	_suolo(ARENA_X0, ARENA_X1, ARENA_Y)
	_rett(ARENA_X1, ARENA_Y - 12, ARENA_X1 + 14, ARENA_Y + 16)


func _nuovo_boss() -> Node2D:
	var b := Battitore.new()
	b.x_sinistra = ARENA_X0 * U
	b.x_destra = ARENA_X1 * U
	b.position = u(ARENA_X1 - 5.0, ARENA_Y)
	return b


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	for a in _appesi:
		if is_instance_valid(a[0]):
			a[0].position = ponte.position + a[1]
