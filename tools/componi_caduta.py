#!/usr/bin/env python3
"""Compone "caduta": Nives colpita a morte che si accascia, dalle tavole che ci sono già.

Pose: colpita, ginocchio a terra, mano a terra, braccia che cedono, distesa bocconi (due pose: l'urto e la quiete).
La figura distesa è quella in piedi di profilo della tavola del finale, coricata alla misura originale;
la visiera, accesa nelle altre pose, si spegne. Il fucile resta a terra accanto a lei.

Va lanciato dopo ritaglia_sprite.py, ritaglia_pose.py e componi_pose.py.
"""
import json
import numpy as np
from PIL import Image
import prepara_finale as pf
import ritaglia_sprite as rs

OUT = rs.OUT
FPS = 8


def ritaglio(im):
    return im.crop(im.getbbox())


def fotogramma(nome, i, man):
    d = man[nome]
    w = d["larghezza"]
    return ritaglio(Image.open(f"{OUT}/{nome}.png").convert("RGBA").crop((i * w, 0, (i + 1) * w, d["altezza"])))


def spegni(im, quanto):
    """La visiera: i pixel gialli accesi vanno verso il bruno."""
    a = np.array(im).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    accesi = (a[..., 3] > 0) & (r > 190) & (g > 125) & (r - b > 95)
    a[accesi, :3] = a[accesi, :3] * (1 - quanto) + np.array([74, 42, 36]) * quanto
    return Image.fromarray(a.astype(np.uint8))


def coricata(gradi, altezza, spessore):
    """La figura in piedi, senza fucile, girata in avanti e un po' schiacciata dal suo peso."""
    t = pf.carica("nives-tavola.jpg")
    c = pf.celle(t, 866, 1068, 158, 317.3, 6, 157)[3]
    im = ritaglio(Image.fromarray(c))
    lato = int(np.hypot(*im.size)) + 8
    q = Image.new("RGBA", (lato, lato))
    q.paste(im, ((lato - im.width) // 2, (lato - im.height) // 2))
    q = ritaglio(q.rotate(-gradi, Image.BICUBIC))
    return ritaglio(rs.scala(q.resize((q.width, round(q.height * spessore)), Image.LANCZOS), altezza / im.height))


def main():
    man = json.load(open(f"{OUT}/animazioni.json"))
    fucile = ritaglio(Image.open("assets/finale/figure/fucile.png").convert("RGBA"))
    colpita = fotogramma("colpita", 0, man)
    ginocchio = fotogramma("raccolta", 0, man)
    mano = fotogramma("atterraggio", 1, man)
    cede = mano.resize((mano.width + 2, round(mano.height * 0.84)), Image.NEAREST)  # le braccia non reggono più
    # (immagine, x del centro rispetto ai piedi, visiera spenta)
    pose = [(colpita, 0, 0.0), (ginocchio, 0, 0.0), (mano, 2, 0.35), (cede, 5, 0.7),
            (coricata(78, 58, 0.9), 12, 1.0), (coricata(90, 58, 0.76), 12, 1.0)]
    w = 2 * max(int(abs(x) + im.width / 2 + 1) for im, x, _ in pose) + 2
    h = max(im.height for im, _, _ in pose)
    striscia = Image.new("RGBA", (w * len(pose), h))
    for i, (im, x, k) in enumerate(pose):
        im = spegni(im, k)
        striscia.alpha_composite(im, (i * w + w // 2 + x - im.width // 2, h - im.height))
    striscia.save(f"{OUT}/caduta.png")
    man["caduta"] = {"fotogrammi": len(pose), "larghezza": w, "altezza": h, "fps": FPS, "ciclo": False, "sfera": False}
    json.dump(man, open(f"{OUT}/animazioni.json", "w"), indent=1, ensure_ascii=False)
    print(man["caduta"], "fucile", fucile.size)


if __name__ == "__main__":
    main()
