# Titolo, scena d'apertura, mappa e scoppi

Le undici tavole sono di Francesco (Gemini, 2026-12-24); quelle ricompresse stanno in `assets/apertura/originali`,
fuori dalle build. `python3 tools/prepara_apertura.py` le riduce alla misura del gioco e ricava le strisce degli scoppi.

| Che cosa | Dove | Note |
|---|---|---|
| Titolo | `scripts/sfondo_titolo.gd` | sfondo, Nives col mantello al vento (`shaders/mantello.gdshader`), scritta. Resta dietro opzioni, modalità e conferme |
| Scena d'apertura | `scripts/apertura.gd` | cinque quadri prima di una partita nuova. Spazio: avanti. Esc: salta tutto. Testi e luci in `QUADRI` |
| Mappa del viaggio | `scripts/mappa.gd` | solo quando comincia un bioma nuovo: Nives ripercorre quello finito. Posti e nomi in `TAPPE` |
| Scoppi | `Effetti.esplosione` e `Effetti.vampa` | il tipo si sceglie dal colore, oppure si passa per nome (`"boss_grande"`, `"macchina"`, ...) |

Apertura e mappa si accendono con `con_quadri` in `scripts/gioco.gd`: spente nelle prove automatiche e coi soli boss.

## Altra grafica disegnata dal codice o dalle tavole che c'erano già

- `tools/disegna_icone.py`: icone di armi e premi e pezzi dell'interfaccia (`assets/icone`).
- `tools/cieli_mossi.py` e `shaders/nuvole.gdshader`: nuvole che si muovono davanti al cielo fermo; la tavola resta intera.
- `tools/cielo_salina.py` e `shaders/cielo_salina.gdshader`: il cielo del mare prosciugato (livelli 1 e 2). Era un ciclo di 30 fotogrammi che ogni 3 secondi ripartiva di colpo; ora strisce lontane e cumuli scorrono a due velocità diverse, e intanto si sfilacciano e si rigonfiano.
- Regola: nessuno sfondo deve ripartire di colpo. Le nuvole fanno un numero intero di giri in un'ora (dopo un'ora Godot riporta `TIME` a zero); una nuvola entra da un lato ed esce dall'altro, mai avanti e indietro come un nastro riavvolto (scelta di Francesco, 2027-01-02). L'interno del faro: `tools/interno_faro.py` e `shaders/interno_faro.gdshader`. Lo controlla `tests/prova_cielo.gd`.
- Lo stesso vale per mostri ed effetti: le strisce disegnate come una trasformazione (una luce che cresce, un corpo che sale) si giocano nell'ordine scritto in `scripts/cicli.gd`, che si richiude; polvere, sabbia e spore nell'aria usano `Cicli.dissolvenza()`.
- `tools/componi_vittoria.py`: la posa di Nives a livello superato.
- `shaders/roccia.gdshader`, funzione `colore_pieno`: chiaroscuro largo e strati ondulati, contro la ripetizione delle pareti.
- `scripts/caratteri.gd`: Jersey (licenza OFL) per titoli e nomi delle zone; i testi piccoli restano col carattere normale.

Foto: `tests/foto_apertura.gd`. Prova: `tests/prova_apertura.gd`.
