# Bioma D: le parti comuni nel codice

Stanno in `scripts/deserto/` e `scripts/folgore.gd`; la grafica in `assets/d_1_deserto/` (ritaglio:
`tools/prepara_deserto.py`), i suoni da `tools/genera_suoni_deserto.py`. Prova: `tests/prova_deserto.gd`;
esempio minimo di livello: `tests/campo_deserto.gd`.

- **Livello**: la tappa estende `LivelloDeserto`. Materiali pronti: `"vetro"`, `"sabbia"`, `"fragile"`,
  `"fondo"`. Per aggiungerne: `materiali["nome"] = [cartella, cima, pieno, bordo]` e, se scivola,
  `lucidi.append("nome")`, prima di costruire.
- **Dove si scivola**: su ogni corpo del gruppo `"vetro"` (si può aggiungere e togliere durante il gioco) e
  sulle chiazze posate con `_chiazza(pos, larghezza)`, che spariscono con `queue_free()`.
- **Raffiche** (`raffiche`): `raffiche.zone = [[x0, x1, verso]]` in unità (verso 0 = alternato), tempi
  `calma`, `preavviso`, `soffio`; ripari in `raffiche.ripari` (Rect2 in pixel, modificabili). Un boss usa
  `raffiche.comanda(verso, forza, preparazione)` e `raffiche.smetti()`, oppure `spinta_extra` per una spinta
  che si sente ovunque. `nives.vento` lo scrive questo nodo a ogni fotogramma: non scriverlo da fuori.
  Chi si muove col vento legge `vento_in(punto)` dal gruppo `"raffiche"`.
- **Oggetti**: `_bandiera(x, y)`, `_onda(x, y, verso)` (riparo), `_oggetto(nome, pos)`, `_piattaforma(x0, x1, y)`
  (lastra di vetro), `_cede(piattaforma)`, `_porta_di_folgore(folgorite, porta, id, premio)`.
- **Nemici comuni**: `_del_deserto("stercorario" | "locusta" | "geco", pos, opzioni)`; per la locusta
  `{"col_vento": true}` la fa arrivare solo con una raffica.
- **Folgore**: arma `"folgore"` in Partita (3 pezzi). Colpisce il gruppo `"bersaglio"`, salta le sfere di vetro
  (gruppo `"scudo"`), chiama `accendi()` sui nodi del gruppo `"folgorite"`, che devono avere `accesa_ora`.
- **Boss**: `arena_x0`, `arena_x1`, `arena_y`, `musica_boss`, `testo_vittoria` e la funzione `_nuovo_boss()`.
