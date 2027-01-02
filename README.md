# Salmastra

Salmastra è un run-and-gun esplorativo originale in 2D, in pixel art. Il mare si è prosciugato da secoli e il faro della Salina è spento: Nives Arcà, cercatrice di relitti con una corazza a scaglie che si chiude a sfera, sale verso la lanterna per riaccenderlo.

Il gioco è diviso in biomi; ognuno ha tre livelli, ciascuno con un boss intermedio, e uno stage del boss in più fasi. I biomi sono cinque, e il gioco è completo fino alla scena finale:

| Bioma | Livello 1 | Livello 2 | Livello 3 | Stage del boss |
|---|---|---|---|---|
| [A](docs/bioma_a.md), il mare prosciugato | La Salina dei Relitti (Sentinella di Sale) | Il porto arenato (Scolopendra di Quarzo) | La flotta nella tempesta (Manta della tempesta) | Paguro della Lente |
| [B](docs/bioma_b.md), la montagna | I Tornanti (Testuggine della Frana) | Le Teleferiche (Cabina Madre) | La Cresta Bianca (Salamandra di Brina) | Gipeto delle Frane |
| [C](docs/bioma_c.md), la grotta | La Gola Buia (Opilione delle Volte) | Il Bosco Pallido (Agarico Vecchio) | Il Geode (Cervo Volante di Quarzo) | Talpa della Stella |
| [D](docs/bioma_d.md), il deserto di vetro | Le Dune Lucide (Formicaleone) | Il Bosco dei Fulmini (Scorpione Parafulmine) | La Cattedrale del Vento (Mantide di Vetro) | Vipera Cornuta |
| [E](docs/bioma_e.md), la città riemersa | I Tetti Sepolti (Battitore d'Ore) | Le Condotte (Siluro) | Il Cantiere (Gru) | Piovra di Ruggine |

Le lettere portano al progetto di ogni bioma. La sequenza è in `ECOSISTEMI`, in `scripts/gioco.gd`.

![Il Paguro della Lente](docs/immagini/boss.jpg)

Il sito del gioco, in italiano e in inglese, è in `docs/index.html` e `docs/site/`; `docs/_config.yml` tiene fuori dal sito gli altri documenti. Racconta solo il primo bioma, per non rovinare le scoperte. A ogni release si aggiorna `ULTIMA` in `docs/site/sito.js`, che dà i collegamenti diretti ai file.

## Come provarlo

1. Scarica Godot 4.7 o successivo (versione standard, non .NET) da <https://godotengine.org/download>.
2. Apri Godot, scegli **Importa** e seleziona il file `project.godot` di questa cartella.
3. Premi **F5** (o il triangolo in alto a destra) per avviare. Nel menu scegli **Nuova partita**.

## Comandi

| Azione | Tastiera | Gamepad |
|---|---|---|
| Correre | A / D oppure frecce | levetta sinistra o croce |
| Mirare (8 direzioni) | W / S più la direzione | levetta |
| Saltare (più a lungo tieni, più sali) | Spazio | A |
| Balzo in aria (secondo salto, nella direzione premuta; con il solo avanti sale comunque) | Spazio in aria | A in aria |
| Sparare | J oppure Z | X |
| Torcia (si usa insieme all'arma in mano) | I oppure F, tenuto premuto | grilletto sinistro (L2, LT) |
| Mira ferma (resta ferma e mira) | L oppure C | dorsale destro |
| Cambiare arma (fra le quattro che Nives porta) | Q | dorsale sinistro |
| Lampo del faro (pulisce lo schermo) | E | Y |
| Rotolare (tieni premuto, rilascia per rialzarti) | K, Maiusc oppure X | B |
| Colpo a terra (in aria, in forma raccolta) | Giù | giù |
| Mina in forma raccolta | J oppure Z | X |
| Accovacciarsi (i colpi alti passano sopra) | Giù da ferma | giù |
| Sparare da accovacciata | Giù + J tenuto premuto | giù + X tenuto |
| Mina posata in piedi, nel punto preciso | Giù + un tocco di J | giù + un tocco di X |
| Pausa | Esc | Start |

## Menu e salvataggio

- I menu si usano con frecce o W/S, Invio o Spazio, Esc per tornare indietro; oppure col joypad (croce o levetta, A, B) o col mouse.
- **Menu iniziale**: se c'è una partita salvata, «Continua» la riprende e «Ricomincia da capo» la cancella (chiede conferma); poi «Opzioni», «Controlla aggiornamenti» ed «Esci».
- **Controlla aggiornamenti** apre nel browser la pagina dei download del sito. È solo un collegamento: il gioco non si collega a internet e non scarica niente (regola di Francesco, 2 gennaio 2027). Accanto alla voce c'è la versione installata, da confrontare con quella del sito.
- **Opzioni**: comandi (tastiera, joypad o entrambi), musica, effetti sonori, finestra o tutto schermo, lingua (italiano o inglese, docs/sviluppo/lingue.md). Restano salvate.
- **Esc durante il gioco** apre la pausa: riprendi, torna all'ultima lanterna, opzioni, menu iniziale, esci dal gioco.
- Il gioco salva da solo a ogni lanterna, segreto, vita persa e stage superato, e quando si esce. Riprendendo si riparte dall'ultima lanterna con vite, punteggio, tempo, armi, pezzi e segreti; premi e casse già presi non tornano, i nemici sì.
- I file sono `partita.cfg` e `opzioni.cfg` nella cartella dei dati utente di Godot (`user://`).

## Regole

- **Vite** (3, una in più ogni 50.000 punti) ed **energia**; contro i boss i colpi tolgono metà; il contatto con un mostro comune toglie sempre una delle cinque caselle di energia. A energia finita, o cadendo in un baratro, si perde una vita: Nives si accascia, compare la schermata «Nives è caduta» e si continua dall'ultima **lanterna** accesa. Nello **scontro con un boss**, invece, finché restano vite Nives si rialza sul posto (dopo un baratro, sull'ultimo punto sicuro) con l'energia piena e tre secondi di invulnerabilità: il boss conserva energia e fase. Lo scontro ricomincia solo quando le vite finiscono.
- **Forma raccolta**: immune al contatto, ma regge 15 secondi; in piedi si ricarica tutta in 5. Oltre il tempo toglie una casella di energia al secondo e, quando ne resta una, Nives è costretta a rialzarsi (docs/gameplay/forma-raccolta.md).
- **Inerzia**: correndo ci si ferma un passo dopo, camminando subito; da difficile in su il peso è realistico (docs/gameplay/inerzia.md).
- **Telecamera**: nei salti segue Nives solo in parte, di più col doppio salto, per non dare nausea (docs/gameplay/telecamera.md).
- **Rosa di schegge**: cinque livelli, da un colpo a cinque; il quinto si apre solo dal secondo bioma (`SCHEGGE_ROSA` in `scripts/partita.gd`). Prima della Scolopendra tre segreti la potenziano sempre, e a chi li salta la lanterna del bacino la porta comunque al terzo livello. Le altre armi hanno tre livelli.
- **Continue** illimitati: si riparte dall'ultima lanterna con le vite piene e il punteggio azzerato.
- **Tempo** di 15 minuti; quello avanzato diventa un bonus alla fine, al massimo i due quinti dei punti di una tappa (gli altri tre vengono dai mostri).
- **Arsenale**: Nives porta al massimo quattro armi. Trovata la quinta sceglie quale mettere via; dopo il boss di ogni bioma ricompone l'arsenale fra tutte quelle trovate, coi loro potenziamenti; dalla grotta in poi può farlo anche in certe officine nascoste. Chi ricomincia a gioco finito con le armi trovate può cambiarle anche all'inizio di ogni livello dei primi due biomi (docs/gameplay/ripartenza.md). La Torcia non conta fra le quattro: una volta trovata resta sempre con lei e ha un tasto suo; scioglie il velo d'ombra davanti a ogni boss (docs/gameplay/velo-d-ombra.md). In fondo a ogni altro bioma serve anche l'arma di quel bioma (docs/gameplay/armi-di-bioma.md); le altre non sono obbligatorie (docs/gameplay/arsenale.md). Segreti nuovi, ancora da sviluppare: [mappa dei segreti](docs/gameplay/mappa-segreti.md).
  Che cosa fa ogni arma, livello per livello: [guida alle armi](docs/gameplay/armi.md). Tutti i mostri e i boss: [guida ai mostri](docs/gameplay/mostri.md).
- **Casse** di potenziamento da aprire sparando o rotolandoci contro: Rosa di schegge, Torcia, Dischi rimbalzanti (la Rosa fino al livello 5, le altre fino al 3), energia, Lampi, vite, punti.
- **Difficile e inferno**: due modalità che si aprono finendo il gioco (docs/gameplay/modalita.md).
- **Cinque frammenti di lente** nascosti nel livello: raccolti tutti, la lanterna di Nives dura di più.

## Documenti

- [Gameplay](docs/gameplay.md): movimenti, armi, segreti, mostri, difficoltà, musica.
- Biomi: [A, il mare prosciugato](docs/bioma_a.md), [B, la montagna](docs/bioma_b.md), [C, la grotta](docs/bioma_c.md), [D, il deserto di vetro](docs/bioma_d.md), [E, la città riemersa](docs/bioma_e.md). Ognuno porta ai suoi livelli e ai prompt delle immagini.
- [Sviluppo](docs/sviluppo.md): build, Android, lingue, prove.

Nella radice di `docs/` stanno solo gli indici `.md`, il sito (`index.html`) e `_config.yml`, che serve a GitHub Pages; tutto il resto va nelle cartelle. Una cartella nuova va aggiunta in `docs/_config.yml`, altrimenti finisce sul sito.

## Grafica e suoni

Le cartelle di `assets/` si chiamano `bioma_tappa_nome`, con le tappe da 1 a 3 per i livelli e 4 per lo stage del boss: `b_2_monte` è il bioma B, livello 2. La cartella del livello 1 contiene anche ciò che serve a tutto il bioma (nemici comuni, terreno). Senza lettera quello che non appartiene a un bioma: `nives`, `apertura`, `icone`, `icona`, `suoni`, `caratteri`, `lingue`. Dentro ognuna, `originali/` resta fuori dalle build.

| | Livello 1 e parti comuni | Livello 2 | Livello 3 | Stage del boss |
|---|---|---|---|---|
| A | `a_1_salina` | `a_2_porto` | `a_3_tempesta` | `a_4_faro` |
| B | `b_1_montagna` | `b_2_monte` | `b_3_cresta` | `b_4_gipeto` |
| C | `c_1_grotta` | `c_2_bosco` | `c_3_geode` | `c_4_talpa` |
| D | `d_1_deserto` | `d_2_fulmini` | `d_3_cattedrale` | `d_4_vipera` |
| E | `e_1_citta` | `e_2_condotte` | `e_3_cantiere` | `e_4_piovra`, poi `e_finale` |

- **Nives** e le **creature** usano le tavole generate a partire dai loro design (originali in `assets/nives/originali/` e `assets/a_1_salina/mostri/`), ritagliate con `tools/ritaglia_sprite.py` (poi, nell'ordine, `tools/ritaglia_pose.py` e `tools/componi_pose.py`, che compone le pose di tiro mancanti e misura la bocca del fucile), `tools/ritaglia_mostri.py` e `tools/ritaglia_paguro.py`.
- **Colori dei colpi**: ambra e ottone quelli di Nives, rubino quelli dei nemici (`tools/ricolora_colpi.py`, da lanciare dopo i ritagli dei mostri).
- **Fondali**: le tavole originali in `assets/a_1_salina/fondali/originali/`, ripulite e rese continue da `tools/prepara_fondali.py` (cielo animato, mese con il faro, scheletri di navi, relitti, primo piano; l'interno del faro è il fondale dell'arena).
- **Terreno**: blocchi di sabbia, sale, relitti e pietra disegnati da shader (`shaders/roccia.gdshader`); la torre ruota con `shaders/torre.gdshader`.
- **Suoni**: effetti sintetizzati da zero da `tools/genera_suoni*.py` (nessun campione esterno). Per rifarli: `python3 tools/genera_suoni.py`.
- **Musica**: nasce durante la partita, nota per nota, e cambia con nemici, boss, energia, vento e segreti (`scripts/musica/`, istruzioni in `docs/gameplay/musica.md`).

## Come è fatto

- `scenes/main.tscn` / `scripts/gioco.gd`: carica gli stage in sequenza, salva e riprende la partita. `scripts/menu.gd`: i menu. `scripts/opzioni.gd`: opzioni (autoload). `scripts/progressi.gd`: il file di salvataggio.
- `scripts/livello_base.gd`: costruttori comuni (terreno, piattaforme, rampe, nemici, casse, lanterne, segreti, baratri).
- `scripts/c_livello1.gd`, `scripts/grotta/`: il bioma C, la grotta (progetto in `docs/bioma_c.md`).
- `scripts/d_livello1.gd`, `scripts/deserto/formicaleone.gd`: «Le Dune Lucide», primo livello del deserto di vetro; prova `tests/prova_d_livello1.gd`.
- `scripts/deserto/`, `scripts/folgore.gd`: parti comuni del bioma D, il deserto di vetro (`docs/bioma_d/d_parti_comuni.md`).
- `scripts/livello1.gd`: il livello 1 e l'arena del boss. `scripts/paguro.gd`: il boss.
- `scripts/giocatrice.gd`: movimento, armi e animazioni di Nives (valori in unità, U = 29 pixel).
- `scripts/mostro.gd`: comportamenti delle creature. `scripts/partita.gd`: regole (autoload). `scripts/suoni.gd`: effetti e musica (autoload).
- `scenes/palestra.tscn`: la vecchia zona di prova del movimento, usata dalle prove.

## Prove automatiche

```
godot --headless --path . --fixed-fps 60 -s tests/prova_menu.gd        # menu, opzioni e salvataggio
godot --headless --path . --fixed-fps 60 -s tests/prova_modalita.gd    # difficile e inferno
godot --headless --path . --fixed-fps 60 -s tests/prova_ripartenza.gd  # ricominciare con le armi trovate, e i segreti che si aprono solo allora
godot --headless --path . --fixed-fps 60 -s tests/prova_movimento.gd   # 37 prove del movimento
godot --headless --path . --fixed-fps 60 -s tests/prova_comandi.gd     # accovacciarsi, mina, levetta inclinata, secondo salto, origine dei colpi
godot --headless --path . --fixed-fps 60 -s tests/prova_nemici.gd      # 16 prove delle creature
godot --headless --path . --fixed-fps 60 -s tests/prova_scudi.gd       # Nives a sfera rimbalza sugli scudi
godot --headless --path . --fixed-fps 60 -s tests/prova_livello.gd     # 24 passaggi obbligati del livello
godot --headless --path . --fixed-fps 60 -s tests/prova_sentinella.gd  # 13 prove della Sentinella
godot --headless --path . --fixed-fps 60 -s tests/prova_boss.gd        # prove del Paguro (stage del boss)
godot --headless --path . --audio-driver Dummy -s tests/prova_musica.gd  # la musica (senza --fixed-fps: misura il tempo vero)
```

`tests/video.gd` gioca da solo una partita dimostrativa (un passaggio per zona e lo scontro intero col boss) e serve a registrare il video:

```
godot --path . --write-movie salmastra.avi --fixed-fps 30 -s tests/video.gd
```
