# Bioma D, livello 1: Le Dune Lucide

- `scripts/d_livello1.gd`: quattro zone (Fuori dalla grotta, Le onde ferme, I crinali, Verso la conca) e l'arena x 398-420,6, un imbuto di sabbia. Il vento soffia contro nella zona 2, cambia verso nella 3, spinge verso i baratri nella 4; le onde riparano.
- Sei segreti: i primi tre danno i pezzi della Folgore (gradino dal fronte falso, lastra sotto l'orlo, salto lungo col vento alle spalle, insegnato dall'ombra guida `vento`); poi la camera sotto il vetro incrinato, la porta di folgorite (chiede la Folgore, non è mai obbligata) e il cunicolo a sfera.
- `scripts/deserto/formicaleone.gd`: vita 150, al più 30 a ogni uscita. Lancio di zolle con segno a terra, poi mandibole che tremano (1 s; 0,8 sotto metà vita) e scatto da saltare; disteso, la corazza copre solo la testa e la sacca si colpisce da dietro mirando in diagonale o dall'alto. Misure coi giocatori simulati: [boss-di-fine-livello.md](../gameplay/boss-di-fine-livello.md).
- Prova: `tests/prova_d_livello1.gd` con `PARTE=percorso|segreti|boss|nemici`; foto con `tests/foto_d_livello1.gd`.
