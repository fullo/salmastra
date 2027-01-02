# Zone dei mostri: dove feriscono e dove si colpiscono

Richiesta di Francesco (2027-01-02): i mostri devono toccare terra, ferire solo chi tocca il disegno, e fermare i colpi
dove sono disegnati. Le zone erano riquadri scelti a mano: negli angoli uscivano dal disegno (la Testuggine che rotola
feriva fino a 26 pixel dal guscio) e lasciavano fuori fino a metà della figura, così i colpi la attraversavano.

Ora ci pensa `scripts/sagoma.gd`, che legge i pixel della posa in corso:

- `Sagoma.tocca(mostro, nives, area)`: il contatto ferisce solo se il corpo di Nives tocca il disegno (con un
  pixel di margine) dentro il riquadro di prima. Il contatto può solo restringersi, mai allargarsi.
- `Sagoma.segui(area, sprite, scoperto)`: i colpi si fermano su tutta la figura. Per i boss vale solo mentre il punto
  debole è coperto: quando è scoperto il corpo lascia passare i colpi come prima, altrimenti gli farebbe da scudo.
- `Sagoma.appoggia(sprite, pose)`: toglie le righe vuote sotto i piedi nelle pose elencate (Sentinella, Paguro).

Un mostro comune nuovo chiama `Sagoma.segui(self)` in `_ready` e chiede `Sagoma.tocca(self, b)` prima di ferire.
Gli sbuffi di polvere e le schegge staccati dal corpo non contano. I contorni si calcolano una volta per tavola, al caricamento.

Eccezioni volute: l'Opilione è disegnato a mano libera e tiene i suoi riquadri; il Verme sotto la sabbia non ferma più i
colpi; i fili sottili meno di 3 pixel (tentacoli della medusa) non li fermano. Le zampe lontane dei boss visti di tre
quarti stanno qualche pixel più su delle vicine: è la prospettiva della tavola, non un mostro sollevato.

Prova: `tests/prova_sagome.gd`, tutte le specie.
