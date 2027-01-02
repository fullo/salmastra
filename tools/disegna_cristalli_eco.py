"""Disegna i cristalli che solo l'Eco frantuma (scripts/vaso.gd): un fascio di lame fredde e opache, con tre archi chiari incisi
che ricordano la sua onda. Uso: python3 tools/disegna_cristalli_eco.py. Uscite: assets/c_1_grotta/oggetti/muto.png, muto_grande.png."""
import math, random
from pathlib import Path
from PIL import Image
DOVE = Path(__file__).resolve().parent.parent / "assets/c_1_grotta/oggetti"
TONI = [(30, 30, 58), (46, 54, 92), (66, 84, 128), (96, 122, 164), (138, 166, 198), (190, 212, 228)]
BORDO = (16, 14, 32)
SEGNO = (240, 226, 255)


def lama(px, w, h, cx, base, alto, mezza, piega, r):
    """Una lama: due facce, chiara a sinistra e scura a destra, con la punta tagliata di sbieco."""
    for y in range(int(base - alto), base):
        t = (base - y) / alto  # 0 al piede, 1 in punta
        m = mezza * (1 if t < .8 else (1 - t) / .2) * (.86 + .14 * min(1, t * 3))
        c = cx + piega * t
        for x in range(max(0, int(c - m)), min(w, int(c + m) + 1)):
            d = (x - c) / max(m, 1)
            i = 4 if d < -.55 else 3 if d < .1 else 2 if d < .7 else 1
            if abs(d - .1) < .8 / max(m, 1): i = 5
            if int(y * .5 + x + piega) % 23 == 0: i = min(5, i + 1)
            if t < .12 and (x + y) % 2: i -= 1
            if r.random() < .03: i = max(0, i - 1)
            px[x, y] = TONI[max(0, i)] + (255,)


def contorna(im):
    w, h = im.size
    o, px = im.copy().load(), im.load()
    for y in range(h):
        for x in range(w):
            if o[x, y][3] and any(not (0 <= x + a < w and 0 <= y + b < h) or not o[x + a, y + b][3] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                px[x, y] = BORDO + (255,)


def cristallo(w, h, nome, lame, segno):
    r = random.Random(5)
    im = Image.new("RGBA", (w, h))
    for cx, alto, mezza, piega in lame:
        s = Image.new("RGBA", (w, h))
        lama(s.load(), w, h, cx * w, h, alto * h, mezza * w, piega * w, r)
        contorna(s)
        im.alpha_composite(s)
    px = im.load()
    sx, sy, passo = segno
    for k in range(1, 4):
        raggio = k * passo
        for g in range(-50, 51):
            a = math.radians(g)
            x, y = int(sx * w + raggio * math.cos(a)), int(sy * h + raggio * math.sin(a))
            if px[x, y][3]:
                px[x, y] = SEGNO + (255,)
    im.save(DOVE / nome)


cristallo(44, 50, "muto.png", [(.2, .6, .17, -.06), (.8, .66, .17, .06), (.5, 1, .25, 0)], (.34, .55, 4.5))
cristallo(76, 146, "muto_grande.png", [(.2, .92, .17, .02), (.82, .88, .17, -.02), (.34, .7, .16, -.08), (.68, .74, .17, .08), (.5, 1, .25, 0)], (.3, .52, 8))
