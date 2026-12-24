# Bioma C: la grotta

Battuto il Gipeto delle Frane, Nives entra nella grotta che la frana teneva chiusa. La attraversa
fino al muro che la separa dal deserto di vetro (bioma D). Niente acqua: laghi e fiumi sono asciutti,
restano sale, cristalli e creature che vivono senza luce. Questo documento fissa il progetto e
guida la grafica.

**Stato:** le quattro tappe sono costruite; in fondo ci sono le note di costruzione.

**Idea guida: luce e suono.** Nella grotta si vede poco. I cristalli colpiti risuonano e si
illuminano per qualche secondo, e certe creature si orientano solo con l'udito.

**Arma nuova: l'Eco** (3 pezzi, nei segreti del livello 1). Un'onda d'urto ad arco, corta e larga,
che attraversa le pareti sottili, fa risuonare i cristalli e rivela le pareti false. Come sempre,
nessun passaggio obbligato e nessun boss la richiede.

## Tappe

| Tappa | Scena | Ambiente | Meccanica | Boss |
|---|---|---|---|---|
| 1. La Gola Buia | `c_livello1.tscn` | gallerie, stalattiti, colonne di sale | cristalli che si accendono se colpiti; stalattiti che cadono | l'Opilione delle Volte |
| 2. Il Bosco Pallido | `c_livello2.tscn` | caverna di funghi giganti | cappelli che fanno rimbalzare; nubi di spore da disperdere | l'Agarico Vecchio |
| 3. Il Geode | `c_livello3.tscn` | camere di cristallo e ametista | piattaforme di cristallo solide solo finché risuonano | il Cervo Volante di Quarzo |
| 4. Il Muro di Luce | `stage_boss_c.tscn` | ultima sala, con crepe da cui filtra il giorno | tre fasi | la Talpa della Stella |

Ogni livello ha almeno cinque segreti. Nei livelli 2 e 3 danno i pezzi mancanti o un potenziamento.

## Nemici

- **Nottola di quarzo** (comune a tutto il bioma): pipistrello con ali di membrana e ossa di quarzo.
  Dorme appeso, si sveglia agli spari vicini e scende in picchiata.
- **Grillo cieco** (comune): grillo di caverna, pallido e senza occhi. Salta verso l'ultimo rumore.
- **Chiocciola lucerna** (comune): guscio che fa luce. Chiusa para i colpi; aperta, è vulnerabile.
- **Vescia** (livello 2): fungo a palla su zampette. Colpita, si gonfia e scoppia in spore.
- **Larva dei fili** (livello 2): appesa alla volta, cala fili luminosi che trattengono chi li tocca.
- **Lepisma di vetro** (livello 3): corre su pareti e soffitti; il dorso a specchio riflette i colpi.
- **Campana viva** (livello 3): grappolo di cristallo appeso; suona ed emette un'onda ad anello.

## Boss intermedi (una fase)

- **Opilione delle Volte**: zampe lunghissime e corpo piccolo, cammina sul soffitto. Pianta le zampe
  come lance (preavviso di polvere) e fa cadere stalattiti. Punto debole: il cristallo sotto il
  ventre, basso e raggiungibile quando le zampe restano piantate.
- **Agarico Vecchio**: fungo colossale che cammina sulle radici. Batte il cappello a terra e semina
  vesce. Punto debole: le lamelle sotto il cappello, scoperte quando lo solleva per soffiare spore.
- **Cervo Volante di Quarzo**: coleottero con mandibole di cristallo. Carica e resta incastrato nella
  parete; allora le elitre si aprono e scoprono il geode sul dorso, il punto debole.

## Mega boss: la Talpa della Stella (tre fasi)

Talpa colossale e cieca, con una stella di cristallo sul muso: è il suo udito e il suo punto debole.

1. **Sotto il pavimento**: scava, un cumulo di terra ne segnala il percorso; emerge con gli
   artigli. La stella resta scoperta mentre annusa.
2. **In ascolto**: aggrappata alla parete, al buio, colpisce dove sente rumore. I cristalli colpiti
   suonano e la ingannano.
3. **Il muro**: ferita, carica contro il muro di fondo e lo incrina; entrano lame di luce che la
   abbagliano. Sconfitta, sfonda il muro: si vede il deserto di vetro e Nives esce.

### Come funziona lo scontro (`scripts/talpa.gd`, `scripts/stage_boss_c.gd`)

- La stella si colpisce solo quando è scoperta (anello che pulsa). Energia 110 / 110 / 100.
- **Fase 1**: il cumulo insegue Nives, si ferma e si gonfia 0,85 s, poi la talpa emerge e annusa.
  Varianti: tre zolle ad arco da lontano, tre artigliate in fila. Una mina o un colpo a terra sul
  cumulo la stanano: resta scoperta più a lungo.
- **Fase 2** (resa più dura dopo la prova di Francesco): ascolta 1,7 s dalla parete, poi balza
  sull'ultimo rumore (spari e mine, regole di `scripts/grotta/rumori.gd`). Un cristallo che suona copre
  gli spari: ci si schianta e resta confusa 2,6 s, ma al turno dopo non si fida e i cristalli restano
  spenti. In silenzio scuote la volta (tre sassi segnati, caduti prima che atterri) e sbaglia di
  quattro unità e mezza. A metà energia ascolta 1,3 s e, dopo il colpo a terra, balza una seconda volta
  dove si trova Nives (segno fermo per 0,9 s). Dopo il colpo resta scoperta fino a 2,5 s.
  Giocatore automatico: 12 vittorie su 12 coi cristalli, 0-2 vite perse, la fase dura 56-134 s (prima
  37 s); senza cristalli 2 su 4 entro sette minuti.
- **Fase 3**: carica da parete a parete (si salta o si attraversa a sfera). Ogni testata apre una lama di
  luce, fino a tre; se ci passa dentro resta abbagliata e la lama si spegne. A metà energia fa due
  cariche di fila. Sfinita, si travolge a sfera e sfonda il muro.
- Ritaglio: `tools/ritaglia_talpa.py`. Prove: `tests/prova_talpa.gd`. Taratura e video:
  `tests/video_talpa.gd`.

## Grafica

- Tavolozza: viola profondo, ardesia fredda, bianco sale, lilla; luce viola pallido dai cristalli e
  ambra dalle creature. **Nessuna luce verde o turchese**: si confonde con lo sfondo da ritagliare.
- Stile, sfondo verde, nemici rivolti a sinistra e boss a pezzi come nei biomi precedenti.
- Prompt e immagini originali: cartella del progetto, `salmastra/bioma-c/`.

### Note per il ritaglio

Le 43 tavole sono in `salmastra/bioma-c/<tappa>/originali/`, con i nomi usati in
`docs/prompt-bioma-c.md`; `raccolta-bioma-c.jpg` le mostra tutte insieme.

- Guardano a destra e vanno specchiate: `vescia-tavola`, `agarico-riferimento`,
  `agarico-pezzi`. Le altre creature guardano già a sinistra.
- Ali del Cervo Volante: prenderle da `livello3/prime-versioni/cervo-pezzi.jpg`,
  perché nella tavola corretta sono tinte di verde. Tutto il resto da `originali/`.
- Aloni sfumati sul verde ancora presenti: `tavola-oggetti` (lanterne, cristallo
  acceso), `agarico-pezzi` (spore), `vescia-tavola` (nuvole), `opilione-momenti`,
  `cervo-momenti`, `talpa-fase2` e `talpa-fase3` (stella accesa). Vanno tolti nel
  ritaglio, scartando i pixel mescolati col verde.
- `agarico-momenti`: due nuvole di spore sono tagliate al bordo del riquadro; usare
  quelle intere di `tavola-funghi`.
- `stage-boss/fondale-chiuso` e `fondale-aperto` coincidono ai lati: si può passare
  dall'uno all'altro quando il muro crolla.

## La Gola Buia, com'è fatta

`scripts/c_livello1.gd`: ingresso, colonne di sale, gola buia, volte, arena dell'Opilione.

- **Buio** (`scripts/buio.gd`, `velo` 0,84): le sagome del terreno si intuiscono sempre; i cristalli
  (`scripts/grotta/cristallo.gd`), le chiocciole e le lanterne fanno luce.
- **Rumori** (`scripts/grotta/rumori.gd`): spari, mine e schianti; li ascoltano nottole e grilli.
- **Soffitti** a non più di 6,5-7 unità dal percorso: le stalattiti che cadono si devono vedere prima.
- **Sei segreti**: il fronte falso del gradino, il camino, il cunicolo sotto il lastrone, il pilastro
  cavo, la cornice sotto l'orlo, la camera sotto il pavimento crepato. I primi tre trovati danno l'Eco.
- **Opilione delle Volte** (`scripts/grotta/opilione.gd`, vita 180): zampe a pezzi con le punte ferme
  dove poggiano. Lance, passeggiata, due scosse di stalattiti, lance; ogni discesa toglie al più 30. Prima
  delle lance il corpo si scosta di lato e una lancia interna punta Nives: il posto sicuro è sotto il corpo. Le lance si puntano in
  basso sopra il loro segno, cadono insieme al corpo e si conficcano nel terreno (il boss sta dietro al bordo del suolo).

Prove: `tests/prova_grotta.gd` (parti comuni), `tests/prova_c_livello1.gd` (`PARTE=percorso|segreti|boss|nemici`).

## Livello 2, «Il Bosco Pallido»: com'è fatto

`scripts/c_livello2.gd` e `scripts/grotta2/`; grafica ritagliata da `tools/ritaglia_grotta2.py`.

- **Tre zone e un'arena**: il sottobosco, i cappelli giganti sul vuoto, le radici al buio.
- **Cappelli** (`bosco.gd`): fanno rimbalzare; più in alto tenendo Salto, ancora di più col colpo a terra.
- **Nubi di spore**: bruciano, tre colpi le disperdono. Gli sfiatatoi le soffiano a intervalli.
- **Vescia**: colpita si gonfia e scoppia dopo 0,85 s; lo scoppio apre anche la roccia fragile.
- **Larva dei fili**: i fili trattengono, poi feriscono. Si passa a sfera o accovacciati.
- **Sei segreti**: danno il pezzo d'arma mancante, altrimenti un potenziamento.
- **Agarico Vecchio** (`agarico.gd`, vita 90): soffio, schianto, pioggia di spore. Le lamelle si
  feriscono solo a cappello sollevato; i posti dove cadono i semi sono segnati da lame di luce.

Prove: `tests/prova_c_livello2.gd` (`PARTE=1|2|3`), `tests/prova_c_boss2.gd` (`SFIDA=seme
PROFILO=medio|negato|esperto` simula uno scontro), `tests/video_c2.gd` (livello intero coi nemici svegli).
