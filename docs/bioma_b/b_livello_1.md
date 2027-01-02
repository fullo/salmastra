# Bioma B, livello 1: I Tornanti

Scena `scenes/b_livello1.tscn`, codice `scripts/b_livello1.gd`. La salita dai relitti trascinati a monte fino alla prima
cresta: i pendii lunghi danno slancio alla sfera in discesa. Coi segreti si ricompone la **Valanga** (3 pezzi). Coordinate
in unità (U = 29 px).

## Zone

1. **Le pendici dei relitti** (x -14..110): prime salite, la discesa lunga e il salto del crepaccio.
2. **I tornanti** (x 110..176): rampe a zig-zag, massi che rotolano giù dalla cima.
3. **La frana** (x 176..284): ghiaione che cede sotto i piedi, sassi dal costone (un'ombra a ellisse sul pendio li annuncia e
   all'impatto è larga quanto il sasso).
4. **Le prime creste** (x 284..408): ponti di corda, creste strette, l'ultimo pianerottolo.

Poi l'arena (x 408..436), una lastra di roccia che sale a destra.

## Nemici comuni del bioma (`scripts/montagna/creatura_montagna.gd`)

- **Ariete di sale**: raspa il terreno, poi carica seguendo i pendii. Se sbatte contro una parete resta stordito.
- **Riccio di pietra**: si chiude a palla e su un pendio rotola a valle sempre più veloce.
- **Gracchio dei sassi**: lascia cadere un sasso quando passa sopra Nives, poi attacca in picchiata.

## Boss intermedio: la Testuggine della Frana (`scripts/montagna/testuggine.gd`, vita 110)

Sta in alto sulla lastra, e tutto ciò che lancia rotola verso Nives.

- **Massi**: scuote il guscio e li fa cadere; si saltano o si spaccano.
- **Ghiaia**: sputa un ventaglio di sassi.
- **Macina**: scende rotolando nel guscio e travolge chi resta a terra, anche a sfera; ci si ripara sul cornicione a sinistra.
  Contro la parete si ribalta e scopre il cuore di cristallo, il punto debole; l'urto fa cadere due sassi, annunciati dalla loro ombra.
  Torna in cima una volta rotolando e una camminando: a piedi è più lenta (circa 7 secondi invece di 4) e la testa resta fuori.

## Prove

- `tests/prova_b_livello1.gd`. Partita dimostrativa: `tests/video_b1.gd`.
