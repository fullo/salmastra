extends LivelloBase
## Livello 1: la Salina dei Relitti. Cinque zone dal punto d'approdo alla cima della torre del faro:
##   1. L'approdo nelle dune      (x -14..150)  corsa, Rosa di schegge, prima discesa rotolando
##   2. Il cimitero di navi       (x 150..318)  ponti marci da sfondare, panoramica, primi segreti,
##                                              il pozzo della "Clementina" (ramo che salta le miniere)
##   3. Le miniere di sale        (x 318..466)  buio, Torcia, cunicoli, muro da aprire con una mina
##   4. Le dune del vento         (x 466..650)  tempesta di sabbia, slancio, Verme, Corazza vuota
##   5. La torre del faro         (x 650..705)  spirale intorno alla torre, pianerottolo
## Sul pianerottolo, davanti alla porta della lanterna, la Sentinella di Sale (boss intermedio).
## Il Paguro della Lente sta nello stage del boss dell'ecosistema A (stage_boss_a.gd).
## Coordinate in unità (U = 29 px), Y verso l'alto.

const Buio := preload("res://scripts/buio.gd")
const OmbraGuida := preload("res://scripts/ombra_guida.gd")
const Tempesta := preload("res://scripts/tempesta.gd")

const ARENA_X0 := 686.0  # pianerottolo del faro: arena della Sentinella
const ARENA_X1 := 712.0  # la porta della lanterna
const ARENA_Y := 23.0

const ZONE := [
	[-100.0, "L'approdo nelle dune", "salina"],
	[150.0, "Il cimitero di navi", "salina"],
	[318.0, "Le miniere di sale", "miniera"],
	[466.0, "Le dune del vento", "dune"],
	[650.0, "La torre del faro", "torre"],
]

var buio: CanvasLayer
var tempesta: Node
var torre: ColorRect
var _zona := -1
var _panoramica := 0.0
var _panoramica_fatta := false
var _zoom := 1.0
var nome_livello := "La Salina dei Relitti"
var sentinella: Node2D
var combattimento := false
var vinto := false  # Sentinella abbattuta: la porta è aperta
var finito := false
var _cancello: StaticBody2D
var _porta: StaticBody2D
var _porta_vista: Sprite2D
var _riarmo := 0.0

func _costruisci() -> void:
	partenza = Vector2(-7, 0)
	tratto_cartelli = 22.0
	armi_da_trovare = ["fascio"]  # la Torcia si ricompone qui: fa da guida ai segreti
	limiti = Rect2(-14 * U, -100000, 200000, 200000)
	_zona1()
	_zona2()
	_cabina_del_guardiano()
	_zona3()
	_zona4()
	_zona5()
	_decori()
	_arena()
	_lanterne()
	_segreti_della_ripartenza()


## Ciò che si apre solo ricominciando con le armi trovate più avanti (docs/gameplay/ripartenza.md).
func _segreti_della_ripartenza() -> void:
	_per_chi_riparte(_vaso(Vector2(68.6, -5), "r_vaso_delle_dune", "valanga"))
	_per_chi_riparte(_scala_d_eco(Vector2(138, -3), "r_scala_della_pianura", "relitto"))
	_forca(644, 639.5, -10, 10.4)
	_argano("mensola", Vector2(645.4, -10), Vector2(640, -2.8), Vector2(640, -9), Vector2(640, 0.4), "r_argano_della_torre", null, [Vector2(644, 0.4)])


## Lanterne segrete (docs/gameplay/lanterne-segrete.md): le accende solo la Torcia e sono tutte facoltative.
func _lanterne() -> void:
	# in alto sopra la "Clementina": non ci si arriva, ma dal ponte la Torcia la prende
	_lanterna(Vector2(217, 12.2), "lanterna_clementina", "rosa")
	# la prima che si incontra con la Torcia ricomposta, in vista all'ingresso delle miniere
	_lanterna(Vector2(343.5, -7.6), "lanterna_miniera", "fascio", "catena", 6.1)
	# murata nella volta sopra la passerella più alta
	_lanterna_nel_blocco(Vector2(409.2, -1.75), "lanterna_murata", "lanterna", "fragile_sale")
	_lanterna_mostri(Vector2(526, -3.4), [[_mostro, "falena", Vector2(530, -4), {}], [_mostro, "falena", Vector2(522.5, -4), {}],
		[_mostro, "scarabeo", Vector2(536, -8), {}]], "lampo")


func _dopo_nives() -> void:
	nives.limite_caduta = 45.0 * U
	hud_senza_aiuto.call_deferred()
	buio = Buio.new()
	buio.nives = nives
	# miniere e pozzo della Clementina
	buio.zone.append(Rect2(u(326, -1), Vector2((462 - 326) * U, 40 * U)))
	buio.zone.append(Rect2(u(234, -3), Vector2(30 * U, 33 * U)))
	add_child(buio)
	tempesta = Tempesta.new()
	tempesta.livello = self
	tempesta.x0 = 468 * U
	tempesta.x1 = 650 * U
	tempesta.set("_t", 14.0)
	add_child(tempesta)
	Partita.vita_persa.connect(_azzera_arena)
	Partita.fine_partita.connect(_azzera_arena)


func hud_senza_aiuto() -> void:
	hud.mostra_aiuto = false


## Chiamata da gioco.gd quando si preme Invio sul titolo.
func inizio() -> void:
	_zona = -1


# --- Zona 1: l'approdo nelle dune --------------------------------------------------

## Voluto da Francesco: subito a sinistra della partenza, sparando alla parete all'altezza di un salto compare
## uno scrigno con un potenziamento della Rosa. Nessun indizio: lo trova chi prova.
func _scrigno_nella_parete() -> void:
	var s := _segreto(Vector2(-10.6, 0), "parete_di_partenza", "rosa")
	s.sempre_premio = true
	var p: StaticBody2D = load("res://scripts/parete_scrigno.gd").new()
	p.scrigno = s
	var f := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(0.4, 2.6) * U
	f.shape = r
	p.add_child(f)
	p.position = u(-12.15, 3.5)  # sporge di un pixel o poco più: da terra i colpi passano sotto
	add_child(p)

func _zona1() -> void:
	_rett(-20, -12, -12, 24, "sale")
	_suolo(-14, 30, 0)
	_scrigno_nella_parete()
	_salvataggio(Vector2(-3, 0))
	_officina(Vector2(7, 0), true)
	_cartello(-6, "Corri, salta (più a lungo tieni Spazio, più in alto) e spara con J. Tieni L per mirare da fermo in 8 direzioni.")
	_cassa(Vector2(8, 3.2), "lampo")  # la Rosa cresce più avanti: qui si parte con un colpo solo
	_piattaforma(12, 16, 2.5)
	_premio(Vector2(14, 3.4), "punti")
	_mostro("scarabeo", Vector2(18, 0))
	_mostro("falena", Vector2(24, 4))
	# la duna: si sale e poi si scende rotolando
	_rampa(Vector2(30, 0), Vector2(38, 3))
	_suolo(38, 44, 3)
	_cartello(29, "Vedi quel filo di luce sulla coffa? Lì c'è un segreto. Nives parte con la Rosa e i Dischi: la Torcia va ricomposta con i pezzi nascosti nei segreti.")
	_cartello(40, "Tieni premuto K per raccoglierti a sfera: in discesa la sfera accelera. In aria premi di nuovo Spazio per il balzo.")
	# coffa di un albero spezzato, sopra la cima della duna: primo frammento di lente
	_palo(40.5, 3, 7)
	_piattaforma(38.5, 42.5, 6.5, "relitto")
	_premio(Vector2(40.5, 7.5), "lente")
	_segreto(Vector2(41.9, 6.5), "coffa", "lampo")
	_rampa(Vector2(44, 3), Vector2(64, -5))
	_suolo(64, 84, -5)
	_lezione_rotolamento()
	_mostro("scarabeo", Vector2(82, -5))
	_suolo(84, 100, -3)
	_cassa(Vector2(92, 0.4), "energia")
	_mostro("scarabeo", Vector2(94, -3))
	_mostro("falena", Vector2(90, 2))
	_baratro(100, 103, -14)
	_suolo(103, 150, -3)
	_salvataggio(Vector2(110, -3))
	_lezione_mina()
	_stormo(132, -3, 10)
	_mostro("falena", Vector2(134, 1))
	_mostro("falena", Vector2(139, 2))
	_mostro("scarabeo", Vector2(140, -3))
	_cassa(Vector2(145, 0.6), "dischi")
	_cristalli_luce(Vector2(128, -3), 1.2)


## Prima lezione: in fondo alla duna un relitto lascia aperto solo un varco basso. Nessun nemico
## vicino: si può sbagliare senza conseguenze.
func _lezione_rotolamento() -> void:
	_rett(71, -3.7, 77, 3.5, "relitto")
	_fondo(71, -5, 77, -3.7, "relitto", 0.38)
	_cartello(64, "Il varco è troppo basso per passare in piedi: tieni premuto K e rotola sotto il relitto. Lascia K per rialzarti.")
	_ombra("rotola", Vector2(68.5, -5), func() -> bool: return nives.global_position.x > 77.5 * U)


## Seconda lezione: subito dopo la lanterna, il sale incrinato chiude la galleria. Le mine non
## finiscono e non feriscono Nives, quindi si può riprovare quanto si vuole.
func _lezione_mina() -> void:
	_rett(117, 1, 125, 6.5, "sale")
	_sbreccia(_fondo(117.4, -3, 124.6, 1, "sale", 0.35), true, true)
	var muro: WeakRef = weakref(_rett(121, -3, 122.6, 1, "fragile_sale"))
	_cartello(114, "Il sale incrinato si apre con una mina: tieni Giù e dai un tocco a J. Esplode dopo due secondi.")
	_ombra("mina", Vector2(119.6, -3), func() -> bool: return muro.get_ref() == null)


func _ombra(mossa: String, pos: Vector2, imparata: Callable) -> void:
	if Partita.ripartenza > 0:
		return  # chi ricomincia le mosse le conosce
	var o := OmbraGuida.new()
	o.mossa = mossa
	o.imparata = imparata
	o.position = u(pos.x, pos.y)
	add_child(o)


# --- Zona 2: il cimitero di navi ---------------------------------------------------

func _zona2() -> void:
	_suolo(150, 244, -3)
	_salvataggio(Vector2(156, -3))
	# Scafo A: si entra sfondando il ponte marcio dall'alto, si esce rotolando da poppa
	_rampa(Vector2(160, -3), Vector2(167, 2), 4.0, "relitto")
	_rett(167, 1.4, 176, 2, "relitto")
	_rett(176, 1.4, 180, 2, "fragile")
	_rett(180, 1.4, 196, 2, "relitto")
	_rett(195, -1.7, 196.5, 2, "relitto")
	_fondo(167, -3, 195, 1.4, "relitto", 0.38)
	_cartello(168, "Ponte marcio: salta, raccogliti a sfera e premi Giù per il colpo a terra.")
	_cartello(187, "Dallo scafo si esce a poppa, dal varco basso: tieni premuto K e rotola.")
	_mostro("cannoniere", Vector2(190, 2))
	_mostro("scarabeo", Vector2(186, -3))
	_cassa(Vector2(173.5, -1.2), "lampo")
	_premio(Vector2(178, -2.4), "punti")
	_premio(Vector2(181, -2.4), "punti")
	_premio(Vector2(184, -2.4), "punti")
	_mostro("scarabeo", Vector2(201, -3))
	_mostro("falena", Vector2(204, 1.5))
	# Scafo B: la "Clementina", alta, con un pozzo che scende sotto la sabbia
	_piattaforma(200, 204, -0.6, "relitto")
	_piattaforma(202.5, 206.5, 1.6, "relitto")
	_piattaforma(205, 208.9, 3.9, "relitto")
	_rett(209, -3, 210, 6, "relitto")
	_rett(210, 5.4, 244, 6, "relitto")
	_rett(244, 5.4, 247, 6, "fragile")
	_rett(247, 5.4, 252, 6, "relitto")
	_rett(251, -3, 252, 5.4, "relitto")
	_fondo(210, -3, 251, 5.4, "relitto", 0.3)
	_mostro("cannoniere", Vector2(222, 6))
	_mostro("cannoniere", Vector2(238, 6))
	_palo(230, 6, 15)
	_piattaforma(227, 233, 9.5, "relitto")
	_piattaforma(229, 235, 12.5, "relitto")
	_cassa(Vector2(232, 14.2), "lampo")
	# il pozzo: pareti interne e due fondi marci da sfondare col colpo a terra
	_rett(243, -3, 244, 5.4, "relitto")
	_rett(247, -3, 248, 5.4, "relitto")
	_rett(244, -10.6, 247, -10, "fragile")
	_rett(244, -20.6, 247, -20, "fragile")
	_rett(241, -24, 244, -17, "relitto")
	_rett(247, -24, 264, -17, "relitto")
	_rett(234, -24, 241, -17, "relitto")
	_rett(228, -36, 268, -30, "relitto")
	_rett(228, -30, 236, -17, "relitto")
	_rett(262, -30, 268, -17, "relitto")
	_fondo(236, -30, 262, -3, "relitto", 0.28)
	_premio(Vector2(238.5, -29), "lente")
	_segreto(Vector2(241.2, -30), "clementina", "dischi")
	_premio(Vector2(250, -29), "punti")
	_premio(Vector2(253, -29), "punti")
	_cristalli_luce(Vector2(245.5, -30), 0.9)
	_passaggio(Vector2(259.5, -30), Vector2(548, -8))
	_suolo(247, 318, -3)
	_salvataggio(Vector2(258, -3))
	_mostro("falena", Vector2(262, 1))
	_mostro("falena", Vector2(268, 3))
	_mostro("scarabeo", Vector2(266, -3))
	_rett(272, -3, 276, 0, "sale")
	_mostro("cannoniere", Vector2(274, 0))
	_cassa(Vector2(282, 1.5), "rosa")
	_mostro("scarabeo", Vector2(288, -3))
	# la rupe: alla base una parete falsa nasconde una grotta con la galleria del guardiano
	_piattaforma(294, 299.5, -0.4, "relitto")
	_cartello(291, "Quella parete di sale luccica in modo strano: prova a colpirla.")
	_falsa(300, -3, 301.5, -0.4)
	_rett(300, -0.4, 310, 1.6, "sale")
	_rett(310, -3, 318, 1.6, "sale")
	_fondo(301.5, -3, 310, -0.4, "sale", 0.35)
	_premio(Vector2(303.5, -2.3), "lente")
	_segreto(Vector2(306.8, -3), "rupe", "rosa")
	_passaggio(Vector2(308.5, -3), Vector2(899, 60))
	_cristalli_luce(Vector2(305.5, -3), 0.6)


## La cabina del vecchio guardiano, su un piano nascosto: un diario e le mine potenziate.
func _cabina_del_guardiano() -> void:
	_rett(890, 52, 926, 60, "relitto")
	_rett(890, 60, 896, 70, "relitto")
	_rett(920, 60, 926, 70, "relitto")
	_rett(890, 66, 926, 72, "relitto")
	_fondo(896, 60, 920, 66, "relitto", 0.5)
	_cartello(902, "Diario del guardiano: «Il paguro ha preso la lente. Senza la luce le carovane si perdono nella tempesta. Chi legge salga sulla torre.»")
	_premio(Vector2(906, 61), "mine")
	_segreto(Vector2(914, 60), "cabina", "lampo")
	_premio(Vector2(910, 61), "punti")
	_passaggio(Vector2(917.5, 60), Vector2(296, -3))
	var lume := Node2D.new()
	lume.position = u(908, 64.5)
	lume.add_to_group("luce")
	lume.set_meta("raggio", 90.0)
	add_child(lume)


# --- Zona 3: le miniere di sale ------------------------------------------------------

func _zona3() -> void:
	_rampa(Vector2(318, 1.6), Vector2(334, -12), 12.0, "sale")
	# da fuori la miniera è una rupe di sale come il resto del paesaggio: la roccia viola comincia dove è già buio
	_rett(330, -1, 342, 8, "sale")
	_rett(342, -1, 450, 8, "miniera")
	_rett(450, -1, 462, 8, "sale")
	_sbreccia(_fondo(330.3, -26, 461.7, -1, "miniera", 0.35), true, true)
	_suolo(334, 380, -12, "miniera")
	_salvataggio(Vector2(348, -12))
	_cristalli_luce(Vector2(340, -12))
	_cristalli_luce(Vector2(366, -12), 0.8)
	_mostro("scarabeo", Vector2(360, -12))
	_mostro("falena", Vector2(368, -8))
	_cartello(338, "Una lanterna spenta, appesa alla volta. Solo la luce della Torcia può accenderla.")
	_cartello(352, "Al buio la lanterna illumina poco. Se hai ricomposto la Torcia, tieni premuto I: fa luce lontano, ma attira le falene.")
	# cunicolo basso: si passa solo rotolando
	_cartello(378, "Cunicolo basso: tieni premuto K e rotola.")
	_rett(380, -10.7, 392, -1, "miniera")
	_rett(380, -12.7, 392, -12, "miniera")
	_rett(370, -28, 392, -14, "miniera")
	# sotto il cunicolo, dietro una parete falsa, un condotto nascosto
	_falsa(390.5, -14, 392, -12.7, "miniera")
	_premio(Vector2(383, -13.5), "lente")
	_segreto(Vector2(385.5, -14), "condotto", "lanterna")
	_premio(Vector2(388.5, -13.5), "punti")
	# seconda sala, più bassa e alta
	_suolo(392, 450, -14, "miniera")
	_piattaforma(398, 404, -10, "relitto")
	_piattaforma(408, 414, -7, "relitto")
	_cassa(Vector2(411, -5.4), "dischi")
	_mostro("falena", Vector2(400, -6))
	_mostro("falena", Vector2(414, -10))
	_mostro("cannoniere", Vector2(417, -14))
	_cristalli_luce(Vector2(395, -14))
	_cristalli_luce(Vector2(405, -14), 0.7)
	# il muro di sale incrinato: si apre con una mina
	_rett(420, -14, 422, -1, "fragile_sale")
	_cartello(414, "Il sale incrinato si apre con una mina: tieni Giù e dai un tocco a J, oppure J mentre sei a sfera.")
	_mostro("scarabeo", Vector2(430, -14))
	_mostro("scarabeo", Vector2(440, -14))
	_mostro("falena", Vector2(436, -8))
	_cassa(Vector2(445, -11), "energia")
	_cristalli_luce(Vector2(426, -14))
	_cristalli_luce(Vector2(447, -14), 0.8)
	_rampa(Vector2(450, -14), Vector2(466, -3), 12.0, "sale")


# --- Zona 4: le dune del vento -------------------------------------------------------

func _zona4() -> void:
	_suolo(466, 480, -3)
	_salvataggio(Vector2(474, -3))
	_stormo(470, -3, 12)
	_cartello(476, "Rotola giù dalla duna e sfrutta lo slancio per superare il crepaccio. Durante la tempesta la sfera resiste meglio al vento.")
	_rampa(Vector2(480, -3), Vector2(500, -12))
	_suolo(500, 505, -12)
	_rampa(Vector2(505, -12), Vector2(511, -8.5))
	_baratro(511, 521, -22)
	_suolo(521, 560, -8)
	_mostro("verme", Vector2(532, -8))
	_cassa(Vector2(540, -5), "rosa")
	_tombino(548, -8)
	_mostro("scarabeo", Vector2(554, -8))
	_rampa(Vector2(560, -8), Vector2(575, -2))
	_suolo(575, 578, -2)
	_mostro("falena", Vector2(576, 2))
	_rampa(Vector2(578, -2), Vector2(594, -12))
	_suolo(594, 596, -12)
	_rampa(Vector2(596, -12), Vector2(599, -9))
	_baratro(599, 607, -24)
	# la piattaforma altissima: solo con lo slancio perfetto (un salto proprio in cima al trampolino)
	_palo(609.5, -10, -3.6)
	_piattaforma(607.5, 611.5, -3.6, "relitto")
	_premio(Vector2(610, -2.7), "vita")
	_suolo(607, 650, -10)
	_salvataggio(Vector2(611, -10))
	_mostro("verme", Vector2(620, -10))
	_mostro("verme", Vector2(628, -10), {"raggio_azione": 13.0})
	_cassa(Vector2(624, -6.5), "rosa")
	# la Corazza vuota, esame di metà livello
	_mostro("corazza", Vector2(642, -10), {"premio": "energia"})
	_cartello(632, "La Corazza para i colpi davanti: il colpo a terra o una mina le strappano lo scudo.")


## Il tombino da cui si esce dal pozzo della Clementina.
func _tombino(x: float, y: float) -> void:
	var t := Polygon2D.new()
	var p := u(x, y)
	t.polygon = PackedVector2Array([p + Vector2(-16, 0), p + Vector2(-12, -6), p + Vector2(12, -6), p + Vector2(16, 0)])
	t.color = Color(0.3, 0.2, 0.16)
	t.z_index = -1
	add_child(t)


# --- Zona 5: la torre del faro ------------------------------------------------------

func _zona5() -> void:
	_suolo(650, 700, -10, "pietra")
	_salvataggio(Vector2(653, -10))
	torre = ColorRect.new()
	var a := u(656, -10)
	var b := u(698, 26)
	torre.position = Vector2(a.x, b.y)
	torre.size = Vector2(b.x - a.x, a.y - b.y)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/torre.gdshader")
	m.set_shader_parameter("misura", torre.size)
	torre.material = m
	torre.z_index = -4
	torre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(torre)
	# rampe a spirale, sottili: si attraversano saltando da sotto
	_rampa_sottile(Vector2(656, -10), Vector2(696, -5))
	_rampa_sottile(Vector2(699.5, -2.2), Vector2(658, 3))
	_rampa_sottile(Vector2(656, 6), Vector2(696, 11))
	_rampa_sottile(Vector2(698, 14), Vector2(664, 19))
	_piattaforma(656, 664, 19, "pietra")
	_rett(699.5, -10, 702, 21, "pietra")
	_mostro("falena", Vector2(670, 0))
	_mostro("falena", Vector2(684, 8))
	_mostro("falena", Vector2(668, 16))
	_stormo(676, 5, 6, false)
	# frammento sul cornicione esterno
	_piattaforma(645, 651, 16.5, "pietra")
	_premio(Vector2(648, 17.4), "lente")
	_segreto(Vector2(650.2, 16.5), "cornicione", "vita")
	# ritorno dal cornicione: una passerella sale fino alla piattaforma in cima alla spirale
	_rampa_sottile(Vector2(651, 16.5), Vector2(656.5, 19))
	_cassa(Vector2(690, 7.5), "energia")


## Rampa sottile della spirale (si sale saltandoci attraverso da sotto).
func _rampa_sottile(da: Vector2, a: Vector2) -> void:
	var dir := a - da
	var ang := dir.angle()
	var normale := Vector2(-sin(ang), cos(ang))
	if normale.y < 0.0:
		normale = -normale
	var centro := (da + a) * 0.5 - normale * 0.25
	var corpo := _blocco(centro, Vector2(dir.length() + 0.4, 0.5), "pietra", ang if dir.x > 0 else ang - PI)
	var forma: CollisionShape2D = corpo.get_child(0)
	forma.one_way_collision = true
	forma.one_way_collision_margin = 8.0


## Il velo davanti alla Sentinella chiede la Torcia. A chi arriva senza, accanto al velo si apre una galleria che torna
## alla rupe: da lì in avanti ci sono quattro segreti, e per la Torcia ne bastano tre.
func _ritorno_ai_segreti() -> void:
	var p := _passaggio(Vector2(682, 23), Vector2(296, -3))
	p.se_manca = "fascio"


# --- Pianerottolo e arena del boss ------------------------------------------------------

func _arena() -> void:
	_velo(ARENA_X0, ARENA_Y)
	_ritorno_ai_segreti()
	_rett(664, 21, ARENA_X1 + 2.0, 23, "pietra")
	_piattaforma(657.5, 663.5, 21.4, "pietra")
	_salvataggio(Vector2(676, 23))
	_mostro("cannoniere", Vector2(668, 23))
	_cartello(680, "Il pianerottolo del faro. Davanti alla porta della lanterna, qualcosa di enorme fa la guardia.")
	cartelli[-1][2] = (ARENA_X0 + 1.0) * U
	# la porta della lanterna nel muro di pietra: chiusa finché la Sentinella è in piedi
	_rett(ARENA_X1, 27.5, ARENA_X1 + 8.0, 60, "pietra")
	_rett(ARENA_X1 + 2.0, 21, ARENA_X1 + 8.0, 27.5, "pietra")
	var arco := Polygon2D.new()
	var a := u(ARENA_X1, ARENA_Y)
	arco.polygon = PackedVector2Array([a, a + Vector2(2 * U, 0), a + Vector2(2 * U, -4.5 * U), a + Vector2(U, -5.0 * U), a + Vector2(0, -4.5 * U)])
	arco.color = Color(0.08, 0.04, 0.07)
	arco.z_index = -1
	add_child(arco)
	_porta = _rett(ARENA_X1, ARENA_Y, ARENA_X1 + 0.6, ARENA_Y + 4.5, "relitto")
	# la porta di bronzo disegnata da Francesco (il blocco resta solo per la collisione)
	_porta.get_meta("blocco").visible = false
	_porta_vista = Scenario.sprite("porta")
	_porta_vista.position = u(ARENA_X1 + 1.0, ARENA_Y) + Vector2(0, 2)
	_porta_vista.z_index = 1
	add_child(_porta_vista)


## Si sale sul pianerottolo: il passaggio alle spalle si chiude e la Sentinella si mette in guardia.
func _inizia_sentinella() -> void:
	combattimento = true
	_cancello = _rett(ARENA_X0 - 1.0, ARENA_Y, ARENA_X0, ARENA_Y + 14, "pietra")
	var quota := _cancello.position.y
	_cancello.position.y += 14 * U
	create_tween().tween_property(_cancello, "position:y", quota, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Suoni.suona("schianto", -4.0)
	camera.limit_left = int((ARENA_X0 - 1.0) * U)
	camera.limit_right = int((ARENA_X1 + 2.0) * U)
	camera.limit_bottom = int(-(ARENA_Y - 0.7) * U)
	camera.limit_top = camera.limit_bottom - 360
	sentinella = _mostro("corazza", Vector2(ARENA_X1 - 5.0, ARENA_Y), {"sentinella": true})
	hud.boss = sentinella
	hud.avviso("La Sentinella di Sale", 2.5)
	Suoni.musica("salina_boss")


## Vita persa durante lo scontro: la Sentinella torna intera e il passaggio si riapre.
func _azzera_arena() -> void:
	if not combattimento or vinto:
		return
	combattimento = false
	_riarmo = 1.0
	hud.boss = null
	if is_instance_valid(sentinella):
		sentinella.queue_free()
	for c in get_tree().get_nodes_in_group("creatura"):
		if c.global_position.x > ARENA_X0 * U and c.global_position.y < -20.0 * U:
			c.queue_free()
	for n in get_tree().get_nodes_in_group("proiettile_nemico"):
		n.queue_free()
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	_limiti_normali()
	Suoni.musica("")


func _limiti_normali() -> void:
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	camera.limit_top = int(limiti.position.y)
	camera.limit_bottom = int(limiti.end.y)


## Sentinella abbattuta: la porta della lanterna si apre.
func _sentinella_vinta() -> void:
	vinto = true
	combattimento = false
	hud.boss = null
	Partita.punti(Partita.vale(10000))
	Suoni.musica("")
	Suoni.suona("segreto")
	hud.avviso("La porta della lanterna è aperta", 3.0)
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	_porta.get_child(0).set_deferred("disabled", true)
	var d := Scenario.info("porta")
	_porta_vista.region_rect = Rect2(float(d["w"]), 0, d["w"], d["h"])  # porta aperta, con la luce dentro


# --- Decorazioni ------------------------------------------------------------------

## Albero o palo spezzato (solo disegno).
func _palo(x: float, y0: float, y1: float) -> void:
	var l := Line2D.new()
	l.points = PackedVector2Array([u(x, y0), u(x, y1)])
	l.width = 6.0
	l.default_color = Color(0.32, 0.22, 0.16)
	l.z_index = -1
	add_child(l)
	var l2 := Line2D.new()
	l2.points = PackedVector2Array([u(x, y0), u(x, y1)])
	l2.width = 2.0
	l2.default_color = Color(0.5, 0.36, 0.26)
	l2.z_index = -1
	add_child(l2)


## Oggetti di scena dalla tavola di Francesco, dietro al percorso.
func _decori() -> void:
	_decoro("costole", 3, 0)
	_decoro("ancora", 23, 0, 0.6)
	_decoro("barca", 66, -5, 0.75)
	_decoro("teschio", 91, -3, 0.7)
	_decoro("vertebre", 155, -3, 0.65)
	_decoro("barili", 263, -3, 0.6)
	_decoro("catene", 286, -3, 0.6)
	_decoro("albero", 316, 1.6, 0.8, true)
	_decoro("cristalli", 372, -12, 0.55)
	_decoro("catene", 404, -14, 0.55, true)
	_decoro("cristalli", 437, -14, 0.5, true)
	_decoro("guglie", 470, -3, 0.7)
	_decoro("prua", 540, -8, 0.8)
	_decoro("teschio", 636, -10, 0.7, true)
	_decoro("poppa", 644, -10, 0.75)
	_decoro("barili", 668, 23, 0.55)
	_decoro("catene", 702, 23, 0.5)


# --- Andamento: zone, musica, telecamera --------------------------------------------

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var x := nives.global_position.x / U
	var z := 0
	for i in ZONE.size():
		if x >= ZONE[i][0]:
			z = i
	if x > 880.0:
		z = _zona  # la cabina nascosta non cambia zona
	if z != _zona and z >= 0:
		_zona = z
		hud.zona(z + 1, ZONE[z][1])
	# il tema della zona suona fino alla Sentinella e riprende dopo una vita persa: mai silenzio lungo la strada
	if _zona >= 0 and Partita.in_gioco() and not combattimento and not vinto:
		Suoni.musica(ZONE[_zona][2])
	# panoramica all'ingresso del cimitero di navi
	if not _panoramica_fatta and x > 152.0 and x < 170.0:
		_panoramica_fatta = true
		_panoramica = 3.0
	_panoramica -= delta
	var meta := 1.0
	if _panoramica > 0.0:
		meta = 0.6
	elif z == 3 and nives.raccolta:
		# nelle dune la visuale si allarga con la velocità
		meta = lerpf(1.0, 0.75, clampf((absf(nives.velocity.x) - 10.0 * U) / (12.0 * U), 0.0, 1.0))
	_zoom = move_toward(_zoom, meta, delta * (0.6 if meta < _zoom else 0.4))
	# solo in cima al faro, all'altezza del pianerottolo (y 23), il panorama della terrazza copre i piani lontani:
	# mentre si sale resta il cielo
	var in_cima := x > 656.0 and x < 724.0 and nives.global_position.y < -19.0 * U
	sfondo.terrazza(_sfuma_fondale(delta, in_cima), 699.0 * U)
	camera.zoom = Vector2(_zoom, _zoom)
	var sul_pianerottolo := nives.global_position.y < -20.5 * U
	_riarmo -= delta
	if combattimento and (not is_instance_valid(sentinella) or not sentinella.attivo):
		_sentinella_vinta()
	if _riarmo <= 0.0 and not combattimento and not vinto and sul_pianerottolo and x > ARENA_X0 + 2.0 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_sentinella()
	# oltre la porta: livello superato
	if vinto and not finito and x > ARENA_X1 + 0.8 and sul_pianerottolo:
		finito = true
		Partita.vinci()
