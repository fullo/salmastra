# Bioma B, stage del boss: la bocca della grotta e il Gipeto delle Frane

Scena `scenes/stage_boss_b.tscn`, codice `scripts/stage_boss_b.gd` e `scripts/gipeto.gd`. Energia per fase: 90, 80, 50.

L'arena ha un pavimento al centro e due pendii che salgono a due ripiani: i massi rotolano giù, e Nives può prendere la
rincorsa a sfera. I colpi della Valanga spaccano i massi e, lanciati dal pendio, fanno inciampare il Gipeto. Il cristallo nel
petto si colpisce solo quando è scoperto (anello che pulsa).

## Le tre fasi

- **Fase 1, il nido**: grida a cristallo scoperto e lascia cadere massi che attraversano l'arena. Dopo la picchiata il becco
  resta piantato a terra.
- **Fase 2, il vento**: il nido crolla e il Gipeto vola. Ventaglio di penne di pietra, raffica (a sfera si resiste), masso
  lasciato cadere sull'ombra.
- **Fase 3, la frana**: con l'ala rotta resta a terra. Balzi sull'ombra, martellata che manda due onde, grido che fa cadere
  sassi dal soffitto. Sfinito, si abbatte travolgendolo a sfera.

Sconfitto, la frana che chiude la grotta crolla e Nives entra nel bioma C.

## Prove

- `tests/prova_gipeto.gd`. Taratura e video: `tests/video_gipeto.gd`.
