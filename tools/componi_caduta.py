#!/usr/bin/env python3
"""La morte di Nives, dalle tavole di Francesco.

- assets/nives/caduta.png, animazione "caduta", 18 pose da assets/nives/originali/caduta-tavola.jpg: barcolla,
  il fucile le cade, cede in ginocchio, si distende e la visiera si spegne. Il fucile a terra sta davanti a lei,
  qualche pixel sotto i piedi: "sotto" in animazioni.json.
- assets/nives/lanterna_grande.png: la lanterna accesa (due pose) per la schermata «Nives è caduta», dove Nives è
  quella di spalle del finale (assets/e_finale/figure/spalle_seduta.png).

Va lanciato dopo ritaglia_sprite.py, ritaglia_pose.py e componi_pose.py.
"""
import json
import numpy as np
from PIL import Image
import prepara_finale as pf
from scipy import ndimage as nd
import ritaglia_scenario as sc
import ritaglia_sprite as rs

OUT = rs.OUT
FPS = 12
SCALA = 0.172  # in piedi come nelle altre animazioni di Nives
FASCE = [(60, 470), (590, 990), (1150, 1510)]  # righe della tavola
CENTRO = 210  # il punto fra i piedi, dentro la cella della tavola
BORDO = 40


def caduta():
    rgb, fg = sc.chiave(np.asarray(Image.open(f"{OUT}/originali/caduta-tavola.jpg").convert("RGB")))
    t = np.dstack([rgb, np.where(fg, 255, 0).astype(np.uint8)])
    passo = t.shape[1] / 6
    alto = max(b - a for a, b in FASCE)
    celle, terra = [], []
    for y0, y1 in FASCE:
        riga = []
        for i in range(6):
            x0 = round(i * passo)
            c = np.zeros((alto, 2 * (CENTRO + BORDO), 4), np.uint8)
            pezzo = t[y0:y1, x0:round((i + 1) * passo)]
            c[:y1 - y0, BORDO:BORDO + pezzo.shape[1]] = pezzo
            riga.append(c)
        celle += riga
        # la terra è dove poggiano piedi e ginocchia, non il fucile: si legge nella metà sinistra delle celle
        terra += [int(np.median([np.nonzero(c[:, BORDO:CENTRO, 3].any(1))[0].max() for c in riga])) + 1] * 6
    w = round(celle[0].shape[1] * SCALA)
    pose = pf.tavolozza([pf.rimpicciolisci(c, (w, round(alto * SCALA))) for c in celle], 40)
    terra = [round(y * SCALA) for y in terra]
    righe = [np.nonzero(p[..., 3].any(1))[0] for p in pose]
    sopra = max(y - r.min() for y, r in zip(terra, righe))
    sotto = max(r.max() + 1 - y for y, r in zip(terra, righe))
    striscia = np.zeros((sopra + sotto, w * len(pose), 4), np.uint8)
    for i, (p, y, r) in enumerate(zip(pose, terra, righe)):
        striscia[sopra - y + r.min():sopra - y + r.max() + 1, i * w:(i + 1) * w] = p[r.min():r.max() + 1]
    Image.fromarray(striscia).save(f"{OUT}/caduta.png")
    man = json.load(open(f"{OUT}/animazioni.json"))
    man["caduta"] = {"fotogrammi": len(pose), "larghezza": w, "altezza": int(sopra + sotto), "sotto": int(sotto), "fps": FPS,
                     "ciclo": False, "sfera": False}
    json.dump(man, open(f"{OUT}/animazioni.json", "w"), indent=1, ensure_ascii=False)
    print(man["caduta"])


def lanterna():
    """Le due pose accese, alla misura della Nives di spalle."""
    rgb, fg = sc.chiave(np.asarray(Image.open(sc.ORIG / "oggetti-tavola.jpg").convert("RGB")), alone=True)
    pose = []
    for x0, y0, x1, y1 in sc.OGGETTI["lanterna"][1][2:]:
        m = fg[y0:y1, x0:x1]
        # via l'alone giallo disegnato intorno ai vetri: la luce la fa il gioco
        r, g, b = [rgb[y0:y1, x0:x1, k].astype(int) for k in range(3)]
        giallo = m & (g > 0.72 * r) & (r - b > 70)
        fuori = nd.binary_propagation(~m, mask=~m | giallo)
        m = nd.binary_opening(m & ~fuori, iterations=1)
        pose.append(sc.riduci(np.dstack([rgb[y0:y1, x0:x1], np.where(m, 255, 0).astype(np.uint8)]), 0.6))
    Image.fromarray(np.concatenate(pose, axis=1)).save(f"{OUT}/lanterna_grande.png")


if __name__ == "__main__":
    caduta()
    lanterna()
