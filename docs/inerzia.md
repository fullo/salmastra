# Inerzia a terra

Regola di Francesco (2 gennaio 2027): chi corre o rotola si ferma un passo dopo, chi cammina si ferma lì; l'inerzia
realistica vale da difficile in su. I valori stanno in `INERZIA` e `_presa()` (`scripts/giocatrice.gd`).

| | Prima | Normale | Difficile e inferno |
|---|---|---|---|
| Da ferma alla corsa piena | 0,12 s | 0,15 s | 0,23 s |
| Dalla corsa a ferma | 0,12 s, 10 pixel | 0,2 s, 20 pixel | 0,37 s, 37 pixel |
| Rialzandosi dal rotolamento | come dalla corsa | 34 pixel | 63 pixel |
| Da corsa a corsa opposta | 0,22 s | 0,28 s | 0,47 s |

- **Camminare** vuol dire un tocco breve, o la leva inclinata a metà: sotto l'80% della corsa non c'è slancio.
- **Mira ferma** punta i piedi e arresta subito, in ogni modalità.
- **Sull'orlo**, in normale, se la frenata lunga porterebbe nel vuoto si usa quella corta di prima. Da difficile in su no.
- **In aria** e **da sfera** non cambia nulla: salti e slanci hanno le misure di sempre.
- **Vetro** e **lastre di ghiaccio** conservano i loro valori, che restano i più scivolosi del gioco.
- **Aspetto**: la posa di frenata dura quanto la frenata, compare anche nell'inversione (il corpo guarda ancora dove sta
  andando) e i piedi sollevano uno sbuffo di polvere. Chi spara mentre frena tiene la posa di tiro.

Prova: `tests/prova_inerzia.gd`. Ripresa: `tests/clip_inerzia.gd`, con `MODALITA=difficile` per l'inerzia realistica.
