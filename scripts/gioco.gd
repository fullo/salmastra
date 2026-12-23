extends Node
## Radice del gioco: carica il livello e mostra le schermate di titolo, pausa,
## fine partita e livello superato. Le schermate funzionano anche a gioco in pausa.

## Sequenza degli stage. Ogni ecosistema ha tre livelli e uno stage del boss; si caricano solo le scene
## che esistono già, così gli ecosistemi successivi si aggiungono in coda senza toccare altro.
const ECOSISTEMI := [
	["res://scenes/livello1.tscn", "res://scenes/livello2.tscn", "res://scenes/livello3.tscn", "res://scenes/stage_boss_a.tscn"],
	# bioma B, la montagna: sconfitto il suo mega boss si entra nella grotta
	["res://scenes/b_livello1.tscn", "res://scenes/b_livello2.tscn", "res://scenes/b_livello3.tscn", "res://scenes/stage_boss_b.tscn"],
	# bioma C, la grotta: sconfitto il suo mega boss si esce nel deserto di vetro
	["res://scenes/c_livello1.tscn", "res://scenes/c_livello2.tscn", "res://scenes/c_livello3.tscn", "res://scenes/stage_boss_c.tscn"],
	# bioma D, il deserto di vetro: ci si entra dal muro sfondato della grotta; oltre l'ultima duna c'è la città
	["res://scenes/d_livello1.tscn", "res://scenes/d_livello2.tscn", "res://scenes/d_livello3.tscn", "res://scenes/stage_boss_d.tscn"],
	# bioma E, la città riemersa: l'ultimo; sconfitta la Piovra parte la scena finale
	["res://scenes/e_livello1.tscn", "res://scenes/e_livello2.tscn", "res://scenes/e_livello3.tscn", "res://scenes/stage_boss_e.tscn"],
]
## La scena finale: segue lo stage che dichiara `porta_al_finale`, senza schermata intermedia. Il suo nodo
## radice emette `finito` quando i titoli sono scorsi o saltati, e si torna al titolo.
const FINALE := "res://scenes/finale.tscn"
@export var scena_livello := "res://scenes/livello1.tscn"
var _stage := 0
var livello: Node
var finale: Node
var nives: Node:
	get:
		return livello.nives if livello else null
var _strato: CanvasLayer
var _velo: ColorRect
var _fascia: ColorRect
var _titolo: Label
var _testo: Label
var _sotto: Label
var _t := 0.0
var _attesa := 0.0  # evita che il tasto che apre una schermata la chiuda subito
var _vittoria_pronta := false  # la schermata di fine livello è comparsa: solo allora Spazio fa proseguire


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if sequenza().is_empty():
		scena_livello = "res://scenes/palestra.tscn"
	else:
		scena_livello = sequenza()[0]
	_crea_schermate()
	Partita.fine_partita.connect(_su_fine_partita)
	Partita.livello_superato.connect(_su_livello_superato)
	_carica_livello()
	_mostra_titolo()


## Gli stage presenti, in ordine.
static func sequenza() -> Array:
	var tutti := []
	for eco in ECOSISTEMI:
		for scena in eco:
			if ResourceLoader.exists(scena):
				tutti.append(scena)
	return tutti


func _torna_al_primo() -> void:
	_stage = 0
	if finale:
		finale.queue_free()
		finale = null
	if not sequenza().is_empty():
		scena_livello = sequenza()[0]
	_carica_livello()
	_mostra_titolo()


func _carica_livello(continua_partita := false) -> void:
	if livello:
		remove_child(livello)
		livello.queue_free()
		livello = null
	# passando allo stage successivo la partita continua (il livello non la azzera)
	Partita.stato = Partita.Stato.GIOCO if continua_partita else Partita.Stato.TITOLO
	livello = load(scena_livello).instantiate()
	livello.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(livello)


func _crea_schermate() -> void:
	_strato = CanvasLayer.new()
	_strato.layer = 10
	add_child(_strato)
	_velo = ColorRect.new()
	_velo.size = Vector2(640, 360)
	_velo.color = Color(0.1, 0.03, 0.08, 0.6)
	_strato.add_child(_velo)
	# fascia scura dietro i testi, sfumata in alto e in basso
	_fascia = ColorRect.new()
	_fascia.position = Vector2(0, 128)
	_fascia.size = Vector2(640, 150)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type canvas_item;\nvoid fragment(){ float d = abs(UV.y - 0.5) * 2.0; COLOR = vec4(0.07, 0.02, 0.06, 0.72 * (1.0 - smoothstep(0.7, 1.0, d))); }"
	_fascia.material = m
	_strato.add_child(_fascia)
	_titolo = _etichetta(40, Color(1.0, 0.82, 0.55))
	_titolo.offset_top = 70
	_testo = _etichetta(12, Color(1.0, 0.93, 0.82))
	_testo.offset_top = 140
	_sotto = _etichetta(10, Color(1.0, 0.75, 0.45))
	_sotto.offset_top = 300


func _etichetta(dim: int, colore: Color) -> Label:
	var l := Label.new()
	l.anchor_right = 1.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", dim)
	l.add_theme_color_override("font_color", colore)
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.04, 0.1))
	l.add_theme_constant_override("outline_size", 6 if dim > 20 else 3)
	_strato.add_child(l)
	return l


func _schermata(titolo: String, testo: String, sotto: String, velo := 0.6) -> void:
	_strato.visible = true
	_titolo.text = titolo
	_testo.text = testo
	_sotto.text = sotto
	_velo.color.a = velo
	_attesa = 0.4


func _nascondi() -> void:
	_strato.visible = false


func _mostra_titolo() -> void:
	Partita.stato = Partita.Stato.TITOLO
	get_tree().paused = true
	livello.hud.visible = false
	# inquadratura del titolo: il cielo e il faro all'orizzonte; all'avvio la telecamera scende su Nives
	livello.camera.global_position = nives.global_position + Vector2(0, -260)
	livello.camera.reset_smoothing()
	Suoni.musica("titolo")
	_schermata("SALMASTRA",
		"Il mare si è prosciugato da secoli. Il faro della Salina è spento.\nNives Arcà, cercatrice di relitti, sale verso la lanterna per riaccenderla.\n\n" +
		"A/D corri   W/S mira   Spazio salta (due volte in aria)   J spara\nK rotola   S+J mina   L mira ferma   Q cambia arma   E Lampo del faro   Esc pausa\n(gamepad: A salta, X spara, B rotola, Y Lampo, LB arma, RB mira ferma)",
		"Premi Invio o Spazio per iniziare", 0.45)


func _process(delta: float) -> void:
	_t += delta
	_attesa -= delta
	_sotto.modulate.a = 0.6 + 0.4 * sin(_t * 4.0)
	if _attesa > 0.0:
		return
	match Partita.stato:
		Partita.Stato.TITOLO:
			if Input.is_action_just_pressed("pausa") or Input.is_action_just_pressed("salto"):
				Partita.nuova_partita()
				if livello.has_method("registra_in_partita"):
					livello.registra_in_partita()
				livello.hud.visible = true
				_nascondi()
				get_tree().paused = false
				Suoni.musica("salina")
				if livello.has_method("inizio"):
					livello.inizio()
		Partita.Stato.GIOCO:
			if Input.is_action_just_pressed("pausa"):
				Partita.stato = Partita.Stato.PAUSA
				get_tree().paused = true
				Suoni.suona("pausa")
				_schermata("PAUSA", "Punteggio %07d\nFrammenti della lente %d/5   Segreti %d/%d" % [Partita.punteggio, Partita.frammenti_lente, Partita.segreti_livello.size(), Partita.segreti_totali],
					"Esc riprendi   ·   R torna all'ultima lanterna   ·   Q torna al titolo")
		Partita.Stato.PAUSA:
			if Input.is_action_just_pressed("pausa"):
				_riprendi()
			elif Input.is_action_just_pressed("ricomincia"):
				_riprendi()
				nives.riparti()
			elif Input.is_action_just_pressed("cambia_arma"):
				_torna_al_primo()
		Partita.Stato.FINE:
			if Input.is_action_just_pressed("salto") or Input.is_action_just_pressed("pausa"):
				Partita.continua()
				_nascondi()
				get_tree().paused = false
				nives.riparti()
				nives.set("_invulnerabile", 2.0)
			elif Input.is_action_just_pressed("rotola"):
				_torna_al_primo()
		Partita.Stato.VINTO:
			# nei 2,5 s prima della schermata il tasto non conta: altrimenti il livello dopo partirebbe
			# e la schermata, arrivando in ritardo, lo lascerebbe in pausa
			if _vittoria_pronta and (Input.is_action_just_pressed("salto") or Input.is_action_just_pressed("pausa")):
				_vittoria_pronta = false
				var seq := sequenza()
				if _stage + 1 < seq.size():
					_vai_allo_stage(_stage + 1)
				else:
					_torna_al_primo()


func _vai_allo_stage(i: int) -> void:
	_stage = i
	scena_livello = sequenza()[i]
	_carica_livello(true)
	Partita.prossimo_stage()
	livello.hud.visible = true
	_nascondi()
	get_tree().paused = false
	if livello.has_method("inizio"):
		livello.inizio()
	if livello.get("nome_livello"):
		livello.hud.avviso(livello.nome_livello, 3.0)


func _riprendi() -> void:
	Partita.stato = Partita.Stato.GIOCO
	get_tree().paused = false
	_nascondi()


func _su_fine_partita() -> void:
	get_tree().paused = true
	Suoni.musica("")
	Suoni.suona("fine_partita")
	_schermata("PARTITA FINITA", "Punteggio %07d" % Partita.punteggio,
		"Spazio: continua dall'ultima lanterna   ·   K: torna al titolo", 0.7)


## Dallo stage della Piovra alla scena finale: il gioco non è in pausa e lo stato resta VINTO, quindi tempo e
## danni sono fermi.
func _vai_al_finale() -> void:
	remove_child(livello)
	livello.queue_free()
	livello = null
	Suoni.musica("")
	finale = load(FINALE).instantiate()
	finale.process_mode = Node.PROCESS_MODE_PAUSABLE
	finale.connect("finito", _torna_al_primo, CONNECT_DEFERRED | CONNECT_ONE_SHOT)
	add_child(finale)


func _su_livello_superato() -> void:
	_vittoria_pronta = false
	if livello.get("porta_al_finale") and ResourceLoader.exists(FINALE):
		_vai_al_finale.call_deferred()
		return
	var vinto := livello
	await get_tree().create_timer(2.5).timeout
	if livello != vinto or Partita.stato != Partita.Stato.VINTO:
		return
	_vittoria_pronta = true
	get_tree().paused = true
	Suoni.musica("vittoria")
	var bonus_tempo := int(Partita.tempo) * 50
	var ultimo := _stage + 1 >= sequenza().size()
	var nome: String = livello.get("nome_livello") if livello.get("nome_livello") else "Livello"
	_schermata("IL FARO È ACCESO" if livello.has_method("faro_acceso") else "LIVELLO SUPERATO",
		"%s superata\n\nPunteggio %07d\n(bonus tempo %d)\nFrammenti della lente %d/5%s" % [
			nome, Partita.punteggio, bonus_tempo, Partita.frammenti_lente,
			("\nSegreti trovati %d/%d" % [Partita.segreti_livello.size(), Partita.segreti_totali]) if Partita.segreti_totali > 0 else ""],
		"Premi Spazio per tornare al titolo" if ultimo else "Premi Spazio per proseguire", 0.65)
