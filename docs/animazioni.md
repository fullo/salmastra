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

## Cosa manca: servono disegni nuovi

Corazza e Sentinella hanno poche pose intermedie e scivolano ancora (circa il doppio della strada nella Corazza);
Mantide e Scorpione camminano quasi senza muovere le zampe; la Gargolla ha tre pose; le due gambe di Nives in corsa
si confondono. I prompt per le tavole sono in `docs/prompt-camminate.md`.

## Strumenti

LibreSprite 1.1 funziona senza schermo (`libresprite -b`): converte le strisce in `.ase` con i fotogrammi separati,
GIF e fogli, ed esegue script. Le correzioni di misura (allineamenti, ordine, ritagli) restano negli script Python di `tools/`,
che si possono rilanciare.
