"""Grafica provvisoria del livello 3 del bioma B («La Cresta Bianca»), disegnata a codice.
Serve finché non arrivano le tavole di Francesco (prompt in prompt-b-livello3.md):
fondali a piani 4:1 in assets/b_3_cresta/fondali, strisce dei nemici (rivolti a sinistra) con
assets/b_3_cresta/mostri/animazioni.json nello stesso formato di assets/a_3_tempesta/mostri, pezzi della
Salamandra di Brina in assets/b_3_cresta/salamandra e la valanga in assets/b_3_cresta/valanga.
    python3 tools/genera_provvisori_b3.py
Le tavole sono arrivate: tools/ritaglia_b3.py sovrascrive questi file con la grafica di
Francesco, quindi va lanciato dopo questo script.
"""
import json
import math
import os
import random

from PIL import Image, ImageDraw

RADICE = os.path.join(os.path.dirname(__file__), "..", "assets", "b_3_cresta")
BORDO = (40, 26, 38, 255)
SALE = (236, 236, 244, 255)
GELO = (196, 210, 228, 255)
LILLA = (168, 156, 186, 255)
VIOLA = (132, 92, 196, 255)
VIOLA_SCURO = (78, 50, 110, 255)
OCRA = (196, 150, 98, 255)
RUGGINE = (150, 86, 60, 255)
ARANCIO = (255, 196, 120, 255)


def salva(img, *parti):
    p = os.path.join(RADICE, *parti)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    img.save(p)


# --- Fondali -----------------------------------------------------------------------

def gradiente(w, h, stops):
    img = Image.new("RGBA", (w, h))
    px = img.load()
    for y in range(h):
        t = y / (h - 1)
        for i in range(len(stops) - 1):
            if stops[i][0] <= t <= stops[i + 1][0]:
                a, b = stops[i], stops[i + 1]
                k = (t - a[0]) / (b[0] - a[0])
                c = tuple(int(a[1][j] + (b[1][j] - a[1][j]) * k) for j in range(3)) + (255,)
                break
        # retinatura ordinata a bande, come nei fondali a 16 bit
        for x in range(w):
            px[x, y] = c
    return img


def profilo(w, base, ampiezza, seme, picchi, punte=True):
    """Altezze ripetibili (il bordo destro combacia col sinistro)."""
    rnd = random.Random(seme)
    fasi = [(rnd.uniform(0, 6.28), rnd.uniform(0.3, 1.0)) for _ in range(4)]
    alt = []
    for x in range(w):
        t = x / w * 2 * math.pi
        v = 0
        for i, (f, a) in enumerate(fasi):
            v += math.sin(t * (picchi * (i + 1)) + f) * a / (i + 1)
        if punte:
            v = abs(v) ** 0.8 * (1 if v > 0 else -0.4)
        alt.append(base - v * ampiezza)
    return alt


def montagne(img, alt, chiaro, ombra, cresta=None):
    d = ImageDraw.Draw(img)
    w, h = img.size
    for x in range(w):
        y0 = int(alt[x])
        pend = alt[(x + 1) % w] - alt[x - 1]
        c = ombra if pend > 0 else chiaro
        d.line([(x, y0), (x, h)], fill=c)
        if cresta:
            d.point((x, y0), fill=cresta)
            if x % 3 == 0:
                d.point((x, y0 + 1), fill=cresta)


def fondali():
    W, H = 1280, 320
    cielo = gradiente(W, H, [(0, (52, 28, 70)), (0.45, (118, 62, 108)), (0.8, (214, 120, 112)), (1, (246, 170, 110))])
    d = ImageDraw.Draw(cielo)
    rnd = random.Random(3)
    for _ in range(90):
        x, y = rnd.randrange(W), rnd.randrange(int(H * 0.4))
        d.point((x, y), fill=(240, 230, 250))
    d.ellipse([200, 160, 246, 206], fill=(242, 232, 236))
    d.ellipse([212, 166, 252, 204], fill=(228, 212, 226))
    for i in range(6):
        y = 120 + i * 22
        x0 = rnd.randrange(W)
        d.line([(x0, y), (x0 + rnd.randrange(120, 300), y)], fill=(238, 150, 150), width=2)
    salva(cielo, "fondali", "cielo.png")
    verde = (0, 0, 0, 0)
    vette = Image.new("RGBA", (W, H), verde)
    montagne(vette, profilo(W, 220, 110, 5, 3), (214, 196, 222, 255), (150, 124, 168, 255), (246, 238, 246, 255))
    salva(vette, "fondali", "vette.png")
    creste = Image.new("RGBA", (W, H), verde)
    alt = profilo(W, 210, 90, 9, 2)
    montagne(creste, alt, (226, 224, 236, 255), (134, 116, 156, 255), (255, 255, 255, 255))
    d = ImageDraw.Draw(creste)
    for x0 in (180, 640, 1010):
        y0 = int(alt[x0]) + 30
        d.polygon([(x0, y0), (x0 + 60, y0 - 6), (x0 + 70, y0 + 16), (x0 + 4, y0 + 22)], fill=(122, 92, 70, 255))
        d.line([(x0 + 10, y0 + 4), (x0 + 60, y0)], fill=(96, 140, 120, 255), width=2)
    salva(creste, "fondali", "creste.png")
    primo = Image.new("RGBA", (W, H), verde)
    montagne(primo, profilo(W, 290, 30, 13, 9), (60, 36, 64, 255), (44, 26, 50, 255), (150, 130, 170, 255))
    salva(primo, "fondali", "primo_piano.png")
    sella = gradiente(W, H, [(0, (40, 24, 64)), (0.6, (110, 60, 110)), (1, (220, 130, 110))])
    alt = profilo(W, 250, 40, 21, 1, False)
    lati = [alt[x] - 150 * (abs(x - W / 2) / (W / 2)) ** 2.4 for x in range(W)]
    montagne(sella, lati, (220, 214, 232, 255), (124, 104, 146, 255), (255, 255, 255, 255))
    d = ImageDraw.Draw(sella)
    d.ellipse([W // 2 - 26, 268, W // 2 + 26, 300], fill=(30, 18, 40, 255))
    d.ellipse([W // 2 - 10, 280, W // 2 + 10, 292], fill=(120, 80, 170, 255))
    salva(sella, "fondali", "sella.png")


# --- Creature ----------------------------------------------------------------------

def striscia(fot, w, h):
    img = Image.new("RGBA", (w * len(fot), h), (0, 0, 0, 0))
    for i, f in enumerate(fot):
        img.paste(f, (i * w, 0), f)
    return img


def slittone(fase, scivola=False, lampo=False, rotto=0.0):
    w, h = 56, 40
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    base = h - 4
    if not scivola:
        for i in range(3):
            dx = 14 + i * 10
            k = math.sin(fase * 2 * math.pi + i * 2.1) * 3
            d.line([(dx, base - 8), (dx + k, base)], fill=OCRA, width=2)
    guscio = [(6, base - 10), (12, base - 20), (44, base - 22), (52, base - 14), (50, base - 6), (10, base - 4)]
    if scivola:
        guscio = [(p[0], p[1] + 4) for p in guscio]
    d.polygon(guscio, fill=SALE if lampo else GELO, outline=BORDO)
    d.line([(6, base - (6 if scivola else 10)), (2, base - (12 if scivola else 16))], fill=BORDO, width=2)
    for i in range(5):
        x = 16 + i * 6
        y = base - (18 if scivola else 22)
        d.polygon([(x, y), (x + 2, y - 4), (x + 4, y)], fill=SALE)
    d.rectangle([46, base - 14, 52, base - 8], fill=RUGGINE)
    d.point((49, base - 11), fill=VIOLA)
    d.point((10, base - (8 if scivola else 12)), fill=(220, 200, 255))
    if scivola:
        for i in range(6):
            d.point((random.randrange(0, 10), base - random.randrange(0, 8)), fill=SALE)
    if rotto:
        img = sbriciola(img, rotto)
    return img


def sbriciola(img, k):
    rnd = random.Random(int(k * 100))
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    w, h = img.size
    for y in range(0, h, 4):
        for x in range(0, w, 4):
            pezzo = img.crop((x, y, x + 4, y + 4))
            if pezzo.getbbox() is None:
                continue
            if rnd.random() < k * 0.8:
                continue
            dx = int((x - w / 2) * k * 0.6 + rnd.uniform(-2, 2) * k * 4)
            dy = int(-k * 6 + k * k * 18 + rnd.uniform(-2, 2) * k * 4)
            out.paste(pezzo, (x + dx, y + dy), pezzo)
    return out


def mantice(gonfio=0.0, bocca=0.0, salto=0.0, lampo=False, rotto=0.0):
    w, h = 60, 52
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    base = h - 4 - int(salto * 8)
    pelle = (226, 210, 226, 255) if lampo else LILLA
    d.ellipse([16, base - 30, 54, base], fill=pelle, outline=BORDO)
    d.ellipse([22, base - 34, 50, base - 22], fill=SALE)
    r = 6 + gonfio * 10
    d.ellipse([14 - r * 0.4, base - 10 - r, 14 + r, base - 10 + r * 0.6], fill=(214, 150, 160, 255), outline=BORDO)
    d.line([(8, base - 16 - bocca * 4), (22, base - 18)], fill=BORDO, width=2)
    d.line([(8, base - 14 + bocca * 4), (22, base - 13)], fill=BORDO, width=2)
    d.ellipse([22, base - 26, 27, base - 21], fill=(250, 240, 255), outline=BORDO)
    for x, y in ((36, base - 14), (44, base - 20), (30, base - 8)):
        d.point((x, y), fill=VIOLA)
    d.ellipse([40, base - 10, 44, base - 6], outline=(190, 140, 80, 255))
    d.line([(24, base), (20, base + 4 - salto * 4)], fill=BORDO, width=3)
    d.line([(46, base), (50, base + 4 - salto * 4)], fill=BORDO, width=3)
    if rotto:
        img = sbriciola(img, rotto)
    return img


def soffio(fase):
    w, h = 96, 40
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    rnd = random.Random(fase)
    for i in range(70):
        t = rnd.random()
        x = int(w - 4 - t * (w - 8) - fase * 5) % w
        dy = (rnd.random() - 0.5) * (6 + (w - x) * 0.3)
        y = int(h / 2 + dy)
        c = (230, 240, 255, rnd.randrange(120, 230))
        d.line([(x, y), (x + rnd.randrange(3, 8), y)], fill=c)
    return img


def pendente(apri=0.0, oscilla=0.0, giu=False, cammina=-1.0, lampo=False, rotto=0.0):
    w, h = 32, 48
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    corpo = (248, 250, 255, 255) if lampo else (210, 224, 240, 230)
    if cammina >= 0:
        # rovesciato, striscia sulle zampe uncinate (la punta all'indietro, a destra)
        base = h - 4
        d.polygon([(4, base - 10), (28, base - 6), (4, base - 2)], fill=corpo, outline=BORDO)
        for i in range(4):
            k = math.sin(cammina * 6.28 + i * 1.6) * 2
            d.line([(6 + i * 3, base - 4), (4 + i * 3 + k, base)], fill=BORDO)
        d.ellipse([9, base - 9, 14, base - 4], fill=(220, 190, 255), outline=VIOLA_SCURO)
    else:
        cx = w // 2 + int(oscilla * 2)
        top = 4
        d.polygon([(cx - 8, top + 4), (cx + 8, top + 4), (cx, h - 2)], fill=corpo, outline=BORDO)
        for i in range(-2, 3):
            d.line([(cx + i * 3, top + 4), (cx + i * 4, top)], fill=BORDO)
        d.line([(cx - 2, top + 10), (cx + 1, h - 14)], fill=VIOLA)
        r = 1 + apri * 2.5
        d.ellipse([cx - r, 18 - r, cx + r, 18 + r], fill=(220, 190, 255) if apri > 0.3 else LILLA, outline=VIOLA_SCURO)
        if giu:
            d.line([(cx - 6, 2), (cx - 6, 8)], fill=(255, 255, 255, 120))
            d.line([(cx + 6, 2), (cx + 6, 8)], fill=(255, 255, 255, 120))
    if rotto:
        img = sbriciola(img, rotto)
    return img


def creature():
    man = {}

    def anima(nome, fw, fh, pivot, anims):
        dati = {"pivot": pivot, "animations": {}, "frame_w": fw, "frame_h": fh}
        for a, (fot, fps, loop) in anims.items():
            salva(striscia(fot, fw, fh), "mostri", nome, a + ".png")
            dati["animations"][a] = {"file": f"{nome}/{a}.png", "frames": len(fot), "fps": fps, "loop": loop}
        man[nome] = dati

    random.seed(1)
    anima("slittone", 56, 40, "bottom-center", {
        "camminata": ([slittone(i / 6) for i in range(6)], 10, True),
        "scivolata": ([slittone(i / 4, True) for i in range(4)], 14, True),
        "colpito": ([slittone(0, False, True), slittone(0)], 12, False),
        "distruzione": ([slittone(0, False, False, (i + 1) / 6) for i in range(6)], 12, False),
    })
    anima("mantice", 60, 52, "bottom-center", {
        "attesa": ([mantice(0.1 * (1 + math.sin(i / 4 * 6.28))) for i in range(4)], 6, True),
        "salto": ([mantice(0, 0, math.sin(i / 4 * math.pi)) for i in range(4)], 10, False),
        "gonfia": ([mantice(i / 5) for i in range(6)], 6, False),
        "soffia": ([mantice(1 - i / 6, 1) for i in range(6)], 6, False),
        "colpito": ([mantice(0, 0, 0, True), mantice(0)], 12, False),
        "distruzione": ([mantice(0, 0, 0, False, (i + 1) / 6) for i in range(6)], 12, False),
    })
    anima("soffio", 96, 40, "center", {"soffio": ([soffio(i) for i in range(4)], 12, True)})
    anima("pendente", 32, 48, "top-center", {
        "appeso": ([pendente(0, math.sin(i / 4 * 6.28)) for i in range(4)], 5, True),
        "sveglia": ([pendente(0.5), pendente(1.0)], 8, False),
        "caduta": ([pendente(1.0, 0, True), pendente(1.0, 0, True)], 10, True),
        "cammina": ([pendente(cammina=i / 6) for i in range(6)], 8, True),
        "colpito": ([pendente(1, 0, False, -1, True), pendente(1)], 12, False),
        "distruzione": ([pendente(1, 0, False, -1, False, (i + 1) / 6) for i in range(6)], 12, False),
    })
    p = os.path.join(RADICE, "mostri", "animazioni.json")
    with open(p, "w") as f:
        json.dump(man, f, indent=1)


# --- Salamandra di Brina (pezzi) -------------------------------------------------------

def pezzo(w, h, disegna):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    disegna(ImageDraw.Draw(img), w, h)
    return img


def salamandra():
    def torso(d, w, h):
        d.ellipse([2, 6, w - 2, h - 2], fill=LILLA, outline=BORDO)
        d.ellipse([10, 4, w - 12, h // 2 + 2], fill=SALE)
        for i in range(8):
            x = 14 + i * (w - 30) // 7
            d.polygon([(x, 8), (x + 4, 0), (x + 8, 8)], fill=(220, 236, 252, 220), outline=GELO)
        d.ellipse([w // 2 + 6, h // 2 - 2, w // 2 + 16, h // 2 + 8], outline=(190, 140, 80, 255), width=2)
        d.line([(w // 2 - 20, h // 2 + 4), (w // 2 + 30, h // 2 + 10)], fill=(120, 90, 70, 255), width=2)

    def testa(d, w, h):
        d.polygon([(2, h // 2), (10, 4), (w - 4, 2), (w - 2, h - 6), (8, h - 4)], fill=LILLA, outline=BORDO)
        d.polygon([(10, 4), (w - 4, 2), (w - 8, 10), (14, 10)], fill=SALE)
        d.ellipse([16, 8, 22, 14], fill=(220, 200, 255), outline=VIOLA_SCURO)

    def mascella(d, w, h):
        d.polygon([(2, 2), (w - 2, 0), (w - 4, h - 2), (8, h - 2)], fill=(150, 136, 170, 255), outline=BORDO)

    def sacco(k):
        def f(d, w, h):
            c = tuple(int(LILLA[i] + (ARANCIO[i] - LILLA[i]) * k) for i in range(3)) + (255,)
            d.ellipse([2, 2, w - 2, h - 2], fill=c, outline=BORDO)
            if k > 0.4:
                d.ellipse([w // 3, h // 3, w // 3 + 6, h // 3 + 4], fill=(255, 250, 230, 255))
        return f

    def zampa(lunga, larga):
        def f(d, w, h):
            d.rounded_rectangle([2, 0, w - 2, h - 2], 4, fill=(150, 136, 170, 255), outline=BORDO)
            if lunga:
                for i in range(3):
                    d.line([(4 + i * 4, h - 3), (i * 5, h)], fill=BORDO, width=2)
        return f

    def coda(k):
        def f(d, w, h):
            d.polygon([(0, 2), (w, h // 2 - 2 + k), (w, h // 2 + 2 - k), (0, h - 2)], fill=LILLA, outline=BORDO)
            d.line([(2, 3), (w - 2, h // 2 - 1)], fill=SALE)
        return f

    def clava(d, w, h):
        d.polygon([(0, h // 2), (8, 2), (w - 4, 0), (w, h // 2), (w - 4, h), (8, h - 2)], fill=SALE, outline=BORDO)
        d.polygon([(10, h // 2), (18, 4), (22, h // 2)], fill=VIOLA)

    pezzi = {
        "torso": (130, 46, torso), "testa": (50, 30, testa), "mascella": (40, 12, mascella),
        "sacco_0": (26, 22, sacco(0.0)), "sacco_1": (26, 22, sacco(0.5)), "sacco_2": (26, 22, sacco(1.0)),
        "zampa_su": (12, 22, zampa(False, 12)), "zampa_giu": (12, 20, zampa(True, 12)),
        "coda_1": (40, 22, coda(2)), "coda_2": (36, 16, coda(2)), "coda_3": (30, 12, coda(1)), "clava": (30, 22, clava),
    }
    for n, (w, h, f) in pezzi.items():
        salva(pezzo(w, h, f), "salamandra", n + ".png")
    # fiato di gelo: tre fotogrammi
    for i in range(3):
        img = Image.new("RGBA", (200, 70), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        rnd = random.Random(i + 7)
        for _ in range(260):
            t = rnd.random()
            x = int(t * 196)
            dy = (rnd.random() - 0.5) * (10 + t * 54)
            y = int(35 + dy)
            d.ellipse([x, y, x + 3 + int(t * 4), y + 2 + int(t * 3)], fill=(228, 240, 255, rnd.randrange(90, 200)))
        salva(img, "salamandra", f"fiato_{i}.png")
    scheggia = pezzo(18, 8, lambda d, w, h: d.polygon([(0, h // 2), (w - 4, 0), (w, h // 2), (w - 4, h)], fill=GELO, outline=BORDO))
    salva(scheggia, "salamandra", "scheggia.png")
    blocco = pezzo(28, 24, lambda d, w, h: d.polygon([(2, 6), (10, 0), (w - 2, 4), (w - 2, h - 2), (4, h - 2)], fill=SALE, outline=BORDO))
    salva(blocco, "salamandra", "blocco.png")


def valanga():
    # fronte: onda di sale che si arriccia, 4 fotogrammi da 128x128
    fot = []
    for i in range(4):
        img = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        rnd = random.Random(40 + i)
        d.polygon([(0, 128), (0, 20), (60, 10 + i * 2), (110, 40), (124, 90), (128, 128)], fill=(232, 234, 246, 255))
        for _ in range(60):
            x, y = rnd.randrange(0, 120), rnd.randrange(14, 124)
            r = rnd.randrange(3, 11)
            c = rnd.choice([SALE, GELO, LILLA, (250, 250, 255, 255)])
            d.ellipse([x, y, x + r, y + r], fill=c, outline=BORDO if r > 8 else None)
        for _ in range(40):
            x, y = rnd.randrange(80, 128), rnd.randrange(0, 128)
            d.point((x, y), fill=(255, 255, 255, 200))
        fot.append(img)
    salva(striscia(fot, 128, 128), "valanga", "fronte.png")
    corpo = []
    for i in range(4):
        img = Image.new("RGBA", (128, 128), (226, 228, 242, 255))
        d = ImageDraw.Draw(img)
        rnd = random.Random(60 + i)
        for _ in range(70):
            x, y = rnd.randrange(-6, 128), rnd.randrange(0, 128)
            r = rnd.randrange(4, 14)
            d.ellipse([x, y, x + r, y + r], fill=rnd.choice([SALE, GELO, LILLA]))
        corpo.append(img)
    salva(striscia(corpo, 128, 128), "valanga", "corpo.png")
    masso = pezzo(26, 26, lambda d, w, h: d.ellipse([1, 1, w - 2, h - 2], fill=SALE, outline=BORDO))
    salva(masso, "valanga", "masso.png")


if __name__ == "__main__":
    fondali()
    creature()
    salamandra()
    valanga()
    print("grafica provvisoria del livello 3 del bioma B in", os.path.normpath(RADICE))
