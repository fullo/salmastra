# Lingue

Richiesta di Francesco (26 dicembre 2026): aggiungere l'inglese. Il gioco è in italiano e in inglese.

- **Scelta**: Opzioni, voce «Lingua / Language». Cambia subito, anche dalla pausa, e resta salvata in `opzioni.cfg`.
  Finché nessuno l'ha scelta vale quella del sistema: italiano se è in italiano, inglese per tutti gli altri.
- **Testi**: nel codice restano in italiano. `assets/lingue/en.po` ha accanto a ogni frase italiana quella inglese; è un
  file di testo, si corregge con un editor qualsiasi o con Poedit.
- I salvataggi non cambiano: il nome della tappa è scritto in italiano e si traduce quando si legge.

## Aggiungere o cambiare una scritta

1. Scriverla in italiano nel codice. Se finisce intera in una `Label`, in `hud.avviso`, in `hud.suggerisci`, in un
   cartello o nell'Enciclopedia si traduce da sola. Se si compone con numeri o nomi, si traduce il modello:
   `tr("Segreto %d/%d") % [...]`; nelle funzioni statiche `Partita.tr(...)`.
2. Aggiungere la coppia in `en.po`. Se cambia la frase italiana va cambiato anche il suo `msgid`.
3. Se nomina un tasto, la versione per le dita va in `Comandi.A_DITA` e in `Comandi.A_DITA_EN`.

`tests/prova_lingua.gd` legge gli script e fallisce se una scritta non ha la traduzione, se i segnaposti (`%d`, `%s`) non
corrispondono, se una scheda dei mostri esce dal riquadro o se sul telefono un testo inglese nomina un tasto.

## Un'altra lingua

Copiare `en.po` cambiando `Language`, aggiungerlo a `locale/translations` in `project.godot` e a `LINGUE` in
`scripts/opzioni.gd`; per i telefoni serve anche la sua tabella in `scripts/comandi.gd`. Il carattere dei titoli (Jersey) ha
solo lettere latine.

## Nomi scelti

| Italiano | Inglese | Perché |
|---|---|---|
| Salina | Salina | è il nome del luogo |
| Rosa di schegge | Shard Spread | la «rosa» è quella dei pallini, non il fiore |
| Torcia | Torch | nel codice e nei salvataggi si chiama ancora `fascio`, il suo nome fino alla 0.9.2 |
| Folgore, Calamita | Thunderbolt, Magnet | |
| Officina | Workshop | «office» è un falso amico |
| Cervo Volante | Stag Beetle | l'insetto, non un cervo che vola |
| Siluro | Catfish | il pesce, non l'arma |
| Gru | Crane | in inglese vale sia l'uccello sia la macchina, come in italiano |
| Razza di sabbia | Sand ray | il pesce |
| Talpa della Stella | Star Mole | dalla talpa dal muso stellato, «star-nosed mole» |
| Gipeto | Lammergeier | |
| Colpo a terra | Ground slam | |
