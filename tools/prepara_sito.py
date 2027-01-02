#!/usr/bin/env python3
"""Prepara la grafica del sito (docs/site/) dalle tavole del gioco. Uso: python3 tools/prepara_sito.py voci.json

voci.json è l'elenco VOCI di scripts/schede/bestiario.gd scritto con JSON.stringify.
Tavole grandi in WebP con perdita; sprite in WebP senza perdita, alla misura del gioco.

Il sito non deve rovinare le scoperte: ci entra solo il primo bioma, senza boss.
Schermate, filmati e arte/oltre.webp sono fotogrammi del gioco, presi a parte.
"""
import json
import re
import sys
from pathlib import Path
from PIL import Image

R = Path(__file__).resolve().parent.parent
A, S = R / "assets", R / "docs/site"
MOSTRA = ["scarabeo", "falena", "cannoniere", "verme", "rondine", "corazza", "tessitore", "velaio"]


def tavola(da, a, larga, q=80):
    i = Image.open(A / da).convert("RGB")
    i = i.resize((larga, round(i.height * larga / i.width)), Image.LANCZOS)
    i.save(S / "arte" / f"{a}.webp", quality=q, method=5)


def pixel(da, a):
    i = Image.open(A / da)
    i = i.convert("RGBA" if "A" in i.getbands() or "transparency" in i.info else "RGB")
    i.save(S / f"{a}.webp", lossless=True, method=5)


def scontorna(da, a, larga):
    """Toglie il verde delle tavole originali e il suo riflesso sui bordi."""
    import numpy as np
    i = Image.open(A / da).convert("RGB")
    i = i.resize((larga, round(i.height * larga / i.width)), Image.LANCZOS)
    p = np.asarray(i).astype("int32")
    r, g, b = p[..., 0], p[..., 1], p[..., 2]
    ecc = g - np.maximum(r, b)
    alfa = np.clip(255 - (ecc - 12) * 255 // 90, 0, 255)
    f = np.dstack([r, np.minimum(g, np.maximum(r, b)), b, alfa]).astype("uint8")
    im = Image.fromarray(f, "RGBA")
    im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 20 else 0).getbbox())
    im.save(S / "arte" / f"{a}.webp", quality=88, method=5)
    return im


def striscia(voce, a):
    """Copia l'animazione senza il vuoto comune ai fotogrammi. Restituisce [larghezza, altezza, fotogrammi, al secondo]."""
    f, k, fps = voce["ritratto"]
    k = int(k)
    i = Image.open(A / f).convert("RGBA")
    w = i.width // k
    pose = [i.crop((n * w, 0, n * w + w, i.height)) for n in range(k)]
    b = [x for x in (p.getchannel("A").getbbox() for p in pose) if x]
    x0, y0, x1, y1 = min(x[0] for x in b), min(x[1] for x in b), max(x[2] for x in b), max(x[3] for x in b)
    s = Image.new("RGBA", ((x1 - x0) * k, y1 - y0))
    for n, p in enumerate(pose):
        s.paste(p.crop((x0, y0, x1, y1)), (n * (x1 - x0), 0))
    s.save(S / f"sprite/{a}.webp", lossless=True, method=5)
    return [x1 - x0, y1 - y0, k, int(fps)]


O = "apertura/originali/"
for da, a in [("01_titolo_fondale", "titolo"), ("04_apertura_murale-mare", "murale-mare"), ("05_apertura_murale-draghe", "murale-macchine"),
              ("06_apertura_faro-spento", "faro-spento"), ("07_apertura_nives-lanterna", "nives-lanterna"), ("08_apertura_partenza", "partenza")]:
    tavola(O + da + ".jpg", a, 1920, 78)
nives = scontorna(O + "02_titolo_primo-piano.jpg", "nives", 1920)
scritta = scontorna(O + "03_titolo_scritta.jpg", "scritta", 1800)

# Il fondale della Salina, con gli strati del gioco sovrapposti
F = A / "a_1_salina/fondali"
c = Image.new("RGBA", (960, 360))
cielo = Image.open(F / "cielo/00.png").convert("RGBA")
for x in range(0, 960, cielo.width):
    c.paste(cielo, (x, 0))
for n in ["mese_e_faro", "scheletri", "relitti"]:
    i = Image.open(F / f"{n}.png").convert("RGBA").crop((0, 0, 960, 360 if n != "relitti" else 300))
    c.alpha_composite(i, (0, 360 - i.height))
c.convert("RGB").crop((110, 0, 830, 360)).save(S / "arte/salina.webp", lossless=True, method=5)

# Immagine che accompagna il collegamento quando qualcuno lo condivide
c = Image.open(S / "arte/titolo.webp").convert("RGB").resize((1200, 675), Image.LANCZOS).crop((0, 30, 1200, 660))
n = nives.resize((round(nives.width * 560 / nives.height), 560), Image.LANCZOS)
c.paste(n, (1200 - n.width, 70), n)
t = scritta.resize((640, round(scritta.height * 640 / scritta.width)), Image.LANCZOS)
c.paste(t, (50, 60), t)
c.save(S / "arte/condividi.jpg", quality=86)

N = json.loads((A / "nives/animazioni.json").read_text())
sprite = {}
for n in ["corsa", "corsa_spara", "rotola", "vittoria"]:
    pixel(f"nives/{n}.png", f"sprite/nives-{n}")
    sprite[f"nives-{n}"] = [N[n][k] for k in ("larghezza", "altezza", "fotogrammi", "fps")]
for da, a in [("rosa", "rosa"), ("dischi", "dischi"), ("fascio", "torcia")]:
    pixel(f"icone/{da}.png", f"sprite/icona-{a}")
pixel("apertura/elmo.png", "sprite/elmo")

# I testi inglesi delle creature sono quelli del gioco
PO = (A / "lingue/en.po").read_text()
INGLESE = {json.loads(f'"{a}"'): json.loads(f'"{b}"') for a, b in re.findall(r'^msgid "(.+)"\nmsgstr "(.+)"$', PO, re.M)}

voci = {v["id"]: v for v in json.loads(Path(sys.argv[1]).read_text())}
creature = []
for k in MOSTRA:
    v = voci[k]
    sprite[k] = striscia(v, k)
    creature.append({"id": k, "it": {"nome": v["nome"], "storia": v["storia"]}, "en": {"nome": INGLESE[v["nome"]], "storia": INGLESE[v["storia"]]}})
righe = ",\n".join("  " + json.dumps(c, ensure_ascii=False) for c in creature)
(S / "creature.js").write_text("// Scritto da tools/prepara_sito.py: storie da scripts/schede/bestiario.gd e assets/lingue/en.po; SPRITE = [larghezza, altezza, fotogrammi, al secondo]\n"
                               f"const CREATURE = [\n{righe}\n];\nconst SPRITE = {json.dumps(sprite)};\n")
