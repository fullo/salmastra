#!/usr/bin/env python3
"""Ricolora di rosso le punte de Il Geode, che feriscono: i cristalli viola con la stessa forma sono innocui
(Francesco, 2 gennaio 2027). Disegno e chiaroscuro restano quelli originali, i sassi non cambiano.
Si lancia una volta sola, dopo ritaglia_c3.py.
  python3 tools/ricolora_punte.py punte.png punte_volta.png
"""
import colorsys
import sys
from PIL import Image

for nome in sys.argv[1:]:
    im = Image.open(nome).convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if a and 0.6 < h < 0.95 and s > 0.14:  # viola: i sassi sono grigi
                # dal rosso cupo delle ombre al corallo delle luci
                h = 0.975 + 0.05 * v
                s = min(1.0, s * 1.25 + 0.12)
                px[x, y] = (*(round(c * 255) for c in colorsys.hsv_to_rgb(h % 1.0, s, v)), a)
    im.save(nome)
