# Enciclopedia

Voce del menu iniziale e della pausa: schede delle armi e dei mostri, una sezione per bioma.

- **Armi**: la scheda si apre quando Nives ottiene l'arma; ogni livello raggiunto scopre la sua riga. I dati vengono da
  `scripts/dati_armi.gd`.
- **Mostri**: la prima uccisione apre nome, ritratto e storia. Raggiunto il numero di uccisioni indicato nella scheda
  compaiono le informazioni tattiche: circa metà degli esemplari presenti nel gioco, da 2 a 10; per i boss ne basta una.
- **Arma migliore**: compare fra le informazioni tattiche se esiste `DatiArmi.contro(id)`, che restituisce
  `{"migliori": [nomi], "inefficaci": [nomi]}`.
- Nel menu iniziale la voce non c'è finché si hanno solo le armi di partenza al primo livello e nessuna uccisione.
- Le scoperte stanno in `user://enciclopedia.cfg`, separate dalla partita: restano ricominciando o finendo il gioco.
  Con `--boss` non si conta niente.

**Un mostro nuovo** va aggiunto a `VOCI` in `scripts/schede/bestiario.gd` (testi, ritratto, uccisioni). Il conteggio
osserva i gruppi `creatura` e `boss`.

Prova: `tests/prova_enciclopedia.gd`. Foto di tutte le schede: `tests/foto_enciclopedia.gd`.
