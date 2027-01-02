# Bioma E, livello 2: Le Condotte

`scenes/e_livello2.tscn`, `scripts/e_livello2.gd`; oggetti, creature e boss in `scripts/condotte/`; grafica in
`assets/e_2_condotte/` (ritaglio: `tools/ritaglia_condotte.py`), suoni e musica da `tools/genera_suoni_condotte.py`.

- **Zone**: La cisterna asciutta (x -14..108), I grandi tubi (108..211), La sala delle pompe (211..309); poi la vasca di
  raccolta (320..341) col boss. Ogni mossa nuova si vede prima dove sbagliare non costa una vita.
- **Vapore** (`_getto`): il bianco solleva chi sta in piedi e non la sfera; l'arancio brucia entrambi, si passa quando tace.
- **Tubi** (`_tubo`): si entra a sfera e si esce sparati. Col vetro d'ispezione rotto il tubo perde e spara in un'altra
  direzione; una valvola può tenerlo chiuso.
- **Valvole** (`_valvola`): girano dalla parte opposta a chi spara. Da sinistra e da destra aprono cose diverse; quella a
  tempo torna indietro da sola. Le saracinesche sono nel gruppo `"metallo"`: la Calamita le piega.
- **Creature**: anguilla (la scintilla corre a terra, si salta) e patella (chiusa para tutto, si apre per sparare), più
  topo, piccione e ragno comuni.
- **Segreti**: dieci. Sette nel percorso: `tubo_di_destra`, `cisterna_alta`, `vetro_di_ispezione`, `valvola_rovescia`,
  `sotto_la_grata`, `fontana_asciutta`, `pavimento_incrinato`. Tre lanterne: `lanterna_della_volta` (in vista),
  `lanterna_murata` (in un blocco), `lanterna_lontana` (in alto, fuori portata). Una quarta lanterna sveglia un topo e un
  piccione e non conta fra i segreti.
- **Il Siluro** (vita 120, una fase, circa un minuto): la corazza para tutto, la sacca sul fianco si ferisce solo quando è
  gonfio. Risucchio: si corre via o gli si passa dietro, e si saltano i rottami. Panciata: il segno insegue Nives e si
  ferma 0,45 s prima del salto; poi due onde da saltare. Sputo: tre palle su tre segni. Una mina lasciata a terra durante
  il risucchio viene inghiottita: gli fa male e lo tiene gonfio più a lungo, ma non è necessaria.
- **Taratura** coi giocatori simulati: il medio vince 12 scontri su 12, 10 al primo tentativo; l'esperto 4 su 4;
  l'inesperto nessuno su 4 in sette minuti (misura del primo giorno; quella attuale è in [boss-di-fine-livello.md](../gameplay/boss-di-fine-livello.md)). Rottami e onde tremano sul posto prima di partire e in aria il risucchio tira
  meno: senza queste due cose nascevano addosso a Nives e il salto non li scavalcava.
- **Prove**: `tests/prova_e_livello2.gd` (PARTE=1|2|3|4), `tests/prova_e_boss2.gd` (SFIDA=n, PROFILO=...); foto:
  `tests/foto_e_livello2.gd` (con `boss` fotografa lo scontro).
