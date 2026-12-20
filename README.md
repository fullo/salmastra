# Salmastra: prototipo di movimento

Salmastra è un run-and-gun esplorativo originale in 2D, in pixel art. Questo primo prototipo serve a provare **solo il movimento** di Nives in una piccola zona di prova.

![Zona di prova](docs/zona-di-prova.jpg)

## Come provarlo

1. Scarica Godot 4.7 o successivo (versione standard, non .NET) da <https://godotengine.org/download>.
2. Apri Godot, scegli **Importa** e seleziona il file `project.godot` di questa cartella.
3. Premi **F5** (o il triangolo in alto a destra) per avviare.

## Comandi

| Azione | Tastiera | Gamepad |
|---|---|---|
| Correre | A / D oppure frecce | levetta sinistra o croce |
| Mirare (8 direzioni) | W / S più la direzione | levetta |
| Saltare (più a lungo tieni, più sali) | Spazio | A |
| Balzo in aria (secondo salto, nella direzione premuta) | Spazio in aria | A in aria |
| Sparare | J oppure Z | X |
| Mira ferma (resta ferma e mira) | L oppure C | dorsale destro |
| Rotolare (tieni premuto, rilascia per rialzarti) | K, Maiusc oppure X | B |
| Colpo a terra (in aria, in forma raccolta) | Giù | giù |
| Mina in forma raccolta | J oppure Z | X |
| Mina posata in piedi, nel punto preciso | Giù + J | giù + X |
| Ricominciare dall'ultima lanterna | R | Start |

## Che cosa c'è nella zona di prova

Il percorso è diviso in 7 stazioni; l'indicazione di ognuna compare in alto quando Nives ci arriva.

1. **Corsa, salto e mira**: bersagli a terra e in volo da colpire in 8 direzioni.
2. **La duna**: in forma raccolta la sfera accelera in discesa, fino a quasi il doppio della velocità di sola spinta.
3. **Il cunicolo**: più basso di Nives in piedi, si passa solo rotolando. Dentro non ci si può rialzare. Rotolando si travolgono i nemici senza danno.
4. **Rampa e fossato**: con lo slancio preso sulla duna si salta il fossato; in piedi non si arriva.
5. **Il pozzo**: scivolata sulla parete e salti da un muro all'altro.
6. **Colpo a terra**: in cima al pozzo il sale incrinato si sfonda piombando dall'alto.
7. **Mine**: una mina apre il muro incrinato in fondo alla camera.

Le lanterne sono i punti di salvataggio: passandoci si accendono, e cadendo si riparte dall'ultima accesa.

## Grafica

Il riferimento di stile è `docs/riferimento-stile.png`: un tramonto sul mare prosciugato, in pixel art.

- **Nives** usa gli sprite generati a partire dal suo design (tavole originali in `assets/nives/originali/`). Lo script `tools/ritaglia_sprite.py` toglie lo sfondo verde, ritaglia i fotogrammi, li porta alla scala del gioco con i piedi allineati e scrive una striscia PNG per animazione più `assets/nives/animazioni.json`. Per rifarlo dopo aver cambiato le tavole: `python3 tools/ritaglia_sprite.py`.
- **Animazioni collegate**: ferma, corsa, corsa sparando, salto, balzo in aria, scivolata sul muro, salto dal muro, mira in 5 pose, sparo, colpita, trasformazione in sfera, rotolamento (più veloce quanto più va veloce), colpo a terra. Anche "lascia mina": in piedi, Giù + Sparo posa la mina davanti ai piedi.
- **Creature della Salina**: Scarabeo di sale, Falena lanterna, Rondini di polvere, Cristallo cannoniere, Verme delle dune e Corazza vuota, dalle tavole in `assets/mostri/originali/` (ritagliate con `tools/ritaglia_mostri.py`). Per ora hanno un comportamento minimo (pattuglia, volo, ciclo del verme, raffica del cannoniere) e si possono abbattere; quello vero arriverà con il livello.
- **Terreno**: scogliere di sabbia compatta a blocchi con crepe scure e crosta di sale che cola dal bordo (`shaders/roccia.gdshader`); il sale incrinato ha crepe viola.
- **Sfondo** a piani di parallasse disegnati in codice (`scripts/sfondo.gd`): cielo a bande con sole pallido (`shaders/cielo.gdshader`), mese e il faro spento, dune con scheletri di navi, relitti arrugginiti con verderame e cristalli viola, detriti scuri in primo piano.
- Schermo a 640x360 ingrandito a pixel interi; sabbia nel vento, scintille, esplosioni, polvere e scossa della telecamera.

![Rotolamento](docs/rotolamento.jpg)

## Come è fatto

- `scripts/giocatrice.gd`: movimento e animazioni di Nives. I valori sono in "unità" (U = 29 pixel) ed esportati, quindi modificabili dall'ispettore di Godot.
- `scripts/main.gd`: costruisce la zona di prova e la telecamera.
- `scripts/comandi.gd`: tasti e pulsanti del gamepad.
- `tests/prova_movimento.gd`: 19 prove automatiche delle stazioni.

Per lanciare le prove senza finestra:

```
godot --headless --path . --fixed-fps 60 -s tests/prova_movimento.gd
```

## Non ancora presenti

Arpione, modalità di fuoco Fascio della lanterna e Dischi rimbalzanti, Lampo del faro, vite ed energia, tempesta di sabbia.
