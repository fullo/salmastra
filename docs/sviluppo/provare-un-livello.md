# Provare un livello: l'avvio con `--livello`

`--livello=b3` fa cominciare «Nuova partita» da quel livello: la lettera è il bioma (a mare prosciugato, b montagna, c grotta,
d deserto, e città), il numero la tappa (1-3 i livelli, 4 il boss). La partita salvata non viene letta né toccata.
È la stessa sigla che si legge in gioco a sinistra del punteggio (`b-3`).

```sh
open -n Salmastra.app --args --livello=b3 --da=530    # macOS, dal Terminale, nella cartella dell'app
godot --path . --livello=b3 --da=530                  # dal progetto
```

- `--da=530` parte dall'ultima lanterna di ripartenza prima di quel punto (le misure sono quelle di [mappa-segreti.md](../gameplay/mappa-segreti.md)).
- `--arma` dà anche l'arma del bioma in corso. Senza, Nives ha solo quelle dei biomi già passati, al massimo quattro.

| Che cosa | Senza l'arma | Con l'arma |
|---|---|---|
| Segreti di chi ricomincia | `--livello=a1 --da=640` | `--riparti`: tutte le armi al massimo, si scelgono all'inizio (vale per ogni livello) |
| Lezione della Valanga | `--livello=b1 --da=245` | aggiungere `--arma` |
| Passaggio della Valanga | `--livello=b3 --da=538` | aggiungere `--arma` |
| Lezione dell'Eco | `--livello=c1 --da=180` | aggiungere `--arma` |
| Passaggio dell'Eco | `--livello=c3 --da=494` | aggiungere `--arma` |
| Lezione della Folgore | `--livello=d1 --da=346` | aggiungere `--arma` |
| Passaggio della Folgore | `--livello=d3 --da=494` | aggiungere `--arma` |
| Lezione della Calamita | `--livello=e1 --da=369` | aggiungere `--arma` |
| Passaggio della Calamita | `--livello=e3 --da=532` | aggiungere `--arma` |

Il codice è in `scripts/gioco.gd` (`livello_richiesto`, `_prepara_prova`). Prova: `tests/prova_avvio_livello.gd`.
