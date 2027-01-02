#!/usr/bin/env python3
"""Ritaglia le tavole del Gipeto delle Frane e dell'arena della vetta (immagini di Francesco,
assets/b_4_gipeto/originali) in strisce di fotogrammi per Godot, più assets/b_4_gipeto/gipeto.json.

  python3 tools/ritaglia_gipeto.py

Per ogni tavola a griglia: toglie il verde, divide in righe e colonne (bande vuote fra i disegni,
altrimenti parti uguali), rimpicciolisce e mette ogni fotogramma in una cella comune con i piedi
sulla stessa linea di base. Per ogni fotogramma cerca il cristallo viola (centro dei pixel viola),
così il gioco sa dove sta il punto debole in ogni posa.
"""
import json
import os
import numpy as np
from PIL import Image

QUI = os.path.dirname(os.path.abspath(__file__))
RADICE = os.path.dirname(QUI)
ORIG = os.path.join(RADICE, "assets/b_4_gipeto/originali")
OUT = os.path.join(RADICE, "assets/b_4_gipeto")


def senza_verde(img):
    a = np.array(img.convert("RGB")).astype(np.int16)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    verde = (g > 120) & (g > r * 1.35) & (g > b * 1.35)
    # bordo: toglie il riflesso verde dai pixel vicini al fondo
    m = np.maximum(r, b)
    g2 = np.where((g > m) & ~verde, m, g)
    alfa = np.where(verde, 0, 255).astype(np.uint8)
    out = np.dstack([r, g2, b]).clip(0, 255).astype(np.uint8)
    return Image.fromarray(np.dstack([out, alfa]), "RGBA")


def bande(piena, minimo=12):
    """Intervalli [a, b) dove piena è vera, uniti se separati da meno di `minimo`."""
    out = []
    i = 0
    n = len(piena)
    while i < n:
        if piena[i]:
            j = i
            while j < n and piena[j]:
                j += 1
            if out and i - out[-1][1] < minimo:
                out[-1][1] = j
            else:
                out.append([i, j])
            i = j
        else:
            i += 1
    return out


def griglia(rgba, colonne, righe, linee=False):
    """Celle (x0, y0, x1, y1) della tavola: righe e colonne uguali (le tavole di Francesco
    tengono la griglia regolare); con linee=True la griglia è disegnata e si scarta il bordo."""
    w, h = rgba.size
    cw, ch = w / colonne, h / righe
    celle = []
    for r in range(righe):
        riga = []
        for c in range(colonne):
            m = 6 if linee else 0
            riga.append((int(c * cw) + m, int(r * ch) + m, int((c + 1) * cw) - m, int((r + 1) * ch) - m))
        celle.append(riga)
    return celle


def pulisci_linee(rgba):
    """Toglie le linee scure della griglia (pixel scuri verdastri sottili)."""
    a = np.array(rgba)
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    linea = (g > r + 30) & (g > b + 30) & (g < 200)
    a[..., 3] = np.where(linea, 0, a[..., 3])
    return Image.fromarray(a, "RGBA")


def togli_salti(cri, soglia=35.0):
    """Un fotogramma il cui cristallo salta lontano dagli altri (un riflesso viola scambiato per il
    cristallo) prende la media dei vicini validi: il punto debole non deve teletrasportarsi."""
    validi = [c for c in cri if c is not None]
    if len(validi) < 3:
        return cri
    mx = float(np.median([c[0] for c in validi]))
    my = float(np.median([c[1] for c in validi]))
    out = list(cri)
    for i, c in enumerate(cri):
        if c is not None and ((c[0] - mx) ** 2 + (c[1] - my) ** 2) ** 0.5 > soglia:
            vicini = [cri[j] for j in (i - 1, i + 1) if 0 <= j < len(cri) and cri[j] is not None
                      and ((cri[j][0] - mx) ** 2 + (cri[j][1] - my) ** 2) ** 0.5 <= soglia]
            out[i] = [sum(v[0] for v in vicini) / len(vicini), sum(v[1] for v in vicini) / len(vicini)] if vicini else [mx, my]
    return out


def cristallo(fot):
    a = np.array(fot).astype(int)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    viola = (al > 0) & (b > 150) & (r > 110) & (g < r - 10) & (b > g + 50)
    ys, xs = np.nonzero(viola)
    if len(xs) < 6:
        return None
    return [float(np.median(xs)), float(np.median(ys))]


def striscia(nome, fotogrammi, scala, fps, loop, cartella="gipeto"):
    """Fotogrammi (RGBA, stessa misura) -> PNG in striscia; ritorna la voce del json."""
    w, h = fotogrammi[0].size
    W, H = max(1, round(w * scala)), max(1, round(h * scala))
    tela = Image.new("RGBA", (W * len(fotogrammi), H))
    cri = []
    for i, f in enumerate(fotogrammi):
        p = f.resize((W, H), Image.NEAREST if scala >= 1 else Image.LANCZOS)
        # niente semitrasparenze: pixel netti
        arr = np.array(p)
        arr[..., 3] = np.where(arr[..., 3] > 110, 255, 0)
        p = Image.fromarray(arr, "RGBA")
        tela.paste(p, (i * W, 0))
        c = cristallo(p)
        # rispetto al punto d'appoggio: centro in basso della cella
        cri.append(None if c is None else [c[0] - W / 2, c[1] - H])
    cri = togli_salti(cri)
    os.makedirs(os.path.join(OUT, cartella), exist_ok=True)
    file = f"{cartella}/{nome}.png"
    tela.save(os.path.join(OUT, file))
    return {"file": file, "frames": len(fotogrammi), "frame_w": W, "frame_h": H, "fps": fps, "loop": loop, "cristallo": cri}


def ritaglio_comune(img, celle):
    """Ritaglia le celle e le porta tutte alla stessa misura, coi piedi (fondo del disegno) in basso."""
    pezzi = []
    for (x0, y0, x1, y1) in celle:
        c = img.crop((x0, y0, x1, y1))
        pezzi.append(c)
    # fondo comune: l'ultima riga non vuota più bassa della riga di tavola
    basso = 0
    alto = 10 ** 6
    sx, dx = 10 ** 6, 0
    for c in pezzi:
        bb = c.getbbox()
        if bb:
            basso = max(basso, bb[3])
            alto = min(alto, bb[1])
            sx = min(sx, bb[0])
            dx = max(dx, bb[2])
    cx = (pezzi[0].size[0]) / 2
    mezza = max(cx - sx, dx - cx) + 4
    out = []
    for c in pezzi:
        out.append(c.crop((int(cx - mezza), max(0, alto - 4), int(cx + mezza), basso)))
    return out


def tavola_animazioni(nome_file, colonne, righe, scala, animazioni, man, linee=False):
    img = senza_verde(Image.open(os.path.join(ORIG, nome_file)))
    if linee:
        img = pulisci_linee(img)
    celle = griglia(img, colonne, righe, linee)
    for nome, (riga, da, a, fps, loop) in animazioni.items():
        fot = ritaglio_comune(img, celle[riga][da:a])
        man[nome] = striscia(nome, fot, scala, fps, loop)


def componenti(img, minimo=400):
    """Riquadri dei disegni separati (sul canale alfa), dall'alto in basso e da sinistra."""
    a = np.array(img)[..., 3] > 0
    from collections import deque
    h, w = a.shape
    visto = np.zeros_like(a)
    out = []
    # su una versione ridotta per velocità
    k = 4
    piccola = a[::k, ::k]
    hv, wv = piccola.shape
    visto = np.zeros_like(piccola)
    for y in range(hv):
        for x in range(wv):
            if piccola[y, x] and not visto[y, x]:
                q = deque([(y, x)])
                visto[y, x] = True
                y0 = y1 = y
                x0 = x1 = x
                n = 0
                while q:
                    cy, cx = q.popleft()
                    n += 1
                    y0, y1, x0, x1 = min(y0, cy), max(y1, cy), min(x0, cx), max(x1, cx)
                    for dy in (-2, -1, 0, 1, 2):
                        for dx in (-2, -1, 0, 1, 2):
                            ny, nx = cy + dy, cx + dx
                            if 0 <= ny < hv and 0 <= nx < wv and piccola[ny, nx] and not visto[ny, nx]:
                                visto[ny, nx] = True
                                q.append((ny, nx))
                if n * k * k >= minimo:
                    out.append((x0 * k, y0 * k, (x1 + 1) * k, (y1 + 1) * k))
    return out


def main():
    man = {}
    # Fase 1, il nido (6 x 5). Il gipeto in piedi è alto circa 240 px nella tavola: in gioco ~118.
    tavola_animazioni("fase1.jpg", 6, 5, 0.5, {
        "f1_attesa": (0, 0, 6, 6, True),
        "f1_grido": (1, 0, 6, 8, False),
        "f1_decollo": (2, 0, 6, 10, False),
        "f1_picchiata": (3, 0, 4, 10, False),
        "f1_impatto": (3, 4, 6, 8, False),
        "f1_piantato": (4, 0, 4, 8, True),
        "f1_lampo": (4, 4, 5, 10, False),
    }, man)
    # Fase 2, il vento (6 x 4), in volo.
    tavola_animazioni("fase2.jpg", 6, 4, 0.5, {
        "f2_volo": (0, 0, 6, 10, True),
        "f2_raffica": (1, 0, 6, 10, True),
        "f2_ventaglio": (2, 0, 4, 8, False),
        "f2_lampo": (2, 4, 5, 10, False),
        "f2_caduta": (3, 0, 6, 8, False),
    }, man)
    # Fase 3, la frana (6 x 5), a terra con l'ala rotta.
    tavola_animazioni("fase3.jpg", 6, 5, 0.5, {
        "f3_cammina": (0, 0, 6, 8, True),
        "f3_balzo": (1, 0, 6, 10, False),
        "f3_grido": (2, 0, 1, 6, False),
        "f3_martello": (2, 1, 2, 6, False),
        "f3_piantato": (2, 2, 4, 6, True),
        "f3_lampo": (2, 4, 5, 10, False),
        "f3_sfinito": (3, 0, 4, 6, True),
        "f3_ultimo_grido": (3, 4, 6, 6, False),
        "f3_sconfitta": (4, 0, 6, 6, False),
    }, man)
    # Proiettili ed effetti (8 x 6, con la griglia disegnata).
    img = pulisci_linee(senza_verde(Image.open(os.path.join(ORIG, "effetti.jpg"))))
    celle = griglia(img, 8, 6, True)
    eff = {
        "masso": (0, 0, 8, 12, True, 0.2),
        "masso_piccolo": (1, 0, 4, 12, True, 0.2),
        "masso_rotto": (1, 4, 8, 12, False, 0.2),
        "penna": (2, 0, 2, 12, True, 0.18),
        "penna_impatto": (2, 2, 5, 12, False, 0.18),
        "sasso": (2, 5, 8, 8, False, 0.18),
        "polvere_cola": (3, 0, 4, 10, True, 0.2),
        "polvere_scoppio": (3, 4, 8, 12, False, 0.25),
        "raffica": (4, 0, 4, 10, True, 0.3),
        "onda_terra": (4, 4, 8, 10, True, 0.22),
        "piuma": (5, 0, 4, 6, True, 0.12),
        "luccichio": (5, 4, 8, 12, True, 0.15),
    }
    for nome, (riga, da, a, fps, loop, sc) in eff.items():
        fot = [img.crop(c) for c in celle[riga][da:a]]
        man[nome] = striscia(nome, fot, sc, fps, loop)
    # Elementi dell'arena: disegni separati, riconosciuti per posizione.
    img = senza_verde(Image.open(os.path.join(ORIG, "elementi.jpg")))
    pezzi = componenti(img)
    W, H = img.size
    def prendi(nome, x0, y0, x1, y1, sc):
        # unisce i disegni che cadono nel riquadro (frazioni della tavola)
        bb = None
        for (a, b, c, d) in pezzi:
            cx, cy = (a + c) / 2 / W, (b + d) / 2 / H
            if x0 <= cx < x1 and y0 <= cy < y1:
                bb = (a, b, c, d) if bb is None else (min(bb[0], a), min(bb[1], b), max(bb[2], c), max(bb[3], d))
        if bb is None:
            print("manca", nome)
            return
        man[nome] = striscia(nome, [img.crop(bb)], sc, 1, False, "arena")
    prendi("nido", 0.0, 0.0, 0.5, 0.33, 0.3)
    prendi("nido_rotto", 0.5, 0.0, 1.0, 0.33, 0.3)
    for i, (x0, x1) in enumerate([(0.0, 0.29), (0.29, 0.53), (0.53, 0.76), (0.76, 1.0)]):
        prendi("frana_%d" % i, x0, 0.33, x1, 0.65, 0.34)
    prendi("ripiano", 0.6, 0.83, 0.77, 1.0, 0.4)
    prendi("stalattiti", 0.77, 0.8, 1.0, 1.0, 0.3)
    # tessere del terreno (fila di cime e fila di pieni)
    for i, (x0, x1) in enumerate([(0.0, 0.11), (0.11, 0.21), (0.21, 0.31), (0.31, 0.41)]):
        prendi("cima_%d" % i, x0, 0.66, x1, 0.8, 0.4)
        prendi("pieno_%d" % i, x0, 0.8, x1, 1.0, 0.4)
    prendi("pendio_su", 0.41, 0.66, 0.6, 0.8, 0.4)
    prendi("pendio_giu", 0.6, 0.66, 0.79, 0.8, 0.4)
    # pezzi: il cristallo nei suoi quattro stati
    img = senza_verde(Image.open(os.path.join(ORIG, "pezzi.jpg")))
    pezzi = componenti(img)
    W, H = img.size
    for i, (x0, x1) in enumerate([(0.54, 0.62), (0.62, 0.69), (0.69, 0.77), (0.77, 0.85)]):
        prendi("cristallo_%d" % i, x0, 0.75, x1, 1.0, 0.3)
    # fondale dell'arena: 860 x 430 (il pavimento della grotta cade a 314 px dall'alto)
    f = Image.open(os.path.join(ORIG, "fondale.jpg")).convert("RGB").resize((860, 430), Image.LANCZOS)
    f.save(os.path.join(OUT, "fondale.png"))
    with open(os.path.join(OUT, "gipeto.json"), "w") as fh:
        json.dump(man, fh, indent=1)
    print(len(man), "animazioni ->", os.path.join(OUT, "gipeto.json"))


if __name__ == "__main__":
    main()
