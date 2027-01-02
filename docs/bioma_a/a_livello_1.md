# Bioma A, livello 1: La Salina dei Relitti

Scena `scenes/livello1.tscn`, codice `scripts/livello1.gd`. Qui si ricompone la Torcia, che fa da guida ai segreti.

## Zone

1. **L'approdo nelle dune**: corsa, prima arma, la duna da scendere rotolando, le due lezioni (il varco basso da passare a sfera, il sale incrinato da aprire con una mina), la coffa di un albero spezzato.
2. **Il cimitero di navi**: ponti marci da sfondare col colpo a terra, la "Clementina" con il pozzo che scende sotto la sabbia, una parete falsa e la galleria verso la cabina nascosta del guardiano.
3. **Le miniere di sale**: buio, la Torcia che fa luce e attira le falene, un cunicolo da fare rotolando, un muro di sale da aprire con una mina.
4. **Le dune del vento**: tempesta di sabbia a cicli (il vento spinge chi sta in piedi, la sfera resiste meglio), crepacci da saltare con lo slancio, il Verme, la Corazza vuota.
5. **La torre del faro**: la spirale intorno alla torre che ruota, fino al pianerottolo.

## Boss intermedio: la Sentinella di Sale

Sul pianerottolo, davanti alla porta della lanterna, la **Sentinella di Sale**: una Corazza vuota gigante. Lo scudo para i colpi di fronte; un colpo a terra vicino glielo strappa e la stordisce, ma dopo qualche secondo il sale lo ricompone. A metà energia chiama due scarabei. Abbattuta, la porta si apre e il livello è superato.

## Prove

- `tests/prova_livello.gd`: i passaggi obbligati. `tests/prova_sentinella.gd`: lo scontro con la Sentinella.
