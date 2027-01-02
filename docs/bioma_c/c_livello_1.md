# Bioma C, livello 1: La Gola Buia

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
