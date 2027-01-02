# Bioma C, stage del boss: il Muro di Luce e la Talpa della Stella

Codice: `scripts/talpa.gd`, `scripts/stage_boss_c.gd`.

- La stella si colpisce solo quando è scoperta (anello che pulsa). Energia 110 / 110 / 100.
- **Fase 1**: il cumulo insegue Nives, si ferma e si gonfia 0,85 s, poi la talpa emerge e annusa.
  Varianti: tre zolle ad arco da lontano, tre artigliate in fila. Una mina o un colpo a terra sul
  cumulo la stanano: resta scoperta più a lungo.
- **Fase 2** (resa più dura dopo la prova di Francesco): ascolta 1,7 s dalla parete, poi balza
  sull'ultimo rumore (spari e mine, regole di `scripts/grotta/rumori.gd`). Un cristallo che suona copre
  gli spari: ci si schianta e resta confusa 2,6 s, ma al turno dopo non si fida e i cristalli restano
  spenti. In silenzio scuote la volta (tre sassi segnati, caduti prima che atterri) e sbaglia di
  quattro unità e mezza. A metà energia ascolta 1,3 s e, dopo il colpo a terra, balza una seconda volta
  dove si trova Nives (segno fermo per 0,9 s). Dopo il colpo resta scoperta fino a 2,5 s.
  Giocatore automatico: 12 vittorie su 12 coi cristalli, 0-2 vite perse, la fase dura 56-134 s (prima
  37 s); senza cristalli 2 su 4 entro sette minuti.
- **Fase 3**: carica da parete a parete (si salta o si attraversa a sfera). Ogni testata apre una lama di
  luce, fino a tre; se ci passa dentro resta abbagliata e la lama si spegne. A metà energia fa due
  cariche di fila. Sfinita, si travolge a sfera e sfonda il muro.
- Ritaglio: `tools/ritaglia_talpa.py`. Prove: `tests/prova_talpa.gd`. Taratura e video:
  `tests/video_talpa.gd`.
