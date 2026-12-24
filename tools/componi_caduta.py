#!/usr/bin/env python3
"""Compone la morte di Nives dalle tavole di Francesco (assets/finale/originali/nives-tavola.jpg).

- assets/nives/caduta.png, animazione "caduta": colpita, abbassa il fucile, cade in ginocchio, la mano a terra e la
  visiera che si spegne.
- assets/nives/lanterna_grande.png: la lanterna accesa (due pose) per la schermata «Nives è caduta», dove Nives è
  quella di spalle del finale (assets/finale/figure/spalle_seduta.png).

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
FPS = 8
SCALA = 0.224  # in piedi come nelle altre animazioni di Nives
RIGHE = {"stanca": (8, 214, 165), "ginocchio": (470, 636, 158), "tocca": (682, 848, 158)}
# (riga, posa, visiera spenta)
POSE = [("stanca", 2, 0.0), ("stanca", 5, 0.0), ("ginocchio", 0, 0.0), ("ginocchio", 2, 0.0), ("tocca", 1, 0.0),
        ("tocca", 2, 0.35), ("tocca", 3, 0.7), ("tocca", 3, 1.0)]


def spegni(im, quanto):
    """La visiera: i pixel gialli accesi vanno verso il bruno."""
    a = np.array(im).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    accesi = (a[..., 3] > 0) & (r > 190) & (g > 125) & (r - b > 95)
    a[accesi, :3] = a[accesi, :3] * (1 - quanto) + np.array([74, 42, 36]) * quanto
    return Image.fromarray(a.astype(np.uint8))


def caduta():
    man = json.load(open(f"{OUT}/animazioni.json"))
    d = man["colpita"]
    colpita = Image.open(f"{OUT}/colpita.png").convert("RGBA").crop((0, 0, d["larghezza"], d["altezza"]))
    t = pf.carica("nives-tavola.jpg")
    righe = {k: pf.celle(t, y0, y1, cx, 317.3, 6, 157) for k, (y0, y1, cx) in RIGHE.items()}
    piccole = [pf.rimpicciolisci(c, (round(c.shape[1] * SCALA), round(c.shape[0] * SCALA)))
               for c in (righe[r][i] for r, i, _ in POSE)]
    pose = [colpita] + [spegni(Image.fromarray(p), k) for p, (_, _, k) in zip(pf.tavolozza(piccole, 40), POSE)]
    pose = [p.crop((0, 0, p.width, p.getbbox()[3])) for p in pose]
    w = max(2 * max(p.width // 2 - p.getbbox()[0], p.getbbox()[2] - p.width // 2) for p in pose) + 2
    h = max(p.height - p.getbbox()[1] for p in pose)
    striscia = Image.new("RGBA", (w * len(pose), h))
    for i, p in enumerate(pose):
        cella = Image.new("RGBA", (w, h))
        cella.paste(p, ((w - p.width) // 2, h - p.height))
        striscia.paste(cella, (i * w, 0))
    striscia.save(f"{OUT}/caduta.png")
    man["caduta"] = {"fotogrammi": len(pose), "larghezza": w, "altezza": h, "fps": FPS, "ciclo": False, "sfera": False}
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
