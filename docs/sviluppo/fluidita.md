# Fluidità del gioco

Richiesta di Francesco (26 dicembre 2026): il gioco a volte scattava e rallentava, soprattutto con più mostri e vento; e
scattava la scena d'apertura.

## Che cosa lo provocava

I calcoli del gioco (mostri, colpi, fisica) costano in media mezzo millisecondo su 16,7 disponibili: non erano loro.

1. **Cose aperte per la prima volta a metà partita.** Le tavole dei boss, dei colpi e degli scoppi, i suoni, e i programmi
   della scheda video della bufera e delle scintille, che si compilano al primo disegno. Ora `scripts/preparazione.gd` fa
   tutto all'apertura del livello, dietro il titolo o la schermata di passaggio.
2. **Oggetti fuori schermo ridisegnati a ogni fotogramma** (scrigni, casse, premi, fanali): da 17 a 45 per fotogramma, 9 su
   10 invisibili. Ora chi si anima usa `Vista.ridisegna(self)` (`scripts/vista.gd`) al posto di `queue_redraw()`.
3. **Apertura**: i quadri si spostano di 4 pixel al secondo, e a pixel interi ogni passo si vede. Ora durante l'apertura
   lo schermo si disegna alla sua misura vera e `shaders/scorre.gdshader` sposta i quadri di frazioni di pixel.

Inoltre: titolo e livello non si disegnano sotto l'apertura e la mappa; i piani coperti dall'interno del faro non si
disegnano; la scritta del tempo non si ricompone più a ogni fotogramma.

## Regole per chi aggiunge qualcosa

- Una tappa nuova dichiara le cartelle del suo boss e dei suoi colpi in `Preparazione.TAPPE`.
- Un oggetto del livello che si ridisegna di continuo usa `Vista.ridisegna`.
- `Preparazione` prova un esemplare per ogni materiale, non per ogni shader: rocce con tavole diverse sono varianti diverse e la
  prima costava un quarto di secondo (misurato a cache dei programmi vuota, cioè come al primo avvio).
- Prova: `STAGE=<tappa> godot --headless --path . --fixed-fps 60 -s tests/prova_preparazione.gd`, per ognuna delle 20.
