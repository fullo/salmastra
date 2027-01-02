# Solo boss: l'avvio segreto `--boss`

Avviando il gioco con `--boss` si affrontano solo i cinque stage dei mega boss, uno dopo l'altro, e poi la scena finale:
Paguro della Lente, Gipeto delle Frane, Talpa della Stella, Vipera Cornuta, Piovra di Ruggine.

Per cominciare da un livello qualunque c'è `--livello`: [provare-un-livello.md](provare-un-livello.md).

È un comando segreto: sta solo qui, non nel README né nel `readme.txt` degli zip.

Con `--boss=4` si parte dal quarto (i numeri vanno da 1 a 5, nell'ordine qui sopra); in ogni caso il menu ha la voce
«Scegli il boss». Dopo quello scelto vengono i successivi.

```sh
open -n Salmastra.app --args --boss=4    # macOS, dal Terminale, nella cartella dell'app
Salmastra.exe --boss                     # Windows
./Salmastra.x86_64 --boss                # Linux
godot --path . --boss                    # dal progetto
```

Su macOS il gioco dev'essere chiuso: `-n` ne apre comunque uno nuovo, che riceve il comando.

- **Partita salvata**: non viene letta, scritta né cancellata. Le opzioni invece restano quelle di
  sempre. Tornando al menu iniziale si resta sul boss che si stava affrontando.
- **Armi**: a ogni boss Nives ha quelle che avrebbe raccolto a quel punto (`Partita.equipaggia_per_bioma`): Rosa,
  Dischi e armi dei biomi già passati al livello 3; l'arma del bioma in corso già ricomposta, al livello 2 (Torcia, Eco,
  Folgore) o 1 (Valanga, Calamita), secondo i potenziamenti che i suoi livelli offrono.
- **Arsenale**: Nives ne porta quattro. Dal quarto boss in poi, quando le armi trovate sono di più, si scelgono prima
  dello scontro; la proposta è già pronta e basta confermarla ([arsenale.md](../gameplay/arsenale.md)).
- **Vite**: quelle rimaste passano al boss dopo, mai meno di 3.

La sequenza è in `scripts/gioco.gd` (`solo_boss`, `sequenza()`). Prova: `tests/prova_solo_boss.gd`.
