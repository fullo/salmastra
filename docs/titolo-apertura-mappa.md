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
- `tools/componi_vittoria.py`: la posa di Nives a livello superato.
- `shaders/roccia.gdshader`, funzione `colore_pieno`: chiaroscuro largo e strati ondulati, contro la ripetizione delle pareti.
- `scripts/caratteri.gd`: Jersey (licenza OFL) per titoli e nomi delle zone; i testi piccoli restano col carattere normale.

Foto: `tests/foto_apertura.gd`. Prova: `tests/prova_apertura.gd`.
