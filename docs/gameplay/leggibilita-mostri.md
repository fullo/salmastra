# Mostri che si confondono con lo sfondo

Segnalazione di alcuni giocatori, girata da Francesco il 2 gennaio 2027: i nemici a volte sono difficili da vedere.
Mostri, fondali e relitti hanno la stessa tavolozza e la stessa ricchezza di dettaglio.

## Che cosa si è scelto

Lo sfondo resta com'era; i mostri comuni sono più chiari del 35% (`scripts/luce_mostri.gd`). I boss non cambiano.
Strade scartate da Francesco, dopo averle viste a confronto:

- un contorno chiaro attorno ai mostri;
- uno sfondo meno contrastato: perdeva dettaglio, e i mostri si confondevano quanto prima;
- uno sfondo più scuro: aiutava i mostri ma nascondeva Nives, che è scura.

Diciotto specie restano com'erano (`COM_ERANO`): si vedevano già bene, o schiarite si confondevano di più. Fra
loro ci sono tutte quelle della montagna, che ha il cielo chiaro.

## Misure

Parte del contorno del mostro con quasi lo stesso colore di ciò che ha dietro (differenza CIE Lab sotto 12, mediana dei
mostri fotografati, da fermi):

| Mostro | Prima | Dopo |
|---|---|---|
| Stercorario (Le Dune Lucide) | 51% | 26% |
| Tessitore (porto) | 31% | 14% |
| Geco (Le Dune Lucide) | 22% | 4% |
| Rana (Il Cantiere) | 23% | 3% |
| Velaio (flotta) | 20% | 8% |
| Scarabeo (livello 1) | 18% | 7% |

Lo Stercorario resta il caso più difficile: è ambra davanti a dune ambra.

## Per un mostro nuovo

Nel suo `_ready`, dopo `add_to_group("creatura")`, chiamare `LuceMostri.accendi(self, specie)`. Le dissolvenze devono
toccare solo `modulate:a`; il lampo del colpo va sullo sprite, non sul nodo.

Prova: `godot --headless --path . --fixed-fps 60 -s tests/prova_luce_mostri.gd` (`LIVELLO=<tappa>` per una sola).
