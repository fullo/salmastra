# Bioma E: le parti comuni nel codice

Stanno in `scripts/citta/` e `scripts/calamita.gd`; la grafica in `assets/e_1_citta/` (ritaglio:
`tools/prepara_citta.py`), i suoni da `tools/genera_suoni_citta.py`. Prova: `tests/prova_citta.gd`; esempio
minimo di livello: `tests/campo_citta.gd`.

- **Livello**: la tappa estende `LivelloCitta`. Materiali pronti: `"terrazza"`, `"tegole"`, `"sabbia"`, `"fragile"`,
  `"muro"`, `"fondo"`. Per aggiungerne: `materiali["nome"] = [cartella, cima, pieno, bordo]`, prima di costruire.
  Fondali propri: ridefinire `_crea_sfondo()` e riempire `piani` e `arena` di uno `SfondoCitta`.
- **Ruota a sfera**: `_ruota(pos, opzioni)`. Segnali `mossa(carica)`, `piena`, `oltre_giro`; opzioni `tempo`, `discesa`,
  `fissa`, `resta`, `oltre` (vedi `ruota_sfera.gd`). Si esce saltando o alzandosi.
- **Oggetti**: `_ponte(giu, su, ruota)`, `_saracinesca(x, y0, y1)`, `_lampione(x, y)`, `_oggetto(nome, pos)`,
  `_piattaforma(x0, x1, y)`, `_cede(piattaforma)`.
- **Nemici**: `_della_citta("piccione" | "topo" | "ragno" | "gargolla", pos, opzioni)`; per il ragno la posizione è il
  punto del soffitto a cui è appeso. La gargolla con `{"ferma": true}` non lascia il cornicione.
- **Calamita**: arma `"calamita"` in Partita (3 pezzi). Attira i nodi del gruppo `"proiettile_nemico"` e i bersagli con
  `leggero = true`; chiama `piega()` sui nodi del gruppo `"metallo"`.
- **Boss**: `arena_x0`, `arena_x1`, `arena_y`, `musica_boss`, `testo_vittoria` e la funzione `_nuovo_boss()`.
- **Finale**: lo stage che dichiara `porta_al_finale := true`, con `Partita.vinci()` passa subito a
  `scenes/finale.tscn`; quando quella emette `finito` si torna al titolo.
