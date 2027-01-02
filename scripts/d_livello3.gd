extends LivelloDeserto
## Bioma D (il deserto di vetro), livello 3: «La Cattedrale del Vento». L'aria sale dalla sabbia e solleva.
##   1. Le prime arcate  (x -14..100)  le correnti che portano in alto, la prima traversata
##   2. Le canne         (x 100..200)  correnti che respirano a tempo, il pozzo d'aria, la discesa di vetro
##   3. Le vele          (x 200..300)  vele girevoli: colpite, spostano il vento da una bocca all'altra
##   4. Le lenti         (x 300..396)  raggi che spazzano il suolo, ripari, vetro da spaccare con la luce
##   5. La navata        (x 396..500)  la salita di corrente in corrente e la lunga discesa
## Poi l'arena della Mantide di Vetro (x 500..528, quota -1). Vinta, la parete di destra va in frantumi.
## Design in docs/bioma_d/d_livello_3.md. Coordinate in unità (U = 29 px), Y verso l'alto.

const CreaturaVento := preload("res://scripts/deserto3/creatura_vento.gd")
const Corrente := preload("res://scripts/deserto3/corrente.gd")
const Vela := preload("res://scripts/deserto3/vela.gd")
const Lente := preload("res://scripts/deserto3/lente.gd")
const Mantide := preload("res://scripts/deserto3/mantide.gd")

const ARENA_X0 := 500.0
const ARENA_X1 := 528.0
const ARENA_Y := -1.0
const FINE_X := 548.0
## Chiazze di sabbia opaca nell'arena: qui la raffica della Mantide spinge poco.
const CHIAZZE := [[504.0, 508.0], [520.0, 524.0]]

const NOMI_ZONE := [
	[-100.0, "Le prime arcate"],
	[100.0, "Le canne"],
	[200.0, "Le vele"],
	[300.0, "Le lenti"],
	[396.0, "La navata"],
]

var nome_livello := "La Cattedrale del Vento"
var finito := false
var _parete_destra: StaticBody2D
var _correnti_arena: Array = []


func _crea_sfondo() -> Node:
	return SfondoCattedrale.new()


func _costruisci() -> void:
	partenza = Vector2(-7, 0)
	tratto_cartelli = 20.0
	armi_da_trovare = ["folgore"]
	zone_nomi = NOMI_ZONE
	for nome in ["vetro", "sabbia", "fragile"]:
		materiali[nome + "_d3"] = [TER_D3, nome, nome, float(_terreno()[nome]["cima_bordo"])]
	materiali["fondo"] = [TER_D3, "sabbia", "scura", 4.0]
	lucidi.append("vetro_d3")
	limiti = Rect2(-14 * U, -100000, (FINE_X + 22.0) * U, 200000)
	_zona1()
	_zona2()
	_zona3()
	_zona4()
	_zona5()
	_arena()
	_raffiche()
	_decori()
	_lanterne()


## Lanterne segrete (docs/gameplay/lanterne-segrete.md): le accende solo la Torcia e sono tutte facoltative.
func _lanterne() -> void:
	_lanterna(Vector2(469, 14.0), "lanterna_vetrata", "rosa")  # la più vicina al boss, per chi torna indietro
	_lanterna_nel_blocco(Vector2(419.25, 14.2), "lanterna_navata", "dischi", "fragile_d3")
	_lanterna(Vector2(227, 13.3), "lanterna_vele", "energia")  # in alto, fuori portata
	_lanterna_mostri(Vector2(278, 18.6), [[_creatura, "libellula", Vector2(281.5, 18.5), {}], [_creatura, "rotolacampo", Vector2(274, 14), {}]], "lampo")


# --- Zona 1: le prime arcate --------------------------------------------------------------

func _zona1() -> void:
	_rett(-22, -14, -12, 24, "vetro_d3")
	_sabbia(-14, 6, 0)
	_vetro(6, 22, 0)
	_salvataggio(Vector2(-3, 0))
	_cartello(-6, "La Cattedrale del Vento. Dove la sabbia ribolle, l'aria sale.")
	_cartello(11, "Entra nella corrente: ti porta in alto. Dalla cima puoi ancora saltare.")
	# la prima corrente: un gradino troppo alto per il doppio salto, senza niente da perdere
	_corrente(18.5, 0, 8.5)
	_vetro(22, 34, 6)
	_creatura("libellula", Vector2(30, 10.5))
	_cartello(31, "In questo livello ci sono nove segreti, tre nelle lanterne. Dalla cima di una corrente guarda anche indietro.")
	_baratro(34, 48, -14)
	# i pilastri con le bocche sono di sabbia: ci si atterra senza scivolare nel vuoto
	_rett(39.5, -30, 44.5, 2, "sabbia_d3")
	_corrente(42, 2, 8.5)
	# segreto 1: dalla cima della corrente, all'indietro
	_rett(35, 10, 40.3, 10.8, "vetro_d3")
	_segreto(Vector2(36.3, 10.8), "d3_cornicione", "rosa")
	_sabbia(48, 58, 6)
	_vetro(58, 70, 6)
	_salvataggio(Vector2(52, 6))
	_creatura("rotolacampo", Vector2(66, 6))
	_cartello(57, "Il Rotolacampo drizza le spine e scoppia: abbattilo prima, o allontanati.")
	_rampa(Vector2(70, 6), Vector2(81, 1), 12.0, "vetro_d3")
	_vetro(81, 92, 1)
	_sabbia(92, 108, 1)
	_creatura("libellula", Vector2(90, 6))
	_cassa(Vector2(96, 2.8), "rosa")


# --- Zona 2: le canne ------------------------------------------------------------------------

func _zona2() -> void:
	_salvataggio(Vector2(102, 1))
	_cartello(101, "Queste correnti respirano. Aspetta sulla bocca: quando la sabbia ribolle, stanno per ripartire.")
	_baratro(108, 129, -16)
	_rett(111.5, -30, 116.5, 0, "sabbia_d3")
	_corrente(114, 0, 8, {"respiro": 1.7, "soffia": 2.6})
	_rett(119.8, -30, 126, 2, "sabbia_d3")
	_corrente(123.5, 2, 9, {"respiro": 1.7, "soffia": 2.6, "fase": 1.8})
	_creatura("libellula", Vector2(119, 11))
	# segreto 2: il pozzo d'aria. In piedi la corrente regge, a sfera si cade fino in fondo
	_rett(129, 1.6, 150, 7, "vetro_d3")
	_rett(129, -1, 143, 1.6, "vetro_d3")
	_rett(129, -16, 156, -1, "vetro_d3")
	_fondo(143, -1, 150, 1.6)
	_segreto(Vector2(144.6, -1), "d3_pozzo", "dischi")
	_copertura(143, -1, 149.4, 1.6)
	_corrente(153, -1, 10.5, {"larghezza": 5.2 * U})
	_salvataggio(Vector2(132.5, 7))
	_creatura("rotolacampo", Vector2(141, 7))
	_creatura("rotolacampo", Vector2(147, 7))
	_cartello(143, "La sfera pesa: raccolta (K), l'aria non la regge.")
	_rett(156, -16, 166, 7, "vetro_d3")
	_rampa(Vector2(166, 7), Vector2(182, -1), 12.0, "vetro_d3")
	_rampa(Vector2(182, -1), Vector2(186, 0.4), 12.0, "vetro_d3")
	_cartello(160, "La discesa è liscia: a sfera si vola oltre il vuoto.")
	_baratro(186, 192, -20)
	_sabbia(192, 204, -1)
	_salvataggio(Vector2(195.5, -1))


# --- Zona 3: le vele ----------------------------------------------------------------------------

func _zona3() -> void:
	_vetro(204, 218, -1)
	_cartello(201, "Colpisci la vela: gira e manda il vento all'altra bocca. I puntini dicono dove soffia.")
	_corrente(202.5, -1, 8, {"gruppo": "a", "lato": 0})
	_rett(196, 5.2, 200.5, 6, "vetro_d3")
	_cassa(Vector2(198, 7.6), "energia")
	_vela(209.5, -1, "a")
	_corrente(215.5, -1, 10, {"gruppo": "a", "lato": 1})
	_vetro(218, 230, 7)
	_sabbia(230, 240, 7)
	_creatura("rotolacampo", Vector2(229, 7))
	_salvataggio(Vector2(233, 7))
	_baratro(240, 268, -14)
	_cartello(233, "Una vela per tre bocche: salta, colpisci, risali.")
	_rett(243, -30, 247, 5, "sabbia_d3")
	_corrente(244.8, 5, 8, {"gruppo": "b", "lato": 0})
	# segreto 3: dalla prima bocca, all'indietro sopra la lanterna
	_rett(235, 12.2, 242.7, 13, "vetro_d3")
	_segreto(Vector2(236.3, 13), "d3_vela", "eco")
	_rett(248.4, -30, 250.2, 5.1, "sabbia_d3")
	_vela(249.3, 5.1, "b")
	_rett(251.6, -30, 256, 5, "sabbia_d3")
	_corrente(253.8, 5, 9, {"gruppo": "b", "lato": 1})
	_creatura("libellula", Vector2(258, 15.5))
	_rett(259.6, -30, 264, 9, "sabbia_d3")
	_corrente(262, 9, 9.5, {"gruppo": "b", "lato": 0})
	_rett(265.6, -30, 267.2, 9.1, "sabbia_d3")
	_vela(266.4, 9.1, "b")
	_sabbia(268, 283, 14)
	_vetro(283, 290, 14)
	_salvataggio(Vector2(271, 14))
	_rampa(Vector2(290, 14), Vector2(302, 8), 12.0, "vetro_d3")


# --- Zona 4: le lenti -----------------------------------------------------------------------------

func _zona4() -> void:
	_sabbia(302, 308, 8)
	_vetro(308, 330, 8)
	_salvataggio(Vector2(304, 8))
	_volta(302, 380, 15.5)
	_cartello(303, "La lente raccoglie il sole. Quando si spegne corri, o fermati sotto una lastra.")
	_lente(Vector2(313, 14.2), Vector2(308, 8), Vector2(320, 8))
	_rett(314, 10.9, 317.4, 11.5, "vetro_d3")
	_lente(Vector2(328, 14.2), Vector2(334, 8), Vector2(321, 8), 1.6)
	_rett(325.6, 10.9, 329, 11.5, "vetro_d3")
	_sabbia(330, 342, 8)
	_vetro(342, 355, 8)
	_salvataggio(Vector2(336, 8))
	_creatura("rotolacampo", Vector2(343, 8))
	# la parete di vetro incrinato: la spacca la lente, se la si accende (o una mina)
	_rett(347, 8, 348.2, 11.5, "fragile_d3")
	_rett(347, 11.5, 348.2, 16, "vetro_d3")
	_lente_a_colpo(Vector2(340.5, 12.2), Vector2(347.2, 9.4))
	_cartello(337, "Questa lente è spenta: colpiscila e guarda dove brucia.")
	# segreto 4: la stessa cosa, ma verso il pavimento
	_rett(355, -14, 366, 4.6, "vetro_d3")
	_rett(355, 7.2, 356, 8, "vetro_d3")
	_rett(356, 7.2, 359, 8, "fragile_d3")
	_rett(359, 7.2, 366, 8, "vetro_d3")
	_fondo(355, 4.6, 366, 7.2)
	_segreto(Vector2(364, 4.6), "d3_lente", "valanga")
	_copertura(354.6, 4.6, 366.4, 7.2)
	_lente_a_colpo(Vector2(364.5, 12.6), Vector2(357.5, 8))
	_vetro(366, 380, 8)
	_lente(Vector2(373, 14.2), Vector2(367, 8), Vector2(379, 8), 0.6)
	_rett(371.4, 10.9, 374.8, 11.5, "vetro_d3")
	_rampa(Vector2(380, 8), Vector2(391, 2), 12.0, "vetro_d3")


# --- Zona 5: la navata ---------------------------------------------------------------------------------

func _zona5() -> void:
	_vetro(391, 397, 2)
	_sabbia(397, 420, 2)
	_salvataggio(Vector2(399, 2))
	_cartello(398, "La navata. Si sale di corrente in corrente.")
	_corrente(409, 2, 10.5)
	_rett(412, 9, 420, 10, "vetro_d3")
	_corrente(414, 10, 9.5, {"respiro": 1.6, "soffia": 2.8})
	_creatura("libellula", Vector2(406, 12))
	_rett(402.5, 16, 411.4, 17, "vetro_d3")
	_corrente(409.6, 17, 9.5, {"respiro": 1.6, "soffia": 2.8, "fase": 1.0})
	_creatura("libellula", Vector2(415, 21))
	# segreto 5: in cima, dalla parte opposta all'uscita
	_rett(399, 24.6, 406, 25.4, "vetro_d3")
	_segreto(Vector2(400.4, 25.4), "d3_guglia", "rosa")
	_rett(413.5, 23, 420, 24, "vetro_d3")
	# segreto 6: ai piedi della navata, la parete falsa
	var falsa := _falsa(420, 2, 421.2, 4.6, "vetro_d3")
	((falsa.get_meta("blocco") as Polygon2D).material as ShaderMaterial).set_shader_parameter("crosta", 0.0)
	_rett(420, 4.6, 432, 24, "vetro_d3")
	_rett(420, -14, 432, 2, "vetro_d3")
	_rett(428, 2, 432, 4.6, "vetro_d3")
	_fondo(421.2, 2, 428, 4.6)
	_segreto(Vector2(426, 2), "d3_parete_falsa", "dischi")
	_officina(Vector2(423.6, 2))
	_copertura(421.2, 2, 428, 4.6)
	_salvataggio(Vector2(422, 24))
	_sabbia(432, 440, 24, 40)
	_creatura("rotolacampo", Vector2(434, 24))
	_cartello(428, "Giù per la grande vetrata.")
	_rampa(Vector2(440, 24), Vector2(466, 9), 14.0, "vetro_d3")
	_vetro(466, 474, 9)
	_creatura("libellula", Vector2(470, 14))
	_rampa(Vector2(474, 9), Vector2(490, ARENA_Y), 12.0, "vetro_d3")
	_sabbia(490, ARENA_X0, ARENA_Y)
	_salvataggio(Vector2(493, ARENA_Y))
	_cassa(Vector2(491.2, ARENA_Y + 1.8), "energia")
	# il passaggio obbligato: la stessa porta de Le Dune Lucide
	var porta := _passaggio_d_arma("folgore", Vector2(497.6, ARENA_Y), "vetro_d3")
	var rif: WeakRef = weakref(porta)
	_lezione_arma("folgore", Vector2(491.6, ARENA_Y), func() -> bool: return rif.get_ref() == null or rif.get_ref().aperto)
	_cartello(488, "Dentro la navata qualcosa affila due lame.")


# --- Arena della Mantide -----------------------------------------------------------------------------

func _arena() -> void:
	_velo(ARENA_X0, ARENA_Y)
	var x := ARENA_X0
	for c in CHIAZZE:
		_vetro(x, c[0], ARENA_Y)
		_sabbia(c[0], c[1], ARENA_Y)
		x = c[1]
	_vetro(x, FINE_X + 24, ARENA_Y)
	for q in [ARENA_X0 + 2.2, ARENA_X1 - 2.2]:
		_correnti_arena.append(_corrente(q, ARENA_Y, 4.6, {"comandata": true}))
	_parete_destra = _rett(ARENA_X1, ARENA_Y, ARENA_X1 + 4, ARENA_Y + 16, "fragile_d3")
	_parete_destra.remove_from_group("fragile")  # la spacca solo la fine dello scontro


## Le bocche dell'arena si svegliano con la raffica della Mantide.
func correnti_arena(si: bool) -> void:
	for c in _correnti_arena:
		c.accesa = si


## Dove soffia il deserto: mai sopra i vuoti da passare con le correnti, che sono già la prova di questo livello.
func _raffiche() -> void:
	raffiche.zone = [[81.0, 106.0, -1.0], [218.0, 239.0, -1.0], [436.0, 492.0, 1.0]]
	_onda(87.5, 1, -1.0)
	_onda(225, 7, -1.0)
	for b in [[80, 1.6], [99, 1], [219.5, 7], [237, 7], [438, 24], [470, 9], [498.5, ARENA_Y], [514, ARENA_Y]]:
		_bandiera(b[0], b[1])
	_cartello(84, "Quando le bandiere si alzano arriva la raffica: sulla sabbia opaca si resiste, dietro l'onda non soffia.")
	_del_deserto("stercorario", Vector2(98, 1))
	_del_deserto("geco", Vector2(163, 7))
	_del_deserto("locusta", Vector2(228, 7), {"col_vento": true})
	_del_deserto("stercorario", Vector2(281, 14))
	_del_deserto("geco", Vector2(394.5, 2))
	_del_deserto("locusta", Vector2(471, 9))


func _decori() -> void:
	for d in [[-8, 0], [12, 0], [27, 6], [62, 6], [86, 1], [105, 1], [137, 7], [161, 7], [199, -1], [225, 7], [238, 7],
			[286, 14], [394, 2], [426, 24], [469, 9], [536, ARENA_Y], [544, ARENA_Y]]:
		_colonna(Vector2(d[0], d[1]))
	for d in [["canna", 3, 0], ["canna", 4.2, 0], ["cocci", 9, 0], ["canna", 55, 6], ["canna_rotta", 56.2, 6],
			["moncone", 68, 6], ["canna", 134, 7], ["canna", 135.1, 7], ["canna_rotta", 136.2, 7],
			["scacciavento", 158.5, 7], ["cocci", 206, -1], ["moncone", 281, 14], ["cocci", 324, 8],
			["cocci", 345, 8], ["canna_rotta", 369, 8], ["canna", 395.5, 2], ["cocci", 418, 2], 
			["moncone", 472, 9], ["colonna_rotta", 532, ARENA_Y], ["cocci", 540, ARENA_Y]]:
		_arredo(d[0], d[1], d[2])
	for d in [[28, 6], [64, 6], [98, 1], [162, 7], [224, 7], [480, 5]]:
		_arco(Vector2(d[0], d[1]))


func _inizia_boss() -> void:
	combattimento = true
	raffiche.ferme = true
	_cancello = _rett(ARENA_X0 - 2.0, ARENA_Y, ARENA_X0, ARENA_Y + 16, "vetro_d3")
	var quota := _cancello.position.y
	_cancello.position.y -= 16 * U
	create_tween().tween_property(_cancello, "position:y", quota, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Suoni.suona("schianto", -4.0)
	camera.limit_left = int(ARENA_X0 * U - U)
	camera.limit_right = int(ARENA_X1 * U + U)
	camera.limit_bottom = int(-(ARENA_Y - 2.0) * U)
	camera.limit_top = camera.limit_bottom - 360
	boss = Mantide.new()
	boss.livello = self
	boss.x_sinistra = ARENA_X0 * U
	boss.x_destra = ARENA_X1 * U
	boss.suolo = u(0, ARENA_Y).y
	add_child(boss)
	boss.sconfitta.connect(_su_boss_sconfitto)
	hud.boss = boss
	hud.avviso("La Mantide di Vetro", 2.5)
	Suoni.musica(musica_boss)


func _camera_libera() -> void:
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	camera.limit_top = int(limiti.position.y)
	camera.limit_bottom = int(limiti.end.y)


func _azzera_arena() -> void:
	if not combattimento or vinto:
		return
	combattimento = false
	_riarmo = 1.0
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	hud.boss = null
	for g in ["proiettile_nemico", "boss_pezzo"]:
		for n in get_tree().get_nodes_in_group(g):
			n.queue_free()
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	correnti_arena(false)
	raffiche.ferme = false
	raffiche.smetti()
	_camera_libera()
	Suoni.musica("")


func _su_boss_sconfitto() -> void:
	vinto = true
	raffiche.smetti()
	hud.boss = null
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	_camera_libera()
	hud.avviso("La vetrata va in frantumi: fuori ruggisce la tempesta", 3.0)
	Suoni.musica("")
	Suoni.suona("schianto", 0.0, 0.7)
	Suoni.suona("geode", 0.0, 0.8)
	Effetti.scuoti(0.7)
	Effetti.crollo(self, _parete_destra)
	_parete_destra.queue_free()


func _finisci() -> void:
	finito = true
	hud.avviso("Verso l'Ultima Duna", 2.0)
	await get_tree().create_timer(1.0).timeout
	Partita.vinci()


# --- Costruttori ------------------------------------------------------------------------------

## Vetro lucido (si scivola) e sabbia opaca (si tiene).
func _vetro(x0: float, x1: float, y: float, profondita := 14.0) -> StaticBody2D:
	return _suolo(x0, x1, y, "vetro_d3", profondita)


func _sabbia(x0: float, x1: float, y: float, profondita := 14.0) -> StaticBody2D:
	return _suolo(x0, x1, y, "sabbia_d3", profondita)


func _creatura(specie: String, pos: Vector2, opzioni := {}) -> Node2D:
	var c := CreaturaVento.new()
	c.specie = specie
	c.ricompare = ricompaiono
	for k in opzioni:
		c.set(k, opzioni[k])
	c.position = u(pos.x, pos.y)
	add_child(c)
	return c


func _corrente(x: float, y: float, alta: float, opzioni := {}) -> Node2D:
	var c := Corrente.new()
	c.altezza = alta * U
	for k in opzioni:
		c.set(k, opzioni[k])
	c.position = u(x, y)
	add_child(c)
	return c


func _vela(x: float, y: float, gruppo: String) -> Node2D:
	var v := Vela.new()
	v.gruppo = gruppo
	v.position = u(x, y)
	add_child(v)
	return v


## Lente che spazza il suolo da `da` ad `a`.
func _lente(pos: Vector2, da: Vector2, a: Vector2, fase := 0.0) -> Node2D:
	var l := Lente.new()
	l.da = u(da.x, da.y)
	l.a = u(a.x, a.y)
	l.fase = fase
	l.position = u(pos.x, pos.y)
	add_child(l)
	return l


## Lente spenta: colpita, brucia una volta il punto `a`.
func _lente_a_colpo(pos: Vector2, a: Vector2) -> Node2D:
	var l := Lente.new()
	l.a_colpo = true
	l.a = u(a.x, a.y)
	l.position = u(pos.x, pos.y)
	add_child(l)
	return l


## Roccia davanti a una camera nascosta: da fuori non si vede niente, svanisce quando Nives entra.
func _copertura(x0: float, y0: float, x1: float, y1: float) -> void:
	var c := Copertura.new()
	c.rett = Rect2(u(x0, y1), Vector2(x1 - x0, y1 - y0) * U)
	var poli := Polygon2D.new()
	var giu := Vector2(0, 1.4 * U)  # copre anche la crosta di sale del pavimento della camera
	poli.polygon = PackedVector2Array([c.rett.position, c.rett.position + Vector2(c.rett.size.x, 0), c.rett.end + giu, c.rett.position + Vector2(0, c.rett.size.y) + giu])
	var mat: ShaderMaterial = _materiale("vetro_d3", 29.0, false).duplicate()
	mat.set_shader_parameter("riempimento", true)
	mat.set_shader_parameter("linea_cima", Vector4(c.rett.position.x, c.rett.position.y, c.rett.end.x, c.rett.position.y))
	poli.material = mat
	c.add_child(poli)
	c.z_index = 3
	add_child(c)


class Copertura extends Node2D:
	var rett: Rect2

	func _process(delta: float) -> void:
		var n := get_tree().get_first_node_in_group("giocatrice") as Node2D
		var dentro := n != null and rett.grow(4.0).has_point(n.global_position + Vector2(0, -12))
		modulate.a = move_toward(modulate.a, 0.0 if dentro else 1.0, delta * 4.0)


## Volta naturale: vetro pieno da y in su, con le costole curve e le punte che pendono.
func _volta(x0: float, x1: float, y: float) -> void:
	_rett(x0, y, x1, y + 14.0, "vetro_d3")
	_strato_volta(x0, x1, y)


func _strato_volta(x0: float, x1: float, y: float) -> void:
	var tex: Texture2D = load(TER_D3 + "volta.png")
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.region_rect = Rect2(fposmod(x0 * U, tex.get_width()), 0, (x1 - x0) * U, tex.get_height())
	s.position = u(x0, y) - Vector2(0, float(_terreno()["volta"]["corpo"]) - 2.0)
	add_child(s)


func _arredo(nome: String, x: float, y: float, z := -1) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(OGG_D3 + nome + ".png")
	s.offset.y = -s.texture.get_height() * 0.5 + 3.0
	if nome == "canna_rotta":
		# nel disegno il pezzo di sopra è staccato e resterebbe a mezz'aria: si usa solo quello piantato a terra
		s.region_enabled = true
		s.region_rect = Rect2(0, 31, s.texture.get_width(), s.texture.get_height() - 31)
		s.offset.y = -s.region_rect.size.y * 0.5 + 3.0
	s.position = u(x, y)
	s.z_index = z
	s.modulate = Color(0.82, 0.74, 0.78)  # un po' smorzati: non sono piattaforme
	add_child(s)
	return s


## Colonna a canne d'organo dietro al percorso (solo decoro).
func _colonna(pos: Vector2, fusti := 3) -> void:
	var nodo := Node2D.new()
	nodo.position = u(pos.x, pos.y)
	nodo.z_index = -3
	nodo.modulate = Color(0.5, 0.4, 0.48)
	add_child(nodo)
	var y := 3.0
	for nome in ["base"] + range(fusti).map(func(_i): return "fusto") + ["capitello"]:
		var s := Sprite2D.new()
		s.texture = load(OGG_D3 + nome + ".png")
		y -= s.texture.get_height() * 0.5
		s.position.y = y
		y -= s.texture.get_height() * 0.5
		nodo.add_child(s)


## Arco di vetro sullo sfondo vicino (solo decoro).
func _arco(pos: Vector2) -> void:
	var s := _arredo("arco", pos.x, pos.y, -3)
	s.scale = Vector2(1.6, 1.6)
	s.modulate = Color(0.42, 0.33, 0.42)


const TER_D3 := "res://assets/d_3_cattedrale/terreno/"
const OGG_D3 := "res://assets/d_3_cattedrale/oggetti/"
static var _info := {}


static func _terreno() -> Dictionary:
	if _info.is_empty():
		_info = JSON.parse_string(FileAccess.get_file_as_string(TER_D3 + "terreno.json"))
	return _info


# --- Andamento ---------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var x := nives.global_position.x / U
	if Partita.in_gioco() and not combattimento and not vinto:
		Suoni.musica(musica_livello)
	sfondo.arena(_sfuma_fondale(delta, x > ARENA_X0 - ANTICIPO_ARENA and x < ARENA_X1 + 2.0), (ARENA_X0 + ARENA_X1) * 0.5 * U)
	_riarmo -= delta
	if _riarmo <= 0.0 and not combattimento and not vinto and x > ARENA_X0 + 1.5 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_boss()
	if vinto and not finito and x > FINE_X:
		_finisci()


## Sfondo: il tramonto, le grandi arcate, le punte in primo piano; nell'arena la navata della cattedrale
## (assets/d_3_cattedrale/fondali, da tools/ritaglia_d3.py).
class SfondoCattedrale extends Sfondo:
	var _sala: CanvasLayer
	var _centro := 0.0

	func _ready() -> void:
		# la classe madre si aspetta questi due strati
		_terrazza = CanvasLayer.new()
		_terrazza.visible = false
		add_child(_terrazza)
		_interno = CanvasLayer.new()
		_interno.visible = false
		add_child(_interno)
		_strato(-10, "tramonto", 0.05, 0.0)
		_strato(-8, "arcate", 0.2, 0.0)
		_piani[-1][0].modulate = Color(0.6, 0.5, 0.6)
		_sala = CanvasLayer.new()
		_sala.layer = -7
		_sala.visible = false
		add_child(_sala)
		var s := Sprite2D.new()
		s.texture = load("res://assets/d_3_cattedrale/fondali/arena.png")
		s.centered = false
		s.position.y = -32.0
		_sala.add_child(s)
		_strato(2, "primo_piano", 1.05, 0.0)
		var h: float = load("res://assets/d_3_cattedrale/fondali/primo_piano.png").get_height()
		_piani[-1][4] = 360.0 - h * 0.5
		_piani[-1][0].modulate = Color(0.7, 0.6, 0.66)

	func _strato(livello: int, nome: String, fx: float, quota: float) -> void:
		var cl := CanvasLayer.new()
		cl.layer = livello
		add_child(cl)
		var tex: Texture2D = load("res://assets/d_3_cattedrale/fondali/%s.png" % nome)
		var nodo := Node2D.new()
		cl.add_child(nodo)
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = false
		sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		sp.region_enabled = true
		sp.region_rect = Rect2(0, 0, tex.get_width() * 3, tex.get_height())
		nodo.add_child(sp)
		muovi_cielo(sp, "res://assets/d_3_cattedrale/fondali/" + nome)
		_piani.append([nodo, fx, 0.0, float(tex.get_width()), quota])

	## La sala della Mantide (k da 0 a 1), centrata su `centro` (pixel del livello).
	func arena(k: float, centro: float) -> void:
		_centro = centro
		_sala.visible = k > 0.0
		_sala.get_child(0).modulate.a = k

	func _process(delta: float) -> void:
		super._process(delta)
		if camera and _sala.visible:
			var dx := camera.get_screen_center_position().x - _centro
			_sala.get_child(0).position.x = clampf(-80.0 - dx * 0.5, -160.0, 0.0)
