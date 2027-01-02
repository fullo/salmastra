extends Node2D
## La Piovra di Ruggine, mega boss finale del gioco, in tre fasi. Il punto debole è il cuore, dietro
## l'oblò: si colpisce solo quando l'oblò è aperto (anello che pulsa); gli altri colpi sono parati.
##   Fase 1, gli attrezzi: ogni braccio un attrezzo, ogni attrezzo un gesto. Maglio, àncora e gancio
##     si piantano, tirano giù il mantello e aprono l'oblò; la sega corre (bassa: si salta; alta: ci si
##     accovaccia); la benna lancia rottami sui segni.
##   Fase 2, la corazza: dentro la cabina di un escavatore carica fino alla parete. I pistoni carichi
##     (lampada bianca) la incrinano: al terzo urto si apre. Anche i colpi la incrinano, più piano.
##   Fase 3, la draga: appesa alla draga accesa, col pavimento che scorre verso gli ingranaggi. Sputa
##     olio che prende fuoco e si lascia cadere; poi, stanca, pende in basso con l'oblò aperto.
## All'ultimo colpo si aggrappa alla ruota e le braccia finiscono negli ingranaggi: da lì il finale.

signal sconfitto

const U := 29.0
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
const Gipeto := preload("res://scripts/gipeto.gd")  # preavvisi a terra e anello del punto debole
const Talpa := preload("res://scripts/talpa.gd")  # le parti colpibili
const Grafica := preload("res://scripts/piovra_grafica.gd")
const Braccio := preload("res://scripts/braccio_piovra.gd")
const VITA_FASI := {1: 100, 2: 90, 3: 90}
const MOSSE := {
	1: ["maglio", "sega", "ancora", "benna", "gancio", "sega_alta"],
	2: ["carica", "salto", "carica", "ingranaggi"],
	3: ["olio", "tonfo", "olio", "tonfo", "tonfo"],
}
const ANIMAZIONI := ["f1_attesa", "f1_colpo", "f1_spazzata", "f1_incastrata", "f1_minaccia", "f1_stordita",
	"f2_passo", "f2_carica", "f2_urto", "f2_esce",
	"f3_dondola", "f3_sputo", "f3_schiaffo", "f3_stanca", "f3_sconfitta"]
const TREGUA := 0.8  # richiuso l'oblò, per un attimo toccarla non fa male
const MEZZA := 105.0  # mezza larghezza: quanto resta lontana dalle pareti
const RECINTO := 4.5 * U  # fase 1: quanto si allontana dal centro della fossa
# fase 1
const PREAVVISO := 1.15  # maglio e àncora: da quando si alzano a quando cadono
const BLOCCA_MIRA := 0.5  # negli ultimi istanti il segno non segue più Nives
const CALA := 0.16
const APERTA := 2.7  # quanto resta aperto l'oblò
const PREAVVISO_SEGA := 0.95
const VELOCITA_SEGA := 13.0 * U
const ALTA := 2.75  # il centro della sega alta, in unità dal pavimento
const PREAVVISO_GANCIO := 1.0
const QUOTA_GANCIO := 1.42  # passa sopra chi è accovacciata o a sfera
# fase 2
const CREPE := 3
const COLPI_PER_CREPA := 24
const PREAVVISO_CARICA := 0.95
const SQUARCIATA := 5.0
const PREAVVISO_SALTO := 1.05
const VOLO_SALTO := 0.75
const RITARDO_ONDE := 0.35
const RITMO_RUOTE := 0.95  # fra una ruota dentata e l'altra: un salto per ruota
# fase 3
const ALTO := 3.4  # quota della punta dei tentacoli quando è appesa in alto
const STANCA := 4.0
const PREAVVISO_TONFO := 1.1

var nome_boss := "La Piovra di Ruggine"
var livello: Node  # StageBossE
var x_sinistra := 0.0  # pareti dell'arena (pixel)
var x_destra := 0.0
var fase := 1
var vita := 100
var vita_max := 100
var crepe := 0  # fase 2: quante volte la cabina si è incrinata
var cabine := 0  # quante cabine ha già perso

var stato := ""
var cristallo_aperto := false  # l'oblò è aperto (il nome serve al Segnale in comune col Gipeto)
var braccio: Node2D
var quota_corpo := 0.0  # fase 3: altezza dal pavimento, in unità
var _t := 0.0
var _orologio := 0.0
var _mossa := 0
var _corrente := ""
var _dir := -1.0  # verso cui guarda (i disegni guardano a sinistra)
var _nives: CharacterBody2D
var _mira := 0.0
var _abbagliata := false  # la lanterna in alto si è accesa: alla prima pausa resta scoperta
var _da := Vector2.ZERO
var _segno: Node2D
var _fatti := 0
var _fatiche := 0  # fase 3: mosse dall'ultima volta che si è stancata
var _contatto := false
var _vinto := false
var _velocita := 0.0
var _colpi_cabina := 0
var _ultimo_colpo := {}
var _spiegato := {}
var _sprite: AnimatedSprite2D
var _cuore: Area2D
var _corpo: Area2D
var _urto: Area2D
var _segnale: Node2D
var _cabina: Sprite2D


func _ready() -> void:
	add_to_group("boss")
	z_index = -1
	_nives = get_tree().get_first_node_in_group("giocatrice")
	_sprite = AnimatedSprite2D.new()
	_sprite.speed_scale = Partita.ritmo
	_sprite.sprite_frames = Grafica.strisce(ANIMAZIONI)
	add_child(_sprite)
	var cerchio := CircleShape2D.new()
	cerchio.radius = 29.0
	_cuore = _area(cerchio, "cristallo")
	_corpo = _area(RectangleShape2D.new(), "corpo")
	Sagoma.segui(_corpo, _sprite, func(): return cristallo_aperto)
	_urto = Area2D.new()
	_urto.collision_layer = 0
	_urto.collision_mask = 2
	var f := CollisionShape2D.new()
	f.shape = RectangleShape2D.new()
	_urto.add_child(f)
	add_child(_urto)
	_segnale = Gipeto.Segnale.new()
	_segnale.boss = self
	add_child(_segnale)
	vita_max = Partita.vita_mostro(VITA_FASI[fase])
	vita = vita_max
	position.y = suolo()
	match fase:
		1:
			_guarda_nives()
			_cambia("ingresso")
			Suoni.suona("piovra", -1.0)
		2: _inizia_fase2()
		3: _inizia_fase3()
	_posa()


func _exit_tree() -> void:
	_togli_braccio()
	_togli_segno()
	if is_instance_valid(_cabina):
		_cabina.queue_free()


func _area(forma: Shape2D, parte: String) -> Area2D:
	var a := Talpa.Parte.new()
	a.boss = self
	a.parte = parte
	var f := CollisionShape2D.new()
	f.shape = forma
	a.add_child(f)
	add_child(a)
	return a


func _cambia(s: String) -> void:
	stato = s
	_t = 0.0


func suolo() -> float:
	return livello.quota(0)


func centro() -> float:
	return (x_sinistra + x_destra) * 0.5


func infuriata() -> bool:
	return vita * 2 <= vita_max


func cristallo_globale() -> Vector2:
	return _cuore.global_position


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_t += delta
	_orologio += delta
	queue_redraw()
	if _vinto:
		_fine()
		_posa()
		return
	match fase:
		1: _fase1(delta)
		2: _fase2(delta)
		3: _fase3(delta)
	_posa()
	_parti()
	if _contatto:
		for b in _urto.get_overlapping_bodies():
			if b.is_in_group("giocatrice") and not b.raccolta and Sagoma.tocca(self, b):
				b.ferisci(20.0, global_position + Vector2(0, -40))


# --- Posa e parti colpibili --------------------------------------------------------

## Sceglie il disegno secondo lo stato. `fermo` blocca un fotogramma preciso.
func _posa() -> void:
	var nome := "f1_attesa"
	var fermo := -1
	var trema := false
	match stato:
		"ingresso":
			nome = "f1_minaccia"
			fermo = clampi(int(_t * 4.0), 0, 5)
		"alza":
			nome = "f1_minaccia"
			fermo = clampi(int(_t * 5.0), 0, 2)
			trema = _t > PREAVVISO - BLOCCA_MIRA
		"cala": nome = "f1_minaccia"; fermo = 3
		"piantato", "tira":
			nome = "f1_incastrata"
			fermo = clampi(int(_t * 7.0), 0, 1)
			if cristallo_aperto:
				fermo = 2 + int(_t * 5.0) % 2
			trema = stato == "tira"
		"affila", "sega", "mira_gancio":
			nome = "f1_spazzata"
			fermo = clampi(int(_t * 4.0), 0, 1) if stato != "sega" else 2 + int(_t * 7.0) % 3
		"scava", "lancia":
			nome = "f1_colpo"
			fermo = clampi(int(_t * 5.0), 0, 2) if stato == "scava" else clampi(3 + int(_t * 6.0), 3, 5)
		"crolla":
			nome = "f1_stordita"
			fermo = clampi(int(_t * 5.0), 0, 2)
			trema = _t < 0.6
		"passo": nome = "f2_passo"
		"molleggia", "rincorsa":
			nome = "f2_carica"
			fermo = 0
			trema = true
		"carica", "salto":
			nome = "f2_carica"
			fermo = 1 + int(_t * 12.0) % 4
		"urto", "atterra":
			nome = "f2_urto"
			fermo = mini(crepe, 1) if stato == "urto" else 0
			trema = _t < 0.3
		"lancia_ruote":
			nome = "f2_urto"
			fermo = mini(crepe, 1)
			trema = true
		"squarciata":
			nome = "f2_urto"
			fermo = 2 if _t < 0.3 else 3 + int(_t * 5.0) % 3
		"esce":
			nome = "f2_esce"
			fermo = clampi(int(_t * 3.5), 0, 5)
		"sale", "appesa", "mira_tonfo", "scende": nome = "f3_dondola"
		"olio":
			nome = "f3_sputo"
			fermo = 0 if _t < 0.7 else (1 if int((_t - 0.7) * 5.0) % 2 == 0 else 2)
		"tonfo":
			nome = "f3_schiaffo"
			fermo = 1 if _t < 0.05 else 2
		"risale":
			nome = "f3_schiaffo"
			fermo = clampi(3 + int(_t * 4.0), 3, 5)
		"stanca":
			nome = "f3_stanca"
			fermo = 0 if _t < 0.35 else 1 + int(_t * 5.0) % 5
		"colpita":
			nome = "f3_stanca"
			fermo = 0
			trema = true
		"aggrappata":
			nome = "f3_sconfitta"
			fermo = clampi(int(_t * 2.2), 0, 5)
			trema = _t > 1.3
	if _sprite.animation != nome:
		_sprite.play(nome)
	if fermo >= 0:
		_sprite.pause()
		_sprite.frame = fermo
	elif not _sprite.is_playing():
		_sprite.play(nome)
	_sprite.flip_h = _dir > 0.0 and stato != "aggrappata"
	var alto: float = Grafica.manifesto()[nome]["frame_h"]
	_sprite.position = Vector2(randf_range(-1.5, 1.5) if trema else 0.0, -alto * 0.5 + (0.0 if fase == 3 else 4.0))


func _parti() -> void:
	var lista: Array = Grafica.manifesto()[_sprite.animation].get("cuore", [])
	var g = lista[_sprite.frame] if _sprite.frame < lista.size() else null
	if g != null:
		_cuore.position = Vector2(-g[0] if _dir > 0.0 else g[0], float(g[1]) + 4.0)
	# a oblò chiuso il cuore non si tocca; a oblò aperto il corpo non fa più da scudo
	_cuore.collision_layer = 4 if cristallo_aperto else 0
	_cuore.attivo = cristallo_aperto
	_corpo.collision_layer = 0 if cristallo_aperto or stato in ["sale", "esce"] else 4
	var r: RectangleShape2D = _corpo.get_child(0).shape
	var ru: RectangleShape2D = _urto.get_child(0).shape
	match fase:
		1:
			r.size = Vector2(120, 140)
			_corpo.position = Vector2(-_dir * 12.0, -78)
			ru.size = Vector2(150, 90)
			_urto.position = Vector2(0, -48)
		2:
			r.size = Vector2(125, 160)
			_corpo.position = Vector2(-_dir * 14.0, -84)
			ru.size = Vector2(140, 130)
			_urto.position = Vector2(-_dir * 8.0, -70)
		3:
			r.size = Vector2(90, 150)
			_corpo.position = Vector2(-_dir * 6.0, -110)
			ru.size = Vector2(96, 150)
			_urto.position = Vector2(0, -82)


func _guarda_nives() -> void:
	if absf(_nives.global_position.x - global_position.x) > 6.0:
		_dir = signf(_nives.global_position.x - global_position.x)


func _avviso_una_volta(chiave: String, testo: String, durata := 2.5) -> void:
	if _spiegato.has(chiave):
		return
	_spiegato[chiave] = true
	livello.hud.avviso(testo, durata)


func _segno_a_terra(tipo: String, x: float, preavviso: float, largo := false) -> Node2D:
	var s := Gipeto.Segno.new()
	s.tipo = tipo
	s.preavviso = preavviso
	s.largo = largo
	livello.add_child(s)
	s.global_position = Vector2(x, suolo())
	return s


func _nuovo_segno(tipo: String, x: float, preavviso: float, largo := false) -> void:
	_togli_segno()
	_segno = _segno_a_terra(tipo, x, preavviso, largo)


func _togli_segno() -> void:
	if is_instance_valid(_segno):
		_segno.queue_free()
	_segno = null


func _x_nives(margine := 12.0) -> float:
	return clampf(_nives.global_position.x, x_sinistra + margine, x_destra - margine)


## Colpo di un attrezzo o del corpo attorno a un punto. A sfera Nives è immune, come per ogni contatto.
func _schiaccia(x: float, raggio: float, alto: float, danno: float) -> void:
	var n := _nives
	if not n.raccolta and absf(n.global_position.x - x) < raggio and n.global_position.y > suolo() - alto:
		n.ferisci(danno, Vector2(x - signf(n.global_position.x - x) * 0.1, suolo()))


func _botto(x: float, forza := 0.8) -> void:
	Effetti.scuoti(forza)
	Suoni.suona("ferraglia_piovra", -2.0)
	Grafica.effetto(livello, "polvere", Vector2(x, suolo()))


func _onda(x: float, verso: float) -> void:
	var p := Onda.new()
	p.aspetto = "onda"
	p.raso_terra = true
	p.velocita = Vector2(verso * 3.0 * U, 0)
	p.danno = 16.0
	p.durata = 2.7
	livello.add_child(p)
	p.global_position = Vector2(x, suolo() - 2.0)


# --- Fase 1: gli attrezzi -----------------------------------------------------------------

func _fase1(delta: float) -> void:
	if is_instance_valid(braccio):
		braccio.radice = global_position + Vector2(_dir * 52.0, -62.0)
	var fretta := 0.85 if infuriata() else 1.0
	match stato:
		"ingresso":
			if _t > 1.7:
				_riposa()
		"attesa":
			_guarda_nives()
			_contatto = _t > TREGUA
			if _abbagliata:
				_abbagliata = false
				_contatto = false
				_cambia("piantato")  # stordita con l'oblò aperto, come quando un attrezzo si incastra
				return
			# si trascina piano verso Nives, senza lasciare il centro della fossa
			var meta := clampf(_nives.global_position.x - _dir * 7.5 * U, centro() - RECINTO, centro() + RECINTO)
			position.x = move_toward(position.x, meta, 3.2 * U * delta)
			if _t > 1.2 * fretta:
				_nuova_mossa1()
		"alza":
			var tempo := PREAVVISO * fretta
			if _t < tempo - BLOCCA_MIRA:
				_mira = _x_nives()
				if absf(_mira - position.x) > 2.6 * U:
					_dir = signf(_mira - position.x)
					braccio.verso = _dir
				else:
					_mira = position.x + _dir * 2.6 * U  # non si dà il maglio in testa
			if is_instance_valid(_segno):
				_segno.global_position.x = _mira
			var k := ease(clampf(_t / (tempo * 0.6), 0.0, 1.0), 0.4)
			braccio.punta = _da.lerp(Vector2(_mira, suolo() - 6.6 * U), k)
			braccio.angolo = _dir * -0.5 * k
			if _t > tempo:
				_da = braccio.punta
				_cambia("cala")
		"cala":
			var k := clampf(_t / CALA, 0.0, 1.0)
			braccio.punta = _da.lerp(Vector2(_mira, suolo() + 6.0), k * k)
			braccio.angolo = _dir * -0.5 * (1.0 - k)
			if k >= 1.0:
				_pianta()
		"tira":
			# l'àncora ara il pavimento tornando verso la Piovra: si salta
			if _t < 0.55:
				braccio.punta.x = _mira + randf_range(-2, 2)
			else:
				var meta := position.x + _dir * 3.4 * U
				braccio.punta.x = move_toward(braccio.punta.x, meta, 12.0 * U * delta)
				if fmod(_t, 0.07) < delta:
					Effetti.scintille(livello, braccio.punta + Vector2(_dir * 10.0, -4), Color(1.0, 0.6, 0.25))
				_schiaccia(braccio.punta.x, 0.9 * U, 1.3 * U, 16.0)
				if absf(braccio.punta.x - meta) < 2.0:
					_cambia("piantato")
					Suoni.suona("schianto", -6.0)
		"piantato":
			if _t > 0.25 and _t < APERTA and not cristallo_aperto:
				cristallo_aperto = true
				_avviso_una_volta("oblo", "È incastrata: colpisci il cuore nell'oblò!")
			if _t > APERTA:
				_riposa()
		"affila":
			var tempo := PREAVVISO_SEGA * fretta
			var y := suolo() - (ALTA if _corrente == "sega_alta" else 0.0) * U
			braccio.punta = _da.lerp(Vector2(position.x + _dir * 3.8 * U, y + (10.0 if _corrente == "sega" else 0.0)), ease(clampf(_t / (tempo * 0.5), 0.0, 1.0), 0.4))
			if _t > tempo * 0.5 and fmod(_t, 0.06) < delta:
				Effetti.scintille(livello, Vector2(braccio.punta.x, minf(braccio.punta.y + 48.0, suolo())), Color(1.0, 0.7, 0.3))
			if _t > tempo:
				_velocita = _dir
				_fatti = 0
				_cambia("sega")
				Suoni.suona("sega", -4.0)
		"sega":
			_muove_sega(delta)
		"scava":
			braccio.punta = _da.lerp(Vector2(position.x + _dir * 4.0 * U, suolo() + 4.0), ease(clampf(_t / 0.4, 0.0, 1.0), 0.4))
			braccio.angolo = _dir * 0.35 * clampf((_t - 0.4) / 0.4, 0.0, 1.0)
			if _t > 0.4 and _fatti == 0:
				_fatti = 1
				_botto(braccio.punta.x, 0.4)
			if _t > 0.85 * fretta:
				_da = braccio.punta
				_fatti = 0
				_cambia("lancia")
		"lancia":
			var k := clampf(_t / 0.25, 0.0, 1.0)
			braccio.punta = _da.lerp(position + Vector2(_dir * 3.2 * U, -5.2 * U), k)
			braccio.angolo = _dir * lerpf(0.35, 1.5, k)
			var quanti := 5 if infuriata() else 4
			if _fatti < quanti and _t > 0.2 + _fatti * 0.16:
				_lancia_rottame(_fatti)
				_fatti += 1
			if _t > 1.9:
				_riposa()
		"mira_gancio":
			var tempo := PREAVVISO_GANCIO * fretta
			var pronto := Vector2(position.x + _dir * 3.6 * U, suolo() - QUOTA_GANCIO * U)
			braccio.punta = _da.lerp(pronto - Vector2(_dir * 26.0 * clampf(_t - tempo * 0.5, 0.0, 0.5), 0), ease(clampf(_t / (tempo * 0.5), 0.0, 1.0), 0.4))
			if _t > tempo:
				_cambia("gancio")
				Suoni.suona("catena", -2.0)
		"gancio":
			var fine := (x_destra - 4.0) if _dir > 0.0 else (x_sinistra + 4.0)
			braccio.punta.x = move_toward(braccio.punta.x, fine, 24.0 * U * delta)
			var n := _nives
			# passa sopra chi è accovacciata o a sfera, e sotto chi salta
			if not n.raccolta and not n.accovacciata and absf(n.global_position.x - braccio.punta.x) < 0.9 * U \
					and n.global_position.y > braccio.punta.y + 0.1 * U and n.global_position.y - n.ALTEZZA < braccio.punta.y:
				n.ferisci(18.0, Vector2(position.x, suolo()))
			if absf(braccio.punta.x - fine) < 1.0:
				_botto(fine, 0.6)
				Grafica.effetto(livello, "urto", braccio.punta, false)
				_contatto = false
				_cambia("piantato")
		"crolla":
			if _t > 1.2:
				_inizia_fase2()


## La luce della lanterna segreta sopra la fossa: vale una volta sola e non è mai necessaria.
func abbaglia() -> void:
	if _vinto:
		return
	_abbagliata = true
	Suoni.suona("piovra", -4.0, 1.25)
	livello.hud.avviso("La luce l'ha accecata!", 2.0)


func _riposa() -> void:
	cristallo_aperto = false
	_contatto = false  # chi le è andata sotto per colpirla ha il tempo di allontanarsi
	_togli_segno()
	_togli_braccio()
	_cambia("attesa")


func _nuova_mossa1() -> void:
	_corrente = MOSSE[1][_mossa % MOSSE[1].size()]
	_mossa += 1
	_fatti = 0
	_guarda_nives()
	braccio = Braccio.new()
	braccio.attrezzo = "sega" if _corrente == "sega_alta" else _corrente
	braccio.verso = _dir
	braccio.radice = global_position + Vector2(_dir * 52.0, -62.0)
	_da = position + Vector2(_dir * 3.0 * U, -3.4 * U)
	braccio.punta = _da
	livello.add_child(braccio)
	Suoni.suona("catena", -8.0, 0.8)
	match _corrente:
		"maglio", "ancora":
			_mira = _x_nives()
			_cambia("alza")
			_nuovo_segno("lama", _mira, PREAVVISO, true)
			if _corrente == "maglio":
				_avviso_una_volta("maglio", "Quando il segno si ferma, spostati!", 2.0)
			else:
				_avviso_una_volta("ancora", "L'àncora torna indietro: saltala!", 2.0)
		"sega":
			_cambia("affila")
			_avviso_una_volta("sega", "La sega bassa si salta", 2.0)
		"sega_alta":
			_cambia("affila")
			_avviso_una_volta("sega_alta", "La sega alta: giù!", 2.0)
		"benna":
			_cambia("scava")
			Suoni.suona("carica", -8.0, 1.2)
		"gancio":
			_cambia("mira_gancio")
			_avviso_una_volta("gancio", "Il gancio corre ad altezza del petto: abbassati o salta", 2.5)


func _pianta() -> void:
	_togli_segno()
	_contatto = false
	_botto(_mira)
	Suoni.suona("schianto", -3.0)
	_schiaccia(_mira, 1.5 * U, 2.4 * U, 22.0)
	_cambia("tira" if _corrente == "ancora" else "piantato")


## La sega va fino alla parete e torna. Bassa: affonda nel pavimento a metà. Alta: a testa d'uomo.
func _muove_sega(delta: float) -> void:
	braccio.punta.x += _velocita * VELOCITA_SEGA * delta
	var alta := _corrente == "sega_alta"
	if fmod(_t, 0.05) < delta and not alta:
		Effetti.scintille(livello, Vector2(braccio.punta.x - _velocita * 20.0, suolo() - 4.0), Color(1.0, 0.7, 0.3))
	var n := _nives
	if not n.raccolta:
		var testa: float = n.global_position.y - (n.ALTEZZA_BASSA if n.accovacciata else n.ALTEZZA)
		var vicino := Vector2(n.global_position.x, clampf(braccio.punta.y, testa + 6.0, n.global_position.y - 2.0))
		if vicino.distance_to(braccio.punta) < 41.0:
			n.ferisci(18.0, Vector2(braccio.punta.x, suolo()))
	var muro := x_destra - 1.2 * U if _dir > 0.0 else x_sinistra + 1.2 * U
	if _fatti == 0 and (braccio.punta.x - muro) * _dir >= 0.0:
		_fatti = 1
		_velocita = -_velocita
		Effetti.scuoti(0.4)
		Suoni.suona("sega", -6.0, 1.15)
	elif _fatti == 1 and (braccio.punta.x - (position.x + _dir * 3.4 * U)) * _dir <= 0.0:
		_riposa()


## Rottami in arco: il primo su Nives, gli altri attorno. Un segno dice dove cadono.
func _lancia_rottame(i: int) -> void:
	var x := clampf(_nives.global_position.x + [0.0, 4.2, -4.2, 0.0, 8.0][i] * U, x_sinistra + U, x_destra - U)
	var da: Vector2 = braccio.punta
	var volo := 1.25
	var p := Rottame.new()
	p.quale = i % 4
	p.aspetto = "mortaio"
	p.gravita = 22.0 * U
	p.velocita = Vector2((x - da.x) / volo, (suolo() - da.y) / volo - 0.5 * p.gravita * volo)
	p.danno = 14.0
	p.durata = 3.0
	livello.add_child(p)
	p.global_position = da
	_segno_a_terra("lama", x, volo).fine = volo


func _togli_braccio() -> void:
	if is_instance_valid(braccio):
		braccio.queue_free()
	braccio = null


# --- Fase 2: la corazza ----------------------------------------------------------------------

func _inizia_fase2() -> void:
	fase = 2
	vita_max = Partita.vita_mostro(VITA_FASI[2])
	vita = vita_max
	_mossa = 0
	cabine = 0
	_togli_braccio()
	livello.prepara_pistoni()
	livello.hud.avviso("Si fa una corazza: portala contro i pistoni carichi!", 3.5)
	_cerca_cabina()


## Una cabina cade dall'alto, la Piovra ci si infila.
func _cerca_cabina() -> void:
	cristallo_aperto = false
	_contatto = false
	crepe = 0
	_colpi_cabina = 0
	_fatti = 0
	_guarda_nives()
	_cambia("cabina")
	_cabina = Sprite2D.new()
	_cabina.texture = Grafica.immagine("cabina")
	_cabina.z_index = 0
	_cabina.flip_h = _dir > 0.0
	livello.add_child(_cabina)
	_cabina.global_position = Vector2(position.x - _dir * 10.0, suolo() - 14.0 * U)


func _fase2(delta: float) -> void:
	match stato:
		"cabina":
			if is_instance_valid(_cabina):
				var k := clampf((_t - 0.5) / 0.4, 0.0, 1.0)
				_cabina.position.y = lerpf(suolo() - 14.0 * U, suolo() - 98.0, k * k)
				if k >= 1.0:
					_cabina.queue_free()
					_cabina = null
					_botto(position.x)
					Grafica.effetto(livello, "polvere", global_position + Vector2(-50, 0), true, 1.4)
					Grafica.effetto(livello, "polvere", global_position + Vector2(50, 0), true, 1.4)
			elif _t > 1.4:
				_riprende2()
		"passo":
			_guarda_nives()
			_contatto = _t > TREGUA
			if _abbagliata:
				_abbagliata = false
				_incrina()  # sbanda e la cabina si apre un po'
				return
			# tiene le distanze: arretra se Nives è vicina, così la carica ha spazio
			var meta := clampf(_nives.global_position.x - _dir * 9.0 * U, x_sinistra + MEZZA, x_destra - MEZZA)
			position.x = move_toward(position.x, meta, 4.5 * U * delta)
			if fmod(_t, 0.4) < delta:
				Suoni.suona("passo_ferro", -10.0)
			if _t > (1.0 if infuriata() else 1.3):
				_nuova_mossa2()
		"rincorsa":
			if _t > PREAVVISO_CARICA * (0.88 if infuriata() else 1.0):
				_velocita = 6.0 * U
				_contatto = true
				_cambia("carica")
				Suoni.suona("sfiato", -3.0, 0.8)
		"carica":
			_velocita = move_toward(_velocita, 17.0 * U, 34.0 * U * delta)
			position.x += _dir * _velocita * delta
			if fmod(_t, 0.12) < delta:
				Effetti.polvere(livello, global_position - Vector2(_dir * 60.0, 0))
			var fine := x_destra - MEZZA if _dir > 0.0 else x_sinistra + MEZZA
			if (position.x - fine) * _dir >= 0.0:
				position.x = fine
				_contatto = false
				_sbatte()
		"urto":
			if _t > 1.2:
				_riprende2()
		"molleggia":
			if _t < PREAVVISO_SALTO - BLOCCA_MIRA:
				_mira = clampf(_nives.global_position.x, x_sinistra + MEZZA, x_destra - MEZZA)
			if is_instance_valid(_segno):
				_segno.global_position.x = _mira
			if _t > PREAVVISO_SALTO:
				_da = position
				_cambia("salto")
				Suoni.suona("sfiato", -4.0, 1.2)
		"salto":
			var k := clampf(_t / VOLO_SALTO, 0.0, 1.0)
			position = Vector2(lerpf(_da.x, _mira, k), suolo() - 5.0 * U * 4.0 * k * (1.0 - k))
			if k >= 1.0:
				position.y = suolo()
				_togli_segno()
				_botto(position.x, 1.0)
				_schiaccia(position.x, 2.4 * U, 3.0 * U, 22.0)
				_fatti = 0
				_avviso_una_volta("onde", "Salta le onde di rottami!", 2.0)
				_cambia("atterra")
		"atterra":
			# le onde partono un attimo dopo il tonfo, così si ha il tempo di vederle
			if _fatti == 0 and _t > RITARDO_ONDE:
				_fatti = 1
				for v in [-1.0, 1.0]:
					_onda(position.x + v * 60.0, v)
			if _t > 1.2:
				_riprende2()
		"lancia_ruote":
			if _fatti < 3 and _t > 0.7 + _fatti * RITMO_RUOTE:
				_fatti += 1
				_guarda_nives()
				var p := Ruota.new()
				p.aspetto = "onda"
				p.raso_terra = true
				p.velocita = Vector2(_dir * 9.5 * U, 0)
				p.danno = 14.0
				p.durata = 3.0
				livello.add_child(p)
				p.global_position = Vector2(position.x + _dir * 70.0, suolo() - 2.0)
				Suoni.suona("catena", -4.0, 1.2)
			if _t > 3.4:
				_riprende2()
		"squarciata":
			cristallo_aperto = _t > 0.3
			if _t > SQUARCIATA:
				cabine += 1
				_perde_pezzi()
				_cerca_cabina()


func _riprende2() -> void:
	position.y = suolo()
	_cambia("passo")


func _nuova_mossa2() -> void:
	_corrente = MOSSE[2][_mossa % MOSSE[2].size()]
	_mossa += 1
	_fatti = 0
	_guarda_nives()
	match _corrente:
		"carica":
			# senza spazio davanti la carica non si legge: si gira verso il lato più lontano
			if (x_destra - position.x if _dir > 0.0 else position.x - x_sinistra) < 7.0 * U:
				_dir = -_dir
			_cambia("rincorsa")
			_contatto = false
			Suoni.suona("carica", -3.0)
			_avviso_una_volta("carica", "Attraversala a sfera: si schianterà contro il pistone", 3.0)
		"salto":
			_cambia("molleggia")
			_mira = clampf(_nives.global_position.x, x_sinistra + MEZZA, x_destra - MEZZA)
			_nuovo_segno("lama", _mira, PREAVVISO_SALTO + VOLO_SALTO, true)
		"ingranaggi":
			_cambia("lancia_ruote")
			_contatto = false


## In fondo alla carica: un pistone carico la respinge e incrina la cabina, uno scarico no.
func _sbatte() -> void:
	Effetti.scuoti(0.9)
	var p: Node2D = livello.pistone(_dir)
	_cambia("urto")
	Grafica.effetto(livello, "urto", global_position + Vector2(_dir * 80.0, -70.0), false)
	if p.scatta():
		Suoni.suona("pistone", -1.0)
		_incrina()
	else:
		Suoni.suona("schianto", -5.0)
		_avviso_una_volta("scarico", "Lampada rossa: quel pistone è scarico, usa l'altro", 3.0)
	_dir = -_dir


func _incrina() -> void:
	crepe += 1
	_colpi_cabina = 0
	Suoni.suona("ferraglia_piovra", 0.0, 0.8 + 0.1 * crepe)
	for i in 3:
		_vola_piastra(i)
	if crepe >= CREPE:
		_togli_segno()
		_contatto = false
		position.y = suolo()
		_cambia("squarciata")
		Effetti.scuoti(1.0)
		_avviso_una_volta("squarciata", "La cabina è aperta: colpisci il cuore!")


func _vola_piastra(i: int) -> void:
	var s := Sprite2D.new()
	s.texture = Grafica.immagine("piastra_%d" % (i % 3))
	s.scale = Vector2.ONE * 0.6
	s.z_index = 2
	livello.add_child(s)
	var da := global_position + Vector2(randf_range(-40, 40), randf_range(-140, -60))
	var a := Vector2(da.x + randf_range(-150, 150), suolo() + 30.0)
	var gira := randf_range(-9.0, 9.0)
	s.global_position = da
	var tw := s.create_tween()
	tw.tween_method(func(k: float):
		s.global_position = da.lerp(a, k) + Vector2(0, -130.0 * sin(k * PI))
		s.rotation = k * gira, 0.0, 1.0, 0.9)
	tw.tween_callback(s.queue_free)


## La cabina ormai inutile resta un momento a terra, poi affonda fra i rottami.
func _perde_pezzi() -> void:
	var s := Sprite2D.new()
	s.texture = Grafica.immagine("cabina_aperta")
	s.z_index = -3
	s.modulate = Color(0.6, 0.52, 0.58)
	s.flip_h = _dir > 0.0
	livello.add_child(s)
	s.add_to_group("boss_pezzo")
	s.global_position = Vector2(position.x - _dir * 70.0, suolo() - 70.0)
	var tw := s.create_tween()
	tw.tween_interval(1.5)
	tw.tween_property(s, "position:y", s.position.y + 160.0, 1.2)
	tw.tween_callback(s.queue_free)


# --- Fase 3: la draga ------------------------------------------------------------------------

func _inizia_fase3() -> void:
	var da_cabina := fase == 2
	fase = 3
	vita_max = Partita.vita_mostro(VITA_FASI[3])
	vita = vita_max
	cristallo_aperto = false
	_contatto = false
	_mossa = 0
	_fatiche = 0
	quota_corpo = 0.0
	position.y = suolo()
	livello.ritira_pistoni()
	livello.accendi_draga()
	livello.hud.avviso("La draga si mette in moto!", 3.0)
	_guarda_nives()
	if da_cabina:
		_cambia("esce")
		Suoni.suona("ferraglia_piovra", -1.0, 0.7)
	else:
		quota_corpo = 13.0
		_cambia("scende")
	Suoni.suona("piovra", -2.0, 0.9)
	Effetti.scuoti(0.9)


func _fatica() -> int:
	return 3 if infuriata() else 2


func _fase3(delta: float) -> void:
	match stato:
		"esce":
			if _t > 1.9:
				_cambia("sale")
		"sale":
			# si tira su lungo la draga
			quota_corpo = 13.0 * ease(clampf(_t / 0.9, 0.0, 1.0), 2.0)
			if _t > 1.0:
				_cambia("scende")
		"scende":
			quota_corpo = move_toward(quota_corpo, ALTO, 12.0 * U * delta / U)
			if absf(quota_corpo - ALTO) < 0.01:
				_cambia("appesa")
		"appesa":
			_guarda_nives()
			_contatto = true
			quota_corpo = move_toward(quota_corpo, ALTO, 5.0 * delta)
			_segue(4.0, delta, _dir * -4.0 * U)
			if _t > (0.7 if infuriata() else 1.0) and absf(quota_corpo - ALTO) < 0.1:
				if _fatiche >= _fatica() or _abbagliata:
					_abbagliata = false
					_fatiche = 0
					_cambia("stanca")
					Suoni.suona("piovra", -8.0, 0.7)
					return
				_corrente = MOSSE[3][_mossa % MOSSE[3].size()]
				_mossa += 1
				_fatiche += 1
				_fatti = 0
				if _corrente == "olio":
					_cambia("olio")
					Suoni.suona("gorgoglio", -2.0, 0.7)
				else:
					_cambia("mira_tonfo")
					_mira = _x_tonfo()
					_nuovo_segno("lama", _mira, PREAVVISO_TONFO, true)
					_avviso_una_volta("tonfo", "Si lascia cadere: via dal segno!", 2.0)
		"olio":
			var quanti := 4 if infuriata() else 3
			if _fatti < quanti and _t > 0.7 + _fatti * 0.4:
				_sputa(_fatti)
				_fatti += 1
				_avviso_una_volta("olio", "L'olio prende fuoco: stagli lontano, o passaci a sfera", 2.5)
			if _t > 0.7 + quanti * 0.4 + 0.5:
				_cambia("appesa")
		"mira_tonfo":
			var tempo := PREAVVISO_TONFO * (0.9 if infuriata() else 1.0)
			if _t < tempo - BLOCCA_MIRA:
				_mira = _x_tonfo()
			position.x = move_toward(position.x, _mira, 16.0 * U * delta)
			if is_instance_valid(_segno):
				_segno.global_position.x = _mira
			quota_corpo = move_toward(quota_corpo, ALTO + 0.8, 2.0 * delta)
			if _t > tempo:
				position.x = _mira
				_da = Vector2(0, quota_corpo)
				_contatto = false
				_cambia("tonfo")
		"tonfo":
			var k := clampf(_t / 0.17, 0.0, 1.0)
			quota_corpo = lerpf(_da.y, 0.0, k * k)
			if k >= 1.0 and _fatti == 0:
				_fatti = 1
				_togli_segno()
				_botto(position.x, 1.0)
				_schiaccia(position.x, 2.1 * U, 3.0 * U, 22.0)
			if _fatti == 1 and infuriata() and _t > 0.17 + RITARDO_ONDE:
				_fatti = 2
				for v in [-1.0, 1.0]:
					_onda(position.x + v * 60.0, v)
			if _t > 0.8:
				_cambia("risale")
		"risale":
			quota_corpo = move_toward(quota_corpo, ALTO, 6.0 * delta)
			if absf(quota_corpo - ALTO) < 0.05:
				_cambia("appesa")
		"stanca":
			_contatto = false
			quota_corpo = move_toward(quota_corpo, 0.1, 7.0 * delta)
			if _t > 0.5:
				cristallo_aperto = true
				_avviso_una_volta("stanca", "È stanca: colpisci il cuore, anche dalle benne!")
			if _t > STANCA:
				cristallo_aperto = false
				_cambia("risale")
	position.y = suolo() - quota_corpo * U


## Dove si lascia cadere: su Nives, ma mai così a destra da stringerla contro gli ingranaggi.
func _x_tonfo() -> float:
	return minf(_x_nives(MEZZA * 0.6), x_destra - 7.0 * U)


func _segue(v: float, delta: float, scarto := 0.0) -> void:
	var meta := clampf(_nives.global_position.x + scarto, x_sinistra + MEZZA, x_destra - MEZZA)
	position.x = move_toward(position.x, meta, v * U * delta)


## Palla d'olio in arco: la prima su Nives, le altre ai suoi lati. Dove cade resta una pozza.
func _sputa(i: int) -> void:
	var x := clampf(_nives.global_position.x + [0.0, 5.0, -5.0, 0.0][i] * U, x_sinistra + 1.5 * U, x_destra - 1.5 * U)
	var da := global_position + Vector2(_dir * 26.0, -62.0)
	var volo := 1.15
	var p := Olio.new()
	p.livello = livello
	p.aspetto = "mortaio"
	p.gravita = 20.0 * U
	p.velocita = Vector2((x - da.x) / volo, (suolo() - da.y) / volo - 0.5 * p.gravita * volo)
	p.danno = 14.0
	p.durata = 3.0
	livello.add_child(p)
	p.global_position = da
	_segno_a_terra("lama", x, volo).fine = volo
	Suoni.suona("sputo", -3.0)


# --- Danni -------------------------------------------------------------------------------

func ferisci(danno: int, parte: String) -> void:
	if _vinto or stato in ["ingresso", "crolla", "cabina", "esce", "sale", "scende"]:
		return
	if _orologio - float(_ultimo_colpo.get(parte, -1.0)) < 0.05:
		return
	_ultimo_colpo[parte] = _orologio
	if not (parte == "cristallo" and cristallo_aperto):
		var dove := _cuore.global_position if parte == "cristallo" else _corpo.global_position
		_segnale.parata(dove)
		if fase == 2 and stato in ["passo", "rincorsa", "carica", "urto", "molleggia", "salto", "atterra", "lancia_ruote"]:
			# la lamiera cede anche ai colpi, più lentamente che contro i pistoni
			_colpi_cabina += danno
			Suoni.suona("lamiera", -9.0)
			_sprite.modulate = Color(1.35, 1.3, 1.25)
			create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.1)
			if _colpi_cabina >= COLPI_PER_CREPA and not stato in ["salto", "carica"]:
				_incrina()
			return
		Suoni.suona("parata", -6.0)
		return
	vita -= danno
	_sprite.modulate = Color(2.2, 1.9, 1.7)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)
	Suoni.suona("colpo_boss", -3.0)
	Partita.punti(10 * danno)
	if vita <= 0:
		vita = 0
		cristallo_aperto = false
		_fine_fase.call_deferred()  # siamo dentro un urto: i corpi nuovi si creano a fisica ferma


func urto(danno: int, parte: String) -> void:
	ferisci(danno, parte)


func _fine_fase() -> void:
	Partita.punti(Partita.vale(6000))
	cristallo_aperto = false
	_contatto = false
	_togli_segno()
	for n in get_tree().get_nodes_in_group("proiettile_nemico"):
		n.queue_free()
	Effetti.scuoti(0.9)
	Suoni.suona("piovra", 0.0, 0.8)
	if fase < 3:
		livello.lascia_energia(global_position + Vector2(0, -80))
	if fase == 1:
		livello.fase_boss = 2
		_togli_braccio()
		_cadono_attrezzi()
		_cambia("crolla")
	elif fase == 2:
		livello.fase_boss = 3
		_inizia_fase3()
	else:
		_finale()


## Gli attrezzi, rotti, le cadono dalle braccia.
func _cadono_attrezzi() -> void:
	for i in 4:
		var s := Sprite2D.new()
		s.texture = Grafica.immagine("rotto_%d" % i)
		s.scale = Vector2.ONE * 0.8
		s.z_index = -3
		s.modulate = Color(0.75, 0.68, 0.74)
		livello.add_child(s)
		var a := Vector2(clampf(position.x + [-6.5, 5.0, -3.6, 7.4][i] * U, x_sinistra + 60.0, x_destra - 60.0), suolo() - 26.0)
		var da := global_position + Vector2(0, -90)
		s.global_position = da
		var tw := s.create_tween()
		tw.tween_method(func(k: float):
			s.global_position = da.lerp(a, k) + Vector2(0, -110.0 * sin(k * PI))
			s.rotation = (1.0 - k) * 5.0, 0.0, 1.0, 0.8 + i * 0.08)
		tw.tween_callback(func(): Effetti.polvere(livello, a + Vector2(0, 20)))
		tw.tween_interval(1.2)
		tw.tween_property(s, "position:y", a.y + 90.0, 1.4)
		tw.tween_callback(s.queue_free)


# --- La sconfitta ---------------------------------------------------------------------------

## Colpita al cuore cerca di risalire: si aggrappa alla ruota, e gli ingranaggi le prendono le braccia.
func _finale() -> void:
	_vinto = true
	_fatti = 0
	_cambia("colpita")
	_da = position
	for a in [_cuore, _corpo]:
		a.collision_layer = 0
	livello.hud.avviso("", 0.0)
	livello.svuota_nastro()
	Suoni.musica("")
	Suoni.suona("colpo_boss")
	Partita.punti(Partita.vale(30000))


## Dove finisce appesa: le braccia, nell'angolo in alto a destra del disegno, arrivano al perno.
func _presso_la_ruota() -> Vector2:
	var m: Dictionary = Grafica.manifesto()["f3_sconfitta"]
	return livello.sfondo.perno() + Vector2(-float(m["frame_w"]) * 0.5 + 22.0, float(m["frame_h"]) - 14.0)


func _fine() -> void:
	match stato:
		"colpita":
			if fmod(_t, 0.18) < 0.017:
				Effetti.esplosione(livello, global_position + Vector2(randf_range(-50, 50), randf_range(-170, -50)), Color(1.0, 0.5, 0.2), 0.7)
				Suoni.suona("esplosione", -8.0, randf_range(0.9, 1.3))
			if _t > 1.1:
				_da = position
				_cambia("aggrappata")
				Suoni.suona("piovra", -1.0, 0.75)
				z_index = -7  # è finita sulla draga, dietro a tutto il resto
		"aggrappata":
			var k := ease(clampf(_t / 1.2, 0.0, 1.0), -2.0)
			position = _da.lerp(_presso_la_ruota(), k)
			_sprite.scale = Vector2.ONE * lerpf(1.29, 1.0, k)
			_sprite.modulate = Color.WHITE.lerp(Color(0.85, 0.78, 0.86), k)
			if _t > 1.3 and _fatti == 0:
				_fatti = 1
				Effetti.scuoti(1.0)
				Suoni.suona("ferraglia_piovra", 0.0, 0.7)
				livello.sfondo.gira(0.9)
				Grafica.effetto(livello, "urto", livello.sfondo.perno(), false, 1.3)
			if _t > 1.3:
				livello.sfondo.strappi = clampf((_t - 1.3) / 1.2, 0.0, 1.0)
				if fmod(_t, 0.35) < 0.017:
					Effetti.scintille(livello, livello.sfondo.perno() + Vector2(randf_range(-50, 50), randf_range(-50, 50)), Color(1.0, 0.7, 0.3))
					Suoni.suona("lamiera", -6.0, 0.6)
			if _t > 3.4 and _fatti == 1:
				_fatti = 2
				sconfitto.emit()


func _draw() -> void:
	var lampo := 0.5 + 0.5 * sin(_t * 22.0)
	match stato:
		"rincorsa":
			var k := clampf(_t / PREAVVISO_CARICA, 0.0, 1.0)
			var lungo := (x_destra - global_position.x) if _dir > 0.0 else (global_position.x - x_sinistra)
			_frecce(100.0, lungo, -12.0, k, lampo)
		"affila":
			# da che altezza passerà la sega
			var k := clampf(_t / PREAVVISO_SEGA, 0.0, 1.0)
			var lungo := (x_destra - global_position.x) if _dir > 0.0 else (global_position.x - x_sinistra)
			_frecce(150.0, lungo, -ALTA * U + 22.0 if _corrente == "sega_alta" else -12.0, k, lampo)
		"mira_gancio":
			var k := clampf(_t / PREAVVISO_GANCIO, 0.0, 1.0)
			var lungo := (x_destra - global_position.x) if _dir > 0.0 else (global_position.x - x_sinistra)
			draw_line(Vector2(_dir * 120.0, -QUOTA_GANCIO * U), Vector2(_dir * lungo, -QUOTA_GANCIO * U), Color(1.0, 0.62, 0.32, 0.2 + 0.5 * k * lampo), 2.0)


func _frecce(da: float, a: float, y: float, k: float, lampo: float) -> void:
	var i := 0
	var x := da
	while x < a:
		var forza := clampf(k * 9.0 - i * 0.6, 0.0, 1.0) * (0.45 + 0.45 * lampo)
		draw_colored_polygon(PackedVector2Array([Vector2(_dir * (x - 9), y - 10), Vector2(_dir * (x + 9), y), Vector2(_dir * (x - 9), y + 10)]), Color(1.0, 0.86, 0.5, forza))
		x += 34.0
		i += 1


# --- Proiettili ----------------------------------------------------------------------------

## Onda di rottami: cresce appena nata, poi corre; alla fine ricade. Si salta.
class Onda extends "res://scripts/proiettile_nemico.gd":
	func _ready() -> void:
		super._ready()
		_sprite.visible = false
		var v: AnimatedSprite2D = Grafica.sprite("ondata")
		v.flip_h = velocita.x > 0.0
		v.play("ondata")
		add_child(v)

	func _physics_process(delta: float) -> void:
		# nasce lenta e prende velocità: anche da vicino si fa in tempo a saltarla
		velocita.x = move_toward(velocita.x, signf(velocita.x) * 9.0 * U, 12.0 * U * delta)
		super._physics_process(delta)
		if durata < 0.05:
			_fine()

	func _fine() -> void:
		if is_queued_for_deletion():
			return
		Grafica.effetto(get_parent(), "ondata_fine", global_position)
		queue_free()


## Ingranaggio che corre sul pavimento. Si salta.
class Ruota extends "res://scripts/proiettile_nemico.gd":
	var _vista: Sprite2D

	func _ready() -> void:
		super._ready()
		_sprite.visible = false
		_vista = Sprite2D.new()
		_vista.texture = Grafica.immagine("ingranaggio_corre")
		_vista.position.y = -20.0
		add_child(_vista)

	func _physics_process(delta: float) -> void:
		super._physics_process(delta)
		_vista.rotation += velocita.x / 24.0 * Partita.passo(delta)

	func _fine() -> void:
		if is_queued_for_deletion():
			return
		Effetti.scintille(get_parent(), global_position + Vector2(0, -16), Color(1.0, 0.7, 0.3))
		Suoni.suona("lamiera", -6.0)
		queue_free()


## Rottame lanciato dalla benna.
class Rottame extends "res://scripts/proiettile_nemico.gd":
	var quale := 0
	var _vista: Sprite2D

	func _ready() -> void:
		super._ready()
		_sprite.visible = false
		_vista = Sprite2D.new()
		_vista.texture = Grafica.immagine("rottame_%d" % quale)
		add_child(_vista)

	func _physics_process(delta: float) -> void:
		super._physics_process(delta)
		_vista.rotation += 7.0 * Partita.passo(delta)

	func _fine() -> void:
		if is_queued_for_deletion():
			return
		Effetti.polvere(get_parent(), global_position)
		Suoni.suona("lamiera", -8.0, 0.8)
		queue_free()


## Palla d'olio: dove cade lascia una pozza che poi prende fuoco.
class Olio extends "res://scripts/proiettile_nemico.gd":
	var livello: Node
	var _vista: AnimatedSprite2D

	func _ready() -> void:
		super._ready()
		_sprite.visible = false
		_vista = Grafica.sprite("olio")
		_vista.speed_scale = Partita.ritmo
		_vista.offset = Vector2.ZERO
		_vista.play("olio")
		add_child(_vista)

	func _physics_process(delta: float) -> void:
		super._physics_process(delta)
		_vista.rotation = velocita.angle() + PI  # nel disegno la testa è a sinistra

	func _fine() -> void:
		if is_queued_for_deletion():
			return
		Suoni.suona("gorgoglio", -10.0, 1.3)
		var a_terra: float = livello.quota(0)
		if global_position.y > a_terra - 0.8 * U:
			Grafica.effetto(get_parent(), "schizzo", Vector2(global_position.x, a_terra))
			livello.nuova_pozza.call_deferred(global_position.x)
		queue_free()
