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
riaccende le folgoriti spente che chiudono certi segreti. Serve per arrivare
al boss di fine bioma: [armi-di-bioma.md](gameplay/armi-di-bioma.md).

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

## Documenti

| Tappa | Com'è fatta | Prompt delle immagini |
|---|---|---|
| Le Dune Lucide | [d_livello_1.md](bioma_d/d_livello_1.md) | [d_livello_1.md](bioma_d/prompt/d_livello_1.md) |
| Il Bosco dei Fulmini | [d_livello_2.md](bioma_d/d_livello_2.md) | [d_livello_2.md](bioma_d/prompt/d_livello_2.md) |
| La Cattedrale del Vento | [d_livello_3.md](bioma_d/d_livello_3.md) | [d_livello_3.md](bioma_d/prompt/d_livello_3.md) |
| L'Ultima Duna | [d_stage_boss.md](bioma_d/d_stage_boss.md) | [d_stage_boss.md](bioma_d/prompt/d_stage_boss.md) |

- [Parti comuni nel codice](bioma_d/d_parti_comuni.md)
- [Grafica e note per il ritaglio](bioma_d/d_grafica.md)
- [Mostri e boss del bioma](gameplay/mostri.md#deserto-di-vetro), nella guida ai mostri
- [Gameplay](gameplay.md): armi, segreti e regole comuni a tutti i biomi
