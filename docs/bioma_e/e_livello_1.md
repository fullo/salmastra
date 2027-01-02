# Bioma E, livello 1: I Tetti Sepolti

`scripts/e_livello1.gd`, `scenes/e_livello1.tscn`, boss in `scripts/citta/battitore.gd`, prove in `tests/prova_e_livello1.gd`.

- **Percorso**: fuori dalla duna, le ruote, i campanili, verso la torre, poi la cella campanaria. La prima ruota è
  senza nemici accanto e ha l'ombra guida (`mossa = "ruota"`); resta bloccata, quindi il ponte non riscende. La seconda
  cala un montacarichi che il contrappeso riporta su.
- **Segreti (6)**: soffitta sotto il tetto che cede, balcone appeso sotto il ponte (si vede solo a ponte alzato),
  cupola da sfondare col colpo a terra, retro del quadrante dell'orologio, stanza in fondo al pozzo (ruota tenuta
  2,4 s oltre il necessario), stanza dietro la saracinesca (Calamita). I primi tre trovati danno la Calamita.
- **Lanterne segrete (4)**: in vista sotto la loggia, murata in un blocco, in alto sopra l'ultima traversata, coi
  mostri sotto la seconda loggia. Tutte facoltative; le tre col premio contano fra i segreti (con la scala dell'Eco, 10 in tutto).
- **Battitore d'Ore**: vita 140, al più 30 a ogni apertura. Le pietre partono 0,25 s dopo il colpo di martello: senza
  quel ritardo la schivata non era alla portata di chi ha riflessi normali. Sotto metà vita carica attraverso la sala.
- **Taratura con giocatori simulati** (`SFIDA=n PROFILO=...`): esperto 32 s senza perdere vite; medio 71-177 s con
  0-1 vite perse, 4 vittorie su 4; il principiante perde (misura attuale: [boss-di-fine-livello.md](../gameplay/boss-di-fine-livello.md)).
