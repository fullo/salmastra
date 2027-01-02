# Dal fondale del livello a quello del boss, e ritorno

Richiesta di Francesco (27 dicembre 2026): arrivando ai mostri il passaggio allo sfondo dell'arena era netto e disomogeneo.

## Che cosa succedeva

Misurato nelle 15 tappe con un boss di fine livello, correndo:

1. **La dissolvenza era corta**: da 0,5 a 1 secondo, e seguiva la posizione di Nives. Rotolando durava ancora meno e,
   se lei si fermava, i due fondali restavano mescolati a metà.
2. **Quando il boss si svegliava l'inquadratura saltava** in un solo fotogramma di 160-215 pixel in orizzontale e fino a
   113 in verticale, perché i limiti della telecamera cambiavano di colpo. Con lei saltava tutto il fondale.
3. **Dopo la vittoria** lo stesso salto (65-105 pixel) si ripeteva nelle quattro tappe in cui si prosegue a piedi: La
   Cresta Bianca, Il Geode, La Cattedrale del Vento, Il Cantiere.
4. **Nella flotta arenata** la bufera cancellava la trasparenza del ponte dell'ammiraglia: compariva senza dissolvenza.
5. **Fra una tappa e l'altra** la schermata di fine livello lasciava il posto alla tappa nuova di colpo.

## Come funziona ora

- `LivelloBase._sfuma_fondale(delta, dentro)`: dissolvenza a tempo, `DISSOLVENZA` = 2,5 secondi, morbida all'inizio e alla
  fine. Parte `ANTICIPO_ARENA` = 17 unità prima dell'arena: di corsa finisce quando il boss si sveglia. Se Nives riparte
  da una lanterna il fondale è subito quello giusto.
- `LivelloBase._plana`: se un livello cambia i limiti della telecamera, l'inquadratura raggiunge il posto nuovo in
  `PLANATA` = 1,4 secondi. I livelli continuano a scrivere `camera.limit_*` come prima.
- `gioco.gd`: fra due tappe mezzo secondo per spegnersi e uno per riaccendersi (`_al_buio`, `_dal_buio`).

I cinque stage dei mega boss hanno un fondale solo dall'inizio; i suoi cambi (il muro che si apre, la duna che crolla)
fanno parte della scena e non sono stati toccati.

Prova: `godot --headless --path . --fixed-fps 60 -s tests/prova_fondale_arena.gd` (`LIVELLO=<tappa>` per una sola).
