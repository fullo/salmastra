extends Node
## Effetti sonori e musica (autoload "Suoni"). I suoni sono file WAV originali
## generati da tools/genera_suoni.py in assets/suoni; se un file manca, si resta in silenzio.

const VOCI := 12
var _cache := {}
var _voci: Array[AudioStreamPlayer] = []
var _prossima := 0
var _musica: AudioStreamPlayer
var _brano := ""
var muto := false
var _vento: AudioStreamPlayer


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


func _flusso(nome: String) -> AudioStream:
	if not _cache.has(nome):
		var percorso := "res://assets/suoni/%s.wav" % nome
		_cache[nome] = load(percorso) if ResourceLoader.exists(percorso) else null
	return _cache[nome]


func suona(nome: String, volume_db := 0.0, tono := 1.0) -> void:
	if muto:
		return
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


## Rumore continuo del vento della tempesta (0 = zitto, 1 = forte).
func vento(k: float) -> void:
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
