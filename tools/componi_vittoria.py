#!/usr/bin/env python3
"""La vittoria di Nives, dalle sue pose: si carica sulle gambe, alza il fucile al cielo e resta così col mantello mosso
dal vento.

Scrive assets/nives/vittoria.png e la voce "vittoria" di animazioni.json: 3 pose di slancio, poi 6 pose che si ripetono.
Usa le strisce già ridotte (atterraggio, mira), quindi va lanciato dopo ritaglia_pose.py e componi_pose.py.
"""
import json

import numpy as np
from PIL import Image

from scipy import ndimage as nd

import ritaglia_sprite as rs

OUT = rs.OUT
LARGA, ALTA = 96, 74
VENTO = [0, 2, 4, 6, 8, 10]  # le pose di corsa da cui viene il mantello
SPALLA = (-4, -7)  # dove si attacca, rispetto alla corsa


def posa(info, nome, i):
    d = info[nome]
    im = Image.open(f"{OUT}/{nome}.png").convert("RGBA")
    return im.crop((i * d["larghezza"], 0, (i + 1) * d["larghezza"], d["altezza"]))


def quadro(im, dx=0, dy=0):
    q = Image.new("RGBA", (LARGA, ALTA))
    q.alpha_composite(im, ((LARGA - im.width) // 2 + dx, ALTA - im.height + dy))
    return np.array(q)


def mantello_in_corsa(info, i):
    """Il mantello di una posa di corsa: ciò che sta dietro la schiena, senza braccio né gambe."""
    a = np.array(posa(info, "corsa", i))
    yy, xx = np.mgrid[:a.shape[0], :a.shape[1]]
    a[~((xx < 31) & (yy > 17) & (yy < 43) & (xx < 20 + (yy - 17) * 0.9))] = 0
    lab, n = nd.label(a[..., 3] > 0)
    if n:  # solo il pezzo grande
        a[lab != 1 + np.argmax(nd.sum(a[..., 3] > 0, lab, range(1, n + 1)))] = 0
    return Image.fromarray(a)


def senza_mantello(a):
    """La posa col fucile alto, senza il lembo che pende: al suo posto va quello mosso dal vento."""
    r, g, b = (a[..., i].astype(int) for i in range(3))
    yy, xx = np.mgrid[:a.shape[0], :a.shape[1]]
    zona = (yy > 40) & (yy < 66) & (xx < 30 - np.clip((yy - 55) * 0.2, 0, 3))
    b2 = a.copy()
    b2[zona & (r - b < 112)] = 0
    lab, n = nd.label(b2[..., 3] > 0)
    b2[lab != 1 + np.argmax(nd.sum(b2[..., 3] > 0, lab, range(1, n + 1)))] = 0
    return b2


def vittoria():
    info = json.load(open(f"{OUT}/animazioni.json"))
    pose = [quadro(posa(info, "atterraggio", 1)), quadro(posa(info, "atterraggio", 2)), quadro(posa(info, "mira", 1))]
    alto = quadro(posa(info, "mira", 2))
    corpo = Image.fromarray(senza_mantello(alto))
    for i in VENTO:
        q = Image.fromarray(quadro(mantello_in_corsa(info, i), *SPALLA))
        q.alpha_composite(corpo)
        pose.append(np.array(q))
    Image.fromarray(np.concatenate(pose, axis=1)).save(f"{OUT}/vittoria.png", optimize=True)
    info["vittoria"] = {"fotogrammi": len(pose), "larghezza": LARGA, "altezza": ALTA, "fps": 9, "ciclo": False, "sfera": False}
    json.dump(info, open(f"{OUT}/animazioni.json", "w"), indent=1, ensure_ascii=False)


if __name__ == "__main__":
    vittoria()
