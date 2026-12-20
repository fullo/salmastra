# Salmastra: prototipo di movimento

Salmastra è un run-and-gun esplorativo originale in 2,5D: modelli 3D visti di lato, con il movimento limitato a un piano. Questo primo prototipo serve a provare **solo il movimento** di Nives in una piccola zona di prova. La grafica è una prima direzione visiva, fatta tutta in codice e shader: modelli ancora semplici, ma con luce, materiali e profondità definitivi nello spirito.

Le decisioni di design sono nel documento dei concept (protagonista, livello 1, boss).

![Zona di prova](docs/zona-di-prova.jpg)

## Direzione visiva

Il riferimento di stile è `docs/riferimento-stile.png`.

L'impatto nasce dal mondo di Salmastra: un mare prosciugato al tramonto.

- **Cielo** a gradiente a bande (viola, cremisi, arancio) con un sole basso velato di polvere (`shaders/cielo.gdshader`).
- **Terreno** a grossi blocchi di sabbia compatta con crepe scure e crosta di sale che cola dai bordi; il sale incrinato ha crepe che brillano di viola (`shaders/roccia.gdshader`).
- **Relitti** in lamiera di bronzo con pannelli, rivetti, ruggine e verderame (`shaders/metallo.gdshader`).
- **Cristalli viola** con luce interna che pulsa (`shaders/cristallo.gdshader`).
- **Quattro piani di profondità**: scafi incagliati e cristalli vicini, scheletri di grandi navi, dune e mese di sale lontane, il faro spento all'orizzonte. Davanti alla telecamera passano catene e cristalli scuri.
- **Aspetto a 16 bit**: il gioco è disegnato a 384x216 e ingrandito a pixel interi; un filtro finale aggiunge contorni scuri, tavolozza limitata e retinatura ordinata (`shaders/sedici_bit.gdshader`). Le indicazioni delle stazioni compaiono in alto.
- **Effetti**: sabbia trasportata dal vento, bagliore su lanterne e colpi, scintille, esplosioni con schegge, sale che si sbriciola, scossa della telecamera.

![Rotolamento](docs/rotolamento.jpg)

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
| Mira ferma (resta fermo e mira) | L oppure C | dorsale destro |
| Rotolare (tieni premuto, rilascia per rialzarti) | K, Maiusc oppure X | B |
| Colpo a terra (in aria, in forma raccolta) | Giù | giù |
| Mina (in forma raccolta) | J oppure Z | X |
| Ricominciare dall'ultima lanterna | R | Start |

## Che cosa c'è nella zona di prova

Il percorso è diviso in 7 stazioni, ognuna con un cartello:

1. **Corsa, salto e mira**: bersagli a terra e sospesi da colpire in 8 direzioni.
2. **La duna**: in forma raccolta la sfera accelera in discesa, fino a quasi il doppio della velocità di sola spinta.
3. **Il cunicolo**: alto mezzo personaggio, si passa solo rotolando. Dentro non ci si può rialzare. Rotolando si travolgono i nemici senza danno.
4. **Rampa e fossato**: con lo slancio preso sulla duna si salta il fossato; in piedi non si arriva.
5. **Il pozzo**: scivolata sulla parete e salti da un muro all'altro.
6. **Colpo a terra**: in cima al pozzo il sale incrinato si sfonda piombando dall'alto.
7. **Mine**: una mina apre il muro incrinato in fondo alla camera.

Le lanterne sono i punti di salvataggio: passandoci si accendono, e cadendo si riparte dall'ultima accesa.

## Come è fatto

- `scripts/giocatrice.gd`: tutto il movimento di Nives. I valori (velocità, gravità, salto, rotolamento) sono variabili esportate in cima al file, modificabili anche dall'ispettore di Godot.
- `scripts/main.gd`: costruisce la zona di prova con blocchi segnaposto e i piani di profondità dello sfondo.
- `scripts/comandi.gd`: definisce tasti e pulsanti del gamepad.
- `scripts/telecamera.gd`: telecamera laterale che anticipa la direzione e si allontana con la velocità.
- `tests/prova_movimento.gd`: 19 prove automatiche delle stazioni.

Per lanciare le prove senza finestra:

```
godot --headless --path . --fixed-fps 60 -s tests/prova_movimento.gd
```

## Non ancora presenti

Arpione, modalità di fuoco Fascio della lanterna e Dischi rimbalzanti, Lampo del faro, vite ed energia, tempesta di sabbia, cambi di piano della telecamera.
