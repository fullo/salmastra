# Bioma D, livello 2: Il Bosco dei Fulmini

Scena `scenes/d_livello2.tscn`, script `scripts/d_livello2.gd`, oggetti in `scripts/vetro2/`, grafica in
`assets/d_2_fulmini/` (ritaglio: `tools/ritaglia_vetro2.py`), suoni da `tools/genera_suoni_vetro2.py`.

- **Idea**: i fulmini sono pericolo e strumento insieme. Dove cadono sulla sabbia la fondono in una lastra
  che regge Nives per pochi secondi; colpendo un albero cavo si chiama il fulmine quando serve.
- **Zone**: «I rami a punta» (si impara a passare accanto agli alberi e a chiamare il fulmine), «Le colonne
  di sabbia» (salita e traversate sulle lastre), «Il cuore del temporale» (i fulmini seguono Nives, si corre
  da un riparo all'altro; a tratti il suolo è vetro e soffia il vento).
- **Regola delle attese**: dove si deve aspettare una lastra non cadono fulmini del temporale e non soffia vento.
- **Sette segreti**: `tana_delle_radici`, `porta_di_folgorite`, `ramo_alto`, `sotto_le_colonne`,
  `parete_falsa`, `roccia_incrinata`, `ramo_dello_spiazzo`. Danno il pezzo di Folgore mancante, se c'è.
- **Nemici propri**: istrice, lucciole in coppia (unite da una scarica), tarantola. In più stercorario e locusta.
- **Scorpione Parafulmine**: vita 110, una fase. Dopo il colpo di pungiglione il bulbo resta piantato a terra
  ed è il momento di sparare; mentre si carica, un colpo alla cima di un albero gli toglie il fulmine.
- **Taratura coi giocatori simulati**: il medio vince 12 volte su 12, 9 al primo tentativo, in circa 45 s;
  l'esperto 4 su 4 al primo; chi non schiva mai non vince. Nessuna persona l'ha ancora provato.
- **Prove**: `tests/prova_d_livello2.gd` (`PARTE=1|2|3`), `tests/prova_d_boss2.gd` (`SFIDA=n PROFILO=medio`),
  `tests/video_d2.gd` (percorso coi nemici svegli: 93 s, nessuna vita persa).
