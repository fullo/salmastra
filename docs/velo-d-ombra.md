# Velo d'ombra: la Torcia apre la strada ai boss

Un giocatore ha attraversato il gioco di corsa, senza toccare nemici. Richiesta di Francesco (2 gennaio 2027): correre
deve restare possibile, «ma senza perdere alcune meccaniche principali di gioco». La Torcia è quindi necessaria sempre
per raggiungere i boss e non si può sostituire con un'altra arma. È l'unica arma obbligatoria.

- **Dove**: sulla soglia delle venti arene, dove poi si chiude il cancello.
- **Come si apre**: la Torcia accende la lanterna che pende davanti, 0,35 secondi di luce, e il velo si dissolve. L'Eco,
  che accende le lanterne segrete, qui non basta. Una volta aperto resta aperto nella tappa, anche riprendendo la partita.
- **Chi non ha la Torcia** legge quanti pezzi gli mancano. Può succedere solo nel primo livello: da lì in poi ce l'hanno tutti.
- **Il ritorno**: accanto al velo della Sentinella, solo per chi è senza Torcia, c'è una galleria (ci si entra a sfera)
  che riporta alla rupe. Da lì in avanti ci sono quattro segreti, e per la Torcia bastano tre pezzi: nessuno resta bloccato.
- **Arsenale**: la Torcia conta fra le quattro armi e non si mette via (docs/arsenale.md).
- **Partite salvate prima**: chi era oltre il primo livello senza la Torcia la riceve; chi l'aveva messa via la riprende e,
  se le armi diventano cinque, ricompone l'arsenale.

## Punti

Tre quinti dai mostri, due quinti dal tempo (Francesco, 2 gennaio 2027). Prima ogni secondo avanzato valeva 50 punti: un
livello finito in 200 secondi ne dava 35.000, tutti i suoi mostri circa 10.000.

- Il bonus del tempo vale al massimo i due terzi dei punti dei mostri comuni della tappa, in proporzione al tempo
  avanzato (`Partita.bonus_tempo`). Nel primo livello: mostri 10.550, tempo fino a 7.030.
- Negli stage dei boss, dove i mostri comuni non ci sono, si conta il boss: 30.000, tempo fino a 20.000.
- I boss di fine livello e i segreti restano fuori dal conto: sono uguali per chi corre e per chi combatte.
- La vita in più arriva ogni 25.000 punti e non più ogni 50.000: con meno punti dal tempo, chi combatte ne avrebbe
  ricevute circa la metà.

## Nel codice

`scripts/velo.gd`, `scripts/lanterna_del_velo.gd`, `LivelloBase._velo(x0, y, scende)`. Ogni arena nuova ne vuole uno. `y` è il
pavimento da cui si tira; `scende` serve se quello dell'arena è più basso (il porto arenato).

Prova: `STAGE=<scena> tests/prova_velo.gd` (senza `STAGE`, tutte e venti). Foto: `tests/foto_velo.gd`.

## Giocatori simulati

Ricalibrati sulla partita di Francesco, che si dice medio-esperto e non perde vite fino al Paguro (`PROFILI` in
`tests/giocatori.gd`): schivate e riflessi migliori, le armi che si hanno davvero in ogni livello, niente salti oltre la
portata, cadute contate a parte perché spesso sono inciampi del simulato. `riparo` è la parte di ogni ferita che una persona
si sarebbe evitata: è un correttivo, non un comportamento.

Vite perse in combattimento prima del boss, nei tre livelli del mare prosciugato: principiante 0-5 per livello, medio 0-1,
esperto 0-1. Con `PACIFICO=1` il medio, senza sparare a nessun nemico, arriva a tutti e tre i boss con 0-1 vite perse: è ciò che
ha raccontato il giocatore. Le prove contro i boss non sono state toccate: Francesco li trova ben calibrati.
