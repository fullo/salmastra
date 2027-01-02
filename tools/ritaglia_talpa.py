#!/usr/bin/env python3
"""Ritaglia le tavole della Talpa della Stella e della sua arena (assets/c_4_talpa/originali, approvate
da Francesco) in strisce di fotogrammi per Godot, più assets/c_4_talpa/talpa.json.

  python3 tools/ritaglia_talpa.py

Per ogni tavola a griglia: toglie il verde e i suoi aloni, riconosce i disegni separati e li assegna
alla cella dove cade il loro centro (così i pezzi che sporgono non finiscono nel fotogramma accanto),
rimpicciolisce e tiene la stessa linea di base per tutta la fila. Per ogni fotogramma cerca la stella
viola (il punto debole), così il gioco sa dove sta in ogni posa.
"""
import json
import os
import numpy as np
from PIL import Image

from ritaglia_gipeto import componenti

QUI = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(QUI), "assets/c_4_talpa")
ORIG = os.path.join(OUT, "originali")


def senza_verde(img):
    """Nella talpa e nell'arena non c'è nessun verde: ogni pixel che tende al verde è sfondo o alone."""
    a = np.array(img.convert("RGB")).astype(np.int16)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = np.maximum(r, b)
    fuori = g > m + 12
    # l'orlo sfumato del JPEG: si toglie un pixel tutto intorno
    orlo = fuori.copy()
    orlo[1:] |= fuori[:-1]
    orlo[:-1] |= fuori[1:]
    orlo[:, 1:] |= fuori[:, :-1]
    orlo[:, :-1] |= fuori[:, 1:]
    out = np.dstack([r, np.minimum(g, m), b, np.where(orlo, 0, 255)])
    return Image.fromarray(out.clip(0, 255).astype(np.uint8), "RGBA")


def riduci(img, W, H):
    """Rimpicciolisce senza che il colore dei pixel trasparenti entri nei bordi; pixel netti."""
    a = np.array(img).astype(np.float32)
    al = a[..., 3:4] / 255.0
    pre = [Image.fromarray(c, "F").resize((W, H), Image.BOX) for c in np.moveaxis(np.dstack([a[..., :3] * al, al]), 2, 0)]
    p = np.dstack([np.array(c) for c in pre])
    k = np.maximum(p[..., 3:4], 1e-3)
    rgb = (p[..., :3] / k).clip(0, 255)
    alfa = np.where(p[..., 3:4] > 0.5, 255, 0)
    return Image.fromarray(np.dstack([rgb * (alfa > 0), alfa]).astype(np.uint8), "RGBA")


def stella(fot):
    """Centro della stella: il punto con più pixel viola attorno."""
    a = np.array(fot).astype(int)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    viola = (al > 0) & (b > 140) & (r > 100) & (g < r - 8) & (b > r + 12) & (b > g + 35)
    ys, xs = np.nonzero(viola)
    if len(xs) < 25:
        return None
    cx, cy = np.median(xs), np.median(ys)
    for _ in range(6):  # si stringe sulla macchia più grande, ignorando le schegge lontane
        vicini = (xs - cx) ** 2 + (ys - cy) ** 2 < 26 ** 2
        cx, cy = xs[vicini].mean(), ys[vicini].mean()
    return [round(float(cx), 1), round(float(cy), 1)]


def striscia(nome, fot, scala, fps, loop, man, cartella, cerca=False):
    w, h = fot[0].size
    W, H = max(1, round(w * scala)), max(1, round(h * scala))
    tela = Image.new("RGBA", (W * len(fot), H))
    punti = []
    for i, f in enumerate(fot):
        p = riduci(f, W, H)
        tela.paste(p, (i * W, 0))
        s = stella(p) if cerca else None
        punti.append(None if s is None else [round(s[0] - W / 2, 1), round(s[1] - H, 1)])
    os.makedirs(os.path.join(OUT, cartella), exist_ok=True)
    tela.save(os.path.join(OUT, cartella, nome + ".png"))
    man[nome] = {"file": "%s/%s.png" % (cartella, nome), "frames": len(fot), "frame_w": W, "frame_h": H,
                 "fps": fps, "loop": loop}
    if cerca:
        man[nome]["stella"] = punti


def in_celle(img, x0, passo_x, colonne, righe):
    """Una tela per cella con solo i disegni il cui centro cade nella cella. righe: [(y0, y1), ...]"""
    m = 60  # quanto un disegno può sporgere di lato dalla sua cella
    celle = [[Image.new("RGBA", (int(passo_x) + 2 * m, y1 - y0)) for _ in range(colonne)] for (y0, y1) in righe]
    for bb in componenti(img, 40):
        cx, cy = (bb[0] + bb[2]) / 2, (bb[1] + bb[3]) / 2
        c = int((cx - x0) // passo_x)
        r = next((i for i, (y0, y1) in enumerate(righe) if y0 <= cy < y1), None)
        if r is None or not 0 <= c < colonne:
            continue
        pz = img.crop(bb)
        celle[r][c].paste(pz, (int(bb[0] - x0 - c * passo_x) + m, bb[1] - righe[r][0]), pz)
    return celle


def fila(celle):
    """Ritaglio comune a tutta la fila: stesso centro, stessa linea di base."""
    bb = [c.getbbox() for c in celle if c.getbbox()]
    w = celle[0].size[0]
    mezza = max(w / 2 - min(b[0] for b in bb), max(b[2] for b in bb) - w / 2) + 2
    alto, basso = min(b[1] for b in bb) - 2, max(b[3] for b in bb)
    return [c.crop((int(w / 2 - mezza), max(alto, 0), int(w / 2 + mezza), basso)) for c in celle]


def main():
    man = {}
    quarti = [(0, 382), (382, 765), (765, 1147), (1147, 1530)]
    # Le tavole non hanno le colonne larghe un sesto esatto: nella fase 1 e nella 3 i disegni sono più fitti. Col passo
    # teorico la Talpa scivolava di 30-40 pixel a ogni giro dell'animazione e poi scattava indietro.
    passi = {"talpa-fase1": 440.0, "talpa-fase2": 2720 / 6, "talpa-fase3": 438.7}
    for tavola, nomi in {
        "talpa-fase1": [("f1_cumulo", 8, True), ("f1_emerge", 12, False), ("f1_annusa", 6, True), ("f1_scava", 9, False)],
        "talpa-fase2": [("f2_parete", 6, True), ("f2_balzo", 9, False), ("f2_colpo", 9, False), ("f2_confusa", 7, True)],
        "talpa-fase3": [("f3_carica", 12, True), ("f3_schianto", 7, False), ("f3_abbagliata", 6, True), ("f3_sconfitta", 4, False)],
    }.items():
        img = senza_verde(Image.open(os.path.join(ORIG, tavola + ".jpg")))
        for (nome, fps, loop), celle in zip(nomi, in_celle(img, 1360 - 3 * passi[tavola], passi[tavola], 6, quarti)):
            striscia(nome, fila(celle), 0.5, fps, loop, man, "talpa", True)
    # proiettili ed effetti: 8 colonne, 5 file
    img = senza_verde(Image.open(os.path.join(ORIG, "effetti.jpg")))
    c = in_celle(img, 126, 308.6, 8, [(100, 300), (340, 640), (660, 890), (900, 1185), (1185, 1480)])
    striscia("zolla", fila(c[0][:7]), 0.25, 12, True, man, "effetti")
    striscia("zolla_rotta", fila(c[0][7:]), 0.25, 1, False, man, "effetti")
    striscia("artigliata", fila(c[1][:4]), 0.4, 14, False, man, "effetti")
    striscia("scoppio", fila(c[1][4:]), 0.4, 10, False, man, "effetti")
    striscia("onda_terra", fila(c[2][2:6]), 0.22, 10, True, man, "effetti")
    striscia("onda_suono", fila(c[3]), 0.4, 14, False, man, "effetti")
    striscia("sasso_rotto", fila(c[4][2:4]), 0.3, 8, False, man, "effetti")
    striscia("cristallo_rotto", fila(c[4][5:]), 0.4, 10, False, man, "effetti")
    striscia("sasso", [img.crop((536, 1240, 656, 1374))], 0.3, 1, False, man, "effetti")
    # elementi dell'arena (riquadri in frazioni della tavola)
    img = senza_verde(Image.open(os.path.join(ORIG, "elementi.jpg")))
    pezzi = componenti(img)
    k = 2336 / 1360  # i riquadri sono misurati su una copia larga 1360

    def prendi(nome, riquadri, sc):
        fot = []
        for (x0, y0, x1, y1) in riquadri:
            tela = Image.new("RGBA", (int((x1 - x0) * k), int((y1 - y0) * k)))
            for bb in pezzi:
                if x0 * k <= (bb[0] + bb[2]) / 2 < x1 * k and y0 * k <= (bb[1] + bb[3]) / 2 < y1 * k:
                    pz = img.crop(bb)
                    tela.paste(pz, (int(bb[0] - x0 * k), int(bb[1] - y0 * k)), pz)
            fot.append(tela)
        striscia(nome, fila(fot), sc, 1, False, man, "arena")

    prendi("cristallo", [(x, 340, x + 150, 520) for x in (679, 830, 983, 1135)], 0.29)
    prendi("macerie_0", [(100, 900, 335, 990)], 0.3)
    prendi("macerie_1", [(385, 880, 655, 990)], 0.3)
    prendi("macerie_2", [(680, 865, 1000, 1000)], 0.3)
    prendi("galleria", [(95, 198, 312, 414)], 0.35)
    # la galleria è disegnata in un riquadro scuro: resta solo il cerchio di pietre
    g = os.path.join(OUT, "arena/galleria.png")
    a = np.array(Image.open(g))
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    ang = np.arctan2(yy - h / 2, xx - w / 2)
    raggio = 0.475 + 0.012 * np.sin(ang * 9) + 0.008 * np.sin(ang * 17 + 1)
    fuori = np.hypot((xx - w / 2) / w, (yy - h / 2) / h) > raggio
    a[fuori & (yy < h * 0.8)] = 0
    Image.fromarray(a, "RGBA").save(g)
    # terreno: cima e pieno che si ripetono, per lo shader del terreno
    tav = Image.open(os.path.join(ORIG, "elementi.jpg")).convert("RGB")
    lato = 64
    cima = Image.new("RGBA", (lato * 2, 42))
    for i, x in enumerate((238, 391)):
        t = img.crop((int((x + 3) * k), int(88 * k), int((x + 116) * k), int(168.5 * k)))
        cima.paste(riduci(t, lato, 42), (i * lato, 0))
    cima.save(os.path.join(OUT, "arena/terra_cima.png"))
    pieno = Image.new("RGB", (lato * 2, lato))
    for i, x in enumerate((697, 850)):
        t = tav.crop((int((x + 2) * k), int(53 * k), int((x + 117) * k), int(168 * k)))
        pieno.paste(t.resize((lato, lato), Image.BOX), (i * lato, 0))
    pieno.save(os.path.join(OUT, "arena/terra_pieno.png"))
    for nome in ("fondale-chiuso", "fondale-aperto"):
        f = Image.open(os.path.join(ORIG, nome + ".jpg")).convert("RGB").resize((900, 450), Image.LANCZOS)
        f.save(os.path.join(OUT, nome.replace("-", "_") + ".png"))
    with open(os.path.join(OUT, "talpa.json"), "w") as fh:
        json.dump(man, fh, indent=1)
    print(len(man), "voci ->", os.path.join(OUT, "talpa.json"))


if __name__ == "__main__":
    main()
