# Lanterne segrete

Richiesta di Francesco (23 dicembre 2026): lanterne che, colpite dalla luce, fanno comparire premi o mostri;
in vista, nascoste nei blocchi da distruggere, o in alto dove Nives non arriva ma può sparare.

- Le accende il **Fascio**, tenuto addosso per 0,35 secondi, fino a 10 unità al livello I, 15 al II e 18 al III. Le accende anche l'**Eco**, ma solo entro le
  sue 6 unità (8 al livello III): chi porta l'Eco al posto del Fascio raggiunge meno lanterne, però ha un'arma più forte (Francesco, 24
  dicembre 2026). Gli altri colpi le fanno tintinnare.
- Se Nives non ha ancora il Fascio, il primo colpo su una lanterna in ogni livello fa comparire in alto l'aiuto «Forse
  ti serve un fascio di luce per accenderla: torna più tardi.» (richiesta di Francesco, 24 dicembre 2026).
- Se porta l'Eco, l'aiuto dice di avvicinarsi. Se invece il Fascio l'ha trovato ma messo via (docs/arsenale.md), l'aiuto gli ricorda proprio questo.
- Sono **sempre facoltative**: il Fascio si può non avere, quindi nessun passaggio obbligato le richiede.
- Quelle col premio contano fra i segreti del livello e ne seguono la regola (`Partita.scopri_segreto`): danno il
  pezzo d'arma mancante, altrimenti il loro premio. Il premio vola da Nives, anche da dove non si arriva.
- Quelle coi mostri non contano fra i segreti; battuti tutti i mostri, arriva comunque un premio.

## Segreti dell'Eco

Nel deserto (Le Dune Lucide, Il Bosco dei Fulmini) e nella città (I Tetti Sepolti, Il Cantiere) c'è un segreto in alto
per livello, sopra una scala di piattaforme di cristallo: diventano solide solo quando le fa suonare l'Eco, dal livello II
(`LivelloBase._scala_d_eco`).

## Uso nei livelli (funzioni di `LivelloBase`, posizioni in unità, `pos` = centro del vetro)

```gdscript
_lanterna(Vector2(40, 7), "lanterna_molo", "rosa")                       # sospesa in aria, a una boa
_lanterna(Vector2(52, 5), "lanterna_volta", "dischi", "catena", 1.5)     # al soffitto, catena di 1,5 unità
_lanterna(Vector2(60, 0.5), "lanterna_cantina", "energia", "terra")      # appoggiata (0,5 sopra il suolo)
_lanterna_nel_blocco(Vector2(70, 0.75), "lanterna_murata", "rosa", "fragile", 1.5, "terra")
_lanterna_mostri(Vector2(80, 5), [[_mostro, "falena", Vector2(84, 3), {}]], "energia")
```

- L'`id` deve essere unico nel livello. Il quarto valore di `_lanterna_nel_blocco` è il materiale fragile del livello.
- Il blocco cede a 6 colpi, a una mina o al colpo a terra; dalle fessure filtra un barlume.
- Ogni voce dei mostri è `[costruttore, specie, posizione, opzioni]`: vanno bene `_mostro`, `_montanaro`,
  `_cavernicolo`, `_del_deserto` o il costruttore del livello. Non compaiono mai addosso a Nives.
- Il Fascio al livello I arriva a 10 unità, ma l'inquadratura mostra circa 7 unità sopra Nives: oltre, la lanterna non si nota.

## Dove sono

Quattro in ognuno dei dodici livelli dei biomi A-D (funzione `_lanterne()` di ogni livello): una in vista, una murata
in un blocco, una in alto o sopra il vuoto, una che sveglia mostri. Le prime tre contano fra i segreti. La prima che si
incontra col Fascio ricomposto è all'ingresso delle miniere del livello 1, con un cartello che spiega come accenderla.
Negli stage dei boss non ce ne sono: nello scontro distrarrebbero, e chi non ha il Fascio sarebbe svantaggiato.

Prove: `tests/prova_lanterne.gd` (l'oggetto) e `LIVELLO=<scena> tests/prova_lanterne_livelli.gd` (ogni lanterna di un
livello si accende davvero da un punto in cui Nives sta in piedi).
