# Salmastra su Android

Richiesta di Francesco (26 dicembre 2026): compilare per Android, con i comandi disposti come in Brawl Stars e Fortnite.
Dei due giochi si riprende solo la disposizione; pulsanti e icone sono disegnati con quelli di Salmastra.

## Comandi

- **Leva a sinistra**: nasce dove si posa il pollice e lo segue. Muove; in giù Nives si accovaccia.
- **Fuoco a destra**: tenuto fermo spara davanti a sé, trascinato mira in 8 direzioni. Si corre da una parte e si spara
  dall'altra; correndo a terra valgono solo «avanti» e «in alto davanti», le due mire che hanno il passo disegnato.
  A sfera o da accovacciata un tocco posa una mina, e sul pulsante compare la mina.
- **Salto**: se il pollice ci arriva dal fuoco entro 0,35 secondi, Nives continua a sparare mentre salta.
- **Sfera**: un tocco breve resta premuto fino al successivo, uno lungo vale finché dura.
- **Lampo**, col numero di cariche; **armi** in basso al centro, una casella per ognuna, Torcia compresa (che ha anche il suo pulsante, a sinistra del Lampo); **pausa** in alto a destra.
- Il tasto Indietro del telefono vale come Esc. Fuori dalla partita basta un tocco qualsiasi per proseguire.
- Con un joypad i pulsanti spariscono, e tornano al primo tocco. La loro misura si sceglie nelle Opzioni.

## Il pavimento sopra i pulsanti

Nelle arene la telecamera si fermava con il pavimento a filo dello schermo, sotto le caselle delle armi. Sui telefoni
`LivelloBase._alza_pavimento` abbassa l'inquadratura quanto basta perché i piedi di Nives stiano ad almeno 56 pixel dal
fondo (Francesco: «più che sistemare i pulsanti alterei il livello del pavimento»). Il terreno vero non si sposta: salti,
boss e versioni per computer restano com'erano.

## Come è fatto

`project.godot` ha `run/main_scene.mobile`: sui telefoni parte `scenes/telefono.tscn`, che mette il gioco di sempre in un
riquadro 640x360 ingrandito a pixel interi e ci disegna sopra i comandi (`scripts/tocco/`), usando anche le strisce ai lati.
I pulsanti premono le stesse azioni della tastiera; di nuovo per il gioco c'è solo `Comandi.mira_tocco`.

Le istruzioni che nominano un tasto passano da `Comandi.adatta`. Chi ne scrive di nuove aggiunge lì la versione per le
dita: `tests/prova_tocco.gd` fallisce se ne resta una che parla di Spazio, J, K, L o Q.

Per provarlo sul computer: `godot --path . scenes/telefono.tscn` (serve uno schermo da toccare o le prove automatiche).

## Come si fa l'APK

`CHIAVE_ANDROID=... PASSWORD_ANDROID=... tools/costruisci.sh 0.9.0 /uscita` (con `SISTEMI=Android` si fa solo quello).

- La chiave di firma **non** sta nel repository, che è pubblico: è nei file del progetto, in
  `salmastra/build/firma_android/`. Senza la stessa chiave un aggiornamento non si installa sopra la versione di prima.
- Godot vuole nelle impostazioni dell'editor `export/android/java_sdk_path` e `android_sdk_path`. Dell'SDK gli bastano
  `platform-tools/adb` e `build-tools/<versione>/apksigner`: vanno bene quelli dei pacchetti `adb` e `apksigner` di Ubuntu.
- Solo arm64, Android 7 o successivo. L'APK pesa 69,5 milioni di byte: il motore è quello ufficiale, perché per
  compilarne uno ridotto serve l'NDK di Google. Il Play Store vorrebbe un AAB, che richiede anche Gradle e l'SDK intero.
