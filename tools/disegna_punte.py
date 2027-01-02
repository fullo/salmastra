#!/usr/bin/env python3
"""Punte di cristallo che feriscono (Il Geode): aghi fitti e sottili, rossi con la cima chiara.

I cristalli viola larghi sono decorazioni innocue: forma e colore devono distinguerli a colpo d'occhio
(Francesco, 2 gennaio 2027). La base di sassi resta quella della tavola ritagliata da ritaglia_c3.py.
  python3 tools/disegna_punte.py TAVOLA_punte.png CARTELLA_DI_USCITA
"""
import random
import sys
from pathlib import Path
from PIL import Image

L, A, SASSI = 116, 46, 9
BORDO, SCURO, MEDIO, CHIARO, CIMA = (52, 10, 24), (146, 22, 40), (222, 50, 46), (255, 126, 74), (255, 232, 184)


def ago(im, x, largo, alto, storto, piede):
    """Un ago: faccia chiara a sinistra, scura a destra, cima quasi bianca, contorno scuro."""
    px = im.load()
    for j in range(alto + 1):
        k = j / alto  # 0 al piede, 1 in cima
        y = piede - j
        cx = x + storto * k
        m = largo * 0.5 * (1.0 - k)
        a, b = round(cx - m), round(cx + m)
        for i in range(a - 1, b + 2):
            if not (0 <= i < L and 0 <= y < A):
                continue
            if i < a or i > b:
                c = BORDO
            elif k > 0.8:
                c = CIMA
            elif i <= a + (b - a) * 0.3:
                c = CHIARO
            elif i <= a + (b - a) * 0.6:
                c = MEDIO
            else:
                c = SCURO
            px[i, y] = (*c, 255)


def main(tavola, uscita):
    base = Image.open(tavola).convert("RGBA")
    sassi = base.crop((0, base.height - SASSI, L, base.height))
    im = Image.new("RGBA", (L, A), (0, 0, 0, 0))
    r = random.Random(7)
    piede = A - SASSI + 3
    for x in range(6, L - 4, 11):  # dietro, bassi
        ago(im, x + 5, 5, r.randint(13, 18), r.randint(-2, 2), piede)
    for n, x in enumerate(range(6, L - 4, 11)):  # davanti, alti e bassi alternati
        ago(im, x, 7, (34 if n % 2 else 25) + r.randint(-2, 3), r.randint(-3, 3), piede)
    im.alpha_composite(sassi, (0, A - SASSI))
    im.save(Path(uscita) / "punte.png")
    im.transpose(Image.Transpose.FLIP_TOP_BOTTOM).save(Path(uscita) / "punte_volta.png")


if __name__ == "__main__":
    main(*sys.argv[1:3])
