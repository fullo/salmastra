"""Toglie i resti dello sfondo magenta dai fondali già ritagliati.

Uso: python3 tools/togli_magenta.py [file.png ...]   (senza file: i fondali del mare prosciugato)

Sui cristalli, che sono viola di loro, il magenta diventa il viola del gioco; altrove (gru, comignoli, mulini,
profili delle colline) prende il colore dei pixel buoni più vicini. Ripassarlo non cambia più niente.
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd

RADICE = Path(__file__).resolve().parent.parent
FONDALI = ["assets/a_1_salina/fondali/mese_e_faro.png", "assets/a_1_salina/fondali/relitti.png", "assets/a_1_salina/fondali/primo_piano.png", "assets/a_1_salina/fondali/scheletri.png",
           "assets/a_2_porto/fondali/porto_gru.png", "assets/a_2_porto/fondali/banchina.png", "assets/a_2_porto/fondali/saline.png"]

PRIMI_PIANI = ("primo_piano", "banchina")  # scuri: lì il magenta è rimasto solo sui cristalli


def pulisci(im, tutto_cristallo=False):
    a = np.asarray(im.convert("RGBA")).copy()
    c = a[..., :3].astype(int)
    pieno = a[..., 3] > 0
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    scarto = np.minimum(r, b) - g
    magenta = pieno & (scarto > 40) & (scarto > 0.42 * np.maximum(r, b)) & (r > b * 0.85)
    # un cristallo ha accanto le sue facce chiare
    facce = pieno & ~magenta & (np.minimum(r, b) > 165)
    cristallo = magenta if tutto_cristallo else magenta & nd.binary_dilation(facce, iterations=5)
    luce = (0.5 * np.maximum(r, b) + 0.5 * g)[cristallo] / 255.0
    a[cristallo, :3] = np.clip(np.stack([luce * 1.12, luce * 0.72, luce * 1.75], -1) * 255, 0, 255).astype(np.uint8)
    resto = magenta & ~cristallo
    buoni = pieno & ~magenta
    if resto.any() and buoni.any():
        iy, ix = nd.distance_transform_edt(~buoni, return_distances=False, return_indices=True)
        a[resto, :3] = a[iy[resto], ix[resto], :3]
    return Image.fromarray(a, "RGBA"), int(cristallo.sum()), int(resto.sum())


if __name__ == "__main__":
    for f in sys.argv[1:] or [RADICE / p for p in FONDALI]:
        im, n, m = pulisci(Image.open(f), Path(f).stem in PRIMI_PIANI)
        im.save(f)
        print(f, "cristalli", n, "altrove", m)
