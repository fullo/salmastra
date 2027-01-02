# Bioma E, livello 3: Il Cantiere

Terza tappa della città riemersa, dopo i Tetti Sepolti e le Condotte. Scena `scenes/e_livello3.tscn`, codice
`scripts/e_livello3.gd` e `scripts/citta3/`, grafica in `assets/e_3_cantiere` (ritagliata da `tools/ritaglia_e3.py` dalle
tavole in `salmastra/bioma-e/livello3` della cartella del progetto), suoni e musiche da
`tools/genera_suoni_e3.py`. Progetto del bioma: [bioma_e.md](../bioma_e.md).

## Macchine

- **Nastri** (`nastro.gd`): portano chi ci sta sopra; le frecce dicono da che parte. Quelli contrari si superano
  a sfera. Staccandosi in piedi la spinta si perde subito.
- **Presse** (`pressa.gd`): tremano, calano, risalgono piano. Schiacciano anche i nemici.
- **Magneti** (`magnete.gd`): sollevano solo la sfera, che è di metallo. Aprendosi ci si stacca e si può ancora
  saltare; anche il colpo a terra stacca. Alcuni partono solo col carico e tornano da soli, uno va e viene,
  uno si accende a tempo e ronza 0,7 s prima. Non si resta mai bloccati.
- **Forni** (`forno.gd`): si attizzano, poi soffiano a lungo. Quello spento è un passaggio.
- **Piattaforme appese** (`appesa.gd`): alcune si muovono, altre cedono sotto i piedi e poi tornano.

Tutto si supera con le armi di partenza.

## Zone (unità U = 29 px, Y in alto)

1. **I nastri** (x -14..100): il nastro amico, quello contrario, due sospesi sul vuoto.
2. **Le presse** (x 100..200): una pressa, tre in fila su un nastro, il forno, il nastro contrario.
3. **I magneti** (x 200..306): quello che insegna, quello che va e viene, quello a tempo.
4. **Lo scafo mai finito** (x 306..405): cani di guardia, le lastre incrinate, le catene che cedono.
5. **La grande gru** (x 405..540): montacarichi, magnete fino in cima, il braccio, la discesa nel bacino.

Un salto semplice di corsa copre circa 9 U, il balzo in diagonale da un magnete circa 5 U.

## Segreti (nove, tre sono lanterne)

Danno il pezzo della Calamita (o di un'altra arma) mancante, altrimenti il potenziamento indicato.

| Nome | Dove | Come | Premio |
|---|---|---|---|
| e3_sotto_il_nastro | x 31, sotto il nastro contrario | a sfera, dalla fossa in fondo | Rosa |
| e3_forno_spento | x 173, dietro il forno freddo | a sfera, attraverso il forno | Dischi |
| e3_sotto_il_magnete | x 235, il pilastro basso | lasciandosi cadere dal magnete, che poi riporta su | Eco |
| e3_stiva | x 364, sotto le lastre | mina o colpo a terra | Valanga |
| e3_saracinesca | x 397, dietro la saracinesca | la Calamita, o il condotto dalla fossa a x 407 | Folgore |
| e3_cima | x 440, quota 33 | restando attaccati al magnete della gru | Rosa |
| e3_lanterna_bacino | x 521, in fondo alla discesa nel bacino | con la Torcia | Dischi |
| e3_lanterna_murata | x 171, tetto dell'officina | si rompe il blocco, poi la Torcia | Rosa |
| e3_lanterna_alta | x 305, quota 20 | fuori portata dei salti, si accende da terra | energia |

Una quarta lanterna (x 420) sveglia un Cane e una Rana; battuti, dà energia. Non conta fra i segreti.

## Nemici (`creatura_cantiere.gd`)

- **Cane tenaglia** (vita 6): corre, si raccoglie, balza. Se manca il morso resta piantato: danno doppio.
- **Rana pressa** (vita 9): salta dove vede il segno, batte e poi sfiata: danno doppio.

Dalle parti comuni: Piccioni (x 36, 268, 349, 489), Topi caldaia (x 118, 225, 361, 418), un Ragno (x 149).

## Boss intermedio: la Gru (`gru.gd`)

Una fase, vita 240, arena x 540..568. Una regola: quando il becco resta piantato a terra il forno alla base del
collo è aperto (con l'anello) e prende danno, al massimo 44 per apertura.

- **Becco**: il segno a terra segue Nives, poi si ferma e si riempie (0,7 s): ci si sposta. Poi resta piantata.
- **Penne**: apre le ali; le penne cadono sui segni a terra, tra un segno e l'altro c'è posto.
- **Gancio**: cala sotto il petto (0,85 s) e corre raso terra fin dove arriva la striscia, poi torna: si esce dalla
  striscia, o si salta due volte.

Quando è ferma le si passa sotto; mentre cammina le zampe fanno male, ma a sfera si passa. Sotto metà vita è più
veloce, picchia due volte prima di restare piantata e lancia una salva in più. Persa una vita Nives si rialza sul
posto; lo scontro ricomincia solo quando le vite finiscono. Vinta, la chiusa di destra cede; fine del livello a x 586.

Giocatore simulato con le armi di partenza e tre vite, quattro partite per riga:

| Riflessi | Vinte | Vite perse nelle vinte | Ferite nelle vinte |
|---|---|---|---|
| 0,30 s (medio) | 4 su 4 | 0 | 2-3 |
| 0,40 s | 4 su 4 | 0 | 1-3 |
| 0,50 s (lento) | 2 su 4 | 0 | 1-2 |

Il simulato conosce già le mosse: una persona al primo incontro ne perderà di più.

## Prove

- `tests/prova_e_livello3.gd` (`-- meccaniche`, `percorso`, `segreti`, `lanterne`). Il percorso è una corsa unica
  dalla partenza all'arena, ma senza creature: quelle si provano a parte.
- `tests/prova_gru.gd`; con `-- duello <riflessi> <partite>` il giocatore simulato.
- Foto: `tests/foto_e_livello3.gd`, `tests/foto_gru.gd`.
