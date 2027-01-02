# Bioma C: la grotta

Battuto il Gipeto delle Frane, Nives entra nella grotta che la frana teneva chiusa. La attraversa
fino al muro che la separa dal deserto di vetro (bioma D). Niente acqua: laghi e fiumi sono asciutti,
restano sale, cristalli e creature che vivono senza luce. Questo documento fissa il progetto e
guida la grafica.

**Stato:** le quattro tappe sono costruite; come sono fatte sta nei documenti elencati in fondo.

**Idea guida: luce e suono.** Nella grotta si vede poco. I cristalli colpiti risuonano e si
illuminano per qualche secondo, e certe creature si orientano solo con l'udito.

**Arma nuova: l'Eco** (3 pezzi, nei segreti del livello 1). Un'onda d'urto ad arco, corta e larga,
che attraversa le pareti sottili, fa risuonare i cristalli e rivela le pareti false. Serve per arrivare
al boss di fine bioma: [armi-di-bioma.md](gameplay/armi-di-bioma.md).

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

## Documenti

| Tappa | Com'è fatta | Prompt delle immagini |
|---|---|---|
| La Gola Buia | [c_livello_1.md](bioma_c/c_livello_1.md) | [c_livello_1.md](bioma_c/prompt/c_livello_1.md) |
| Il Bosco Pallido | [c_livello_2.md](bioma_c/c_livello_2.md) | [c_livello_2.md](bioma_c/prompt/c_livello_2.md) |
| Il Geode | [c_livello_3.md](bioma_c/c_livello_3.md) | [c_livello_3.md](bioma_c/prompt/c_livello_3.md) |
| Il Muro di Luce | [c_stage_boss.md](bioma_c/c_stage_boss.md) | [c_stage_boss.md](bioma_c/prompt/c_stage_boss.md) |

- [Grafica e note per il ritaglio](bioma_c/c_grafica.md)
- [Mostri e boss del bioma](gameplay/mostri.md#grotta), nella guida ai mostri
- [Gameplay](gameplay.md): armi, segreti e regole comuni a tutti i biomi
