# Mappa dei segreti: progetto

Dove mettere i segreti nuovi nei 15 livelli, quelli da aprire con le armi e quelli per chi ricomincia a gioco finito.
Votata da Francesco il 2 gennaio 2027. **È un progetto: nel gioco c'è solo la parte della montagna
descritta in docs/armi-di-bioma.md.**

Versione da esplorare, con filtri e ingrandimento: [mappa-segreti/index.html](mappa-segreti/index.html), da aprire in locale.

## Che cosa è deciso

- **Ricominciare a gioco finito.** Si riparte da capo, a un livello superiore, con le armi trovate e al livello raggiunto.
- **Premi della ripartenza.** I pezzi delle armi che prima mancavano, oppure energia e punti.
- **Arma del bioma obbligatoria.** Per finire un bioma bisogna averne completato l'arma: Torcia nel mare prosciugato (già
  così, docs/velo-d-ombra.md), Valanga in montagna, Eco nella grotta, Folgore nel deserto, Calamita in città. Nel terzo
  livello un passaggio, prima del boss, si apre solo con quell'arma. Cambia la regola di docs/arsenale.md, per cui solo la Torcia è obbligatoria.
- **Lezione di ogni arma nuova.** Come all'inizio del gioco, l'ombra di Nives mostra che cosa fa l'arma, su un oggetto uguale a
  quelli che si incontreranno dopo.
- **Nessuno resta bloccato.** Nel terzo livello, se mancano pezzi, le lanterne col premio mandano un bagliore (solo luce, nessun
  suono). Chi arriva al passaggio senza l'arma legge quanti pezzi mancano e rifà il livello al contrario, a piedi: niente galleria che
  riporta indietro. Ogni terzo livello ha tre lanterne col premio, e tre sono i pezzi; lungo il ritorno valgono anche i segreti mancati.
- **Rosa di schegge.** Niente segreti suoi: i 13 proposti chiedevano una sola raffica, e a Francesco l'idea non piace.
- **Causa ed effetto insieme.** Ogni meccanismo fa vedere subito che cosa ha aperto.
- **Cristalli dell'Eco.** Sono sempre in vista, spenti. Chi non conosce l'arma non deve capire a che servono; chi la conosce sì.

## Conseguenze da ricordare nello sviluppo

- L'arma del bioma non si può mettere via fino alla fine del bioma. Dalla grotta in poi, con la Torcia, occupa due posti su quattro.
- Le lezioni devono funzionare con l'arma al livello I. Oggi le scale di cristallo rispondono all'Eco solo dal II.
- Le partite salvate oltre un bioma senza la sua arma devono riceverla, come si è fatto per la Torcia.
- Oggi un'arma al massimo non riceve niente da segreti e casse, e a gioco finito il salvataggio si cancella.
- Mine e colpo a terra rompono i blocchi fragili: i vasi della Valanga vanno esclusi.
- **I terzi livelli vanno resi percorribili nei due sensi.** Prova del 2 gennaio 2027: un giocatore automatico molto semplice, senza
  nemici, parte dal boss, corre a sinistra e salta. Si ferma qui, e da questi punti si comincia a controllare (una persona
  potrebbe passare dove lui non riesce):
  - *La Cresta Bianca*: si percorre tutta. Il crepaccio lo fermava solo perché la valanga ripartiva: corretto.
  - *Il Geode*: si ferma alla traversata lunga (x 412-446). I diapason che fanno suonare i cristalli stanno solo dal lato di
    andata: ne servono anche dall'altro, qui e nelle traversate precedenti.
  - *La Cattedrale del Vento*: risale la vetrata e la navata, si ferma nella zona delle lenti (x 349).
  - *Il Cantiere*: risale il bacino e la gru, si ferma allo squarcio con le catene che cedono (x 366-382).
- **Il ritorno è lungo.** La lanterna più vicina al boss dista circa 360 unità nella Cresta Bianca, 375 nel Geode, 80 nella Cattedrale e 235 nel
  Cantiere; Nives ne corre 7,5 al secondo. Nella Cresta Bianca una lanterna è già stata avvicinata; conviene farlo anche nel Geode.
- **Posizioni da provare.** Per i punti a terra si è controllato che ci siano pavimento e spazio; nessuno è stato raggiunto giocando.

## Bastano i segreti per completare l'arma?

Servono tre pezzi e ogni segreto ne dà uno finché l'arma non è completa. Montagna e grotta hanno 27 segreti; deserto e città 30, di
cui 4 chiedono già l'Eco o l'arma del bioma. Calcolo sul caso peggiore (26 segreti), non una misura su giocatori veri: chi ne
trova uno su dieci completa l'arma circa una volta su due; uno su cinque, nove su dieci; uno su quattro, 97 su 100. Per gli altri
ci sono il bagliore e il ritorno a piedi.

## Legenda

Nelle piante, rombi gialli pieni: segreti di oggi. Cerchi arancioni: lanterne col premio. Cerchi rossi: lanterne che svegliano
mostri. I numeri rimandano alle tabelle: rombo scuro, segreto normale nuovo; icona col bordo bianco, segreto già apribile alla
prima partita; bordo azzurro, solo ricominciando; quadro verde, lezione; quadro rosso, passaggio obbligato. Le stanze nascoste
lontane dal livello si vedono solo nella versione da esplorare.

In tutto: 16 segreti normali nuovi e 64 legati a un'arma, di cui 44 già apribili alla prima partita e 20 solo ricominciando.

Coordinate in unità di gioco (29 pixel), y verso l'alto.

## Rifare la mappa

Gli strumenti sono in `tools/mappa_segreti/`: `estrai.gd` legge i livelli, `disegna.gd` ne disegna le piante, `prepara.py` unisce
proposte, risposte e voti (`proposte.py`, `risposte.py`, `voti.json`), `documento.py` scrive questo file. Lavorano in `/tmp/mappa`.

## I livelli

### La Salina dei Relitti (`livello1`)

Mare prosciugato. Segreti di oggi: 10.

![La Salina dei Relitti](mappa-segreti/piante/livello1.webp)

| | Che cosa | Dove (x, y) | Quando | Idea |
|---|---|---|---|---|
| 1 | Valanga, vaso pesante | 66, -5 | **solo ripartenza** | Ai piedi della prima duna: la palla scende lungo il pendio e lo spacca. |
| 2 | Eco, scala di cristallo | 135, -3 | **solo ripartenza** | Scala di cristallo nella pianura, fino a una mensola fuori portata.<br>*Francesco: ci deve essere una indicazione visiva che fa capire al giocatore che ha già usato la scala di cristallo con eco nei livelli avanzati che qui c'è la possibilità di usare l'arma. Mentre chi sono ha mai giocato ai livelli avanzati non deve sapere a che serve.*<br>I tre cristalli ci sono sempre, spenti e opachi, con la stessa forma di quelli della grotta. Alla prima partita sembrano scenario. Chi conosce l'Eco riconosce la forma; quando Nives ha l'Eco con sé, i cristalli danno anche un luccichio ogni tanto. Nessun cartello. Vale per tutte le scale di cristallo. |
| 3 | Segreto normale | 150, -3 | prima partita | Ai piedi del relitto, nel lungo tratto senza segreti prima del cimitero di navi. |
| 4 | Dischi, campana dietro l’angolo | 237, -26 | prima partita | Nell'angolo della stanza in fondo al pozzo della Clementina: si colpisce solo di rimbalzo. |
| 5 | Torcia, specchi e lanterna | 425, -5 | prima partita | Due specchi portano la luce oltre il pilastro della miniera, fino a una lanterna lontana.<br>*Francesco: ma poi che succede? il giocatore come sa che ha liberato qualcosa?*<br>Accesa la lanterna, si apre una nicchia nella stessa inquadratura: la parete scivola via, si sente il rumore e si vede lo scrigno. Regola per tutti i meccanismi: causa ed effetto si vedono insieme, senza spostarsi. |
| 6 | Segreto normale | 558, -8 | prima partita | Alla base della duna grande, in mezzo al tratto più lungo senza segreti. |
| 7 | Folgore, meccanismo spento | 645, -10 | **solo ripartenza** | Un argano fermo ai piedi della torre: riacceso, cala una mensola col premio.<br>*Francesco: bisogna far capire questa meccanica nei livelli in cui c'è la folgore*<br>Sì: la lezione è nelle Dune Lucide, dove si trova la Folgore. Lì c'è lo stesso meccanismo spento, con la stessa spia, e l'ombra di Nives mostra come accenderlo. |

### Il porto arenato (`livello2`)

Mare prosciugato. Segreti di oggi: 9.

![Il porto arenato](mappa-segreti/piante/livello2.webp)

| | Che cosa | Dove (x, y) | Quando | Idea |
|---|---|---|---|---|
| 1 | Valanga, vaso pesante | 101, 1 | **solo ripartenza** | In fondo alla discesa delle terrazze. |
| 2 | Dischi, campana dietro l’angolo | 110, -0,2 | prima partita | In fondo alla vasca coperta: il disco deve rimbalzare sotto la crosta.<br>*Francesco: come farebbe?*<br>Hai ragione a dubitarne: il soffitto è basso e da fuori non si capisce dove mirare. Proposta: la campana sta in fondo alla vasca, in vista; Nives tira in diagonale dal bordo e il disco rimbalza fra crosta e pavimento fino a colpirla. Se alla prova non viene naturale, lo togliamo. |
| 3 | Segreto normale | 199, 1 | prima partita | Sull'isola in mezzo alla gola: bisogna lasciare il carrello e rinunciare alla corsa. |
| 4 | Folgore, meccanismo spento | 314, 0 | **solo ripartenza** | La gru ferma: riaccesa, porta il gancio fino a una mensola alta. |
| 5 | Calamita, grata di ferro | 383, 0 | **solo ripartenza** | Una grata di ferro nel molo, prima del bacino.<br>*Francesco: che succede quando viene attivata?*<br>La Calamita solleva la grata, che resta aperta. Sotto c'è un vano nel molo con lo scrigno, visibile fra le sbarre già alla prima partita. |

### La flotta nella tempesta (`livello3`)

Mare prosciugato. Segreti di oggi: 8.

![La flotta nella tempesta](mappa-segreti/piante/livello3.webp)

| | Che cosa | Dove (x, y) | Quando | Idea |
|---|---|---|---|---|
| 1 | Valanga, vaso pesante | 78, -2 | **solo ripartenza** | Al termine della discesa dalla duna grande. |
| 2 | Calamita, grata di ferro | 184, -2 | **solo ripartenza** | Una botola di ferro sul fondo della prima stiva.<br>*Francesco: si deve vedere, nei livelli in cui è introdotta la calamita c'è una meccanica simile?*<br>Sì, si deve vedere: le sbarre stanno sul pavimento della stiva e lo scrigno si intravede sotto. La stessa grata c'è già nei Tetti Sepolti e nel Cantiere, dove si trova e si usa la Calamita. |
| 3 | Dischi, campana dietro l’angolo | 256, 6 | prima partita | Nell'angolo alto della stiva grande. |
| 4 | Folgore, meccanismo spento | 357, 0 | **solo ripartenza** | Il verricello delle catene: riacceso, tende una passerella.<br>(Non ancora votato da Francesco.) |
| 5 | Segreto normale | 456, -2 | prima partita | Subito dopo il ponte di catene, sotto una cassa da spostare. |
| 6 | Eco, scala di cristallo | 486, -2 | **solo ripartenza** | Scala di cristallo sulla sabbia, prima dell'ammiraglia.<br>*Francesco: vedi commento precedente sulla scala di cristallo*<br>Come nella Salina: cristalli spenti sempre in vista, che luccicano solo se Nives ha l'Eco con sé. |

### I Tornanti (`b_livello1`)

Montagna. Segreti di oggi: 9.

![I Tornanti](mappa-segreti/piante/b_livello1.webp)

| | Che cosa | Dove (x, y) | Quando | Idea |
|---|---|---|---|---|
| 1 | Dischi, campana dietro l’angolo | 125, 8 | prima partita | Fra un tornante e l'altro: il disco rimbalza tra le due rampe. |
| 2 | Eco, scala di cristallo | 155, 21 | **solo ripartenza** | Scala di cristallo sul pianoro alto. |
| 3 | **Lezione: Valanga** | 196, 8 | prima partita | In fondo al ghiaione: nel livello in cui nasce la Valanga, il vaso ne insegna la regola.<br>Diventa la lezione della Valanga: appena Nives ha l'arma, accanto al vaso compare la sua ombra e mostra il colpo che rotola e lo rompe. |
| 4 | Torcia, specchi e lanterna | 262, 20 | prima partita | Una lanterna oltre la conca: la luce ci arriva con due specchi. |
| 5 | Segreto normale | 326, 16 | prima partita | Una cavità dentro la salita, dietro una parete falsa. |
| 6 | Folgore, meccanismo spento | 371, 18 | **solo ripartenza** | Un argano spento prima del ponte di corda.<br>*Francesco: cosa attiva?*<br>Cala una passerella sotto il ponte di corda, fino a una mensola con lo scrigno. L'argano e la mensola stanno nella stessa inquadratura. |

### Le Teleferiche (`b_livello2`)

Montagna. Segreti di oggi: 9.

![Le Teleferiche](mappa-segreti/piante/b_livello2.webp)

| | Che cosa | Dove (x, y) | Quando | Idea |
|---|---|---|---|---|
| 1 | Valanga, vaso pesante | 126, 5 | prima partita | In fondo alla discesa ripida della stazione di valle. |
| 2 | Calamita, grata di ferro | 148, 4 | **solo ripartenza** | Una grata nel pavimento della seconda stazione. |
| 3 | Folgore, meccanismo spento | 178, 6 | **solo ripartenza** | Il motore del primo pilone: riacceso, fa arrivare una cabina in più. |
| 4 | Segreto normale | 289, 13 | prima partita | Dietro una cornice della prima cresta ventosa. |
| 5 | Dischi, campana dietro l’angolo | 300, 8 | prima partita | Nella fenditura fra due guglie: il disco scende rimbalzando da una parete all'altra. |
| 6 | Eco, scala di cristallo | 353, 0 | **solo ripartenza** | Scala di cristallo ai piedi dell'ultimo pilone. |

### La Cresta Bianca (`b_livello3`)

Montagna. Segreti di oggi: 9.

![La Cresta Bianca](mappa-segreti/piante/b_livello3.webp)

| | Che cosa | Dove (x, y) | Quando | Idea |
|---|---|---|---|---|
| 1 | Valanga, vaso pesante | 109, 0 | prima partita | In fondo alla prima discesa gelata. |
| 2 | Eco, scala di cristallo | 246, 0 | **solo ripartenza** | Scala di cristallo all'inizio delle lastre. |
| 3 | Calamita, grata di ferro | 274, 2 | **solo ripartenza** | Una grata nel gradino di roccia. |
| 4 | Folgore, meccanismo spento | 303, 9 | **solo ripartenza** | Un argano in cima: riacceso, scopre una cengia. |
| 5 | Segreto normale | 318, 10 | prima partita | Sopra la tettoia di ghiaccio, da raggiungere saltando dalla cima. |
| 6 | Dischi, campana dietro l’angolo | 518, -28,6 | prima partita | Sotto la volta bassa della discesa finale. |
| 7 | **Passaggio obbligato: Valanga** | 543, -34 | prima partita | Un vaso enorme chiude la strada verso il boss. Solo la Valanga lo rompe. Chi non ha ancora l'arma legge quanti pezzi mancano e torna indietro a piedi: le lanterne ancora spente brillano. |

### La Gola Buia (`c_livello1`)

Grotta. Segreti di oggi: 9.

![La Gola Buia](mappa-segreti/piante/c_livello1.webp)

| | Che cosa | Dove (x, y) | Quando | Idea |
|---|---|---|---|---|
| 1 | Folgore, meccanismo spento | 6, 0 | **solo ripartenza** | La lampada spenta del campo degli esploratori: accesa, mostra una nicchia. |
| 2 | Valanga, vaso pesante | 30, -3 | prima partita | In fondo alla prima discesa. |
| 3 | Torcia, specchi e lanterna | 170, 3,5 | prima partita | Sopra il vuoto, dietro le stalattiti: la luce ci arriva con due specchi. |
| 4 | **Lezione: Eco** | 196, -1,5 | prima partita | Lezione dell'Eco: una lastra di cristallo spenta all'orlo della gola. L'ombra di Nives la fa suonare e la lastra diventa solida. Deve rispondere già all'Eco di livello I. |
| 5 | Calamita, grata di ferro | 247, -10 | **solo ripartenza** | Una grata prima del passaggio basso della gola. |
| 6 | Segreto normale | 303, -5 | prima partita | In una nicchia lungo la risalita dalla gola. |
| 7 | Dischi, campana dietro l’angolo | 330, -6 | prima partita | Fra due pilastri sul baratro, più in basso del bordo. |

### Il Bosco Pallido (`c_livello2`)

Grotta. Segreti di oggi: 9.

![Il Bosco Pallido](mappa-segreti/piante/c_livello2.webp)

| | Che cosa | Dove (x, y) | Quando | Idea |
|---|---|---|---|---|
| 1 | Dischi, campana dietro l’angolo | 160, 13 | prima partita | Sotto la volta sospesa, nell'angolo. |
| 2 | Eco, scala di cristallo | 183, 21,5 | prima partita | Scala di cristallo sul ripiano più alto. |
| 3 | Valanga, vaso pesante | 234, 9 | prima partita | In fondo alla discesa verso le radici. |
| 4 | Torcia, specchi e lanterna | 246, 11,5 | prima partita | Nella galleria buia: due specchi aggirano la volta che scende. |
| 5 | Segreto normale | 272, 9 | prima partita | Dietro un fungo, all'uscita dalla galleria delle radici. |

### Il Geode (`c_livello3`)

Grotta. Segreti di oggi: 9.

![Il Geode](mappa-segreti/piante/c_livello3.webp)

| | Che cosa | Dove (x, y) | Quando | Idea |
|---|---|---|---|---|
| 1 | Torcia, specchi e lanterna | 222, 2 | prima partita | Gli specchi che già deviano i colpi potrebbero piegare anche la luce. |
| 2 | Valanga, vaso pesante | 380, -2 | prima partita | In fondo allo scivolo d'agata. |
| 3 | Segreto normale | 392, -2 | prima partita | Fra le punte di cristallo, prima della traversata. |
| 4 | Dischi, campana dietro l’angolo | 448, 11,5 | prima partita | Nell'angolo alto, appena entrati nel cuore del geode. |
| 5 | **Passaggio obbligato: Eco** | 496, -1 | prima partita | Una parete di cristallo chiude la strada verso il boss. Solo l'Eco la fa vibrare fino ad aprirla. Chi non ha ancora l'arma legge quanti pezzi mancano e torna indietro a piedi: le lanterne ancora spente brillano. |

### Le Dune Lucide (`d_livello1`)

Deserto di vetro. Segreti di oggi: 10.

![Le Dune Lucide](mappa-segreti/piante/d_livello1.webp)

| | Che cosa | Dove (x, y) | Quando | Idea |
|---|---|---|---|---|
| 1 | Valanga, vaso pesante | 45, -3 | prima partita | In fondo alla prima discesa di vetro. |
| 2 | Torcia, specchi e lanterna | 172, 6 | prima partita | Una lanterna oltre la conca: la luce ci arriva con due specchi. |
| 3 | Dischi, campana dietro l’angolo | 215, -3 | prima partita | Fra due pilastri, sotto il bordo. |
| 4 | **Lezione: Folgore** | 258, 1,3 | prima partita | Una folgorite spenta: accesa, fonde una passerella nella sabbia.<br>Diventa la lezione della Folgore: l'ombra di Nives mostra come accendere la folgorite, e la passerella si forma davanti a chi guarda. |
| 5 | Segreto normale | 295,5, -9 | prima partita | Su una mensola sotto il bordo del vetro. |

### Il Bosco dei Fulmini (`d_livello2`)

Deserto di vetro. Segreti di oggi: 11.

![Il Bosco dei Fulmini](mappa-segreti/piante/d_livello2.webp)

| | Che cosa | Dove (x, y) | Quando | Idea |
|---|---|---|---|---|
| 1 | Valanga, vaso pesante | 113, 1 | prima partita | In fondo alla prima discesa. |
| 2 | Dischi, campana dietro l’angolo | 178, 21,6 | prima partita | Sotto l'arco della rovina in cima. |
| 3 | Segreto normale | 271, 20 | prima partita | In cima al masso sospeso. |
| 4 | Torcia, specchi e lanterna | 302, 18 | prima partita | Oltre i pilastri: la luce ci arriva con due specchi. |

### La Cattedrale del Vento (`d_livello3`)

Deserto di vetro. Segreti di oggi: 9.

![La Cattedrale del Vento](mappa-segreti/piante/d_livello3.webp)

| | Che cosa | Dove (x, y) | Quando | Idea |
|---|---|---|---|---|
| 1 | Valanga, vaso pesante | 83, 1 | prima partita | In fondo alla discesa dopo le prime arcate. |
| 2 | Eco, scala di cristallo | 212, -1 | prima partita | Scala di cristallo accanto alle vele. |
| 3 | Dischi, campana dietro l’angolo | 258, 3 | prima partita | Fra due colonne, sotto il bordo. |
| 4 | Folgore, meccanismo spento | 275, 14 | prima partita | Una canna spenta: riaccesa, soffia una corrente nuova. |
| 5 | Segreto normale | 315,5, 11,5 | prima partita | Sulla mensola sotto la volta delle lenti. |
| 6 | Torcia, specchi e lanterna | 332, 12 | prima partita | Le lenti che già ci sono possono rinforzare la luce della Torcia. |
| 7 | **Passaggio obbligato: Folgore** | 496, -1 | prima partita | Un portone col meccanismo spento chiude la strada verso il boss. Solo la Folgore lo riaccende. Chi non ha ancora l'arma legge quanti pezzi mancano e torna indietro a piedi: le lanterne ancora spente brillano. |

### I Tetti Sepolti (`e_livello1`)

Città riemersa. Segreti di oggi: 10.

![I Tetti Sepolti](mappa-segreti/piante/e_livello1.webp)

| | Che cosa | Dove (x, y) | Quando | Idea |
|---|---|---|---|---|
| 1 | Valanga, vaso pesante | 40, 0 | prima partita | Ai piedi del primo tetto. |
| 2 | Torcia, specchi e lanterna | 61, 1,2 | prima partita | Nella soffitta: due specchi portano la luce nell'angolo buio. |
| 3 | Segreto normale | 199, 10,4 | prima partita | Sul tetto della loggia. |
| 4 | Folgore, meccanismo spento | 253,5, 4 | prima partita | I lampioni spenti della piazza: riaccesi, mostrano una finestra aperta.<br>*Francesco: questo meccanismo attiva un argano che apre una botola che permette a nives di percorrere una strada rotolando che sbuca nella grotta nascosta dove ci sono i "segreti di oggi". Nel percorso troverà energia e punti.*<br>Scritto come vuoi tu: i lampioni riaccesi muovono l'argano, l'argano apre la botola e Nives percorre la galleria rotolando, fra energia e punti. Come grotta nascosta ho inteso la stanza dietro il quadrante dell'orologio (x 278), che oggi è il segreto più vicino: la galleria passa sotto la piazza e risale lì. Se pensavi a un'altra stanza, scrivilo qui. |
| 5 | Dischi, campana dietro l’angolo | 286, 12,3 | prima partita | Dentro la torre dell'orologio, dietro il quadrante. |
| 6 | **Lezione: Calamita** | 371, 10,4 | prima partita | Lezione della Calamita: davanti alla grata che c'è già, l'ombra di Nives mostra come sollevarla. |

### Le Condotte (`e_livello2`)

Città riemersa. Segreti di oggi: 10.

![Le Condotte](mappa-segreti/piante/e_livello2.webp)

| | Che cosa | Dove (x, y) | Quando | Idea |
|---|---|---|---|---|
| 1 | Valanga, vaso pesante | 10, 0 | prima partita | Sul piano, prima del gradino: qui basta tirare dritto. |
| 2 | Torcia, specchi e lanterna | 50, 1,5 | prima partita | Nel condotto sotto il pavimento: due specchi seguono le curve. |
| 3 | Dischi, campana dietro l’angolo | 121, 9 | prima partita | Dentro il tubo: il disco rimbalza fino in fondo. |
| 4 | Eco, scala di cristallo | 221, 7 | prima partita | Scala di cristallo nella sala delle pompe. |
| 5 | Segreto normale | 233,5, 7 | prima partita | Nell'angolo cieco in fondo alla sala delle pompe. |
| 6 | Folgore, meccanismo spento | 251, 17 | prima partita | Una pompa ferma: riaccesa, apre uno sfiato verso l'alto.<br>*Francesco: questo sfiato farà raggiungere una piattaforma altrimenti non raggiungibile con un bonus energia, se su questa piattaforma il giocatore usarà ECO troverà un'altra scala di cristallo, sopra la quale si troverà una vita extra.*<br>Scritto come vuoi tu: lo sfiato porta a una piattaforma con energia; da lì l'Eco fa suonare una seconda scala di cristallo, e in cima c'è una vita. Servono Folgore ed Eco insieme, quindi due dei quattro posti. |

### Il Cantiere (`e_livello3`)

Città riemersa. Segreti di oggi: 10.

![Il Cantiere](mappa-segreti/piante/e_livello3.webp)

| | Che cosa | Dove (x, y) | Quando | Idea |
|---|---|---|---|---|
| 1 | Dischi, campana dietro l’angolo | 112, 13 | prima partita | Nell'angolo alto dell'officina, dietro la prima pressa. |
| 2 | Folgore, meccanismo spento | 157, 3 | prima partita | Il forno fra i due camini: riacceso, muove un nastro fermo. |
| 3 | Torcia, specchi e lanterna | 402, 0,8 | prima partita | Nel condotto lungo: la luce ci arriva con due specchi. |
| 4 | Segreto normale | 492, 11,6 | prima partita | Sotto il ponteggio, prima della discesa nel bacino. |
| 5 | Valanga, vaso pesante | 528, -1 | prima partita | In fondo alla lunga discesa del bacino. |
| 6 | **Passaggio obbligato: Calamita** | 535, -1 | prima partita | Una grata di ferro chiude la strada verso il boss. Solo la Calamita la solleva. Chi non ha ancora l'arma legge quanti pezzi mancano e torna indietro a piedi: le lanterne ancora spente brillano. |
