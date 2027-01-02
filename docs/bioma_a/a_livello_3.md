# Bioma A, livello 3: La flotta nella tempesta

Ecosistema A, il mare prosciugato. Dopo la Salina (livello 1) e il porto arenato (livello 2), Nives
attraversa la grande tempesta di sabbia tra gli scafi di una flotta arenata. Alla fine c'è un
boss intermedio a una sola fase; il mega boss dell'ecosistema (il Paguro della Lente) sta nel
boss stage, che non fa parte di questo livello.

## Regole della tempesta (scripts/bufera.gd)

- Cicli più serrati che nelle dune del livello 1: 12 s di calma, 3 s di avviso, 12 s di bufera.
  Il vento cambia verso a ogni ciclo (contro, poi alle spalle) e spinge anche in aria.
- **Visibilità a cicli**: durante la bufera un velo di sabbia copre lo schermo e lascia un
  alone attorno a Nives; la Torcia buca il velo, come il buio delle miniere.
- **Fanali di segnalazione**: vecchie lanterne di bordo appese agli alberi. Si accendono
  sparandoci (una volta per tutte) e fanno luce nel velo; accenderle dà punti.
- **Ripari**: dentro gli scafi e dietro le murate alte il vento non soffia.

## Zone (unità U = 29 px, Y in alto)

1. **Il margine della tempesta** (x -14..140): dune aperte, prime bufere, primo fanale,
   Velai e Razze di sabbia, una Corazza vuota nella piana prima del crepaccio. Si impara che
   rotolando si resiste al vento.
2. **La flotta arenata** (x 140..330): ponti di navi una dopo l'altra, ponti marci da
   sfondare, stive al riparo dal vento, Meduse di polvere che vanno alla deriva col vento.
   Corazza vuota nella stiva della seconda nave e un'altra allo scoperto, tra le Meduse.
3. **Il ponte di catene** (x 330..470): crepacci attraversati da pennoni e catene tese; con
   la bufera il vento butta giù: si passa nella calma o rotolando. Stormi di rondini.
4. **L'ammiraglia** (x 470..566): si sale lungo la fiancata e il sartiame fino al ponte di
   coperta, in alto.

Poi l'arena sul ponte dell'ammiraglia (x 566..592, quota 18).

## Segreti (scripts/segreto.gd, gruppo "segreto")

Cinque moduli d'arma nascosti; ognuno alza di un livello un'arma che Nives ha già (niente armi
nuove in questo livello). Hanno un nome stabile per il sistema comune dei segreti: se Partita offre
`premio_segreto(nome, arma)` (pezzo mancante, altrimenti potenziamento) si usa quello.

| Nome | Dove | Come | Arma |
|---|---|---|---|
| l3_duna_cava | zona 1, x 121 | varco basso nella duna, solo rotolando | Torcia |
| l3_coffa | zona 2, nave B | sulla coffa dell'albero, col doppio salto | Rosa |
| l3_buca | zona 2, x 267 | sabbia incrinata, colpo a terra | Dischi |
| l3_scafo_sepolto | zona 2, x 300 | murata incrinata, una mina | Rosa |
| l3_cabina | zona 4, fiancata | varco basso alla base, solo rotolando | Dischi |

Nessun passaggio obbligato e nemmeno il boss richiedono la Torcia: i fanali si accendono con
qualsiasi arma, e la Torcia serve solo a vedere meglio nel velo.

## Nemici nuovi (pixel art originale, scripts/creatura3.gd)

- **Velaio**: granchio di sale con un brandello di vela sul dorso. Con la calma cammina;
  con la bufera apre la vela e corre nel verso del vento. Si abbatte anche travolgendolo.
- **Razza di sabbia**: plana sinuosa; con la bufera si lascia portare dal vento e si lancia
  su Nives in picchiata.
  Dopo il tuffo torna alla sua quota; il terreno la ferma (`scripts/volo.gd`, usato anche da Falena e
  Gracchio; prova `tests/prova_mostri_nel_terreno.gd`).
- **Medusa di polvere**: sfera gonfia che va alla deriva col vento e sale e scende piano;
  se tocca Nives o viene colpita scoppia e ferisce chi è vicino (anche le altre creature).

Tornano scarabei, cannonieri, rondini e tre Corazze vuote (x 88, 228 e 289).

## Boss intermedio: la Manta della tempesta (scripts/manta.gd)

Una manta enorme fatta di sabbia compatta che nuota nella bufera. Una sola fase, vita 120,
animata a pezzi (corpo, due ali, coda, occhi, branchie) come il Paguro.
Il punto debole sono le branchie luminose sul ventre, con l'anello di segnale.

Mosse, a giro:
1. **Passaggio radente**: attraversa l'arena a mezz'altezza: in piedi si viene colpiti,
   rotolando ci si passa sotto (o si salta sopra col doppio salto).
2. **Pioggia di meduse**: si ferma in alto e lascia cadere tre Meduse di polvere.
3. **Battito d'ali**: si ferma di lato, bassa, e batte le ali: vento fortissimo verso il
   bordo e una raffica di dardi di sabbia. Le branchie sono scoperte: è il momento di colpire.
   Rotolando si resiste al vento; un parapetto al centro fa da riparo.
Sotto il 50% di vita i passaggi sono più veloci e il battito spara due raffiche.
Sconfitta: la bufera si placa, la manta si sgretola in sabbia sul ponte, livello superato.

## Grafica e suoni

Tutto originale e generato da script: tools/genera_grafica_livello3.py (sprite e fondali
della flotta) e tools/genera_suoni_livello3.py (effetti); la musica è in [musica.md](../gameplay/musica.md). Palette e contorni come le tavole del livello 1.
