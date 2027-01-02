extends Node2D
## La Vipera Cornuta, mega boss del bioma D (il deserto di vetro), in tre fasi.
## Il punto debole è la sacca di vetro fuso in gola: si colpisce solo a bocca aperta (anello che
## pulsa); gli altri colpi sono parati (scintilla grigia).
##   Fase 1, sul vetro: striscia fino a qualche passo da Nives, si raccoglie (preavviso: il segno a
##     terra la segue, poi si ferma) e scatta. A vuoto le zanne restano conficcate. Varianti: due
##     scatti di fila; una capocciata a terra che solleva due onde di sabbia, da saltare.
##   Fase 2, nella bufera: avvolta alla colonna, scuote le scaglie (cadono sui segni) oppure si sporge
##     e soffia. Il vento spinge verso le punte di vetro alle pareti; dietro le onde di vetro non
##     arriva, e da lì si colpisce la gola; ma un soffio intero le rompe, e bisogna cambiare lato.
##     Ferita abbastanza cade stordita, e quando risale è più cattiva: dopo la prima caduta fa piovere
##     scaglie anche mentre soffia, dopo la seconda soffia due volte di fila.
##   Fase 3, la muta: incandescente, sputa gocce che diventano pozze (prima scottano, poi sono vetro
##     scivoloso) e attraversa la sala strisciando. Dopo ogni traversata ansima a bocca aperta.
##     Sfinita, si irrigidisce in una statua: travolta a sfera va in pezzi contro la duna.

signal sconfitto

const U := 29.0
const ProiettileNemico := preload("res://scripts/proiettile_nemico.gd")
const Gipeto := preload("res://scripts/gipeto.gd")  # preavvisi a terra e anello del punto debole
const Talpa := preload("res://scripts/talpa.gd")  # le parti colpibili
const Grafica := preload("res://scripts/vipera_grafica.gd")
const VITA_FASI := {1: 110, 2: 150, 3: 85}
const MOSSE := {
	1: ["scatto", "scatto", "onde", "doppio", "scatto", "onde"],
	2: ["soffio", "scaglie"],
	3: ["sputo", "striscio", "sputo", "striscio", "striscio"],
}
const ANIMAZIONI := ["f1_striscia", "f1_raccolta", "f1_scatto", "f1_conficcata", "f2_colonna", "f2_scaglie",
	"f2_soffio", "f2_caduta", "f3_muta", "f3_striscia", "f3_sputo", "f3_statua"]
const MEZZA := 100.0  # mezza lunghezza: quanto resta lontana dalle pareti
const MORSO := 104.0  # distanza fra il centro del corpo e le zanne conficcate
const PREAVVISO_SCATTO := 1.2
const PREAVVISO_RISCATTO := 1.0  # il secondo dei due scatti di fila
const BLOCCA_MIRA := 0.55  # da qui il segno a terra non segue più Nives
const VOLO_SCATTO := 0.26
const PREAVVISO_SOFFIO := 1.1
const DURATA_SOFFIO := 3.2
const PREAVVISO_BIS := 0.9  # il secondo soffio di fila, dopo due cadute
const FERITE_PER_CADERE := 30  # vita persa sulla colonna prima di mollare la presa
const STORDITA := 2.6
const RINCORSA := 0.85

var nome_boss := "La Vipera Cornuta"
var livello: Node  # StageBossD
var x_sinistra := 0.0  # pareti dell'arena (pixel)
var x_destra := 0.0
var fase := 1
var vita := 110
var vita_max := 110
var cadute := 0  # fase 2: quante volte è caduta dalla colonna
var _ferite := 0  # fase 2: vita persa da quando è sulla colonna
var _piovute := 0  # fase 2: scaglie lasciate cadere durante il soffio
var _bis := false  # fase 2: questo è il secondo soffio di fila

var stato := ""
var cristallo_aperto := false  # la gola è scoperta (il nome serve al Segnale in comune col Gipeto)
var _t := 0.0
var _orologio := 0.0
var _mossa := 0
var _corrente := ""
var _dir := -1.0  # verso cui guarda (i disegni guardano a sinistra)
var _nives: CharacterBody2D
var _da := 0.0
var _a := 0.0
var _mira := 0.0  # dove cadranno le zanne
var _segno: Node2D
var _fatti := 0
var _contatto := false
var _vinto := false
var _velocita := 0.0
var _doppia := false  # il secondo scatto (fase 1) o la seconda traversata (fase 3) di fila
var _ultimo_colpo := {}
var _spiegato := {}
var _sprite: AnimatedSprite2D
var _gola: Area2D
var _corpo: Area2D
var _urto: Area2D
var _segnale: Node2D


func _ready() -> void:
	add_to_group("boss")
	z_index = -1
	_nives = get_tree().get_first_node_in_group("giocatrice")
	_sprite = AnimatedSprite2D.new()
	_sprite.speed_scale = Partita.ritmo
	_sprite.sprite_frames = Grafica.strisce(ANIMAZIONI)
	add_child(_sprite)
	var cerchio := CircleShape2D.new()
	cerchio.radius = 27.0
	_gola = _area(cerchio, "cristallo")
	var r := RectangleShape2D.new()
	r.size = Vector2(110, 60)
	_corpo = _area(r, "corpo")
	Sagoma.segui(_corpo, _sprite, func(): return cristallo_aperto)
	_urto = Area2D.new()
	_urto.collision_layer = 0
	_urto.collision_mask = 2
	var f := CollisionShape2D.new()
	var ru := RectangleShape2D.new()
	ru.size = Vector2(130, 46)  # più basso e stretto del disegno: coda e corna non feriscono
	f.shape = ru
	f.position.y = -26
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
			Suoni.suona("sibilo", -2.0)
			Suoni.suona("sonaglio", -4.0)
		2: _inizia_fase2()
		3: _inizia_fase3()
	_posa()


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


func cristallo_globale() -> Vector2:
	return _gola.global_position


func _physics_process(delta: float) -> void:
	delta = Partita.passo(delta)
	_t += delta
	_orologio += delta
	queue_redraw()
	if _vinto:
		_fine_statua()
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
	if stato == "sfinito" and _t > 0.8:
		var n := _nives
		if n.raccolta and absf(n.velocita_rotola) > 8.0 * U and absf(n.global_position.x - global_position.x) < 1.9 * U \
				and n.global_position.y > global_position.y - 3.0 * U:
			_finale()


# --- Posa e parti colpibili --------------------------------------------------------

## Sceglie il disegno secondo lo stato. `fermo` blocca un fotogramma preciso.
func _posa() -> void:
	var nome := "f1_raccolta"
	var fermo := -1
	var trema := false
	match stato:
		"ingresso": fermo = clampi(int(_t * 5.0), 0, 5)
		"striscia", "va_colonna": nome = "f1_striscia"
		"raccolta":
			fermo = clampi(int(_t / PREAVVISO_SCATTO * 7.0), 0, 5)
			trema = _t > BLOCCA_MIRA
		"ricarica": fermo = 3 + int(_t * 12.0) % 3
		"scatto", "capocciata":
			nome = "f1_scatto"
			fermo = clampi(int(_t / VOLO_SCATTO * 6.0), 0, 5)
		"conficcata":
			nome = "f1_conficcata"
			fermo = int(_t * 5.0) % 2 if _t < 1.7 else clampi(2 + int((_t - 1.7) * 6.0), 2, 5)
		"sibila":
			nome = "f1_conficcata"
			fermo = clampi(int(_t * 9.0), 0, 3) if _t < 0.45 else 4 + int(_t * 5.0) % 2
		"colonna": nome = "f2_colonna"
		"scaglie":
			nome = "f2_scaglie"
			fermo = int(_t * 12.0) % 2 if _t < 0.7 else (2 + int(_t * 10.0) % 2 if _t < 2.0 else (4 if _t < 2.2 else 5))
			trema = _t < 2.0
		"soffio":
			nome = "f2_soffio"
			fermo = (0 if _t < 0.15 else 1) if _t < _preavviso_soffio() else 2 + int(_t * 8.0) % 2
		"smette":
			nome = "f2_soffio"
			fermo = 4 if _t < 0.25 else 5
		"cade":
			nome = "f2_caduta"
			fermo = 0 if _t < 0.2 else (1 if _t < 0.45 else 2)
		"stordita":
			nome = "f2_caduta"
			fermo = 3
		"risale":
			nome = "f2_caduta"
			fermo = 4 if _t < 0.35 else 5
		"muta":
			nome = "f3_muta"
			fermo = clampi(int(_t * 3.4), 0, 5)
			trema = _t < 0.55
		"attesa3":
			nome = "f3_sputo"
			fermo = 5
		"sputo":
			nome = "f3_sputo"
			fermo = 0 if _t < 0.3 else (1 if _t < 1.1 else (2 + int((_t - 1.1) * 5.0) % 2 if _fatti < _gocce() or _t < _fine_sputo() - 0.3 else 4))
		"rincorsa":
			nome = "f3_striscia"
			fermo = 0
			trema = true
		"striscio":
			nome = "f3_striscia"
			fermo = 1 + int(_t * 14.0) % 5
		"ansima":
			nome = "f3_sputo"
			fermo = 0 if _t < 0.2 else 2 + int(_t * 4.0) % 2
		"sfinito":
			nome = "f3_statua"
			fermo = clampi(int(_t * 2.5), 0, 2)
		"in_pezzi":
			nome = "f3_statua"
			fermo = clampi(3 + int(_t * 5.0), 3, 5)
	if _sprite.animation != nome:
		_sprite.play(nome)
	if fermo >= 0:
		_sprite.pause()
		_sprite.frame = fermo
	elif not _sprite.is_playing():
		_sprite.play(nome)
	_sprite.flip_h = _dir > 0.0
	_sprite.position = Vector2(randf_range(-1.5, 1.5) if trema else 0.0, -float(Grafica.manifesto()[nome]["frame_h"]) * 0.5 + (12.0 if nome == "f3_muta" else 3.0))


func _parti() -> void:
	var lista: Array = Grafica.manifesto()[_sprite.animation].get("gola", [])
	var g = lista[_sprite.frame] if _sprite.frame < lista.size() else null
	if g != null:
		_gola.position = Vector2(-g[0] if _dir > 0.0 else g[0], float(g[1]) + 3.0)
	# a bocca chiusa la gola non esiste: i colpi incontrano solo il corpo
	_gola.collision_layer = 4 if g != null or cristallo_aperto else 0
	_gola.attivo = cristallo_aperto
	_corpo.position = Vector2(-_dir * 14.0, -32.0)
	(_corpo.get_child(0).shape as RectangleShape2D).size = Vector2(110, 60)
	if stato in ["colonna", "scaglie", "soffio", "smette"]:
		_corpo.position = Vector2(0, -66.0)
		(_corpo.get_child(0).shape as RectangleShape2D).size = Vector2(70, 110)


func _guarda_nives() -> void:
	if absf(_nives.global_position.x - global_position.x) > 4.0:
		_dir = signf(_nives.global_position.x - global_position.x)


func _avviso_una_volta(chiave: String, testo: String, durata := 2.5) -> void:
	if _spiegato.has(chiave):
		return
	_spiegato[chiave] = true
	livello.hud.avviso(testo, durata)


func _dentro(x: float, margine := MEZZA) -> float:
	return clampf(x, x_sinistra + margine, x_destra - margine)


func _nuovo_segno(tipo: String, x: float, preavviso: float, largo := false) -> Node2D:
	_togli_segno()
	_segno = _segno_a_terra(tipo, x, preavviso, largo)
	return _segno


func _segno_a_terra(tipo: String, x: float, preavviso: float, largo := false) -> Node2D:
	var s := Gipeto.Segno.new()
	s.tipo = tipo
	s.preavviso = preavviso
	s.largo = largo
	livello.add_child(s)
	s.global_position = Vector2(x, suolo())
	return s


func _togli_segno() -> void:
	if is_instance_valid(_segno):
		_segno.queue_free()
	_segno = null


## Morso: colpisce attorno alle zanne. A sfera Nives è immune, come per ogni contatto.
func _morde(x: float, raggio: float, danno: float) -> void:
	var n := _nives
	if not n.raccolta and absf(n.global_position.x - x) < raggio and n.global_position.y > suolo() - 2.2 * U:
		n.ferisci(danno, Vector2(global_position.x, suolo()))


# --- Fase 1: sul vetro -----------------------------------------------------------------

func _fase1(delta: float) -> void:
	match stato:
		"ingresso":
			if _t > 1.5:
				_nuova_mossa1()
		"striscia":
			# si porta a sette passi da Nives, dalla parte dove c'è più spazio
			var nx := _nives.global_position.x
			var lato := signf(global_position.x - nx) if absf(global_position.x - nx) > 2.0 * U else signf((x_sinistra + x_destra) * 0.5 - nx)
			if nx + lato * 7.0 * U > x_destra - MEZZA or nx + lato * 7.0 * U < x_sinistra + MEZZA:
				lato = -lato if absf(global_position.x - nx) > 9.0 * U else lato
			var meta := _dentro(nx + lato * 7.0 * U)
			var passo := move_toward(position.x, meta, 6.5 * U * delta)
			if absf(passo - position.x) > 0.1:
				_dir = signf(passo - position.x)
			position.x = passo
			if fmod(_t, 0.35) < delta:
				Suoni.suona("sabbia", -14.0, 1.2)
			if (absf(position.x - meta) < 0.6 * U and _t > 0.5) or _t > 1.8:
				_raccogli()
		"raccolta", "ricarica":
			var preavviso := PREAVVISO_SCATTO if stato == "raccolta" else PREAVVISO_RISCATTO
			if _t < preavviso - (PREAVVISO_SCATTO - BLOCCA_MIRA):
				_guarda_nives()
				_mira = _punto_morso()
			if is_instance_valid(_segno):
				_segno.global_position.x = _mira
			if _t > preavviso:
				_da = position.x
				_a = _dentro(_mira - _dir * MORSO)
				if _corrente == "onde":
					_a = _da
				_contatto = _corrente != "onde"
				_cambia("capocciata" if _corrente == "onde" else "scatto")
				Suoni.suona("morso", -2.0, 0.7)
		"scatto":
			var k := clampf(_t / VOLO_SCATTO, 0.0, 1.0)
			position.x = lerpf(_da, _a, k * k)
			if k >= 1.0:
				_affonda()
		"capocciata":
			if _t > VOLO_SCATTO:
				_onde()
		"conficcata":
			if _corrente == "doppio" and not _doppia:
				if _t > 0.45:
					# strappa subito le zanne e riscatta
					_doppia = true
					cristallo_aperto = false
					_guarda_nives()
					_mira = _punto_morso()
					_cambia("ricarica")
					_nuovo_segno("lama", _mira, PREAVVISO_RISCATTO, true)
					Suoni.suona("sonaglio", -6.0, 1.3)
			elif _t > 2.5:
				_nuova_mossa1()
		"sibila":
			if _t > 0.3:
				cristallo_aperto = true
			if _t > 2.2:
				_nuova_mossa1()


func _punto_morso() -> float:
	var x := clampf(_nives.global_position.x, position.x - 10.5 * U, position.x + 10.5 * U)
	return clampf(x, x_sinistra + 12.0, x_destra - 12.0)


func _nuova_mossa1() -> void:
	cristallo_aperto = false
	_doppia = false
	_corrente = MOSSE[1][_mossa % MOSSE[1].size()]
	_mossa += 1
	_cambia("striscia")
	_contatto = true


func _raccogli() -> void:
	_contatto = false
	_guarda_nives()
	_mira = _punto_morso()
	_cambia("raccolta")
	Suoni.suona("sonaglio", -3.0)
	if _corrente == "onde":
		_nuovo_segno("onde", position.x + _dir * MORSO, PREAVVISO_SCATTO)
		_avviso_una_volta("onde", "Salta le onde di sabbia!", 2.0)
	else:
		_nuovo_segno("lama", _mira, PREAVVISO_SCATTO, true)
		_avviso_una_volta("scatto", "Quando il segno si ferma, scappa lontano da lei!")


## Le zanne entrano nel pavimento: se Nives è lì sotto è morsa, altrimenti la gola resta scoperta.
func _affonda() -> void:
	_contatto = false
	_togli_segno()
	_cambia("conficcata")
	var x := position.x + _dir * MORSO
	_morde(x, 1.5 * U, 22.0)
	cristallo_aperto = true
	Effetti.scuoti(0.7)
	Suoni.suona("schianto", -4.0)
	Grafica.effetto(livello, "scaglia_rotta", Vector2(x, suolo()))
	_avviso_una_volta("gola", "Le zanne sono bloccate: colpisci la gola!")


## Capocciata a terra: due onde di sabbia e schegge corrono sul pavimento, si saltano.
func _onde() -> void:
	_togli_segno()
	_cambia("sibila")
	Effetti.scuoti(0.9)
	Suoni.suona("schianto")
	var x := position.x + _dir * MORSO
	_morde(x, 1.6 * U, 18.0)
	for verso in [-1.0, 1.0]:
		var p := Onda.new()
		p.aspetto = "onda"
		p.raso_terra = true
		p.velocita = Vector2(verso * 8.5 * U, 0)
		p.danno = 16.0
		p.durata = 2.4
		livello.add_child(p)
		p.global_position = Vector2(x + verso * 14.0, suolo() - 2.0)


# --- Fase 2: nella bufera ----------------------------------------------------------------

func _inizia_fase2() -> void:
	fase = 2
	vita_max = Partita.vita_mostro(VITA_FASI[2])
	vita = vita_max
	cadute = 0
	cristallo_aperto = false
	_contatto = false
	_mossa = 0
	_da = position.x
	_a = (x_sinistra + x_destra) * 0.5
	_dir = signf(_a - _da) if absf(_a - _da) > 4.0 else -1.0
	_cambia("va_colonna")
	livello.prepara_bufera()
	livello.hud.avviso("Si alza la bufera: cerca riparo dietro le onde di vetro", 3.5)
	Suoni.suona("sibilo", -2.0, 0.8)


func _fase2(_delta: float) -> void:
	match stato:
		"va_colonna":
			var durata := maxf(absf(_a - _da) / (10.0 * U), 0.2)
			position.x = lerpf(_da, _a, clampf(_t / durata, 0.0, 1.0))
			if _t > durata:
				_avvolge()
		"colonna":
			_guarda_nives()
			if _t > 0.9:
				_corrente = MOSSE[2][_mossa % MOSSE[2].size()]
				_mossa += 1
				_fatti = 0
				_cambia(_corrente)
				if _corrente == "soffio":
					_bis = false
					_prende_fiato()
					_avviso_una_volta("soffio", "Soffia! Dalla scia dell'onda di vetro colpisci la gola", 3.0)
				else:
					Suoni.suona("sonaglio", -1.0, 0.9)
					_avviso_una_volta("scaglie", "Le scaglie cadono sui segni a terra", 2.0)
		"scaglie":
			if _fatti < (6 if cadute < 2 else 8) and _t > 0.7 + _fatti * 0.24:
				_lascia_scaglia(_fatti % 3 == 0)
				_fatti += 1
			if _t > 3.3:
				_cambia("colonna")
		"soffio":
			_soffia()
		"smette":
			if _t > 0.5:
				if cadute >= 2 and not _bis:
					# riprende subito fiato, dalla parte dove è andata Nives
					_bis = true
					_fatti = 0
					_guarda_nives()
					_cambia("soffio")
					_prende_fiato()
					_avviso_una_volta("bis", "Soffia di nuovo: passa alle sue spalle!", 1.5)
				else:
					_cambia("colonna")
		"cade":
			if _t > 0.45 and _fatti == 0:
				_fatti = 1
				Effetti.scuoti(1.0)
				Suoni.suona("schianto")
				for i in 5:
					Effetti.polvere(livello, global_position + Vector2(randf_range(-90, 90), 0))
			if _t > 0.65:
				_cambia("stordita")
				cristallo_aperto = true
				_avviso_una_volta("stordita", "È caduta: addosso!", 1.8)
		"stordita":
			if _t > STORDITA:
				cristallo_aperto = false
				_cambia("risale")
				Suoni.suona("sonaglio", -4.0)
		"risale":
			if _t > 0.8:
				_avvolge()


func _avvolge() -> void:
	position.x = (x_sinistra + x_destra) * 0.5
	livello.mostra_colonna("")  # la colonna è disegnata insieme alla Vipera
	livello.mostra_guida()
	livello.prepara_bufera()  # ogni volta che si riavvolge le onde sono di nuovo intere
	_ferite = 0
	_guarda_nives()
	_cambia("colonna")
	for i in 4:
		Effetti.polvere(livello, global_position + Vector2(randf_range(-40, 40), -i * 40.0))
	Suoni.suona("sgretola", -4.0)


func _preavviso_soffio() -> float:
	return PREAVVISO_BIS if _bis else PREAVVISO_SOFFIO


func _prende_fiato() -> void:
	_piovute = 0
	cristallo_aperto = true
	livello.soffia(_dir, _preavviso_soffio())
	Suoni.suona("sibilo", -2.0, 1.2)


## Una scaglia che punta Nives, oppure una sparsa.
func _lascia_scaglia(su_nives: bool) -> void:
	var x := _nives.global_position.x
	if not su_nives:
		x = randf_range(x_sinistra + 1.5 * U, x_destra - 1.5 * U)
		if absf(x - _nives.global_position.x) < 3.0 * U:  # non chiude la via di fuga
			x = _nives.global_position.x + signf(x - _nives.global_position.x + 0.01) * 4.0 * U
	x = clampf(x, x_sinistra + 14.0, x_destra - 14.0)
	var s := Scaglia.new()
	s.preavviso = 1.15
	livello.add_child(s)
	s.global_position = Vector2(x, suolo())
	Suoni.suona("tintinnio", -12.0, randf_range(0.8, 1.2))


func _soffia() -> void:
	var t := _t - _preavviso_soffio()
	if t < 0.0:
		return
	if t > DURATA_SOFFIO:
		cristallo_aperto = false
		livello.ferma_vento()
		_cambia("smette")
		return
	# dopo la prima caduta anche il riparo è insidiato: una scaglia (due, dopo la seconda) cade dove sta
	# Nives. La scia dell'onda è larga abbastanza da scansarsi senza uscire al vento
	if _piovute < cadute and t > 0.3 + _piovute * 1.4:
		_piovute += 1
		_lascia_scaglia(true)
	# schegge portate dal soffio: ad altezza d'uomo, le ondate di vetro le fermano
	if t > 0.25 + _fatti * 0.55:
		_fatti += 1
		var p := Scheggia.new()
		p.livello = livello
		p.aspetto = "mortaio"
		p.velocita = Vector2(_dir * 13.0 * U, 0.0)
		p.danno = 12.0
		p.durata = 2.0
		Grafica.veste(p, "scheggia")
		livello.add_child(p)
		p.global_position = Vector2(_gola.global_position.x + _dir * 20.0, suolo() - (24.0 if _fatti % 2 else 42.0))
		Grafica.effetto(livello, "folata", _gola.global_position + Vector2(_dir * 46.0, 0), false).flip_h = _dir < 0.0


## Ferita abbastanza, molla la presa e cade sulla schiena.
func _cade() -> void:
	cadute += 1
	cristallo_aperto = false
	_fatti = 0
	livello.ferma_vento()
	livello.mostra_colonna("colonna_monca")
	_cambia("cade")
	Suoni.suona("stridio", -3.0, 0.7)


# --- Fase 3: la muta ---------------------------------------------------------------------

func _inizia_fase3() -> void:
	fase = 3
	vita_max = Partita.vita_mostro(VITA_FASI[3])
	vita = vita_max
	cristallo_aperto = false
	_contatto = false
	_doppia = false
	_mossa = 0
	livello.finisce_bufera()
	livello.mostra_colonna("colonna_spezzata")
	_guarda_nives()
	_cambia("muta")
	livello.hud.avviso("Cambia pelle: attenta al vetro fuso!", 3.0)
	Suoni.suona("sgretola", -2.0)
	Suoni.suona("sibilo", -2.0, 0.7)
	Effetti.scuoti(0.8)


func _gocce() -> int:
	return 4 if vita * 2 <= vita_max else 3


func _fine_sputo() -> float:
	return 1.1 + _gocce() * 0.4 + 0.7


func _fase3(delta: float) -> void:
	match stato:
		"muta":
			if _t > 2.0:
				_riprende()
		"attesa3":
			_guarda_nives()
			if _t > 0.7:
				_corrente = MOSSE[3][_mossa % MOSSE[3].size()]
				_mossa += 1
				_fatti = 0
				if _corrente == "sputo":
					cristallo_aperto = true
					_cambia("sputo")
					Suoni.suona("gorgoglio", -2.0, 0.8)
					_avviso_una_volta("sputo", "Quando la gola si gonfia è scoperta!")
				else:
					_rincorsa()
		"sputo":
			if _fatti < _gocce() and _t > 1.1 + _fatti * 0.4:
				_sputa()
				_fatti += 1
			if _t > _fine_sputo() - 0.3:
				cristallo_aperto = false
			if _t > _fine_sputo():
				_riprende()
		"rincorsa":
			if _t > RINCORSA:
				_cambia("striscio")
				_contatto = true
				_velocita = 6.0 * U
				Suoni.suona("sabbia", -2.0, 0.8)
		"striscio":
			_velocita = move_toward(_velocita, 16.5 * U, 28.0 * U * delta)
			position.x += _dir * _velocita * delta
			if fmod(_t, 0.08) < delta:
				Effetti.scintille(livello, global_position + Vector2(-_dir * 80.0, -4.0), Color(1.0, 0.6, 0.25))
			var fine := x_destra - MEZZA if _dir > 0.0 else x_sinistra + MEZZA
			if (position.x - fine) * _dir >= 0.0:
				position.x = fine
				_contatto = false
				Effetti.scuoti(0.7)
				Suoni.suona("schianto", -4.0)
				_dir = -_dir
				if vita * 2 <= vita_max and not _doppia:
					_doppia = true  # a metà energia torna subito indietro
					_rincorsa()
					return
				_doppia = false
				_cambia("ansima")
				_avviso_una_volta("ansima", "È senza fiato: colpisci la gola!", 2.0)
		"ansima":
			cristallo_aperto = _t > 0.2
			if _t > 2.7:
				_riprende()


func _riprende() -> void:
	cristallo_aperto = false
	_cambia("attesa3")


func _rincorsa() -> void:
	# parte sempre verso la parete più lontana, così la traversata si legge
	if not _doppia:
		_dir = 1.0 if position.x < (x_sinistra + x_destra) * 0.5 else -1.0
	_cambia("rincorsa")
	Suoni.suona("carica", -3.0)
	_avviso_una_volta("striscio", "Saltala o attraversala a sfera!", 2.0)


## Goccia di vetro fuso in arco: la prima su Nives, le altre ai suoi lati. Un segno dice dove cade.
func _sputa() -> void:
	var scarto: float = [0.0, 5.5, -5.5, 0.0][_fatti]
	var x := clampf(_nives.global_position.x + scarto * U, x_sinistra + 1.5 * U, x_destra - 1.5 * U)
	var da := _gola.global_position + Vector2(_dir * 20.0, -8.0)
	var volo := 1.1
	var p := Goccia.new()
	p.livello = livello
	p.aspetto = "mortaio"
	p.gravita = 24.0 * U
	p.velocita = Vector2((x - da.x) / volo, (suolo() - da.y) / volo - 0.5 * p.gravita * volo)
	p.danno = 16.0
	p.durata = 3.0
	livello.add_child(p)
	p.global_position = da
	_segno_a_terra("lama", x, volo).fine = volo
	Suoni.suona("sparo_nemico", -4.0, 0.7)


# --- Danni -------------------------------------------------------------------------------

func ferisci(danno: int, parte: String) -> void:
	if _vinto or stato in ["ingresso", "va_colonna", "muta"]:
		return
	if _orologio - float(_ultimo_colpo.get(parte, -1.0)) < 0.05:
		return
	_ultimo_colpo[parte] = _orologio
	if stato == "sfinito" or not (parte == "cristallo" and cristallo_aperto):
		Suoni.suona("parata", -6.0)
		_segnale.parata(_gola.global_position if parte == "cristallo" else _corpo.global_position)
		return
	vita -= danno
	_sprite.modulate = Color(2.2, 1.9, 1.7)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)
	Suoni.suona("colpo_boss", -3.0)
	Partita.punti(10 * danno)
	if vita <= 0:
		vita = 0
		_fine_fase()
	elif stato == "soffio":
		_ferite += danno
		if _ferite >= FERITE_PER_CADERE:
			_cade()


func urto(danno: int, parte: String) -> void:
	ferisci(danno, parte)


func _fine_fase() -> void:
	Partita.punti(Partita.vale(5000))
	cristallo_aperto = false
	_contatto = false
	_togli_segno()
	for n in get_tree().get_nodes_in_group("proiettile_nemico"):
		n.queue_free()
	if fase == 1:
		livello.fase_boss = 2
		_inizia_fase2()
	elif fase == 2:
		livello.fase_boss = 3
		_inizia_fase3()
	else:
		_cambia("sfinito")
		vita = 1
		livello.hud.avviso("È diventata una statua: prendi la rincorsa e travolgila a sfera!", 3.5)
		Suoni.suona("stridio", -4.0, 0.6)


## Travolta a sfera la statua va in pezzi, che volano contro la duna: la duna crolla.
func _finale() -> void:
	_vinto = true
	vita = 0
	_fatti = 0
	_cambia("in_pezzi")
	for a in [_gola, _corpo]:
		a.collision_layer = 0
	livello.hud.avviso("", 0.0)
	Suoni.musica("")
	Suoni.suona("colpo_boss")
	Suoni.suona("sgretola")
	Effetti.scuoti(0.9)
	Partita.punti(Partita.vale(20000))
	for i in 9:
		_scheggia_contro_la_duna(i)


func _scheggia_contro_la_duna(i: int) -> void:
	var s: AnimatedSprite2D = Grafica.sprite("macerie_%d" % (i % 3))
	s.offset = Vector2.ZERO
	s.z_index = -4
	s.modulate = Color(0.55, 0.42, 0.45)
	s.scale = Vector2.ONE * randf_range(0.4, 0.7)
	livello.add_child(s)
	var da := global_position + Vector2(randf_range(-60, 60), randf_range(-120, -30))
	var a: Vector2 = livello.u(livello.CENTRO, livello.PAVIMENTO) + Vector2(randf_range(-110, 110), randf_range(-170, -60))
	s.global_position = da
	var tw := s.create_tween()
	tw.tween_method(func(k: float):
		s.global_position = da.lerp(a, k) + Vector2(0, -70.0 * sin(k * PI))
		s.rotation = k * 7.0, 0.0, 1.0, 0.7 + i * 0.04)
	tw.parallel().tween_property(s, "scale", Vector2.ONE * 0.2, 0.7)
	tw.tween_callback(func():
		Effetti.polvere(livello, a)
		s.queue_free())


func _fine_statua() -> void:
	if _fatti == 0 and _t > 0.85:
		_fatti = 1
		livello.crolla_duna()
	elif _fatti == 1 and _t > 4.4:
		_fatti = 2
		sconfitto.emit()


func _draw() -> void:
	# rincorsa: frecce lungo il pavimento fino alla parete
	if stato != "rincorsa":
		return
	var k := clampf(_t / RINCORSA, 0.0, 1.0)
	var lampo := 0.5 + 0.5 * sin(_t * 22.0)
	var lungo := (x_destra - global_position.x) if _dir > 0.0 else (global_position.x - x_sinistra)
	var i := 0
	var x := 100.0
	while x < lungo:
		var a := clampf(k * 9.0 - i * 0.6, 0.0, 1.0) * (0.45 + 0.45 * lampo)
		draw_colored_polygon(PackedVector2Array([Vector2(_dir * (x - 9), -22), Vector2(_dir * (x + 9), -12), Vector2(_dir * (x - 9), -2)]), Color(1.0, 0.86, 0.5, a))
		x += 34.0
		i += 1


# --- Proiettili ----------------------------------------------------------------------------

## Onda di sabbia e schegge: cresce appena nata, poi corre; alla fine ricade.
class Onda extends "res://scripts/proiettile_nemico.gd":
	var _vista: AnimatedSprite2D

	func _ready() -> void:
		super._ready()
		_sprite.visible = false
		_vista = Grafica.sprite("ondata")
		_vista.speed_scale = Partita.ritmo
		_vista.flip_h = velocita.x < 0.0
		_vista.play("ondata")
		add_child(_vista)

	func _physics_process(delta: float) -> void:
		super._physics_process(delta)
		if durata < 0.05:
			_fine()

	func _fine() -> void:
		if is_queued_for_deletion():
			return
		Grafica.effetto(get_parent(), "ondata_fine", global_position).flip_h = velocita.x < 0.0
		queue_free()


## Scheggia portata dal soffio: un'onda di vetro intera la ferma (e si consuma).
class Scheggia extends "res://scripts/proiettile_nemico.gd":
	var livello: Node

	func _physics_process(delta: float) -> void:
		super._physics_process(delta)
		if livello.riparo_ferma(global_position, signf(velocita.x)):
			_fine()

	func _fine() -> void:
		if is_queued_for_deletion():
			return
		Effetti.scintille(get_parent(), global_position, Color(1.0, 0.8, 0.75))
		queue_free()


## Goccia di vetro fuso: dove cade lascia una pozza.
class Goccia extends "res://scripts/proiettile_nemico.gd":
	var livello: Node
	var _vista: AnimatedSprite2D

	func _ready() -> void:
		super._ready()
		_sprite.visible = false
		_vista = Grafica.sprite("goccia")
		_vista.speed_scale = Partita.ritmo
		_vista.offset = Vector2.ZERO
		_vista.play("goccia")
		add_child(_vista)

	func _physics_process(delta: float) -> void:
		super._physics_process(delta)
		_vista.rotation = velocita.angle() - PI / 4.0  # nel disegno cade in diagonale verso destra

	func _fine() -> void:
		if is_queued_for_deletion():
			return
		Suoni.suona("sgretola", -8.0, 1.3)
		var a_terra: float = livello.quota(0)
		if global_position.y > a_terra - 0.8 * U:
			Grafica.effetto(get_parent(), "schizzo", Vector2(global_position.x, a_terra))
			livello.nuova_pozza.call_deferred(global_position.x)
		queue_free()


## Scaglia di vetro che cade: prima cola la polvere e si accende il segno.
class Scaglia extends "res://scripts/gipeto.gd".Segno:
	func _ready() -> void:
		super._ready()
		tipo = "sasso"

	func _physics_process(delta: float) -> void:
		if _t + Partita.passo(delta) > preavviso and not _fatto:
			_fatto = true
			var p := ScagliaInVolo.new()
			p.aspetto = "mortaio"
			p.velocita = Vector2(0, 17.0 * U)
			p.danno = 15.0
			p.durata = 2.0
			Grafica.veste(p, "scaglia")
			get_parent().add_child(p)
			p.global_position = global_position + Vector2(0, -11.0 * U)
		super._physics_process(delta)


class ScagliaInVolo extends "res://scripts/proiettile_nemico.gd":
	func _fine() -> void:
		if is_queued_for_deletion():
			return
		Grafica.effetto(get_parent(), "scaglia_rotta", global_position + Vector2(0, 6))
		Suoni.suona("geode", -12.0, 1.3)
		queue_free()
