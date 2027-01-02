# Velo d'ombra: la Torcia apre la strada ai boss

Un giocatore ha attraversato il gioco di corsa, senza toccare nemici. Richiesta di Francesco (2 gennaio 2027): correre
deve restare possibile, «ma senza perdere alcune meccaniche principali di gioco». La Torcia è quindi necessaria sempre
per raggiungere i boss e non si può sostituire con un'altra arma. Negli altri biomi serve anche l'arma del bioma ([armi-di-bioma.md](armi-di-bioma.md)).

- **Dove**: sulla soglia delle venti arene, dove poi si chiude il cancello.
- **Come si apre**: la Torcia accende la lanterna che pende davanti, 0,35 secondi di luce, e il velo si dissolve. L'Eco,
  che accende le lanterne segrete, qui non basta. Una volta aperto resta aperto nella tappa, anche riprendendo la partita.
- **Chi non ha la Torcia** legge quanti pezzi gli mancano. Può succedere solo nel primo livello: da lì in poi ce l'hanno tutti.
- **Il ritorno**: accanto al velo della Sentinella, solo per chi è senza Torcia, c'è una galleria (ci si entra a sfera)
  che riporta alla rupe. Da lì in avanti ci sono quattro segreti, e per la Torcia bastano tre pezzi: nessuno resta bloccato.
- **Arsenale**: la Torcia conta fra le quattro armi e non si mette via ([arsenale.md](arsenale.md)).
- **Partite salvate prima**: chi era oltre il primo livello senza la Torcia la riceve; chi l'aveva messa via la riprende e,
  se le armi diventano cinque, ricompone l'arsenale.

## Punti

Tre quinti dai mostri, boss compreso, e due quinti dal tempo, con lo stesso totale di prima in ogni tappa (Francesco,
2 gennaio 2027). Nel primo livello, finito in 200 secondi: prima 20.550 punti dai mostri e 35.000 dal tempo; ora circa
33.300 e 22.200.

- `Partita.ripartisci_punti`, all'inizio della tappa, calcola per quanto si moltiplicano i punti di base dei mostri
  (`valore_mostri`, da 1,1 a 2,2) e quanto vale il tempo. Lo stesso mostro può quindi valere un po' di più o di meno in un altro livello.
- I punti di un mostro o di un boss passano sempre da `Partita.vale(base)`, anche quelli scritti sullo schermo. Un boss
  che non vale 20.000 va messo in `Partita.PUNTI_BOSS`.
- Il conto si fa su chi finisce in 200 secondi. Chi ci mette di più prende meno dal tempo, e per lui i mostri pesano oltre i tre quinti.
- Fuori dal conto, e uguali a prima: segreti, casse, premi e i punti per ogni colpo ai boss.
- La vita in più resta ogni 50.000 punti.

Prova: `tests/prova_punti.gd`.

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
