# Ripartenza: ricominciare con le armi trovate

Chi finisce il gioco può ricominciare da capo, a un livello superiore, con tutte le armi trovate e al livello raggiunto (Francesco,
2 gennaio 2027). Alcuni segreti dei primi sette livelli si aprono solo allora.

## Come funziona

- A gioco finito la pagina delle modalità si apre su **Con le tue armi**. La modalità è quella dopo la più dura già finita:
  dal normale si passa al difficile, dal difficile all'inferno. Sotto restano le partite da capo, senza armi.
- **Si conservano** le armi, i loro livelli, i pezzi di quelle incomplete e la capienza della lanterna. **Ripartono da zero** vite,
  punti, segreti e frammenti della lente.
- Con più di quattro armi si sceglie subito l'arsenale. Entrando in un bioma, la sua arma lasciata da parte torna in mano, perché
  serve per arrivare al boss; se diventano cinque se ne mette via un'altra.
- La Rosa resta al V anche nel primo bioma.
- **Premi**: prima i pezzi delle armi che mancano, poi i potenziamenti. Se l'arma è già al massimo, energia e 1000 punti. Nessun quarto livello.
- Le ombre che insegnano le mosse e le armi non compaiono più.
- Chi finisce di nuovo con meno armi, o più deboli, tiene il meglio delle due partite.

Le armi passano da `user://traguardi.cfg` (`Traguardi.lascia`, `Traguardi.eredita`) a `Partita.riparti`. `Partita.ripartenza` conta
quante volte si è ricominciato. Chi aveva finito il gioco prima di questa versione non ha armi da conservare: vede la voce dopo averlo finito ancora.

## I venti segreti

Alla prima partita si vedono ma non si aprono, e non entrano nel conto dei segreti del livello. Nessun cartello li spiega. Ogni
meccanismo muove qualcosa nella stessa inquadratura, così si capisce che cosa si è aperto.

| Livello | Valanga, vaso | Eco, scala di cristallo | Folgore, meccanismo | Calamita, grata |
|---|---|---|---|---|
| A1 | x 68, ai piedi della prima duna | x 138, nella pianura | x 645, ai piedi della torre: cala un pianale con lo scrigno | |
| A2 | x 102, in fondo alle terrazze | | x 313, la gru: cala una cassa, che si apre | x 383, nel molo |
| A3 | x 79, sotto la duna grande | x 486, prima dell'ammiraglia | x 354, il verricello: stende una passerella verso la mensola | x 184, nella prima stiva |
| B1 | | x 155, sul pianoro | x 375, prima del ponte di corda: abbassa un ponte levatoio e apre una nicchia sotto l'orlo | |
| B2 | | x 353, ai piedi dell'ultimo pilone | x 178, primo pilone: fa salire una cabina in più | x 148, nella seconda stazione |
| B3 | | x 245, all'inizio delle lastre | x 304, in cima: stende una passerella verso la cengia | x 277, nel gradino di roccia |
| C1 | | | x 6, la lampada del campo: mostra una nicchia | x 248, prima del passaggio basso |

- **Cristalli dell'Eco**: sempre in vista, spenti. Luccicano solo se Nives ha con sé l'Eco dal livello II, quello che li fa suonare.
- **Meccanismi della Folgore** (`scripts/argano.gd`, `LivelloBase._argano`): accanto c'è la stessa folgorite della lezione nelle Dune
  Lucide, che ogni tanto fa una scintilla.
- **Grate** (`scripts/grata.gd`, `LivelloBase._grata`): la stessa della città, sopra un vano in cui lo scrigno si intravede. Aperta, resta aperta.
- Servono quattro armi: Valanga, Eco, Folgore e Calamita. All'inizio di ogni livello dei primi due biomi un'officina permette di cambiarle ([arsenale.md](arsenale.md)).

## Prove

`tests/prova_ripartenza.gd`: che cosa si conserva, i premi, la voce del menu e ogni segreto aperto con la sua arma e i comandi veri, dopo aver
controllato che senza non si apre. Le scale dell'Eco stanno in `tests/prova_scale_d_eco.gd`. Per giocarli subito:
`--livello=a1 --da=640 --riparti` (vedi [provare-un-livello.md](../sviluppo/provare-un-livello.md)).
