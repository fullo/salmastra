extends Node
## Effetti sonori e musica (autoload "Suoni"). Gli effetti sono file WAV originali generati da
## tools/genera_suoni.py in assets/suoni; se un file manca, si resta in silenzio.
##
## La musica nasce durante il gioco (scripts/musica/): ai livelli basta `Suoni.musica("grotta")`.
## Il resto lo legge da solo: nemici vicini, fase del boss, energia bassa, vento, segreti e lanterne.
## Istruzioni complete in docs/gameplay/musica.md.

const Motore := preload("res://scripts/musica/motore.gd")
const RAGGIO_NEMICI := 440.0  # poco oltre il bordo dello schermo
const RESPIRO := 4.0  # secondi di quiete prima che la musica torni calma

const VOCI := 12
var _cache := {}
var _voci: Array[AudioStreamPlayer] = []
var _prossima := 0
var _musica: AudioStreamPlayer
var _brano := ""
var muto := false
var _vento: AudioStreamPlayer
var _dal_vivo: AudioStreamPlayer  # l'uscita del motore
var _motore: Motore
var _filmato := Engine.get_write_movie_path() != ""
var _forza_vento := 0.0
var _tensione := 0.0  # spinta chiesta da un livello, vedi tensione()
var _fase_chiesta := 0
var _intensita := 0.0
var _quiete := 0.0
var _prossimo_sguardo := 0.0
var _boss: Node  # l'ultimo visto durante questo brano
var _boss_visto := false


## Due canali, "Musica" ed "Effetti", che le opzioni accendono e spengono: ogni lettore usa il suo.
func _enter_tree() -> void:
	for canale in ["Musica", "Effetti"]:
		if AudioServer.get_bus_index(canale) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, canale)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")


func accendi(canale: String, si: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(canale), not si)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOCI:
		var p := AudioStreamPlayer.new()
		p.bus = "Effetti"
		add_child(p)
		_voci.append(p)
	_musica = AudioStreamPlayer.new()
	_musica.bus = "Musica"
	_musica.volume_db = -6.0
	_musica.finished.connect(_ripeti)
	_vento = AudioStreamPlayer.new()
	_vento.bus = "Effetti"
	_vento.volume_db = -80.0
	_vento.finished.connect(func(): _vento.play())
	add_child(_vento)
	add_child(_musica)
	for f in ResourceLoader.list_directory("res://assets/suoni/"):
		if f.ends_with(".wav"):  # tutti subito: aprirne uno durante il gioco costerebbe uno scatto
			_flusso(f.get_basename())
	if DisplayServer.get_name() != "headless":  # le prove automatiche restano senza motore
		accendi_motore()


func _exit_tree() -> void:
	if _motore != null:
		_motore.ferma()


## Prepara l'uscita audio e avvia i due fili del motore.
func accendi_motore() -> void:
	var flusso := AudioStreamGenerator.new()
	flusso.mix_rate = Motore.SR
	flusso.buffer_length = 0.3
	_dal_vivo = AudioStreamPlayer.new()
	_dal_vivo.stream = flusso
	_dal_vivo.volume_db = _musica.volume_db
	_dal_vivo.bus = _musica.bus
	add_child(_dal_vivo)
	_dal_vivo.play()
	_motore = Motore.new()
	if not _filmato:
		_motore.avvia(_dal_vivo.get_stream_playback())


func _process(delta: float) -> void:
	if _motore == null:
		return
	_prossimo_sguardo -= delta
	if _prossimo_sguardo <= 0.0 and _brano != "" and Partita.stato != Partita.Stato.PAUSA:
		_prossimo_sguardo = 0.15
		_guarda_il_gioco(0.15)
	if _filmato:
		_motore.riempi(_dal_vivo.get_stream_playback())


func _flusso(nome: String) -> AudioStream:
	if not _cache.has(nome):
		var percorso := "res://assets/suoni/%s.wav" % nome
		_cache[nome] = load(percorso) if ResourceLoader.exists(percorso) else null
	return _cache[nome]


func suona(nome: String, volume_db := 0.0, tono := 1.0) -> void:
	if muto:
		return
	if _motore != null and nome in ["segreto", "lanterna"]:
		_motore.segnale(nome)
	var s := _flusso(nome)
	if s == null:
		return
	var p := _voci[_prossima]
	_prossima = (_prossima + 1) % VOCI
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = tono * randf_range(0.96, 1.04)
	p.play()


func musica(nome: String) -> void:
	if nome == _brano:
		return
	_brano = nome
	_musica.stop()
	if _motore != null:
		_motore.suona(nome if not muto and _motore.conosce(nome) else "", _boss_battuto())
		_boss = null
		_boss_visto = false
		_fase_chiesta = 0
		_tensione = 0.0
		_prossimo_sguardo = 0.0
		if _motore.conosce(nome):
			return
	if nome == "" or muto:
		return
	var percorso := "res://assets/suoni/musica_%s.ogg" % nome
	if not ResourceLoader.exists(percorso):
		percorso = "res://assets/suoni/musica_%s.wav" % nome
	if not ResourceLoader.exists(percorso):
		return
	_musica.stream = load(percorso)
	_musica.play()


func _ripeti() -> void:
	if _brano != "":
		_musica.play()


## Spinge la musica verso l'azione anche senza nemici (0 = lascia fare al gioco, 1 = massimo):
## crolli, inseguimenti, conti alla rovescia. Vale finché non si cambia brano o si rimette a 0.
func tensione(k: float) -> void:
	_tensione = clampf(k, 0.0, 1.0)


## Fase del boss (1-3) quando non è nel gruppo "boss" o la musica deve anticiparla; 0 = la legge dal boss.
func fase_boss(n: int) -> void:
	_fase_chiesta = n


## Un tocco intonato con la musica: "segreto" o "lanterna" (partono già da soli con i loro effetti).
func segnale(nome: String) -> void:
	if _motore != null and not muto:
		_motore.segnale(nome)


## Lo scontro è finito bene? Un boss azzerato dopo una vita persa ha ancora energia.
func _boss_battuto() -> bool:
	if not _boss_visto:
		return false
	return not is_instance_valid(_boss) or _boss.vita <= 0 or _boss.get("attivo") == false


## Legge la situazione e la racconta al motore. Pochi controlli, sei o sette volte al secondo.
func _guarda_il_gioco(delta: float) -> void:
	var fase := 1
	var minaccia := 0.0
	var albero := get_tree()
	var nives := albero.get_first_node_in_group("giocatrice") as Node2D
	var boss := albero.get_first_node_in_group("boss")
	if nives != null and Partita.in_gioco():
		for c in albero.get_nodes_in_group("creatura"):
			if not c is Node2D or c.get("attivo") == false:
				continue
			if c.get("sentinella") == true:
				boss = c
			var d: float = c.global_position.distance_to(nives.global_position)
			if d < RAGGIO_NEMICI:
				minaccia += 1.0 - 0.6 * d / RAGGIO_NEMICI
	if boss != null and boss.get("vita_max") != null:
		_boss = boss
		_boss_visto = true
		var resta := float(boss.vita) / maxf(boss.vita_max, 1.0)
		if boss.get("fase") is int:
			fase = boss.fase
		else:  # boss a fase unica: la musica segue l'energia che gli resta
			fase = 1 if resta > 0.6 else (2 if resta > 0.25 else 3)
	if _fase_chiesta > 0:
		fase = _fase_chiesta
	var valanga := albero.get_first_node_in_group("valanga")
	if valanga != null and valanga.get("attiva") == true:
		minaccia = 2.0
	var meta := maxf(clampf(minaccia * 0.55, 0.0, 1.0), _tensione)
	if meta >= _intensita:
		_intensita = meta
		_quiete = RESPIRO
	else:
		_quiete -= delta
		if _quiete <= 0.0:
			_intensita = move_toward(_intensita, meta, delta * 0.25)
	var energia := Partita.energia / Partita.ENERGIA_MAX
	var pericolo := clampf((0.4 - energia) / 0.15, 0.0, 1.0) if Partita.in_gioco() else 0.0
	if not Partita.in_gioco():
		_intensita = 0.5  # titolo e schermata di vittoria: il brano com'è scritto
	_motore.imposta(_intensita, fase, _forza_vento, pericolo)


## Rumore continuo del vento della tempesta (0 = zitto, 1 = forte).
func vento(k: float) -> void:
	_forza_vento = k
	if k <= 0.01 or muto:
		if _vento.playing:
			_vento.stop()
		return
	if not _vento.playing:
		var s := _flusso("vento_continuo")
		if s == null:
			return
		_vento.stream = s
		_vento.play()
	_vento.volume_db = linear_to_db(k) - 4.0
