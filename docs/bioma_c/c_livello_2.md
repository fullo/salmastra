# Bioma C, livello 2: Il Bosco Pallido

`scripts/c_livello2.gd` e `scripts/grotta2/`; grafica ritagliata da `tools/ritaglia_grotta2.py`.

- **Tre zone e un'arena**: il sottobosco, i cappelli giganti sul vuoto, le radici al buio.
- **Cappelli** (`bosco.gd`): fanno rimbalzare; più in alto tenendo Salto, ancora di più col colpo a terra.
- **Nubi di spore**: bruciano, tre colpi le disperdono. Gli sfiatatoi le soffiano a intervalli.
- **Vescia**: colpita si gonfia e scoppia dopo 0,85 s; lo scoppio apre anche la roccia fragile.
- **Larva dei fili**: i fili trattengono, poi feriscono. Si passa a sfera o accovacciati.
- **Sei segreti**: danno il pezzo d'arma mancante, altrimenti un potenziamento.
- **Agarico Vecchio** (`agarico.gd`, vita 90): soffio, schianto, pioggia di spore. Le lamelle si
  feriscono solo a cappello sollevato; i posti dove cadono i semi sono segnati da lame di luce.

Prove: `tests/prova_c_livello2.gd` (`PARTE=1|2|3`), `tests/prova_c_boss2.gd` (`SFIDA=seme
PROFILO=medio|negato|esperto` simula uno scontro), `tests/video_c2.gd` (livello intero coi nemici svegli).
