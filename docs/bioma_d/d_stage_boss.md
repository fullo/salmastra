# Bioma D, stage del boss: L'Ultima Duna e la Vipera Cornuta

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
