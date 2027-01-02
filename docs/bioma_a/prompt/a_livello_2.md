# Salmastra, livello 2 «Il porto arenato»: prompt per fondali e mostri

Ogni prompt è completo: si copia e si incolla così com'è, uno per immagine. Sono in inglese perché i generatori di immagini rendono meglio così. Per i mostri conviene generare prima il riferimento e poi la tavola, allegando il riferimento.

---

## Fondali (piani di parallasse, larghi 4:1, ripetibili in orizzontale)

### 1. Saline a terrazze sui colli (piano lontano)

```
Wide panoramic background layer for a 2D side-scrolling action game, aspect ratio 4:1, 16-bit pixel art with crisp hard-edged pixels, no anti-aliasing, no blur, only small ordered dithering. The image must tile seamlessly from left to right: the left edge continues exactly into the right edge. Subject: distant hills on a desert planet where the sea dried up centuries ago, covered with terraced salt evaporation pans. Each terrace is a flat step holding rectangular shallow basins, some full of white salt crust, some dry and cracked pink-grey; thin earthen walls between the basins; a few abandoned wooden windmill pumps with broken sails on the ridges. Warm sunset light from the left: plum, mauve and orange tones, the terraces lit in soft pink and lilac, the shadows deep violet. Low contrast and slightly hazy, because this is a far layer. The top third of the image is empty flat magenta (#ff00ff) to be removed, so the sky of another layer shows through. No characters, no text, no labels, no frame.
```

### 2. Il porto arenato con le gru (piano medio)

```
Wide panoramic background layer for a 2D side-scrolling action game, aspect ratio 4:1, 16-bit pixel art with crisp hard-edged pixels, no anti-aliasing, no blur, only small ordered dithering. The image must tile seamlessly from left to right: the left edge continues exactly into the right edge. Subject: a stranded harbor on a desert planet where the sea dried up centuries ago. Stone quays and wooden jetties stand high above a dry harbor bed of salt-crusted sand. Tall lattice cargo cranes of rusty iron with verdigris, their long arms reaching out, hooks and chains hanging, one holding a crate. Salt warehouses with gabled roofs and small dark windows. Two big ship hulls lie tilted in the sand, with snapped masts, bronze plates gone green, violet crystals growing on their keels. Mooring bollards along the quay edge. Sunset light from the left in plum, mauve and orange; the shapes are darker than the far layer but still a background, medium contrast. The top third of the image is empty flat magenta (#ff00ff) to be removed. No characters, no text, no labels, no frame.
```

### 3. Banchina in primo piano (piano vicino, scuro)

```
Wide foreground strip for a 2D side-scrolling action game, aspect ratio 4:1, 16-bit pixel art with crisp hard-edged pixels, no anti-aliasing, no blur. The image must tile seamlessly from left to right. Subject: a very dark silhouette strip that will sit in front of the gameplay at the bottom of the screen: broken quay stones, coils of heavy chain, a tipped-over salt cart, wooden posts and a few violet crystal shards catching a rim of orange sunset light. Almost black plum and deep violet, with only thin highlights on the top edges. Only the bottom 35 percent of the image has content; everything above is empty flat magenta (#ff00ff) to be removed. No characters, no text, no labels, no frame.
```

### 4. Il bacino di carenaggio (fondale dell'arena del boss)

```
Background for the boss arena of a 2D side-scrolling action game, aspect ratio 16:9, 16-bit pixel art with crisp hard-edged pixels, no anti-aliasing, no blur, only small ordered dithering. Subject: the inside of an old dry dock in a stranded harbor on a desert planet where the sea dried up. Seen from inside: tall stepped stone walls on the left and right, rusted iron ladders, a huge broken dock gate of riveted bronze plates gone green at the back, half open, with sand pouring through the gap. The floor of the dock is a cracked salt crust with dark holes, as if something large burrowed through it, and violet crystal clusters growing from the cracks. Above, a strip of sunset sky in plum and orange, and the silhouette of a crane arm crossing it. Dramatic light from the upper left, deep violet shadows. Leave the lower fifth of the image plain and uncluttered, because the game draws its own floor there. No characters, no creatures, no text, no labels, no frame.
```

---

## Mostri nuovi

### Tessitore (ragno di sale): riferimento

```
Character reference sheet, 16-bit pixel art enemy for a side-scrolling action game, crisp pixels, dark brown outlines. Limited palette of about 16 colors shared with the hero: salt white, pale lilac grey, crystal violet, deep violet, glowing pale violet, ochre sand, rust bronze, verdigris green, dark brown. Light from the upper left. Flat solid pure green background (#00ff00), no scenery, no text, no labels. A salt weaver: a spider that hangs from cranes and beams on a single glistening thread. Round abdomen made of white salt crust with two short violet crystal spikes on top, a small grey stone head with four glowing orange eyes, two violet crystal fangs, eight thin jointed rust-brown legs. Scale: the hero of the game is 48 pixels tall; this creature is about 30 pixels tall. Four drawings in a row: hanging upside down from its thread seen from the front, the same seen from the side facing left, dropping with legs spread wide upward like a parachute, and biting with fangs open.
```

### Tessitore: tavola delle animazioni

```
16-bit pixel art sprite sheet for a side-scrolling action game. Crisp hard-edged pixels, no anti-aliasing, no blur, no soft gradients, only small ordered dithering. Dark brown outlines. Limited palette of about 16 colors shared with the hero: salt white, pale lilac grey, crystal violet, deep violet, glowing pale violet, ochre sand, rust bronze, verdigris green, dark brown. Light comes from the upper left. Flat solid pure green background (#00ff00), no scenery, no cast shadows on the background, no text, no labels, no frame numbers. A salt weaver: a spider hanging head down from a single thread, round abdomen of white salt crust with two violet crystal spikes, small grey stone head with four glowing orange eyes, two violet crystal fangs, eight thin rust-brown legs. Draw the creature without the thread: the game draws the thread. Scale: the hero of the game is 48 pixels tall; this creature is about 30 pixels tall. Evenly spaced grid of 8 columns by 5 rows. Every cell is the same size, with empty space around the creature. Same scale in every frame, and the point where the thread would attach (the top of the abdomen) is in the same place in every cell. Row 1: hanging idle, 4 frames, legs slowly curl and uncurl, the eyes blink. Row 2: dropping fast, 2 frames, legs spread upward. Row 3: bite, 4 frames: fangs open wide, lunge down, snap, recoil. Row 4: hit, 2 frames with a white flash. Row 5: destruction, 6 frames: the salt abdomen cracks, violet light bursts out, the body breaks into white chunks and small crystal shards that fall.
```

### Geode: riferimento

```
Character reference sheet, 16-bit pixel art enemy for a side-scrolling action game, crisp pixels, dark brown outlines. Limited palette of about 16 colors shared with the hero: salt white, pale lilac grey, crystal violet, deep violet, glowing pale violet, ochre sand, rust bronze, verdigris green, dark brown. Light from the upper left. Flat solid pure green background (#00ff00), no scenery, no text, no labels. A geode creature: it looks like an ordinary rounded grey-mauve stone half buried in the ground, with white salt crust dripping over its top. When it opens, the upper half lifts like a lid on a hinge at the back, revealing a hollow full of bright violet crystals with a glowing core, and two small pale eyes inside. Scale: the hero of the game is 48 pixels tall; this creature is about 26 pixels tall and 40 pixels wide. Four drawings in a row: closed, half open, fully open with crystals glowing, and seen from the front fully open.
```

### Geode: tavola delle animazioni

```
16-bit pixel art sprite sheet for a side-scrolling action game. Crisp hard-edged pixels, no anti-aliasing, no blur, no soft gradients, only small ordered dithering. Dark brown outlines. Limited palette of about 16 colors shared with the hero: salt white, pale lilac grey, crystal violet, deep violet, glowing pale violet, ochre sand, rust bronze, verdigris green, dark brown. Light comes from the upper left. The creature faces left in every frame. Flat solid pure green background (#00ff00), no scenery, no cast shadows on the background, no text, no labels, no frame numbers. A geode creature: a rounded grey-mauve stone with dripping white salt crust; its upper half lifts like a lid hinged at the back to reveal a hollow of bright violet crystals with a glowing core and two small pale eyes. Scale: the hero of the game is 48 pixels tall; this creature is about 26 pixels tall and 40 pixels wide. Evenly spaced grid of 8 columns by 5 rows. Every cell is the same size, with empty space around the creature. Same scale in every frame, and the base of the stone sits on the same baseline in every frame. Row 1: closed, 1 frame, then closed and deflecting a shot with a small white spark, 2 frames. Row 2: opening, 3 frames, then open and glowing, 2 frames of pulsing light. Row 3: firing, 4 frames: the crystals flare and a fan of five small violet crystal shards bursts out upward and to the left. Row 4: closing, 3 frames, then hit while open, 2 frames with white flash. Row 5: destruction, 6 frames: the lid cracks in two, violet light bursts out, the stone breaks into chunks and crystal shards.
```

### Scolopendra di Quarzo (boss intermedio): riferimento

```
Character reference sheet, 16-bit pixel art boss for a side-scrolling action game, crisp pixels, dark brown outlines. Limited palette of about 16 colors shared with the hero: salt white, pale lilac grey, crystal violet, deep violet, glowing pale violet, ochre sand, rust bronze, verdigris green, dark brown, and a small amount of glowing orange for the mouth and eyes. Light from the upper left. Flat solid pure green background (#00ff00), no scenery, no text, no labels. The Quartz Centipede: a huge centipede that burrows through the salt crust of a dry dock. Its body is a chain of about ten armored segments, each a rounded plate of white salt crust with a ridge of violet crystal spikes on top and two pairs of rust-brown legs. Its head is a heavier salt-crust plate with a crown of violet crystals, two long feelers, two glowing orange eyes, and a pair of large violet crystal mandibles that open wide to show a glowing orange mouth. The last segment ends in a long violet crystal stinger. Scale: the hero of the game is 48 pixels tall; the head is about 40 pixels tall, the whole body about 300 pixels long. Four drawings: the whole centipede in side view facing left, crawling in a gentle wave; the same rising out of a hole in the ground in an arc; a close-up of the head with mandibles closed; a close-up of the head with mandibles open and the mouth glowing.
```

### Scolopendra di Quarzo: tavola dei pezzi (il boss è animato a pezzi)

```
16-bit pixel art sprite sheet of separate body parts for a boss in a side-scrolling action game, to be animated piece by piece in the game engine. Crisp hard-edged pixels, no anti-aliasing, no blur, no soft gradients, only small ordered dithering. Dark brown outlines. Limited palette of about 16 colors shared with the hero: salt white, pale lilac grey, crystal violet, deep violet, glowing pale violet, ochre sand, rust bronze, verdigris green, dark brown, and a little glowing orange. Light comes from the upper left. Every part faces left. Flat solid pure green background (#00ff00), no scenery, no cast shadows on the background, no text, no labels, no frame numbers. The Quartz Centipede, a giant centipede of salt crust and violet crystal. Scale: the hero of the game is 48 pixels tall; the head is about 40 pixels tall and each body segment about 32 pixels wide. Evenly spaced grid of 4 columns by 4 rows, every cell the same size, each part centered in its cell with empty space around it. Row 1: the head with mandibles closed; the head with mandibles open and the orange mouth glowing; the head with mandibles open and the eyes flashing white, dazzled by light; the head cracked and dark, defeated. Row 2: a body segment seen from the side, a rounded white salt-crust plate with a ridge of violet crystals and two pairs of rust-brown legs, in 4 frames of a walking cycle where the legs move in a wave. Row 3: a body segment with its crystals broken off and a crack across the plate; the tail segment ending in a long violet crystal stinger; a single loose leg; a crystal shard falling. Row 4: a segment bursting apart, 4 frames: cracks of violet light, burst, white chunks and shards flying, fading sparks.
```
