# Bioma E, stage del boss: Il Cimitero delle Macchine e la Piovra di Ruggine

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
