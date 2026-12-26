# Bioma E: la città riemersa, e il finale

Crollata l'ultima duna del deserto di vetro (bioma D), Nives entra nella città che stava sul fondo del
mare. La attraversa dai tetti alle condotte, poi al cantiere, fino al cimitero delle macchine, dove il
gioco finisce. Questo documento fissa il progetto e guida la grafica.

**Stato:** progetto e prompt pronti; grafica completa (67 tavole su 67, più due in aggiunta); scena finale costruita (`scenes/finale.tscn`); per i livelli vedi i rispettivi file.

**La storia, in breve.** Gli abitanti della città costruirono le draghe per raccogliere sale e cristalli,
e per arrivarci abbassarono il mare. La città è morta, ma l'ultima draga non si è mai fermata: da secoli
beve ogni goccia che resta sotto la roccia. È per questo che il pianeta è asciutto. Nel gioco non lo
spiega nessun testo: lo dicono le righe di sale sui muri, le pompe ferme e la draga accesa in fondo.

**Idea guida: rimettere in moto.** La città è una macchina ferma. Nives la fa ripartire a sfera, correndo
dentro le grandi ruote di bronzo che muovono ponti, paratoie e contrappesi.

- **Ruota a sfera**: si entra rotolando e si prende velocità; la ruota alza un ponte o apre una paratoia.
  Se ci si ferma, il contrappeso torna giù piano. Si impara nel livello 1, senza nemici accanto, con
  l'ombra guida già usata per le altre mosse.
- **Vapore**: getti annunciati da un tremito. Quelli bianchi spingono, le bocche di forno bruciano.
- **Niente acqua** fino alla fine: la prima goccia si vede solo quando la draga si ferma.

**Arma nuova: la Calamita** (3 pezzi, nei segreti del livello 1: ferro di cavallo d'ottone, nucleo di
ferro, manovella). Lancia una palla di ferro che per un istante attira a sé i colpi nemici e i nemici
leggeri, poi scoppia in schegge. Piega anche le saracinesche di metallo che chiudono certi segreti.
Come sempre, nessun passaggio obbligato e nessun boss la richiede.

## Tappe

| Tappa | Scena | Ambiente | Meccanica | Boss |
|---|---|---|---|---|
| 1. I Tetti Sepolti | `e_livello1.tscn` | tetti, cupole e campanili nella sabbia, crepuscolo | ruote a sfera; tetti che cedono | il Battitore d'Ore |
| 2. Le Condotte | `e_livello2.tscn` | cisterne e tubi asciutti sotto la città | tubi che sparano la sfera; getti di vapore; valvole | il Siluro delle Condotte |
| 3. Il Cantiere | `e_livello3.tscn` | cantiere navale diventato officina, notte | nastri, presse, magneti che sollevano la sfera | la Gru |
| 4. Il Cimitero delle Macchine | `stage_boss_e.tscn` | fossa di macchine morte e l'ultima draga accesa | tre fasi | la Piovra di Ruggine |

Il tempo scorre: crepuscolo, sottosuolo, notte, e l'alba solo nel finale.

## Segreti (almeno cinque per livello)

Nel livello 1 i primi tre trovati danno la Calamita. Nei livelli 2 e 3 danno il pezzo d'arma mancante, di
qualunque bioma, altrimenti un potenziamento.

- **I Tetti Sepolti**: la soffitta sotto un tetto che cede; la cupola aperta da un colpo a terra; il retro
  del quadrante di un orologio; la stanza raggiunta tenendo la ruota a sfera oltre il necessario; il
  balcone sotto il ponte, che si vede solo quando il ponte è alzato.
- **Le Condotte**: il tubo di destra, quando la freccia di sale indica quello di sinistra; la cisterna
  sopra il getto di vapore; la finestra d'ispezione da rompere; la maschera della fontana asciutta; la
  valvola girata al contrario, che apre una seconda via.
- **Il Cantiere**: lo scafo mai finito; il forno spento con un passaggio dietro; la cima della gru, dove
  porta un magnete preso al momento giusto; il cunicolo sotto il nastro; la saracinesca da piegare con la
  Calamita, aggirabile anche da un condotto più lungo.

## Nemici

- **Piccione d'ottone** (comune a tutto il bioma): uccello a molla, vola e lascia cadere un bullone.
- **Topo caldaia** (comune): si ferma, si gonfia e soffia vapore. Mentre si gonfia è vulnerabile.
- **Ragno rammendatore** (comune): scende da un cavo e ripara i nemici feriti; conviene colpirlo per primo.
- **Gargolla** (livello 1): sembra una statua sul cornicione; si sveglia e sputa un getto di sabbia.
- **Anguilla di tubo** (livello 2): corpo ad anelli di tubo e lampadina in coda. Esce dai tubi, arriccia la coda
  sopra la testa, la lampadina si accende (preavviso) e una scintilla corre a terra.
- **Patella corazzata** (livello 2): su muri e volte. Chiusa para i colpi, aperta spara ed è vulnerabile.
- **Cane tenaglia** (livello 3): corre e balza; se manca il morso resta con le tenaglie nel terreno.
- **Rana pressa** (livello 3): salta e schiaccia; dopo l'atterraggio sfiata e resta ferma.

## Boss intermedi (una fase)

- **Battitore d'Ore**: la statua di bronzo che suonava le ore dal campanile. Scorre su una rotaia; batte la
  campana e ne parte un'onda ad anello, da attraversare a sfera. Quando batte a terra il martello resta
  piantato e gli sportelli sul petto si aprono: il quadrante acceso è il punto debole.
- **Siluro delle Condotte**: il pesce siluro, enorme, che striscia nei tubi asciutti. Sbuca da una delle
  quattro bocche (preavviso di polvere) e risucchia l'aria: si resiste correndo o mettendosi di lato. Poi
  resta gonfio e incastrato, con la vescica accesa sul fianco: è il punto debole. *Nei prompt inglesi è
  «wels catfish»: «torpedo» sarebbe l'arma.*
- **La Gru**: in italiano è insieme l'uccello e la macchina, e il boss è tutt'e due. Cammina sopra Nives, lancia
  penne di ferro e cala il gancio. Il colpo di becco, annunciato dal collo che si piega, resta piantato e
  porta in basso il forno alla base del collo: è il punto debole.

## Mega boss: la Piovra di Ruggine (tre fasi)

Una piovra colossale che vive fra le macchine morte e se ne serve: scudi, attrezzi, corazza. Difende la draga
perché il suo calore la tiene in vita. Punto debole: il cuore, dietro l'oblò sul mantello.

1. **Gli attrezzi**: le braccia afferrano benna, maglio, sega, àncora e gancio. Ogni attrezzo ha un gesto suo e un
   preavviso proprio; quello che si pianta a terra tira giù il mantello e apre l'oblò.
2. **La corazza**: si infila nella cabina di un vecchio escavatore e carica. Contro i pistoni ai lati della
   fossa la cabina si incrina; al terzo urto si apre. Le cabine si aprono anche a colpi, più lentamente.
3. **La draga**: spogliata delle piastre si appende alla draga e la grande ruota si mette a girare. Le benne
   fanno da piattaforme, il pavimento a nastro porta verso la bocca. La piovra sputa olio che le scintille
   accendono, poi si stanca e pende in basso con l'oblò aperto.

**Come muore, e cosa succede.** All'ultimo colpo cerca di risalire e si aggrappa alla ruota: le braccia finiscono
negli ingranaggi, la ruota rallenta, strappa, si ferma. **È il suo corpo a bloccare la draga.** Le luci si
spengono una per una, e da qui parte il finale senza schermata intermedia.

Difficoltà: è l'ultimo boss e può essere il più duro, ma resta vincibile dal giocatore medio imparando i
tempi. Se Nives perde una vita, riprende dalla fase raggiunta.

### Come funziona lo scontro

Scena `scenes/stage_boss_e.tscn`; regole in `scripts/piovra.gd` e `scripts/stage_boss_e.gd`. Il cuore si
colpisce solo quando l'oblò è aperto e ha l'anello che pulsa. Nessuna fase richiede un'arma da assemblare.

- **Fase 1**: maglio e àncora cadono sul segno, che segue Nives e si ferma mezzo secondo prima; l'àncora poi
  torna indietro arando il pavimento, e si salta. La sega bassa si salta, quella alta e il gancio passano
  sopra chi è accovacciata. La benna lancia rottami segnati a terra. Maglio, àncora e gancio si incastrano:
  l'oblò resta aperto 2,7 secondi. Quando si richiude, per 0,8 secondi toccare la Piovra non fa male.
- **Fase 2**: la carica si attraversa a sfera; se in fondo c'è un pistone carico (lampada bianca) la cabina
  si incrina, se è scarico (rossa) no. Ogni crepa si ottiene anche con 24 danni di colpi. Alla terza la
  cabina si squarcia per 5 secondi, poi ne arriva un'altra. Fra le cariche: il salto, con due onde che
  partono un attimo dopo il tonfo, e tre ruote dentate a ritmo costante.
- **Fase 3**: il nastro porta verso gli ingranaggi. Olio in arco (le pozze bruciano per un secondo e mezzo,
  a sfera ci si passa) e tonfi sul segno, mai a ridosso degli ingranaggi. Dopo due mosse (tre sotto metà
  energia) è stanca e l'oblò resta aperto 4 secondi.
- **Finale**: si trascina sulla ruota e ci resta presa; velo nero, `Partita.vinci()`, e continua la scena finale.
- Fra una fase e l'altra vola da Nives mezza carica d'energia. Persa una vita, si riprende dalla fase raggiunta.
- **Lanterne segrete**, facoltative: una murata sotto la volta, alle spalle di chi arriva; una appesa in alto
  sopra la fossa. Quest'ultima, accesa con la Torcia durante lo scontro, acceca la Piovra una volta sola: resta
  scoperta (fasi 1 e 3) o le si incrina la cabina (fase 2).

Taratura con il giocatore automatico (`tests/video_piovra.gd`, profili negato, medio, esperto): il medio vince
8 volte su 8, in 3 - 5 minuti e mezzo, con 0-2 vite perse; l'esperto 4 su 4 senza perderne; il negato 3 su 4 entro
dieci minuti, perdendone da 2 a 7. Il medio che non spara mai alla cabina vince lo stesso, 4 su 4, con 1-3
vite perse. Nessuna persona l'ha ancora provato.
Prove: `tests/prova_piovra.gd`. Ritaglio: `tools/ritaglia_piovra.py`; suoni: `tools/genera_suoni_piovra.py`.

## L'animazione di fine gioco

Circa 100 secondi, senza parole; con un tasto tenuto premuto si salta ai titoli. L'acqua torna gradualmente e
resta poca: rivoli, pozze, un mare basso alla caviglia. **Il blu compare qui per la prima volta nel gioco**, e
il verde del germoglio subito dopo.

| # | Durata | Cosa si vede | Tavole | Come si anima in Godot |
|---|---|---|---|---|
| 1 | 12 s | La ruota rallenta e si blocca; le luci si spengono; silenzio | `fondale-cimitero`, `fondale-cimitero-fermo`, `draga-pezzi`, `piovra-fase3` (riga 5) | rotazione a scatti sempre più lenti, tremito dell'inquadratura, dissolvenza fra i due fondali |
| 2 | 10 s | Dalla bocca spaccata cade una goccia, poi un filo d'acqua | `bocca-asciutta`, `bocca-acqua`, `acqua-tavola` (righe 1 e 2) | tre gocce sul fondale asciutto, poi maschera che scende lungo il canale |
| 3 | 10 s | Nives, stanca, cammina fino al rivolo e si inginocchia | `nives-tavola`, `acqua-tavola` (righe 3 e 4) | figura sul fondale fermo dello stage, il rivolo le arriva incontro |
| 4 | 9 s | La mano tocca l'acqua e la raccoglie | `pozza`, `mano-tavola`, `acqua-tavola` (riga 6) | la mano entra da sinistra; anelli sull'acqua al contatto |
| 5 | 24 s | L'acqua ripercorre il viaggio al contrario: città, deserto, grotta, montagna | quattro coppie `…-asciutta/o` e `…-acqua` | 6 s l'una: lenta carrellata e maschera che avanza dal fondo verso chi guarda |
| 6 | 16 s | La Salina: arrivano i rivoli, poi le pozze, poi un mare basso; sorge il sole e il faro è acceso | `salina-asciutta`, `salina-pozze`, `salina-mare`, `acqua-tavola` (riga 5) | due dissolvenze lente, luccichii, fascio del faro disegnato dal codice |
| 7 | 7 s | Una volpe del sale, un granchio e un uccello vengono a bere | `animali-tavola` su `salina-mare` | entrano dai lati, uno alla volta |
| 8 | 6 s | Dalla crepa bagnata spunta un germoglio | `germoglio` | quattro riquadri in dissolvenza |
| 9 | 8 s | Nives, di spalle, posa l'arma e si siede a guardare il mare | `nives-spalle` su `salina-mare` | mantello mosso dal vento, l'inquadratura sale piano |
| 10 | titoli | Titolo «Salmastra», poi i titoli di coda | `fondale-titoli` | striscia che scorre, testo scritto dal motore |

**Costruita** in `scripts/finale.gd`: circa 115 secondi più i titoli di coda. Ogni quadro è una funzione del tempo
(`_crea_…`, `_muovi_…`), quindi si può saltare a un istante con `vai_a()`. L'acqua non è una dissolvenza: una mappa per
ogni coppia dice quando arriva in ciascun punto e `shaders/acqua_finale.gdshader` la fa avanzare lungo il suo letto.

- Ingresso: lo stage del boss chiama `Partita.vinci()` con la ruota ancora in moto; uscita: segnale `finito`.
- Un tasto (salto, sparo o pausa) tenuto premuto un secondo porta ai titoli; tenuto di nuovo, li chiude.
- Titoli di coda dettati da Francesco: elenco `TITOLI` in `scripts/finale.gd`.
- Immagini: `tools/prepara_finale.py`; suoni e musica: `tools/genera_suoni_finale.py`. Gli stessi accordi del
  titolo, da re dorico a re maggiore. Gli originali nel repository sono ricompressi; gli interi stanno nella
  cartella del progetto.
- Prove: `tests/prova_finale.gd`; foto degli istanti chiave: `tests/foto_finale.gd`.

Scelte fatte qui:

- **Nives non si toglie l'elmo.** Il suo volto non è mai stato disegnato, e la mano nell'acqua racconta già
  il momento. È reversibile: basta un prompt in più.
- Da lontano (scene 3 e 9) si usano pose nuove, perché quelle di gioco hanno sempre l'arma puntata.
- La scena 5 mostra i luoghi già attraversati ma con quadri nuovi: i fondali di gioco sono a strati, e
  l'acqua vi galleggerebbe sopra.
- Suoni: il battito della draga accompagna tutto lo stage e si sente per l'ultima volta nella scena 1; poi
  vento, prima goccia, e la musica entra solo con la scena 5.

## Grafica

- Tavolozza: viola ardesia, prugna, rosa cenere, bianco osso, ottone, ruggine; luci arancio brace. Più
  fredda e più scura del deserto, perché si senta il cambio.
- **Il bronzo vecchio è bruno e prugna, mai verde**: il verderame vero sparirebbe col ritaglio.
- Vapore, scintille e acqua sono **opachi** e a bordo netto, per lo stesso motivo.
- Colpi nemici rosso brace; ottone e ambra restano i colori dei colpi di Nives.
- Nei prompt Nives è alta 60 pixel, la misura attuale nel gioco (nei biomi C e D era indicata a 48).
- Sfondo verde, nemici rivolti a sinistra e boss a pezzi come nei biomi precedenti. Nives nel finale guarda a
  destra, come nelle sue tavole.

### Come si generano le tavole

`docs/prompt-bioma-e.md` contiene 67 prompt: 01-46 il bioma, 47-67 il finale. Copia per Gemini:
`salmastra/bioma-e/prompt-bioma-e.md` nella cartella del progetto. Gemini ne esegue dieci per risposta, quindi sette
risposte. All'inizio della chat si allegano il file e lo stile; **prima del prompt 50 si allega anche
`riferimento-nives.jpg`** (stessa cartella), altrimenti le tavole 50, 52 e 64 inventano un'altra protagonista.
Gli originali andranno in `salmastra/bioma-e/<tappa>/originali/`, quelli del finale in
`salmastra/bioma-e/finale/originali/`, con i nomi dei prompt.

### Note per il ritaglio

Da completare quando arrivano le immagini. Cosa controllare, in base ai biomi C e D:

- **Colore dello sfondo**: misurarlo tavola per tavola; a volte Gemini usa un verde spento.
- **Verso**: specchiare le creature che guardano a destra (di solito `-riferimento` e `-pezzi`).
- **Aloni**: probabili su cuori, forni e quadrante accesi, scintille e vapore; scartare i pixel mescolati col
  verde.
- **Buchi**: ruota della draga, catene, tralicci e zampe sottili possono racchiudere verde; va tolto anche
  dentro la sagoma, non solo dal bordo.
- **`draga-pezzi`**: la ruota deve essere un cerchio perfetto, col perno al centro esatto, o girando
  traballa. Se non lo è, ricostruirla ripetendo una sola benna dodici volte.
- **`ruota a sfera`** in `livello1/tavola-oggetti`: stesso controllo; bastano una posa e la rotazione dal codice.
- **`patella-tavola`**: è disegnata a terra; il gioco la ruota per muri e volte.
- **Coppie del finale** (`…-asciutta/o` e `…-acqua`, le tre `salina-…`, i due `fondale-cimitero`): sovrapporle prima
  dell'uso. Se l'inquadratura è slittata, riallinearle; se gli oggetti sono cambiati, chiedere a Gemini di
  rifare solo la seconda.
- **`acqua-tavola`**: le strisce delle righe 3-5 devono combaciare ai lati. L'acqua non ha contorno scuro:
  ritagliarla per colore.
- **`germoglio`** e le altre scene intere non hanno sfondo verde: non passano dal ritaglio.

#### Tavole arrivate: 01-13 (livello 1)

Sfondo verde pieno, circa (0, 255, 0), in tutte; creature già rivolte a sinistra, nessuna da specchiare.

- `fondale-cielo`: ha rovine e tubi in primo piano, troppo contrastati per lo strato più lontano, e un tubo
  tagliato sulla giunta. Chiesto un ritocco; in alternativa schiarire e velare la metà bassa.
- `fondale-tetti`: le due metà della casa sulla giunta combaciano, ma cambia la luce: sfumare i toni ai lati.
- `fondale-primo-piano`: si ripete senza salti.
- `fondale-arena`: il quadrante ha numeri romani e il pavimento ha rotaie in prospettiva; vanno bene così.
- `piccione-tavola`: in volo il bullone c'è solo nei fotogrammi 1 e 6 della riga 2; toglierlo e disegnarlo a
  parte. Il bullone sciolto è nella riga 3.
- `topo-tavola`: la nuvola dell'ultimo fotogramma della riga 3 è tagliata a sinistra; usare la nuvola della riga 5.
  Il lampo bianco (riga 4, fotogramma 2) è a zampe in su: farlo dal codice.
- `ragno-tavola`: appeso al cavo (riga 2) è visto dall'alto e senza rocchetto. Accettabile.
- `gargolla-tavola`: il getto della riga 2 è tagliato al bordo; usare quello della riga 5, **specchiato**. La coda
  compare solo nelle righe 3 e 4.
- `battitore-pezzi`: mani e avambracci sono uniti, le onde ad anello racchiudono verde.
- `battitore-momenti`, riga 4: i fotogrammi 4 e 5 mostrano il petto di nuovo intero e il quadrante riacceso;
  usare 1, 2, 3 e 6.
- `battitore-*`: la visiera ha anche una fessura verticale, non richiesta. Chiuderla nel ritaglio, lasciando solo
  quella orizzontale: così la testa resta quella del progetto.
- `tavola-tetti`: i pavimenti mostrano anche il piano superiore, in prospettiva; la linea su cui si cammina va
  messa sul bordo davanti. Le pendenze a 45 gradi mancano (la riga 2 è di tetti visti di fronte): ricavarle
  inclinando quelle dolci della riga 3. Sotto le tegole rotte resta un'ombra verde da togliere.
- `tavola-oggetti`: la ruota è vista di tre quarti e cambia lato fra un fotogramma e l'altro, quindi non può
  girare. Chiesta una versione di profilo. I vetri delle lanterne lasciano vedere il verde: riempirli di viola
  ardesia (spenta) e ambra (accesa). Grate, ponte e piattaforme racchiudono verde.

#### Tavole arrivate: livello 2

- `fondale-condotte` (14): i lati sfumano nel buio, quindi si ripete senza stacchi, come un grosso pilastro in
  ombra. Ha un punto di fuga centrale: farlo scorrere molto piano.
- `fondale-tubi` (15): il verde dello sfondo è un po' più spento del solito, usare il colore misurato sulla
  tavola. I pilastri e i tubi sbiaditi in secondo piano hanno preso una tinta verdastra: riportarli verso il
  prugna dopo il ritaglio. I lati sfumano nel buio.
- `fondale-arena` (17): quattro bocche di tubo ben leggibili, due alte e due basse; il Siluro esce da lì. Le bocche
  sono vicine a un quarto e a tre quarti della larghezza.
- `anguilla-tavola` (18): rifatta con un disegno nuovo, perché Gemini rifiutava il primo prompt. Alone attorno alla
  lampadina accesa (riga 3, fotogrammi 4 e 6). Nella riga 1 il corpo è tagliato dritto a destra: è voluto, lì sta il
  bordo del tubo. Nella riga 5 l'ultimo riquadro è vuoto.
- `fondale-primo-piano` (16): tubi continui sui due lati, si ripete bene. Grate e reti racchiudono verde.
- `siluro-riferimento` (20): guarda già a sinistra. La vescica accesa sul fianco si legge bene. La vista di fronte
  dentro la bocca di tubo serve per l'affaccio dalle quattro bocche dell'arena.
- `patella-tavola` (19): prompt riscritto con parole più semplici. Il colpo parte in diagonale, non in verticale: il
  proiettile va disegnato a parte e la direzione la dà il codice. Lineette del tremolio sottili: toglierle.
- `siluro-pezzi` (21): cinque pezzi soli (testa, tre tronconi, coda), con le facce del taglio in vista: coprirle col pezzo
  davanti. Il pesce è diverso da quello delle tavole 20 e 22 (muso stretto, piastre grigie), e mancano bocca aperta,
  vescica e baffi staccati: animare il Siluro con le pose della 22 e tenere questa solo di riserva.
- `siluro-momenti` (22): riga 2, il fotogramma 4 (piastre aperte) va dopo il 6. Riga 4: nel primo la bocca è bianca,
  nel terzo la sacca torna accesa; usare l'ordine 1, 2, 4, 5, 6. La nuvola del fotogramma 2 è semitrasparente.
- `tavola-condotte` (23): le otto colonne ci sono tutte. Nelle fessure della passerella resta del verde: riempirle di
  scuro. I tre blocchi fragili sono visti di tre quarti, gli altri di fronte: tagliare la faccia di destra.
- `tavola-valvole` (24): il volante della valvola è uguale nei quattro disegni: la rotazione va fatta dal codice. Il
  getto più forte della riga 1 è tagliato in alto: prolungarlo ripetendo la parte centrale. Ombre sul verde sotto la
  bocchetta che trema e sotto gli attrezzi.
- Mancano i pezzi separati del Siluro (21), rifiutati da Gemini.

#### Tavole arrivate: livello 3

- `fondale-notte` (25), `fondale-gru` (26), `fondale-primo-piano` (27): si ripetono senza stacchi.
- `fondale-gru` (26): sagome lontane e fascia all'orizzonte tendono al verde acqua: riportarle verso il viola, anche
  perché non sembri mare. Nel portone buio al centro si intravedono due figure umane: coprirle. I tralicci sono
  traforati, quindi il verde va tolto anche dentro.
- `fondale-arena` (28): pavimento in prospettiva, l'osso in basso a destra è decorativo.
- `cane-tenaglia-tavola` (29): i denti aperti racchiudono verde. Nella riga 1 il cane si alza già dal quarto fotogramma.
- `rana-pressa-tavola` (30): in ordine. Un'ombra verdastra sotto i rottami dell'ultimo fotogramma.
- `gru-riferimento` (31): quattro pose alla stessa scala; il gancio manca quando la camera è aperta.
- `gru-momenti` (33): due versioni. Dalla prima prendere il lancio delle piume e il colpo di becco (riga 3, fotogramma
  2: il collo si piega all'indietro ed è un buon preavviso); da `gru-momenti-2` la camminata e la sconfitta, dove la
  fornace resta spenta.
- Mancano i pezzi separati della Gru (32), rifiutati da Gemini.
- `tavola-cantiere` (34): stessa griglia di `tavola-condotte`. Il nastro della riga 4 sembra un cingolo e le due fasi
  cambiano colore più che posizione: usare la prima e far scorrere le piastre dal codice. Il verde passa tra le
  ruote e nelle travi: va tolto. La seconda lastra della riga 6 tende al verde acqua, portarla verso il viola.
- `tavola-macchine` (35): togliere le lineette nere del suolo sotto presse, volani e forni, e la freccia bianca nella
  quarta pressa. Il fumo della quarta pressa e il vetro della lampada spenta sono semitrasparenti. Il volano è di tre
  quarti e non gira davvero: ruotarlo dal codice, ricavandolo dalla ruota di profilo. Alone tondo attorno alla lampada
  accesa: tagliarlo e rifarlo con la luce del gioco.

#### Tavole arrivate: stage del boss

- `fondale-cimitero` (36): la sede tonda della ruota è vista un po' di lato, a circa il 42% della larghezza: stringere
  la ruota della draga in orizzontale (circa 0,9) perché ci stia. L'osso in basso a destra è lo stesso dell'arena del
  cantiere: toglierlo da una delle due.
- `fondale-cimitero-fermo` (37): stessa inquadratura della 36, allineata al pixel: dissolvenza diretta.
- `piovra-riferimento` (38) e `piovra-pezzi` (39): buone. La testa senza piastre ha l'oblò senza grata: il cuore dei cinque
  stati si incolla lì sopra, ruotato e stretto quanto l'oblò.
- `piovra-braccia` (39b, tavola aggiunta: il foglio dei pezzi è diviso in due): i primi due segmenti hanno a destra la
  bocca del taglio visibile: tenerla coperta dal segmento seguente. Le punte hanno il taglio a sinistra, senza contorno.
- `piovra-attrezzi` (40): la punta del braccio ha il taglio a destra. I vetri della cabina sono semitrasparenti e tinti di
  verde: cancellarli e lasciare il vuoto, da cui si vedono gli occhi della Piovra.
- `piovra-sconfitta` (tavola in più, mandata da Francesco): respiro, minaccia a braccia alzate, stordimento col cuore
  aperto, sconfitta. La seconda posa della sconfitta ha polvere semitrasparente. L'ultima riga non va usata nel finale:
  lì la Piovra è tirata dagli ingranaggi (tavola 43).
- `livello3/gru-pezzi` (32): arrivata. Il corpo ha il foro del collo; tre segmenti di collo; le zampe "lontane" non sono
  molto più scure: scurirle dal codice. Schegge e polvere in basso semitrasparenti.
- `piovra-fase1` (41): quattro righe da sei pose: attesa, colpo dall'alto, spazzata, braccio incastrato col cuore aperto.
  Braccia lontane e schizzi di sabbia semitrasparenti: ricolorarle in prugna scuro come nella 43. I bracciali vanno e
  vengono tra una posa e l'altra: nelle pose lente usare i pezzi (39, 39b).
- `piovra-fase2` (42): i vuoti della cabina sono verdi: riempirli di bruno scuro dopo il ritaglio, tranne i finestrini
  passanti. La seconda posa delle prime due righe ha la cabina già crepata: non usarla nel passo, tenerla per la cabina
  danneggiata. Righe di movimento e polvere semitrasparenti da togliere.
- `piovra-fase3` (43): appesa per due braccia, il cui bordo in alto è tagliato: prolungarle dal codice coi segmenti della
  39b fino agli ingranaggi. Braccia lontane semitrasparenti e quindi verdi: ricolorarle in prugna scuro. Il fiotto d'olio
  della quinta posa della seconda riga è troncato a sinistra e le braccia della terza posa della terza riga in basso:
  usare gli effetti (45) e i segmenti. Nella sconfitta l'oblò si richiude dopo la prima posa: incollare il cuore spento.
- `draga-pezzi` (44): la ruota è un disco pieno di profilo, dodici tazze: si può far girare. Le tazze singole guardano a
  destra e sono di tre quarti, vanno bene come piattaforme. Il vapore esce verso destra e ha un contorno grigio azzurro.
- `effetti` (45): l'onda di rottami è tagliata dritta a destra nelle pose centrali: smussarla. Polvere semitrasparente
  nelle ultime pose della terza e della quinta riga: scartare i pixel verdi.
- `elementi` (46): pavimenti e nastro si affiancano dopo il ritaglio. I vetri delle due lanterne sono tinti di verde:
  ricolorarli in grigio prugna e in ambra. La pompa ha il volano di tre quarti, resta ferma.

#### Tavole arrivate: finale

- `bocca-asciutta` e `bocca-acqua` (47, 48), `citta-asciutta` e `citta-acqua` (53, 54): coppie allineate al pixel,
  dissolvenza diretta. Due versioni spaiate della bocca e della città con l'acqua sono in `finale/prime-versioni/`.
- `acqua-tavola` (49): le ultime due pose del rivolo (terza riga) si toccano: tagliare sul bordo della cella. Le due righe
  di onde sono continue, da usare come striscia che scorre. Gli ultimi cerchi e i luccichii sono in parte semitrasparenti.
- `nives-tavola` (50): guarda a destra. Il fucile sulla schiena sparisce mentre si rialza (quinta riga, dalla seconda
  posa): lo ha posato, coerente con la 64. Il bordo più lontano del mantello è ombra, non alone.
- `pozza` (51): il riflesso del cielo è già dentro; bordi dell'acqua verdi grigi: spostarli verso il blu ardesia.
- `mano-tavola` (52): il braccio esce dal bordo sinistro della cella: tenerlo attaccato al bordo dello schermo.
- `deserto-asciutto` e `deserto-acqua` (55, 56): coppia allineata al pixel, dissolvenza diretta. La prima versione della
  56, con altre dune, è in `finale/prime-versioni/`.
- `grotta-asciutta` e `grotta-acqua` (57, 58), `montagna-asciutta` e `montagna-acqua` (59, 60): coppie allineate al
  pixel, dissolvenza diretta. L'acqua della grotta tende al grigio verde: spostarla verso il blu ardesia.
- `salina-asciutta`, `salina-pozze` e `salina-mare` (61, 62, 63): terna allineata al pixel, due dissolvenze dirette. Il
  faro acceso all'orizzonte richiama il primo livello. La prima versione della 63, con altre navi, è in
  `finale/prime-versioni/`.
- `nives-spalle` (64): le antenne dell'elmo sono una o due secondo la posa: nella prima riga e nell'ultima posa della
  seconda ne manca una, aggiungerla. Nelle ultime pose della seconda riga manca il mantello, che torna nella terza:
  usare le prime tre pose e passare alla terza riga, oppure ridisegnarlo.
- `animali-tavola` (65): volpe, granchio, uccello, falena; tutti a sinistra.
- `germoglio` (66): quattro riquadri divisi da una riga nera, da ritagliare; stessa inquadratura. Solo qui c'è il verde.
- `fondale-titoli` (67): i due bordi combaciano, si ripete in orizzontale; piccolo salto di tono nella sabbia in basso.

## Parti comuni nel codice

Stanno in `scripts/citta/` e `scripts/calamita.gd`; la grafica in `assets/citta/` (ritaglio:
`tools/prepara_citta.py`), i suoni da `tools/genera_suoni_citta.py`. Prova: `tests/prova_citta.gd`; esempio
minimo di livello: `tests/campo_citta.gd`.

- **Livello**: la tappa estende `LivelloCitta`. Materiali pronti: `"terrazza"`, `"tegole"`, `"sabbia"`, `"fragile"`,
  `"muro"`, `"fondo"`. Per aggiungerne: `materiali["nome"] = [cartella, cima, pieno, bordo]`, prima di costruire.
  Fondali propri: ridefinire `_crea_sfondo()` e riempire `piani` e `arena` di uno `SfondoCitta`.
- **Ruota a sfera**: `_ruota(pos, opzioni)`. Segnali `mossa(carica)`, `piena`, `oltre_giro`; opzioni `tempo`, `discesa`,
  `fissa`, `resta`, `oltre` (vedi `ruota_sfera.gd`). Si esce saltando o alzandosi.
- **Oggetti**: `_ponte(giu, su, ruota)`, `_saracinesca(x, y0, y1)`, `_lampione(x, y)`, `_oggetto(nome, pos)`,
  `_piattaforma(x0, x1, y)`, `_cede(piattaforma)`.
- **Nemici**: `_della_citta("piccione" | "topo" | "ragno" | "gargolla", pos, opzioni)`; per il ragno la posizione è il
  punto del soffitto a cui è appeso. La gargolla con `{"ferma": true}` non lascia il cornicione.
- **Calamita**: arma `"calamita"` in Partita (3 pezzi). Attira i nodi del gruppo `"proiettile_nemico"` e i bersagli con
  `leggero = true`; chiama `piega()` sui nodi del gruppo `"metallo"`.
- **Boss**: `arena_x0`, `arena_x1`, `arena_y`, `musica_boss`, `testo_vittoria` e la funzione `_nuovo_boss()`.
- **Finale**: lo stage che dichiara `porta_al_finale := true`, con `Partita.vinci()` passa subito a
  `scenes/finale.tscn`; quando quella emette `finito` si torna al titolo.

## Livello 2 nel codice: «Le Condotte»

`scenes/e_livello2.tscn`, `scripts/e_livello2.gd`; oggetti, creature e boss in `scripts/condotte/`; grafica in
`assets/condotte/` (ritaglio: `tools/ritaglia_condotte.py`), suoni e musica da `tools/genera_suoni_condotte.py`.

- **Zone**: La cisterna asciutta (x -14..108), I grandi tubi (108..211), La sala delle pompe (211..309); poi la vasca di
  raccolta (320..341) col boss. Ogni mossa nuova si vede prima dove sbagliare non costa una vita.
- **Vapore** (`_getto`): il bianco solleva chi sta in piedi e non la sfera; l'arancio brucia entrambi, si passa quando tace.
- **Tubi** (`_tubo`): si entra a sfera e si esce sparati. Col vetro d'ispezione rotto il tubo perde e spara in un'altra
  direzione; una valvola può tenerlo chiuso.
- **Valvole** (`_valvola`): girano dalla parte opposta a chi spara. Da sinistra e da destra aprono cose diverse; quella a
  tempo torna indietro da sola. Le saracinesche sono nel gruppo `"metallo"`: la Calamita le piega.
- **Creature**: anguilla (la scintilla corre a terra, si salta) e patella (chiusa para tutto, si apre per sparare), più
  topo, piccione e ragno comuni.
- **Segreti**: dieci. Sette nel percorso: `tubo_di_destra`, `cisterna_alta`, `vetro_di_ispezione`, `valvola_rovescia`,
  `sotto_la_grata`, `fontana_asciutta`, `pavimento_incrinato`. Tre lanterne: `lanterna_della_volta` (in vista),
  `lanterna_murata` (in un blocco), `lanterna_lontana` (in alto, fuori portata). Una quarta lanterna sveglia un topo e un
  piccione e non conta fra i segreti.
- **Il Siluro** (vita 120, una fase, circa un minuto): la corazza para tutto, la sacca sul fianco si ferisce solo quando è
  gonfio. Risucchio: si corre via o gli si passa dietro, e si saltano i rottami. Panciata: il segno insegue Nives e si
  ferma 0,45 s prima del salto; poi due onde da saltare. Sputo: tre palle su tre segni. Una mina lasciata a terra durante
  il risucchio viene inghiottita: gli fa male e lo tiene gonfio più a lungo, ma non è necessaria.
- **Taratura** coi giocatori simulati: il medio vince 12 scontri su 12, 10 al primo tentativo; l'esperto 4 su 4;
  l'inesperto nessuno su 4 in sette minuti (misura del primo giorno; quella attuale è in `docs/boss-di-fine-livello.md`). Rottami e onde tremano sul posto prima di partire e in aria il risucchio tira
  meno: senza queste due cose nascevano addosso a Nives e il salto non li scavalcava.
- **Prove**: `tests/prova_e_livello2.gd` (PARTE=1|2|3|4), `tests/prova_e_boss2.gd` (SFIDA=n, PROFILO=...); foto:
  `tests/foto_e_livello2.gd` (con `boss` fotografa lo scontro).

## Livello 1 costruito: «I Tetti Sepolti»

`scripts/e_livello1.gd`, `scenes/e_livello1.tscn`, boss in `scripts/citta/battitore.gd`, prove in `tests/prova_e_livello1.gd`.

- **Percorso**: fuori dalla duna, le ruote, i campanili, verso la torre, poi la cella campanaria. La prima ruota è
  senza nemici accanto e ha l'ombra guida (`mossa = "ruota"`); resta bloccata, quindi il ponte non riscende. La seconda
  cala un montacarichi che il contrappeso riporta su.
- **Segreti (6)**: soffitta sotto il tetto che cede, balcone appeso sotto il ponte (si vede solo a ponte alzato),
  cupola da sfondare col colpo a terra, retro del quadrante dell'orologio, stanza in fondo al pozzo (ruota tenuta
  2,4 s oltre il necessario), stanza dietro la saracinesca (Calamita). I primi tre trovati danno la Calamita.
- **Lanterne segrete (4)**: in vista sotto la loggia, murata in un blocco, in alto sopra l'ultima traversata, coi
  mostri sotto la seconda loggia. Tutte facoltative; le tre col premio contano fra i segreti (con la scala dell'Eco, 10 in tutto).
- **Battitore d'Ore**: vita 140, al più 30 a ogni apertura. Le pietre partono 0,25 s dopo il colpo di martello: senza
  quel ritardo la schivata non era alla portata di chi ha riflessi normali. Sotto metà vita carica attraverso la sala.
- **Taratura con giocatori simulati** (`SFIDA=n PROFILO=...`): esperto 32 s senza perdere vite; medio 71-177 s con
  0-1 vite perse, 4 vittorie su 4; il principiante perde (misura attuale: `docs/boss-di-fine-livello.md`).
