# Armi di bioma: l'arma nuova si impara e serve per arrivare al boss

Regola di Francesco (2 gennaio 2027): per finire un bioma bisogna averne completato l'arma, e chi la trova riceve una piccola
lezione, come all'inizio del gioco. Nel mare prosciugato lo fa la Torcia ([velo-d-ombra.md](velo-d-ombra.md)); negli altri quattro biomi vale questo:

| Bioma | Arma | Oggetto | Lezione | Passaggio |
|---|---|---|---|---|
| Montagna | Valanga | vaso di terracotta, si rompe | I Tornanti, x 266 | La Cresta Bianca, x 540 |
| Grotta | Eco | cristallo muto, va in frantumi | La Gola Buia, x 197 | Il Geode, x 497 |
| Deserto | Folgore | folgorite spenta, apre la porta accanto | Le Dune Lucide, x 358 | La Cattedrale del Vento, x 497 |
| Città | Calamita | saracinesca di ferro, si piega | I Tetti Sepolti, x 373 | Il Cantiere, x 537 |

- **Solo quell'arma tocca l'oggetto.** Gli altri colpi ci passano attraverso. Nives passa davanti a vasi e cristalli piccoli; quelli grandi, le porte
  e le saracinesche la fermano.
- **La lezione**: chi ha l'arma trova l'ombra di Nives che la usa su quell'oggetto; fatto una volta, l'ombra se ne va. Ogni oggetto custodisce un
  segreto. Nel deserto e in città sono meccanismi che c'erano già.
- **Niente spiegazioni prima del tempo.** Finché l'arma non è completa nessuna scritta dice a che cosa serve l'oggetto.
- **Il passaggio obbligato** sta nel terzo livello, dopo l'ultima lanterna di ripartenza e prima del velo d'ombra. Anche qui c'è l'ombra, per chi
  ha completato l'arma più tardi.
- **Chi arriva senza l'arma** legge solo che da lì non si passa ancora, e rifà il livello al contrario, a piedi. Le lanterne col premio ancora
  spente mandano un bagliore (solo luce, nessun suono). Sono tre, quanti i pezzi: bastano anche a chi parte da zero.
- **Il ritorno**: in ogni terzo livello una delle tre lanterne è stata spostata vicino alla fine (x 504, 484, 469 e 521). Ne La Cresta
  Bianca la valanga non riparte alle spalle di chi è già passato; ne Il Geode ci sono diapason anche dal lato del ritorno. Senza nemici si
  arriva alla lanterna più lontana in circa un minuto.
- **Arsenale**: nel suo bioma l'arma non si può mettere via. Dalla grotta in poi, con la Torcia, occupa due dei quattro posti.

## Nel codice

- `scripts/vaso.gd`: vaso e cristallo, in `FORME`; ogni arma ha il suo strato di collisione (16 Valanga, 32 Eco). `LivelloBase._vaso(pos, id,
  premio, arma)` per i segreti.
- `LivelloBase._passaggio_d_arma(arma, pos, tipo)`: il passaggio obbligato. Porta e saracinesca sono in `scripts/passaggio_arma.gd`.
- `scripts/soglia_arma.gd`: le scritte, e quando mostrarle.
- `LivelloBase.arma_obbligatoria`: finché manca, le lanterne col premio brillano (`lanterna_segreta.gd`).
- `LivelloBase._lezione_arma(arma, pos, imparata)`: l'ombra, visibile solo con l'arma in mano o nell'arsenale. La mossa è in `PASSI` di
  `ombra_guida.gd`, con il nome dell'arma.
- `Partita.serve_qui`: le armi che non si possono mettere via.
- I disegni li fanno `tools/disegna_vasi.py` e `tools/disegna_cristalli_eco.py`.

Prove: `tests/prova_vasi.gd` (montagna) e `ARMA=eco|folgore|calamita tests/prova_armi_di_bioma.gd`: lezione, passaggio, ripresa della partita,
ritorno a piedi. Le prove che entrano nell'arena usano `tests/senza_velo.gd`, che toglie anche il passaggio. Per vederli di persona:
[provare-un-livello.md](../sviluppo/provare-un-livello.md).
