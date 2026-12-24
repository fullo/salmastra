"""Prepara titolo, scena d'apertura, mappa del viaggio e scoppi dalle 11 tavole di Francesco
(assets/apertura/originali, ricompresse; le intere stanno nella cartella del progetto).

Uso: python3 tools/prepara_apertura.py

Uscite in assets/apertura/:
- titolo_fondale.png (640x360), titolo_primo_piano.png e titolo_mantello.png (quanto ogni punto sventola),
  titolo_scritta.png
- quadro_1..5.png (672x378: 32 pixel in più per lo scorrimento lento) e mappa.png
- scoppi/<nome>.png: strisce di fotogrammi, tutti della misura scritta in scoppi/scoppi.json
"""
from pathlib import Path
import json
import numpy as np
from PIL import Image
from scipy import ndimage as nd

RADICE = Path(__file__).resolve().parent.parent
OUT = RADICE / "assets/apertura"
ORIG = OUT / "originali"
COLORI = 160


def tavola(nome):
    return Image.open(ORIG / f"{nome}.jpg").convert("RGB")


def salva(a, percorso, colori=COLORI):
    """PNG a tavolozza: stessa resa, un terzo del peso."""
    percorso.parent.mkdir(parents=True, exist_ok=True)
    im = Image.fromarray(a)
    if a.shape[2] == 3:
        im.quantize(colori, method=Image.Quantize.MAXCOVERAGE, kmeans=1, dither=Image.Dither.NONE).save(percorso, optimize=True)
        return
    rgb = Image.fromarray(a[..., :3]).quantize(colori, method=Image.Quantize.MAXCOVERAGE, kmeans=1, dither=Image.Dither.NONE)
    fuori = np.dstack([np.asarray(rgb.convert("RGB")), a[..., 3]])
    fuori[a[..., 3] == 0] = 0
    Image.fromarray(fuori).save(percorso, optimize=True)


def quadro(nome, misura):
    return np.asarray(tavola(nome).resize(misura, Image.BOX)).copy()


def ritaglia_verde(nome, misura, soglia=0.5):
    """Toglie il fondo verde e riduce. Il verde che resta dentro il fumo e sui bordi si spegne: nelle tavole il
    verde non supera mai il rosso e il blu insieme."""
    a = np.asarray(tavola(nome)).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    verde = g - np.maximum(r, b)
    pieno = 1.0 - np.clip((verde - 24) / 90.0, 0, 1)
    # il colore vero sotto la frangia: si toglie la parte di verde del fondo
    togli = np.clip(verde, 0, None)
    a[..., 1] = g - togli
    # sabbia, legno e ottone mezzi trasparenti sono diventati oliva: si riportano all'ocra (i lampi chiari no)
    oliva = (b < 0.8 * r) & (r < 235)
    a[..., 1] = np.where(oliva, np.minimum(a[..., 1], 0.84 * r), a[..., 1])
    peso = pieno[..., None]
    w, h = misura
    alfa = np.asarray(Image.fromarray((pieno * 255).astype(np.uint8)).resize(misura, Image.BOX)).astype(float) / 255
    somma = np.dstack([np.asarray(Image.fromarray((a[..., c] * pieno).astype(np.float32)).resize(misura, Image.BOX)) for c in range(3)])
    col = somma / np.maximum(alfa, 1e-3)[..., None]
    return np.dstack([np.clip(col, 0, 255), (alfa >= soglia) * 255]).astype(np.uint8)


def titolo():
    salva(quadro("01_titolo_fondale", (640, 360)), OUT / "titolo_fondale.png")
    p = ritaglia_verde("02_titolo_primo-piano", (640, 360))
    et, n = nd.label(p[..., 3] > 0, np.ones((3, 3)))
    for i, area in enumerate(nd.sum(p[..., 3] > 0, et, range(1, n + 1)), 1):
        if area < 12:
            p[et == i] = 0
    salva(p, OUT / "titolo_primo_piano.png")
    # il mantello e la sciarpa: chiari, poco saturi, a destra della schiena; sventolano di più lontano dalla spalla
    r, g, b = (p[..., i].astype(int) for i in range(3))
    y, x = np.mgrid[:360, :640]
    corpo = 498 + np.clip((y - 150) * 0.12, 0, 20)
    forza = np.clip((x - corpo) / 95.0, 0, 1) * (y > 125) * (y < np.where(x < 575, 276, 252))
    Image.fromarray((forza * 255).astype(np.uint8)).save(OUT / "titolo_mantello.png", optimize=True)
    s = ritaglia_verde("03_titolo_scritta", (480, 120))
    ys, xs = np.nonzero(s[..., 3])
    s = s[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    salva(s, OUT / "titolo_scritta.png", 96)
    print("scritta", s.shape)


def apertura():
    for i, n in enumerate(("04_apertura_murale-mare", "05_apertura_murale-draghe", "06_apertura_faro-spento",
                           "07_apertura_nives-lanterna", "08_apertura_partenza"), 1):
        salva(quadro(n, (672, 378)), OUT / f"quadro_{i}.png")
    salva(quadro("09_viaggio_mappa", (640, 360)), OUT / "mappa.png")


def elmo():
    """La testa di Nives, presa dal suo sprite da ferma: cammina sulla mappa. Un filo scuro e uno chiaro la staccano
    da ogni terreno."""
    a = np.asarray(Image.open(RADICE / "assets/nives/ferma.png").convert("RGBA").crop((19, 0, 38, 17))).copy()
    a = np.pad(a, ((2, 2), (2, 2), (0, 0)))
    for colore in ((51, 23, 26, 255), (250, 232, 196, 255)):
        dentro = a[..., 3] > 127
        a[nd.binary_dilation(dentro) & ~dentro] = colore
    a[a[..., 3] <= 127] = 0
    salva(a, OUT / "elmo.png", 48)


def scoppi():
    """Otto colonne per quattro file: ogni riga diventa una striscia, ogni scoppio centrato dove è disegnato."""
    info = {}

    def striscia(foglio, nome, riga, colonne, sotto=False):
        h, w = foglio.shape[0] // 4, foglio.shape[1] // 8
        pezzi = [foglio[riga * h:(riga + 1) * h, c * w:(c + 1) * w] for c in colonne]
        pezzi = [p.copy() for p in pezzi if (p[..., 3] > 0).sum() > 4]
        tutti = np.any([p[..., 3] > 0 for p in pezzi], axis=0)
        ys, xs = np.nonzero(tutti)
        # margine uguale ai due lati: il centro della cella resta il centro del fotogramma
        mx = max(w / 2 - xs.min(), xs.max() + 1 - w / 2)
        x0, x1 = int(w / 2 - mx), int(np.ceil(w / 2 + mx))
        x0, x1 = max(x0, 0), min(x1, w)
        y0, y1 = ys.min(), ys.max() + 1
        fila = np.concatenate([p[y0:y1, x0:x1] for p in pezzi], axis=1)
        salva(fila, OUT / f"scoppi/{nome}.png", 64)
        prima = pezzi[0][y0:y1, x0:x1, 3] > 0
        info[nome] = {"w": int(x1 - x0), "h": int(y1 - y0), "n": len(pezzi),
                      "cy": int(y1 - y0) if sotto else int(round(np.nonzero(prima)[0].mean()))}

    minerali = ritaglia_verde("10_effetti_scoppi-minerali", (640, 360))
    macchine = ritaglia_verde("11_effetti_scoppi-macchine", (640, 360))
    grande = ritaglia_verde("11_effetti_scoppi-macchine", (1280, 720))
    tutte = range(8)
    striscia(minerali, "sale", 0, tutte)
    striscia(minerali, "cristallo", 1, tutte)
    striscia(minerali, "sabbia", 2, tutte, True)
    for i, n in enumerate(("sale", "cristallo", "pietra", "legno")):
        striscia(minerali, "colpo_" + n, 3, (i * 2, i * 2 + 1))
    striscia(macchine, "fuoco", 0, tutte)
    striscia(macchine, "macchina", 1, tutte)
    striscia(macchine, "boss", 2, tutte)
    striscia(grande, "boss_grande", 2, tutte)
    striscia(macchine, "vampa", 3, (0, 1, 2))
    striscia(macchine, "colpo_metallo", 3, (5, 6, 7))
    (OUT / "scoppi/scoppi.json").write_text(json.dumps(info, indent=1) + "\n")
    print(info)


if __name__ == "__main__":
    titolo()
    apertura()
    elmo()
    scoppi()
