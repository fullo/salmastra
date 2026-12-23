extends SceneTree
## Prova della musica generata durante il gioco (scripts/musica/):
##   godot --headless --path . -s tests/prova_musica.gd
## Va lanciata SENZA --fixed-fps: la parte finale misura il tempo vero.
const Motore := preload("res://scripts/musica/motore.gd")
const Spartiti := Motore.Spartiti
var _ok := 0
var _errori := 0


func _initialize() -> void:
	_spartiti()
	_strati()
	_fasi()
	_variazioni()
	_segnali()
	await _dal_vivo()
	print("Musica: %d prove superate, %d fallite" % [_ok, _errori])
	quit(1 if _errori > 0 else 0)


func _verifica(cosa: String, esito: bool, dettaglio: Variant = "") -> void:
	if esito:
		_ok += 1
	else:
		_errori += 1
	print("  %s %s %s" % ["ok " if esito else "NO ", cosa, dettaglio])


## Fa suonare un motore senza fili separati e ne restituisce i campioni (canale medio).
func _suona(m: Motore, secondi: float) -> PackedFloat32Array:
	var y := PackedFloat32Array()
	for i in int(secondi * Motore.SR / Motore.BLOCCO):
		while m.componi():
			pass
		for c in m.blocco():
			y.append((c.x + c.y) * 0.5)
	return y


func _forza(y: PackedFloat32Array) -> float:
	var s := 0.0
	for x in y:
		s += x * x
	return sqrt(s / maxi(y.size(), 1))


func _picco(y: PackedFloat32Array) -> float:
	var p := 0.0
	for x in y:
		p = maxf(p, absf(x))
	return p


func _spartiti() -> void:
	for nome: String in Spartiti.BRANI:
		var s: Dictionary = Spartiti.BRANI[nome]
		var dentro := true
		for n in s.melodia:
			dentro = dentro and n[0] >= 0.0 and n[0] < s.battute * 4 and n[1] > 0.0
		_verifica("spartito %s: melodia dentro le battute" % nome, dentro and s.battute % s.giro.size() == 0)
	var brani: Array = Spartiti.BRANI.keys()
	for nome: String in Spartiti.BRANI:
		if Spartiti.BRANI[nome].has("metallo"):
			brani.append(nome + "_boss")
	for nome: String in brani:
		var m := Motore.new()
		m.suona(nome)
		m.imposta(1.0, 3, 1.0, 1.0)
		var y := _suona(m, 6.0)
		_verifica("%s suona e non satura nemmeno in piena azione" % nome, _forza(y) > 0.05 and _picco(y) < 1.3, "%.2f / %.2f" % [_forza(y), _picco(y)])
	# ogni brano chiesto dai livelli deve esistere
	var mancano: Array[String] = []
	var cerca := RegEx.create_from_string("(?:Suoni\\.musica\\(|musica_livello := |musica_livello = |musica_boss := |musica_boss = )\"(\\w+)\"")
	for f in _script("res://scripts"):
		for r in cerca.search_all(FileAccess.get_file_as_string(f)):
			var n := r.get_string(1)
			if not Motore.new().conosce(n) and not ResourceLoader.exists("res://assets/suoni/musica_%s.ogg" % n):
				mancano.append(n)
	_verifica("tutti i brani chiesti dai livelli esistono", mancano.is_empty(), mancano)


func _script(cartella: String) -> Array[String]:
	var esito: Array[String] = []
	for f in DirAccess.get_files_at(cartella):
		if f.ends_with(".gd"):
			esito.append(cartella + "/" + f)
	for d in DirAccess.get_directories_at(cartella):
		esito.append_array(_script(cartella + "/" + d))
	return esito


func _strati() -> void:
	var m := Motore.new()
	m.suona("salina")
	m.imposta(0.0, 1, 0.0, 0.0)
	var calma := _forza(_suona(m, 6.0))
	_verifica("calma: niente rullante né rinforzi", m._guadagni[Motore.RULLANTE] == 0.0 and m._guadagni[Motore.RINFORZO] == 0.0)
	m.imposta(1.0, 1, 0.0, 0.0)
	_suona(m, 1.0)
	_verifica("azione: in un secondo entra tutto", m._guadagni[Motore.RULLANTE] > 1.0 and m._guadagni[Motore.RINFORZO] == 1.0)
	var azione := _forza(_suona(m, 5.0))
	_verifica("azione più piena della calma", azione > calma * 1.2, "%.3f > %.3f" % [azione, calma])
	m.imposta(0.0, 1, 0.8, 1.0)
	_suona(m, 3.0)
	_verifica("energia bassa: si sente il cuore; vento: il fischio", m._guadagni[Motore.CUORE] == 1.0 and is_equal_approx(m._guadagni[Motore.FISCHIO], 0.8))
	m.imposta(0.0, 3, 0.0, 0.0)
	_suona(m, 4.0)
	_verifica("fuori dai boss la fase non conta", m.scrivi("salina", 0, 3).accordo == m.scrivi("salina", 0, 1).accordo)


func _fasi() -> void:
	var m := Motore.new()
	m.suona("grotta_boss")
	m.imposta(0.0, 1, 0.0, 0.0)
	_suona(m, 2.0)
	var prima := m._in_corso.numero
	m.imposta(0.0, 3, 0.0, 0.0)
	var blocchi := 0
	while m._in_corso.fase != 3 and blocchi < 400:
		_suona(m, 0.03)
		blocchi += 1
	_verifica("la fase nuova entra alla battuta dopo", m._in_corso.fase == 3 and m._in_corso.numero == prima + 1, m._in_corso.numero - prima)
	_verifica("fase 3 più acuta e più veloce", m.scrivi("grotta_boss", 0, 3).accordo[0] == m.scrivi("grotta_boss", 0, 1).accordo[0] + 2 and m.scrivi("grotta_boss", 0, 3).campioni < m.scrivi("grotta_boss", 0, 1).campioni)
	# il boss suona il tema del suo bioma: stessi accordi, stessa melodia, altri strumenti
	var stessa := true
	for i in 16:
		var a := m.scrivi("grotta", i)
		var b := m.scrivi("grotta_boss", i)
		stessa = stessa and a.accordo == b.accordo and _attacchi(a) == _attacchi(b)
	_verifica("il brano da boss ha gli accordi e la melodia del bioma", stessa)
	_verifica("e lo suonano le chitarre", m.scrivi("grotta_boss", 0).note.any(func(n): return n[1] == Motore.CHITARRA_S))


## Quante note di melodia ha una battuta, e in quali sedicesimi.
func _attacchi(b: Motore.Battuta) -> Array:
	var esito: Array = []
	for i in b.note.size():
		if b.note[i][1] == Motore.MELODIA:
			esito.append(roundi(b.inizi[i] / (b.ottavo * 0.5)))
	return esito


func _variazioni() -> void:
	var m := Motore.new()
	var s: Dictionary = Spartiti.BRANI["grotta"]
	var meno_diverse := 99
	var fuori := 0
	for seme in 40:
		m._seme = seme
		var diverse := 0
		for i in int(s.battute):
			var g: int = s.giro[i % s.giro.size()]
			var b := m._melodia(s, i, 1, g)
			if str(m._melodia(s, i, 0, g)) != str(b):
				diverse += 1
			for n in b:
				if n[2] < 5 or n[2] > 20:
					fuori += 1
		meno_diverse = mini(meno_diverse, diverse)
	_verifica("al secondo giro la melodia cambia, senza uscire dall'estensione", meno_diverse >= 2 and fuori == 0, "almeno %d battute su %d, %d note fuori" % [meno_diverse, s.battute, fuori])


func _segnali() -> void:
	var m := Motore.new()
	m.suona("grotta")
	_suona(m, 1.0)
	m.segnale("segreto")
	_suona(m, 0.1)
	_verifica("un segreto aggiunge le sue campane", m._attese.size() + m._voci.filter(func(v): return v.strato == Motore.SEGNALI).size() == 6)
	m.suona("", true)
	_suona(m, 0.5)
	_verifica("boss battuto: accordo finale", m._voci.any(func(v): return v.strato == Motore.SEGNALI))
	_suona(m, 5.0)
	_verifica("poi silenzio", _forza(_suona(m, 0.5)) < 0.001 and m._voci.is_empty())


## Con i fili veri: il gioco si blocca di continuo e il suono non deve interrompersi.
func _dal_vivo() -> void:
	var suoni := root.get_node("Suoni")
	await process_frame
	if suoni._motore == null:
		suoni.accendi_motore()
	await process_frame
	var motore: Motore = suoni._motore
	var uscita: AudioStreamGeneratorPlayback = suoni._dal_vivo.get_stream_playback()
	suoni.musica("grotta_boss")
	var t := Time.get_ticks_msec()
	while motore._suonata == null and Time.get_ticks_msec() - t < 3000:
		OS.delay_msec(2)
	_verifica("il brano parte subito", Time.get_ticks_msec() - t < 600, "%d ms" % (Time.get_ticks_msec() - t))
	var salti := uscita.get_skips()
	for i in 12:
		motore.imposta(float(i % 2), 1 + i / 4, 0.5, 0.0)  # cambia di continuo, fasi comprese
		OS.delay_msec(450)  # fotogramma bloccato per quasi mezzo secondo
		await process_frame
	_verifica("gioco bloccato: nessuna interruzione", uscita.get_skips() == salti and motore.attesa_massima == 0, "%d salti, %d campioni persi" % [uscita.get_skips() - salti, motore.attesa_massima])
	_verifica("il mescolatore costa poco", motore.carico < 0.15, "%.1f%% di un nucleo" % (motore.carico * 100.0))
	suoni.musica("grotta")
	suoni.musica("grotta_boss")
	suoni.musica("")
	OS.delay_msec(800)
	_verifica("cambi di brano a raffica: finisce in silenzio", motore._suonata == null and motore._voci.is_empty())
