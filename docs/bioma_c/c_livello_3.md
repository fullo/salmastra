# Bioma C, livello 3: Il Geode

Terza tappa della grotta, dopo la Gola Buia e il Bosco Pallido. Scena `scenes/c_livello3.tscn`, codice
`scripts/c_livello3.gd`, grafica in `assets/c3` (ritagliata da `tools/ritaglia_c3.py` dalle tavole in
`salmastra/bioma-c/livello3` della cartella del progetto). Progetto del bioma: [bioma_c.md](../bioma_c.md).

## Meccaniche

- **Diapason** (`c3_diapason.gd`): colpito da un'arma qualsiasi, da una mina, da un colpo a terra o
  dall'Eco, risuona per 6-9 secondi. L'arco sopra il cristallo mostra il tempo che resta.
- Tre diapason servono a chi torna indietro dal boss ([armi-di-bioma.md](../gameplay/armi-di-bioma.md)): x 90, 431 e 450.
- **Piattaforme risonanti** (`c3_piattaforma.gd`): solide solo finché suona il diapason del loro
  gruppo. Spente si vedono a puntini; nell'ultimo secondo e mezzo tremano. Quelle senza gruppo
  rispondono solo alle Campane.
- **Specchi** (`c3_specchio.gd`): un colpo che li raggiunge ne esce come raggio verso un punto fisso,
  mostrato da un filo di puntini di luce. Il raggio suona i diapason e passa da uno specchio all'altro.
- **Punte** (`c3_punte.gd`): feriscono anche a sfera. Aghi rossi e sottili che pulsano, perché non si
  confondano coi cristalli viola, innocui (Francesco, 2 gennaio 2027; `tools/disegna_punte.py`). **Agata**: rampe lisce da scendere a sfera.

Tutto si supera con le armi di partenza.

## Zone (unità U = 29 px, Y in alto)

1. **La crepa** (x -14..104): il primo diapason sopra una buca innocua, poi il primo baratro.
2. **Le lame** (x 104..206): punte, Lepismi sulle volte, passaggio basso e scivolo d'agata col salto.
3. **Gli specchi** (x 206..304): un diapason in una nicchia (due specchi) e uno oltre il baratro.
4. **Le campane** (x 304..404): si passa solo quando le Campane suonano, schivandone l'onda. Distrutte
   suonano un'ultima volta e ricrescono dopo sei secondi, quindi il passaggio non resta mai chiuso.
5. **Il cuore del geode** (x 404..500): due traversate lunghe contro il tempo, poi la sala del boss.

## Segreti (sei)

Danno il pezzo d'arma mancante (`armi_da_trovare = ["eco"]`), altrimenti il potenziamento indicato.

| Nome | Dove | Come | Premio |
|---|---|---|---|
| c3_mensola | x 93, quota 8,6 | una piattaforma in più, in alto, dopo il primo baratro | Eco |
| c3_camera | x 140, sotto il pavimento | colpo a terra sul cristallo incrinato (x 134,5-137) | Dischi |
| c3_ritorno | x 185, sopra il salto | si torna indietro sulle piattaforme del diapason a x 198 | Rosa |
| c3_specchio | x 265,6, accanto al diapason alto | piattaforma piccola oltre il baratro, da destra | Eco |
| c3_campanile | x 323,6, quota 12 | dal pilastro, due piattaforme verso l'alto quando suona la Campana | Valanga |
| c3_parete_falsa | x 471, dentro il gradino | la parete falsa: colpi, mina o Eco | Dischi |

## Nemici (`c3_creatura.gd`)

- **Lepisma di vetro**: corre su suolo e volte. Vista Nives inarca il dorso a specchio e rimanda i
  colpi per poco più di un secondo; in corsa è vulnerabile. Colpito sulla volta cade rovesciato (danno
  doppio); un colpo a terra o una mina lo rovesciano sempre. Dalla volta si lascia cadere su chi passa.
- **Campana viva**: occhio che si apre, oscillazione, poi un'onda ad anello (`c3_onda.gd`) verso Nives.
- Comuni della grotta: Nottola, Grillo cieco, Chiocciola lucerna. Diapason e Campane fanno rumore, e i
  Grilli ci saltano incontro.

## Boss intermedio: il Cervo Volante di Quarzo (`c3_cervo.gd`)

Una fase, vita 150, sala x 500..528. Una regola: a elitre aperte il geode sul dorso prende danno.

- **Carica**: raspa (0,95 s, scia di luce a terra), attraversa la sala, si salta col doppio salto o da
  una piattaforma. Resta incastrato nella parete 3,4 s a elitre aperte: si colpisce da dietro. Lo
  schianto fa cadere tre cristalli sui punti segnati.
- **Schegge**: quattro cristalli ad arco, coi punti di caduta segnati a terra.
- **Volo**: segue Nives dall'alto e si lascia cadere; l'onda d'urto si salta.

Schianti e tonfi accendono per 6 s le due piattaforme della sala. Sotto metà vita è più veloce. Una vita
persa fa ricominciare lo scontro. Vinto, la parete di destra va in frantumi; fine del livello a x 548.

Taratura con il giocatore simulato di `tests/prova_cervo.gd -- duello <riflessi> 8`, armi di partenza al
primo livello e tre vite: riflessi 0,15 s vince 8 partite su 8, 0,30 s 5 su 8, 0,50 s 7 su 8, in 1-3
minuti. Il simulato non usa le piattaforme, il Lampo né la forma raccolta: chi gioca ha più risorse.

## Prove

`tests/prova_c_livello3.gd` (risonanza, specchi, creature, percorso, segreti), `tests/prova_cervo.gd`
(boss), `tests/foto_c_livello3.gd` e `tests/foto_cervo.gd` (schermate).
