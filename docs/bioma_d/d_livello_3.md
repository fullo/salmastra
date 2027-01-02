# Bioma D, livello 3: La Cattedrale del Vento

Terza tappa del deserto di vetro, dopo le Dune Lucide e il Bosco dei Fulmini. Scena
`scenes/d_livello3.tscn`, codice `scripts/d_livello3.gd` e `scripts/deserto3/`, grafica in `assets/d_3_cattedrale`
(ritagliata da `tools/ritaglia_d3.py` dalle tavole in `salmastra/bioma-d/livello3` della cartella del
progetto). Progetto del bioma: [bioma_d.md](../bioma_d.md).

## Meccaniche

- **Correnti** (`corrente.gd`): salgono da una bocca di sabbia, sollevano Nives e la tengono sospesa in
  cima, da dove si può ancora saltare (un balzo solo). **A sfera non reggono**: ci si cade attraverso.
  Alcune soffiano sempre, altre respirano a tempo; prima di ripartire la sabbia ribolle per 0,7 s.
- **Vele girevoli** (`vela.gd`): un colpo le gira e sposta il vento da una bocca all'altra dello stesso
  gruppo. Una raffica continua conta come un colpo solo. I puntini mostrano quale bocca soffia. Le vele di
  un gruppo girano insieme e ce n'è una a tiro da ogni sosta: non si resta mai bloccati.
- **Lenti** (`lente.gd`): si caricano (0,9 s, traccia sottile), poi il raggio spazza il suolo; le lastre
  fanno da riparo. Quelle spente bruciano una volta, se colpite, e spaccano il vetro incrinato.

- **Vetro, sabbia e raffiche** vengono dalle parti comuni (`LivelloDeserto`, vedi [bioma_d.md](../bioma_d.md)). Sul vetro
  si scivola; i pilastri con le bocche e il punto sotto la prima lente da colpire sono di sabbia, così ci si
  ferma. Le raffiche soffiano a x 81-106 e 218-239 (contro) e a x 436-492 (alle spalle, giù per la vetrata):
  mai sopra i vuoti da passare con le correnti.

Tutto si supera con le armi di partenza.

## Zone (unità U = 29 px, Y in alto)

1. **Le prime arcate** (x -14..100): la prima corrente senza rischi, poi il primo baratro.
2. **Le canne** (x 100..200): correnti a tempo, il pozzo d'aria, la discesa di vetro col salto a sfera.
3. **Le vele** (x 200..300): una vela che insegna, poi tre bocche da risalire girandola in viaggio.
4. **Le lenti** (x 300..396): raggi e ripari, la parete di vetro da bruciare.
5. **La navata** (x 396..500): salita di corrente in corrente fino a quota 24, poi la grande vetrata.

Da una corrente si raggiunge un piano distante al massimo 6-7 U dal suo centro: tenerne conto se si
spostano le bocche.

## Segreti (sei)

Danno il pezzo d'arma mancante, altrimenti il potenziamento indicato.

| Nome | Dove | Come | Premio |
|---|---|---|---|
| d3_cornicione | x 36, quota 10,8 | dalla cima della seconda corrente, all'indietro | Rosa |
| d3_pozzo | x 144,6, in fondo al pozzo d'aria | a sfera attraverso la corrente, poi a sinistra | Dischi |
| d3_vela | x 236, quota 13 | dalla prima delle tre bocche, all'indietro | Eco |
| d3_lente | x 364, sotto il pavimento | la lente spenta brucia il vetro incrinato (o colpo a terra) | Valanga |
| d3_guglia | x 400, quota 25,4 | dall'ultima corrente della navata, a sinistra | Rosa |
| d3_parete_falsa | x 426, ai piedi della navata | la parete falsa: colpi, mina o Eco | Dischi |

## Nemici (`creatura_vento.gd`)

- **Libellula elica**: sale (più in fretta nelle correnti), si ferma 0,35 s, poi scende in picchiata dritta.
- **Rotolacampo**: rotola verso Nives, drizza le spine per 0,75 s e scoppia in sei schegge. Abbattuto
  prima, si sbriciola senza far danno.

Dalle parti comuni: Stercorari (x 98, 281), Gechi specchio (x 163, 394), Locuste (x 228, solo con la raffica, e 471).

## Boss intermedio: la Mantide di Vetro (`mantide.gd`)

Una fase, vita 240, sala x 500..528. Una regola: ad ali aperte il cuore nel petto prende danno, al
massimo 44 per apertura. Il cuore è alto: lo si prende saltando, in diagonale o dalle bocche d'aria.

- **Fendente**: si avvicina, alza le lame per 0,75 s (zona segnata a terra), le cala davanti a sé.
- **Lame di vento**: una riga di luce ne mostra la quota. Le basse si saltano, sotto le alte ci si accovaccia.
- **Raffica**: apre le ali per 3,6 s, le bandiere si alzano e dopo 0,7 s soffia il vento comune del bioma. Sulla sabbia opaca (x 504-508 e 520-524) si resta quasi
  fermi; ai lati si svegliano due correnti.
- **Salto**: vola ad ali aperte dall'altra parte; l'ombra segna dove atterra.

Sotto metà vita è più veloce, lancia una lama in più e nella raffica alterna lame basse e alte. Una vita
persa fa ricominciare lo scontro. Vinta, la parete di destra va in frantumi; fine del livello a x 548.

## Taratura della Mantide

Giocatore simulato, 3 vite e armi di partenza, sul vetro scivoloso: riflessi 0,15 s 8 vittorie su 8 senza
ferite; 0,30 s 8 su 8, da 1 a 5 ferite; 0,40 s 6 su 6, una con una vita persa; 0,50 s 1 su 8. Non ancora
provata da una persona.

## Prove

`tests/prova_d_livello3.gd` (`-- meccaniche|percorso|segreti` per una parte sola; il percorso è una corsa
unica dall'inizio all'arena), `tests/prova_mantide.gd` (boss; `-- duello <riflessi> <partite>` per il
giocatore simulato), `tests/foto_d_livello3.gd` e `tests/foto_mantide.gd` (schermate).
