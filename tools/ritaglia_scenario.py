"""Ritaglia le tre tavole di elementi scenici di Francesco (assets/a_1_salina/originali) per il gioco.

Uso: python3 tools/ritaglia_scenario.py

- terreno-tavola.jpg: per ogni materiale una "cima" (striscia con la crosta, ripetibile in
  orizzontale), un "pieno" (riempimento ripetibile nei due sensi) e una piattaforma sottile.
- oggetti-tavola.jpg: scrigni, lanterne, casse, cancello, porta, pilastro, cristalli, staffa
  (le pose di uno stesso oggetto si allineano sulla base, per animarle senza saltelli).
- decori-tavola.jpg: 16 oggetti di scena per i fondali e per il primo piano (griglia 4x4).
Tutto si riduce alla misura del gioco e si porta a una tavolozza limitata, senza retinatura.
"""
from pathlib import Path
import json
import numpy as np
from PIL import Image
from scipy import ndimage as nd

RADICE = Path(__file__).resolve().parent.parent
ORIG = RADICE / "assets/a_1_salina/originali"
OUT = RADICE / "assets/a_1_salina"


def chiave(a, alone=False):
    """Toglie il verde: ritorna RGB senza riflessi verdi e la maschera del disegno.
    Con alone=True toglie anche i bagliori giallo-verdi (luce disegnata sopra il verde)."""
    r, g, b = [a[..., i].astype(int) for i in range(3)]
    sfondo = (g > 140) & (g - np.maximum(r, b) > 60)
    if alone:
        sfondo |= (g > r + 8) & (g > b + 70)
        sfondo |= (g > 185) & (b < 120) & (r > 150) & (g >= r - 15)
    fg = nd.binary_opening(~sfondo, iterations=1)
    out = a.copy()
    mx = np.maximum(r, b)
    out[..., 1] = np.where(fg & (g > mx + 8), mx + 8, g).clip(0, 255).astype(np.uint8)
    return out, fg


def riduci(rgba, scala, colori=32):
    im = Image.fromarray(rgba, "RGBA").convert("RGBa")
    w = max(1, round(im.width * scala)); h = max(1, round(im.height * scala))
    im = np.asarray(im.resize((w, h), Image.BOX).convert("RGBA")).copy()
    im[..., 3] = np.where(im[..., 3] >= 120, 255, 0)
    q = Image.fromarray(im[..., :3]).quantize(colori, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    out = np.dstack([np.asarray(q), im[..., 3]])
    out[out[..., 3] == 0] = 0
    return out


def ripetibile(img, giunta, asse):
    """Dissolvenza sul punto di giunzione: l'immagine si ripete lungo l'asse senza cucitura."""
    a = img.astype(float)
    n = a.shape[asse]
    k = giunta
    if asse == 1:
        testa, coda = a[:, :k], a[:, n - k:]
        t = np.linspace(0, 1, k)[None, :, None]
        mezzo = a[:, k:n - k]
        cuc = coda * (1 - t) + testa * t
        return np.concatenate([mezzo, cuc], axis=1).round().astype(np.uint8)
    testa, coda = a[:k], a[n - k:]
    t = np.linspace(0, 1, k)[:, None, None]
    mezzo = a[k:n - k]
    cuc = coda * (1 - t) + testa * t
    return np.concatenate([mezzo, cuc], axis=0).round().astype(np.uint8)


# --- Terreno ---------------------------------------------------------------------

S_TERRENO = 0.3
# righe della tavola (y0, y1): un materiale per riga
RIGHE = {"sale": (0, 256), "relitto": (256, 512), "miniera": (512, 768), "pietra": (768, 1024), "fragile": (1024, 1280)}
# colonna 1: blocco con la cima (si tolgono i fianchi, si tiene il centro); colonna 2: riempimento
CIMA_X = (110, 660)
PIENO_X = (812, 1492)
PIATTAFORMA_X = (1560, 2280)


def terreno():
    a = np.asarray(Image.open(ORIG / "terreno-tavola.jpg").convert("RGB"))
    rgb, fg = chiave(a)
    cartella = OUT / "terreno"
    cartella.mkdir(parents=True, exist_ok=True)
    info = {}
    for nome, (y0, y1) in RIGHE.items():
        # cima: dalla prima riga disegnata fino in fondo al blocco
        x0, x1 = CIMA_X
        m = fg[y0:y1, x0:x1]
        righe = np.nonzero(m.any(1))[0]
        t0, t1 = y0 + righe.min(), y0 + righe.max() + 1
        cima = np.dstack([rgb[t0:t1, x0:x1], (fg[t0:t1, x0:x1] * 255).astype(np.uint8)])
        cima = riduci(cima, S_TERRENO, 40)
        cima = ripetibile(cima, 14, 1)
        # quanti pixel sopra il bordo della collisione sporge la crosta (prima riga col blocco pieno)
        pieno_col = (cima[..., 3] > 0).mean(1)
        bordo = int(np.argmax(pieno_col > 0.97))
        Image.fromarray(cima, "RGBA").save(cartella / f"{nome}_cima.png")
        # riempimento
        px0, px1 = PIENO_X
        pieno = rgb[y0 + 6:y1 - 6, px0:px1]
        pieno = riduci(np.dstack([pieno, np.full(pieno.shape[:2], 255, np.uint8)]), S_TERRENO, 40)[..., :3]
        # via le colonne ai lati con le colature bianche della cima accanto: ripetute in basso
        # sembravano stalattiti in mezzo alla roccia
        chiari = (pieno.mean(2) > 215).sum(0)
        w = pieno.shape[1]
        molte = nome == "sale"  # solo lì le colature della cima accanto finiscono nel ritaglio
        bordo_sx = np.nonzero(chiari[:50] > 1)[0] if molte else []
        bordo_dx = np.nonzero(chiari[w - 50:] > 1)[0] if molte else []
        sx = bordo_sx.max() + 3 if len(bordo_sx) else 0
        dx = w - 50 + bordo_dx.min() - 3 if len(bordo_dx) else w
        pieno = pieno[:, sx:dx]
        pieno = ripetibile(ripetibile(pieno, 12, 1), 8, 0)
        Image.fromarray(pieno, "RGB").save(cartella / f"{nome}_pieno.png")
        info[nome] = {"cima_h": cima.shape[0], "cima_bordo": bordo}
        # piattaforma sottile (non per il materiale fragile, che ha il sale incrinato al suo posto)
        if nome != "fragile":
            qx0, qx1 = PIATTAFORMA_X
            m = fg[y0:y1, qx0:qx1]
            ys, xs = np.nonzero(m)
            p = np.dstack([rgb[y0 + ys.min():y0 + ys.max() + 1, qx0 + xs.min():qx0 + xs.max() + 1],
                           (m[ys.min():ys.max() + 1, xs.min():xs.max() + 1] * 255).astype(np.uint8)])
            p = riduci(p, S_TERRENO, 32)
            Image.fromarray(p, "RGBA").save(cartella / f"{nome}_piattaforma.png")
            info[nome]["piattaforma_bordo"] = int(np.argmax((p[..., 3] > 0).mean(1) > 0.9))
    # sale incrinato (parete da aprire con una mina)
    inc = rgb[1030:1278, 1540:2300]
    inc = riduci(np.dstack([inc, np.full(inc.shape[:2], 255, np.uint8)]), S_TERRENO, 32)[..., :3]
    inc = ripetibile(ripetibile(inc, 12, 1), 8, 0)
    Image.fromarray(inc, "RGB").save(cartella / "fragile_sale_pieno.png")
    (cartella / "terreno.json").write_text(json.dumps(info, indent=1))
    print("terreno", info)


# --- Oggetti ------------------------------------------------------------------------

# nome: (altezza nel gioco della posa più alta, [riquadri x0, y0, x1, y1 sulla tavola])
OGGETTI = {
    "scrigno": (26, [(30, 40, 230, 245), (285, 40, 485, 245), (530, 40, 745, 245), (785, 40, 1000, 245)]),
    "lanterna": (62, [(60, 268, 200, 500), (315, 268, 460, 500), (570, 268, 740, 500), (825, 268, 995, 500)]),
    "cassa": (40, [(60, 505, 200, 760), (315, 505, 460, 760), (570, 505, 710, 760), (785, 505, 1000, 765), (1095, 505, 1210, 760)]),
    "cancello": (130, [(0, 762, 255, 1015), (258, 762, 510, 1015)]),
    "porta": (132, [(540, 790, 740, 1015), (780, 790, 1010, 1025)]),
    "pilastro": (64, [(1090, 770, 1215, 1015)]),
    "cristalli_piccoli": (18, [(45, 1125, 215, 1272)]),
    "cristalli_grandi": (34, [(280, 1060, 490, 1272)]),
    "cartello": (40, [(560, 1070, 720, 1270)]),
    "coffa": (70, [(840, 1035, 975, 1270)]),
    "corda": (130, [(1120, 1015, 1185, 1270)]),
    "staffa": (30, [(1310, 1060, 1505, 1255)]),
}


def oggetti():
    a = np.asarray(Image.open(ORIG / "oggetti-tavola.jpg").convert("RGB"))
    rgb, fg = chiave(a, alone=True)
    cartella = OUT / "oggetti"
    cartella.mkdir(parents=True, exist_ok=True)
    info = {}
    for nome, (altezza, riquadri) in OGGETTI.items():
        pose = []
        for x0, y0, x1, y1 in riquadri:
            m = fg[y0:y1, x0:x1].copy()
            # tiene solo i pezzi grandi (niente briciole di altri oggetti vicini)
            lab, n = nd.label(nd.binary_dilation(m, iterations=3))
            if n > 1:
                tot = nd.sum(m, lab, range(1, n + 1))
                tieni = np.isin(lab, [i + 1 for i, t in enumerate(tot) if t > tot.max() * 0.04])
                m &= tieni
            ys, xs = np.nonzero(m)
            # centro: quello della metà bassa (il corpo dell'oggetto, non le parti che si muovono)
            basso = ys > ys.min() + (ys.max() - ys.min()) * 0.5
            cx = xs[basso].mean() if basso.any() else xs.mean()
            pose.append((rgb[y0:y1, x0:x1], m, ys.max(), cx, ys.max() - ys.min() + 1))
        s = altezza / max(p[4] for p in pose)
        meta_w = max(max(p[3] - np.nonzero(p[1])[1].min(), np.nonzero(p[1])[1].max() - p[3]) for p in pose) + 2
        alto = max(p[2] - np.nonzero(p[1])[0].min() for p in pose) + 2
        fotogrammi = []
        for img, m, fondo, cx, _ in pose:
            W = int(2 * meta_w); H = int(alto)
            tela = np.zeros((H, W, 4), np.uint8)
            ox = int(round(meta_w - cx)); oy = int(H - 1 - fondo)
            ys, xs = np.nonzero(m)
            ty, tx = ys + oy, xs + ox
            ok = (ty >= 0) & (ty < H) & (tx >= 0) & (tx < W)
            tela[ty[ok], tx[ok], :3] = img[ys[ok], xs[ok]]
            tela[ty[ok], tx[ok], 3] = 255
            fotogrammi.append(riduci(tela, s, 32))
        striscia = np.concatenate(fotogrammi, axis=1)
        Image.fromarray(striscia, "RGBA").save(cartella / f"{nome}.png")
        info[nome] = {"fotogrammi": len(fotogrammi), "w": fotogrammi[0].shape[1], "h": fotogrammi[0].shape[0]}
    (cartella / "oggetti.json").write_text(json.dumps(info, indent=1))
    print("oggetti", {k: (v["w"], v["h"], v["fotogrammi"]) for k, v in info.items()})


# --- Decori ---------------------------------------------------------------------------

DECORI = [["prua", "poppa", "barca", "albero"], ["costole", "teschio", "vertebre", "ancora"],
          ["guglie", "catene", "barili", "cristalli"], ["rocce_scure", "catene_appese", "assi", "erba"]]
S_DECORI = 0.33


def decori():
    a = np.asarray(Image.open(ORIG / "decori-tavola.jpg").convert("RGB"))
    rgb, fg = chiave(a)
    cartella = OUT / "decori"
    cartella.mkdir(parents=True, exist_ok=True)
    c = a.shape[0] // 4
    info = {}
    for r, fila in enumerate(DECORI):
        for k, nome in enumerate(fila):
            m = fg[r * c:(r + 1) * c, k * c:(k + 1) * c]
            ys, xs = np.nonzero(m)
            img = rgb[r * c:(r + 1) * c, k * c:(k + 1) * c]
            rgba = np.dstack([img, (m * 255).astype(np.uint8)])[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
            out = riduci(rgba, S_DECORI, 40)
            Image.fromarray(out, "RGBA").save(cartella / f"{nome}.png")
            info[nome] = [out.shape[1], out.shape[0]]
    (cartella / "decori.json").write_text(json.dumps(info, indent=1))
    print("decori", info)


if __name__ == "__main__":
    terreno()
    oggetti()
    decori()
