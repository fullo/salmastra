# Modalità: normale, difficile, inferno

«Difficile» e «inferno» si aprono finendo il gioco: da allora «Nuova partita» e «Ricomincia» chiedono in quale modalità
giocare. Il normale non cambia.

| | Normale | Difficile | Inferno |
|---|---|---|---|
| Punti ferita di mostri e boss | come sempre | doppi | tripli |
| Velocità dei mostri | come sempre | +10% | +10% |
| Danno subito | come sempre | +25% | ogni ferita è mortale |
| Segni a terra | fino al colpo | svaniscono dal 55% al 75% del preavviso | come nella difficile |
| Tempo per tappa | 15 minuti | 30 | 45 |

I numeri stanno in `Partita.MODALITA` (`scripts/partita.gd`).

- **Velocità**: i mostri vivono in un tempo proprio, `delta = Partita.passo(delta)`, e gli sprite hanno `speed_scale`
  moltiplicato per `Partita.ritmo`. Passi, animazioni, preavvisi e colpi accelerano insieme, quindi i piedi non
  scivolano. Una sottoclasse che chiama `super._physics_process(delta)` non deve scalare il delta una seconda volta.
- **Punti ferita**: `Partita.vita_mostro(n)`. Le soglie si scrivono come frazioni di `vita_max`. Il limite di danno per
  ogni apertura dei boss resta quello del normale: lo scontro dura di più, il ritmo non cambia. Vale anche per le
  ferite che fanno cadere la Vipera dalla colonna.
- **Danno**: `Partita.danno_mostro(q)`, applicato in `giocatrice.ferisci`. Vale anche per punte, presse e scariche. Le
  cadute nel vuoto costano una vita in ogni modalità.
- **Segni a terra**: chi li disegna moltiplica la trasparenza per `Partita.segno(k)`, con `k` da 0 a 1.
- **Tempo**: `Partita.tempo_limite()`. Senza, contro un boss dai punti ferita tripli scadrebbe prima della fine.
- **Pericoli del livello** (massi, condotte, presse, raffiche): non accelerano.
- **Che cosa si è finito** sta in `user://traguardi.cfg` (`scripts/traguardi.gd`), separato dalla partita, che a gioco finito
  si cancella. Chi aveva finito il gioco prima delle modalità si riconosce dalla Piovra segnata nell'enciclopedia.

Per provarle senza finire il gioco: `godot --path . --modalita` (oppure l'app con `--modalita`).

## Prove

`tests/prova_modalita.gd`. Con `MODALITA=difficile` o `MODALITA=inferno` ogni altra prova gira in quella modalità, ma
molte controllano numeri del normale e in difficile falliscono per questo.

Durata degli scontri coi mega boss, col giocatore simulato che non viene mai colpito:

| | Normale | Difficile | Inferno |
|---|---|---|---|
| Gipeto | 3:43 | 7:21 | 10:11 |
| Talpa | 3:55 | 7:37 | 11:18 |
| Vipera | 3:36 | 8:07 | 11:00 |
| Piovra | 3:08 | 6:32 | 10:28 |

Colpi compresi, vite che il giocatore simulato «esperto» lascia nello stesso scontro (due partite per modalità dura, una
in normale):

| | Normale | Difficile | Inferno |
|---|---|---|---|
| Agarico | 0 | 1 | 15-17 |
| Scorpione | 0 | 0 | 4 |
| Siluro | 0 | 0 | 2-4 |
| Gipeto | 1 | 5 | 40-43 |
| Talpa | 1 | 1-2 | 16-17 |
| Vipera | 1 | 5-6 | 53-55 |
| Piovra | 0 | 3 | 25-26 |

Il giocatore simulato ha riflessi buoni ma non impara: è una misura per confrontare le modalità, non per dire che un
boss sia impossibile. Il Battitore non costa vite nemmeno in difficile; in inferno la sua prova si ferma alla prima vita
persa. Gli altri boss non sono stati misurati.

Si rifanno con `LIMITE=3000 MODALITA=difficile`, mettendo `nives._invulnerabile = 9999.0` in `_salvagente`, e `tests/video_gipeto.gd`, `video_talpa.gd`, `video_vipera.gd`,
`video_piovra.gd`; per i boss di livello, `SFIDA=n PROFILO=esperto` con `prova_c_boss2.gd` e simili.
