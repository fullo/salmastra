# Bioma B, livello 3: La Cresta Bianca

Bioma B, la montagna. Dopo i Tornanti (livello 1) e le Teleferiche (livello 2), Nives attraversa la
cresta più alta, coperta di sale gelato, e scende verso la grotta. Alla fine c'è un boss intermedio a
una sola fase sull'ultima sella; il mega boss del bioma sta nello stage del boss, alla bocca della
grotta, che non fa parte di questo livello. Scena `scenes/b_livello3.tscn`, codice
`scripts/b_livello3.gd`.

## Meccaniche nuove

- **Lastre di sale vetrato** (tipo di blocco `"ghiaccio"`): poca presa (si frena male) e in pendenza
  spingono in discesa. In salita si sale a gradini: brevi lastre tra ripiani di roccia.
- **Cornici che cedono** (`scripts/b3_cornice.gd`): reggono 0,75 s da quando Nives ci sale, si
  incrinano in quattro passi (si vede e si sente), cadono e si riformano dopo 3,5 s. Sono larghe
  4 unità, distanti un salto (2 unità in salita, 1-1,5 in piano o in discesa).
- **La valanga** (`scripts/b3_valanga.gd`): parte quando Nives passa x 360 e la insegue giù per il
  pendio fino allo sperone (x 466), dove si schianta. Accelera fino a 12,5 unità/s: di corsa
  (7,5) raggiunge Nives, a sfera in discesa no. Essere raggiunti costa una vita; si riparte dalla
  lanterna in cima e la valanga torna al suo posto. Sotto lo sperone si passa solo a sfera.
- **Il vento dei Mantici**: il soffio spinge Nives (sulle lastre e sulle cornici la porta via).

## Zone (unità U = 29 px, Y in alto)

1. **Il crinale** (x -14..124): saliscendi, Slittoni sui pendii, Ariete, il primo Pendente, la
   prima lastra col Mantice che soffia contro.
2. **Le cornici** (x 124..240): un crepaccio lungo, cornici che cedono tra pilastri di roccia, la
   volta coi Pendenti, un Mantice sul pilastro grande.
3. **Le lastre** (x 240..350): salita a gradini sulle lastre, la lunga lastra in discesa, Riccio e
   Gracchio.
4. **La valanga** (x 350..474): la fuga a sfera, con un crepaccio da saltare in corsa (trampolino
   a x 424) e lo sperone.
5. **La discesa** (x 474..548): tornanti verso l'ultima sella.

Poi l'arena della Salamandra sull'ultima sella (x 548..574, quota -34). Vinta, la cresta di destra
si sbriciola e scopre la discesa finale: il livello è superato a x 598.

## Segreti (sei)

Nessun pezzo d'arma nuova qui: se mancano pezzi della Valanga (o di un'arma di prima) li dà
`Partita.scopri_segreto`, altrimenti lo scrigno potenzia un'arma posseduta.

| Nome | Dove | Come | Premio |
|---|---|---|---|
| b3_cumulo | zona 1, x 62 | in cima al cumulo, col doppio salto | Rosa |
| b3_grotta_volta | zona 2, x 186 | sale incrinato sotto la volta, colpo a terra; si esce dalla galleria | Dischi |
| b3_terrazzino | zona 2, x 233 | cornici alte sopra il crepaccio | Dischi (+ Lampo) |
| b3_cumulo_cavo | zona 3, x 344 | varco basso, solo rotolando | Rosa |
| b3_sperone | zona 4, x 469 | sopra lo sperone, dalle piattaforme | Torcia |
| b3_nicchia | zona 5, x 533 | sale incrinato sul ripiano, colpo a terra | Dischi |

Nessun passaggio obbligato e nemmeno il boss richiedono un'arma da assemblare.

## Nemici nuovi (`scripts/b3_creatura.gd`)

- **Slittone**: scarabeo-slitta. In piano cammina piano; su un pendio scivola giù a testa bassa e il
  guscio para i colpi. Si salta o si aspetta in fondo; a sfera Nives lo travolge.
- **Mantice**: rospo delle cornici. Gonfia il sacco (preavviso di un secondo) e soffia vento
  gelato per 1,6 s. Non ferisce col soffio: spinge.
- **Pendente**: ghiacciolo vivo appeso alle volte. Si stacca quando Nives passa sotto, si spezza a
  terra (ferisce chi è vicino) e quel che resta striscia verso di lei.

Tornano i nemici comuni del bioma (Ariete, Riccio, Gracchio).

## Boss intermedio: la Salamandra di Brina (`scripts/b3_salamandra.gd`)

Una fase, 380 di vita (erano 140 quando molti colpi giusti si fermavano sul muso: la durata dello scontro
è rimasta quella). Punto debole: il sacco di cristallo sotto la gola, colpibile solo quando è
acceso (con l'anello di segnale). Mosse a giro, tra un passo e l'altro verso Nives:

- **fiato**: 1,3 s di carica col sacco acceso, poi soffio radente lungo 6 unità. Si colpisce il
  sacco da lontano e ci si tiene fuori dal soffio.
- **coda**: batte la clava, onde d'urto sul suolo nei due versi (si saltano) e tre blocchi che
  cadono sui punti segnati da freccia e lama di luce (1,3 s di preavviso).
- **parete**: sale sulla cresta più vicina e sputa schegge mirate col sacco acceso, poi si lascia
  cadere con un'onda d'urto.

Le zampe posate arrivano tutte alla riga del suolo (`appoggia` in `tools/ritaglia_b3.py` allunga quelle
che la tavola disegna più in alto) e sulla parete la stessa riga coincide col muro. I colpi si fermano su
sagome che seguono il disegno; col sacco acceso la testa non gli fa da scudo, e sulla parete nemmeno le
spalle, così un colpo mirato alla gola ci arriva. Il contatto con Nives usa riquadri a parte, come prima.

Sotto metà vita è più veloce, sputa cinque schegge e i blocchi sono cinque. Persa una vita Nives
si rialza sul posto; lo scontro ricomincia da capo solo quando le vite finiscono.

## Grafica

Le 18 immagini di Francesco (dai prompt in
[b_livello_3.md](prompt/b_livello_3.md)) sono in `assets/b_3_cresta/originali`;
`tools/ritaglia_b3.py` le ritaglia in `assets/b_3_cresta` (fondali, strisce dei nemici, pose intere della
Salamandra con gola e bocca in `salamandra.json`, valanga, terreno e cornici, oggetti di scena).
`tools/genera_provvisori_b3.py` disegna ancora la grafica provvisoria con gli stessi nomi: se si
lancia, va rilanciato dopo `ritaglia_b3.py`.

- Terreno: neve sulla roccia, lastre vetrate e neve fragile sui blocchi incrinati (shader della
  roccia con `usa_tavole`), pareti di fondo in roccia scura; piattaforme e cornici dalla cornice
  intera e incrinata, con zolle che cadono quando si staccano.
- La Salamandra non è più animata a pezzi: pose intere (cammina, carica, soffio, coda,
  sconfitta), la camminata ruotata sulla parete; il punto debole segue la gola accesa del disegno.

## Prove

- `tests/prova_b_livello3.gd`: lastre, Mantice, Slittone, Pendente, cornici, valanga, segreti e il
  percorso dall'inizio all'ultima sella senza perdere vite.
- `tests/prova_salamandra.gd`: lo scontro, mossa per mossa, la sconfitta e la discesa finale.
- `tests/video_b3.gd`: partita dimostrativa per il video a 60 fps.
- `tests/foto_b_livello3.gd`: foto dei punti del livello.
