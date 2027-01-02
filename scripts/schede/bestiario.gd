extends RefCounted
## I mostri dell'Enciclopedia del menu. Qui stanno solo testi, ritratto e stage in cui un mostro
## compare per la prima volta; l'energia si legge dagli script dei mostri, così non si copia a mano.
##
## Una voce: id, nome, stage (posizione nella sequenza di gioco.gd: 4 per bioma), script e specie, ritratto
## (striscia, fotogrammi, fotogrammi al secondo), storia, come si comporta ("fa") e come si batte. Facoltativi:
##   boss       1 = boss di fine livello, 2 = mega boss
##   pezzi      ritratto composto: [immagine, posizione, specchiata, fotogrammi della striscia]
## L'arma migliore non sta qui: la dice DatiArmi.contro(id).
## ESEMPLARI dice quanti ce ne sono in ogni stage: la scheda si completa uccidendoli tutti (Francesco).

const BIOMI := ["Mare prosciugato", "Montagna", "Grotta", "Deserto di vetro", "Città riemersa"]
const STAGE_PER_BIOMA := 4

const M := "res://scripts/mostro.gd"
const PORTO := "res://scripts/creatura_porto.gd"
const TEMPESTA := "res://scripts/creatura3.gd"
const MONTE := "res://scripts/montagna/creatura_montagna.gd"
const MONTE2 := "res://scripts/creatura_monte2.gd"
const CRESTA := "res://scripts/b3_creatura.gd"
const GROTTA := "res://scripts/grotta/creatura_grotta.gd"
const BOSCO := "res://scripts/grotta2/creatura_bosco.gd"
const CRISTALLI := "res://scripts/c3_creatura.gd"
const DESERTO := "res://scripts/deserto/creatura_deserto.gd"
const FULMINI := "res://scripts/vetro2/creatura_folgoriti.gd"
const VENTO := "res://scripts/deserto3/creatura_vento.gd"
const CITTA := "res://scripts/citta/creatura_citta.gd"
const CONDOTTE := "res://scripts/condotte/creatura_condotte.gd"
const CANTIERE := "res://scripts/citta3/creatura_cantiere.gd"

const VOCI := [
	# --- Mare prosciugato ---
	{"id": "scarabeo", "nome": "Scarabeo di sale", "stage": 0, "script": M, "ritratto": ["a_1_salina/mostri/scarabeo/camminata.png", 6, 10],
		"storia": "I minatori lo tenevano in tasca come portafortuna. Poi il mare se ne andò e lui, che mangia sale, ebbe un intero fondale da finire. Non ha più smesso di crescere.",
		"fa": "Va avanti e indietro. Appena lo colpisci si chiude nel guscio, e chiuso para quasi tutto.",
		"batte": "Travolgilo a sfera o usa un colpo a terra: si ribalta e resta scoperto. Il guscio cede anche dopo cinque colpi."},
	{"id": "falena", "nome": "Falena lanterna", "stage": 0, "script": M, "ritratto": ["a_1_salina/mostri/falena/volo.png", 6, 12],
		"storia": "Quando il faro si spense, le falene si divisero la sua luce. Era fatta per riempire l'orizzonte: per farcela stare sono dovute crescere.",
		"fa": "Vola piano intorno al suo posto. Se ti avvicini si lancia in picchiata. La luce della Torcia la attira.",
		"batte": "Quando muore scoppia e ferisce le creature vicine: con la Torcia puoi guidarla addosso a un altro mostro."},
	{"id": "cannoniere", "nome": "Cristallo cannoniere", "stage": 0, "script": M, "ritratto": ["a_1_salina/mostri/cannoniere/attesa.png", 4, 6],
		"storia": "Cresce dove una nave è affondata coi cannoni carichi. Il sale ha imparato a sparare al posto loro.",
		"fa": "Non si muove. Prende la mira un attimo, poi spara tre cristalli verso di te.",
		"batte": "Fra una raffica e l'altra passano due secondi: è il momento di uscire dal riparo e colpirlo."},
	{"id": "verme", "nome": "Verme delle dune", "stage": 0, "script": M, "ritratto": ["a_1_salina/mostri/verme/morso.png", 5, 6],
		"storia": "Scavava il fondale quando era fango, ed era lungo un dito. La sabbia pesa di più: per spostarla si è dovuto allungare, un'onda dopo l'altra.",
		"fa": "Sta sotto la sabbia e segue i tuoi passi. La sabbia si gonfia, poi lui esce e morde.",
		"batte": "Si ferisce solo quando è fuori. Se ti fermi si ferma anche il rigonfiamento: spostati all'ultimo e spara."},
	{"id": "rondine", "nome": "Rondine di polvere", "stage": 0, "script": M, "ritratto": ["a_1_salina/mostri/rondine/volo.png", 6, 12],
		"storia": "Ogni autunno questi uccelli cercano ancora il mare. Sono fatti della polvere che ne è rimasta.",
		"fa": "Arriva in stormo da un lato dello schermo, scende in picchiata una volta sola e se ne va.",
		"batte": "Basta un colpo. Contro lo stormo servono tiri larghi, oppure ti abbassi e lo lasci passare."},
	{"id": "corazza", "nome": "Corazza vuota", "stage": 0, "script": M, "ritratto": ["a_1_salina/mostri/corazza/camminata.png", 8, 6],
		"storia": "L'armatura di un guardiano del porto. Dentro non c'è più nessuno, ma il turno non è mai finito.",
		"fa": "Lo scudo para i colpi davanti; battuto a terra, manda un'onda di sale. Senza scudo è più svelta e lancia dardi.",
		"batte": "Una mina vicina o un colpo a terra le strappano lo scudo. Lo scudo respinge chi gli rotola contro, senza fargli male: per passare oltre, scavalcala."},
	{"id": "sentinella", "nome": "La Sentinella di Sale", "stage": 0, "boss": 1, "script": M, "specie": "corazza", "vita": 100, "ritratto": ["a_1_salina/mostri/sentinella/camminata.png", 8, 6],
		"storia": "Doveva impedire a chiunque di salire al faro. Il sale l'ha fatta crescere, un anno dopo l'altro.",
		"fa": "Una Corazza gigante. Il colpo di scudo manda un'onda da saltare. A metà energia chiama due scarabei.",
		"batte": "Strappale lo scudo con una mina o un colpo a terra, poi colpiscila: dopo qualche secondo lo ricompone col sale."},
	{"id": "tessitore", "nome": "Tessitore", "stage": 1, "script": PORTO, "ritratto": ["a_2_porto/tessitore/appeso.png", 4, 6],
		"storia": "Riparava le reti dei pescatori in cambio di avanzi. Sparite le reti, fila il sale: un filo più pesante, che vuole zampe più grandi.",
		"fa": "Ragno appeso a un filo. Quando passi sotto cala di colpo, morde e risale piano.",
		"batte": "Si può colpire sempre: sparagli da lontano, o mentre risale."},
	{"id": "geode", "nome": "Geode", "stage": 1, "script": PORTO, "ritratto": ["a_2_porto/geode/aperta.png", 2, 6],
		"storia": "I marinai li usavano per zavorra. Le stive si sono svuotate, loro hanno messo le zampe.",
		"fa": "Sembra un sasso di sale. Se ti avvicini si apre e spara un ventaglio di cristalli.",
		"batte": "Chiuso para quasi tutto: colpiscilo quando si apre. Una mina o un colpo a terra lo spaccano anche chiuso."},
	{"id": "scolopendra", "nome": "La Scolopendra di Quarzo", "stage": 1, "boss": 1, "script": "res://scripts/scolopendra.gd",
		"pezzi": [["a_2_porto/scolopendra/coda.png", Vector2(92, 12), false, 1], ["a_2_porto/scolopendra/segmento.png", Vector2(66, 6), false, 4], ["a_2_porto/scolopendra/segmento.png", Vector2(42, -4), false, 4],
			["a_2_porto/scolopendra/segmento.png", Vector2(17, -10), false, 4], ["a_2_porto/scolopendra/segmento.png", Vector2(-8, -8), false, 4], ["a_2_porto/scolopendra/segmento.png", Vector2(-32, 0), false, 4], ["a_2_porto/scolopendra/testa_aperta.png", Vector2(-58, 6), false, 1]],
		"storia": "Puliva gli scafi dai crostacei e stava in una mano. Finiti gli scafi ha cominciato a mangiare il quarzo, e ogni boccone le è rimasto addosso.",
		"fa": "Nuota sotto la crosta di sale. Salta fuori ad arco, corre rasoterra e sputa cristalli.",
		"batte": "Le placche parano: mira alla testa quando apre le mandibole, dopo la corsa contro il muro o mentre sputa. A sfera le passi attraverso."},
	{"id": "velaio", "nome": "Velaio", "stage": 2, "script": TEMPESTA, "ritratto": ["a_3_tempesta/mostri/velaio/camminata.png", 6, 10],
		"storia": "Abita sotto un brandello di vela maestra. Più il vento è forte, più si crede ancora una nave.",
		"fa": "Granchio con un pezzo di vela. Con la calma cammina; con la bufera apre la vela e corre col vento.",
		"batte": "Affrontalo quando il vento cala. Durante la bufera saltalo, oppure sparagli da lontano."},
	{"id": "razza", "nome": "Razza di sabbia", "stage": 2, "script": TEMPESTA, "ritratto": ["a_3_tempesta/mostri/razza/volo.png", 6, 10],
		"storia": "Il mare se n'è andato e lei non si è fermata: ha imparato a nuotare nell'aria sporca di sabbia.",
		"fa": "Plana intorno al suo posto e scende in picchiata quando sei vicina. Con la bufera attacca più spesso.",
		"batte": "Ha poca energia: colpiscila mentre ondeggia, prima che scenda."},
	{"id": "medusa", "nome": "Medusa di polvere", "stage": 2, "script": TEMPESTA, "ritratto": ["a_3_tempesta/mostri/medusa/deriva.png", 6, 8],
		"storia": "Una bolla di polvere tenuta insieme dalla corrente elettrica della tempesta. Non sa dove sta andando.",
		"fa": "Va alla deriva col vento. Toccata o colpita, scoppia e ferisce chi è vicino.",
		"batte": "Falla scoppiare da lontano, meglio se accanto ad altri mostri: lo scoppio ferisce anche loro."},
	{"id": "manta", "nome": "La Manta della tempesta", "stage": 2, "boss": 1, "script": "res://scripts/manta.gd",
		"pezzi": [["a_3_tempesta/mostri/manta/ala_dietro.png", Vector2(27, -44), false, 1], ["a_3_tempesta/mostri/manta/coda.png", Vector2(98, -8), false, 1], ["a_3_tempesta/mostri/manta/corpo.png", Vector2(0, 0), false, 1], ["a_3_tempesta/mostri/manta/occhio.png", Vector2(-37, -4), false, 1],
			["a_3_tempesta/mostri/manta/branchie.png", Vector2(-4, 12), false, 4], ["a_3_tempesta/mostri/manta/ala.png", Vector2(18, -43), false, 1]],
		"storia": "I naufraghi raccontavano di un'ombra che teneva unita la tempesta. Avevano ragione.",
		"fa": "Attraversa l'arena a mezz'altezza, lascia cadere meduse e batte le ali per spingerti via.",
		"batte": "Colpisci le branchie luminose sotto il ventre: si aprono con le meduse e col battito d'ali. Quando passa radente mettiti a sfera."},
	{"id": "paguro", "nome": "Il Paguro della Lente", "stage": 3, "boss": 2, "script": "res://scripts/paguro.gd", "ritratto": ["a_4_faro/paguro/f1_attesa.png", 4, 6],
		"storia": "Un paguro cresce quanto il guscio che trova. Lui trovò la lanterna del faro, e da quella notte la luce non è più uscita.",
		"fa": "Porta sul guscio la lente del faro. Carica, spara mortai di cristallo, colpisce con l'ancora e, alla fine, col raggio della lente.",
		"batte": "La lente si ferisce quando è scoperta. Nella seconda fase colpisci il braccio piantato, nella terza riparati dietro i pilastri. Quando cade, chiudi con una mina o un colpo a terra sulla lente."},
	# --- Montagna ---
	{"id": "ariete", "nome": "Ariete di sale", "stage": 4, "script": MONTE, "ritratto": ["b_1_montagna/nemici/ariete/cammina.png", 6, 9],
		"storia": "Lecca il sale dalle rocce da così tanto tempo che ormai ne è fatto. Difende il sentiero come un pascolo.",
		"fa": "Se ti vede alla sua altezza raspa il terreno e carica, anche in salita. Si ferma sull'orlo dei baratri.",
		"batte": "Saltalo e lascia che sbatta contro una parete: resta stordito e i colpi valgono il doppio."},
	{"id": "riccio", "nome": "Riccio di pietra", "stage": 4, "script": MONTE, "ritratto": ["b_1_montagna/nemici/riccio/cammina.png", 6, 9],
		"storia": "Ha imparato a rotolare guardando le frane. I pastori dicevano che ogni valanga comincia da un riccio.",
		"fa": "Vicino a te si chiude a palla e para i colpi. Su un pendio rotola a valle sempre più veloce.",
		"batte": "Passagli attraverso a sfera. In piano si riapre stordito; una mina o un colpo a terra lo spaccano anche chiuso."},
	{"id": "gracchio", "nome": "Gracchio dei sassi", "stage": 4, "script": MONTE, "ritratto": ["b_1_montagna/nemici/gracchio/volo_sasso.png", 6, 10],
		"storia": "Lasciava cadere le conchiglie sui sassi per aprirle. Senza conchiglie, lascia cadere i sassi.",
		"fa": "Vola con un sasso fra le zampe e te lo lascia cadere addosso. Poi attacca in picchiata.",
		"batte": "Guarda l'ombra a terra per schivare il sasso, poi sparagli quando scende."},
	{"id": "testuggine", "nome": "La Testuggine della Frana", "stage": 4, "boss": 1, "script": "res://scripts/montagna/testuggine.gd", "ritratto": ["b_1_montagna/testuggine/attesa.png", 1, 1],
		"storia": "Dormiva quando la montagna le è franata addosso. Si è svegliata con mezzo versante sul guscio.",
		"fa": "Sta in cima alla lastra: fa rotolare massi, sputa ghiaia e scende rotolando chiusa nel guscio.",
		"batte": "Quando rotola, riparati sul cornicione a sinistra: sbatte, si ribalta e mostra il cuore di cristallo, dove il danno è triplo."},
	{"id": "manutentore", "nome": "Manutentore", "stage": 5, "script": MONTE2, "ritratto": ["b_2_monte/manutentore/scorre.png", 6, 8],
		"storia": "L'ultimo ordine ricevuto dice: tenere libera la linea. Nessuno gli ha spiegato che la linea è chiusa.",
		"fa": "Drone appeso a una fune. Quando gli passi sotto accende l'occhio e lascia cadere un bullone rovente.",
		"batte": "Il segno a terra dice dove cadrà il bullone. Si può colpire sempre."},
	{"id": "rocchetto", "nome": "Rocchetto", "stage": 5, "script": MONTE2, "ritratto": ["b_2_monte/rocchetto/cammina.png", 6, 9],
		"storia": "Un tamburo che tirava le cabine su per la montagna. Ha strappato il cavo e adesso lo porta a spasso.",
		"fa": "Tamburo d'argano che cammina. Accende la lampada, poi frusta il cavo rasoterra.",
		"batte": "Salta il cavo e colpisci mentre frusta. Mentre carica para i colpi davanti: prendilo alle spalle."},
	{"id": "cabina_madre", "nome": "La Cabina Madre", "stage": 5, "boss": 1, "script": "res://scripts/cabina_madre.gd", "ritratto": ["b_2_monte/cabina_madre/corsa.png", 4, 6],
		"storia": "Portava su gli operai e giù il sale. I cristalli cresciuti nel motore l'hanno rimessa in servizio.",
		"fa": "Corre sulle funi, lascia cadere benne e bulloni roventi, poi si abbassa e spazza l'arena con le braccia.",
		"batte": "Colpisci il nucleo quando apre le porte, dopo la benna e dopo il pendolo. Il pendolo si evita a sfera; la Torcia sui finestrini la abbaglia."},
	{"id": "slittone", "nome": "Slittone", "stage": 6, "script": CRESTA, "ritratto": ["b_3_cresta/mostri/slittone/camminata.png", 6, 12],
		"storia": "Parente di montagna dello scarabeo, cresciuto con lo stesso sale. Ha scoperto che scendere costa molta meno fatica che camminare.",
		"fa": "In piano cammina. Su un pendio ritira le zampe e scivola a testa bassa: intanto il guscio para i colpi.",
		"batte": "Salta e colpiscilo quando si ferma in fondo, oppure travolgilo a sfera."},
	{"id": "mantice", "nome": "Mantice", "stage": 6, "script": CRESTA, "ritratto": ["b_3_cresta/mostri/mantice/attesa.png", 6, 6],
		"storia": "Nelle fucine di cresta ravvivava il fuoco. Il fuoco è spento, il fiato gli è rimasto freddo.",
		"fa": "Rospo delle cornici: gonfia il sacco e soffia un vento gelato che ti spinge giù. Il soffio non ferisce.",
		"batte": "Colpiscilo mentre si gonfia, e non restare vicino all'orlo."},
	{"id": "pendente", "nome": "Pendente", "stage": 6, "script": CRESTA, "ritratto": ["b_3_cresta/mostri/pendente/cammina.png", 6, 8],
		"storia": "Nasce goccia a goccia sotto le cornici. Impiega anni a crescere e un istante a cadere.",
		"fa": "Sembra un ghiacciolo. Quando gli passi sotto trema, cade di punta e quel che resta ti striscia incontro.",
		"batte": "Fallo cadere passando in fretta, poi finiscilo a terra: ha pochissima energia."},
	{"id": "salamandra", "nome": "La Salamandra di Brina", "stage": 6, "boss": 1, "script": "res://scripts/b3_salamandra.gd", "ritratto": ["b_3_cresta/salamandra/cammina.png", 6, 8],
		"storia": "Le salamandre del fuoco scesero a valle. Lei restò sulla cresta, e la brina la coprì.",
		"fa": "Soffia gelo davanti a sé, batte la coda facendo cadere blocchi di sale e sputa schegge dalla parete.",
		"batte": "Il punto debole è il sacco sotto la gola: si accende quando prende fiato e quando sputa. Tieniti fuori dal soffio e spara."},
	{"id": "gipeto", "nome": "Il Gipeto delle Frane", "stage": 7, "boss": 2, "script": "res://scripts/gipeto.gd", "ritratto": ["b_4_gipeto/gipeto/f1_attesa.png", 6, 6],
		"storia": "Fa il nido con le frane. Le penne d'ardesia vengono dai tetti di un paese che non c'è più.",
		"fa": "Fa rotolare massi dal nido, scende in picchiata, lancia penne di pietra e, con l'ala rotta, martella il pavimento col becco.",
		"batte": "Colpisci il cristallo nel petto quando grida o resta piantato col becco. Contro la raffica resisti a sfera. Alla fine, quando è sfinito, travolgilo a sfera."},
	# --- Grotta ---
	{"id": "nottola", "nome": "Nottola di quarzo", "stage": 8, "script": GROTTA, "ritratto": ["c_1_grotta/nemici/nottola/vola.png", 6, 12],
		"storia": "Le sue ali di quarzo suonano se le sfiori. Per questo dorme ferma e odia i rumori.",
		"fa": "Dorme appesa alla volta. Un rumore o i tuoi passi la svegliano: apre gli occhi e scende in picchiata.",
		"batte": "Due colpi bastano. Se non spari puoi passare senza svegliarla; se ti perde torna ad appendersi."},
	{"id": "grillo", "nome": "Grillo cieco", "stage": 8, "script": GROTTA, "ritratto": ["c_1_grotta/nemici/grillo/cammina.png", 6, 10],
		"storia": "Al buio nessuno vede quanto sei grande, e lui ha continuato a crescere. Ha perso gli occhi, ma sente cadere un granello di sabbia.",
		"fa": "Non vede: salta verso l'ultimo rumore, che sia uno sparo, una mina o un cristallo.",
		"batte": "Passa in silenzio, oppure attiralo altrove con una mina e colpiscilo da un'altra parte."},
	{"id": "chiocciola", "nome": "Chiocciola lucerna", "stage": 8, "script": GROTTA, "ritratto": ["c_1_grotta/nemici/chiocciola/cammina.png", 6, 8],
		"storia": "I minatori la seguivano per ritrovare l'uscita. Il suo guscio aggiunge un giro ogni anno, e da quando sono andati via ne ha aggiunti parecchi.",
		"fa": "Fa luce anche nel buio e sputa scintille. Colpita, si chiude nel guscio e brilla di più.",
		"batte": "Chiusa para quasi tutti i colpi: aspetta che si riapra. Finché è viva, la sua luce ti è utile."},
	{"id": "opilione", "nome": "L'Opilione delle Volte", "stage": 8, "boss": 1, "script": "res://scripts/grotta/opilione.gd",
		"pezzi": [["c_1_grotta/opilione/lancia_scura.png", Vector2(-58, 22), false, 1], ["c_1_grotta/opilione/lancia_scura.png", Vector2(58, 22), true, 1], ["c_1_grotta/opilione/tibia_scura.png", Vector2(-44, -18), false, 1], ["c_1_grotta/opilione/tibia_scura.png", Vector2(44, -18), true, 1],
			["c_1_grotta/opilione/corpo.png", Vector2(0, 0), false, 1], ["c_1_grotta/opilione/gemma_accesa.png", Vector2(2, 24), false, 1]],
		"storia": "A ogni crollo la volta si alzava, e lui allungava le zampe per toccarla ancora. Non sopporta che qualcuno cammini di sotto.",
		"fa": "Cammina sulla volta a testa in giù, pianta le zampe come lance, fa cadere stalattiti e attraversa la sala.",
		"batte": "Schiva gli sbuffi di polvere. Quando le zampe restano piantate, colpisci da sotto il cristallo sul ventre."},
	{"id": "vescia", "nome": "Vescia", "stage": 9, "script": BOSCO, "ritratto": ["c_2_bosco/vescia/cammina.png", 6, 8],
		"storia": "Un fungo che ha perso la pazienza di aspettare il vento per spargere le spore.",
		"fa": "Fungo che passeggia. Colpita si gonfia per quasi un secondo e scoppia, lasciando una nube di spore.",
		"batte": "Colpiscila e allontanati: lo scoppio ferisce gli altri mostri e rompe la roccia incrinata."},
	{"id": "larva", "nome": "Larva dei fili", "stage": 9, "script": BOSCO, "ritratto": ["c_2_bosco/larva/riposo.png", 6, 6],
		"storia": "Nessuno ha mai visto che cosa diventa da grande. Forse aspetta che il bosco torni a crescere.",
		"fa": "Appesa alla volta, cala fili appiccicosi: in piedi resti impigliata e dopo un attimo ti ferisce.",
		"batte": "Passa sotto i fili a sfera o accovacciata, oppure colpiscila dal basso."},
	{"id": "agarico", "nome": "L'Agarico Vecchio", "stage": 9, "boss": 1, "script": "res://scripts/grotta2/agarico.gd", "ritratto": ["c_2_bosco/agarico/cammina.png", 6, 7],
		"storia": "Il più vecchio del Bosco Pallido. Tutti i funghi intorno sono figli suoi, e lui li conta ogni giorno.",
		"fa": "Soffia nubi di spore, batte il cappello a terra e fa piovere semi.",
		"batte": "Mira alle lamelle quando solleva il cappello: dopo il soffio resta ad ansimare. Una vescia che gli scoppia addosso lo fa tossire."},
	{"id": "lepisma", "nome": "Lepisma", "stage": 10, "script": CRISTALLI, "ritratto": ["c_3_geode/mostri/lepisma/corsa.png", 6, 14],
		"storia": "Viveva fra le pagine dei registri della miniera, sottile come un foglio. Mangiate quelle è passata ai cristalli, che nutrono molto di più.",
		"fa": "Corre su pavimenti, pareti e volte. Quando ti vede inarca il dorso a specchio e rimanda i colpi.",
		"batte": "Sparale mentre corre. Una mina o un colpo a terra la rovesciano: sul dorso prende danno doppio."},
	{"id": "campana", "nome": "Campana", "stage": 10, "script": CRISTALLI, "ritratto": ["c_3_geode/mostri/campana/attesa.png", 6, 6],
		"storia": "Segnava il cambio di turno nella miniera. Suona ancora, per operai che non arrivano.",
		"fa": "Appesa alla volta, oscilla e suona: manda un'onda ad anello e fa risuonare i cristalli vicini.",
		"batte": "Colpiscila prima che oscilli, e allontanati: distrutta, suona un'ultima volta."},
	{"id": "cervo", "nome": "Il Cervo Volante di Quarzo", "stage": 10, "boss": 1, "script": "res://scripts/c3_cervo.gd", "ritratto": ["c_3_geode/cervo/cammina.png", 6, 8],
		"storia": "Due cervi volanti si contendevano il Geode, e a ogni scontro crescevano un po'. Lui è quello che ha vinto, e non ha smesso di caricare.",
		"fa": "Carica da una parete all'altra, lancia ventagli di cristalli e si lascia cadere dall'alto.",
		"batte": "Salta la carica: le mandibole si incastrano nella parete e le ali si aprono. Colpisci da dietro il geode sul dorso."},
	{"id": "talpa", "nome": "La Talpa della Stella", "stage": 11, "boss": 2, "script": "res://scripts/talpa.gd", "ritratto": ["c_4_talpa/talpa/f1_annusa.png", 6, 6],
		"storia": "Scavava cercando la stella che sentiva cantare, e cresceva insieme alla grotta. La stella era la sua, sulla punta del muso.",
		"fa": "Cieca, ti insegue sotto il pavimento, poi balza dove sente rumore e alla fine carica da una parete all'altra.",
		"batte": "Colpisci la stella sul muso quando è scoperta. Una mina sul cumulo la stana; al buio, un cristallo che suona la inganna. Sfinita, travolgila a sfera."},
	# --- Deserto di vetro ---
	{"id": "stercorario", "nome": "Stercorario", "stage": 12, "script": DESERTO, "ritratto": ["d_1_deserto/nemici/stercorario/cammina.png", 4, 10],
		"storia": "Fa rotolare la sabbia finché il fulmine non la fonde. Ogni estate la sfera è più grande, e lui cresce quanto basta per spingerla.",
		"fa": "Spinge una sfera di vetro che gli fa da scudo e respinge chi gli rotola contro. Quando ti vede si impunta e te la calcia contro.",
		"batte": "Colpiscilo da dietro o dall'alto. Senza sfera è indifeso; mine e colpi a terra la spaccano."},
	{"id": "locusta", "nome": "Locusta di vetro", "stage": 12, "script": DESERTO, "ritratto": ["d_1_deserto/nemici/locusta/ferma.png", 4, 6],
		"storia": "Lo sciame passò sul deserto la notte in cui la sabbia fuse. Il vetro le colò addosso a strati: là dentro la locusta è ancora piccola.",
		"fa": "Sta ferma, si raccoglie e ti salta addosso. Durante le raffiche si lascia portare dal vento.",
		"batte": "Quando si raccoglie sta per saltare: spostati e colpiscila all'atterraggio."},
	{"id": "geco", "nome": "Geco specchio", "stage": 12, "script": DESERTO, "ritratto": ["d_1_deserto/nemici/geco/cammina.png", 6, 10],
		"storia": "Si è guardato in una lastra così a lungo che la lastra ha cominciato a somigliare a lui.",
		"fa": "Immobile, si confonde col vetro. Vicino a te si illumina, apre la bocca e colpisce con la lingua.",
		"batte": "Mettiti a sfera quando apre la bocca: la lingua rimbalza e lui resta stordito."},
	{"id": "formicaleone", "nome": "Il Formicaleone", "stage": 12, "boss": 1, "script": "res://scripts/deserto/formicaleone.gd", "ritratto": ["d_1_deserto/formicaleone/formicaleone/lancia.png", 5, 8],
		"storia": "Aveva scavato una trappola per le formiche. Finite le formiche ci è caduto dentro di tutto, e lui è cresciuto insieme alla trappola.",
		"fa": "Ti trascina verso il centro del suo imbuto, lancia zolle di sabbia e scatta fuori con le mandibole aperte.",
		"batte": "Salta lo scatto: resta disteso, la sabbia si ferma e la sacca d'ambra dietro la testa è scoperta."},
	{"id": "istrice", "nome": "Istrice", "stage": 13, "script": FULMINI, "ritratto": ["d_2_fulmini/istrice/cammina.png", 6, 9],
		"storia": "Sulla sua schiena le folgoriti crescono come spighe. Quando pungono troppo, se ne libera.",
		"fa": "Accende gli aculei e ne scaglia tre ad arco: uno corto, uno su di te, uno lungo.",
		"batte": "Dopo il lancio resta senza aculei per un po': avvicinati allora."},
	{"id": "lucciola", "nome": "Lucciola", "stage": 13, "script": FULMINI, "ritratto": ["d_2_fulmini/lucciola/vola.png", 6, 12],
		"storia": "Una sola non fa luce. Le coppie si scelgono da giovani e non si lasciano più.",
		"fa": "Vola in coppia: a intervalli le due lucciole tendono fra loro un arco elettrico.",
		"batte": "Abbattine una e l'arco si spegne. Altrimenti passa quando non c'è corrente."},
	{"id": "tarantola", "nome": "Tarantola", "stage": 13, "script": FULMINI, "ritratto": ["d_2_fulmini/tarantola/corre.png", 6, 12],
		"storia": "Il fulmine scava tubi di vetro nella sabbia. Lei arriva per prima e ci mette un coperchio.",
		"fa": "Aspetta chiusa nel suo tubo. Quando sei vicina alza il coperchio, balza fuori e ti insegue.",
		"batte": "Nel tubo para quasi tutto. Il coperchio che si alza ti avvisa: indietreggia sparando. Una mina rompe il tubo."},
	{"id": "scorpione", "nome": "Lo Scorpione Parafulmine", "stage": 13, "boss": 1, "script": "res://scripts/vetro2/scorpione.gd", "ritratto": ["d_2_fulmini/scorpione/cammina.png", 4, 8],
		"storia": "Prima di lui i fulmini cadevano dove volevano. Adesso cadono sulla sua coda, e ognuno gli lascia addosso un anello di vetro in più.",
		"fa": "Pianta il pungiglione, richiama i fulmini con la coda, manda scintille a terra e carica con le pinze.",
		"batte": "Colpisci il bulbo quando il pungiglione resta nella sabbia. Se colpisci la cima degli alberi mentre si carica, gli rubi il fulmine."},
	{"id": "libellula", "nome": "Libellula", "stage": 14, "script": VENTO, "ritratto": ["d_3_cattedrale/mostri/libellula/ferma.png", 6, 18],
		"storia": "Segue le correnti della Cattedrale come se fossero un fiume. In un vento che regge tutto, le ali hanno potuto crescere quanto volevano.",
		"fa": "Sale sopra di te, si ferma un attimo e scende in picchiata dritta dove ti trovavi.",
		"batte": "In picchiata non cambia direzione: spostati appena si ferma e colpiscila quando risale."},
	{"id": "rotolacampo", "nome": "Rotolacampo", "stage": 14, "script": VENTO, "ritratto": ["d_3_cattedrale/mostri/rotolacampo/rotola.png", 6, 12],
		"storia": "Nessuna radice, nessuna meta. Raccoglie schegge per strada finché non ne può più.",
		"fa": "Rotola col vento verso di te. Vicino si ferma, drizza le spine e scoppia in schegge.",
		"batte": "Abbattilo prima che drizzi le spine: si sbriciola senza fare danno."},
	{"id": "mantide", "nome": "La Mantide di Vetro", "stage": 14, "boss": 1, "script": "res://scripts/deserto3/mantide.gd", "ritratto": ["d_3_cattedrale/mantide/cammina.png", 8, 12],
		"storia": "È cresciuta quanto la navata, e sta là in fondo con le lame giunte. Chi la crede in preghiera non torna a raccontarlo.",
		"fa": "Fendenti da vicino, lame di vento da lontano, raffiche che ti spingono via.",
		"batte": "Il cuore arancio nel petto si vede solo ad ali aperte. Le lame basse si saltano, sotto le alte ci si accovaccia."},
	{"id": "vipera", "nome": "La Vipera Cornuta", "stage": 15, "boss": 2, "script": "res://scripts/vipera.gd", "ritratto": ["d_4_vipera/vipera/f1_striscia.png", 6, 9],
		"storia": "Ogni muta le lascia addosso uno strato di vetro. L'ultima l'ha resa più grande della sua duna.",
		"fa": "Scatta sul segno a terra, soffia dalla colonna e infine, incandescente, sputa vetro fuso.",
		"batte": "Mira alla gola quando apre la bocca: dopo uno scatto a vuoto le zanne restano piantate. Dal soffio riparati dietro le onde di vetro. Alla fine travolgi la statua a sfera."},
	# --- Città riemersa ---
	{"id": "piccione", "nome": "Piccione d'ottone", "stage": 16, "script": CITTA, "ritratto": ["e_1_citta/nemici/piccione/vola.png", 4, 12],
		"storia": "Portava messaggi fra i tetti della città. Ha ancora la carica, ma non ha più destinatari.",
		"fa": "Uccello a molla. Ti vola sopra, si ferma un attimo e lascia cadere un bullone.",
		"batte": "Quando la chiave sul dorso gira, spostati. È leggero: la Calamita lo attira."},
	{"id": "topo", "nome": "Topo caldaia", "stage": 16, "script": CITTA, "ritratto": ["e_1_citta/nemici/topo/corre.png", 6, 12],
		"storia": "Vive nelle caldaie e beve vapore, e il vapore gonfia. Quando ha paura gli scappa tutto insieme.",
		"fa": "Corre verso di te, si gonfia e soffia un getto di vapore che spinge e scotta.",
		"batte": "Mentre è gonfio i colpi valgono il doppio, e scoppiando ferisce i mostri vicini."},
	{"id": "ragno", "nome": "Ragno rammendatore", "stage": 16, "script": CITTA, "ritratto": ["e_1_citta/nemici/ragno/cammina.png", 6, 10],
		"storia": "Il Comune lo costruì per rammendare tende e cavi. Per lui un mostro rotto è solo un altro strappo.",
		"fa": "Scende dal soffitto e ripara i mostri feriti. Se non ce ne sono, viene verso di te.",
		"batte": "Eliminalo per primo, altrimenti annulla il tuo lavoro. È leggero: la Calamita lo attira."},
	{"id": "gargolla", "nome": "Gargolla", "stage": 16, "script": CITTA, "ritratto": ["e_1_citta/nemici/gargolla/cammina.png", 8, 12],
		"storia": "Teneva la pioggia lontana dai muri. Senza pioggia, le è rimasta la gola piena di sabbia.",
		"fa": "Sembra una statua. Quando sei vicina trema, si sveglia, sputa due getti di sabbia e poi balza.",
		"batte": "Finché è di pietra para tutto. Girale alle spalle: il getto va solo in avanti."},
	{"id": "battitore", "nome": "Il Battitore d'Ore", "stage": 16, "boss": 1, "script": "res://scripts/citta/battitore.gd", "ritratto": ["e_1_citta/battitore/scorre.png", 6, 8],
		"storia": "Per cent'anni ha battuto le ore di una città sepolta. Sei la prima persona in ritardo che incontra.",
		"fa": "Abbatte il martello, batte la campana e attraversa la sala sulla rotaia.",
		"batte": "Quando il martello resta piantato, il quadrante acceso sul petto è scoperto: sali sulla testa del martello e spara. L'onda della campana si passa a sfera."},
	{"id": "anguilla", "nome": "Anguilla di tubo", "stage": 17, "script": CONDOTTE, "ritratto": ["e_2_condotte/anguilla/striscia.png", 6, 10],
		"storia": "I tubi si sono svuotati e lei ha trovato un'altra corrente, quella dei fili.",
		"fa": "Sbuca da un tubo, arriccia la coda, accende la lampadina e fa correre una scintilla a terra.",
		"batte": "Salta la scintilla e colpiscila subito dopo. È leggera: la Calamita la attira."},
	{"id": "patella", "nome": "Patella corazzata", "stage": 17, "script": CONDOTTE, "ritratto": ["e_2_condotte/patella/mira.png", 1, 1],
		"storia": "Si attaccò a una valvola il giorno in cui chiusero l'acqua. Aggiunge una placca per ogni anno di attesa, e aspetta ancora che qualcuno riapra.",
		"fa": "Attaccata a pavimenti, muri e soffitti. Trema, si apre e spara dove ti trovavi.",
		"batte": "Chiusa para tutto: spostati dopo la mira e colpiscila finché resta aperta. Una mina la scoperchia."},
	{"id": "siluro", "nome": "Il Siluro delle Condotte", "stage": 17, "boss": 1, "script": "res://scripts/condotte/siluro.gd", "ritratto": ["e_2_condotte/siluro/striscia.png", 6, 9],
		"storia": "Lo misero nelle condotte da piccolo, perché mangiasse le alghe. Nessuno venne a riprenderlo, e lui non ha mai smesso di mangiare.",
		"fa": "Esce dalle bocche dei tubi, risucchia l'aria, si butta di pancia e sputa.",
		"batte": "La sacca sul fianco si ferisce solo quando è gonfio. Una mina lasciata a terra durante il risucchio finisce inghiottita."},
	{"id": "cane", "nome": "Cane tenaglia", "stage": 18, "script": CANTIERE, "ritratto": ["e_3_cantiere/mostri/cane/corsa.png", 6, 12],
		"storia": "Faceva la guardia agli attrezzi. Gli attrezzi, col tempo, sono diventati la sua bocca.",
		"fa": "Sta di guardia seduto. Quando ti vede si alza, corre e balza per mordere.",
		"batte": "Se il morso va a vuoto le tenaglie restano nel terreno: i colpi valgono il doppio. È leggero: la Calamita lo attira."},
	{"id": "rana", "nome": "Rana pressa", "stage": 18, "script": CANTIERE, "ritratto": ["e_3_cantiere/mostri/rana/ferma.png", 5, 4],
		"storia": "Pressava lamiere, una ogni tre secondi. Quando finirono le lamiere, si mise a cercarne altre.",
		"fa": "Si schiaccia, salta e batte a terra dove vedi l'ombra.",
		"batte": "Dopo lo schianto sfiata ferma: è il momento buono, i colpi valgono il doppio."},
	{"id": "gru", "nome": "La Gru", "stage": 18, "boss": 1, "script": "res://scripts/citta3/gru.gd", "ritratto": ["e_3_cantiere/gru/cammina.png", 6, 8],
		"storia": "Metà uccello migratore, metà macchina da cantiere. Sta costruendo un nido che non finirà mai.",
		"fa": "Picchia col becco, lancia penne di ferro che ricadono dritte e manda il gancio raso terra.",
		"batte": "Quando il becco resta piantato, il forno alla base del collo è aperto. Contro le penne mettiti fra un segno e l'altro; il gancio si salta all'andata e al ritorno."},
	{"id": "piovra", "nome": "La Piovra di Ruggine", "stage": 19, "boss": 2, "script": "res://scripts/piovra.gd", "ritratto": ["e_4_piovra/piovra/f1_attesa.png", 5, 6],
		"storia": "Raccolse a uno a uno gli attrezzi del cimitero e si mise a guardia della draga che tiene lontano il mare.",
		"fa": "Ogni braccio regge un attrezzo. Poi si chiude in un escavatore e infine si appende alla draga accesa.",
		"batte": "Il cuore è dietro l'oblò: colpiscilo quando si apre. Maglio, àncora e gancio piantati a terra lo scoprono; l'escavatore si apre dopo tre urti contro la parete."},
]


## Mostri comuni collocati nel gioco: specie -> {stage: quanti}, compresi quelli svegliati dalle lanterne segrete.
## Le rondini passano e se ne vanno: di ogni stormo ne basta una, e qui si contano gli stormi. Non contano quelli
## generati dai boss, che non finiscono mai. Chi aggiunge o toglie un mostro aggiorna questa tabella: la controlla, e
## stampa i numeri giusti, tests/prova_enciclopedia.gd.
const ESEMPLARI := {
	"scarabeo": {0: 13, 1: 4, 2: 3},
	"falena": {0: 17, 1: 9},
	"cannoniere": {0: 6, 1: 2, 2: 4},
	"verme": {0: 3, 2: 1},
	"corazza": {0: 1, 1: 2, 2: 3},
	"rondine": {0: 3, 1: 2, 2: 1},
	"geode": {1: 3},
	"tessitore": {1: 3},
	"velaio": {2: 9},
	"razza": {2: 11},
	"medusa": {2: 9},
	"ariete": {4: 4, 6: 2},
	"riccio": {4: 5, 5: 1, 6: 1},
	"gracchio": {4: 7, 5: 8, 6: 3},
	"rocchetto": {5: 3},
	"manutentore": {5: 2},
	"slittone": {6: 8},
	"pendente": {6: 8},
	"mantice": {6: 4},
	"nottola": {8: 12, 9: 2, 10: 3},
	"grillo": {8: 9, 9: 4, 10: 3},
	"chiocciola": {8: 6, 9: 2, 10: 2},
	"vescia": {9: 9},
	"larva": {9: 5},
	"lepisma": {10: 11},
	"campana": {10: 4},
	"locusta": {12: 7, 13: 4, 14: 2},
	"stercorario": {12: 5, 13: 1, 14: 2},
	"geco": {12: 3, 14: 2},
	"tarantola": {13: 4},
	"istrice": {13: 3},
	"lucciola": {13: 8},
	"libellula": {14: 8},
	"rotolacampo": {14: 7},
	"piccione": {16: 7, 17: 3, 18: 4},
	"topo": {16: 8, 17: 2, 18: 4},
	"gargolla": {16: 3},
	"ragno": {16: 3, 17: 1, 18: 1},
	"anguilla": {17: 2},
	"patella": {17: 6},
	"cane": {18: 5},
	"rana": {18: 4},
}


static func voce(id: String) -> Dictionary:
	for v in VOCI:
		if v["id"] == id:
			return v
	return {}


static func del_bioma(n: int) -> Array:
	return VOCI.filter(func(v): return int(v["stage"]) / STAGE_PER_BIOMA == n)


## La voce che corrisponde a un nodo del gioco ({} se non è un mostro del catalogo).
static func riconosci(nodo: Node) -> Dictionary:
	var script: Script = nodo.get_script()
	if script == null:
		return {}
	if nodo.get("sentinella") == true:
		return voce("sentinella")
	var specie = nodo.get("specie")
	for v in VOCI:
		if v["script"] == script.resource_path and (v.has("boss") if specie == null else v["id"] == specie):
			return v
	return {}


## Morto davvero, e non uscito di scena perché lontano o perché lo stage cambia. La medusa e la vescia scoppiano
## senza arrivare a zero energia.
static func abbattuto(nodo: Node) -> bool:
	return nodo.get("attivo") == false and (nodo.get("vita") <= 0 or nodo.get("specie") in ["medusa", "vescia"])


## Quanti esemplari diversi bisogna uccidere per avere la scheda completa: tutti quelli del gioco.
static func da_uccidere(v: Dictionary) -> int:
	return 1 if v.has("boss") else ESEMPLARI[v["id"]].values().reduce(func(a, b): return a + b)


## L'energia, letta dallo script del mostro: una cifra, o una per fase nei mega boss.
static func energia(v: Dictionary) -> Array:
	if v.has("vita"):
		return [v["vita"]]
	var script: Script = load(v["script"])
	var costanti := script.get_script_constant_map()
	if costanti.has("VITA_FASI"):
		return costanti["VITA_FASI"].values()
	if costanti.get("VITA") is Dictionary:
		return [costanti["VITA"][specie(v)]]
	return [costanti["VITA"] if costanti.has("VITA") else iniziale(v["script"], "vita_max")]


## Il valore di partenza di una variabile di uno script, leggendolo da un nodo mai messo in scena
## (Script.get_property_default_value funziona solo nell'editor, non nel gioco esportato).
static func iniziale(script: String, nome: String) -> Variant:
	var nodo: Node = load(script).new()
	var valore = nodo.get(nome)
	nodo.free()
	return valore


static func specie(v: Dictionary) -> String:
	return v.get("specie", v["id"])
