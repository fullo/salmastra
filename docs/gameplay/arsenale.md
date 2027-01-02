# Arsenale: al massimo quattro armi

Regola di Francesco (24 dicembre 2026): Nives porta quattro armi, così ogni partita chiede scelte diverse.

- **Quinta arma**: appena la si ricompone, il gioco si ferma e chiede quale mettere via (anche quella nuova). Serve una
  conferma, e per 0,8 secondi i tasti non contano: di solito in quel momento si sta saltando o sparando.
- **Boss di bioma**: sconfitto il mega boss, all'inizio del bioma seguente si ricompone l'arsenale fra tutte le armi
  trovate. La schermata compare solo se sono più di quattro (quindi dalla fine della grotta) e propone le quattro di
  prima. Nell'ultimo bioma non c'è un'altra occasione, se non in un'officina, e il gioco lo dice.
- **Officine nascoste** (Francesco, 24 dicembre 2026): un banco da lavoro dove, premendo Su, si ricompone l'arsenale
  quante volte si vuole. Mai nel primo livello di un bioma. Ce n'è una nel secondo e una nel terzo livello di grotta,
  deserto di vetro e città riemersa, sempre in una stanza che è già un segreto (tronco cavo, pareti false, fontana
  asciutta, stiva). Nei primi due biomi non ce ne sono: le armi sono al massimo quattro e Nives le porta già tutte.
- **Armi messe via**: conservano i potenziamenti. Una cassa che le riguarda potenzia l'arma in mano, come per le armi
  non ancora trovate.
- **Torcia**: conta fra le quattro e, una volta trovata, non si mette via: apre la strada a ogni boss (Francesco,
  2 gennaio 2027; [velo-d-ombra.md](velo-d-ombra.md)). Fa metà del danno che faceva fino alla 0.8.
- **L'arma del bioma** serve per arrivare al suo boss: Valanga in montagna, Eco nella grotta, Folgore nel deserto, Calamita in
  città. Finché si è nel suo bioma non si mette via ([armi-di-bioma.md](armi-di-bioma.md)).
- **Nessun'altra arma è obbligatoria**, e ogni boss si batte con qualunque arsenale. Colpo a terra e mine ci sono sempre.

## Nel codice

- `Partita`: `armi_possedute` sono tutte quelle trovate, `messe_via` quelle lasciate; `possiede(a)` = trovata,
  `porta(a)` = l'ha con sé, `armi_portate()`, `metti_via(a)`, `riprendi_arma(a)`. `scelta_armi()` dice quale schermata
  serve; `gioco.gd` la apre appena si è in gioco, quindi ricompare anche riprendendo una partita chiusa a metà scelta.
- Salvataggio: `messe_via` e `arsenale_da_rifare` sono in `DA_CONSERVARE`. Una partita della 0.8 con più di quattro armi
  fa ricomporre l'arsenale alla ripresa.
- Schermate: pagine `arsenale`, `metti_via` e `conferma_via` di `menu.gd`, con tastiera, joypad o mouse.
- Officina: `LivelloBase._officina(pos)`, `officina.gd`. Mettila in una stanza nascosta, sul pavimento.
- Solo boss (`--boss`): dal terzo boss in poi si sceglie l'arsenale prima dello scontro, con una proposta già pronta.
- Chi aggiunge un'arma: una riga in `PREGI` (`menu.gd`) e la gemma in `Premio.gemma`.

## Prove

- `tests/prova_arsenale.gd`: regole, schermate, salvataggio, danno della Torcia. Foto: `tests/foto_arsenale.gd`.
- `tests/prova_officine.gd`: dove sono le officine, che ci si arrivi a piedi e che il cambio si possa rifare.
- `STAGE=<scena> tests/prova_armi_boss.gd`: un giocatore automatico affronta il boss con un'arma sola alla volta. In ogni
  fase devono poterlo ferire almeno quattro armi su sette, così qualunque arsenale ne contiene una; nel mare
  prosciugato devono bastare sia la Rosa sia i Dischi. Verifica che i colpi arrivino a segno, non quanto è difficile
  vincere.
