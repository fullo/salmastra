# Peso del gioco e build

Richiesta di Francesco (23 dicembre 2026): ridurre il peso prima della versione finale; Mac solo Apple Silicon.

## Come si fa una build

```sh
MOTORE_WINDOWS=/percorso/godot.windows.template_release.x86_64.exe \
MOTORE_LINUX=/percorso/godot.linuxbsd.template_release.x86_64 \
tools/costruisci.sh 0.8 /cartella/di/uscita
```

Servono Godot 4.7 e i suoi modelli di esportazione. Senza i due motori su misura si usano quelli ufficiali: il gioco è
lo stesso, pesa solo di più. Per il Mac si usa sempre il modello
ufficiale, ridotto ad Apple Silicon da `tools/motore/mac_arm64.py`: compilarne uno
richiede l'SDK di Apple.

Ogni zip contiene un `readme.txt` con le istruzioni del suo sistema: i testi sono in `tools/leggimi/`.

## Icona

L'elmo di Nives davanti al cielo del primo bioma, ricavato dai disegni originali da `tools/crea_icona.py` (con `raccolta`
al posto di `elmo` fa la versione con la forma che rotola). Scrive in `assets/icona/`: `icona.png` per la finestra,
`icona_mac.png` da cui l'esportazione ricava l'icns, `icona.ico` per l'exe, dove a 16 pixel si vede solo il volto (Godot non copia la misura da 24).
Su Linux l'eseguibile non può contenere un'icona: `icona.png` va nello zip accanto al gioco.

## Che cosa pesa e che cosa si è tolto

Il grosso è il motore, non il gioco. Interventi, tutti senza perdita di qualità:

1. **Mac**: solo arm64, non più universale.
2. **Windows e Linux**: motore compilato dai sorgenti di 4.7-stable senza 3D, Vulkan, Direct3D 12 e i moduli che il gioco
   non usa. Il gioco disegna già con OpenGL (`gl_compatibility`), quindi l'immagine non cambia.
3. **Immagini**: WebP senza perdita con compressione più alta (qualità 90, metodo 6), circa il 5% in meno a pixel
   identici. Oltre, a 100, si guadagna un altro 1% ma l'importazione dura venticinque volte tanto.
4. **Musica**: la genera il gioco ([musica.md](../gameplay/musica.md)), i file dei brani non ci sono più.

Non si è usata la compressione con perdita sui fondali: sulla pixel art si vede.

## Risultato della 0.8 (24 dicembre 2026)

Zip da scaricare, stesso gioco coi cinque biomi, in milioni di byte:

| | Prima | Dopo |
|---|---|---|
| Mac | 100,2 (universale) | 66,5 (Apple Silicon) |
| Windows | 77,7 | 58,1 |
| Linux | 68,1 | 53,0 |

I contenuti del gioco sono 38,6 milioni di byte; il resto è il motore.

## Compilare i motori

Dai sorgenti di 4.7-stable, con `pip install scons` e, per Windows, `g++-mingw-w64-x86-64-posix`:

```sh
scons platform=windows winrt=no disable_navigation_2d=yes \
  target=template_release arch=x86_64 production=yes optimize=speed lto=none disable_3d=yes \
  deprecated=yes vulkan=no opengl3=yes d3d12=no angle=no accesskit=no minizip=no \
  modules_enabled_by_default=no module_gdscript_enabled=yes module_freetype_enabled=yes \
  module_text_server_adv_enabled=yes module_ogg_enabled=yes module_vorbis_enabled=yes \
  module_webp_enabled=yes module_svg_enabled=yes module_godot_physics_2d_enabled=yes \
  module_interactive_music_enabled=yes module_regex_enabled=yes module_noise_enabled=yes
scons platform=linuxbsd use_llvm=yes use_static_cpp=no ...   # le stesse opzioni, senza winrt, d3d12 e angle
```

Prima di compilare:

- **Windows**: applicare `tools/motore/windows_virtualprotect.patch` (`patch -p1`). Non cambia il gioco: evita che
  Wine, con cui si prova la build qui, si fermi all'avvio.
- **Linux**: in `platform/linuxbsd/detect.py`, sotto `use_llvm`, mettere in `CC` e `CXX` i due collegamenti a
  `tools/motore/clang_glibc228.sh`; passarli da riga di comando non basta.

Due opzioni sembrano superflue e non lo sono: senza `deprecated=yes` manca `Image.create` e «Le Teleferiche» non si
apre; con `text_server_fb` al posto di `text_server_adv` la spaziatura delle lettere peggiora.

## Provare i motori

L'eseguibile ridotto non accetta scene o pacchetti da riga di comando. Si mette accanto un `override.cfg`:

```
[application]
run/main_scene="res://scenes/e_livello1.tscn"
```

e lo si avvia con `--headless --quit-after 200` per ognuna delle 20 tappe e per `finale.tscn`, cercando `ERROR`.

Se il gioco comincia a usare una funzione di un modulo escluso (3D, rete, video, MP3, navigazione), va riacceso qui.
Senza ANGLE, su Windows serve una scheda video con OpenGL 3.3.
