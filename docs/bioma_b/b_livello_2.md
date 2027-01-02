# Bioma B, livello 2: Le Teleferiche

Scena `scenes/b_livello2.tscn`, codice `scripts/b_livello2.gd` e `scripts/teleferica.gd`. Impianti minerari abbandonati in
quota. Coordinate in unità (U = 29 px).

## Zone

1. **La stazione di valle** (x -14..137): il primo pilone da scalare, la prima cabina sopra il burrone, la discesa ripida che a
   sfera dà lo slancio per il salto lungo.
2. **Le funi sospese** (x 137..262): cabina, pinnacolo col pilone, benne che si rovesciano sotto i manutentori, il pianale
   lungo nel vento.
3. **Le creste del vento** (x 262..392): raffiche contro, guglie, la seconda discesa, l'ultimo pilone fino alla terrazza di vetta.

Le raffiche soffiano a cicli e le maniche a vento le annunciano. Poi la stazione di vetta (x 396..422).

## Boss intermedio: la Cabina Madre (`scripts/cabina_madre.gd`)

Corre su due funi sotto il tetto dell'arena. Il nucleo di cristallo dietro le porte è l'unico punto debole.

- **Benna**: si mette sopra Nives e lascia cadere una benna, da cui rotola un masso. Poi apre le porte.
- **Bulloni**: attraversa l'arena e lascia cadere bulloni roventi, ognuno annunciato da un segno.
- **Pendolo**: trema, si sgancia in basso e spazza l'arena; a sfera ci si passa sotto. Alla fine resta giù a porte aperte.
- La Torcia tenuta sui finestrini la abbaglia e le fa aprire le porte; non è necessario.

## Prove

- `tests/prova_b_livello2.gd`: il percorso. `tests/prova_b_boss2.gd`: lo scontro. `tests/video_b2.gd`: partita dimostrativa.
