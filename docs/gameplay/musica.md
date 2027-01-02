# La musica che cambia col gioco

La musica non è un file: `scripts/musica/` la compone e la suona nota per nota durante la partita.

## Per chi costruisce un livello

Basta una riga, la stessa di prima:

```gdscript
Suoni.musica("grotta")        # il tema del livello; "" = silenzio
Suoni.musica("grotta_boss")   # lo stesso tema in heavy metal, per il boss
```

Il tema va richiesto a ogni passo, non solo al cambio di zona: chiederlo mentre suona già non fa niente, e così
riprende da solo dopo una vita persa col boss.

```gdscript
if Partita.in_gioco() and not combattimento and not vinto:
	Suoni.musica("grotta")
```

Ogni bioma ha i suoi temi, e il boss suona sempre la versione heavy metal del tema del suo livello; negli stage
finali di bioma, quella del tema principale (il primo della riga).

| Bioma | Temi |
|---|---|
| A, mare prosciugato | `salina`, `miniera`, `dune`, `torre` (livello 1), `porto`, `tempesta` |
| B, montagna | `montagna` |
| C, grotta | `grotta` |
| D, deserto di vetro | `deserto`, `temporale` |
| E, città riemersa | `citta`, `condotte`, `cantiere` |

Il resto `Suoni` lo legge da solo, senza chiamate dal livello:

| Situazione | Da dove la legge | Cosa si sente |
|---|---|---|
| Calma | nessuna creatura vicina da 4 secondi | tappeto, campane e melodia; batteria leggera, senza rullante |
| Nemici vicini | gruppo `creatura` entro 440 pixel da Nives (e `attivo` non falso) | entra tutta la batteria, poi il rinforzo e un controcanto |
| Valanga | gruppo `valanga` con `attiva` vero | massima tensione |
| Boss | gruppo `boss`, con `vita` e `vita_max`; `fase` se è un numero intero, altrimenti l'energia rimasta (60%, 25%) | fase 2: doppia cassa e seconda chitarra solista, un po' più veloce; fase 3: un tono sopra, con arpeggi veloci |
| Boss battuto | `Suoni.musica("")` mentre il boss non ha più energia | accordo finale invece del taglio |
| Energia bassa | `Partita.energia` sotto il 40% | battito del cuore, melodia e piatti più lontani |
| Vento | `Suoni.vento(k)` | un fischio intonato con l'accordo |
| Segreto, lanterna | `Suoni.suona("segreto")`, `Suoni.suona("lanterna")` | campane sull'accordo del momento |

Se serve di più:

```gdscript
Suoni.tensione(0.8)       # spinge verso l'azione senza nemici: crolli, fughe, conti alla rovescia (0 = basta)
Suoni.fase_boss(2)        # decide la fase al posto del boss (0 = torna a leggerla)
Suoni.segnale("segreto")  # solo le campane, senza l'effetto
```

`tensione` e `fase_boss` si azzerano da sole quando cambia il brano.

## Aggiungere un brano

Si aggiunge una voce a `BRANI` in `scripts/musica/spartiti.gd`: tempo, tonica, modo, giro di accordi, figure di
basso, campane e arpeggio, stile della batteria, melodia. Il formato è spiegato in testa al file. `guadagno` va
scelto perché il picco resti intorno a 0,8 (di solito fra 0,45 e 0,7). La versione da boss non si scrive: basta la
riga `"metallo": [tempo, riff, guadagno]`, e il motore ricava "<nome>_boss" dagli stessi accordi e dalla stessa
melodia, con due chitarre distorte ai lati, basso, batteria pesante e chitarra solista.

Se il nome non è fra gli spartiti, `Suoni.musica("nome")` cerca ancora `assets/suoni/musica_nome.ogg`: un brano
fatto con la classe `Brano` di `tools/genera_suoni.py` funziona come prima, ma non cambia col gioco.

## Come è fatto

- `strumenti.gd`: i timbri, uguali a quelli dei vecchi file (basso, voce guida,
  campana, tappeto, arpeggio, batteria), più la chitarra elettrica e la batteria da metal per i boss.
- `motore.gd`: due fili separati dal gioco. Il compositore scrive due battute in anticipo e calcola le note nuove,
  che poi restano in memoria (3-5 MB per brano, al massimo tre brani). Il mescolatore somma le note già pronte.
  L'uscita ha circa un terzo di secondo di scorta.
- Con tutti gli strumenti a metà corsa si sente il brano com'è scritto. Dal secondo giro la melodia cambia un poco,
  sempre dentro la scala; ogni tre giri, fuori dai boss, tace per quattro battute.
- Nelle prove senza schermo (`--headless`) il motore resta spento. Con `--write-movie` lavora al passo del filmato.

Prova: `godot --headless --path . --audio-driver Dummy -s tests/prova_musica.gd`, **senza** `--fixed-fps`.

Nei livelli: `godot --headless --path . --fixed-fps 60 -s tests/prova_musica_livelli.gd`.
