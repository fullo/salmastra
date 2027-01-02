# Bioma C: la grafica e il ritaglio

- Tavolozza: viola profondo, ardesia fredda, bianco sale, lilla; luce viola pallido dai cristalli e
  ambra dalle creature. **Nessuna luce verde o turchese**: si confonde con lo sfondo da ritagliare.
- Stile, sfondo verde, nemici rivolti a sinistra e boss a pezzi come nei biomi precedenti.
- Prompt e immagini originali: cartella del progetto, `salmastra/bioma-c/`.

## Note per il ritaglio

Le 43 tavole sono in `salmastra/bioma-c/<tappa>/originali/`, con i nomi usati in
[prompt/](prompt); `raccolta-bioma-c.jpg` le mostra tutte insieme.

- Guardano a destra e vanno specchiate: `vescia-tavola`, `agarico-riferimento`,
  `agarico-pezzi`. Le altre creature guardano già a sinistra.
- Ali del Cervo Volante: prenderle da `livello3/prime-versioni/cervo-pezzi.jpg`,
  perché nella tavola corretta sono tinte di verde. Tutto il resto da `originali/`.
- Aloni sfumati sul verde ancora presenti: `tavola-oggetti` (lanterne, cristallo
  acceso), `agarico-pezzi` (spore), `vescia-tavola` (nuvole), `opilione-momenti`,
  `cervo-momenti`, `talpa-fase2` e `talpa-fase3` (stella accesa). Vanno tolti nel
  ritaglio, scartando i pixel mescolati col verde.
- `agarico-momenti`: due nuvole di spore sono tagliate al bordo del riquadro; usare
  quelle intere di `tavola-funghi`.
- `stage-boss/fondale-chiuso` e `fondale-aperto` coincidono ai lati: si può passare
  dall'uno all'altro quando il muro crolla.
