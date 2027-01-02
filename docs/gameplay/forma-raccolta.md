# Il tempo della forma raccolta

Richiesta di Francesco (27 dicembre 2026): restando sempre a sfera si era immortali e si poteva finire il gioco quasi
senza fare nulla. Prima la forma raccolta non aveva limiti.

- **Durata**: 15 secondi. In piedi si ricarica in proporzione, tutta in 5 secondi (`sfera_durata` e `sfera_ricarica` in
  `scripts/giocatrice.gd`). La barra è in alto, accanto all'energia.
- **Preavviso**: negli ultimi 3 secondi Nives lampeggia di rosso, con un tintinnio al secondo; la prima volta in ogni
  tappa compare anche un consiglio.
- **Oltre il tempo**: subito una casella di energia, poi una al secondo, uguale in ogni modalità. Rimasta una casella sola,
  Nives si rialza a forza e può raccogliersi di nuovo solo a ricarica completa. Lo sforzo non fa mai perdere una vita.
- **Dove non c'è posto per stare in piedi** resta raccolta, senza perdere altro, e si rialza appena può: nessuno resta
  bloccato.
- Rialzandosi dopo una vita persa la corazza è carica. Dentro i tubi delle Condotte il tempo non scorre.

## I passaggi obbligati

`STAGE=c_livello1 godot --headless --path . --fixed-fps 60 -s tests/misura_cunicoli.gd` cerca tutti i punti di una tappa in
cui si sta solo raccolti e fallisce se uno richiede più di 7,5 secondi a 6 unità al secondo (un terzo della velocità
massima). Sulle venti tappe il più lungo è il cunicolo sotto l'argine del porto (livello 2): 13,5 unità, 2,2 secondi.

Gli altri tratti da fare a sfera, calcolati dai loro numeri:

| Dove | Quanto dura |
|---|---|
| La valanga della Cresta Bianca, dalla partenza allo sperone | circa 9 secondi alla velocità della valanga, meno a sfera |
| Le ruote a sfera dei Tetti Sepolti, col giro in più del segreto | circa 5 secondi |
| I magneti del Cantiere, da un capo all'altro | da 2 a 4 secondi |

Chi aggiunge una tappa tenga questi tratti sotto la metà dei 15 secondi, o ci metta in mezzo un punto dove stare in piedi.

Prova: `tests/prova_sfera.gd`.
