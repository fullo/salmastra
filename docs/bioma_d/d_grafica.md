# Bioma D: la grafica e il ritaglio

- Tavolozza: rosa polvere, malva fumo, ambra miele, arancio bruciato, ocra, prugna, bianco sale.
  **Niente verde, turchese o blu.** Il livello 2 è più scuro, il 3 e lo stage più caldi.
- **Il vetro è sempre disegnato opaco**: se fosse trasparente, il verde dello sfondo resterebbe dentro
  gli sprite dopo il ritaglio.
- Fondali di tono medio-scuro, perché Nives e i colpi chiari si leggano bene.
- Stile, sfondo verde, nemici rivolti a sinistra e boss a pezzi come nei biomi precedenti.
- Prompt: [prompt/](prompt) (44 tavole). Immagini originali: cartella del progetto,
  `salmastra/bioma-d/<tappa>/originali/`.

## Note per il ritaglio

Le 44 tavole sono in `salmastra/bioma-d/<tappa>/originali/`, con i nomi usati in
[prompt/](prompt); `raccolta-bioma-d.jpg` le mostra tutte insieme.

- **Sfondo diverso nelle tavole 05-08** (`stercorario`, `locusta`, `geco`, `formicaleone-riferimento`):
  verde spento, circa (69, 124, 69), invece di (0, 255, 0). È uniforme: basta usare quel colore come
  chiave.
- Le tavole 01-08 sono a metà risoluzione (1344x756, fondali 2048x512): bastano per il gioco, ma la
  scala di ritaglio va calcolata tavola per tavola.
- Aloni sfumati sul verde: cuore acceso in `mantide-pezzi`, bulbo e scintille in `scorpione-*`, scariche
  in `lucciola-tavola` e `tavola-fulmini`, sacca accesa in `vipera-fase3`. Vanno scartati i pixel
  mescolati col verde.
- `scorpione-pezzi`: il segmento grande della coda ha un buco da cui si vede il verde. Usare quello medio
  ingrandito.
- `tavola-vento`: il quarto stato della bocca d'aria è tagliato in alto; sopra va la colonna di vento.
- `stage-boss/fondale-duna` e `fondale-citta` hanno la stessa inquadratura: si passa dall'uno all'altro
  quando la duna crolla.
- `formicaleone-pezzi`: la testa ha due attacchi vuoti per le mandibole; usare la riga 2 (vicine chiare,
  lontane scure). La sacca d'ambra va posata dietro la testa, come in `formicaleone-momenti`.
- `vipera-fase2`: la colonna è disegnata insieme alla Vipera; quando cade (riga 4) la colonna non c'è
  più e va messa quella di `stage-boss/elementi`.
- In `prime-versioni/` ci sono le due tavole poi corrette: non usarle.
- In `altre-versioni/` ci sono i doppioni non usati di 10, 11, 12 e 13.
