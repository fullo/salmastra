# Bioma A, stage del boss: la lanterna del faro e il Paguro della Lente

Scena `scenes/stage_boss_a.tscn`, codice `scripts/stage_boss_a.gd` e `scripts/paguro.gd`. Energia per fase: 80, 70, 45.

## Le tre fasi

- **Fase 1**: carica laterale (dopo l'urto contro la parete resta stordito e il corpo si colpisce), mortai di cristallo (la lente è scoperta mentre spara), chela radente (si passa sotto solo rotolando).
- **Fase 2**: si ritira nella tempesta. Il pugno dell'ancora resta piantato e si colpisce; le falene che evoca, senza la Torcia, tornano alla sua lente e la feriscono; l'onda di sabbia si salta.
- **Fase 3**: il guscio si spacca, cadono due pilastri, il paguro si aggrappa alla parete. Il raggio della lente si evita dietro i pilastri, e subito dopo la lente è fragile. A vita finita cade a terra e non si difende più: il colpo finale è **una mina o un colpo a terra accanto alla lente**, gli spari rimbalzano. Dopo 4 secondi, o dopo tre spari a vuoto, compaiono una scritta coi tasti e l'ombra guida che posa la mina nel punto giusto.

Se Nives perde una vita durante lo scontro, l'arena si riapre e il paguro riprende dalla fase raggiunta.

## Prove

- `tests/prova_boss.gd`.
- `tests/prova_colpo_finale.gd`: Nives ripete la mossa dell'ombra coi tasti, sui due lati dell'arena.
