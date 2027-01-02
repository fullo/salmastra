# Enciclopedia

Voce del menu iniziale e della pausa: schede delle armi e dei mostri, una sezione per bioma.

- **Armi**: la scheda si apre quando Nives ottiene l'arma; ogni livello raggiunto scopre la sua riga. I dati vengono da
  `scripts/dati_armi.gd`.
- **Mostri**: la prima uccisione apre nome, ritratto e storia. Uccisi tutti quelli del gioco compaiono le informazioni
  tattiche: punti ferita, arma preferita, arma inutile e come si batte. Finché ne mancano, la scheda dice quanti e in
  quali livelli.
  - Ogni mostro collocato vale una volta sola, anche se ricompare dopo un caricamento, e resta segnato fra una partita
    e l'altra. Contano anche quelli svegliati dalle lanterne segrete; non quelli generati dai boss.
  - Le rondini attraversano lo schermo e se ne vanno: ne basta una per ogni stormo.
  - Un boss basta sconfiggerlo una volta.
- **Arma**: nella scheda completa elenca le armi ideali e quelle non utili, se esiste `DatiArmi.contro(id)`, che restituisce
  `{"migliori": [nomi], "inefficaci": [nomi]}`.
- I punti ferita sono quelli della modalità in corso ([modalita.md](modalita.md)).
- Nel menu iniziale la voce non c'è finché si hanno solo le armi di partenza al primo livello e nessuna uccisione.
- Le scoperte stanno in `user://enciclopedia.cfg`, separate dalla partita: restano ricominciando o finendo il gioco.
  Con `--boss` non si conta niente.

**Un mostro nuovo** va aggiunto a `VOCI` in `scripts/schede/bestiario.gd` (testi, ritratto) e a
`ESEMPLARI`. Aggiungendo o togliendo mostri da un livello si aggiorna `ESEMPLARI`: la prova stampa i numeri giusti.

**Le storie** (al massimo 165 caratteri) dicono anche perché un animale piccolo è diventato così grande: sparito il mare,
ciascuno è cresciuto con ciò che gli è rimasto da mangiare o da portarsi addosso (sale, quarzo, luce, vetro).

Prova: `tests/prova_enciclopedia.gd`. Foto di tutte le schede: `tests/foto_enciclopedia.gd`.
