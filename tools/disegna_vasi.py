"""Disegna i vasi che solo la Valanga rompe (scripts/vaso.gd): terracotta, orlo incrostato di sale, una palla che rotola
dipinta sulla pancia. Uso: python3 tools/disegna_vasi.py. Uscite: assets/b_1_montagna/oggetti/vaso.png, vaso_grande.png."""
import math, random
from pathlib import Path
from PIL import Image
DOVE = Path(__file__).resolve().parent.parent / "assets/b_1_montagna/oggetti"
TONI = [(58, 27, 32), (96, 44, 40), (138, 68, 50), (176, 96, 62), (206, 130, 84), (232, 172, 118)]
SALE = [(150, 142, 160), (196, 190, 204), (236, 232, 238)]
BORDO = (34, 16, 26)


def profilo(t):  # mezza larghezza (0-1) dall'orlo (0) al piede (1)
    punti = [(0, .62), (.05, .66), (.09, .5), (.16, .46), (.24, .66), (.38, .94), (.5, 1), (.64, .93), (.82, .66), (.94, .5), (.96, .56), (1, .56)]
    for (a, va), (b, vb) in zip(punti, punti[1:]):
        if t <= b:
            k = (t - a) / (b - a)
            return va + (vb - va) * (k * k * (3 - 2 * k))
    return punti[-1][1]


def vaso(w, h, nome):
    r = random.Random(7)
    im = Image.new("RGBA", (w, h))
    px = im.load()
    mezzo = (w - 1) / 2
    for y in range(h):
        t = y / (h - 1)
        m = profilo(t) * mezzo
        for x in range(w):
            d = (x - mezzo) / max(m, 1)
            if abs(x - mezzo) > m:
                continue
            luce = .62 - .55 * d - .5 * max(0, d) ** 2 - .22 * (t - .4) + r.uniform(-.05, .05)
            if (x + y) % 2: luce += .05
            i = max(0, min(5, int(luce * 6)))
            c = TONI[i]
            fascia = abs(t - .3) < .018 or abs(t - .7) < .018
            if fascia or abs(t - .5) < .018 and False:
                c = TONI[max(0, i - 2)]
            if t < .085 + .03 * math.sin(x * .9) + .02 * math.sin(x * 2.3):
                c = SALE[max(0, min(2, int(luce * 3.4)))]
            px[x, y] = c + (255,)
    # il segno: un pendio e la palla che scende
    cx, cy, s = mezzo, h * .5, w * .24
    chiaro = TONI[5]
    for k in range(int(-s * 1.2), int(s * 1.2) + 1):
        y = int(cy + s * .55 + k * .42)
        for g in range(2): px[int(cx + k), y + g] = chiaro + (255,)
    for y in range(h):
        for x in range(w):
            if px[x, y][3] and (x - cx + s * .1) ** 2 + (y - cy + s * .25) ** 2 <= (s * .42) ** 2:
                px[x, y] = SALE[2 if x < cx else 1] + (255,)
    ori = im.copy().load()
    for y in range(h):
        for x in range(w):
            if ori[x, y][3] and any(not (0 <= x + a < w and 0 <= y + b < h) or not ori[x + a, y + b][3] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                px[x, y] = BORDO + (255,)
    im.save(DOVE / nome)


vaso(40, 50, "vaso.png")
vaso(74, 146, "vaso_grande.png")
