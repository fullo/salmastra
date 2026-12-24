# Bioma D: il deserto di vetro

Sfondato il muro della grotta, Nives esce all'aperto: un deserto dove fulmini antichissimi hanno fuso
la sabbia in vetro. Lo attraversa fino all'ultima duna, che nasconde la città riemersa (bioma E).
Niente acqua e niente piante. Questo documento fissa il progetto e guida la grafica.

**Stato:** le quattro tappe sono costruite; in fondo ci sono le parti comuni e le note di costruzione.

**Idea guida: vetro e vento.** Sul vetro lucido si scivola, e il vento a raffiche spinge chi scivola.
La sabbia opaca, invece, tiene: il giocatore impara a leggere il terreno dal suo riflesso.

- **Vetro lucido**: poca aderenza. A sfera si prende ancora più velocità.
- **Sabbia opaca**: aderenza normale. È sempre riconoscibile, perché non ha riflessi.
- **Vento**: raffiche a intervalli, annunciate dalle bandiere di stoffa e dalle strisce di sabbia.
  Spinge Nives, i nemici leggeri e le sfere di vetro. Le onde di vetro fanno da riparo.

**Arma nuova: la Folgore** (3 pezzi, nei segreti del livello 1: punta di folgorite, bobina di bronzo,
ampolla d'ambra). Un arco elettrico corto che salta da un nemico all'altro, fino a tre bersagli, e
riaccende le folgoriti spente che chiudono certi segreti. Come sempre, nessun passaggio obbligato e
nessun boss la richiede.

*Folgorite* è una parola vera: il tubo di vetro che un fulmine lascia nella sabbia.

## Tappe

| Tappa | Scena | Ambiente | Meccanica | Boss |
|---|---|---|---|---|
| 1. Le Dune Lucide | `d_livello1.tscn` | dune di vetro come onde ferme, mattino | scivolare; raffiche e ripari | il Formicaleone |
| 2. Il Bosco dei Fulmini | `d_livello2.tscn` | alberi di folgorite, temporale secco | fulmini annunciati che fondono la sabbia in piattaforme | lo Scorpione Parafulmine |
| 3. La Cattedrale del Vento | `d_livello3.tscn` | archi e canne di vetro, tardo pomeriggio | correnti che sollevano; vele girevoli; lenti che bruciano | la Mantide di Vetro |
| 4. L'Ultima Duna | `stage_boss_d.tscn` | l'occhio della tempesta di sabbia | tre fasi | la Vipera Cornuta |

Ogni livello ha almeno cinque segreti. Nei livelli 2 e 3 danno i pezzi mancanti o un potenziamento.

## Nemici

- **Stercorario** (comune a tutto il bioma): scarabeo che spinge una sfera di vetro. La sfera gli fa
  da scudo; la calcia via, e il vento la porta lontano.
- **Locusta di vetro** (comune): salta e vola; durante le raffiche arriva portata dal vento.
- **Geco specchio** (comune): immobile si confonde col vetro; colpisce con la lingua da lontano.
- **Istrice di folgorite** (livello 2): drizza gli aculei, che si accendono, poi li scaglia ad arco.
- **Lucciola di folgore** (livello 2): a coppie tendono un arco elettrico; abbattuta una, si spegne.
- **Tarantola del tubo** (livello 2): vive in una folgorite cava e balza fuori dal coperchio.
- **Libellula elica** (livello 3): sale con le correnti e scende in picchiata.
- **Rotolacampo di vetro** (livello 3): palla di fili di vetro spinta dal vento; scoppia in schegge.

## Boss intermedi (una fase)

- **Formicaleone**: larva dalle grandi mandibole in fondo a un imbuto di sabbia di vetro che trascina
  verso il centro. Lancia sabbia, poi scatta con le mandibole (preavviso: si aprono e tremano). A vuoto
  resta disteso e scopre la sacca d'ambra dietro la testa, il punto debole.
- **Scorpione Parafulmine**: alza la coda, il fulmine la carica e corrono scintille a terra. Poi pianta
  il pungiglione e resta bloccato: il bulbo, basso e raggiungibile, è il punto debole.
- **Mantide di Vetro**: fendenti con le lame, poi lame di vento. Per sollevare la raffica apre le ali e
  scopre il cuore arancio nel petto, il punto debole. Le chiazze di sabbia opaca aiutano a restare fermi.

## Mega boss: la Vipera Cornuta (tre fasi)

Vipera colossale coperta di scaglie di vetro, con due corna di bronzo. Punto debole: la sacca di vetro
fuso in gola, che si vede solo a bocca aperta.

1. **Sul vetro**: avanza di traverso, si raccoglie e scatta. Se si schiva, le zanne restano conficcate
   nel pavimento e la gola è scoperta.
2. **Nella bufera**: avvolta a una colonna, scuote le scaglie che cadono come grandine, poi si sporge e
   soffia il vento. Bisogna colpire la gola restando al riparo; ferita abbastanza, cade stordita.
3. **La muta**: perde la pelle di vetro e resta incandescente, più veloce. Sputa gocce di vetro fuso che
   raffreddandosi diventano terreno scivoloso. Sconfitta, si irrigidisce in una statua che si spezza
   contro la duna: la duna crolla e appare la città riemersa.

Difficoltà come per gli altri boss: dura per il giocatore medio, vincibile imparando i tempi.

### Come funziona lo scontro

Scena `scenes/stage_boss_d.tscn`; regole in `scripts/vipera.gd` e `scripts/stage_boss_d.gd`. La gola si
colpisce solo quando ha l'anello che pulsa. Nessuna fase richiede un'arma da assemblare.

- **Pavimento**: lastre di vetro (si scivola) con tre chiazze di sabbia (si sta fermi).
- **Fase 1**: striscia fino a sette passi da Nives e si raccoglie; il segno a terra la segue, poi si
  ferma e dopo mezzo secondo abbondante arriva lo scatto. Si scappa all'indietro o la si attraversa a
  sfera. Varianti: due scatti di fila; una capocciata che manda due onde di sabbia, da saltare.
- **Fase 2**: avvolta alla colonna alterna soffio e scaglie. Il soffio spinge verso le punte di vetro
  alle pareti e porta schegge: dietro le due onde di vetro non arriva niente, e da lì si spara alla
  gola (lo mostra l'ombra guida). Un soffio intero però rompe l'onda, che si riforma dopo sette secondi:
  bisogna cambiare lato. Ferita abbastanza, la Vipera cade stordita e risale più cattiva: dopo la prima
  caduta fa piovere scaglie sul riparo mentre soffia, dopo la seconda soffia due volte di fila (al secondo soffio
  si passa alle sue spalle). Ogni volta che si riavvolge le onde sono di nuovo intere. Le punte alle pareti
  escono solo quando soffia.
- **Fase 3**: sputa gocce segnate a terra; le pozze scottano (non a sfera), poi per qualche secondo sono
  vetro scivoloso. Attraversa la sala strisciando, e dopo ansima a gola scoperta. Sotto metà energia:
  quattro gocce e traversata di andata e ritorno.
- **Finale**: diventa una statua; travolta a sfera va in pezzi contro la duna, che crolla e mostra la
  città riemersa. Al centro della sala Nives vi si incammina.
- Dopo una vita persa Nives si rialza sul posto e lo scontro continua; finite le vite si riprende dalla fase raggiunta.

Taratura con il giocatore automatico (`tests/video_vipera.gd`): otto vittorie su otto usando i ripari, in
3-5 minuti, con 1-3 vite perse, di cui una o due nella fase 2 (resa più dura dopo la prova di
Francesco: «seconda fase troppo semplice»).
Prove: `tests/prova_vipera.gd`. Ritaglio: `tools/ritaglia_vipera.py`; suoni: `tools/genera_suoni_vipera.py`.

## Grafica

- Tavolozza: rosa polvere, malva fumo, ambra miele, arancio bruciato, ocra, prugna, bianco sale.
  **Niente verde, turchese o blu.** Il livello 2 è più scuro, il 3 e lo stage più caldi.
- **Il vetro è sempre disegnato opaco**: se fosse trasparente, il verde dello sfondo resterebbe dentro
  gli sprite dopo il ritaglio.
- Fondali di tono medio-scuro, perché Nives e i colpi chiari si leggano bene.
- Stile, sfondo verde, nemici rivolti a sinistra e boss a pezzi come nei biomi precedenti.
- Prompt: `docs/prompt-bioma-d.md` (44 tavole). Immagini originali: cartella del progetto,
  `salmastra/bioma-d/<tappa>/originali/`.

### Note per il ritaglio

Le 44 tavole sono in `salmastra/bioma-d/<tappa>/originali/`, con i nomi usati in
`docs/prompt-bioma-d.md`; `raccolta-bioma-d.jpg` le mostra tutte insieme.

- **Sfondo diverso nelle tavole 05-08** (`stercorario`, `locusta`, `geco`, `formicaleone-riferimento`):
  verde spento, circa (69, 124, 69), invece di (0, 255, 0). È uniforme: basta usare quel colore come
  chiave.
- Le tavole 01-08 sono a metà risoluzione (1344x756, fondali 2048x512): bastano per il gioco, ma la
  scala di ritaglio va calcolata tavola per tavola.
- Aloni sfumati sul verde: cuore acceso in `mantide-pezzi`, bulbo e scintille in `scorpione-*`, scariche
  in `lucciola-tavola` e `tavola-fulmini`, sacca accesa in `vipera-fase3`. Vanno scartati i pixel
  mescolati col verde.
- `scorpione-pezzi`: il segmento grande della coda ha un buco da cui si vede il verde. Usare quello medio
  ingrandito.
- `tavola-vento`: il quarto stato della bocca d'aria è tagliato in alto; sopra va la colonna di vento.
- `stage-boss/fondale-duna` e `fondale-citta` hanno la stessa inquadratura: si passa dall'uno all'altro
  quando la duna crolla.
- `formicaleone-pezzi`: la testa ha due attacchi vuoti per le mandibole; usare la riga 2 (vicine chiare,
  lontane scure). La sacca d'ambra va posata dietro la testa, come in `formicaleone-momenti`.
- `vipera-fase2`: la colonna è disegnata insieme alla Vipera; quando cade (riga 4) la colonna non c'è
  più e va messa quella di `stage-boss/elementi`.
- In `prime-versioni/` ci sono le due tavole poi corrette: non usarle.
- In `altre-versioni/` ci sono i doppioni non usati di 10, 11, 12 e 13.

## Parti comuni nel codice

Stanno in `scripts/deserto/` e `scripts/folgore.gd`; la grafica in `assets/deserto/` (ritaglio:
`tools/prepara_deserto.py`), i suoni da `tools/genera_suoni_deserto.py`. Prova: `tests/prova_deserto.gd`;
esempio minimo di livello: `tests/campo_deserto.gd`.

- **Livello**: la tappa estende `LivelloDeserto`. Materiali pronti: `"vetro"`, `"sabbia"`, `"fragile"`,
  `"fondo"`. Per aggiungerne: `materiali["nome"] = [cartella, cima, pieno, bordo]` e, se scivola,
  `lucidi.append("nome")`, prima di costruire.
- **Dove si scivola**: su ogni corpo del gruppo `"vetro"` (si può aggiungere e togliere durante il gioco) e
  sulle chiazze posate con `_chiazza(pos, larghezza)`, che spariscono con `queue_free()`.
- **Raffiche** (`raffiche`): `raffiche.zone = [[x0, x1, verso]]` in unità (verso 0 = alternato), tempi
  `calma`, `preavviso`, `soffio`; ripari in `raffiche.ripari` (Rect2 in pixel, modificabili). Un boss usa
  `raffiche.comanda(verso, forza, preparazione)` e `raffiche.smetti()`, oppure `spinta_extra` per una spinta
  che si sente ovunque. `nives.vento` lo scrive questo nodo a ogni fotogramma: non scriverlo da fuori.
  Chi si muove col vento legge `vento_in(punto)` dal gruppo `"raffiche"`.
- **Oggetti**: `_bandiera(x, y)`, `_onda(x, y, verso)` (riparo), `_oggetto(nome, pos)`, `_piattaforma(x0, x1, y)`
  (lastra di vetro), `_cede(piattaforma)`, `_porta_di_folgore(folgorite, porta, id, premio)`.
- **Nemici comuni**: `_del_deserto("stercorario" | "locusta" | "geco", pos, opzioni)`; per la locusta
  `{"col_vento": true}` la fa arrivare solo con una raffica.
- **Folgore**: arma `"folgore"` in Partita (3 pezzi). Colpisce il gruppo `"bersaglio"`, salta le sfere di vetro
  (gruppo `"scudo"`), chiama `accendi()` sui nodi del gruppo `"folgorite"`, che devono avere `accesa_ora`.
- **Boss**: `arena_x0`, `arena_x1`, `arena_y`, `musica_boss`, `testo_vittoria` e la funzione `_nuovo_boss()`.

## Livello 1 nel codice: «Le Dune Lucide»

- `scripts/d_livello1.gd`: quattro zone (Fuori dalla grotta, Le onde ferme, I crinali, Verso la conca) e l'arena x 398-420,6, un imbuto di sabbia. Il vento soffia contro nella zona 2, cambia verso nella 3, spinge verso i baratri nella 4; le onde riparano.
- Sei segreti: i primi tre danno i pezzi della Folgore (gradino dal fronte falso, lastra sotto l'orlo, salto lungo col vento alle spalle, insegnato dall'ombra guida `vento`); poi la camera sotto il vetro incrinato, la porta di folgorite (chiede la Folgore, non è mai obbligata) e il cunicolo a sfera.
- `scripts/deserto/formicaleone.gd`: vita 110, al più 30 a ogni uscita. Lancio di zolle con segno a terra, poi mandibole che tremano (1 s; 0,8 sotto metà vita) e scatto da saltare; disteso, la corazza copre solo la testa e la sacca si colpisce da dietro mirando in diagonale o dall'alto. Il giocatore automatico lo batte in 35 s con la sola Rosa al primo livello, perdendo metà dell'energia.
- Prova: `tests/prova_d_livello1.gd` con `PARTE=percorso|segreti|boss|nemici`; foto con `tests/foto_d_livello1.gd`.

## Livello 2 nel codice: «Il Bosco dei Fulmini»

Scena `scenes/d_livello2.tscn`, script `scripts/d_livello2.gd`, oggetti in `scripts/vetro2/`, grafica in
`assets/vetro2/` (ritaglio: `tools/ritaglia_vetro2.py`), suoni da `tools/genera_suoni_vetro2.py`.

- **Idea**: i fulmini sono pericolo e strumento insieme. Dove cadono sulla sabbia la fondono in una lastra
  che regge Nives per pochi secondi; colpendo un albero cavo si chiama il fulmine quando serve.
- **Zone**: «I rami a punta» (si impara a passare accanto agli alberi e a chiamare il fulmine), «Le colonne
  di sabbia» (salita e traversate sulle lastre), «Il cuore del temporale» (i fulmini seguono Nives, si corre
  da un riparo all'altro; a tratti il suolo è vetro e soffia il vento).
- **Regola delle attese**: dove si deve aspettare una lastra non cadono fulmini del temporale e non soffia vento.
- **Sette segreti**: `tana_delle_radici`, `porta_di_folgorite`, `ramo_alto`, `sotto_le_colonne`,
  `parete_falsa`, `roccia_incrinata`, `ramo_dello_spiazzo`. Danno il pezzo di Folgore mancante, se c'è.
- **Nemici propri**: istrice, lucciole in coppia (unite da una scarica), tarantola. In più stercorario e locusta.
- **Scorpione Parafulmine**: vita 90, una fase. Dopo il colpo di pungiglione il bulbo resta piantato a terra
  ed è il momento di sparare; mentre si carica, un colpo alla cima di un albero gli toglie il fulmine.
- **Taratura coi giocatori simulati**: il medio vince 12 volte su 12, 9 al primo tentativo, in circa 45 s;
  l'esperto 4 su 4 al primo; chi non schiva mai non vince. Nessuna persona l'ha ancora provato.
- **Prove**: `tests/prova_d_livello2.gd` (`PARTE=1|2|3`), `tests/prova_d_boss2.gd` (`SFIDA=n PROFILO=medio`),
  `tests/video_d2.gd` (percorso coi nemici svegli: 93 s, nessuna vita persa).
