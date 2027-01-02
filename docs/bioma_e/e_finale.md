# L'animazione di fine gioco

Circa 100 secondi, senza parole; con un tasto tenuto premuto si salta ai titoli. L'acqua torna gradualmente e
resta poca: rivoli, pozze, un mare basso alla caviglia. **Il blu compare qui per la prima volta nel gioco**, e
il verde del germoglio subito dopo.

| # | Durata | Cosa si vede | Tavole | Come si anima in Godot |
|---|---|---|---|---|
| 1 | 12 s | La ruota rallenta e si blocca; le luci si spengono; silenzio | `fondale-cimitero`, `fondale-cimitero-fermo`, `draga-pezzi`, `piovra-fase3` (riga 5) | rotazione a scatti sempre più lenti, tremito dell'inquadratura, dissolvenza fra i due fondali |
| 2 | 10 s | Dalla bocca spaccata cade una goccia, poi un filo d'acqua | `bocca-asciutta`, `bocca-acqua`, `acqua-tavola` (righe 1 e 2) | tre gocce sul fondale asciutto, poi maschera che scende lungo il canale |
| 3 | 10 s | Nives, stanca, cammina fino al rivolo e si inginocchia | `nives-tavola`, `acqua-tavola` (righe 3 e 4) | figura sul fondale fermo dello stage, il rivolo le arriva incontro |
| 4 | 9 s | La mano tocca l'acqua e la raccoglie | `pozza`, `mano-tavola`, `acqua-tavola` (riga 6) | la mano entra da sinistra; anelli sull'acqua al contatto |
| 5 | 24 s | L'acqua ripercorre il viaggio al contrario: città, deserto, grotta, montagna | quattro coppie `…-asciutta/o` e `…-acqua` | 6 s l'una: lenta carrellata e maschera che avanza dal fondo verso chi guarda |
| 6 | 16 s | La Salina: arrivano i rivoli, poi le pozze, poi un mare basso; sorge il sole e il faro è acceso | `salina-asciutta`, `salina-pozze`, `salina-mare`, `acqua-tavola` (riga 5) | due dissolvenze lente, luccichii, fascio del faro disegnato dal codice |
| 7 | 7 s | Una volpe del sale, un granchio e un uccello vengono a bere | `animali-tavola` su `salina-mare` | entrano dai lati, uno alla volta |
| 8 | 6 s | Dalla crepa bagnata spunta un germoglio | `germoglio` | quattro riquadri in dissolvenza |
| 9 | 8 s | Nives, di spalle, posa l'arma e si siede a guardare il mare | `nives-spalle` su `salina-mare` | mantello mosso dal vento, l'inquadratura sale piano |
| 10 | titoli | Titolo «Salmastra», poi i titoli di coda | `fondale-titoli` | striscia che scorre, testo scritto dal motore |

**Costruita** in `scripts/finale.gd`: circa 115 secondi più i titoli di coda. Ogni quadro è una funzione del tempo
(`_crea_…`, `_muovi_…`), quindi si può saltare a un istante con `vai_a()`. L'acqua non è una dissolvenza: una mappa per
ogni coppia dice quando arriva in ciascun punto e `shaders/acqua_finale.gdshader` la fa avanzare lungo il suo letto.

- Ingresso: lo stage del boss chiama `Partita.vinci()` con la ruota ancora in moto; uscita: segnale `finito`.
- Un tasto (salto, sparo o pausa) tenuto premuto un secondo porta ai titoli; tenuto di nuovo, li chiude.
- Titoli di coda dettati da Francesco: elenco `TITOLI` in `scripts/finale.gd`.
- Immagini: `tools/prepara_finale.py`; suoni e musica: `tools/genera_suoni_finale.py`. Gli stessi accordi del
  titolo, da re dorico a re maggiore. Gli originali nel repository sono ricompressi; gli interi stanno nella
  cartella del progetto.
- Prove: `tests/prova_finale.gd`; foto degli istanti chiave: `tests/foto_finale.gd`.

Scelte fatte qui:

- **Nives non si toglie l'elmo.** Il suo volto non è mai stato disegnato, e la mano nell'acqua racconta già
  il momento. È reversibile: basta un prompt in più.
- Da lontano (scene 3 e 9) si usano pose nuove, perché quelle di gioco hanno sempre l'arma puntata.
- La scena 5 mostra i luoghi già attraversati ma con quadri nuovi: i fondali di gioco sono a strati, e
  l'acqua vi galleggerebbe sopra.
- Suoni: il battito della draga accompagna tutto lo stage e si sente per l'ultima volta nella scena 1; poi
  vento, prima goccia, e la musica entra solo con la scena 5.
