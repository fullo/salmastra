# La telecamera nei salti

Alcuni giocatori (2 gennaio 2027) hanno segnalato un po' di nausea: l'inquadratura inseguiva per intero ogni salto e
tutta la scena andava su e giù. Francesco ha scartato la telecamera ferma (toglie stile al gioco, sale a scatti e nasconde
lanterne e segreti in alto) e ha scelto che segua sempre Nives, spostandosi meno. Vale per tutti, senza voce nelle Opzioni.

| | Prima | Ora |
|---|---|---|
| Salto semplice (Nives sale di 79 pixel) | 69 | 39 |
| Doppio salto (Nives sale di 138 pixel) | 129 | 93 |

- `LivelloBase.quanto_sale`: la parte seguita cresce con l'altezza (`SEGUE_BASSO`, `SEGUE_ALTO`), così il doppio salto
  serve ancora a guardare in alto.
- Sotto lo stacco, dopo un salto dal muro o dopo 1,3 secondi in aria (correnti, condotte, magneti) la si segue per intero.
- Le rocce in primo piano scorrono in orizzontale il 5% più del terreno, non più il 20-25%.
- I mattoni della torre del faro (livello 1) giravano con Nives e correvano quasi il triplo del terreno, mentre macchie e
  ombre dello stesso muro restavano ferme: Francesco, "fa venire mal di mare", "due effetti di parallasse sullo stesso
  muro". Ora il muro è un corpo solo e si muove col terreno. Regola: niente dietro al percorso scorre più del terreno, e
  in uno stesso muro tutto si muove insieme.
- **Per tappe nuove**: col doppio salto si vede fino a circa 290 pixel (10 unità) sopra l'appoggio. Lanterne e segreti
  da scoprire vanno tenuti sotto questa altezza; oggi il più alto sta a 261 pixel.

Prova: `tests/prova_telecamera.gd`. Ripresa: `tests/clip_parallasse.gd` con `SCENA=salti`, `salita` o `corsa`.
