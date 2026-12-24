#!/usr/bin/env python3
"""Ritaglia la tavola delle pose intermedie di Nives (assets/nives/originali/nives-pose-intermedie.png)
e aggiunge o sostituisce le animazioni in assets/nives/animazioni.json.
Va lanciato dopo tools/ritaglia_sprite.py (che rifà le altre animazioni).

Righe della tavola: corsa a 12 pose; corsa in salita a 12 pose; partenza (4) e frenata (4);
girata (4, non usata) e atterraggio (4; le pose di fronte non si usano); respiro da ferma (6, l'ultima posa è di fronte e non si usa).
"""
import json
import numpy as np
from PIL import Image
import ritaglia_sprite as rs

# Le dodici pose della tavola non sono in ordine di passo: in fila, il fucile salta su e giù a ogni fotogramma e le gambe
# tornano indietro. Qui l'ordine giusto: appoggio, carico, passaggio, spinta, volo, due volte (un passo per gamba). Le pose
# col braccio alto (0, 5, 6 della corsa; 3-7 e 11 della salita) restano fuori.
ORDINE = {
    "corsa": (9, 1, 4, 7, 11, 8, 3, 1, 10, 7, 11, 2),
    "corsa_salita": (10, 8, 9, 1, 2, 0, 10, 8, 9, 1, 2, 0),
}
TAVOLA = "assets/nives/originali/nives-pose-intermedie.png"
OUT = rs.OUT
RIGHE = [
    (12, [("corsa", 0, 11, 18, True)]),
    (12, [("corsa_salita", 0, 11, 16, True)]),
    (8, [("partenza", 1, 3, 16, False), ("frenata", 4, 6, 12, False)]),
    (8, [("atterraggio", 4, 6, 16, False)]),
    (6, [("ferma", 0, 4, 5, True)]),
]


def maschera(a):
    r, g, b = [a[..., i].astype(int) for i in range(3)]
    return ~((g > 140) & (g - np.maximum(r, b) > 60))


def visiera_x(im):
    """Bordo davanti del casco: nella corsa è il punto più fermo della figura, il fucile e il mantello si muovono."""
    pieno = np.array(im)[..., 3] > 0
    cima = np.nonzero(pieno.any(1))[0][0]
    return float(np.median([np.nonzero(riga)[0][-1] for riga in pieno[cima + 6:cima + 14]]))


def main():
    img = Image.open(TAVOLA).convert("RGB")
    a = np.array(img)
    m = maschera(a)
    bande = rs.riduci_a(rs.tratti(m.sum(1), 2, 5), len(RIGHE))
    bande = rs.dividi_fino_a(bande, m.sum(1), len(RIGHE))
    pose = {}
    for (attese, anims), (y0, y1) in zip(RIGHE, bande):
        y0, y1 = max(0, y0 - 4), min(a.shape[0], y1 + 4)
        pc = m[y0:y1].sum(0)
        col = rs.riduci_a(rs.tratti(pc, 0, 10), attese)
        col = rs.dividi_fino_a(col, pc, attese, 25)
        assert len(col) == attese, (y0, col)
        ritagli = [rs.ritaglia(img, m, max(0, c0 - 2), c1 + 2, y0, y1) for c0, c1 in col]
        for anim, i0, i1, fps, ciclo in anims:
            pose[anim] = ([ritagli[i0 + k] for k in ORDINE.get(anim, range(i1 + 1 - i0))], fps, ciclo)
    # respiro: avanti e indietro, così il ciclo non scatta
    f, fps, ciclo = pose["ferma"]
    pose["ferma"] = (f + f[-2:0:-1], fps, ciclo)
    s = rs.ALTEZZA_IN_PIEDI / pose["ferma"][0][0].height
    man_path = f"{OUT}/animazioni.json"
    man = json.load(open(man_path))
    for anim, (frames, fps, ciclo) in pose.items():
        scalati = [rs.scala(fr, s) for fr in frames]
        cx = [visiera_x(fr) - 11.5 if anim in ORDINE else rs.centro_x(fr, False) for fr in scalati]
        sx = max(max(c, fr.width - c) for c, fr in zip(cx, scalati))
        w = int(np.ceil(sx * 2)) + 2
        h = max(fr.height for fr in scalati)
        striscia = Image.new("RGBA", (w * len(scalati), h), (0, 0, 0, 0))
        for i, (fr, c) in enumerate(zip(scalati, cx)):
            striscia.paste(fr, (i * w + int(round(w / 2 - c)), h - fr.height), fr)
        striscia.save(f"{OUT}/{anim}.png")
        man[anim] = {"fotogrammi": len(scalati), "larghezza": w, "altezza": h, "fps": fps, "ciclo": ciclo, "sfera": False}
        print(anim, man[anim])
    json.dump(man, open(man_path, "w"), indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main()
