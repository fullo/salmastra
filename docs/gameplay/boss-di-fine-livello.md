# Boss di fine livello: quanto devono costare

Regola di Francesco: un boss di fine livello deve costare **almeno una vita** al giocatore medio, non basta che lo ferisca.
Resta sempre vincibile con le tre vite di partenza. Vale per i boss intermedi dei biomi B-E; i quattro grandi boss
(Gipeto, Talpa, Vipera, Piovra) e il bioma A hanno la loro taratura.

## Come si regola

Ogni boss di fine livello dichiara `durezza`, la quota di danno dei suoi colpi (`_quota_boss()` in
`scripts/giocatrice.gd`). Chi non la dichiara usa `DANNO_COI_BOSS`, cioè metà. Un boss nuovo si tara così:

1. le mosse devono avere un preavviso leggibile: l'esperto deve poterle evitare quasi tutte;
2. poi si sceglie la durezza, finché il medio perde una o due vite con la sola Rosa.

La Salamandra non dichiara nulla: costava già una o due vite.

## Mosse cambiate

- **Testuggine**: la ghiaia ora mira a Nives e ricade a passi regolari, con un varco fra un sasso e l'altro; ogni manciata
  parte quando la precedente è già a terra. La macina prende velocità prima. Ogni ribaltata toglie al più 20 (erano 30).
- **Opilione**: prima delle lance si scosta di lato e una lancia interna punta Nives, il posto sicuro resta sotto il corpo.
  Preavviso più corto, due scosse di stalattiti invece di una, passeggiata più svelta e subito dopo le prime lance.
- **Mantide** e **Gru**: pause più brevi; la Gru avverte un po' meno prima del becco e del gancio e lancia una salva in più.
- Gli altri: solo durezza e, dove lo scontro finiva troppo presto, un po' di vita in più.

## Misure

Vite perse per scontro, tutti vinti. Medio: cinque scontri con la sola Rosa, da due a cinque con l'arma adatta.
Principiante: due o tre. Esperto: due o tre. Difficile e inferno: da uno a cinque scontri dell'esperto.

| Boss | Durezza | Medio, Rosa | Medio, arma adatta | Principiante | Esperto | Difficile | Inferno |
|---|---|---|---|---|---|---|---|
| Testuggine della Frana | 1,1 | 1-3 | 1-2 | 2-4 | 0-1 | 1 | 9 |
| Cabina Madre | 0,95 | 1 | 1-2 | 3-5 | 1-2 | 1 | 5 |
| Opilione delle Volte | 1,2 | 1-2 | 1-2 | 2-3 | 0 | 1 | 5 |
| Agarico Vecchio | 0,75 | 1 | 1 | 2-3 | 0 | 1 | 13 |
| Cervo Volante di Quarzo | 0,85 | 1-2 | 2-3 | 2 | 0-1 | 3-5 | 10-11 |
| Formicaleone | 1,25 | 1-2 | 0-1 | 4-5 | 0 | 3 | 10 |
| Scorpione Parafulmine | 0,95 | 1 | 1 | 2 | 0 | 1 | 6 |
| Mantide di Vetro | 1,15 | 1-2 | 1-2 | 2-3 | 0 | 0-2 | 6-10 |
| Battitore d'Ore | 1,0 | 1-2 | 1 | 3-5 | 0 | 0 | 1 |
| Siluro | 1,0 | 1-2 | 0-1 | 1-3 | 0 | 1 | 5 |
| Gru | 1,15 | 1-2 | 1-2 | 3-7 | 1 | 2 | 8-10 |

Con l'arma adatta il medio a volte se la cava senza perdere vite contro Formicaleone e Siluro: è il premio per averla
scelta. Con la sola Rosa la Testuggine una volta su cinque gliene costa tre, cioè la partita: è la più severa. Il principiante spesso esaurisce le tre vite e ricomincia lo scontro: il gioco è pensato dal medio in su.

**Cervo in inferno** (Francesco: «poco più semplice di ora, ma comunque complesso»): una volta su tre che stringe Nives contro
la parete, il volo torna in mezzo alla sala invece di piombarle addosso. All'esperto costa 10-11 vite, prima 15-16. Le 96-97
misurate in origine erano un errore del giocatore simulato, che teneva premuto il salto e poi non saltava più.

Comandi per ripetere le misure: [modalita.md](modalita.md).
