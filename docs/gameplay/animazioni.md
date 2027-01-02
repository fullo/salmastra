# Animazioni: cosa è stato controllato e come si tengono fluide

Richiesta di Francesco (24 dicembre 2026): cercare pattinamenti, ritagli sporchi e distorsioni, e rendere i movimenti più fluidi.

## Difetti trovati e corretti

| Difetto | Dove | Rimedio |
|---|---|---|
| Il corpo scivola di lato e a fine ciclo scatta indietro (14–50 px) | Talpa fasi 1 e 3, Piovra fase 2, Cervo Volante, Lepisma | Il passo vero delle colonne della tavola, misurato, al posto di quello teorico: `ritaglia_talpa.py`, `ritaglia_piovra.py`, `ritaglia_c3.py` |
| Pose di corsa fuori ordine, fucile che salta | Nives (corsa, corsa in salita, corsa sparando, corsa mirando in alto) | Ordine delle pose per fase del passo e allineamento sulla visiera: `ritaglia_pose.py`, `ritaglia_sprite.py`, `componi_pose.py` |
| Cinque pose su sei girate al contrario | Scarabeo, camminata | `specchia` in `ritaglia_mostri.py` |
| Zampe che non seguono la strada fatta | Quattordici animazioni, vedi `Passo.STRADA` | `scripts/passo.gd` |
| Tremolio di un pixel mentre si corre | Nives in tutti i livelli | La telecamera si muove dopo Nives, a distanza intera in pixel (`LivelloBase._segui`) |
| Pezzi della posa accanto o disegni tagliati sul bordo | Geco (lingua), Formicaleone (lancio della sabbia), Topo, Lepisma, Nives al muro | Ogni frammento va alla colonna in cui sta il suo centro (`taglio` in `prepara_deserto.creature`) |

## Regole per le animazioni nuove

- Prima di montare una tavola generata, misurare il passo vero delle colonne: Gemini non lo rispetta quasi mai.
- Una creatura che cammina a velocità costante si aggancia con `Passo.lega(sprite, "specie")` e una voce in `STRADA`
  (pixel percorsi in un ciclo). Chi avanza a scatti pesati sul fotogramma (`PESI_PASSO`) non deve averlo.
- Prova: `tests/prova_fluidita.gd`. Ripresa a camera ferma: `tests/clip_passo.gd`.

## Pose nuove montate dalle tavole

Corazza e Sentinella (con e senza scudo), Mantide, Scorpione e Gargolla hanno adesso camminate a 8 pose; le quattro corse
di Nives ne hanno 12. Non sono tavole nuove: `tools/rimonta_passi.py` stacca coscia, stinco e piede dai disegni originali,
alla misura della tavola, li muove con le regole di un passo e solo alla fine riduce tutto alla misura del gioco.

La Testuggine della Frana ha una camminata a 8 pose fatta con `tools/passo_testuggine.py`: zampe tozze, che scorrono riga per riga
senza ruotare. Va lanciato dopo `prepara_montagna.py`.

- **I due passi devono essere uguali.** La corsa della 0.8.7 usava pose disegnate a mano libera, con un passo più lungo
  dell'altro: Nives sembrava zoppicare. Adesso le gambe fanno lo stesso movimento a mezzo ciclo di distanza
  (lo controlla `tests/prova_fluidita.gd`), e la gamba lontana è più scura.
- **Ginocchia di Nives** (due osservazioni di Francesco): la coscia che avanza non supera i 45 gradi, altrimenti sembra
  una marcia a ginocchia alte; la gamba d'appoggio è quasi distesa, altrimenti sembra che corra seduta. Per questo le
  corse sono alte 60 pixel, come Nives in piedi. I valori sono in `CORSA` e `CORSA_BUSTO`.
- **Mira in su-avanti:** corsa, salto e posa da ferma usano lo stesso busto, `assets/nives/originali/busto-su.png`,
  proteso come nella corsa. Viene dalla tavola del salto, ridotta con le sfumature; a mano sono ritoccati solo visiera,
  sciarpa e giunture. Se cambia, rilanciare `componi_pose.py` e `rimonta_passi.py`.
- **Aspetto sfumato (scelta di Francesco):** nella 0.8.11 la corsa era ridisegnata con pochi colori e contorni netti;
  la sua risposta è stata «troppo pixxelato, prima era più smooth». Le pose di Nives conservano le sfumature delle
  tavole: i ritocchi a mano servono per giunture e piccoli difetti, senza ridurre i colori né indurire i contorni.
- Ordine degli strumenti: prima tutti i `ritaglia_*`, `prepara_citta.py` e `componi_pose.py`, poi `rimonta_passi.py`,
  poi `rifinisci_ase.sh` per ogni striscia. Rilanciare un ritaglio rimette le camminate vecchie.
- Se cambia la falcata, aggiornare la voce in `Passo.STRADA`; se cambia il numero di pose, il ritratto in `bestiario.gd`.
- Le tavole di Mantide e Corazza sono lette da `/mnt/project-files/salmastra/` (cartella del progetto, non nel repository).

I prompt di [camminate.md](prompt/camminate.md) restano come alternativa, se un giorno si volessero pose disegnate da capo.

## Strumenti

LibreSprite 1.1 funziona senza schermo (`libresprite -b`): converte le strisce in `.ase` con i fotogrammi separati,
GIF e fogli, ed esegue script. Le correzioni di misura (allineamenti, ordine, ritagli) restano negli script Python di `tools/`,
che si possono rilanciare.

`tools/rifinisci_ase.sh striscia.png pose uscita.ase` apre la striscia in LibreSprite, toglie i pixel isolati, chiude i
buchi di un pixel, salva l'`.ase` e riscrive la striscia. Dopo un ritocco a mano dell'`.ase`, `SOLO_ESPORTA=1` riporta
solo il risultato nel gioco. `LIBRESPRITE` indica l'eseguibile.
