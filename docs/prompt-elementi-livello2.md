# Salmastra, livello 2 "Il porto arenato": prompt per gli elementi di scena

Due tavole (la A ora è verticale, 2048x3072), da generare come le altre (sfondo verde pieno, niente testo). Io poi le ritaglio, le riduco
alla misura del gioco e sostituisco blocchi, piattaforme e oggetti che adesso disegna il codice.

Cosa mi serve per ritagliarle bene:
- verde pieno #00FF00 dietro a tutto, senza ombre a terra e senza aloni;
- un po' di verde tra un elemento e l'altro (nessun elemento deve toccarne un altro);
- vista di lato, senza prospettiva, luce dall'alto a sinistra, come nei fondali.

Misure: nel gioco un blocco di terreno è largo 29 pixel (una "unità"), Nives è alta circa 2 unità.
Le chiedo grandi (tavola 2048x2048) e le riduco io.

---

## Tavola A: terreni e piattaforme

```
Pixel art game asset sheet for a 2D side-scrolling action platformer, set in a dried-up sea at dusk: a stranded harbor and terraced salt pans. Same art style and palette as the attached background images: warm plum and orange dusk light, pinkish beige salt, sandy ochre, dark weathered stone, rusted iron with green verdigris, small glowing purple crystals, dark brown outlines, clean readable pixel clusters, no anti-aliasing blur.

Canvas 2048x3072 pixels (portrait), flat pure green background #00FF00 everywhere, no ground shadows, no text, no labels, no grid lines. Every element is isolated, with at least 40 pixels of green around it. Strict side view (orthographic), no perspective, light from the top left.

Row 1 and row 2, terrain chunks, each about 420x420 pixels, TWO different variants of each so they can alternate without repeating:
1. Salt pan ground (two variants): compacted pinkish beige salt and sand with uneven, wavy horizontal strata, cracks and embedded pebbles.
2. Brittle salt ground (two variants): the same material with a heavily cracked crust, deep dark fractures, loose flakes, clearly about to crumble.
3. Harbor quay masonry (two variants): large dressed stone blocks of uneven sizes, some chipped or missing, mortar joints, rust stains, green verdigris streaks.
The body of each chunk must tile seamlessly in both directions (no outline on the sides), but nothing must look like a regular grid: vary the strata, the cracks and the stone sizes.

Row 3, irregular top caps that sit on top of the terrain and overhang its edges, each about 560 pixels wide and 60 to 120 pixels tall:
4. Thick white salt crust with a bumpy, irregular upper profile and long drips hanging down over the front (three variants of different lengths).
5. The same crust broken into plates with gaps (two variants), for the brittle ground.
6. Quay coping stones with a ragged salt crust and icicle-like salt drips (two variants).
Also two side-edge pieces for each material (left end and right end), about 100x420 pixels, with a ragged, crumbling silhouette instead of a straight edge.

Row 4, three long horizontal pieces, each about 1100 pixels wide:
7. Wooden pier walkway, about 90 pixels thick: weathered planks on top, two cross beams underneath, iron nails.
8. Rusted riveted iron girder, about 70 pixels thick, with verdigris patches.
9. Broken wooden deck of a stranded ship, about 90 pixels thick, tarred planks with a rusty iron edge.
Each piece tiles seamlessly horizontally.

Row 5:
10. A straight narrow-gauge rail track seen from the side, about 1100x80 pixels: rusty rails on wooden sleepers half buried in salt, tiles horizontally.
11. The low rim of a salt evaporation pool, about 700x160 pixels: a short wall of packed salt and clay with a white crust, tiles horizontally.
12. A low wooden beam hanging across a dry canal, about 600x70 pixels, with two short iron brackets at the ends.

Row 6, small decorations to place over the joints between blocks (about 60 to 200 pixels each, at least ten of them): clusters of small purple crystals, salt-crusted rocks, a half-buried anchor, a coil of rope, broken planks, a rusty chain end, a cracked clay jar, tufts of dry salt-grass.
```

## Tavola B: oggetti di scena

```
Pixel art game asset sheet for a 2D side-scrolling action platformer, set in a dried-up sea at dusk: a stranded harbor and terraced salt pans. Same art style and palette as the attached background images: warm plum and orange dusk light, pinkish beige salt, rusted iron with green verdigris, weathered wood, small glowing purple crystals, dark brown outlines, clean readable pixel clusters.

Canvas 2048x2048 pixels, flat pure green background #00FF00 everywhere, no ground shadows, no text, no labels, no grid lines. Every object is isolated, with at least 40 pixels of green around it. Strict side view (orthographic), no perspective, light from the top left. Arrange the objects in a loose 4x4 layout, largest objects in the first row.

1. Salt mine cart: an open rusty iron wagon full of white salt lumps, on four small wheels, about 380x200 pixels.
2. Tall lattice dockside crane, rusty with verdigris, with a horizontal arm pointing left and a hook hanging on a cable, about 420x620 pixels.
3. Wooden cargo crate held by four ropes meeting at an iron ring at the top, about 200x240 pixels.
4. Wooden drawbridge deck lying flat: thick planks bound by iron straps, with a hinge at the left end and an iron ring at the right end, about 560x70 pixels.
5. Harbor signal lantern on a short iron post, glass unlit and dark, about 110x220 pixels.
6. The same lantern lit: warm orange-white glow inside the glass, a soft halo of light pixels around it.
7. Brine vent in the salt ground, three versions side by side: calm (a small crusted hole), bubbling (frothy brine), erupting (a tall white jet of brine and salt spray about 250 pixels high). Each about 160 pixels wide.
8. Heavy iron chain clamp bolted to a stone block, with a few chain links coming out of it, about 160x160 pixels.
9. Rusty mooring bollard, about 90x100 pixels.
10. Small wooden customs booth with a slanted tin roof, a closed door and a tiny window, about 300x320 pixels.
11. Heavy iron portcullis gate, vertical bars with rivets and salt crust, about 180x380 pixels.
12. Wooden dock piling post with rope wrapped around the top, about 60x300 pixels.
```

Note:
- Per non avere blocchi tutti uguali: due varianti di ogni terreno da alternare, croste con il profilo irregolare che sporgono sopra e colano sul davanti, bordi laterali sbriciolati e piccoli oggetti da mettere sulle giunture. I colori li prendo dai tuoi fondali.
- Allega alle richieste anche i fondali del livello 2 come riferimento di stile, così Gemini resta sulla stessa tavolozza.
- Se Gemini unisce due elementi o li mette troppo vicini, basta rigenerare: il ritaglio cerca il verde tra un pezzo e l'altro.
