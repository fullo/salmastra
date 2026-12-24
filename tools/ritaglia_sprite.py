#!/usr/bin/env python3
"""Ritaglia i fotogrammi di Nives dalle tavole generate (sfondo verde) e crea
una striscia PNG per animazione, con i piedi allineati in basso al centro.

Uso: python3 tools/ritaglia_sprite.py   (dalla cartella del progetto)
"""
import json
import os
import numpy as np
from PIL import Image
from scipy import ndimage

ORIG = "assets/nives/originali"
OUT = "assets/nives"
ALTEZZA_IN_PIEDI = 60   # pixel di Nives in piedi nel gioco (schermo 640x360)
DIAMETRO_SFERA = 38     # pixel della sfera nel gioco

# tavola -> righe -> [(nome animazione, primo, ultimo, fps, ciclo)]
TAVOLE = {
    "tavola-movimenti": [
        (4, [("ferma", 1, 1, 1, True), ("ferma_mira", 2, 2, 1, True)]),
        (8, [("corsa", 0, 7, 14, True)]),
        (4, [("salto", 0, 3, 8, False)]),
        (3, [("balzo", 0, 2, 14, False)]),
        (5, [("muro", 0, 1, 6, True), ("salto_muro", 2, 4, 12, False)]),
    ],
    "tavola-mira-sparo": [
        (5, [("mira", 0, 4, 1, False)]),
        (3, [("spara", 0, 2, 18, True)]),
        (8, [("corsa_spara", 0, 7, 12, True)]),
        (2, [("colpita", 0, 1, 8, False)]),
    ],
    "tavola-raccolta": [
        (5, [("raccolta", 0, 4, 24, False)]),
        (8, [("rotola", 0, 7, 16, True)]),
        (3, [("colpo", 0, 2, 12, False)]),
        (3, [("lascia_mina", 0, 2, 10, False)]),
    ],
}
SFERA = {"rotola", "colpo"}
# La corsa che spara, in ordine di passo: appoggio, passaggio, spinta, volo, due volte (la posa 5 ripete il passaggio).
ORDINE_CORSA_SPARA = (2, 1, 4, 0, 3, 7, 4, 6)


def maschera(a):
    r, g, b = a[..., 0].astype(int), a[..., 1].astype(int), a[..., 2].astype(int)
    sfondo = np.array([73, 121, 72])
    dist = np.sqrt(((a[..., :3].astype(int) - sfondo) ** 2).sum(-1))
    verdastro = (g > r + 18) & (g > b + 18)
    return (dist > 55) & ~verdastro


def tratti(proiezione, soglia, unisci):
    pieni = proiezione > soglia
    runs, i = [], 0
    while i < len(pieni):
        if pieni[i]:
            j = i
            while j < len(pieni) and pieni[j]:
                j += 1
            runs.append([i, j])
            i = j
        else:
            i += 1
    out = []
    for r in runs:
        if out and r[0] - out[-1][1] < unisci:
            out[-1][1] = r[1]
        else:
            out.append(r)
    return [r for r in out if r[1] - r[0] > 6]


def riduci_a(runs, n):
    runs = [list(r) for r in runs]
    while len(runs) > n:
        gaps = [runs[i + 1][0] - runs[i][1] for i in range(len(runs) - 1)]
        k = int(np.argmin(gaps))
        runs[k] = [runs[k][0], runs[k + 1][1]]
        del runs[k + 1]
    return runs


def dividi_fino_a(runs, proiezione, n, margine=30):
    """Se due file si toccano, divide la banda più alta nel suo punto più vuoto."""
    runs = [list(r) for r in runs]
    while len(runs) < n:
        k = max(range(len(runs)), key=lambda i: runs[i][1] - runs[i][0])
        a, b = runs[k]
        m = a + margine + int(np.argmin(proiezione[a + margine:b - margine]))
        runs[k:k + 1] = [[a, m], [m, b]]
    return runs


def chiudi_fori(m, rgb, fondo, massimo=60):
    """I grigi del fucile somigliano al verde spento del fondo: i fori chiusi dentro la figura si
    riempiono se sono piccoli, o se il loro colore non è davvero quello del fondo."""
    et, n = ndimage.label(~m)
    if n == 0:
        return m
    ids = range(1, n + 1)
    aree = ndimage.sum(~m, et, ids)
    dist = np.sqrt(((rgb.astype(float) - np.array(fondo, float)) ** 2).sum(-1))
    lontani = ndimage.mean(dist, et, ids) > 14
    esterni = set(np.unique(np.concatenate([et[0], et[-1], et[:, 0], et[:, -1]])))
    pieni = [i for i in ids if i not in esterni and (aree[i - 1] <= massimo or lontani[i - 1])]
    return m | np.isin(et, pieni)


def senza_alone(rgb, m, fondo):
    """Toglie il verde del fondo mescolato ai pixel del contorno (due pixel di spessore)."""
    c = rgb.astype(float)
    f = np.array(fondo, float)
    bordo = m & ~ndimage.binary_erosion(m, iterations=2)
    # quanto fondo c'è nel pixel: l'eccesso di verde rispetto a quello del fondo pieno
    ecc = np.clip(c[..., 1] - np.maximum(c[..., 0], c[..., 2]), 0, None) / max(1.0, f[1] - max(f[0], f[2]))
    k = np.clip(ecc, 0, 0.85)[..., None]
    pulito = np.clip((c - k * f) / (1 - k), 0, 255)
    c = np.where(bordo[..., None], pulito, c)
    # quel che resta: nei colori di Nives (bronzo, sabbia, prugna) il verde non supera mai il rosso
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    sporco = bordo & (g > 0.86 * r) & (g > b)
    c[..., 1] = np.where(sporco, np.maximum(0.74 * r, b), np.where(m & (g > r) & (g > b), np.maximum(r, b), g))
    return c.astype(np.uint8)


def ritaglia(img, m, x0, x1, y0, y1):
    rgb = np.array(img.convert("RGB"))[y0:y1, x0:x1]
    fondo = img.convert("RGB").getpixel((3, 3))
    sub = chiudi_fori(m[y0:y1, x0:x1], rgb, fondo)
    rgb = senza_alone(rgb, sub, fondo)
    ys, xs = np.nonzero(sub)
    bx0, bx1, by0, by1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    rgba = np.dstack([rgb, np.where(sub, 255, 0).astype(np.uint8)])
    return Image.fromarray(rgba[by0:by1, bx0:bx1])


def scala(im, f):
    w, h = max(1, round(im.width * f)), max(1, round(im.height * f))
    # premoltiplica per evitare aloni verdi, poi soglia netta dell'alfa
    a = np.array(im).astype(float)
    a[..., :3] *= a[..., 3:4] / 255.0
    pm = Image.fromarray(a.astype(np.uint8)).resize((w, h), Image.LANCZOS)
    p = np.array(pm).astype(float)
    al = p[..., 3:4]
    p[..., :3] = np.where(al > 0, p[..., :3] * 255.0 / np.maximum(al, 1), 0)
    p[..., 3] = np.where(p[..., 3] > 110, 255, 0)
    return Image.fromarray(np.clip(p, 0, 255).astype(np.uint8))


def centro_x(im, sfera):
    a = np.array(im)[..., 3] > 0
    h = a.shape[0]
    fascia = a if sfera else a[int(h * 0.12):int(h * 0.55)]
    ys, xs = np.nonzero(fascia)
    return float(np.median(xs)) if len(xs) else im.width / 2


def senza_pezzi_in_cima(im):
    """Toglie i frammenti della fila di sopra rimasti sul bordo alto, staccati dalla figura."""
    a = np.array(im)
    et, n = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
    grande = 1 + int(np.argmax(ndimage.sum(et > 0, et, range(1, n + 1))))
    for i in range(1, n + 1):
        if i != grande and np.nonzero(et == i)[0].min() < a.shape[0] * 0.08:
            a[et == i] = 0
    im = Image.fromarray(a)
    return im.crop(im.getbbox())


def leggi_tavole():
    """Tutti i fotogrammi delle tavole, alla misura originale: nome -> (fotogrammi, fps, ciclo)."""
    fotogrammi = {}
    for nome, righe in TAVOLE.items():
        img = Image.open(f"{ORIG}/{nome}.jpg").convert("RGB")
        a = np.array(img)
        m = maschera(a)
        bande = riduci_a(tratti(m.sum(1), 2, 5), len(righe))
        bande = dividi_fino_a(bande, m.sum(1), len(righe))
        assert len(bande) == len(righe), (nome, bande)
        for (attese, anims), (y0, y1) in zip(righe, bande):
            y0, y1 = max(0, y0 - 4), min(a.shape[0], y1 + 4)
            pc = m[y0:y1].sum(0)
            col = riduci_a(tratti(pc, 0, 10), attese)
            col = dividi_fino_a(col, pc, attese, 25)
            assert len(col) == attese, (nome, y0, col)
            ritagli = [ritaglia(img, m, max(0, c0 - 2), c1 + 2, y0, y1) for c0, c1 in col]
            for anim, i0, i1, fps, ciclo in anims:
                fotogrammi[anim] = (ritagli[i0:i1 + 1], fps, ciclo)
    f, fps, ciclo = fotogrammi["corsa_spara"]
    fotogrammi["corsa_spara"] = ([f[k] for k in ORDINE_CORSA_SPARA], fps, ciclo)
    f, fps, ciclo = fotogrammi["muro"]
    fotogrammi["muro"] = ([senza_pezzi_in_cima(k) for k in f], fps, ciclo)
    return fotogrammi


def main():
    os.makedirs(OUT, exist_ok=True)
    fotogrammi = leggi_tavole()
    # scala: Nives in piedi (fotogramma "ferma") e la sfera che rotola
    altezza_rif = fotogrammi["ferma"][0][0].height
    diam_rif = float(np.median([f.height for f in fotogrammi["rotola"][0]]))
    s = ALTEZZA_IN_PIEDI / altezza_rif
    s_sfera = DIAMETRO_SFERA / diam_rif

    # la mina: l'oggetto più a destra nell'ultimo fotogramma di "lascia_mina"
    ultimo = np.array(fotogrammi["lascia_mina"][0][-1])
    colonne = tratti((ultimo[..., 3] > 0).sum(0), 0, 3)
    mx0, mx1 = colonne[-1]
    mina = Image.fromarray(ultimo[:, mx0:mx1])
    bb = mina.getbbox()
    scala(mina.crop(bb), s).save(f"{OUT}/mina.png")

    manifesto = {}
    for anim, (frames, fps, ciclo) in fotogrammi.items():
        n = len(frames)
        scalati = []
        for i, f in enumerate(frames):
            if anim in SFERA:
                k = s_sfera
            elif anim == "raccolta":
                k = s + (s_sfera - s) * (i / max(1, n - 1)) ** 2
            else:
                k = s
            scalati.append(scala(f, k))
        sfera = anim in SFERA
        cx = [centro_x(f, sfera) for f in scalati]
        sx = max(max(c, f.width - c) for c, f in zip(cx, scalati))
        w = int(np.ceil(sx * 2)) + 2
        h = max(f.height for f in scalati)
        striscia = Image.new("RGBA", (w * n, h), (0, 0, 0, 0))
        for i, (f, c) in enumerate(zip(scalati, cx)):
            x = i * w + int(round(w / 2 - c))
            y = h - f.height
            if sfera:
                y = (h - f.height) // 2
            striscia.paste(f, (x, y), f)
        striscia.save(f"{OUT}/{anim}.png")
        manifesto[anim] = {"fotogrammi": n, "larghezza": w, "altezza": h, "fps": fps, "ciclo": ciclo, "sfera": sfera}
    with open(f"{OUT}/animazioni.json", "w") as fh:
        json.dump(manifesto, fh, indent=1, ensure_ascii=False)
    for k, v in manifesto.items():
        print(k, v)


if __name__ == "__main__":
    main()
