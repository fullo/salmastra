extends Node
## Stato della partita: vite, energia, punteggio, tempo, armi, Lampo e punto di salvataggio.
## È un nodo globale (autoload "Partita"), così il livello, Nives e l'interfaccia lo condividono.

signal cambiato
signal vita_persa
signal fine_partita
signal livello_superato
signal da_salvare  # una lanterna toccata o un segreto scoperto: gioco.gd salva su disco

enum Stato { TITOLO, GIOCO, PAUSA, FINE, VINTO }

const VITE_INIZIALI := 3
const ENERGIA_MAX := 50.0  # dimezzata su richiesta di Francesco (prima 100): tre o quattro colpi
const TEMPO_LIMITE := 900.0  # 15 minuti, generoso per esplorare
const SOGLIA_VITA_EXTRA := 50000
const CARICHE_LAMPO := 2
const LANTERNA_MAX := 100.0
const ARMI := ["rosa", "fascio", "dischi", "valanga", "eco", "folgore", "calamita"]
const NOMI_ARMI := {"rosa": "Rosa di schegge", "fascio": "Fascio della lanterna", "dischi": "Dischi rimbalzanti", "valanga": "Valanga", "eco": "Eco", "folgore": "Folgore", "calamita": "Calamita"}
## Per scrivere «Pezzo del Fascio», «Pezzo della Valanga», «Pezzo dell'Eco».
const DI_ARMI := {"fascio": "del Fascio della lanterna", "valanga": "della Valanga", "eco": "dell'Eco", "folgore": "della Folgore", "calamita": "della Calamita"}
## Armi di partenza. Le altre si assemblano con i pezzi trovati nei segreti: ogni livello
## dichiara quali armi "si possono trovare" da lì in poi (LivelloBase.armi_da_trovare).
const ARMI_INIZIALI := ["rosa", "dischi"]
## Fascio: arma del bioma A (mare prosciugato). Valanga: arma del bioma B (montagna), colpi pesanti che
## cadono a terra e rotolano lungo i pendii. Eco: arma del bioma C (grotta), un'onda corta e larga che
## attraversa le pareti sottili, fa risuonare i cristalli e rivela le pareti false. Folgore: arma del bioma D
## (deserto di vetro), un arco elettrico corto che salta da un nemico all'altro e riaccende le folgoriti.
## Calamita: arma del bioma E (città riemersa), una palla di ferro che attira a sé colpi e nemici leggeri, poi
## scoppia in schegge; piega le saracinesche di metallo.
const PEZZI_ARMI := {"fascio": 3, "valanga": 3, "eco": 3, "folgore": 3, "calamita": 3}
## A che livello è, di solito, l'arma di un bioma quando si arriva al suo mega boss (modalità «solo boss»): Valanga e
## Calamita trovano pochi potenziamenti, o nessuno, dopo essere state ricomposte.
const LIVELLO_APPENA_TROVATA := {"fascio": 2, "valanga": 1, "eco": 2, "folgore": 2, "calamita": 1}

var stato := Stato.TITOLO
var salta_titolo := false  # le prove automatiche partono direttamente in gioco
var vite := VITE_INIZIALI
var energia := ENERGIA_MAX
var punteggio := 0
var tempo := TEMPO_LIMITE
var arma := "rosa"
var livelli_armi := {"rosa": 1, "fascio": 1, "dischi": 1, "valanga": 1, "eco": 1, "folgore": 1, "calamita": 1}
var lampi := CARICHE_LAMPO
var lanterna := LANTERNA_MAX
var lanterna_max := LANTERNA_MAX
var frammenti_lente := 0
var segreti_trovati := 0  # in tutta la partita
var armi_possedute: Array = ARMI_INIZIALI.duplicate()
var pezzi := {}  # arma -> pezzi trovati finora
var armi_da_assemblare: Array = []  # armi annunciate dai livelli raggiunti e non ancora complete
var livello_corrente := ""
var segreti_livello := {}  # id del segreto -> true, nel livello in corso
var segreti_totali := 0  # segreti presenti nel livello in corso
var presi_livello := {}  # premi raccolti e casse aperte nel livello in corso: ricaricandolo non ci sono più
var _prossima_vita_extra := SOGLIA_VITA_EXTRA

## Ciò che si conserva su disco. Energia, cariche e lanterna di Nives ripartono piene.
const DA_CONSERVARE := ["vite", "punteggio", "tempo", "arma", "livelli_armi", "lampi", "lanterna_max", "frammenti_lente",
	"segreti_trovati", "armi_possedute", "pezzi", "armi_da_assemblare", "livello_corrente", "segreti_livello",
	"presi_livello", "_prossima_vita_extra"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func nuova_partita() -> void:
	vite = VITE_INIZIALI
	energia = ENERGIA_MAX
	punteggio = 0
	tempo = TEMPO_LIMITE
	arma = "rosa"
	livelli_armi = {"rosa": 1, "fascio": 1, "dischi": 1, "valanga": 1, "eco": 1, "folgore": 1, "calamita": 1}
	lampi = CARICHE_LAMPO
	lanterna_max = LANTERNA_MAX
	lanterna = lanterna_max
	frammenti_lente = 0
	segreti_trovati = 0
	armi_possedute = ARMI_INIZIALI.duplicate()
	pezzi = {}
	armi_da_assemblare = []
	livello_corrente = ""
	segreti_livello = {}
	segreti_totali = 0
	presi_livello = {}
	_prossima_vita_extra = SOGLIA_VITA_EXTRA
	stato = Stato.GIOCO
	cambiato.emit()


func istantanea() -> Dictionary:
	var d := {}
	for k in DA_CONSERVARE:
		var v = get(k)
		d[k] = v.duplicate(true) if v is Dictionary or v is Array else v
	return d


## Riprende una partita salvata. Ciò che manca (per esempio un'arma aggiunta in una versione nuova) resta ai
## valori iniziali.
func ripristina(d: Dictionary) -> void:
	nuova_partita()
	for k in DA_CONSERVARE:
		if d.has(k) and typeof(d[k]) == typeof(get(k)):
			if k == "livelli_armi":
				livelli_armi.merge(d[k], true)
			else:
				set(k, d[k])
	vite = maxi(vite, 1)
	lanterna = lanterna_max
	cambiato.emit()


static func chiave_preso(tipo: String, posizione: Vector2) -> String:
	return "%s %d %d" % [tipo, roundi(posizione.x), roundi(posizione.y)]


## Si passa allo stage successivo: vite, punteggio, armi e frammenti restano; tempo ed energia ripartono pieni.
func prossimo_stage() -> void:
	energia = ENERGIA_MAX
	tempo = TEMPO_LIMITE
	lanterna = lanterna_max
	stato = Stato.GIOCO
	cambiato.emit()


## Modalità «solo boss»: le armi che Nives avrebbe raccolto arrivando allo stage del boss del bioma `n` (0 = mare
## prosciugato), cercando i segreti e aprendo le casse. Quelle di partenza e quelle dei biomi già passati sono al
## massimo; quella del bioma in corso è al livello che i potenziamenti dei suoi tre livelli permettono.
## Le vite non sono mai meno di quelle iniziali.
func equipaggia_per_bioma(n: int) -> void:
	var trovate := PEZZI_ARMI.keys()  # in ordine di bioma
	for a in ARMI_INIZIALI + trovate.slice(0, n + 1):
		if not possiede(a):
			armi_possedute.append(a)
		livelli_armi[a] = maxi(livelli_armi[a], LIVELLO_APPENA_TROVATA[a] if a == trovate[n] else 3)
	vite = maxi(vite, VITE_INIZIALI)
	cambiato.emit()


## Dopo la fine della partita si riparte dall'ultima lanterna con le vite piene (come in un metroidvania).
func continua() -> void:
	var nuovi := valori_continua()
	for k in nuovi:
		set(k, nuovi[k])
	energia = ENERGIA_MAX
	stato = Stato.GIOCO
	cambiato.emit()


func valori_continua() -> Dictionary:
	return {"vite": VITE_INIZIALI, "lampi": CARICHE_LAMPO, "punteggio": 0, "_prossima_vita_extra": SOGLIA_VITA_EXTRA, "tempo": maxf(tempo, 300.0)}


func in_gioco() -> bool:
	return stato == Stato.GIOCO


func _process(delta: float) -> void:
	if stato != Stato.GIOCO:
		return
	tempo -= delta
	if tempo <= 0.0:
		tempo = 0.0
		danno(ENERGIA_MAX * 2.0)
		tempo = 120.0


func punti(n: int) -> void:
	punteggio += n
	while punteggio >= _prossima_vita_extra:
		vite += 1
		_prossima_vita_extra += SOGLIA_VITA_EXTRA
	cambiato.emit()


## Ritorna true se il colpo ha fatto perdere una vita.
func danno(quanto: float) -> bool:
	if stato != Stato.GIOCO:
		return false
	energia -= quanto
	if energia > 0.0:
		cambiato.emit()
		return false
	vite -= 1
	energia = ENERGIA_MAX
	lampi = CARICHE_LAMPO
	if vite <= 0:
		vite = 0
		stato = Stato.FINE
		fine_partita.emit()
	else:
		vita_persa.emit()
	cambiato.emit()
	return true


## Caduta in un baratro o fuori dallo schermo: si perde una vita intera (e si riparte dall'ultima lanterna).
func precipita() -> bool:
	return danno(energia + 1.0)


func cura(quanto: float) -> void:
	energia = minf(energia + quanto, ENERGIA_MAX)
	cambiato.emit()


func cambia_arma() -> void:
	var mie := ARMI.filter(func(a): return a in armi_possedute)
	arma = mie[(mie.find(arma) + 1) % mie.size()]
	cambiato.emit()


func possiede(nome: String) -> bool:
	return nome in armi_possedute


## All'inizio di ogni livello: quanti segreti ci sono e quali armi si possono assemblare da qui in poi.
## Ripartendo nello stesso livello (dopo una partita finita) i segreti già scoperti restano contati.
func inizia_livello(id: String, totali: int, armi_nuove: Array) -> void:
	if id != livello_corrente:
		livello_corrente = id
		segreti_livello = {}
		presi_livello = {}
	segreti_totali = totali
	for a in armi_nuove:
		if not possiede(a) and not a in armi_da_assemblare:
			armi_da_assemblare.append(a)
			pezzi[a] = pezzi.get(a, 0)
	cambiato.emit()


## Un segreto scoperto: se manca ancora un pezzo di un'arma da assemblare, il segreto dà quel pezzo
## (così chi li ha persi li recupera nei livelli dopo, rinunciando ai potenziamenti);
## altrimenti dà il premio suo. Ritorna {} se il segreto era già stato contato.
func scopri_segreto(id: String, premio: String) -> Dictionary:
	if segreti_livello.has(id):
		return {}
	segreti_livello[id] = true
	segreti_trovati += 1
	punti(1500)
	for a in armi_da_assemblare:
		pezzi[a] = pezzi.get(a, 0) + 1
		var tot: int = PEZZI_ARMI[a]
		var completa: bool = pezzi[a] >= tot
		if completa:
			armi_da_assemblare.erase(a)
			armi_possedute.append(a)
			arma = a
		cambiato.emit()
		da_salvare.emit()
		return {"tipo": "pezzo", "arma": a, "n": mini(pezzi[a], tot), "di": tot, "completa": completa}
	cambiato.emit()
	da_salvare.emit()
	return {"tipo": "premio", "premio": premio}


func potenzia(nome: String) -> void:
	if not possiede(nome):
		nome = arma  # cassa di un'arma che non si ha ancora: potenzia quella in mano
	if arma == nome:
		livelli_armi[nome] = mini(livelli_armi[nome] + 1, 3)
	arma = nome
	cambiato.emit()


func usa_lampo() -> bool:
	if lampi <= 0:
		return false
	lampi -= 1
	cambiato.emit()
	return true


func vinci() -> void:
	punti(int(tempo) * 50)
	stato = Stato.VINTO
	livello_superato.emit()
	cambiato.emit()
