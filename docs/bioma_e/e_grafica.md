# Bioma E: la grafica e il ritaglio

- Tavolozza: viola ardesia, prugna, rosa cenere, bianco osso, ottone, ruggine; luci arancio brace. Più
  fredda e più scura del deserto, perché si senta il cambio.
- **Il bronzo vecchio è bruno e prugna, mai verde**: il verderame vero sparirebbe col ritaglio.
- Vapore, scintille e acqua sono **opachi** e a bordo netto, per lo stesso motivo.
- Colpi nemici rosso brace; ottone e ambra restano i colori dei colpi di Nives.
- Nei prompt Nives è alta 60 pixel, la misura attuale nel gioco (nei biomi C e D era indicata a 48).
- Sfondo verde, nemici rivolti a sinistra e boss a pezzi come nei biomi precedenti. Nives nel finale guarda a
  destra, come nelle sue tavole.

## Come si generano le tavole

[prompt/](prompt) contiene 67 prompt, divisi per tappa: 01-46 il bioma, 47-67 il finale. Il file unico da caricare in Gemini è
`salmastra/bioma-e/prompt-bioma-e.md`, nella cartella del progetto. Gemini ne esegue dieci per risposta, quindi sette
risposte. All'inizio della chat si allegano il file e lo stile; **prima del prompt 50 si allega anche
`riferimento-nives.jpg`** (stessa cartella), altrimenti le tavole 50, 52 e 64 inventano un'altra protagonista.
Gli originali andranno in `salmastra/bioma-e/<tappa>/originali/`, quelli del finale in
`salmastra/bioma-e/finale/originali/`, con i nomi dei prompt.

## Note per il ritaglio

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

### Tavole arrivate: 01-13 (livello 1)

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

### Tavole arrivate: livello 2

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

### Tavole arrivate: livello 3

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

### Tavole arrivate: stage del boss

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

### Tavole arrivate: finale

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
