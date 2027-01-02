# Bioma A, livello 2: Il porto arenato

Scena `scenes/livello2.tscn`, codice `scripts/livello2.gd`. Coordinate in unità (U = 29 px).

## Zone

1. **Le saline a terrazze** (x -14..140): vasche dalla crosta che cede, sfiati di salamoia, terrazze da risalire col getto
   (a sfera si va più in alto).
2. **I canali asciutti** (x 140..300): carrello delle saline sul ponte di legno sopra la gola, travi basse da passare a
   sfera, il cunicolo sotto l'argine.
3. **Il porto arenato** (x 300..400): carico della gru sopra il fondo asciutto, scafo da sfondare, ponte levatoio. Il ponte
   si abbassa accendendo la lanterna del molo con la Torcia, oppure spezzando a colpi il fermo della catena.

Poi il bacino di carenaggio (x 402..428).

## Boss intermedio: la Scolopendra di Quarzo (`scripts/scolopendra.gd`)

Una catena di segmenti che vive sotto la crosta di sale. Le placche parano i colpi; la testa si ferisce solo a mandibole aperte.

- **Salto**: la sabbia si gonfia vicino a Nives, poi la Scolopendra esce ad arco e rientra dall'altra parte.
- **Corsa**: rasoterra fino al muro opposto, dove sbatte e resta stordita a mandibole aperte.
- **Sputo**: alza la testa da un buco al centro e sputa ventagli di cristalli, a mandibole aperte.
- La Torcia tenuta sugli occhi la abbaglia e le fa aprire le mandibole.

Con la Rosa sotto il terzo livello è fuori portata del giocatore medio: per questo prima di lei tre segreti la potenziano
sempre, e a chi li salta quello che manca lo dà la lanterna del bacino.

## Prove

- `tests/prova_livello2.gd`: il percorso. `tests/prova_boss2.gd`: lo scontro. `tests/video2.gd`: partita dimostrativa.
