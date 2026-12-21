#!/usr/bin/env python3
"""Pixel art originale del livello 2 (il porto arenato e le saline a terrazze), disegnata da codice.

Crea in assets/porto/:
  - le strisce animate dei nemici nuovi (tessitore, geode) e dei pezzi della
    Scolopendra di Quarzo, più il carrello delle saline, la lanterna del molo e lo sfiato di salamoia;
  - animazioni.json con lo stesso formato di assets/mostri/animazioni.json;
  - porto.png, un piano di parallasse con gru, magazzini, scafi arenati e saline a terrazze,
    che si inserisce fra i fondali di Francesco (ripetibile in orizzontale).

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

def tessitore(posa, t=0):
    w, h = 40, 38
    a = tela(w, h)
    cx, cy = 20, 17
    # zampe: 4 per lato, ginocchio in alto
    for lato in (-1, 1):
        for i in range(4):
            base = (cx + lato * 5, cy + 1 + i * 2)
            ang = (-0.9 + i * 0.55)
            if posa == "cala":
                ang -= 0.5  # zampe aperte verso l'alto, come un paracadute
            elif posa == "morso":
                ang += 0.25
            ondula = math.sin(t * 1.7 + i) * 0.12
            ginocchio = (base[0] + lato * 8 * math.cos(ang + ondula), base[1] - 6 + 8 * math.sin(ang + ondula))
            piede = (ginocchio[0] + lato * 5, ginocchio[1] + 9 + (2 if posa == "morso" else 0))
            linea(a, [base, ginocchio, piede], BRUNO[2], 2)
            punto(a, ginocchio[0], ginocchio[1], BRUNO[0])
    # addome di sale con creste di cristallo
    ellissoide(a, cx, cy - 2, 9, 8, SALE, 0.05, 3)
    cristallo(a, cx - 3, cy - 7, 6, 2, -0.2)
    cristallo(a, cx + 3, cy - 8, 7, 2, 0.15)
    # testa con quattro occhi accesi
    ellissoide(a, cx, cy + 6, 6, 4.5, ROCCIA, 0.0, 4)
    for ox, oy in ((-3, 5), (-1, 4), (1, 4), (3, 5)):
        punto(a, cx + ox, cy + oy, FUOCO[1])
    punto(a, cx - 1, cy + 4, FUOCO[0])
    punto(a, cx + 1, cy + 4, FUOCO[0])
    # cheliceri
    apre = 2 if posa == "morso" and t % 2 == 1 else 0
    linea(a, [(cx - 2, cy + 9), (cx - 3 - apre, cy + 12)], CRISTALLO[1], 2)
    linea(a, [(cx + 2, cy + 9), (cx + 3 + apre, cy + 12)], CRISTALLO[1], 2)
    contorna(a)
    return a


# --- Geode: un sasso che si apre e spara cristalli ----------------------------------

def geode(apertura, bagliore=0.0):
    w, h = 44, 40
    a = tela(w, h)
    cx, base = 22, 39
    taglio = base - 9
    # conca inferiore, fissa
    ellissoide(a, cx, taglio, 17, 9, ROCCIA, 0.08, 6, solo_sotto=taglio)
    # interno: cristalli che brillano (si vedono quando il guscio si alza)
    if apertura > 0:
        ellissoide(a, cx, taglio, 14, 3, [(40, 22, 40)] * 4, 0.0, 5)
        chiari = CRISTALLO if bagliore < 0.5 else [(255, 244, 255), CRISTALLO[0], CRISTALLO[1], CRISTALLO[2]]
        for dx, alto in ((-9, 6), (-4, 10), (1, 12), (6, 9), (10, 6)):
            cristallo(a, cx + dx, taglio + 2, alto * min(1.0, apertura + 0.15), 2.5, dx * 0.03, chiari)
    # guscio superiore: si solleva ruotando sul cardine di destra
    guscio = tela(w, h)
    ellissoide(guscio, cx, taglio, 17, 12, ROCCIA, 0.1, 7, solo_sopra=taglio - 1)
    for x in range(cx - 14, cx + 15, 3):
        lung = 2 + (x * 7) % 4
        y0 = taglio - 11 + abs(x - cx) // 2
        for y in range(y0, y0 + lung):
            if guscio[y, x, 3]:
                guscio[y, x] = (*SALE[0 if y % 2 else 1], 255)
    if apertura > 0:
        img = Image.fromarray(guscio, "RGBA").rotate(-apertura * 40, resample=Image.NEAREST, center=(cx + 17, taglio))
        guscio = sposta(np.array(img), 2, -int(apertura * 4))
    m = guscio[:, :, 3] > 0
    a[m] = guscio[m]
    contorna(a)
    return a


# --- Scolopendra di Quarzo: testa, segmenti, coda ------------------------------------

def scolo_testa(aperta, abbagliata=False):
    w, h = 50, 40
    a = tela(w, h)
    cx, cy = 28, 20
    # mandibole (davanti, a sinistra)
    ap = 7 if aperta else 1
    for lato in (-1, 1):
        punte = [(cx - 8, cy + lato * 4), (cx - 18, cy + lato * (5 + ap)), (cx - 24, cy + lato * (2 + ap * 0.6)),
                 (cx - 20, cy + lato * (1 + ap * 0.3)), (cx - 12, cy + lato * 1)]
        poligono(a, punte, CRISTALLO[2])
        linea(a, [(cx - 10, cy + lato * 3), (cx - 21, cy + lato * (3 + ap * 0.7))], CRISTALLO[0])
    # bocca accesa quando è aperta
    if aperta:
        ellissoide(a, cx - 9, cy, 5, 4, FUOCO, 0.0, 8)
    # placca della testa
    ellissoide(a, cx + 2, cy, 13, 11, SALE, 0.05, 9)
    # cresta di cristallo e antenne
    cristallo(a, cx + 4, cy - 8, 8, 3, 0.25)
    cristallo(a, cx + 9, cy - 6, 6, 2, 0.4)
    linea(a, [(cx - 3, cy - 9), (cx - 10, cy - 17), (cx - 16, cy - 18)], BRUNO[2], 1)
    linea(a, [(cx - 1, cy + 9), (cx - 8, cy + 16), (cx - 14, cy + 18)], BRUNO[2], 1)
    # occhi
    colore = (255, 255, 230) if abbagliata else FUOCO[1]
    for oy in (-4, 4):
        ellissoide(a, cx - 4, cy + oy, 2.2, 2.0, [colore, colore, FUOCO[2], FUOCO[3]], 0.0, 10)
    contorna(a)
    return a


def scolo_segmento(passo, spaccato=False):
    w, h = 36, 34
    a = tela(w, h)
    cx, cy = 18, 17
    # zampe: due paia, si muovono a onda
    for i, dx in enumerate((-6, 6)):
        for lato in (-1, 1):
            fase = math.sin(passo * math.pi + i * math.pi + (0 if lato < 0 else math.pi * 0.5))
            g = (cx + dx + fase * 3, cy + lato * 13)
            p = (cx + dx + fase * 5 - 3, cy + lato * 17)
            linea(a, [(cx + dx, cy + lato * 7), g, p], BRUNO[1], 2)
            punto(a, p[0], p[1], BRUNO[3])
    ellissoide(a, cx, cy, 13, 11, SALE, 0.06, 11 + passo)
    # cresta di cristallo
    if not spaccato:
        cristallo(a, cx - 1, cy - 7, 9, 3, -0.15)
        cristallo(a, cx + 5, cy - 6, 6, 2, 0.2)
    else:
        linea(a, [(cx - 6, cy - 6), (cx - 1, cy), (cx - 4, cy + 5), (cx + 2, cy + 9)], CONTORNO, 1)
    # bordo della placca
    linea(a, [(cx - 12, cy + 3), (cx + 12, cy + 3)], SALE[3], 1)
    contorna(a)
    return a


def scolo_coda():
    w, h = 36, 30
    a = tela(w, h)
    cx, cy = 14, 15
    ellissoide(a, cx, cy, 10, 8, SALE, 0.06, 12)
    # pungiglione di cristallo verso destra
    poligono(a, [(cx + 6, cy - 4), (cx + 20, cy - 1), (cx + 22, cy + 1), (cx + 6, cy + 4)], CRISTALLO[1])
    linea(a, [(cx + 7, cy - 2), (cx + 20, cy)], CRISTALLO[0])
    for lato in (-1, 1):
        linea(a, [(cx - 4, cy + lato * 6), (cx - 7, cy + lato * 12)], BRUNO[1], 2)
    contorna(a)
    return a


# --- Oggetti della cava ----------------------------------------------------------------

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

    t = [tessitore("appeso", i) for i in range(4)]
    specie("tessitore", "center", {
        "appeso": (t, 4, True),
        "cala": ([tessitore("cala", 0), tessitore("cala", 1)], 8, True),
        "morso": ([tessitore("morso", i) for i in range(4)], 10, False),
        "colpito": ([tinta(t[0], (255, 255, 255), 0.6), t[0]], 12, False),
        "distruzione": ([frantuma(t[0], k, 1) for k in range(1, 5)], 12, False),
    })
    g_chiuso = geode(0.0)
    specie("geode", "bottom-center", {
        "chiusa": ([g_chiuso], 1, True),
        "apertura": ([geode(0.35), geode(0.7), geode(1.0)], 10, False),
        "aperta": ([geode(1.0, 0.0), geode(1.0, 1.0)], 8, True),
        "chiusura": ([geode(0.7), geode(0.35), g_chiuso], 12, False),
        "parata": ([tinta(g_chiuso, (255, 255, 255), 0.35), g_chiuso], 14, False),
        "colpito": ([tinta(geode(1.0), (255, 255, 255), 0.6), geode(1.0)], 14, False),
        "distruzione": ([frantuma(geode(1.0, 1.0), k, 2) for k in range(1, 5)], 12, False),
    })
    specie("scolopendra", "center", {
        "testa": ([scolo_testa(False)], 1, True),
        "testa_aperta": ([scolo_testa(True)], 1, True),
        "testa_abbagliata": ([scolo_testa(True, True)], 1, True),
        "segmento": ([scolo_segmento(i / 4.0) for i in range(4)], 10, True),
        "segmento_rotto": ([scolo_segmento(0, True)], 1, True),
        "coda": ([scolo_coda()], 1, True),
        "scoppio": ([frantuma(scolo_segmento(0), k, 3) for k in range(1, 5)], 14, False),
    })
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
    with open(os.path.join(CARTELLA, "animazioni.json"), "w") as f:
        json.dump(man, f, indent=1, ensure_ascii=False)


# --- Fondali a piani di parallasse --------------------------------------------------------

def rumore_1d(n, scale, seme):
    rng = np.random.default_rng(seme)
    out = np.zeros(n)
    for s, amp in scale:
        k = max(2, n // s)
        v = rng.uniform(-1, 1, k)
        v = np.append(v, v[0])  # ripetibile
        x = np.linspace(0, k, n, endpoint=False)
        i = x.astype(int)
        f = x - i
        f = f * f * (3 - 2 * f)
        out += amp * (v[i] * (1 - f) + v[i + 1] * f)
    return out


def quantizza(img, tavolozza):
    pal = np.array(tavolozza, dtype=np.int32)
    flat = img[:, :, :3].reshape(-1, 3).astype(np.int32)
    d = ((flat[:, None, :] - pal[None, :, :]) ** 2).sum(-1)
    q = pal[d.argmin(1)].reshape(img.shape[0], img.shape[1], 3)
    out = img.copy()
    out[:, :, :3] = q.astype(np.uint8)
    return out


def fondali():
    """Piano del porto: saline a terrazze sui colli, magazzini, gru e scafi arenati, in controluce."""
    W, H = 960, 240
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rng = random.Random(5)
    lontano = (120, 70, 96, 255)
    lontano_c = (150, 96, 118, 255)
    vicino = (92, 50, 74, 255)
    vicino_c = (126, 76, 96, 255)
    vasca = (214, 176, 184, 255)
    vasca_s = (176, 132, 148, 255)
    # colline con le saline a terrazze: il profilo delle colline è fatto a gradoni,
    # e sul piano di ogni gradone ci sono le vasche (chiare se piene di sale, rosate se secche)
    profilo = 70 + rumore_1d(W, [(320, 46), (120, 16), (40, 4)], 17)
    gradone = 9
    cime = (H - 40 - np.maximum(profilo, 0)) // gradone * gradone
    a = np.array(img)
    for x in range(W):
        y0 = int(cime[x])
        a[y0:, x] = lontano
        a[y0, x] = lontano_c
    # vasche sui piani dei gradoni: in ogni gradone, una fila di rettangoli chiari
    for y in range(int(cime.min()), H - 40, gradone):
        x = 0
        while x < W:
            if cime[x] <= y:
                lw = rng.randint(10, 22)
                fine = min(x + lw, W)
                ok = all(cime[xx] <= y for xx in range(x, fine))
                if ok and y + 5 < H:
                    col = vasca if rng.random() < 0.55 else vasca_s
                    a[y + 2:y + 5, x + 1:fine - 1] = col
                    a[y + 2, x + 1:fine - 1] = (236, 214, 220, 255) if col == vasca else vasca
                x = fine + 2
            else:
                x += 1
    img = Image.fromarray(a, "RGBA")
    d = ImageDraw.Draw(img)
    # pompe a mulino abbandonate sui crinali
    for k in range(4):
        x = k * 240 + rng.randint(30, 200)
        y = int(cime[x])
        d.line([(x, y), (x, y - 26)], fill=lontano, width=2)
        for ang in (0.3, 1.9, 3.5, 5.1):
            d.line([(x, y - 26), (x + math.cos(ang) * 11, y - 26 + math.sin(ang) * 11)], fill=lontano, width=1)
    # magazzini del sale con i tetti a capanna
    for k in range(5):
        x = k * 192 + rng.randint(10, 60)
        lw = rng.randint(40, 70)
        alto = rng.randint(34, 50)
        y = H - 40 - alto
        d.rectangle([x, y, x + lw, H], fill=vicino)
        d.polygon([(x - 4, y), (x + lw // 2, y - 16), (x + lw + 4, y)], fill=vicino_c)
        for fx in range(x + 6, x + lw - 6, 12):
            d.rectangle([fx, y + 10, fx + 5, y + 17], fill=(60, 30, 50, 255))
    # gru del porto: torre a traliccio e braccio
    for k in range(3):
        x = k * 320 + 60 + rng.randint(0, 80)
        base = H - 40
        cima = base - 150
        for lato in (-6, 6):
            d.line([(x + lato, base), (x + lato * 0.5, cima)], fill=vicino, width=3)
        for yy in range(cima + 8, base, 14):
            d.line([(x - 6, yy), (x + 6, yy + 12)], fill=vicino, width=1)
            d.line([(x + 6, yy), (x - 6, yy + 12)], fill=vicino, width=1)
        verso = 1 if k % 2 == 0 else -1
        d.line([(x, cima), (x + verso * 110, cima + 18)], fill=vicino, width=4)
        d.line([(x, cima - 18), (x + verso * 110, cima + 18)], fill=vicino, width=1)
        d.line([(x, cima - 18), (x - verso * 30, cima + 6)], fill=vicino, width=1)
        d.rectangle([x - verso * 34 - 6, cima + 2, x - verso * 34 + 6, cima + 14], fill=vicino)
        gx = x + verso * 90
        d.line([(gx, cima + 15), (gx, cima + 70)], fill=vicino, width=1)
        d.rectangle([gx - 10, cima + 70, gx + 10, cima + 82], fill=vicino_c)
    # scafi arenati inclinati
    for k in range(2):
        x = k * 480 + 250
        y = H - 30
        d.polygon([(x - 90, y - 30), (x + 80, y - 44), (x + 100, y - 20), (x + 70, y + 10), (x - 70, y + 10)], fill=vicino)
        d.line([(x - 90, y - 30), (x + 80, y - 44)], fill=vicino_c, width=2)
        d.line([(x - 10, y - 38), (x - 22, y - 110)], fill=vicino, width=3)
        d.line([(x - 40, y - 90), (x + 4, y - 96)], fill=vicino, width=2)
    # banchina in basso
    d.rectangle([0, H - 40, W, H], fill=vicino)
    d.line([(0, H - 40), (W, H - 40)], fill=vicino_c, width=2)
    for x in range(0, W, 48):
        d.rectangle([x + 20, H - 48, x + 26, H - 40], fill=vicino)  # bitte d'ormeggio
    img.save(os.path.join(CARTELLA, "porto.png"))

if __name__ == "__main__":
    os.makedirs(CARTELLA, exist_ok=True)
    creature()
    fondali()
    print("fatto:", CARTELLA)
