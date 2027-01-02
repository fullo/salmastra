#!/usr/bin/env python3
"""Grafica originale del livello 3 (La flotta nella tempesta), in pixel art disegnata da codice.

Crea in assets/a_3_tempesta/mostri/:
  velaio/, razza/, medusa/, fanale/  strisce di fotogrammi rivolte a sinistra
  manta/                             pezzi della Manta della tempesta (animata a pezzi in Godot)
  animazioni.json                    stesso formato di assets/a_1_salina/mostri/animazioni.json
e in assets/a_3_tempesta/fondali/:
  cielo.png, flotta_lontana.png, flotta.png   piani di parallasse della bufera

Le forme sono maschere disegnate a 1x; ogni pezzo riceve luce dall'alto a sinistra, ombra in basso a
destra, un po' di retinatura e il contorno scuro, come le tavole del livello 1.
    python3 tools/genera_grafica_livello3.py
"""
import json
import math
import os

import numpy as np
from PIL import Image, ImageDraw

RADICE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
MOSTRI = os.path.join(RADICE, "assets", "a_3_tempesta", "mostri")
FONDALI = os.path.join(RADICE, "assets", "a_3_tempesta", "fondali")

CONTORNO = (42, 24, 30)
# tavolozze: (chiaro, medio, scuro)
SALE = ((236, 226, 218), (204, 190, 184), (150, 132, 132))
SABBIA = ((240, 206, 150), (206, 160, 108), (150, 104, 74))
VELA = ((232, 214, 182), (196, 170, 136), (140, 112, 92))
RUGGINE = ((196, 120, 76), (150, 82, 54), (100, 52, 40))
VERDERAME = ((140, 186, 160), (102, 146, 126), (66, 98, 88))
VIOLA = ((210, 170, 255), (150, 96, 214), (96, 56, 150))
LEGNO = ((150, 106, 76), (108, 74, 54), (72, 48, 38))
LUCE = ((255, 248, 200), (255, 214, 120), (236, 150, 60))
MANTA = ((222, 178, 128), (178, 132, 92), (120, 84, 64))


# --- Strumenti -------------------------------------------------------------------

def maschera(w, h, disegna):
    im = Image.new("L", (w, h), 0)
    disegna(ImageDraw.Draw(im))
    return np.array(im) > 127


def sposta(m, dx, dy):
    r = np.zeros_like(m)
    h, w = m.shape
    xs0, xs1 = max(0, -dx), min(w, w - dx)
    ys0, ys1 = max(0, -dy), min(h, h - dy)
    r[ys0 + dy:ys1 + dy, xs0 + dx:xs1 + dx] = m[ys0:ys1, xs0:xs1]
    return r


class Tela:
    """Immagine RGBA su cui si sovrappongono pezzi ombreggiati con contorno."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = np.zeros((h, w, 4), np.uint8)

    def pezzo(self, m, tav, contorno=True, retina=True, luce=(-1, -1)):
        chiaro, medio, scuro = [np.array(c, np.uint8) for c in tav]
        dx, dy = luce
        bordo_luce = m & ~sposta(m, -dx * 2, -dy * 2)  # i pixel vicini al lato in luce
        bordo_ombra = m & ~sposta(m, dx * 2, dy * 2)
        ys, xs = np.nonzero(m)
        if len(ys) == 0:
            return
        y0, y1 = ys.min(), ys.max() + 1
        col = np.zeros((self.h, self.w, 3), np.uint8)
        col[m] = medio
        # metà bassa più scura, con retinatura nella fascia di passaggio
        yy, xx = np.mgrid[0:self.h, 0:self.w]
        k = (yy - y0) / max(1, (y1 - y0))
        basso = m & (k > 0.62)
        if retina:
            fascia = m & (k > 0.5) & (k <= 0.62) & ((xx + yy) % 2 == 0)
            col[fascia] = scuro
        col[basso] = scuro
        col[bordo_ombra] = scuro
        col[bordo_luce & ~bordo_ombra] = chiaro
        self.px[m, :3] = col[m]
        self.px[m, 3] = 255
        if contorno:
            fuori = (sposta(m, 1, 0) | sposta(m, -1, 0) | sposta(m, 0, 1) | sposta(m, 0, -1)) & ~m
            self.px[fuori, :3] = CONTORNO
            self.px[fuori, 3] = 255

    def punti(self, lista, colore):
        for x, y in lista:
            x, y = int(round(x)), int(round(y))
            if 0 <= x < self.w and 0 <= y < self.h:
                self.px[y, x] = (*colore, 255)

    def linea(self, a, b, colore, spessore=1, contorno=False):
        m = maschera(self.w, self.h, lambda d: d.line([a, b], fill=255, width=spessore))
        if contorno:
            fuori = (sposta(m, 1, 0) | sposta(m, -1, 0) | sposta(m, 0, 1) | sposta(m, 0, -1)) & ~m
            self.px[fuori] = (*CONTORNO, 255)
        self.px[m] = (*colore, 255)

    def immagine(self):
        return Image.fromarray(self.px, "RGBA")


def striscia(fotogrammi):
    w, h = fotogrammi[0].size
    s = Image.new("RGBA", (w * len(fotogrammi), h))
    for i, f in enumerate(fotogrammi):
        s.paste(f, (i * w, 0))
    return s


def ellisse(cx, cy, rx, ry):
    return lambda d: d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=255)


def poli(punti):
    return lambda d: d.polygon([(float(x), float(y)) for x, y in punti], fill=255)


MANIFESTO = {}


def salva_animazioni(specie, w, h, pivot, animazioni):
    os.makedirs(os.path.join(MOSTRI, specie), exist_ok=True)
    voce = {"frame_w": w, "frame_h": h, "pivot": pivot, "animations": {}}
    for nome, (fotogrammi, fps, ciclo) in animazioni.items():
        percorso = f"{specie}/{nome}.png"
        striscia(fotogrammi).save(os.path.join(MOSTRI, percorso))
        voce["animations"][nome] = {"file": percorso, "frames": len(fotogrammi), "fps": fps, "loop": ciclo}
    MANIFESTO[specie] = voce


def scoppio(w, h, cx, cy, tav, n=6, seme=1, raggio=12):
    """Fotogrammi di una nuvola di sabbia e schegge che si allarga e svanisce."""
    rng = np.random.default_rng(seme)
    schegge = [(rng.uniform(0, 2 * math.pi), rng.uniform(0.5, 1.0)) for _ in range(9)]
    out = []
    for i in range(n):
        k = (i + 1) / n
        t = Tela(w, h)
        r = raggio * (0.4 + 0.8 * k)
        if k < 0.85:
            nuvola = np.zeros((h, w), bool)
            for j in range(5):
                a = j * 1.3 + i * 0.4
                nuvola |= maschera(w, h, ellisse(cx + math.cos(a) * r * 0.45, cy + math.sin(a) * r * 0.35, r * (0.55 - 0.3 * k), r * (0.45 - 0.25 * k)))
            t.pezzo(nuvola, tav)
        for a, v in schegge:
            d = r * v * 1.3
            t.punti([(cx + math.cos(a) * d, cy + math.sin(a) * d)], tav[0] if i % 2 else LUCE[1])
        out.append(t.immagine())
    return out


# --- Velaio: granchio di sale con un brandello di vela sul dorso ------------------------

def velaio(passo=0.0, vela=0.0, colpito=False):
    w, h = 44, 40
    t = Tela(w, h)
    base = h - 1
    # zampe (quattro, alternate)
    for i in range(4):
        x = 12 + i * 7
        fase = passo * 2 * math.pi + i * math.pi * 0.5
        alza = max(0.0, math.sin(fase)) * 3
        sp = math.cos(fase) * 2
        t.linea((x, base - 10), (x - 3 + sp, base - 5 - alza), SABBIA[2], 2, True)
        t.linea((x - 3 + sp, base - 5 - alza), (x - 2 + sp, base - alza), SABBIA[1], 2, True)
    # albero e vela: chiusa = arrotolata; aperta = gonfia in avanti (verso sinistra)
    mx = 27
    t.linea((mx, base - 17), (mx, base - 33), LEGNO[1], 2, True)
    if vela > 0.0:
        g = 5 + 7 * vela
        t.pezzo(maschera(w, h, poli([(mx, base - 33), (mx - g, base - 28), (mx - g * 0.8, base - 21), (mx, base - 18)])), VELA)
        t.punti([(mx - g * 0.5, base - 26), (mx - g * 0.5 + 1, base - 24)], RUGGINE[1])
    else:
        t.pezzo(maschera(w, h, poli([(mx - 1, base - 33), (mx + 3, base - 31), (mx + 3, base - 20), (mx - 1, base - 18)])), VELA)
    # corpo: guscio di sale con cristalli
    t.pezzo(maschera(w, h, ellisse(23, base - 13, 13, 7)), SALE)
    t.pezzo(maschera(w, h, poli([(17, base - 19), (19, base - 25), (21, base - 19)])), VIOLA)
    t.pezzo(maschera(w, h, poli([(31, base - 18), (34, base - 23), (35, base - 17)])), VIOLA)
    # chela davanti (a sinistra), aperta e chiusa al passo
    apre = 2 + 2 * math.sin(passo * 2 * math.pi)
    t.linea((12, base - 12), (7, base - 15), SABBIA[1], 3, True)
    t.pezzo(maschera(w, h, poli([(2, base - 18 - apre), (9, base - 17), (8, base - 14), (2, base - 15)])), RUGGINE)
    t.pezzo(maschera(w, h, poli([(2, base - 13), (8, base - 13), (9, base - 11), (3, base - 10 + apre * 0.3)])), RUGGINE)
    # occhi su peduncoli
    for ox in (13, 17):
        t.linea((ox, base - 18), (ox - 1, base - 22), SABBIA[2], 1)
        t.punti([(ox - 1, base - 23)], (20, 10, 14))
        t.punti([(ox - 2, base - 23)], (250, 240, 200))
    im = t.immagine()
    if colpito:
        a = np.array(im)
        vis = a[:, :, 3] > 0
        a[vis, :3] = np.minimum(255, a[vis, :3].astype(int) + 90).astype(np.uint8)
        im = Image.fromarray(a, "RGBA")
    return im


def crea_velaio():
    salva_animazioni("velaio", 44, 40, "bottom-center", {
        "camminata": ([velaio(i / 6) for i in range(6)], 10, True),
        "vela": ([velaio(i / 4, 0.6 + 0.4 * math.sin(i / 4 * 2 * math.pi)) for i in range(4)], 14, True),
        "colpito": ([velaio(0, 0, True), velaio(0)], 12, False),
        "distruzione": (scoppio(44, 40, 22, 26, SALE, 6, 3, 13), 12, False),
    })


# --- Razza di sabbia: plana ondeggiando le ali --------------------------------------------

def razza(fase=0.0, picchiata=False, colpita=False):
    w, h = 48, 28
    t = Tela(w, h)
    cy = h / 2
    on = math.sin(fase * 2 * math.pi)
    if picchiata:
        on = -0.8
    # coda sottile a destra, ondeggiante
    punti = [(30 + i * 2.2, cy + math.sin(fase * 2 * math.pi + i * 0.6) * 2) for i in range(8)]
    for a, b in zip(punti, punti[1:]):
        t.linea(a, b, SABBIA[2], 1, True)
    # ali: rombo che si piega
    ali = maschera(w, h, poli([(5, cy + 1), (20, cy - 7 - on * 4), (35, cy + 1), (20, cy + 6 + on * 2)]))
    t.pezzo(ali, SABBIA)
    # dorso e macchie violacee
    t.pezzo(maschera(w, h, ellisse(18, cy, 7, 4)), MANTA)
    t.punti([(15, cy - 1), (21, cy - 2), (18, cy + 1)], VIOLA[1])
    # muso e occhi
    t.punti([(11, cy - 2), (12, cy - 2)], (20, 10, 14))
    t.punti([(11, cy - 3)], (255, 230, 170))
    im = t.immagine()
    if colpita:
        a = np.array(im)
        vis = a[:, :, 3] > 0
        a[vis, :3] = np.minimum(255, a[vis, :3].astype(int) + 90).astype(np.uint8)
        im = Image.fromarray(a, "RGBA")
    return im


def crea_razza():
    salva_animazioni("razza", 48, 28, "center", {
        "volo": ([razza(i / 6) for i in range(6)], 10, True),
        "picchiata": ([razza(0, True), razza(0.1, True)], 10, True),
        "colpita": ([razza(0, False, True), razza(0)], 12, False),
        "distruzione": (scoppio(48, 28, 20, 14, SABBIA, 6, 5, 11), 12, False),
    })


# --- Medusa di polvere: sacca gonfia con filamenti, va alla deriva --------------------------

def medusa(fase=0.0):
    w, h = 30, 34
    t = Tela(w, h)
    p = math.sin(fase * 2 * math.pi)
    cx, cy = 15, 12
    for i in range(5):
        x0 = cx - 8 + i * 4
        prec = (x0, cy + 6)
        for j in range(1, 6):
            q = (x0 + math.sin(fase * 2 * math.pi + i + j * 0.8) * 1.5, cy + 6 + j * 3)
            t.linea(prec, q, VIOLA[2] if j > 2 else SABBIA[2], 1)
            prec = q
    rx, ry = 10 + p * 1.2, 8 - p * 0.8
    t.pezzo(maschera(w, h, ellisse(cx, cy, rx, ry)), SABBIA)
    # cuore luminoso che pulsa
    t.pezzo(maschera(w, h, ellisse(cx, cy + 1, 3 + p, 2 + p * 0.5)), VIOLA, contorno=False)
    t.punti([(cx - 1, cy)], (255, 240, 255))
    t.punti([(cx - 5, cy - 4), (cx - 4, cy - 5)], (255, 244, 220))
    return t.immagine()


def crea_medusa():
    salva_animazioni("medusa", 30, 34, "center", {
        "deriva": ([medusa(i / 6) for i in range(6)], 8, True),
        "scoppio": (scoppio(30, 34, 15, 13, VIOLA, 6, 7, 12), 14, False),
    })


# --- Fanale di segnalazione: lanterna di bordo appesa ---------------------------------------

def fanale(acceso=False, fase=0.0):
    w, h = 18, 26
    t = Tela(w, h)
    t.linea((9, 0), (9, 4), LEGNO[2], 1)
    t.pezzo(maschera(w, h, poli([(5, 4), (13, 4), (12, 7), (6, 7)])), RUGGINE)
    vetro = LUCE if acceso else ((120, 130, 120), (80, 92, 88), (54, 62, 60))
    t.pezzo(maschera(w, h, poli([(5, 7), (13, 7), (14, 18), (4, 18)])), vetro)
    if acceso:
        r = 2 + (fase % 2)
        t.pezzo(maschera(w, h, ellisse(9, 13, r, r + 1)), ((255, 255, 240), (255, 244, 200), (255, 220, 150)), contorno=False)
    for x in (6, 9, 12):
        t.linea((x, 8), (x, 17), VERDERAME[2], 1)
    t.pezzo(maschera(w, h, poli([(3, 18), (15, 18), (13, 22), (5, 22)])), RUGGINE)
    return t.immagine()


def crea_fanale():
    salva_animazioni("fanale", 18, 26, "center", {
        "spento": ([fanale(False)], 1, True),
        "acceso": ([fanale(True, i) for i in range(4)], 8, True),
    })


# --- Manta della tempesta: pezzi ------------------------------------------------------------

def manta_pezzi():
    cart = os.path.join(MOSTRI, "manta")
    os.makedirs(cart, exist_ok=True)
    # corpo, visto di lato e un po' dal basso: muso a sinistra, ventre con le branchie
    w, h = 132, 64
    t = Tela(w, h)
    corpo = (maschera(w, h, ellisse(30, 34, 24, 17)) | maschera(w, h, ellisse(66, 32, 44, 18))
             | maschera(w, h, poli([(90, 18), (130, 30), (90, 46)])))
    t.pezzo(corpo, MANTA)
    # ventre chiaro di sale, dove si aprono le branchie
    ventre = corpo & maschera(w, h, ellisse(62, 50, 50, 10))
    t.pezzo(ventre, SALE, contorno=False)
    # lobi cefalici arricciati in avanti
    t.pezzo(maschera(w, h, poli([(10, 22), (2, 26), (0, 34), (6, 32), (12, 28)])), SABBIA)
    t.pezzo(maschera(w, h, poli([(8, 40), (0, 44), (2, 50), (8, 46), (14, 44)])), SABBIA)
    # crosta di sale sul dorso
    for x in range(34, 100, 13):
        t.pezzo(maschera(w, h, poli([(x, 17), (x + 3, 11 + (x % 4)), (x + 7, 16)])), SALE)
    # cristalli incastonati
    for x, y in ((54, 26), (78, 24)):
        t.pezzo(maschera(w, h, poli([(x, y + 4), (x + 3, y - 3), (x + 6, y + 4)])), VIOLA)
    # bocca
    t.linea((5, 37), (20, 41), (40, 14, 20), 2)
    t.immagine().save(os.path.join(cart, "corpo.png"))
    # ala: radice a sinistra in basso del pezzo (il perno sta in (8, h-8))
    w, h = 110, 70
    t = Tela(w, h)
    ala = maschera(w, h, poli([(4, 62), (30, 30), (70, 8), (106, 2), (92, 22), (60, 46), (26, 66)]))
    t.pezzo(ala, MANTA)
    for i in range(4):
        x = 30 + i * 18
        t.linea((10 + i * 4, 60 - i * 2), (x + 14, 24 - i * 5), SABBIA[2], 1)
    t.pezzo(maschera(w, h, poli([(90, 6), (106, 2), (98, 12)])), SALE)
    t.immagine().save(os.path.join(cart, "ala.png"))
    # coda: frusta con pungiglione di cristallo
    w, h = 84, 14
    t = Tela(w, h)
    t.pezzo(maschera(w, h, poli([(0, 4), (60, 6), (60, 8), (0, 10)])), MANTA)
    t.pezzo(maschera(w, h, poli([(58, 7), (70, 2), (82, 7), (70, 12)])), VIOLA)
    t.immagine().save(os.path.join(cart, "coda.png"))
    # occhio: aperto e chiuso
    for nome, aperto in (("occhio", True), ("occhio_chiuso", False)):
        t = Tela(14, 10)
        t.pezzo(maschera(14, 10, ellisse(7, 5, 5, 3 if aperto else 1)), SALE if aperto else MANTA)
        if aperto:
            t.punti([(6, 5), (7, 5), (6, 4)], (40, 10, 20))
            t.punti([(8, 4)], (255, 200, 80))
        t.immagine().save(os.path.join(cart, nome + ".png"))
    # branchie: cinque fessure luminose, tre fotogrammi di bagliore (e una spenta)
    fot = []
    for i in range(4):
        t = Tela(44, 16)
        tav = (((160, 120, 90), (110, 80, 64), (80, 56, 48)) if i == 3 else
               ((255, 250, 210), (255, 200 - i * 20, 120), (230, 110 + i * 10, 70)))
        for j in range(5):
            x = 4 + j * 8
            t.pezzo(maschera(44, 16, poli([(x, 3), (x + 4, 2), (x + 3, 13), (x, 14)])), tav)
        fot.append(t.immagine())
    striscia(fot).save(os.path.join(cart, "branchie.png"))
    # dardo di sabbia
    t = Tela(16, 8)
    t.pezzo(maschera(16, 8, poli([(0, 4), (10, 1), (15, 4), (10, 7)])), SABBIA)
    t.immagine().save(os.path.join(cart, "dardo.png"))
    # granelli per lo sgretolamento
    for i in range(3):
        t = Tela(10, 10)
        t.pezzo(maschera(10, 10, ellisse(5, 5, 3 + i * 0.6, 2 + i * 0.5)), MANTA)
        t.immagine().save(os.path.join(cart, f"zolla_{i}.png"))


# --- Fondali della bufera ----------------------------------------------------------------

def rumore_valore(w, h, scala, seme):
    rng = np.random.default_rng(seme)
    gw, gh = w // scala + 2, h // scala + 2
    g = rng.random((gh, gw))
    yy, xx = np.mgrid[0:h, 0:w] / scala
    x0, y0 = xx.astype(int), yy.astype(int)
    fx, fy = xx - x0, yy - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a = g[y0, x0] * (1 - fx) + g[y0, x0 + 1] * fx
    b = g[y0 + 1, x0] * (1 - fx) + g[y0 + 1, x0 + 1] * fx
    return a * (1 - fy) + b * fy


def cielo():
    w, h = 640, 360
    yy = np.mgrid[0:h, 0:w][0] / h
    alto = np.array([120, 74, 70]); basso = np.array([226, 156, 96])
    n = rumore_valore(w, h, 48, 1) * 0.6 + rumore_valore(w, h, 16, 2) * 0.4
    # bande di sabbia oblique
    xx = np.mgrid[0:h, 0:w][1]
    bande = 0.5 + 0.5 * np.sin((xx * 0.012 + yy * 9.0) + n * 3.0)
    k = np.clip(yy * 0.9 + bande * 0.18 + n * 0.12, 0, 1)
    # tavolozza ridotta a gradini (pixel art) con retinatura
    passi = 7
    ret = ((xx + (yy * h).astype(int)) % 2) * 0.5 / passi
    k = np.floor((k + ret) * passi) / passi
    col = (alto[None, None] * (1 - k[..., None]) + basso[None, None] * k[..., None]).astype(np.uint8)
    # sole velato
    d = np.hypot(xx - 470, yy * h - 120)
    sole = np.clip(1 - d / 46, 0, 1)
    sole = np.floor(sole * 4) / 4
    col = np.clip(col + (sole[..., None] * np.array([40, 34, 20])), 0, 255).astype(np.uint8)
    Image.fromarray(col, "RGB").save(os.path.join(FONDALI, "cielo.png"))


def scafo(t, x, base, lung, alt, inclin, tav, alberi=2, rng=None, vele=True):
    """Scafo arenato visto di fianco, inclinato e mezzo sepolto."""
    s = math.sin(inclin)
    pts = [(x, base - alt * 0.7), (x + lung * 0.12, base - alt), (x + lung * 0.88, base - alt - lung * s),
           (x + lung, base - alt * 1.05 - lung * s), (x + lung * 0.94, base), (x + lung * 0.08, base)]
    t.pezzo(maschera(t.w, t.h, poli(pts)), tav)
    # fasciame
    for j in range(1, 4):
        yj = base - alt * j / 4
        t.linea((x + lung * 0.06, yj), (x + lung * 0.95, yj - lung * s * 0.9), tav[2], 1)
    # oblò
    for j in range(int(lung // 26)):
        ox = x + 14 + j * 26
        t.punti([(ox, base - alt * 0.55 - (ox - x) * s), (ox + 1, base - alt * 0.55 - (ox - x) * s)], CONTORNO)
    for a in range(alberi):
        ax = x + lung * (0.3 + 0.4 * a / max(1, alberi - 1) if alberi > 1 else 0.5)
        ay = base - alt - (ax - x) * s
        alto = alt * rng.uniform(1.6, 2.4)
        pend = rng.uniform(-0.25, 0.25)
        cima = (ax + alto * pend, ay - alto)
        t.linea((ax, ay), cima, tav[2], 3, True)
        # pennone e brandelli di vela
        py = ay - alto * 0.7
        px = ax + alto * pend * 0.7
        t.linea((px - alto * 0.25, py), (px + alto * 0.25, py + 2), tav[2], 2)
        if vele:
            lato = rng.choice([-1, 1])
            g = alto * 0.3
            t.pezzo(maschera(t.w, t.h, poli([(px - alto * 0.2, py + 2), (px + alto * 0.2, py + 3), (px + alto * 0.15 + lato * g * 0.3, py + g), (px - alto * 0.1 + lato * g * 0.5, py + g * 1.2)])),
                    tuple(tuple(min(255, int(c * 1.06)) for c in v) for v in VELA), contorno=False)
        # sartiame
        t.linea(cima, (x + (lung if pend > 0 else 0) * 0.9, base - alt), CONTORNO, 1)


def flotta(nome, w, h, base, n, scala, tav, seme, nebbia):
    t = Tela(w, h)
    rng = np.random.default_rng(seme)
    # duna di fondo
    pts = [(0, h)] + [(x, base - 14 * scala - 10 * scala * math.sin(x * 0.01 + seme) - 6 * scala * math.sin(x * 0.031)) for x in range(0, w + 8, 8)] + [(w, h)]
    for i in range(n):
        x = i * w / n + rng.uniform(-10, 10) * scala
        lung = rng.uniform(150, 230) * scala
        alt = rng.uniform(26, 40) * scala
        scafo(t, x, base + rng.uniform(-4, 6) * scala, lung, alt, rng.uniform(-0.12, 0.12), tav, alberi=int(rng.integers(1, 4)), rng=rng)
    t.pezzo(maschera(w, h, poli(pts)), SABBIA)
    im = np.array(t.immagine())
    # la sabbia in sospensione schiarisce i colori
    vis = im[:, :, 3] > 0
    nb = np.array([226, 170, 118])
    im[vis, :3] = (im[vis, :3] * (1 - nebbia) + nb * nebbia).astype(np.uint8)
    Image.fromarray(im, "RGBA").save(os.path.join(FONDALI, nome + ".png"))


def fondali():
    os.makedirs(FONDALI, exist_ok=True)
    cielo()
    flotta("flotta_lontana", 1380, 360, 300, 6, 0.8, LEGNO, 11, 0.55)
    flotta("flotta", 1140, 300, 250, 4, 1.15, ((122, 150, 126), (102, 76, 58), (66, 46, 38)), 12, 0.22)


if __name__ == "__main__":
    os.makedirs(MOSTRI, exist_ok=True)
    crea_velaio()
    crea_razza()
    crea_medusa()
    crea_fanale()
    manta_pezzi()
    with open(os.path.join(MOSTRI, "animazioni.json"), "w") as f:
        json.dump(MANIFESTO, f, indent=2)
    fondali()
    print("grafica del livello 3 in", MOSTRI, "e", FONDALI)
