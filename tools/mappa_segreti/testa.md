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

In tutto: {n} segreti normali nuovi e {a} legati a un'arma, di cui {prima} già apribili alla prima partita e {d} solo ricominciando.

Coordinate in unità di gioco (29 pixel), y verso l'alto.

## Rifare la mappa

Gli strumenti sono in `tools/mappa_segreti/`: `estrai.gd` legge i livelli, `disegna.gd` ne disegna le piante, `prepara.py` unisce
proposte, risposte e voti (`proposte.py`, `risposte.py`, `voti.json`), `documento.py` scrive questo file. Lavorano in `/tmp/mappa`.

## I livelli
