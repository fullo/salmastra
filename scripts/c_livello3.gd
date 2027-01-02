extends LivelloBase
## Bioma C (la grotta), livello 3: «Il Geode». Camere di cristallo dove ci si regge solo sul suono.
##   1. La crepa           (x -14..104)  il primo diapason e le prime piattaforme che risuonano
##   2. Le lame            (x 104..206)  punte di cristallo, Lepismi sulle volte, scivolo d'agata a sfera
##   3. Gli specchi        (x 206..304)  diapason nascosti, da raggiungere deviando i colpi
##   4. Le campane         (x 304..404)  le Campane vive feriscono con l'onda ma tengono su i cristalli
##   5. Il cuore del geode (x 404..500)  la traversata lunga, contro il tempo
## Poi l'arena del Cervo Volante di Quarzo (x 500..528, quota -1). Vinto, la parete di destra va in
## frantumi e apre il passaggio verso il Muro di Luce.
## Design in docs/bioma_c/c_livello_3.md. Coordinate in unità (U = 29 px), Y verso l'alto.

const Creatura := preload("res://scripts/c3_creatura.gd")
const Diapason := preload("res://scripts/c3_diapason.gd")
const PiattaformaRisonante := preload("res://scripts/c3_piattaforma.gd")
const Specchio := preload("res://scripts/c3_specchio.gd")
const Punte := preload("res://scripts/c3_punte.gd")
const Cervo := preload("res://scripts/c3_cervo.gd")

const ARENA_X0 := 500.0
const ARENA_X1 := 528.0
const ARENA_Y := -1.0
const FINE_X := 548.0

const ZONE := [
	[-100.0, "La crepa"],
	[104.0, "Le lame"],
	[206.0, "Gli specchi"],
	[304.0, "Le campane"],
	[404.0, "Il cuore del geode"],
]

var nome_livello := "Il Geode"
var boss: Node2D
var combattimento := false
var vinto := false
var finito := false
var _zona := -1
var _cancello: StaticBody2D
var _parete_destra: StaticBody2D
var _crepe_pareti := {-1.0: 0, 1.0: 0}
var _riarmo := 0.0


func _crea_sfondo() -> Node:
	return SfondoGeode.new()


func _costruisci() -> void:
	partenza = Vector2(-7, 0)
	tratto_cartelli = 20.0
	armi_da_trovare = ["eco"]  # chi non ha finito di assemblarla nei livelli prima la completa qui
	massi_viola = true
	limiti = Rect2(-14 * U, -100000, (FINE_X + 22.0) * U, 200000)
	_zona1()
	_zona2()
	_zona3()
	_zona4()
	_zona5()
	_arena()
	_decori()
	_lanterne()


## Lanterne segrete (docs/gameplay/lanterne-segrete.md): le accende solo la Torcia e sono tutte facoltative.
func _lanterne() -> void:
	_lanterna_nel_blocco(Vector2(121.5, 8.25), "lanterna_murata", "dischi", "fragile_c3")
	_lanterna(Vector2(97.5, 9.6), "lanterna_alta", "energia", "catena", 3.4)  # in alto, fuori portata
	_lanterna(Vector2(484, 7.0), "lanterna_discesa", "rosa", "catena", 5.5)  # la più vicina al boss, per chi torna indietro
	_lanterna_mostri(Vector2(354, 8.7), [[_cavernicolo, "nottola", Vector2(357.5, 11.5), {}], [_cavernicolo, "grillo", Vector2(362, 4), {}]],
		"lampo", "catena", 2.3)


func _dopo_nives() -> void:
	nives.limite_caduta = 30.0 * U
	Partita.vita_persa.connect(_dopo_vita_persa)
	Partita.fine_partita.connect(_dopo_vita_persa)


## Chiamata da gioco.gd quando si preme Invio sul titolo.
func inizio() -> void:
	_zona = -1


# --- Zona 1: la crepa ---------------------------------------------------------------------

func _zona1() -> void:
	_rett(-22, -14, -12, 24, "geode")
	_volta(-12, 60, 9)
	_suolo(-14, 24, 0, "geode")
	_salvataggio(Vector2(-3, 0))
	_cartello(-6, "Il Geode. Qui i cristalli esistono solo finché risuonano.")
	_cartello(15, "Colpisci il diapason: finché suona, le piattaforme tracciate a puntini diventano solide.")
	# la buca di prova: chi cade risale senza perdere niente
	_diapason(21, 0, "a", 7.0)
	_suolo(24, 40, -2.4, "geode")
	_risonante(26.6, 0.3, "a", "piccola")
	_risonante(31.5, 0.9, "a")
	_risonante(36.6, 0.5, "a", "piccola")
	_premio(Vector2(32, -1.8), "energia")
	_suolo(40, 54, 0, "geode")
	_cartello(41, "In questo livello ci sono nove segreti, tre nelle lanterne. Dove i puntini vanno in alto, qualcosa c'è.")
	_creatura("lepisma", Vector2(48, 0))
	_rampa(Vector2(54, 0), Vector2(62, 3), 12.0, "geode")
	_volta(60, 104, 13.5)
	# il primo baratro vero
	_suolo(62, 68, 3, "geode")
	_salvataggio(Vector2(63.5, 3))
	_diapason(66, 3, "b", 8.0)
	_baratro(68, 86, -12)
	_risonante(71.5, 3.0, "b")
	_risonante(77, 3.8, "b")
	_risonante(82.5, 3.4, "b")
	_suolo(86, 116, 3, "geode")
	_diapason(90.4, 3, "b", 8.0)  # per chi torna indietro
	# segreto 1: i puntini che salgono, col tempo che resta
	_risonante(87.2, 6.0, "b", "piccola")
	_rett(89.6, 7.6, 94.5, 8.6, "geode")
	_segreto(Vector2(93, 8.6), "c3_mensola", "eco")
	_cavernicolo("grillo", Vector2(98, 3))
	_cassa(Vector2(101, 4.8), "rosa")


# --- Zona 2: le lame -----------------------------------------------------------------------

func _zona2() -> void:
	_volta(104, 150, 9)
	_salvataggio(Vector2(106, 3))
	_cartello(105, "Il Lepisma inarca il dorso a specchio e rimanda i colpi: aspetta che riparta, o rovescialo con un colpo a terra.")
	_creatura("lepisma", Vector2(113, 9), {"superficie": "volta"})
	_suolo(116, 119.5, 1, "geode")
	_punte(116, 119.5, 1)
	_suolo(119.5, 127, 3, "geode")
	_creatura("lepisma", Vector2(123, 3))
	_suolo(127, 131.5, 1, "geode")
	_punte(127, 131.5, 1)
	_creatura("lepisma", Vector2(134, 9), {"superficie": "volta"})
	# segreto 2: il cristallo incrinato nel pavimento, colpo a terra; sotto, una camera
	_rett(131.5, -14, 132.5, 3, "geode")
	_rett(132.5, 2.2, 134.5, 3, "geode")
	_rett(134.5, 2.2, 137, 3, "fragile_c3")
	_rett(137, 2.2, 142, 3, "geode")
	_fondo(132.5, -1, 142, 2.2, "geode")
	_rett(132.5, -14, 142, -1, "geode")
	_segreto(Vector2(140, -1), "c3_camera", "dischi")
	_cristalli(Vector2(133.6, -1), "gruppo_1")
	_copertura(132.5, -1, 142, 2.2)
	_rett(142, -14, 154, 3, "geode")
	# il passaggio basso e lo scivolo d'agata
	_rett(144, 4.35, 154, 10, "geode")
	_strato_volta(144, 154, 4.35)
	_cartello(140, "Passaggio basso: raccogliti a sfera (K) e lasciati andare sull'agata.")
	_volta(150, 206, 10)
	_rampa(Vector2(154, 3), Vector2(170, -4), 12.0, "agata")
	_suolo(170, 177, -4, "agata")
	_rampa(Vector2(177, -4), Vector2(182, -2.4), 12.0, "agata")
	_baratro(182, 190, -20)
	_suolo(190, 228, -4, "geode")
	_salvataggio(Vector2(192.5, -4))
	# segreto 3: si torna indietro, sopra il salto
	_diapason(198, -4, "c", 8.0)
	_risonante(195, -1.6, "c", "piccola")
	_risonante(191.4, 0.6, "c", "piccola")
	_rett(183.5, 2.0, 188.5, 3.0, "geode")
	_segreto(Vector2(185, 3.0), "c3_ritorno", "rosa")
	_creatura("lepisma", Vector2(203, -4))
	_cavernicolo("nottola", Vector2(200, 10))


# --- Zona 3: gli specchi ----------------------------------------------------------------------

func _zona3() -> void:
	_volta(206, 246, 7.5)
	_cartello(208, "Uno specchio devia i tuoi colpi. Segui i puntini di luce: dove vanno a finire?")
	# il diapason è in una nicchia alta: ci si arriva solo col raggio, specchio dopo specchio
	_rett(206.5, 2.4, 212, 3.2, "geode")
	_rett(212, 2.4, 212.8, 4.0, "geode")
	_diapason(209.5, 3.2, "d", 9.0)
	_specchio(Vector2(218.5, -4), 0, Vector2(218.5, 5.8))
	_specchio(Vector2(218.5, 7.5), 2, Vector2(209.5, 5.0), true)
	_risonante(223.0, -1.6, "d", "piccola")
	_risonante(226.2, 0.8, "d", "piccola")
	_rett(228, -16, 232, 3.0, "geode")
	_suolo(232, 246, 0, "geode")
	_salvataggio(Vector2(234.5, 0))
	_cavernicolo("chiocciola", Vector2(240, 0))
	_volta(246, 270, 12.5)
	# il baratro con lo specchio in mezzo: il diapason sta in alto, dall'altra parte
	_baratro(246, 264, -16)
	_cartello(241, "Lo specchio in mezzo al vuoto manda la luce lassù.")
	_rett(253.6, -20, 256.6, 0, "geode")
	_specchio(Vector2(255.1, 0), 0, Vector2(262.6, 7.0))
	_risonante(249.6, 0.4, "e")
	_risonante(260.4, 0.5, "e")
	_rett(261.2, 4.4, 267, 5.2, "geode")
	_diapason(262.6, 5.2, "e", 9.0)
	_suolo(264, 280, 0, "geode")
	# segreto 4: accanto al diapason, da dietro
	_risonante(269.2, 2.6, "e", "piccola")
	_segreto(Vector2(265.6, 5.2), "c3_specchio", "eco")
	_volta(270, 304, 10)
	_creatura("lepisma", Vector2(275, 10), {"superficie": "volta"})
	_creatura("lepisma", Vector2(274, 0))
	_cassa(Vector2(278, 1.8), "dischi")
	_rampa(Vector2(280, 0), Vector2(290, 4), 12.0, "geode")
	_suolo(290, 312, 4, "geode")
	_punte(293, 296, 4)
	_cavernicolo("grillo", Vector2(300, 4))


# --- Zona 4: le campane -------------------------------------------------------------------------

func _zona4() -> void:
	_salvataggio(Vector2(306, 4))
	_volta(304, 322, 11)
	_cartello(303, "Le Campane vive: il rintocco ferisce, ma i cristalli vicini gli rispondono. Non averne fretta.")
	_baratro(312, 350, -12)
	_campana(Vector2(316.5, 11))
	_risonante(315.4, 4.2, "")
	_risonante(321.0, 4.8, "")
	_rett(324.5, -20, 330.5, 4.6, "geode")
	_salvataggio(Vector2(326, 4.6))
	# segreto 5: sopra il pilastro, dietro la volta più bassa
	_volta(322, 331, 17)
	_risonante(329.8, 7.2, "", "piccola")
	_risonante(327.4, 9.8, "", "piccola")
	_rett(322, 11, 325.4, 12.0, "geode")
	_segreto(Vector2(323.6, 12.0), "c3_campanile", "valanga")
	_volta(331, 366, 11.5)
	_campana(Vector2(334.5, 11.5))
	_risonante(333.6, 5.0, "")
	_risonante(339.2, 5.6, "")
	_campana(Vector2(343.5, 11.5))
	_risonante(344.8, 5.0, "")
	_suolo(348.6, 366, 4, "geode")
	_salvataggio(Vector2(351, 4))
	_creatura("lepisma", Vector2(358, 4))
	_cassa(Vector2(362, 5.8), "energia")
	_volta(366, 404, 6.5)
	_rampa(Vector2(366, 4), Vector2(379, -2), 12.0, "agata")
	_suolo(379, 412, -2, "geode")
	_campana(Vector2(388, 6.5), false)
	_creatura("lepisma", Vector2(393, -2))
	_punte(396, 399, -2)


# --- Zona 5: il cuore del geode ---------------------------------------------------------------------

func _zona5() -> void:
	_volta(404, 446, 9)
	_salvataggio(Vector2(406, -2))
	_cartello(404, "Una nota sola per tutta la traversata. Corri finché dura.")
	_diapason(409.5, -2, "h", 8.0)
	_baratro(412, 446, -18)
	_risonante(415.4, -2.0, "h")
	_risonante(420.6, -1.0, "h", "piccola")
	_risonante(425.6, -0.2, "h")
	_creatura("lepisma", Vector2(424, 9), {"superficie": "volta"})
	_rett(429.2, -22, 433.2, 0.4, "geode")
	_diapason(431.4, 0.4, "i", 6.0, "h")
	_risonante(436.6, 0.6, "i")
	_risonante(441.8, 1.4, "i", "piccola")
	_cavernicolo("nottola", Vector2(438, 9))
	_volta(446, 500, 13)
	_suolo(445.4, 466, 1, "geode")
	_salvataggio(Vector2(447.5, 1))
	_diapason(450, 1, "i", 6.0)  # per chi torna indietro
	_creatura("lepisma", Vector2(456, 1))
	_cavernicolo("chiocciola", Vector2(460, 1))
	# segreto 6: la parete falsa nel gradino
	var falsa := _falsa(466, 1, 467.2, 3.1, "geode")
	((falsa.get_meta("blocco") as Polygon2D).material as ShaderMaterial).set_shader_parameter("crosta", 0.0)
	_rett(466, 3.1, 473, 3.6, "geode")
	_fondo(467.2, 1, 473, 3.1, "geode")
	_rett(466, -14, 473, 1, "geode")
	_segreto(Vector2(471, 1), "c3_parete_falsa", "dischi")
	_officina(Vector2(469.2, 1))
	_copertura(467.2, 1, 473, 3.1)
	_rett(473, -14, 478, 3.6, "geode")
	_rampa(Vector2(478, 3.6), Vector2(490, ARENA_Y), 12.0, "agata")
	_suolo(490, FINE_X + 24, ARENA_Y, "geode")
	_salvataggio(Vector2(493, ARENA_Y))
	_cassa(Vector2(491.4, ARENA_Y + 1.8), "energia")
	# il passaggio obbligato: lo stesso cristallo muto de La Gola Buia, grande quanto il varco
	var muto: WeakRef = weakref(_passaggio_d_arma("eco", Vector2(497.2, ARENA_Y), "geode", 15.0))
	_lezione_arma("eco", Vector2(492.8, ARENA_Y), func() -> bool: return muto.get_ref() == null)
	_cartello(488, "La luce scende dall'alto. Qualcosa, là dentro, affila il quarzo.")


# --- Arena del Cervo Volante ----------------------------------------------------------------------------

func _arena() -> void:
	_velo(ARENA_X0, ARENA_Y)
	# niente diapason qui: fermerebbe i tiri. Le piattaforme rispondono agli schianti e ai tonfi del Cervo
	_risonante(ARENA_X0 + 7.5, ARENA_Y + 3.3, "arena")
	_risonante(ARENA_X1 - 7.5, ARENA_Y + 3.3, "arena")
	_parete_destra = _rett(ARENA_X1, ARENA_Y, ARENA_X1 + 4, ARENA_Y + 16, "parete_c3")
	_volta(ARENA_X1 + 4, FINE_X + 24, ARENA_Y + 8)


func _decori() -> void:
	for d in [["gruppo_1", 5, 0], ["geode_rotto", 11, 0], ["gruppo_2", 45, 0], ["gruppo_1", 90, 3],
			["geode_rotto", 110, 3], ["gruppo_2", 174, -4], ["telescopio", 207.5, -4], ["gruppo_1", 215, -4],
			["gruppo_2", 243.5, 0], ["geode_rotto", 271, 0], ["gruppo_1", 298, 4], ["gruppo_2", 309.5, 4],
			["gruppo_1", 355, 4], ["geode_rotto", 383, -2], ["gruppo_2", 402, -2], ["gruppo_1", 451, 1],
			["geode_rotto", 475.5, 3.6], ["gruppo_2", 536, ARENA_Y], ["gruppo_1", 543, ARENA_Y]]:
		_cristalli(Vector2(d[1], d[2]), d[0])
	_trave(234.4, 0, 7.5)
	_trave(375.6, -0.7, 6.5, true)
	_trave(450.4, 1, 13)


func _inizia_boss() -> void:
	combattimento = true
	_cancello = _rett(ARENA_X0 - 2.0, ARENA_Y, ARENA_X0, ARENA_Y + 16, "parete_c3")
	var quota := _cancello.position.y
	_cancello.position.y -= 16 * U
	create_tween().tween_property(_cancello, "position:y", quota, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Suoni.suona("schianto", -4.0)
	camera.limit_left = int(ARENA_X0 * U - U)
	camera.limit_right = int(ARENA_X1 * U + U)
	camera.limit_bottom = int(-(ARENA_Y - 2.0) * U)
	camera.limit_top = camera.limit_bottom - 360
	_crepe_pareti = {-1.0: 0, 1.0: 0}
	boss = Cervo.new()
	boss.livello = self
	boss.x_sinistra = ARENA_X0 * U
	boss.x_destra = ARENA_X1 * U
	boss.suolo = u(0, ARENA_Y).y
	add_child(boss)
	boss.sconfitta.connect(_su_boss_sconfitto)
	hud.boss = boss
	hud.avviso("Il Cervo Volante di Quarzo", 2.5)
	Suoni.musica("grotta_boss")


## Lo schianto del Cervo contro una parete (verso -1 a sinistra, 1 a destra): la parete si incrina e
## le piattaforme dell'arena risuonano.
func parete_colpita(verso: float) -> void:
	_crepe_pareti[verso] = mini(_crepe_pareti[verso] + 1, 4)
	var x := ARENA_X1 if verso > 0.0 else ARENA_X0
	var p := _parete_destra if verso > 0.0 else _cancello
	if is_instance_valid(p):
		(p.get_meta("blocco") as Polygon2D).modulate = Color.WHITE.lerp(Color(1.5, 1.25, 1.6), _crepe_pareti[verso] * 0.25)
	for i in 4:
		Effetti.scintille(self, u(x, ARENA_Y + 1.0 + i * 0.8), Color(0.9, 0.7, 1.0))
	arena_risuona()


func arena_risuona() -> void:
	for r in get_tree().get_nodes_in_group("piattaforma_risonante"):
		if r.gruppo == "arena":
			r.risuona(6.0)


func _camera_libera() -> void:
	camera.limit_left = int(limiti.position.x)
	camera.limit_right = int(limiti.end.x)
	camera.limit_top = int(limiti.position.y)
	camera.limit_bottom = int(limiti.end.y)


func _dopo_vita_persa() -> void:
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
	(_parete_destra.get_meta("blocco") as Polygon2D).modulate = Color.WHITE
	_camera_libera()
	Suoni.musica("")


func _su_boss_sconfitto() -> void:
	vinto = true
	hud.boss = null
	if is_instance_valid(_cancello):
		_cancello.queue_free()
	_camera_libera()
	hud.avviso("La parete va in frantumi: di là filtra una luce", 3.0)
	Suoni.musica("")
	Suoni.suona("schianto", 0.0, 0.7)
	Suoni.suona("geode", 0.0, 0.8)
	Effetti.scuoti(0.7)
	Effetti.crollo(self, _parete_destra)
	_parete_destra.queue_free()


func _finisci() -> void:
	finito = true
	hud.avviso("Verso il Muro di Luce", 2.0)
	await get_tree().create_timer(1.0).timeout
	Partita.vinci()


# --- Costruttori ------------------------------------------------------------------------------

func _creatura(specie: String, pos: Vector2, opzioni := {}) -> Node2D:
	var c := Creatura.new()
	c.specie = specie
	c.ricompare = ricompaiono
	for k in opzioni:
		c.set(k, opzioni[k])
	c.position = u(pos.x, pos.y)
	add_child(c)
	return c


## Campana: dove i cristalli dipendono da lei torna dopo sei secondi (nessun passaggio resta chiuso).
func _campana(pos: Vector2, torna := true) -> Node2D:
	return _creatura("campana", pos, {"ricompare": torna, "torna_dopo": 6.0})


func _diapason(x: float, y: float, gruppo: String, durata: float, anche := "") -> Node2D:
	var d := Diapason.new()
	d.gruppo = gruppo
	d.anche = anche
	d.durata = durata
	d.position = u(x, y)
	add_child(d)
	return d


## Piattaforma risonante centrata in x col piano a quota y; senza gruppo risponde solo alle Campane.
func _risonante(x: float, y: float, gruppo: String, misura := "grande") -> Node2D:
	var p := PiattaformaRisonante.new()
	p.gruppo = gruppo
	p.misura = misura
	p.position = u(x, y)
	add_child(p)
	return p


func _specchio(pos: Vector2, posa: int, uscita: Vector2, capovolto := false) -> Node2D:
	var s := Specchio.new()
	s.posa = posa
	s.uscita = u(uscita.x, uscita.y)
	s.capovolto = capovolto
	s.position = u(pos.x, pos.y)
	add_child(s)
	return s


func _punte(x0: float, x1: float, y: float, volta := false) -> void:
	var p := Punte.new()
	p.larghezza = (x1 - x0) * U
	p.volta = volta
	p.position = u((x0 + x1) * 0.5, y)
	add_child(p)


## Roccia davanti a una camera nascosta: da fuori non si vede niente, svanisce quando Nives entra.
func _copertura(x0: float, y0: float, x1: float, y1: float) -> void:
	var c := Copertura.new()
	c.rett = Rect2(u(x0, y1), Vector2(x1 - x0, y1 - y0) * U)
	var poli := Polygon2D.new()
	var giu := Vector2(0, 1.4 * U)  # copre anche la crosta di sale del pavimento della camera
	poli.polygon = PackedVector2Array([c.rett.position, c.rett.position + Vector2(c.rett.size.x, 0), c.rett.end + giu, c.rett.position + Vector2(0, c.rett.size.y) + giu])
	var mat: ShaderMaterial = _materiale("geode", 29.0, false).duplicate()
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


## Volta della grotta: roccia piena da y in su, col bordo di cristalli che pende.
func _volta(x0: float, x1: float, y: float) -> void:
	_rett(x0, y, x1, y + 14.0, "geode")
	_strato_volta(x0, x1, y)


func _strato_volta(x0: float, x1: float, y: float) -> void:
	var tex: Texture2D = load(TER + "volta.png")
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.region_rect = Rect2(fposmod(x0 * U, tex.get_width()), 0, (x1 - x0) * U, tex.get_height())
	s.position = u(x0, y) - Vector2(0, float(_terreno()["volta"]["corpo"]) - 2.0)
	add_child(s)


func _cristalli(pos: Vector2, nome: String) -> void:
	var s := Sprite2D.new()
	s.texture = load(OGG + nome + ".png")
	s.offset.y = -s.texture.get_height() * 0.5 + 3.0
	s.position = u(pos.x, pos.y)
	s.z_index = -1
	s.modulate = Color(0.86, 0.8, 0.9)  # un po' smorzati: non sono piattaforme
	add_child(s)


## Trave di cristallo sullo sfondo (solo decoro), dal suolo alla volta: x è lo spigolo del piede. Il disegno è
## inclinato di 45 gradi: il pezzo di sotto sta fermo, quello di sopra scorre lungo la trave, in mezzo si ripete il fusto.
func _trave(x: float, suolo: float, volta: float, specchia := false) -> void:
	var tex: Texture2D = load(OGG + "trave.png")
	var nodo := Node2D.new()
	nodo.position = u(x, suolo) + Vector2(0, 8)  # gli attacchi entrano un po' nella roccia
	nodo.scale.x = -1.0 if specchia else 1.0
	nodo.z_index = -3
	nodo.modulate = Color(0.42, 0.36, 0.5)
	add_child(nodo)
	var scorri := maxf(0.0, roundf((volta - suolo) * U + 16.0 - tex.get_height()))
	const TAGLIO := -40.0  # distanza dall'angolo in alto a sinistra, misurata lungo la trave (x - y)
	var pezzi := ceili(scorri / 60.0)
	var passo := scorri / maxi(pezzi, 1)
	_tratto_trave(nodo, tex, -400.0, TAGLIO, 0.0)
	for i in pezzi:
		_tratto_trave(nodo, tex, TAGLIO, TAGLIO + passo * 2.0, passo * i)
	_tratto_trave(nodo, tex, TAGLIO, 400.0, scorri)


func _tratto_trave(nodo: Node2D, tex: Texture2D, da: float, a: float, sposta: float) -> void:
	var l := Vector2(tex.get_size())
	var intero := PackedVector2Array([Vector2.ZERO, Vector2(l.x, 0), l, Vector2(0, l.y)])
	var fascia := PackedVector2Array([Vector2(da - 400, -400), Vector2(a - 400, -400), Vector2(a + 400, 400), Vector2(da + 400, 400)])
	for forma in Geometry2D.intersect_polygons(intero, fascia):
		var p := Polygon2D.new()
		p.texture = tex
		p.polygon = forma
		p.uv = forma
		p.position = Vector2(sposta, -l.y - sposta)
		nodo.add_child(p)


const TER := "res://assets/c_3_geode/terreno/"
const OGG := "res://assets/c_3_geode/oggetti/"
## materiale del gioco -> [cima, riempimento]
const MATERIALI := {"geode": ["geode", "geode"], "agata": ["agata", "agata"],
	"fragile_c3": ["fragile_c3", "fragile_c3"], "parete_c3": ["fragile_c3", "fragile_c3"]}
static var _info := {}


static func _terreno() -> Dictionary:
	if _info.is_empty():
		_info = JSON.parse_string(FileAccess.get_file_as_string(TER + "terreno.json"))
	return _info


func _materiale(tipo: String, mezza: float, crosta := true) -> ShaderMaterial:
	if not MATERIALI.has(tipo):
		return super._materiale(tipo, mezza, crosta)
	var chiave := "%s_%d_%s" % [tipo, int(mezza), crosta]
	if _materiali.has(chiave):
		return _materiali[chiave]
	var nomi: Array = MATERIALI[tipo]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/roccia.gdshader")
	mat.set_shader_parameter("mezza_altezza", mezza)
	if not crosta:
		mat.set_shader_parameter("crosta", 0.0)
	mat.set_shader_parameter("usa_tavole", true)
	mat.set_shader_parameter("tex_cima", load(TER + nomi[0] + "_cima.png"))
	mat.set_shader_parameter("tex_pieno", load(TER + nomi[1] + "_pieno.png"))
	mat.set_shader_parameter("cima_bordo", float(_terreno()[nomi[0]]["cima_bordo"]))
	_materiali[chiave] = mat
	return mat


## Pareti di fondo delle camere nascoste: le tavole scure della riga in basso.
func _fondo(x0: float, y0: float, x1: float, y1: float, tipo := "geode", _scuro := 0.42) -> Polygon2D:
	var poli := super._fondo(x0, y0, x1, y1, tipo, 0.9)
	(poli.material as ShaderMaterial).set_shader_parameter("tex_pieno", load(TER + "scura_pieno.png"))
	return poli


## Niente sabbia nel vento: polvere di quarzo che scende piano.
func _vento() -> void:
	var strato := CanvasLayer.new()
	strato.layer = 3
	add_child(strato)
	var v := CPUParticles2D.new()
	v.position = Vector2(320, -10)
	v.amount = 36
	v.lifetime = 9.0
	v.preprocess = 9.0
	v.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	v.emission_rect_extents = Vector2(340, 10)
	v.direction = Vector2(0.2, 1)
	v.spread = 20.0
	v.gravity = Vector2.ZERO
	v.initial_velocity_min = 22.0
	v.initial_velocity_max = 46.0
	v.scale_amount_min = 1.0
	v.scale_amount_max = 2.0
	v.color = Color(0.9, 0.8, 1.0, 0.4)
	v.color_ramp = Cicli.dissolvenza()
	strato.add_child(v)


# --- Andamento ---------------------------------------------------------------------------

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
	if Partita.in_gioco() and not combattimento and not vinto:
		Suoni.musica("grotta")
	sfondo.arena(_sfuma_fondale(delta, x > ARENA_X0 - ANTICIPO_ARENA and x < ARENA_X1 + 2.0), (ARENA_X0 + ARENA_X1) * 0.5 * U)
	_riarmo -= delta
	if _riarmo <= 0.0 and not combattimento and not vinto and x > ARENA_X0 + 1.5 and x < ARENA_X1 and Partita.in_gioco():
		_inizia_boss()
	if vinto and not finito and x > FINE_X:
		_finisci()


## Sfondo: l'interno del geode, le travi di cristallo, le punte in primo piano; nell'arena la sala con
## la luce che scende (assets/c_3_geode/fondali, da tools/ritaglia_c3.py).
class SfondoGeode extends Sfondo:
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
		_strato(-10, "geode", 0.05, 0.0)
		_strato(-8, "cristalli", 0.2, 0.0)
		_piani[-1][0].modulate = Color(0.52, 0.47, 0.6)
		_sala = CanvasLayer.new()
		_sala.layer = -7
		_sala.visible = false
		add_child(_sala)
		var s := Sprite2D.new()
		s.texture = load("res://assets/c_3_geode/fondali/arena.png")
		s.centered = false
		s.position.y = -32.0
		_sala.add_child(s)
		_strato(2, "primo_piano", 1.05, 0.0)
		var h: float = load("res://assets/c_3_geode/fondali/primo_piano.png").get_height()
		_piani[-1][4] = 360.0 - h * 0.5
		_piani[-1][0].modulate = Color(0.5, 0.42, 0.55)

	func _strato(livello: int, nome: String, fx: float, quota: float) -> void:
		var cl := CanvasLayer.new()
		cl.layer = livello
		add_child(cl)
		var tex: Texture2D = load("res://assets/c_3_geode/fondali/%s.png" % nome)
		var nodo := Node2D.new()
		cl.add_child(nodo)
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = false
		sp.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		sp.region_enabled = true
		sp.region_rect = Rect2(0, 0, tex.get_width() * 3, tex.get_height())
		nodo.add_child(sp)
		_piani.append([nodo, fx, 0.0, float(tex.get_width()), quota])

	## La sala del Cervo Volante (k da 0 a 1), centrata su `centro` (pixel del livello).
	func arena(k: float, centro: float) -> void:
		_centro = centro
		_sala.visible = k > 0.0
		_sala.get_child(0).modulate.a = k

	func _process(delta: float) -> void:
		super._process(delta)
		if camera and _sala.visible:
			var dx := camera.get_screen_center_position().x - _centro
			_sala.get_child(0).position.x = clampf(-80.0 - dx * 0.5, -160.0, 0.0)
