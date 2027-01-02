# Mappa dei segreti: progetto

Dove mettere i segreti nuovi nei 15 livelli, quelli da aprire con le armi e quelli per chi ricomincia a gioco finito.
Votata da Francesco il 2 gennaio 2027. **Nel gioco ci sono le lezioni, i passaggi
obbligati e il ritorno a piedi ([armi-di-bioma.md](armi-di-bioma.md)) e i 20 segreti «solo ripartenza» ([ripartenza.md](ripartenza.md)).** Lì ci sono
i posti definitivi, a volte un po' diversi da questi. I segreti normali e quelli d'arma della prima partita sono ancora un progetto.

Versione da esplorare, con filtri e ingrandimento: [mappa-segreti/index.html](mappa-segreti/index.html), da aprire in locale.

## Che cosa è deciso

- **Ricominciare a gioco finito.** Si riparte da capo, a un livello superiore, con le armi trovate e al livello raggiunto.
- **Premi della ripartenza.** I pezzi delle armi che prima mancavano, oppure energia e punti.
- **Arma del bioma obbligatoria.** Per finire un bioma bisogna averne completato l'arma: Torcia nel mare prosciugato (già
  così, [velo-d-ombra.md](velo-d-ombra.md)), Valanga in montagna, Eco nella grotta, Folgore nel deserto, Calamita in città. Nel terzo
  livello un passaggio, prima del boss, si apre solo con quell'arma. Cambia la regola di [arsenale.md](arsenale.md), per cui solo la Torcia è obbligatoria.
- **Lezione di ogni arma nuova.** Come all'inizio del gioco, l'ombra di Nives mostra che cosa fa l'arma, su un oggetto uguale a
  quelli che si incontreranno dopo.
- **Nessuno resta bloccato.** Nel terzo livello, se mancano pezzi, le lanterne col premio mandano un bagliore (solo luce, nessun
  suono). Chi arriva al passaggio senza l'arma legge che da lì non si passa ancora e rifà il livello al contrario, a piedi: niente galleria che
  riporta indietro. Ogni terzo livello ha tre lanterne col premio, e tre sono i pezzi; lungo il ritorno valgono anche i segreti mancati.
- **Rosa di schegge.** Niente segreti suoi: i 13 proposti chiedevano una sola raffica, e a Francesco l'idea non piace.
- **Causa ed effetto insieme.** Ogni meccanismo fa vedere subito che cosa ha aperto.
- **Cristalli dell'Eco.** Sono sempre in vista, spenti. Chi non conosce l'arma non deve capire a che servono; chi la conosce sì.

## Conseguenze da ricordare nello sviluppo

- L'arma del bioma non si può mettere via fino alla fine del bioma. Occupa uno dei quattro posti; la Torcia ha un tasto suo.
- Le lezioni devono funzionare con l'arma al livello I. Oggi le scale di cristallo rispondono all'Eco solo dal II.
- Le partite salvate prima di questa regola non hanno un trattamento speciale (Francesco, 2 gennaio 2027: i giocatori sono pochissimi).
- Alla ripartenza, un'arma del bioma lasciata fra quelle messe via va ripresa entrando nel suo bioma.
- Oggi un'arma al massimo non riceve niente da segreti e casse, e a gioco finito il salvataggio si cancella.
- Mine e colpo a terra rompono i blocchi fragili: i vasi della Valanga vanno esclusi.
- **I terzi livelli si percorrono nei due sensi**: fatto, e provato fino alla lanterna più lontana. Chi li cambia rilanci `tests/prova_armi_di_bioma.gd`.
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
