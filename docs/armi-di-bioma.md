# Armi di bioma: l'arma nuova si impara e serve per arrivare al boss

Regola di Francesco (2 gennaio 2027): per finire un bioma bisogna averne completato l'arma, e chi la trova riceve una piccola
lezione, come all'inizio del gioco. Per ora vale in montagna, con la Valanga; grotta, deserto e città seguiranno
(docs/mappa-segreti.md). Nel mare prosciugato lo fa già la Torcia (docs/velo-d-ombra.md).

## In montagna

- **Il vaso**: terracotta pesante. Lo tocca solo una palla della Valanga, e lo rompe; gli altri colpi ci passano attraverso. Nives passa
  davanti a quello segreto; quello grande la ferma. Dei vasi non si spiega niente finché l'arma non è completa.
- **La lezione**, ne I Tornanti: un vaso in fondo al ghiaione dopo la frana (x 266). Chi ha la Valanga trova in cima
  l'ombra di Nives che lancia la palla; rotto il vaso, l'ombra se ne va. Il vaso conta come segreto e dà un Lampo. Chi non ha l'arma vede
  solo un vaso: nessuna scritta gli dice a che cosa serve. Sta qui, e non nel primo ghiaione, perché prima ci sono sei segreti: è più
  facile arrivarci con l'arma completa.
- **Il passaggio obbligato**, ne La Cresta Bianca: un vaso grande sotto un arco di roccia, subito dopo l'ultima lanterna di
  ripartenza (x 540). Anche qui c'è l'ombra, per chi ha completato l'arma più tardi.
- **Chi arriva senza la Valanga** legge solo che da lì non si passa ancora, e rifà il livello al contrario, a piedi. Le lanterne col premio ancora
  spente mandano un bagliore (solo luce, nessun suono). Sono tre, quanti i pezzi: bastano anche a chi parte da zero.
- **Il ritorno**: una delle tre lanterne è stata spostata sulla discesa finale (x 504). La valanga non riparte alle spalle di chi è
  già passato, nemmeno riprendendo la partita. Senza nemici si arriva all'ultima lanterna in circa un minuto.
- **Arsenale**: in montagna la Valanga non si può mettere via.

## Nel codice

- `scripts/vaso.gd`; `LivelloBase._vaso(pos, id, premio)` per i segreti, `_vaso_grande(pos, tipo)` per il passaggio.
- `LivelloBase.arma_obbligatoria`: finché manca, le lanterne col premio brillano (`lanterna_segreta.gd`).
- `LivelloBase._lezione_arma(arma, pos, imparata)`: l'ombra, visibile solo con l'arma in mano o nell'arsenale. La mossa è in `PASSI` di
  `ombra_guida.gd`, con il nome dell'arma.
- I vasi stanno sullo strato di collisione 16, che fra le armi guarda solo `valanga.gd`.
- I disegni dei vasi li fa `tools/disegna_vasi.py`.

Dalla grotta in poi, dove le armi possono essere più di quattro, quella del bioma non si dovrà poter mettere via (`Partita.serve_qui`).

Prova: `tests/prova_vasi.gd` (lezione, passaggio, ritorno a piedi, arsenale). Le prove che entrano nell'arena usano
`tests/senza_velo.gd`, che toglie anche il vaso grande.
