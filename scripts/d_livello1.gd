extends LivelloDeserto
## Bioma D (il deserto di vetro), livello 1: «Le Dune Lucide». Dal muro sfondato della grotta alla conca.
##   1. Fuori dalla grotta (x -14..92)   il primo vetro, la prima discesa, il primo stercorario
##   2. Le onde ferme      (x 92..198)   raffiche contrarie; le onde di vetro riparano
##   3. I crinali          (x 198..300)  pilastri sul vuoto, vento che cambia verso, il salto col vento
##   4. Verso la conca     (x 300..398)  vento alle spalle che spinge verso i baratri; la porta di folgorite
## Poi l'arena del Formicaleone (x 398..420.6), un imbuto di sabbia.
## Si assembla la Folgore (3 pezzi) con i segreti. Coordinate in unità (U = 29 px), Y verso l'alto.

const Formicaleone := preload("res://scripts/deserto/formicaleone.gd")
const Ombra := preload("res://scripts/ombra_guida.gd")

const ARENA_X0 := 398.0
const ARENA_X1 := 420.6
const ARENA_Y := -4.0  # il fondo dell'imbuto
const ORLO := ARENA_Y + 2.8  # il bordo dell'imbuto

var nome_livello := "Le Dune Lucide"


func _costruisci() -> void:
	partenza = Vector2(-10, 0)
	tratto_cartelli = 20.0
	armi_da_trovare = ["folgore"]
	limiti = Rect2(-14 * U, -100000, 200000, 200000)
	# la bocca della grotta è ancora di roccia viola
	materiali["roccia"] = ["res://assets/c_1_grotta/terreno/", "roccia", "roccia", 6.0]
	zone_nomi = [[-100.0, "Fuori dalla grotta"], [92.0, "Le onde ferme"], [198.0, "I crinali"], [300.0, "Verso la conca"]]
	raffiche.zone = [[98.0, 184.0, -1.0], [205.0, 238.0, 0.0], [243.0, 270.0, 1.0], [309.0, 344.0, 1.0]]
	arena_x0 = ARENA_X0
	arena_x1 = ARENA_X1
	arena_y = ARENA_Y
	arena_alta = 14.0
	testo_vittoria = "Oltre la conca il cielo si fa scuro: è il bosco dei fulmini"
	_zona1()
	_zona2()
	_zona3()
	_zona4()
	_arena()
	_lanterne()


## Lanterne segrete (docs/gameplay/lanterne-segrete.md): le accende solo la Torcia e sono tutte facoltative.
func _lanterne() -> void:
	_lanterna(Vector2(89.5, 4.4), "lanterna_dune", "rosa")
	_lanterna_nel_blocco(Vector2(-11.5, 5.65), "lanterna_grotta", "dischi", "fragile")  # alle spalle della partenza
	_lanterna(Vector2(216, 8), "lanterna_crinali", "energia")  # sopra il vuoto
	_lanterna_mostri(Vector2(304, -0.4), [[_del_deserto, "locusta", Vector2(307, -5), {}], [_del_deserto, "stercorario", Vector2(300.5, -5), {}]], "lampo")


# --- Zona 1: fuori dalla grotta ----------------------------------------------------------------

func _zona1() -> void:
	_rett(-28, -14, -14, 24, "roccia")
	_rett(-14, 6.4, -8.5, 24, "roccia")
	_rett(-8.5, 8.2, -6, 24, "roccia")
	_suolo(-14, -7, 0, "roccia")
	_suolo(-7, 14, 0, "sabbia")
	_salvataggio(Vector2(-4, 0))
	_cartello(-10, "Le Dune Lucide. Fulmini antichissimi hanno fuso la sabbia in vetro.")
	_cartello(3, "Il vetro lucido riflette e fa scivolare. La sabbia opaca tiene.")
	_oggetto("cassa_campo", Vector2(2.2, 0))
	_oggetto("coperta", Vector2(4.2, 0))
	_oggetto("borraccia", Vector2(5.6, 0))
	_suolo(14, 26, 0, "vetro")
	_oggetto("schegge", Vector2(17, 0))
	_suolo(26, 32, 0, "sabbia")
	_oggetto("ossa", Vector2(29, 0))
	_rampa(Vector2(32, 0), Vector2(42, -3), 12.0, "vetro")
	_suolo(42, 50, -3, "vetro")
	_del_deserto("locusta", Vector2(47, -3))
	# segreto 1: il gradino di sabbia ha il fronte falso; il sentiero passa sopra
	_suolo(50, 58, -3, "sabbia")
	_suolo(58, 66, -3, "sabbia", 11.0)
	_rett(58, -0.95, 66, 0, "sabbia")
	_rett(65, -3, 66, -0.95, "sabbia")
	_falsa(58, -3, 59, -0.95, "sabbia")
	_fondo(59, -3, 65, -0.95)
	_segreto(Vector2(62.5, -3), "d1_gradino", "rosa")
	_suolo(66, 72, 0, "sabbia")
	_salvataggio(Vector2(68, 0))
	_cassa(Vector2(64, 3.2), "rosa")
	_cartello(66, "Lo stercorario si ripara dietro la sua sfera: colpiscilo dall'alto o quando l'ha lanciata.")
	_suolo(72, 86, 0, "vetro")
	_del_deserto("stercorario", Vector2(80, 0))
	_oggetto("ricciolo", Vector2(76, 0))
	_suolo(86, 98, 0, "sabbia")


# --- Zona 2: le onde ferme ------------------------------------------------------------------------

func _zona2() -> void:
	_salvataggio(Vector2(93, 0))
	_bandiera(96.5, 0)
	_cartello(91, "Quando la bandiera si alza, arriva la raffica. Le onde di vetro riparano.")
	_suolo(98, 118, 0, "vetro")
	_onda(109, 0, -1.0)
	_bandiera(116, 0)
	# segreto 2: una lastra sotto l'orlo del baratro
	_baratro(118, 122.5, -16)
	_piattaforma(118.1, 120.4, -3.4)
	_segreto(Vector2(119.1, -3.4), "d1_sotto_l_orlo", "dischi")
	_suolo(122.5, 136, 0, "vetro")
	_onda(126.5, 0, -1.0)
	_del_deserto("locusta", Vector2(131, 0), {"col_vento": true})
	_rampa(Vector2(136, 0), Vector2(146, 3.5), 12.0, "vetro")
	_suolo(146, 153, 3.5, "sabbia")
	_salvataggio(Vector2(148, 3.5))
	_bandiera(151, 3.5)
	_cassa(Vector2(149.5, 6.8), "energia")
	_rampa(Vector2(153, 3.5), Vector2(167, -2), 12.0, "vetro")
	_suolo(167, 177, -2, "vetro")
	_oggetto("schegge", Vector2(169, -2))
	_del_deserto("stercorario", Vector2(173, -2))
	_del_deserto("locusta", Vector2(170, -2), {"col_vento": true})
	_rampa(Vector2(177, -2), Vector2(185, 1), 12.0, "vetro")
	_suolo(185, 206, 1, "sabbia")
	_oggetto("ossa", Vector2(189, 1), true)
	_del_deserto("geco", Vector2(193, 1))
	_scala_d_eco(Vector2(188.6, 1), "d1_scala_d_eco", "lastra")
	_cartello(184, "Quella chiazza di vetro ha gli occhi: il geco colpisce da lontano. A sfera gli respingi la lingua.")


# --- Zona 3: i crinali -------------------------------------------------------------------------------

func _zona3() -> void:
	_salvataggio(Vector2(200, 1))
	_bandiera(203.5, 1)
	_cartello(199, "Qui il vento cambia verso. Aspetta la calma, oppure salta quando soffia dalla tua parte.")
	_baratro(206, 236, -16)
	_rett(209.4, -20, 213.4, 1.6, "sabbia")
	_rett(217, -20, 221.6, 2.2, "vetro")
	_onda(219.3, 2.2, 1.0)
	_cede(_piattaforma(224.6, 228.2, 2.8, "lastra_rotta"))
	_rett(231, -20, 234.2, 2.0, "sabbia")
	_bandiera(212.4, 1.6)
	_del_deserto("locusta", Vector2(225, 1), {"col_vento": true})
	_suolo(236, 244, 1.5, "sabbia")
	_salvataggio(Vector2(238, 1.5))
	# segreto 3: dalla lastra alta si arriva alla mensola solo saltando col vento alle spalle
	_piattaforma(240, 243, 4.2)
	_piattaforma(244.6, 250, 6.9)
	_bandiera(249.2, 6.9)
	_piattaforma(262.8, 266.6, 6.9)
	_segreto(Vector2(265.4, 6.9), "d1_salto_col_vento", "energia")
	var o := Ombra.new()
	o.mossa = "vento"
	o.imparata = func(): return Partita.segreti_livello.has("d1_salto_col_vento")
	o.position = u(246.0, 6.9)
	add_child(o)
	_cartello(243, "Col vento alle spalle si salta più lontano.")
	_suolo(244, 270, 1.5, "vetro")
	_del_deserto("geco", Vector2(254, 1.5))
	_del_deserto("stercorario", Vector2(264, 1.5))
	_oggetto("ricciolo", Vector2(258, 1.5))
	# la grande discesa: si prende velocità, e in fondo c'è il vuoto. La striscia di sabbia frena
	_rampa(Vector2(270, 1.5), Vector2(285, -5), 12.0, "vetro")
	_cartello(268, "Discesa di vetro: in fondo cerca la sabbia per frenare, o salta con lo slancio.")
	_suolo(285, 289, -5, "vetro")
	_suolo(289, 294, -5, "sabbia")
	_baratro(294, 298, -21)
	_suolo(298, 309, -5, "sabbia")


# --- Zona 4: verso la conca ----------------------------------------------------------------------------

func _zona4() -> void:
	_salvataggio(Vector2(301, -5))
	_oggetto("ossa", Vector2(304, -5))
	_bandiera(307.5, -5)
	_cartello(300, "Ora il vento spinge verso il vuoto: fermati dietro le onde e riparti nella calma.")
	_suolo(309, 322, -5, "vetro")
	_onda(317, -5, 1.0)
	_del_deserto("locusta", Vector2(313, -5))
	_baratro(322, 326.5, -21)
	_suolo(326.5, 338, -5, "vetro")
	_onda(332.5, -5, 1.0)
	_bandiera(336.8, -5)
	_del_deserto("locusta", Vector2(334, -5), {"col_vento": true})
	_baratro(338, 342.5, -21)
	_suolo(342.5, 347, -5, "sabbia")
	_salvataggio(Vector2(344.5, -5))
	# segreto 4: il vetro incrinato si sfonda col colpo a terra; sotto c'è una camera
	_rett(347, -5.9, 350.5, -5, "fragile")
	_rett(350.5, -6.4, 356, -5, "sabbia")
	_suolo(347, 356, -9, "sabbia", 10.0)
	_fondo(347, -9, 356, -5.9)
	_rett(347, -9, 348.4, -7.5, "sabbia")  # il gradino per risalire
	_segreto(Vector2(354, -9), "d1_sotto_il_vetro", "rosa")
	_cartello(344, "Il vetro qui è incrinato: in aria, a sfera, premi Giù.")
	_suolo(356, 368, -5, "sabbia")
	# segreto 5: la porta chiusa da una folgorite spenta
	# è anche la lezione della Folgore: chi non l'ha ancora vede solo un tubo di vetro che ogni tanto scintilla
	var folgorite := _porta_di_folgore(Vector2(358.5, -5), Vector2(362, -5), "d1_porta_di_folgore", "folgore")
	_lezione_arma("folgore", Vector2(355.2, -5), func() -> bool: return folgorite.accesa_ora)
	_del_deserto("geco", Vector2(366, -5))
	# segreto 6: la strada scavalca il lastrone; sotto resta un cunicolo da fare a sfera
	_suolo(368, 383, -5, "vetro")
	_rett(368.4, -5, 370, -3.6, "sabbia")
	_rett(372, -3.5, 383, -1.5, "sabbia")
	_fondo(372, -5, 383, -3.5)
	_segreto(Vector2(381.6, -5), "d1_cunicolo", "lampo")
	_del_deserto("stercorario", Vector2(378, -1.5))
	_suolo(383, ARENA_X0, ORLO, "sabbia")
	_salvataggio(Vector2(388, ORLO))
	_cassa(Vector2(385.5, ORLO + 3.3), "energia")
	_oggetto("ossa", Vector2(391, ORLO))
	_oggetto("ossa", Vector2(394.5, ORLO), true)
	_cartello(388, "La sabbia scorre verso il fondo. Se le mandibole tremano, salta: la sacca d'ambra resta scoperta.")


# --- L'imbuto del Formicaleone ----------------------------------------------------------------------------

func _arena() -> void:
	_velo(ARENA_X0, ORLO)
	_suolo(ARENA_X0, ARENA_X0 + 2.6, ORLO, "sabbia")
	_rampa(Vector2(ARENA_X0 + 2.6, ORLO), Vector2(ARENA_X0 + 9.0, ARENA_Y), 12.0, "sabbia")
	_suolo(ARENA_X0 + 9.0, ARENA_X1 - 9.0, ARENA_Y, "sabbia")
	_rampa(Vector2(ARENA_X1 - 9.0, ARENA_Y), Vector2(ARENA_X1 - 2.6, ORLO), 12.0, "sabbia")
	_suolo(ARENA_X1 - 2.6, ARENA_X1, ORLO, "sabbia")
	_rett(ARENA_X1, ARENA_Y - 12, ARENA_X1 + 14, ARENA_Y + 16, "sabbia")


func _nuovo_boss() -> Node2D:
	var b := Formicaleone.new()
	b.x_sinistra = ARENA_X0 * U
	b.x_destra = ARENA_X1 * U
	b.raffiche = raffiche
	b.position = u((ARENA_X0 + ARENA_X1) * 0.5, ARENA_Y)
	return b
