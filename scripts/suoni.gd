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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOCI:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_voci.append(p)
	_musica = AudioStreamPlayer.new()
	_musica.volume_db = -6.0
	_musica.finished.connect(_ripeti)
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
