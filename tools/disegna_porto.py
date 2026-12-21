#!/usr/bin/env python3
"""Pixel art originale del livello 2 (il porto arenato e le saline a terrazze), disegnata da codice.

Crea in assets/porto/oggetti le strisce del carrello delle saline, della lanterna del molo e
dello sfiato di salamoia, e le loro voci in animazioni.json (stesso formato di
assets/mostri/animazioni.json). Nemici, boss e fondali vengono dalle tavole di Francesco:
li prepara tools/ritaglia_porto.py.

Lo stile segue le tavole del livello 1: contorno scuro prugna, sale lilla chiaro,
cristalli viola, zampe e legno bruni, ombreggiatura a 4 toni con luce dall'alto a sinistra.
Uso: python3 tools/disegna_porto.py
"""
import json
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

RADICE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
CARTELLA = os.path.join(RADICE, "assets", "porto")

CONTORNO = (40, 22, 34, 255)
SALE = [(240, 230, 236), (206, 192, 208), (160, 144, 168), (108, 94, 122)]
CRISTALLO = [(232, 206, 255), (178, 126, 236), (124, 74, 186), (72, 40, 112)]
BRUNO = [(214, 160, 100), (168, 110, 64), (118, 74, 46), (74, 46, 34)]
ROCCIA = [(176, 150, 146), (132, 108, 112), (94, 74, 84), (60, 44, 56)]
VERDERAME = [(132, 190, 168), (88, 140, 124), (58, 96, 90), (36, 60, 60)]
FUOCO = [(255, 240, 190), (255, 190, 90), (230, 120, 50), (150, 60, 40)]
LUCE = (-0.55, -0.7, 0.45)


def tela(w, h):
    return np.zeros((h, w, 4), dtype=np.uint8)


def _tono(tavolozza, k):
    """k da 0 (luce) a 1 (ombra) -> uno dei 4 toni."""
    i = int(np.clip(k * 4.0, 0, 3.999))
    return tavolozza[i]


def ellissoide(a, cx, cy, rx, ry, tav, ruvido=0.0, seme=0, solo_sopra=None, solo_sotto=None):
    """Ellisse ombreggiata come una cupola. solo_sopra: taglia sotto quella y."""
    rng = random.Random(seme)
    h, w = a.shape[:2]
    lx, ly, lz = LUCE
    n = math.sqrt(lx * lx + ly * ly + lz * lz)
    lx, ly, lz = lx / n, ly / n, lz / n
    for y in range(max(0, int(cy - ry - 1)), min(h, int(cy + ry + 2))):
        for x in range(max(0, int(cx - rx - 1)), min(w, int(cx + rx + 2))):
            dx = (x + 0.5 - cx) / rx
            dy = (y + 0.5 - cy) / ry
            d = dx * dx + dy * dy
            if d > 1.0:
                continue
            if solo_sopra is not None and y > solo_sopra:
                continue
            if solo_sotto is not None and y < solo_sotto:
                continue
            nz = math.sqrt(max(0.0, 1.0 - d))
            lum = dx * lx + dy * ly + nz * lz
            k = 1.0 - (lum * 0.5 + 0.5) * 1.15 + 0.12
            if ruvido:
                k += rng.uniform(-ruvido, ruvido)
            a[y, x] = (*_tono(tav, k), 255)


def poligono(a, punti, colore):
    img = Image.fromarray(a, "RGBA")
    d = ImageDraw.Draw(img)
    d.polygon([tuple(p) for p in punti], fill=tuple(colore) + ((255,) if len(colore) == 3 else ()))
    a[:] = np.array(img)


def linea(a, punti, colore, spessore=1):
    img = Image.fromarray(a, "RGBA")
    d = ImageDraw.Draw(img)
    d.line([tuple(p) for p in punti], fill=tuple(colore) + ((255,) if len(colore) == 3 else ()), width=spessore)
    a[:] = np.array(img)


def punto(a, x, y, colore):
    h, w = a.shape[:2]
    if 0 <= x < w and 0 <= y < h:
        a[int(y), int(x)] = (*colore[:3], 255)


def cristallo(a, bx, by, alto, largo, inclina=0.0, tav=CRISTALLO):
    """Cristallo a punta con due facce (chiara a sinistra, scura a destra)."""
    cima = (bx + inclina * alto, by - alto)
    sx = (bx - largo, by)
    dx = (bx + largo, by)
    mx = (bx + inclina * alto * 0.75, by - alto * 0.72)
    poligono(a, [sx, (sx[0] + inclina * alto * 0.7, by - alto * 0.7), cima, mx, (bx, by)], tav[1])
    poligono(a, [(bx, by), mx, cima, (dx[0] + inclina * alto * 0.7, by - alto * 0.7), dx], tav[2])
    linea(a, [(bx - largo * 0.5 + inclina * alto * 0.3, by - alto * 0.3), (cima[0] - 0.5, cima[1] + 2)], tav[0])


def contorna(a, colore=CONTORNO):
    """Contorno di 1 pixel intorno a tutto ciò che è disegnato."""
    pieno = a[:, :, 3] > 0
    bordo = np.zeros_like(pieno)
    bordo[1:, :] |= pieno[:-1, :]
    bordo[:-1, :] |= pieno[1:, :]
    bordo[:, 1:] |= pieno[:, :-1]
    bordo[:, :-1] |= pieno[:, 1:]
    bordo &= ~pieno
    a[bordo] = colore
    return a


def tinta(a, colore, quanto):
    b = a.copy()
    m = b[:, :, 3] > 0
    for c in range(3):
        b[:, :, c][m] = np.clip(b[:, :, c][m] * (1 - quanto) + colore[c] * quanto, 0, 255).astype(np.uint8)
    return b


def specchia(a):
    return a[:, ::-1].copy()


def sposta(a, dx, dy):
    b = np.zeros_like(a)
    h, w = a.shape[:2]
    xs0, xs1 = max(0, -dx), min(w, w - dx)
    ys0, ys1 = max(0, -dy), min(h, h - dy)
    b[ys0 + dy:ys1 + dy, xs0 + dx:xs1 + dx] = a[ys0:ys1, xs0:xs1]
    return b


def frantuma(a, passo, seme):
    """Il disegno si spezza in schegge che volano via e sbiadiscono."""
    rng = random.Random(seme)
    h, w = a.shape[:2]
    b = np.zeros_like(a)
    pezzo = 6
    for y0 in range(0, h, pezzo):
        for x0 in range(0, w, pezzo):
            blocco = a[y0:y0 + pezzo, x0:x0 + pezzo]
            if blocco[:, :, 3].max() == 0:
                continue
            ang = math.atan2(y0 - h / 2, x0 - w / 2) + rng.uniform(-0.5, 0.5)
            vel = rng.uniform(2.0, 4.0) * passo
            nx = int(x0 + math.cos(ang) * vel)
            ny = int(y0 + math.sin(ang) * vel + passo * passo * 0.6)
            for yy in range(blocco.shape[0]):
                for xx in range(blocco.shape[1]):
                    if blocco[yy, xx, 3] and 0 <= ny + yy < h and 0 <= nx + xx < w:
                        if rng.random() < 1.0 - passo * 0.22:
                            b[ny + yy, nx + xx] = blocco[yy, xx]
    return b


def lampo(w, h, raggio, colore=(255, 236, 200)):
    a = tela(w, h)
    for y in range(h):
        for x in range(w):
            d = math.hypot(x + 0.5 - w / 2, y + 0.5 - h / 2)
            if d < raggio:
                a[y, x] = (*colore, 255 if d < raggio * 0.6 else 150)
    return a


# --- Tessitore: ragno di sale appeso a un filo --------------------------------------

def carrello():
    w, h = 64, 34
    a = tela(w, h)
    # cassone di legno con angoli di ferro verderame
    poligono(a, [(4, 6), (60, 6), (56, 26), (8, 26)], BRUNO[2])
    for y in (9, 15, 21):
        linea(a, [(6, y), (58, y)], BRUNO[1])
    linea(a, [(5, 6), (59, 6)], BRUNO[0], 2)
    for x0 in (4, 54):
        poligono(a, [(x0, 5), (x0 + 6, 5), (x0 + 5 - (0 if x0 < 30 else 1), 26), (x0 + 3, 26)], VERDERAME[1])
        punto(a, x0 + 3, 9, VERDERAME[0])
        punto(a, x0 + 3, 20, VERDERAME[0])
    # qualche sasso di sale dentro
    for x, r in ((16, 5), (26, 6), (38, 5), (47, 4)):
        ellissoide(a, x, 6, r, 3.5, SALE, 0.05, x, solo_sopra=6)
    # ruote
    for x in (16, 48):
        ellissoide(a, x, 28, 5, 5, ROCCIA, 0.0, x)
        punto(a, x, 28, VERDERAME[0])
    contorna(a)
    return a


def lanterna_molo(accesa):
    """Lanterna di segnalazione del molo: palo di ferro, gabbia e lente di cristallo."""
    w, h = 26, 52
    a = tela(w, h)
    linea(a, [(13, 51), (13, 18)], VERDERAME[2], 4)
    linea(a, [(12, 51), (12, 18)], VERDERAME[1], 1)
    poligono(a, [(6, 51), (20, 51), (17, 46), (9, 46)], VERDERAME[2])
    # lente
    tav = [(255, 248, 220), (255, 214, 120), (240, 150, 60), (170, 80, 40)] if accesa else [(150, 138, 168), (112, 100, 130), (80, 70, 98), (52, 44, 66)]
    ellissoide(a, 13, 11, 7, 8, tav, 0.0, 1)
    # gabbia e cappello
    for x in (7, 13, 19):
        linea(a, [(x, 3), (x, 19)], VERDERAME[3], 1)
    poligono(a, [(4, 4), (22, 4), (17, 0), (9, 0)], VERDERAME[1])
    linea(a, [(5, 19), (21, 19)], VERDERAME[2], 2)
    contorna(a)
    return a


def soffione(fase):
    w, h = 40, 16
    a = tela(w, h)
    ellissoide(a, 20, 14, 18, 7, ROCCIA, 0.05, 2, solo_sopra=15)
    ellissoide(a, 20, 12, 9, 3, [(40, 26, 34)] * 4, 0.0, 3)
    # crosta di sale intorno alla bocca; si gonfia prima del getto
    for i in range(7):
        x = 9 + i * 3.6
        y = 10 - (1 + (i % 2)) - fase
        ellissoide(a, x, y + 2, 2.2, 1.6, SALE, 0.0, i)
    contorna(a)
    return a


# --- Strisce e manifesto --------------------------------------------------------------

def striscia(nome, cartella, fotogrammi):
    w = max(f.shape[1] for f in fotogrammi)
    h = max(f.shape[0] for f in fotogrammi)
    s = np.zeros((h, w * len(fotogrammi), 4), dtype=np.uint8)
    for i, f in enumerate(fotogrammi):
        s[h - f.shape[0]:, i * w + (w - f.shape[1]) // 2:i * w + (w - f.shape[1]) // 2 + f.shape[1]] = f
    os.makedirs(os.path.join(CARTELLA, cartella), exist_ok=True)
    Image.fromarray(s, "RGBA").save(os.path.join(CARTELLA, cartella, nome + ".png"))
    return w, h


def creature():
    man = {}

    def specie(nome, pivot, anims):
        d = {"pivot": pivot, "animations": {}}
        for anim, (frames, fps, loop) in anims.items():
            w, h = striscia(anim, nome, frames)
            d["frame_w"], d["frame_h"] = w, h
            d["animations"][anim] = {"file": "%s/%s.png" % (nome, anim), "frames": len(frames), "fps": fps, "loop": loop}
        man[nome] = d

    specie("oggetti", "bottom-center", {
        "carrello": ([carrello()], 1, True),
        "lanterna_spenta": ([lanterna_molo(False)], 1, True),
        "lanterna_accesa": ([lanterna_molo(True)], 1, True),
        "soffione": ([soffione(0), soffione(1), soffione(2)], 8, False),
    })
    # i pezzi degli oggetti hanno misure diverse: ognuno ha la sua
    for anim in ("carrello", "lanterna_spenta", "lanterna_accesa", "soffione"):
        im = Image.open(os.path.join(CARTELLA, "oggetti", anim + ".png"))
        man["oggetti"]["animations"][anim]["frame_w"] = im.width // man["oggetti"]["animations"][anim]["frames"]
        man["oggetti"]["animations"][anim]["frame_h"] = im.height
    # le creature vengono dalle tavole di Francesco (tools/ritaglia_porto.py): le loro voci restano
    percorso = os.path.join(CARTELLA, "animazioni.json")
    tutto = json.load(open(percorso)) if os.path.exists(percorso) else {}
    tutto.update(man)
    with open(percorso, "w") as f:
        json.dump(tutto, f, indent=1, ensure_ascii=False)


if __name__ == "__main__":
    os.makedirs(CARTELLA, exist_ok=True)
    creature()
    print("fatto:", CARTELLA)
