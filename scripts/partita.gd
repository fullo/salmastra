extends Node
## Stato della partita: vite, energia, punteggio, tempo, armi, Lampo e punto di salvataggio.
## È un nodo globale (autoload "Partita"), così il livello, Nives e l'interfaccia lo condividono.

signal cambiato
signal caduta  # Nives ha perso una vita e si accascia: il gioco è fermo finché non si rialza
signal chiedi_continua  # si è accasciata: gioco.gd mostra la schermata e poi chiama rialzati()
signal rialzata_sul_posto  # contro un boss: Nives si rialza dov'è e lo scontro continua com'era
signal vita_persa  # Nives si rialza alla lanterna: qui i livelli rimettono a posto arene e boss
signal fine_partita
signal livello_superato
signal da_salvare  # una lanterna toccata o un segreto scoperto: gioco.gd salva su disco

enum Stato { TITOLO, GIOCO, PAUSA, FINE, VINTO, CADUTA }

const VITE_INIZIALI := 3
const ENERGIA_MAX := 50.0  # dimezzata su richiesta di Francesco (prima 100): tre o quattro colpi
const CASELLE := 5  # caselle della barra dell'energia
const CASELLA := ENERGIA_MAX / CASELLE  # quanto toglie il contatto con un mostro comune (Francesco)
const DURATA_CADUTA := 2.4  # secondi: l'ultima vita, Nives si accascia fino a restare distesa
const DURATA_BREVE := 1.2  # quando restano altre vite cade solo in ginocchio
const DURATA_RIALZARSI := 0.45  # contro un boss: il tempo di rimettersi in piedi
const DURATA_NEL_VUOTO := 0.8
const TEMPO_LIMITE := 900.0  # 15 minuti, generoso per esplorare; di più nelle modalità dure (tempo_limite)
## Punti (Francesco, 2027-01-02): ogni tappa vale quanto prima, ma tre quinti li danno i mostri, boss compreso, e due
## quinti il tempo. «Prima» sono i punti di base più 50 al secondo avanzato, per chi finisce in TEMPO_DI_RIFERIMENTO.
const QUOTA_MOSTRI := 3.0 / 5.0
const TEMPO_DI_RIFERIMENTO := 200.0
const PUNTI_AL_SECONDO_PRIMA := 50.0
## Punti di base dei boss, cristalli delle fasi compresi; chi non è nell'elenco ne vale 20.000.
const PUNTI_BOSS := {"livello1": 10000, "livello2": 10000, "b_livello2": 10000, "c_livello2": 10000, "d_livello2": 10000,
	"e_livello2": 10000, "stage_boss_a": 35000, "stage_boss_b": 35000, "stage_boss_c": 35000, "stage_boss_d": 35000,
	"stage_boss_e": 48000}
const SOGLIA_VITA_EXTRA := 50000
const CARICHE_LAMPO := 2
const LANTERNA_MAX := 100.0
## «fascio» è la Torcia: fino alla 0.9.2 si chiamava Fascio della lanterna. La chiave resta quella, è nei salvataggi.
const ARMI := ["rosa", "fascio", "dischi", "valanga", "eco", "folgore", "calamita"]
const NOMI_ARMI := {"rosa": "Rosa di schegge", "fascio": "Torcia", "dischi": "Dischi rimbalzanti", "valanga": "Valanga", "eco": "Eco", "folgore": "Folgore", "calamita": "Calamita"}
## Per scrivere «Pezzo della Torcia», «Pezzo della Valanga», «Pezzo dell'Eco».
const DI_ARMI := {"fascio": "della Torcia", "valanga": "della Valanga", "eco": "dell'Eco", "folgore": "della Folgore", "calamita": "della Calamita"}
## Armi di partenza. Le altre si assemblano con i pezzi trovati nei segreti: ogni livello
## dichiara quali armi "si possono trovare" da lì in poi (LivelloBase.armi_da_trovare).
const ARMI_INIZIALI := ["rosa", "dischi"]
## Nives porta con sé al massimo quattro armi (Francesco, 2026-12-24). Trovata la quinta, sceglie subito quale mettere
## via; dopo il boss di ogni bioma ricompone l'arsenale fra tutte quelle trovate. Vedi docs/gameplay/arsenale.md.
const ARMI_MAX := 4
## La Torcia, una volta trovata, resta sempre con Nives: apre la strada ai boss. Ha un tasto suo e non conta fra le
## quattro (Francesco, 2027-01-02).
const ARMA_FISSA := "fascio"
const ARMI_DI_BIOMA := {"valanga": "b_livello", "eco": "c_livello", "folgore": "d_livello", "calamita": "e_livello"}  # docs/gameplay/armi-di-bioma.md
## La Rosa di schegge ha cinque livelli, uno per colpo; le altre armi tre (Francesco). Nel primo bioma si ferma al
## IV: il V, coi cinque colpi, si apre dalla montagna in poi, dove la Rosa vale sempre almeno il III.
const LIVELLI_ROSA := 5
const LIVELLI_ALTRE := 3
const ROMANI := ["", "I", "II", "III", "IV", "V"]
## Per ogni livello, quanto vale ciascuna scheggia da un lato all'altro del ventaglio: quelle di mezzo sono più
## grosse. In tutto 3, 4, 5, 6 e 9 (il V è di Francesco).
const SCHEGGE_ROSA := [[3], [2, 2], [1, 3, 1], [1, 2, 2, 1], [1, 2, 3, 2, 1]]
## Gradi di ciascuna scheggia. Quelle grosse restano strette, per i punti deboli piccoli; quelle ai lati si aprono di
## 12 gradi, quanto serve per raggiungere i boss che si muovono in alto (provato col giocatore simulato medio).
const ANGOLI_ROSA := [[0.0], [-2.0, 2.0], [-12.0, 0.0, 12.0], [-12.0, -2.0, 2.0, 12.0], [-20.0, -10.0, 0.0, 10.0, 20.0]]
const PRIMO_BIOMA := ["livello1.tscn", "livello2.tscn", "livello3.tscn", "stage_boss_a.tscn"]
## Torcia: arma del bioma A (mare prosciugato). Valanga: arma del bioma B (montagna), colpi pesanti che
## cadono a terra e rotolano lungo i pendii. Eco: arma del bioma C (grotta), un'onda corta e larga che
## attraversa le pareti sottili, fa risuonare i cristalli e rivela le pareti false. Folgore: arma del bioma D
## (deserto di vetro), un arco elettrico corto che salta da un nemico all'altro e riaccende le folgoriti.
## Calamita: arma del bioma E (città riemersa), una palla di ferro che attira a sé colpi e nemici leggeri, poi
## scoppia in schegge; piega le saracinesche di metallo.
const PEZZI_ARMI := {"fascio": 3, "valanga": 3, "eco": 3, "folgore": 3, "calamita": 3}
## A che livello è, di solito, l'arma di un bioma quando si arriva al suo mega boss (modalità «solo boss»): Valanga e
## Calamita trovano pochi potenziamenti, o nessuno, dopo essere state ricomposte.
const LIVELLO_APPENA_TROVATA := {"fascio": 2, "valanga": 1, "eco": 2, "folgore": 2, "calamita": 1}

## Modalità di gioco. «Difficile» e «inferno» si aprono finendo il gioco (scripts/traguardi.gd). Numeri di Francesco
## per la difficile: mostri più veloci del 10%, energia doppia, «un po' più danno». Nell'inferno i mostri corrono
## uguale, l'energia è tripla e ogni ferita è mortale (danno_mostro). Vedi docs/gameplay/modalita.md.
const MODALITA := {
	"normale": {"nome": "Normale", "ritmo": 1.0, "vita": 1, "danno": 1.0},
	"difficile": {"nome": "Difficile", "ritmo": 1.1, "vita": 2, "danno": 1.25},
	"inferno": {"nome": "Inferno", "ritmo": 1.1, "vita": 3, "danno": 1.25},
}
const SEGNO_FINO := 0.55  # nelle modalità dure, quota del preavviso dopo cui i segni a terra svaniscono...
const SEGNO_SPARITO := 0.75  # ...e quota a cui non si vedono più

var modalita := "normale":
	set(v):
		modalita = v if MODALITA.has(v) else "normale"
		ritmo = MODALITA[modalita]["ritmo"]
var ritmo := 1.0  # quanto corre il tempo dei mostri: passi, animazioni, preavvisi e colpi insieme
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
var messe_via: Array = []  # armi trovate ma non portate: conservano i potenziamenti
var arsenale_da_rifare := false  # sconfitto il boss di un bioma: prima di proseguire si ricompone l'arsenale
var ultimo_bioma := false  # lo imposta gioco.gd: da qui in poi l'arsenale si ricompone solo nelle officine
var pezzi := {}  # arma -> pezzi trovati finora
var armi_da_assemblare: Array = []  # armi annunciate dai livelli raggiunti e non ancora complete
var livello_corrente := ""
var segreti_livello := {}  # id del segreto -> true, nel livello in corso
var valore_mostri := 1.0  # per quanto si moltiplicano i punti di base di mostri e boss nella tappa in corso
var bonus_massimo := 0.0  # il bonus di chi finisse la tappa in zero secondi
var segreti_totali := 0  # segreti presenti nel livello in corso
var presi_livello := {}  # premi raccolti e casse aperte nel livello in corso: ricaricandolo non ci sono più
var _prossima_vita_extra := SOGLIA_VITA_EXTRA
var ripartenza := 0  # quante volte si è ricominciato a gioco finito tenendo le armi (docs/gameplay/ripartenza.md)
var rosa_a_cinque := true  # manca nelle partite salvate prima della 0.8.3, quando la Rosa aveva tre livelli
var causa := ""  # dell'ultima caduta: "energia", "vuoto" o "tempo"
var sul_posto := false  # l'ultima caduta è contro un boss e restano vite: non si torna alla lanterna
var _t_caduta := -1.0  # secondi che restano prima della schermata (-1: nessuna caduta in corso)

## Ciò che si conserva su disco. Energia, cariche e lanterna di Nives ripartono piene.
const DA_CONSERVARE := ["modalita", "vite", "punteggio", "tempo", "arma", "livelli_armi", "lampi", "lanterna_max", "frammenti_lente",
	"segreti_trovati", "armi_possedute", "messe_via", "arsenale_da_rifare", "pezzi", "armi_da_assemblare", "livello_corrente", "segreti_livello",
	"presi_livello", "_prossima_vita_extra", "rosa_a_cinque", "ripartenza"]


## La prima parola del nome, dove c'è poco posto: «Rosa», «Torcia», «Dischi».
func nome_breve(a: String) -> String:
	return tr(NOMI_ARMI[a].split(" ")[0])


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if get_tree().get_script() != null:
		modalita = OS.get_environment("MODALITA")  # le prove si possono rifare in difficile o in inferno


func nuova_partita() -> void:
	_t_caduta = -1.0
	vite = VITE_INIZIALI
	energia = ENERGIA_MAX
	punteggio = 0
	tempo = tempo_limite()
	arma = "rosa"
	livelli_armi = {"rosa": 1, "fascio": 1, "dischi": 1, "valanga": 1, "eco": 1, "folgore": 1, "calamita": 1}
	lampi = CARICHE_LAMPO
	lanterna_max = LANTERNA_MAX
	lanterna = lanterna_max
	frammenti_lente = 0
	segreti_trovati = 0
	armi_possedute = ARMI_INIZIALI.duplicate()
	messe_via = []
	arsenale_da_rifare = false
	pezzi = {}
	armi_da_assemblare = []
	livello_corrente = ""
	segreti_livello = {}
	segreti_totali = 0
	presi_livello = {}
	_prossima_vita_extra = SOGLIA_VITA_EXTRA
	ripartenza = 0
	stato = Stato.GIOCO
	cambiato.emit()


## Ciò che passa a chi ricomincia a gioco finito: le armi trovate, i loro livelli e i pezzi di quelle incomplete.
func eredita() -> Dictionary:
	return {"armi_possedute": armi_possedute.duplicate(), "livelli_armi": livelli_armi.duplicate(), "pezzi": pezzi.duplicate(),
		"lanterna_max": lanterna_max, "ripartenza": ripartenza}


## Da chiamare dopo nuova_partita(): si riparte da capo con le armi di prima. Vite, punti e segreti sono quelli di una partita nuova;
## se le armi sono più di quattro si sceglie subito quali portare.
func riparti(d: Dictionary) -> void:
	armi_possedute = ARMI.filter(func(a): return a in ARMI_INIZIALI or a in d.get("armi_possedute", []))
	for a in livelli_armi:
		livelli_armi[a] = clampi(int(d.get("livelli_armi", {}).get(a, 1)), 1, livello_massimo(a))
	for a in d.get("pezzi", {}):
		if PEZZI_ARMI.has(a) and not possiede(a):
			pezzi[a] = int(d["pezzi"][a])
	lanterna_max = maxf(float(d.get("lanterna_max", LANTERNA_MAX)), LANTERNA_MAX)
	lanterna = lanterna_max
	ripartenza = int(d.get("ripartenza", 0)) + 1
	arsenale_da_rifare = armi_fra_cui_scegliere().size() > ARMI_MAX
	if arsenale_da_rifare:
		messe_via = armi_fra_cui_scegliere().slice(ARMI_MAX)  # una proposta: la schermata dell'arsenale si apre subito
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
	modalita = "normale"  # se manca, la partita è di prima delle modalità
	for k in DA_CONSERVARE:
		if d.has(k) and typeof(d[k]) == typeof(get(k)):
			if k == "livelli_armi":
				livelli_armi.merge(d[k], true)
			else:
				set(k, d[k])
	while armi_portate().size() < ARMI_MAX and not messe_via.is_empty():
		messe_via.pop_back()  # partite di quando la Torcia occupava un posto: quello che avanza lo riprende un'arma
	if not d.has("messe_via") and armi_portate().size() > ARMI_MAX:
		arsenale_da_rifare = true  # partita salvata prima del limite di quattro armi
	if not d.has("rosa_a_cinque"):
		livelli_armi["rosa"] = livelli_armi["rosa"] * 2 - 1  # I, II e III di allora valgono I, III e V
	_torcia_per_chi_era_oltre()
	vite = maxi(vite, 1)
	lanterna = lanterna_max
	cambiato.emit()


## Partite salvate prima del velo d'ombra: oltre il primo livello si poteva arrivare senza la Torcia, o averla messa via.
func _torcia_per_chi_era_oltre() -> void:
	if livello_corrente == "" or livello_corrente.get_file() == "livello1.tscn":
		return
	armi_da_assemblare.erase(ARMA_FISSA)
	messe_via.erase(ARMA_FISSA)
	if not possiede(ARMA_FISSA):
		armi_possedute.append(ARMA_FISSA)
	if armi_portate().size() > ARMI_MAX:
		arsenale_da_rifare = true


static func chiave_preso(tipo: String, posizione: Vector2) -> String:
	return "%s %d %d" % [tipo, roundi(posizione.x), roundi(posizione.y)]


## Si passa allo stage successivo: vite, punteggio, armi e frammenti restano; tempo ed energia ripartono pieni.
func prossimo_stage() -> void:
	energia = ENERGIA_MAX
	tempo = tempo_limite()
	lanterna = lanterna_max
	stato = Stato.GIOCO
	cambiato.emit()


## Modalità «solo boss»: le armi che Nives avrebbe raccolto arrivando allo stage del boss del bioma `n` (0 = mare
## prosciugato), cercando i segreti e aprendo le casse. Quelle di partenza e quelle dei biomi già passati sono al
## massimo; quella del bioma in corso è al livello che i potenziamenti dei suoi tre livelli permettono.
## Se sono più di quattro si può ricomporre l'arsenale prima dello scontro: la proposta è l'arma nuova al posto della
## più vecchia fra quelle dei biomi passati. Le vite non sono mai meno di quelle iniziali.
func equipaggia_per_bioma(n: int) -> void:
	var trovate := PEZZI_ARMI.keys()  # in ordine di bioma
	for a in ARMI_INIZIALI + trovate.slice(0, n + 1):
		if not possiede(a):
			armi_possedute.append(a)
			if armi_portate().size() > ARMI_MAX:
				metti_via(armi_possedute.filter(func(x): return porta(x) and not x in ARMI_INIZIALI + [ARMA_FISSA])[0])
		livelli_armi[a] = maxi(livelli_armi[a], LIVELLO_APPENA_TROVATA[a] if a == trovate[n] else livello_massimo(a))
	arsenale_da_rifare = armi_fra_cui_scegliere().size() > ARMI_MAX
	vite = maxi(vite, VITE_INIZIALI)
	cambiato.emit()


## Per provare un livello (--livello, vedi gioco.gd): le armi dei biomi già passati, come contro i boss. Quella del bioma in corso
## c'è solo se la si chiede, o nel suo stage del boss; la Torcia anche dal secondo livello.
func equipaggia_per_livello(bioma: int, tappa: int, con_arma: bool) -> void:
	if bioma > 0:
		equipaggia_per_bioma(bioma - 1)
	var arma_qui: String = PEZZI_ARMI.keys()[bioma]
	if (con_arma or tappa == 3 or bioma == 0 and tappa > 0) and not possiede(arma_qui):
		if armi_portate().size() >= ARMI_MAX:
			metti_via(armi_possedute.filter(func(x): return porta(x) and not x in ARMI_INIZIALI + [ARMA_FISSA])[0])
		armi_possedute.append(arma_qui)
		arma = arma_qui
	arsenale_da_rifare = false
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
	return {"vite": VITE_INIZIALI, "lampi": CARICHE_LAMPO, "punteggio": 0, "_prossima_vita_extra": SOGLIA_VITA_EXTRA, "tempo": maxf(tempo, tempo_limite() / 3.0)}


func in_gioco() -> bool:
	return stato == Stato.GIOCO


func _process(delta: float) -> void:
	if stato == Stato.CADUTA and _t_caduta >= 0.0:
		_t_caduta -= delta
		if _t_caduta < 0.0:
			_caduta_finita()
	if stato != Stato.GIOCO:
		return
	tempo -= delta
	if tempo <= 0.0:
		tempo = 0.0
		danno(ENERGIA_MAX * 2.0, "tempo")
		tempo = tempo_limite() * 2.0 / 15.0


func punti(n: int) -> void:
	punteggio += n
	while punteggio >= _prossima_vita_extra:
		vite += 1
		_prossima_vita_extra += SOGLIA_VITA_EXTRA
	cambiato.emit()


func dura() -> bool:
	return modalita != "normale"


## Il tempo dei mostri. Chi si muove, anima e conta i secondi con questo delta va più svelto senza pattinare; gli
## sprite che si animano da soli hanno speed_scale moltiplicato per `ritmo`.
func passo(delta: float) -> float:
	return delta * ritmo


## Il tempo a disposizione cresce quanto l'energia dei mostri: contro un boss che dura il doppio, 15 minuti con
## qualche vita persa non basterebbero.
func tempo_limite() -> float:
	return TEMPO_LIMITE * MODALITA[modalita]["vita"]


func vita_mostro(quanta: int) -> int:
	return quanta * int(MODALITA[modalita]["vita"])


## Quanto toglie davvero una ferita: nell'inferno, tutta l'energia.
func danno_mostro(quanto: float) -> float:
	return energia if modalita == "inferno" else quanto * MODALITA[modalita]["danno"]


## Quanto si vede un segno a terra (1 = del tutto), con `k` la parte di preavviso già passata. Nelle modalità dure
## svanisce prima del colpo: bisogna ricordarsi dov'era.
func segno(k: float) -> float:
	return 1.0 - smoothstep(SEGNO_FINO, SEGNO_SPARITO, k) if dura() else 1.0


## La forma raccolta tenuta oltre il tempo toglie una casella, uguale in ogni modalità, ma lascia sempre l'ultima.
## Ritorna false se non c'era più niente da togliere.
func sforzo() -> bool:
	if stato != Stato.GIOCO or energia <= CASELLA:
		return false
	energia = maxf(energia - CASELLA, CASELLA)
	cambiato.emit()
	return true


## Ritorna true se il colpo ha fatto perdere una vita.
func danno(quanto: float, perche := "energia") -> bool:
	if stato != Stato.GIOCO:
		return false
	energia -= quanto
	if energia > 0.0:
		cambiato.emit()
		return false
	vite = maxi(vite - 1, 0)
	energia = 0.0
	causa = perche
	stato = Stato.CADUTA
	var nives := get_tree().get_first_node_in_group("giocatrice")
	sul_posto = vite > 0 and nives != null and nives.has_method("puo_rialzarsi_qui") and nives.puo_rialzarsi_qui()
	if perche == "vuoto":
		_t_caduta = DURATA_NEL_VUOTO
	else:
		_t_caduta = DURATA_BREVE if vite > 0 else DURATA_CADUTA
	if sul_posto:
		_t_caduta += DURATA_RIALZARSI
	get_tree().paused = true
	cambiato.emit()
	caduta.emit()
	return true


## Nives è a terra: con altre vite si continua dalla lanterna, altrimenti la partita è finita.
func _caduta_finita() -> void:
	if vite <= 0:
		energia = ENERGIA_MAX
		lampi = CARICHE_LAMPO
		stato = Stato.FINE
		fine_partita.emit()
		cambiato.emit()
	elif sul_posto:
		_torna_in_piedi()
		rialzata_sul_posto.emit()
		cambiato.emit()
		get_tree().paused = false
	elif chiedi_continua.get_connections().is_empty():
		get_tree().paused = false  # un livello aperto da solo, senza le schermate di gioco.gd
		rialzati()
	else:
		chiedi_continua.emit()


## Si riparte dall'ultima lanterna. Il gioco lo fa ripartire chi chiama.
func rialzati() -> void:
	_torna_in_piedi()
	vita_persa.emit()
	cambiato.emit()


func _torna_in_piedi() -> void:
	energia = ENERGIA_MAX
	lampi = CARICHE_LAMPO
	stato = Stato.GIOCO


## Durante la caduta contro un boss: da 0 (ancora in ginocchio) a 1 (in piedi).
func quanto_si_e_rialzata() -> float:
	return clampf(1.0 - _t_caduta / DURATA_RIALZARSI, 0.0, 1.0) if sul_posto else 0.0


## Caduta in un baratro o fuori dallo schermo: si perde una vita intera (e si riparte dall'ultima lanterna;
## contro un boss, dall'ultimo punto sicuro).
func precipita() -> bool:
	return danno(energia + 1.0, "vuoto")


func cura(quanto: float) -> void:
	energia = minf(energia + quanto, ENERGIA_MAX)
	cambiato.emit()


func cambia_arma() -> void:
	var mie := armi_portate()
	arma = mie[(mie.find(arma) + 1) % mie.size()]
	cambiato.emit()


## Impugna subito una delle armi portate (sui telefoni si toccano).
func prendi_arma(nome: String) -> void:
	if porta(nome) and arma != nome:
		arma = nome
		cambiato.emit()


## L'ha trovata? (può averla messa via: per sapere se ce l'ha con sé c'è `porta`)
func possiede(nome: String) -> bool:
	return nome in armi_possedute


func porta(nome: String) -> bool:
	return possiede(nome) and not nome in messe_via


## Quelle che Nives ha con sé, al massimo quattro. La Torcia è a parte.
func armi_portate() -> Array:
	return armi_fra_cui_scegliere().filter(porta)


func armi_fra_cui_scegliere() -> Array:
	return ARMI.filter(func(a): return possiede(a) and a != ARMA_FISSA)


## Le armi che non si mettono via: la Torcia mai, quella di un bioma finché si è nei suoi tre livelli.
func serve_qui(nome: String) -> bool:
	return nome == ARMA_FISSA or ARMI_DI_BIOMA.get(nome, "?") == livello_corrente.get_file().left(9)


func metti_via(nome: String) -> void:
	if serve_qui(nome) or not porta(nome) or armi_portate().size() <= 1:
		return
	messe_via.append(nome)
	if arma == nome:
		arma = armi_portate()[0]
	cambiato.emit()


func riprendi_arma(nome: String) -> void:
	messe_via.erase(nome)
	cambiato.emit()


## La scelta che Nives deve fare prima di proseguire: "arsenale" (ricomporlo tutto), "metti_via" (ha appena trovato
## un'arma di troppo) o "" se non deve scegliere. Le schermate sono in menu.gd, le apre gioco.gd.
func scelta_armi() -> String:
	if arsenale_da_rifare:
		return "arsenale"
	return "metti_via" if armi_portate().size() > ARMI_MAX else ""


## All'inizio di ogni livello: quanti segreti ci sono e quali armi si possono assemblare da qui in poi.
## Ripartendo nello stesso livello (dopo una partita finita) i segreti già scoperti restano contati.
func inizia_livello(id: String, totali: int, armi_nuove: Array) -> void:
	if id != livello_corrente:
		livello_corrente = id
		segreti_livello = {}
		presi_livello = {}
		# chi ricomincia può arrivare in un bioma con la sua arma messa via: lì serve, quindi la riprende
		for a in messe_via.duplicate():
			if serve_qui(a):
				messe_via.erase(a)
	segreti_totali = totali
	for a in armi_nuove:
		if not possiede(a) and not a in armi_da_assemblare:
			armi_da_assemblare.append(a)
			pezzi[a] = pezzi.get(a, 0)
	cambiato.emit()


## Un segreto scoperto: se manca ancora un pezzo di un'arma da assemblare, il segreto dà quel pezzo
## (così chi li ha persi li recupera nei livelli dopo, rinunciando ai potenziamenti);
## altrimenti dà il premio suo. Ritorna {} se il segreto era già stato contato.
## `sempre_premio`: questo segreto non dà pezzi d'arma.
func scopri_segreto(id: String, premio: String, sempre_premio := false) -> Dictionary:
	if segreti_livello.has(id):
		return {}
	segreti_livello[id] = true
	segreti_trovati += 1
	punti(1500)
	for a in ([] if sempre_premio else armi_da_assemblare):
		pezzi[a] = pezzi.get(a, 0) + 1
		var tot: int = PEZZI_ARMI[a]
		var completa: bool = pezzi[a] >= tot
		if completa:
			armi_da_assemblare.erase(a)
			armi_possedute.append(a)
			if a != ARMA_FISSA:
				arma = a
		cambiato.emit()
		da_salvare.emit()
		return {"tipo": "pezzo", "arma": a, "n": mini(pezzi[a], tot), "di": tot, "completa": completa}
	cambiato.emit()
	da_salvare.emit()
	return {"tipo": "premio", "premio": premio}


## Ritorna l'arma che ha ricevuto il potenziamento. Di solito cresce solo l'arma in mano, altrimenti la si impugna;
## La Torcia cresce sempre e non si impugna. `certo`: cresce comunque. `almeno`: arriva come minimo a quel livello.
func potenzia(nome: String, certo := false, almeno := 0) -> String:
	if not porta(nome):
		nome = arma  # cassa di un'arma che Nives non ha con sé: potenzia quella in mano
	if arma == nome or certo or nome == ARMA_FISSA:
		livelli_armi[nome] = mini(maxi(livelli_armi[nome] + 1, almeno), livello_massimo(nome))
	if nome != ARMA_FISSA:
		arma = nome
	cambiato.emit()
	return nome


## Chi ricomincia e trova un potenziamento per un'arma già al massimo riceve energia e punti al suo posto.
func sprecato(tipo: String) -> bool:
	if ripartenza == 0 or not livelli_armi.has(tipo):
		return false
	var a := tipo if porta(tipo) else arma
	return livelli_armi[a] >= livello_massimo(a)


## Il livello che un'arma ha davvero qui: vale quello raggiunto, tranne la Rosa (vedi LIVELLI_ROSA).
func livello_arma(nome: String) -> int:
	var l: int = livelli_armi[nome]
	if nome == "rosa":
		return mini(l, LIVELLI_ROSA - 1) if nel_primo_bioma() and ripartenza == 0 else maxi(l, 3)
	return l


static func livello_massimo(nome: String) -> int:
	return LIVELLI_ROSA if nome == "rosa" else LIVELLI_ALTRE


func nel_primo_bioma() -> bool:
	return livello_corrente.get_file() in PRIMO_BIOMA


func usa_lampo() -> bool:
	if lampi <= 0:
		return false
	lampi -= 1
	cambiato.emit()
	return true


## Divide fra mostri e tempo i punti della tappa che comincia. `mostri`: i punti di base dei mostri comuni.
func ripartisci_punti(mostri: int, tappa: String) -> void:
	var base := float(mostri + PUNTI_BOSS.get(tappa, 20000))
	var avanzato := TEMPO_LIMITE - TEMPO_DI_RIFERIMENTO
	var totale := base + PUNTI_AL_SECONDO_PRIMA * avanzato
	valore_mostri = totale * QUOTA_MOSTRI / base
	bonus_massimo = totale * (1.0 - QUOTA_MOSTRI) * TEMPO_LIMITE / avanzato


## I punti di un mostro o di un boss in questa tappa, a partire da quelli di base.
func vale(base: int) -> int:
	return roundi(base * valore_mostri / 10.0) * 10


## Quanto vale il tempo avanzato, se la tappa finisse adesso.
func bonus_tempo() -> int:
	return roundi(bonus_massimo * clampf(tempo / tempo_limite(), 0.0, 1.0) / 10.0) * 10


func vinci() -> void:
	punti(bonus_tempo())
	stato = Stato.VINTO
	livello_superato.emit()
	cambiato.emit()
