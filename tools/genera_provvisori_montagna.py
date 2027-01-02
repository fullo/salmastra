#!/usr/bin/env python3
"""Sprite PROVVISORI dei nemici comuni del bioma B (montagna): Ariete di sale, Riccio di pietra,
Gracchio dei sassi. Scrive le strisce in assets/b_1_montagna/nemici/<specie>/<animazione>.png e il
manifesto assets/b_1_montagna/nemici/animazioni.json (stesso formato di assets/a_2_porto).
Si sostituiscono con le tavole di Francesco (tools/ritaglia_montagna.py) appena arrivano.
Tutti rivolti a sinistra, come le tavole."""
import json, math, os
from PIL import Image, ImageDraw

BASE = os.path.join(os.path.dirname(__file__), "..", "assets", "b_1_montagna", "nemici")
SALE = (236, 232, 240); LILLA = (176, 166, 190); ARDESIA = (104, 100, 120); SCURO = (46, 34, 44)
VIOLA = (150, 96, 210); VIOLA_S = (86, 52, 130); ROSA = (206, 150, 150); OCRA = (196, 156, 100)
RUGGINE = (180, 96, 56); OCCHIO = (250, 220, 120)

manifesto = {}


def striscia(specie, anim, fw, fh, n, fps, loop, disegna):
    img = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    for i in range(n):
        fr = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        disegna(ImageDraw.Draw(fr), i, n, fw, fh)
        img.paste(fr, (i * fw, 0))
    os.makedirs(os.path.join(BASE, specie), exist_ok=True)
    img.save(os.path.join(BASE, specie, anim + ".png"))
    m = manifesto.setdefault(specie, {"pivot": "piedi", "frame_w": fw, "frame_h": fh, "animations": {}})
    m["animations"][anim] = {"file": f"{specie}/{anim}.png", "frames": n, "fps": fps, "loop": loop, "frame_w": fw, "frame_h": fh}


def ellisse(d, cx, cy, rx, ry, col, bordo=SCURO):
    d.ellipse([cx - rx - 1, cy - ry - 1, cx + rx + 1, cy + ry + 1], fill=bordo)
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=col)


def scoppio(d, i, n, fw, fh, colori):
    t = i / max(1, n - 1)
    for k in range(10):
        a = k * 0.63 + 0.3
        r = 4 + t * fw * 0.42
        x = fw / 2 + math.cos(a) * r; y = fh * 0.6 + math.sin(a) * r * 0.7
        s = max(1, int(4 * (1 - t)) + 1)
        d.rectangle([x - s, y - s, x + s, y + s], fill=colori[k % len(colori)])


# --- Ariete di sale (56x48, piedi in basso) ---------------------------------------
def ariete(fase="cammina", testa_bassa=False, stordito=False, flash=False):
    def f(d, i, n, fw, fh):
        k = i / n * math.tau
        passo = math.sin(k) * (5 if fase == "carica" else 3)
        corpo = SALE if not flash else (255, 255, 255)
        yb = fh - 12 + (abs(math.sin(k)) * -2 if fase == "carica" else 0)
        for dx, ph in ((-12, 0), (-6, math.pi), (8, math.pi), (14, 0)):
            x = fw / 2 + dx + math.sin(k + ph) * (3 if fase != "fermo" else 0)
            d.line([fw / 2 + dx, yb + 2, x, fh - 1], fill=ARDESIA, width=3)
        ellisse(d, fw / 2 + 3, yb - 6, 17, 10, corpo)
        for j in range(5):  # ciocche di pelo
            d.point((fw / 2 - 8 + j * 5, yb + 2), fill=LILLA)
        hx = fw / 2 - 16 - (5 if testa_bassa else 0); hy = yb - (4 if testa_bassa else 14)
        if stordito:
            hy += math.sin(k * 2) * 2; hx += math.cos(k * 2) * 2
        ellisse(d, hx, hy, 7, 6, corpo)
        d.point((hx - 3, hy - 1), fill=OCCHIO)
        d.arc([hx - 2, hy - 12, hx + 12, hy + 4], 160, 420, fill=VIOLA, width=4)
        d.arc([hx, hy - 9, hx + 9, hy + 2], 160, 420, fill=VIOLA_S, width=2)
        if stordito:
            for s in range(3):
                a = k + s * 2.1
                d.point((hx + math.cos(a) * 9, hy - 12 + math.sin(a) * 3), fill=(255, 250, 200))
        if fase == "carica" and i % 2 == 0:
            ellisse(d, fw - 8, fh - 4, 4, 3, OCRA, OCRA)
    return f


# --- Riccio di pietra (36x32) ------------------------------------------------------
def riccio(fase="cammina", flash=False):
    def f(d, i, n, fw, fh):
        t = i / max(1, n - 1)
        cx, cy = fw / 2, fh - 12
        chiusura = {"cammina": 0.0, "chiusura": t, "palla": 1.0, "rotola": 1.0, "apertura": 1.0 - t}.get(fase, 0.0)
        corpo = ARDESIA if not flash else (255, 255, 255)
        if chiusura < 1.0:
            for dx in (-6, 6):
                d.line([cx + dx, cy + 6, cx + dx + math.sin(i * 1.5 + dx) * 2, fh - 1], fill=SCURO, width=2)
            ellisse(d, cx - 10 * (1 - chiusura), cy + 2, 6 * (1 - chiusura) + 1, 4, ROSA)
            d.point((cx - 15 * (1 - chiusura), cy + 1), fill=SCURO)
        r = 10
        ellisse(d, cx, cy, r + 1, r - 2 + 3 * chiusura, corpo)
        giro = (i / n * math.tau) if fase == "rotola" else 0.0
        for s in range(8):
            a = -math.pi + s * (math.pi / 7 if chiusura < 0.5 else math.tau / 8) - giro
            x1 = cx + math.cos(a) * (r + 4); y1 = cy + math.sin(a) * (r + 3)
            d.line([cx + math.cos(a) * (r - 2), cy + math.sin(a) * (r - 2), x1, y1], fill=SALE, width=2)
        d.arc([cx - r + 2, cy - r + 3, cx + r - 2, cy + r - 3], 200 - giro * 57, 280 - giro * 57, fill=LILLA, width=2)
    return f


# --- Gracchio dei sassi (48x34) ----------------------------------------------------
def gracchio(fase="volo", sasso=True, flash=False):
    def f(d, i, n, fw, fh):
        k = i / n * math.tau
        cx, cy = fw / 2, fh / 2
        corpo = VIOLA_S if not flash else (255, 255, 255)
        ala = math.sin(k) * 10 if fase != "picchiata" else -4
        d.polygon([(cx + 2, cy - 1), (cx + 18, cy - 4 - ala), (cx + 6, cy + 3)], fill=SCURO)
        ellisse(d, cx, cy, 10, 5, corpo)
        d.polygon([(cx + 9, cy - 2), (cx + 17, cy + 1), (cx + 9, cy + 3)], fill=SCURO)  # coda
        ellisse(d, cx - 9, cy - 3, 4, 4, corpo)
        d.polygon([(cx - 13, cy - 4), (cx - 20, cy - 1 + (2 if fase == "verso" and i % 2 else 0)), (cx - 13, cy - 1)], fill=RUGGINE)
        d.point((cx - 10, cy - 4), fill=(230, 200, 255))
        d.polygon([(cx - 2, cy - 1), (cx + 12, cy - 6 - ala), (cx + 4, cy + 2)], fill=corpo)
        if sasso:
            ellisse(d, cx - 1, cy + 9, 4, 4, LILLA)
    return f


def sasso(rotto=False):
    def f(d, i, n, fw, fh):
        ellisse(d, fw / 2, fh / 2, 4, 4, LILLA)
        d.point((fw / 2 - 1, fh / 2 - 2), fill=SALE)
        if rotto or i == 1:
            d.line([fw / 2 - 3, fh / 2, fw / 2 + 3, fh / 2 + 1], fill=SCURO)
    return f


def distruzione(colori):
    return lambda d, i, n, fw, fh: scoppio(d, i, n, fw, fh, colori)


A = (56, 48)
striscia("ariete", "cammina", *A, 6, 8, True, ariete())
striscia("ariete", "preparazione", *A, 6, 10, False, ariete("fermo", testa_bassa=True))
striscia("ariete", "carica", *A, 6, 14, True, ariete("carica", testa_bassa=True))
striscia("ariete", "stordito", *A, 4, 6, True, ariete("fermo", stordito=True))
striscia("ariete", "colpito", *A, 2, 12, False, ariete("fermo", flash=True))
striscia("ariete", "distruzione", *A, 6, 12, False, distruzione([SALE, VIOLA, LILLA]))
R = (36, 32)
striscia("riccio", "cammina", *R, 6, 6, True, riccio())
striscia("riccio", "chiusura", *R, 4, 12, False, riccio("chiusura"))
striscia("riccio", "palla", *R, 2, 8, True, riccio("palla"))
striscia("riccio", "rotola", *R, 6, 16, True, riccio("rotola"))
striscia("riccio", "apertura", *R, 4, 8, False, riccio("apertura"))
striscia("riccio", "colpito", *R, 2, 12, False, riccio("cammina", flash=True))
striscia("riccio", "distruzione", *R, 6, 12, False, distruzione([ARDESIA, SALE, OCRA]))
G = (48, 34)
striscia("gracchio", "volo_sasso", *G, 6, 10, True, gracchio())
striscia("gracchio", "lascia", *G, 4, 10, False, gracchio(sasso=False))
striscia("gracchio", "verso", *G, 2, 6, False, gracchio("verso", sasso=False))
striscia("gracchio", "volo", *G, 6, 10, True, gracchio(sasso=False))
striscia("gracchio", "picchiata", *G, 4, 10, True, gracchio("picchiata", sasso=False))
striscia("gracchio", "colpito", *G, 2, 12, False, gracchio(sasso=False, flash=True))
striscia("gracchio", "distruzione", *G, 6, 12, False, distruzione([VIOLA_S, SCURO, SALE]))
striscia("sasso", "intero", 12, 12, 1, 1, True, sasso())
striscia("sasso", "rotto", 12, 12, 2, 8, False, sasso(True))
manifesto["sasso"]["pivot"] = "centro"
manifesto["gracchio"]["pivot"] = "centro"

with open(os.path.join(BASE, "animazioni.json"), "w") as fh:
    json.dump(manifesto, fh, indent=1)
print("scritte", sum(len(v["animations"]) for v in manifesto.values()), "strisce")
