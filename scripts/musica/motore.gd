extends RefCounted
## Motore della musica: compone e suona i brani di spartiti.gd nota per nota, mentre si gioca.
##
## Lavora su due fili, così il gioco non aspetta mai la musica e la musica non aspetta mai il gioco:
##   - il compositore scrive le battute in anticipo (da `_piano`) e calcola le note che mancano,
##     tenendole in memoria per le volte dopo;
##   - il mescolatore somma le note già pronte, un blocco alla volta, e riempie l'uscita audio.
## L'uscita ha circa un terzo di secondo di scorta: se un fotogramma si blocca, il suono continua.
##
## Il gioco racconta soltanto la situazione (`imposta`, `segnale`); chi usa Suoni non tocca questa classe.

const Spartiti := preload("res://scripts/musica/spartiti.gd")
const Strumenti := preload("res://scripts/musica/strumenti.gd")

const SR := 22050
const BLOCCO := 512
const ANTICIPO := 2  # battute pronte oltre a quella in corso
const MEMORIA_BRANI := 3  # brani di cui si tengono le note già calcolate

enum {TAPPETO, BASSO, CAMPANE, ARPEGGIO, MELODIA, CASSA, RULLANTE, PIATTI, FOLATE, RINFORZO, CONTROCANTO, CUORE, FISCHIO, SEGNALI,
	CHITARRA_S, CHITARRA_D, SECONDA, STRATI}  # le due chitarre ai lati e la seconda voce dell'assolo

## Quanto suona ogni strato quando tutto è calmo, a metà e in piena azione.
## La colonna di mezzo è il brano come è scritto.
const CURVE := {
	TAPPETO: [1.15, 1.0, 0.95],
	BASSO: [0.85, 1.0, 1.05],
	CAMPANE: [1.25, 1.0, 1.0],
	ARPEGGIO: [0.6, 1.0, 1.1],
	MELODIA: [0.85, 1.0, 1.1],
	CASSA: [0.5, 1.0, 1.1],
	RULLANTE: [0.0, 1.0, 1.1],
	PIATTI: [0.4, 1.0, 1.1],
	FOLATE: [1.0, 1.0, 1.0],
	RINFORZO: [0.0, 0.0, 1.0],
	CONTROCANTO: [0.0, 0.0, 1.0],
}
## Le fasi del boss: semitoni in più, velocità, e quanto entrano rinforzo (doppia cassa), seconda chitarra
## solista e controcanto (arpeggi veloci).
const FASI := [
	{"semitoni": 0, "passo": 1.0, "rinforzo": 0.0, "seconda": 0.0, "controcanto": 0.0},
	{"semitoni": 0, "passo": 1.03, "rinforzo": 1.0, "seconda": 1.0, "controcanto": 0.0},
	{"semitoni": 2, "passo": 1.06, "rinforzo": 1.0, "seconda": 1.0, "controcanto": 1.0},
]


class Battuta:
	var numero := 0
	var fase := 1
	var campioni := 0  # durata
	var inizi := PackedInt32Array()
	var note: Array = []  # [campioni, strato, volume] nell'ordine di `inizi`
	var accordo := PackedInt32Array()  # per i segnali intonati
	var ottavo := 0.0  # mezzo battito, in campioni


class Voce:
	var campioni: PackedFloat32Array
	var pos := 0
	var strato := 0
	var volume := 0.0


# --- Quello che racconta il gioco (protetto da _chiave) ---
var _chiave := Mutex.new()
var _brano := ""
var _giro_di_vita := 0  # cambia a ogni cambio di brano: le battute vecchie si buttano
var _intensita := 0.0
var _fase := 1
var _vento := 0.0
var _pericolo := 0.0
var _segnali: Array[String] = []
var _congedo: Battuta  # il boss è battuto: accordo finale a partire da questa battuta
var _suonata: Battuta  # quella che si sente adesso, vista da fuori del mescolatore

# --- Fra compositore e mescolatore (protetto da _chiave) ---
var _coda: Array[Battuta] = []
var _innesti: Array = []  # segnali già calcolati: [ritardo in ottavi, campioni, volume]
var _prossima := 0  # numero della prossima battuta da comporre

# --- Solo del mescolatore ---
var _in_corso: Battuta
var _voci: Array[Voce] = []
var _centro := PackedFloat32Array()
var _sinistra := PackedFloat32Array()
var _destra := PackedFloat32Array()
var _attese: Array = []  # innesti in attesa: [campioni che mancano, campioni, volume]
var _guadagni := PackedFloat32Array()
var _pos := 0  # posizione nella battuta in corso
var _nota := 0
var _vita := 0
var _uscita := 1.0
var _uscita_prima := 1.0
var _eco_s := PackedFloat32Array()
var _eco_d := PackedFloat32Array()
var _eco_pos := 0
var _eco_lunghezza := 1
var _volume_brano := 1.0

# --- Solo del compositore ---
var _note := {}  # brano -> {chiave: campioni}
var _recenti: Array[String] = []
var _comuni := {}  # batteria e altro che serve a tutti
var _caso := RandomNumberGenerator.new()
var _seme := 0
var _vita_compositore := -1

var _filo_compositore: Thread
var _filo_mescolatore: Thread
var _fermo := false
var _uscita_audio: AudioStreamGeneratorPlayback
var carico := 0.0  # frazione di tempo spesa a mescolare (per le prove)
var attesa_massima := 0  # campioni di silenzio dopo la partenza di un brano (per le prove)


func _init() -> void:
	_guadagni.resize(STRATI)
	_eco_s.resize(SR * 2)
	_eco_d.resize(SR * 2)
	_seme = randi()


# --- Per Suoni ---------------------------------------------------------------------------

func conosce(brano: String) -> bool:
	return Spartiti.BRANI.has(brano) or (da_boss(brano) and Spartiti.BRANI.get(brano.trim_suffix("_boss"), {}).has("metallo"))


## "grotta_boss" è lo spartito "grotta" suonato in heavy metal.
static func da_boss(brano: String) -> bool:
	return brano.ends_with("_boss")


static func _spartito(brano: String) -> Dictionary:
	return Spartiti.BRANI[brano.trim_suffix("_boss")]


func avvia(uscita: AudioStreamGeneratorPlayback) -> void:
	_uscita_audio = uscita
	_fermo = false
	_filo_compositore = Thread.new()
	_filo_compositore.start(_vita_del_compositore, Thread.PRIORITY_LOW)
	_filo_mescolatore = Thread.new()
	_filo_mescolatore.start(_vita_del_mescolatore, Thread.PRIORITY_HIGH)


func ferma() -> void:
	_fermo = true
	for f in [_filo_compositore, _filo_mescolatore]:
		if f != null and f.is_started():
			f.wait_to_finish()
	_filo_compositore = null
	_filo_mescolatore = null


## Cambia brano ("" = silenzio). Con `congedo` il brano di prima si chiude con un accordo.
func suona(brano: String, congedo := false) -> void:
	_chiave.lock()
	_congedo = _suonata if congedo else null
	_suonata = null
	_brano = brano
	_giro_di_vita += 1
	_coda.clear()
	_innesti.clear()
	_segnali.clear()
	_prossima = 0
	_fase = 1
	_chiave.unlock()


func imposta(intensita: float, fase: int, vento: float, pericolo: float) -> void:
	_chiave.lock()
	_intensita = clampf(intensita, 0.0, 1.0)
	_vento = clampf(vento, 0.0, 1.0)
	_pericolo = clampf(pericolo, 0.0, 1.0)
	fase = clampi(fase, 1, 3)
	if fase != _fase:
		_fase = fase
		# le battute già scritte ma non ancora suonate si riscrivono nella fase nuova
		if _suonata != null:
			_prossima = _suonata.numero + 1
	_chiave.unlock()


## Un tocco intonato con la musica, sull'ottavo che viene: "segreto", "lanterna".
func segnale(nome: String) -> void:
	_chiave.lock()
	if _brano != "" and _segnali.size() < 4:
		_segnali.append(nome)
	_chiave.unlock()


# --- Compositore ----------------------------------------------------------------------------

func _vita_del_compositore() -> void:
	while not _fermo:
		if not componi():
			OS.delay_usec(6000)


## Scrive una battuta (o un segnale) se serve. Ritorna false se non c'era niente da fare.
func componi() -> bool:
	_chiave.lock()
	var vita := _giro_di_vita
	var brano := _brano
	var fase := _fase
	var numero := _prossima
	var in_corso := _suonata
	var congedo := _congedo
	_congedo = null
	var suonata := in_corso.numero if in_corso != null else -1
	var segnale_: String = _segnali.pop_front() if not _segnali.is_empty() and in_corso != null else ""
	_chiave.unlock()
	if congedo != null:
		_innesta(_calcola_congedo(congedo), vita)
		return true
	if segnale_ != "":
		_innesta(_calcola_segnale(segnale_, in_corso), vita)
		return true
	if brano == "" or numero > suonata + ANTICIPO:
		return false
	if vita != _vita_compositore:
		_vita_compositore = vita
		_seme += 1
		_recenti.erase(brano)
		_recenti.append(brano)
		while _recenti.size() > MEMORIA_BRANI:
			_note.erase(_recenti.pop_front())
	var b := scrivi(brano, numero, fase)
	_chiave.lock()
	# nel frattempo il brano o la fase possono essere cambiati: la battuta vale solo se serve ancora
	if vita == _giro_di_vita and fase == _fase and numero == _prossima:
		if _suonata != null and _suonata.numero >= numero:
			_prossima = _suonata.numero + 1  # è già passata: si riparte da quella dopo
		else:
			_coda = _coda.filter(func(x): return x.numero < numero)
			_coda.append(b)
			_prossima = numero + 1
	_chiave.unlock()
	return true


func _innesta(note: Array, vita: int) -> void:
	_chiave.lock()
	if vita == _giro_di_vita:
		_innesti.append_array(note)
	_chiave.unlock()


## Compone la battuta `numero` di un brano: è qui che lo spartito diventa note.
func scrivi(brano: String, numero: int, fase := 1) -> Battuta:
	var s := _spartito(brano)
	var metallo := da_boss(brano)
	var f: Dictionary = FASI[fase - 1] if metallo else FASI[0]
	var battute: int = s.battute
	var nel_brano := numero % battute
	var ripetizione := numero / battute
	var battito: float = 60.0 / ((s.metallo[0] if metallo else s.bpm) * f.passo)
	var b := Battuta.new()
	b.numero = numero
	b.fase = fase
	b.campioni = roundi(4.0 * battito * SR)
	b.ottavo = battito * SR * 0.5
	var tonica: int = 48 + Spartiti.NOTE[s.tonica] + f.semitoni
	var scala: Array = Spartiti.MODI[s.modo]
	var giro: Array = s.giro
	var g: int = giro[nel_brano % giro.size()]
	b.accordo = PackedInt32Array([_grado(tonica, scala, g), _grado(tonica, scala, g + 2), _grado(tonica, scala, g + 4)])
	var eventi: Array = []  # [battito, campioni, strato, volume]
	if s.has("tappeto") and not metallo:
		var o := int(s.tappeto[0]) * 12
		eventi.append([0.0, _suono(brano, "tappeto", 4.0 * battito, [b.accordo[0] + o, b.accordo[1] + o, b.accordo[2] + o]), TAPPETO, s.tappeto[1]])
	for n in s.basso[nel_brano % s.basso.size()] if not metallo else []:
		eventi.append([n[0], _suono(brano, "basso", n[1] * battito, _grado(tonica, scala, g + int(n[2])) - 12 + int(n[3])), BASSO, n[4]])
	for parte in [["campane", "campana", CAMPANE], ["arpeggio", "arpeggio", ARPEGGIO]]:
		if s.has(parte[0]):
			var o := int(s[parte[0]][0]) * 12
			var figure: Array = s[parte[0]][1]
			for n in figure[nel_brano % figure.size()]:
				eventi.append([n[0], _suono(brano, parte[1], n[1] * battito, _grado(tonica, scala, g + int(n[2])) + o + int(n[3])), parte[2], n[4]])
	var melodia := _melodia(s, nel_brano, ripetizione, g, metallo)
	if metallo:
		_metallo(eventi, brano, s, b, nel_brano, battito, tonica, scala, g, melodia)
	for n in melodia if not metallo else []:
		eventi.append([n[0], _suono(brano, s.voce, n[1] * 0.95 * battito, _grado(tonica, scala, n[2]), s.duty), MELODIA, s.volume_melodia])
	if not metallo:
		_batteria(eventi, s.get("batteria", ""), nel_brano)
	if s.get("folate", false) and nel_brano % 2 == 1:
		eventi.append([2.0, _suono(brano, "folata", 2.0 * battito, nel_brano % 4), FOLATE, 0.18])
	_rinforzi(eventi, brano, s, b, nel_brano, battito, metallo)
	eventi.sort_custom(func(x, y): return x[0] < y[0])
	for e in eventi:
		b.inizi.append(int(e[0] * battito * SR))
		b.note.append([e[1], e[2], e[3]])
	return b


static func _grado(tonica: int, scala: Array, g: int) -> int:
	return tonica + 12 * floori(g / 7.0) + int(scala[posmod(g, 7)])


## La melodia scritta la prima volta; nelle ripetizioni cambia un po', sempre dentro l'accordo e la scala.
func _melodia(s: Dictionary, nel_brano: int, ripetizione: int, g: int, metallo := false) -> Array:
	var esito: Array = []
	var caso := RandomNumberGenerator.new()
	caso.seed = hash([_seme, ripetizione, nel_brano])
	# ogni tre giri, nei brani d'esplorazione, quattro battute senza melodia: il paesaggio respira
	if ripetizione % 3 == 2 and not metallo and nel_brano < 4:
		return esito
	var basso := 99
	var alto := -99
	for n in s.melodia:
		basso = mini(basso, int(n[2]))
		alto = maxi(alto, int(n[2]))
	for n in s.melodia:
		if n[0] < nel_brano * 4 or n[0] >= nel_brano * 4 + 4:
			continue
		var quando: float = n[0] - nel_brano * 4
		var durata: float = n[1]
		var grado := int(n[2])
		if ripetizione > 0 and caso.randf() < 0.3:
			var in_battere := is_equal_approx(fmod(quando, 2.0), 0.0)
			if in_battere:
				# sui tempi forti ci si sposta solo su un'altra nota dell'accordo
				var passo := 1 if caso.randf() < 0.5 else -1
				grado += passo
				while posmod(grado - g, 7) not in [0, 2, 4]:
					grado += passo
			elif durata >= 1.0:
				# una nota lunga diventa due, passando dalla vicina
				esito.append([quando, durata * 0.5, grado])
				quando += durata * 0.5
				durata *= 0.5
				grado += 1 if caso.randf() < 0.5 else -1
			else:
				grado += 1 if caso.randf() < 0.5 else -1
			if grado < basso or grado > alto:
				grado = int(n[2])  # non si esce dall'estensione della melodia scritta
		esito.append([quando, durata, grado])
	return esito


func _batteria(eventi: Array, stile: String, nel_brano: int) -> void:
	match stile:
		"corsa":
			for k in [0.0, 1.5, 2.5]:
				eventi.append([k, _colpo("cassa"), CASSA, 0.7])
			for k in [1.0, 3.0]:
				eventi.append([k, _colpo("rullante"), RULLANTE, 0.35])
			for k in 8:
				eventi.append([k * 0.5, _colpo("aperto" if k == 7 else "chiuso"), PIATTI, 0.08])
		"lento":
			eventi.append([0.0, _colpo("cassa"), CASSA, 0.7])
			eventi.append([2.0, _colpo("rullante"), RULLANTE, 0.2])
			for k in 4:
				eventi.append([float(k), _colpo("chiuso"), PIATTI, 0.05])
		"marcia":
			for k in [0.0, 2.0]:
				eventi.append([k, _colpo("cassa"), CASSA, 0.7])
			eventi.append([3.0, _colpo("rullante"), RULLANTE, 0.3])
			for k in 8:
				eventi.append([k * 0.5, _colpo("chiuso"), PIATTI, 0.06])


## Quello che lo spartito non ha e che entra solo quando serve: azione, fasi del boss, energia bassa, vento.
func _rinforzi(eventi: Array, brano: String, s: Dictionary, b: Battuta, nel_brano: int, battito: float, metallo: bool) -> void:
	var stile: String = s.get("batteria", "")
	if stile != "" and not metallo:
		for k in 8:
			eventi.append([k * 0.5 + 0.25, _colpo("chiuso"), RINFORZO, 0.05])
		if stile == "corsa":
			eventi.append([3.5, _colpo("cassa"), RINFORZO, 0.45])
		else:
			for k in [1.0, 2.5, 3.0]:
				eventi.append([k, _colpo("cassa"), RINFORZO, 0.5])
			eventi.append([1.0, _colpo("rullante"), RINFORZO, 0.2])
		if nel_brano % 4 == 3:
			eventi.append([3.5, _colpo("rullante"), RINFORZO, 0.22])
			eventi.append([3.75, _colpo("rullante"), RINFORZO, 0.28])
	# controcanto: sedicesimi sull'accordo, sopra a tutto; se il brano ha già un arpeggio, il suo specchio
	var ottava := 24 if s.has("arpeggio") else 12
	var disegno := [2, 1, 0, 1] if s.has("arpeggio") else [0, 1, 2, 1]
	for k in 16 if not metallo else 0:
		eventi.append([k * 0.25, _suono(brano, "arpeggio", 0.25 * battito, b.accordo[disegno[k % 4]] + ottava), CONTROCANTO, 0.055 if k % 4 else 0.075])
	# il cuore di Nives: due colpi sordi, poi il vuoto
	for k in [0.0, 2.0]:
		eventi.append([k, _colpo("cuore"), CUORE, 0.6])
		eventi.append([k + 0.5, _colpo("cuore"), CUORE, 0.4])
	if nel_brano % 2 == 0:
		eventi.append([0.0, _suono(brano, "fischio", 8.0 * battito, b.accordo[2] + 12), FISCHIO, 0.11])


## La versione da boss: gli accordi diventano riff di due chitarre distorte, una per lato, il basso le segue,
## la melodia del bioma passa alla chitarra solista. Campane e arpeggi del bioma restano sullo sfondo.
func _metallo(eventi: Array, brano: String, s: Dictionary, b: Battuta, nel_brano: int, battito: float, tonica: int, scala: Array, g: int, melodia: Array) -> void:
	var riff: Array = Spartiti.RIFF[s.metallo[1]]
	var segni: String = riff[nel_brano % riff.size()]
	var passo := 4.0 / segni.length()
	var fondamentale := b.accordo[0] - 12
	while fondamentale > 47:  # sempre nel registro grave della chitarra
		fondamentale -= 12
	var mezzo_tempo: bool = s.metallo[1] == "passo"
	var rullanti := [2.0] if mezzo_tempo else [1.0, 3.0]
	var i := 0
	while i < segni.length():
		var segno := segni[i]
		var fine := i + 1
		while segno == "A" and fine < segni.length() and segni[fine] == "-":
			fine += 1
		if segno != "-":
			var quando := i * passo
			var stoppata := segno == "x"
			var durata := (fine - i) * passo * battito * (0.9 if stoppata else 0.98)
			var note := [fondamentale, fondamentale + 7] if stoppata else [fondamentale, fondamentale + 7, fondamentale + 12]
			for lato in [CHITARRA_S, CHITARRA_D]:
				eventi.append([quando, _suono(brano, "stoppata" if stoppata else "accordo", durata, note, lato), lato, 0.36 if stoppata else 0.32])
			eventi.append([quando, _suono(brano, "basso", durata, fondamentale), BASSO, 0.32])
			if quando not in rullanti:
				eventi.append([quando, _colpo("cassa_dura"), CASSA, 0.62])
		i = fine
	for k in rullanti:
		eventi.append([k, _colpo("rullante_duro"), RULLANTE, 0.5])
	for k in 4 if mezzo_tempo else 8:
		eventi.append([k * (1.0 if mezzo_tempo else 0.5), _colpo("aperto" if k % 2 == 0 else "chiuso"), PIATTI, 0.12])
	if nel_brano % 4 == 0:
		eventi.append([0.0, _colpo("piatto"), PIATTI, 0.22])
	if nel_brano % 8 == 7:  # la rullata che chiude la frase
		for k in 4:
			eventi.append([3.0 + k * 0.25, _colpo("rullante_duro"), RULLANTE, 0.3 + 0.06 * k])
	# fase 2: doppia cassa continua
	for k in 16:
		eventi.append([k * 0.25, _colpo("cassa_dura"), RINFORZO, 0.3])
	for n in melodia:
		var durata: float = n[1] * 0.97 * battito
		eventi.append([n[0], _suono(brano, "solista", durata, _grado(tonica, scala, n[2])), MELODIA, 0.38])
		# fase 2: la seconda solista armonizza una terza sopra
		eventi.append([n[0], _suono(brano, "solista", durata, _grado(tonica, scala, int(n[2]) + 2)), SECONDA, 0.28])
	# fase 3: arpeggi a sedicesimi, un'ottava sopra l'accordo
	var salita := [0, 2, 4, 7, 4, 2]
	for k in 16:
		eventi.append([k * 0.25, _suono(brano, "solista", 0.24 * battito, _grado(tonica, scala, g + salita[k % 6]) + 12), CONTROCANTO, 0.13])


## La nota chiesta, dalla memoria se è già stata calcolata.
func _suono(brano: String, strumento: String, durata: float, altezza: Variant, duty: float = 0.25) -> PackedFloat32Array:
	var memoria: Dictionary = _note.get_or_add(brano, {})
	var chiave := [strumento, roundi(durata * 1000.0), altezza, duty]
	if not memoria.has(chiave):
		var y: PackedFloat32Array
		match strumento:
			"tappeto": y = Strumenti.tappeto(altezza, durata)
			"basso": y = Strumenti.basso(altezza, durata)
			"guida": y = Strumenti.guida(altezza, durata, duty)
			"campana": y = Strumenti.campana(altezza, durata)
			"arpeggio": y = Strumenti.arpeggio(altezza, durata)
			"accordo": y = Strumenti.chitarra(_caso, altezza, durata)
			"stoppata": y = Strumenti.chitarra(_caso, altezza, durata, true)
			"solista": y = Strumenti.chitarra(_caso, [altezza], durata, false, 0.35, 22.0)
			"folata": y = Strumenti.folata(_caso, durata)
			"fischio": y = Strumenti.fischio(_caso, altezza, durata)
		memoria[chiave] = y
	return memoria[chiave]


## Un colpo di batteria. Quelli di rumore hanno quattro versioni, così non suonano a macchina.
func _colpo(nome: String) -> PackedFloat32Array:
	var chiave := nome if nome in ["cassa", "cuore"] else nome + str(_caso.randi() % 4)
	if not _comuni.has(chiave):
		var y: PackedFloat32Array
		match nome:
			"cassa": y = Strumenti.cassa()
			"cuore": y = Strumenti.cassa(75.0, 38.0, 0.3, 0.09)
			"rullante": y = Strumenti.rullante(_caso)
			"cassa_dura": y = Strumenti.cassa_dura(_caso)
			"rullante_duro": y = Strumenti.rullante_duro(_caso)
			"piatto": y = Strumenti.piatto(_caso)
			_: y = Strumenti.charleston(_caso, nome == "aperto")
		_comuni[chiave] = y
	return _comuni[chiave]


func _calcola_segnale(nome: String, b: Battuta) -> Array:
	var a := b.accordo
	match nome:
		"segreto":  # l'accordo che sale, come una scoperta
			var esito: Array = []
			var salita := [a[0] + 12, a[1] + 12, a[2] + 12, a[0] + 24, a[1] + 24, a[2] + 24]
			for i in salita.size():
				esito.append([1.0 + i * 0.5, Strumenti.campana(salita[i], 0.8), 0.16])
			return esito
		"lanterna":
			return [[1.0, Strumenti.campana(a[0] + 12, 1.0), 0.13], [2.0, Strumenti.campana(a[2] + 12, 1.4), 0.13]]
	return []


## Il boss è battuto: un ultimo accordo, invece di un taglio netto.
func _calcola_congedo(b: Battuta) -> Array:
	var a := b.accordo
	return [
		[0.0, _colpo("cassa"), 0.8],
		[0.0, Strumenti.tappeto([a[0] - 12, a[0], a[2]], 3.0), 0.4],
		[0.0, Strumenti.campana(a[0] + 12, 2.5), 0.2],
		[1.0, Strumenti.campana(a[2] + 12, 2.5), 0.15],
		[2.0, Strumenti.campana(a[0] + 24, 3.0), 0.15],
	]


# --- Mescolatore -------------------------------------------------------------------------------

func _vita_del_mescolatore() -> void:
	var inizio := Time.get_ticks_usec()
	var lavoro := 0
	while not _fermo:
		if _uscita_audio.get_frames_available() < BLOCCO:
			OS.delay_usec(5000)
			continue
		var t := Time.get_ticks_usec()
		_uscita_audio.push_buffer(blocco())
		var adesso := Time.get_ticks_usec()
		lavoro += adesso - t
		if adesso - inizio > 1000000:
			carico = float(lavoro) / (adesso - inizio)
			inizio = adesso
			lavoro = 0


## Riempie l'uscita senza fili separati: serve quando il tempo del gioco non è quello vero (registrazione video).
func riempi(uscita: AudioStreamGeneratorPlayback) -> void:
	while uscita.get_frames_available() >= BLOCCO:
		while componi():
			pass
		uscita.push_buffer(blocco())


## Il prossimo blocco di musica, già in stereo.
func blocco() -> PackedVector2Array:
	_chiave.lock()
	var vita := _giro_di_vita
	var mete := _mete()
	var innesti: Array = []
	if vita == _vita and not _innesti.is_empty():
		innesti = _innesti
		_innesti = []
	_chiave.unlock()
	var fuori := PackedVector2Array()
	fuori.resize(BLOCCO)
	_centro.resize(BLOCCO)
	_centro.fill(0.0)
	_sinistra.resize(BLOCCO)
	_sinistra.fill(0.0)
	_destra.resize(BLOCCO)
	_destra.fill(0.0)
	if vita != _vita:
		# brano nuovo: quello vecchio sfuma in pochi centesimi, poi si parte
		_uscita = maxf(_uscita_prima - float(BLOCCO) / (SR * 0.12), 0.0)
		if _voci.is_empty() or _uscita_prima <= 0.0:
			_cambia_brano(vita)
			mete = _mete()
			for i in STRATI:
				_guadagni[i] = mete[i]
	for x in innesti:
		_attese.append([int(x[0] * (_in_corso.ottavo if _in_corso != null else SR * 0.2)), x[1], x[2]])
	var scritti := 0
	while scritti < BLOCCO:
		if _in_corso == null or _pos >= _in_corso.campioni:
			if vita != _vita or not _volta_pagina():
				break
		var quanti := mini(BLOCCO - scritti, _in_corso.campioni - _pos)
		while _nota < _in_corso.inizi.size() and _in_corso.inizi[_nota] < _pos + quanti:
			var n: Array = _in_corso.note[_nota]
			_nuova_voce(n[0], n[1], n[2], scritti + maxi(_in_corso.inizi[_nota] - _pos, 0))
			_nota += 1
		_pos += quanti
		scritti += quanti
	for i in range(_attese.size() - 1, -1, -1):
		var x: Array = _attese[i]
		if x[0] < BLOCCO:
			_nuova_voce(x[1], SEGNALI, x[2], maxi(x[0], 0))
			_attese.remove_at(i)
		else:
			x[0] -= BLOCCO
	_somma_voci(mete)
	for i in STRATI:
		_guadagni[i] = _guadagno_dopo(i, mete[i])
	_eco(fuori)
	return fuori


## La battuta che viene. Se non è ancora pronta si aspetta: succede solo alla partenza di un brano.
func _volta_pagina() -> bool:
	_chiave.lock()
	var pronta: Battuta = null
	if _vita == _giro_di_vita and not _coda.is_empty():
		pronta = _coda.pop_front()
		_in_corso = pronta
		_suonata = pronta
	_chiave.unlock()
	if pronta == null:
		if _in_corso != null:
			attesa_massima += BLOCCO
		return false
	_pos = 0
	_nota = 0
	_eco_lunghezza = clampi(int(pronta.ottavo * 1.5), 64, SR * 2 - 1)
	return true


func _cambia_brano(vita: int) -> void:
	_vita = vita
	_uscita = 1.0
	_uscita_prima = 1.0
	_voci.clear()
	_attese.clear()
	_eco_s.fill(0.0)
	_eco_d.fill(0.0)
	_pos = 0
	_nota = 0
	_in_corso = null
	_chiave.lock()
	if _brano != "":
		_volume_brano = _spartito(_brano).metallo[2] if da_boss(_brano) else _spartito(_brano).guadagno
	_chiave.unlock()


## Dove deve arrivare il volume di ogni strato, secondo la situazione. Chiamare con _chiave chiusa.
func _mete() -> PackedFloat32Array:
	var m := PackedFloat32Array()
	m.resize(STRATI)
	var metallo := da_boss(_brano)
	var k := 0.5 if metallo else _intensita
	for strato: int in CURVE:
		var c: Array = CURVE[strato]
		m[strato] = lerpf(c[0], c[1], k * 2.0) if k < 0.5 else lerpf(c[1], c[2], k * 2.0 - 1.0)
	if metallo:
		m[CHITARRA_S] = 1.0
		m[CHITARRA_D] = 1.0
		m[RINFORZO] = FASI[_fase - 1].rinforzo
		m[SECONDA] = FASI[_fase - 1].seconda
		m[CONTROCANTO] = FASI[_fase - 1].controcanto
	m[SEGNALI] = 1.0
	m[CUORE] = _pericolo
	m[MELODIA] *= 1.0 - 0.35 * _pericolo
	m[PIATTI] *= 1.0 - 0.5 * _pericolo
	m[FISCHIO] = _vento
	return m


## I volumi salgono in mezzo secondo e scendono in due: l'azione entra subito, la calma torna piano.
func _guadagno_dopo(i: int, meta: float) -> float:
	return move_toward(_guadagni[i], meta, float(BLOCCO) / SR * (2.0 if meta > _guadagni[i] else 0.5))


func _nuova_voce(campioni: PackedFloat32Array, strato: int, volume: float, da: int) -> void:
	var v := Voce.new()
	v.campioni = campioni
	v.strato = strato
	v.volume = volume
	v.pos = -da  # comincia dentro il blocco
	_voci.append(v)


func _somma_voci(mete: PackedFloat32Array) -> void:
	var restano: Array[Voce] = []
	for v in _voci:
		var da := maxi(-v.pos, 0)
		var p := maxi(v.pos, 0) - da
		var a := mini(BLOCCO, v.campioni.size() - p)
		var g := _guadagni[v.strato] * v.volume
		var g1 := _guadagno_dopo(v.strato, mete[v.strato]) * v.volume
		v.pos += BLOCCO
		if v.pos < v.campioni.size():
			restano.append(v)
		if g == 0.0 and g1 == 0.0:
			continue  # strato zitto: la nota scorre senza costare niente
		var c := v.campioni
		var somma := _sinistra if v.strato == CHITARRA_S else (_destra if v.strato == CHITARRA_D else _centro)
		if g == g1:
			for i in range(da, a):
				somma[i] += c[p + i] * g
		else:
			var dg := (g1 - g) / BLOCCO
			g += dg * da
			for i in range(da, a):
				somma[i] += c[p + i] * g
				g += dg
	_voci = restano


## Eco a tre quarti di battito che rimbalza da sinistra a destra; il suono diretto resta al centro
## e le chitarre ai lati, senza eco perché i riff restino secchi.
func _eco(fuori: PackedVector2Array) -> void:
	var giro := _eco_s.size()
	var scrivi_ := _eco_pos
	var leggi := posmod(scrivi_ - _eco_lunghezza, giro)
	var volume := _volume_brano * _uscita_prima
	var passo := _volume_brano * (_uscita - _uscita_prima) / BLOCCO
	_uscita_prima = _uscita
	for i in BLOCCO:
		var x := _centro[i] * volume
		var xs := _sinistra[i] * volume
		var xd := _destra[i] * volume
		volume += passo
		var s := _eco_s[leggi]
		var d := _eco_d[leggi]
		_eco_s[scrivi_] = 0.22 * (x + d)
		_eco_d[scrivi_] = 0.22 * s
		fuori[i] = Vector2(x + xs + xd * 0.25 + s * 1.35 + d * 0.5, x + xd + xs * 0.25 + s * 0.5 + d * 1.35)
		scrivi_ += 1
		if scrivi_ == giro:
			scrivi_ = 0
		leggi += 1
		if leggi == giro:
			leggi = 0
	_eco_pos = scrivi_
