"""Ritaglia le tavole di Francesco per il livello 2 (Il porto arenato) e prepara i fondali.

Uso: python3 tools/ritaglia_porto.py

Mostri (assets/a_2_porto/originali/*-tavola.jpg, sfondo verde): ogni fila della tavola è divisa
nei suoi fotogrammi cercando le colonne di verde tra una figura e l'altra (le tavole non hanno
una griglia regolare). Ogni fotogramma si allinea sulla sua figura più grande (centro o base),
così le schegge della distruzione non spostano il corpo. Poi riduzione alla misura del gioco,
tavolozza comune per creatura e scrittura in assets/a_2_porto/<creatura>/ e in animazioni.json.

Elementi di scena (elementi-terreni.jpg, elementi-oggetti.jpg): riempimenti ripetibili dei
terreni, cime, bordi laterali, passerelle, decori e oggetti in assets/a_2_porto/scena/; carrello,
lanterna e sfiato animati in assets/a_2_porto/oggetti/ (voce "oggetti" di animazioni.json).

Fondali (sfondo magenta): saline (lontano), porto con le gru (medio), banchina (primo piano),
in strisce ripetibili come quelle di tools/prepara_fondali.py; il bacino di carenaggio
diventa il quadro fisso dell'arena (640x360).
"""
import json
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd

import importlib.util

RADICE = Path(__file__).resolve().parent.parent
ORIG = RADICE / "assets/a_2_porto/originali"
OUT = RADICE / "assets/a_2_porto"

_spec = importlib.util.spec_from_file_location("ritaglia_mostri", RADICE / "tools/ritaglia_mostri.py")
_rm = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_rm)
key = _rm.key

NCOL = 24

# per ogni fila: lista di (animazione, fotogrammi, fps, ciclo); None = fotogramma scartato.
# gruppi: animazioni che condividono il riquadro (devono restare allineate tra loro).
TAVOLE = {
    "tessitore": dict(file="tessitore-tavola.jpg", misura=("h", "appeso", 34), align="center", rows=[
        [("appeso", 4, 4, True)], [("cala", 2, 8, True)], [("morso", 4, 10, False)],
        [("colpito", 2, 12, False)], [("distruzione", 6, 12, False)]],
        gruppi=[["appeso", "cala", "morso", "colpito", "distruzione"]]),
    "geode": dict(file="geode-tavola.jpg", misura=("w", "chiusa", 40), align="bottom", rows=[
        [("chiusa", 1, 1, True), ("parata", 2, 14, False)],
        [("apertura", 3, 10, False), ("aperta", 2, 6, True)],
        [("sparo", 4, 12, False)],
        [("chiusura", 3, 12, False), ("colpito", 2, 14, False)],
        [("distruzione", 6, 12, False)]],
        gruppi=[["chiusa", "parata", "apertura", "aperta", "sparo", "chiusura", "colpito", "distruzione"]]),
    "scolopendra": dict(file="scolopendra-tavola.jpg", misura=("w", "segmento", 40), align="center", rows=[
        [("testa", 1, 1, True), ("testa_aperta", 1, 1, True), ("testa_abbagliata", 1, 1, True), ("testa_vinta", 1, 1, True)],
        [("segmento", 4, 8, True)],
        [("segmento_rotto", 1, 1, True), ("coda", 1, 1, True), ("zampa", 1, 1, True), ("scheggia", 1, 1, True)],
        [("scoppio", 4, 12, False)]],
        gruppi=[["testa", "testa_aperta", "testa_abbagliata", "testa_vinta"], ["segmento", "segmento_rotto", "scoppio"],
                ["coda"], ["zampa"], ["scheggia"]]),
}


def fasce(fg, n):
    """Le n fasce orizzontali con figure, dall'alto."""
    rows = fg.sum(1) > 3
    lab, k = nd.label(nd.binary_closing(rows, iterations=12))
    sl = sorted([s[0] for s in nd.find_objects(lab)], key=lambda s: -(s.stop - s.start))[:n]
    return sorted([(s.start, s.stop) for s in sl])


def colonne(m, n):
    """Divide una fascia in n figure: tra due figure c'è la colonna di verde più larga."""
    occ = m.sum(0) > 1
    lab, k = nd.label(occ)
    seg = [s[0] for s in nd.find_objects(lab)]
    seg = [(s.start, s.stop) for s in seg]
    # unisce i pezzi più vicini finché non restano n figure
    while len(seg) > n:
        gaps = [seg[i + 1][0] - seg[i][1] for i in range(len(seg) - 1)]
        i = int(np.argmin(gaps))
        seg[i:i + 2] = [(seg[i][0], seg[i + 1][1])]
    if len(seg) != n:
        raise SystemExit(f"trovate {len(seg)} figure invece di {n}")
    return seg


def maggiore(alpha):
    lab, k = nd.label(alpha)
    if k == 0:
        return None
    sizes = nd.sum(alpha, lab, range(1, k + 1))
    i = int(np.argmax(sizes)) + 1
    return nd.find_objects(lab)[i - 1]


def ritaglia(nome, cfg):
    a = np.asarray(Image.open(ORIG / cfg["file"]).convert("RGB"))
    rgb, fg = key(a)
    fg = nd.binary_opening(fg, iterations=2) | (fg & nd.binary_dilation(nd.binary_opening(fg, iterations=2), iterations=3))
    pezzi = []  # (anim, fps, loop, rgba, ancora y, ancora x)
    for (y0, y1), row in zip(fasce(fg, len(cfg["rows"])), cfg["rows"]):
        n = sum(c for _, c, _, _ in row)
        segs = colonne(fg[y0:y1], n)
        i = 0
        for anim, cnt, fps, loop in row:
            for _ in range(cnt):
                x0, x1 = segs[i]; i += 1
                m = fg[y0:y1, x0:x1]
                ys, xs = np.nonzero(m)
                yy0, yy1 = y0 + ys.min(), y0 + ys.max() + 1
                pezzo = np.dstack([rgb[yy0:yy1, x0:x1], (fg[yy0:yy1, x0:x1] * 255).astype(np.uint8)])
                b = maggiore(fg[yy0:yy1, x0:x1])
                ax = (b[1].start + b[1].stop) / 2
                ay = b[0].stop if cfg["align"] == "bottom" else (b[0].start + b[0].stop) / 2
                pezzi.append((anim, fps, loop, pezzo, ay, ax, b))
    # scala dalla posa di misura
    modo, rif, quanto = cfg["misura"]
    b = next(p[6] for p in pezzi if p[0] == rif)
    s = quanto / ((b[1].stop - b[1].start) if modo == "w" else (b[0].stop - b[0].start))
    manifest = dict(pivot="bottom-center" if cfg["align"] == "bottom" else "center", animations={})
    piccoli = []
    for gruppo in cfg["gruppi"]:
        sel = [p for p in pezzi if p[0] in gruppo]
        # riquadro comune attorno all'ancora
        sx = max(max(p[5], p[3].shape[1] - p[5]) for p in sel)
        top = max(p[4] for p in sel)
        bot = max(p[3].shape[0] - p[4] for p in sel)
        if cfg["align"] == "center":
            top = bot = max(top, bot)
        W = int(round(2 * sx * s)) // 2 * 2 + 2
        H = int(round((top + bot) * s)) + 2
        for anim, fps, loop, pezzo, ay, ax, _ in sel:
            big = np.zeros((int(top + bot) + 2, int(2 * sx) + 2, 4), np.uint8)
            oy = int(round(top - ay)); ox = int(round(sx - ax))
            big[oy:oy + pezzo.shape[0], ox:ox + pezzo.shape[1]] = pezzo
            im = Image.fromarray(big, "RGBA").convert("RGBa").resize((W, H), Image.BOX).convert("RGBA")
            arr = np.asarray(im).copy()
            arr[..., 3] = np.where(arr[..., 3] >= 110, 255, 0)
            piccoli.append((anim, fps, loop, arr, W, H))
    opachi = np.concatenate([p[3][p[3][..., 3] > 0][:, :3] for p in piccoli])
    uniq = np.unique((opachi >> 3) << 3, axis=0).astype(np.uint8)
    pal = Image.fromarray(uniq.reshape(-1, 1, 3)).quantize(NCOL, method=Image.Quantize.MAXCOVERAGE, kmeans=2)
    strisce = {}
    for anim, fps, loop, arr, W, H in piccoli:
        q = np.asarray(Image.fromarray(arr[..., :3]).quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB"))
        arr = np.dstack([q, arr[..., 3]])
        arr[arr[..., 3] == 0] = 0
        d = strisce.setdefault(anim, dict(fps=fps, loop=loop, w=W, h=H, frames=[]))
        d["frames"].append(arr)
    cartella = OUT / nome
    cartella.mkdir(exist_ok=True)
    for f in cartella.glob("*.png"):
        f.unlink()
    for anim, d in strisce.items():
        Image.fromarray(np.concatenate(d["frames"], axis=1), "RGBA").save(cartella / f"{anim}.png")
        manifest["animations"][anim] = dict(file=f"{nome}/{anim}.png", frames=len(d["frames"]), fps=d["fps"],
                                            loop=d["loop"], frame_w=d["w"], frame_h=d["h"])
    primo = next(iter(strisce.values()))
    manifest["frame_w"] = primo["w"]
    manifest["frame_h"] = primo["h"]
    print(nome, "scala %.3f" % s, {k: (len(v["frames"]), v["w"], v["h"]) for k, v in strisce.items()})
    return manifest


# --- Fondali ----------------------------------------------------------------------

_spec2 = importlib.util.spec_from_file_location("prepara_fondali_funzioni", RADICE / "tools/prepara_fondali.py")


def _funzioni_fondali():
    # prepara_fondali.py lavora appena caricato: ne prendo solo le funzioni leggendo il sorgente
    src = (RADICE / "tools/prepara_fondali.py").read_text()
    src = src.split("\nfor nome, (h, colori")[0]
    ns = {"__file__": str(RADICE / "tools/prepara_fondali.py")}
    exec(compile(src, "prepara_fondali.py", "exec"), ns)
    return ns


_spec3 = importlib.util.spec_from_file_location("togli_magenta", RADICE / "tools/togli_magenta.py")
_tm = importlib.util.module_from_spec(_spec3)
_spec3.loader.exec_module(_tm)

# nome: (altezza in pixel, colori, scurisci, giunzione)
STRISCE = {
    "saline": (300, 40, 0.92, 60),
    "porto_gru": (300, 56, 1.0, 60),
    "banchina": (170, 40, 0.72, 50),
}


def fondali():
    f = _funzioni_fondali()
    dest = OUT / "fondali"
    dest.mkdir(exist_ok=True)
    for nome, (h, colori, scuro, k) in STRISCE.items():
        img = f["togli_magenta"](Image.open(ORIG / f"{nome}.jpg"))
        img = f["riduci"](img, h)
        img = f["ripetibile"](img, k)
        img = f["tavolozza"](img, colori, scuro)
        img, _, _ = _tm.pulisci(img, nome in _tm.PRIMI_PIANI)
        img.save(dest / f"{nome}.png")
        print(nome, img.size)
    bac = Image.open(ORIG / "bacino.jpg").convert("RGB")
    # 16:9 come lo schermo
    bac = bac.resize((640, 360), Image.BOX)
    bac = bac.quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    bac.save(dest / "bacino.png")
    print("bacino", bac.size)


# --- Elementi di scena -------------------------------------------------------------

# (riga0, riga1, col0, col1) nelle tavole, come le trova la ricerca delle figure sul verde
TERRENI = {
    # riempimenti ripetibili
    "sale_a": (85, 497, 167, 580), "sale_b": (85, 497, 626, 1038),
    "fragile_a": (84, 497, 1084, 1497), "fragile_b": (544, 957, 166, 580),
    "pietra_a": (544, 957, 626, 1038), "pietra_b": (544, 957, 1084, 1497),
}
PEZZI_TERRENI = {
    # nome: (riquadro, scala). Nella tavola il primo pezzo di ogni coppia ha il bordo sbriciolato a destra: è il lato
    # destro di un blocco (_dx), il secondo il sinistro (_sx)
    "sale_cima_a": ((1051, 1179, 84, 499), 0.28), "sale_cima_b": ((1207, 1337, 84, 499), 0.28),
    "fragile_cima_a": ((1058, 1167, 624, 1040), 0.28), "fragile_cima_b": ((1214, 1320, 624, 1040), 0.28),
    "pietra_cima_a": ((1058, 1207, 1165, 1580), 0.28), "pietra_cima_b": ((1238, 1351, 1165, 1581), 0.28),
    "sale_dx": ((1374, 1788, 84, 250), 0.28), "sale_sx": ((1374, 1788, 333, 499), 0.28),
    "fragile_dx": ((1374, 1788, 624, 785), 0.28), "fragile_sx": ((1374, 1788, 879, 1040), 0.28),
    "pietra_dx": ((1374, 1788, 1165, 1326), 0.28), "pietra_sx": ((1379, 1788, 1415, 1580), 0.28),
    "pontile": ((1877, 2040, 42, 541), 0.2), "trave_ferro": ((1890, 2022, 583, 1081), 0.2),
    "ponte_nave": ((1872, 2039, 1123, 1622), 0.2), "rotaia": ((2124, 2265, 42, 541), 0.16),
    "bordo_vasca": ((2105, 2265, 583, 1082), 0.16), "trave_bassa": ((2146, 2265, 1123, 1622), 0.17),
}
DECORI = [(2393, 2452, 54, 104), (2370, 2454, 133, 206), (2394, 2454, 236, 292), (2384, 2453, 331, 429),
          (2349, 2455, 454, 589), (2330, 2455, 615, 748), (2368, 2457, 775, 893), (2349, 2453, 921, 1084),
          (2332, 2447, 1100, 1211), (2339, 2454, 1248, 1335), (2365, 2451, 1368, 1433), (2370, 2452, 1541, 1612)]
OGGETTI = {
    "gru": ((64, 972, 56, 780), 0.5), "casotto": ((516, 972, 688, 1132), 0.2),
    "cancello": ((420, 972, 1212, 1520), 0.094), "carico": ((1061, 1488, 916, 1184), 0.116),
    "palo": ((1064, 1488, 1276, 1416), 0.12), "ponte": ((1244, 1488, 52, 844), 0.16),
    "fermo": ((1672, 1996, 1284, 1640), 0.1), "bitta": ((1748, 1996, 1732, 1956), 0.1),
    "cassa": ((1240, 1488, 916, 1184), 0.105),
}


def _pezzo(a, fg, box, margine=6):
    y0, y1, x0, x1 = box
    y0, x0 = max(0, y0 - margine), max(0, x0 - margine)
    y1, x1 = y1 + margine, x1 + margine
    # solo le figure col centro dentro il riquadro originale, non i pezzi dei vicini
    # (le figure si misurano intere, in una finestra più larga)
    Y0, X0 = max(0, y0 - 500), max(0, x0 - 500)
    lab, k = nd.label(fg[Y0:y1 + 500, X0:x1 + 500])
    centri = nd.center_of_mass(lab > 0, lab, range(1, k + 1))
    tieni = [i + 1 for i, (cy, cx) in enumerate(centri)
             if box[0] <= cy + Y0 <= box[1] and box[2] <= cx + X0 <= box[3]]
    m = np.isin(lab[y0 - Y0:y1 - Y0, x0 - X0:x1 - X0], tieni)
    return np.dstack([a[y0:y1, x0:x1], (m * 255).astype(np.uint8)])


def _riduci(rgba, s, colori=40):
    h, w = rgba.shape[:2]
    W, H = max(1, round(w * s)), max(1, round(h * s))
    im = Image.fromarray(rgba, "RGBA").convert("RGBa").resize((W, H), Image.BOX).convert("RGBA")
    arr = np.asarray(im).copy()
    arr[..., 3] = np.where(arr[..., 3] >= 110, 255, 0)
    q = np.asarray(Image.fromarray(arr[..., :3]).quantize(colori, method=Image.Quantize.MEDIANCUT,
                                                         dither=Image.Dither.NONE).convert("RGB"))
    out = np.dstack([q, arr[..., 3]])
    out[out[..., 3] == 0] = 0
    return out


def _ripetibile(a, k):
    """Dissolvenza sui due assi: il riquadro si ripete senza giunture."""
    a = a.astype(np.float32)
    for asse in (1, 0):
        n = a.shape[asse] - k
        t = (np.arange(k) / k).reshape((1, k, 1) if asse == 1 else (k, 1, 1))
        if asse == 1:
            a = np.concatenate([a[:, :k] * t + a[:, n:] * (1 - t), a[:, k:n]], axis=1)
        else:
            a = np.concatenate([a[:k] * t + a[n:] * (1 - t), a[k:n]], axis=0)
    return a.astype(np.uint8)


def _sfuma_dentro(arr, nome):
    """Il lato tagliato dritto dalla tavola si sgrana, così si perde nel riempimento del blocco."""
    h, w = arr.shape[:2]
    caso = np.random.default_rng(7)
    onda = nd.gaussian_filter1d(caso.normal(size=h), 3.0, mode="wrap")
    limite = 9.0 + onda / np.abs(onda).max() * 6.0
    x = np.arange(w)[None, :] if nome.endswith("_dx") else np.arange(w)[::-1][None, :]
    arr = arr.copy()
    arr[x < limite[:, None]] = 0
    return arr


def _solo_cratere(rgba):
    """Dello sfiato restano il cratere e il getto, senza il riquadro di terra che la tavola gli disegna attorno."""
    h, w = rgba.shape[:2]
    y, x = np.mgrid[0:h, 0:w]
    y = y - h + 22  # le tre pose hanno la stessa base
    cratere = ((x - 23.5) / 19.0) ** 2 + ((y - 11.5) / 10.0) ** 2 <= 1.0
    getto = (y < 2) & (nd.uniform_filter((y < -2) * (rgba[..., 3] > 0) * 1.0, 9) > 0.02)
    out = rgba.copy()
    out[~(cratere | getto | (y < -2))] = 0
    return out


def scena():
    dest = OUT / "scena"
    dest.mkdir(exist_ok=True)
    a = np.asarray(Image.open(ORIG / "elementi-terreni.jpg").convert("RGB"))
    rgb, fg = key(a)
    for nome, (y0, y1, x0, x1) in TERRENI.items():
        blocco = a[y0 + 4:y1 - 4, x0 + 4:x1 - 4]
        blocco = _ripetibile(blocco, 40)
        im = Image.fromarray(blocco).resize((112, 112), Image.BOX)
        im = im.quantize(40, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
        im.save(dest / f"{nome}.png")
    for nome, (box, s) in PEZZI_TERRENI.items():
        pezzo = _riduci(_pezzo(rgb, fg, box, 0), s)
        if nome[-3:] in ("_sx", "_dx"):
            pezzo = _sfuma_dentro(pezzo, nome)
        Image.fromarray(pezzo, "RGBA").save(dest / f"{nome}.png")
    for i, box in enumerate(DECORI):
        Image.fromarray(_riduci(_pezzo(rgb, fg, box), 0.25, 24), "RGBA").save(dest / f"decoro_{i:02d}.png")
    a = np.asarray(Image.open(ORIG / "elementi-oggetti.jpg").convert("RGB"))
    rgb, fg = key(a)
    for nome, (box, s) in OGGETTI.items():
        Image.fromarray(_riduci(_pezzo(rgb, fg, box), s), "RGBA").save(dest / f"{nome}.png")
    # oggetti animati (stesso formato delle creature, in animazioni.json sotto "oggetti")
    cartella = OUT / "oggetti"
    cartella.mkdir(exist_ok=True)
    man = dict(pivot="bottom-center", animations={})

    def striscia(anim, quadri, fps, loop):
        h = max(q.shape[0] for q in quadri)
        w = max(q.shape[1] for q in quadri)
        out = np.zeros((h, w * len(quadri), 4), np.uint8)
        for i, q in enumerate(quadri):
            ox = i * w + (w - q.shape[1]) // 2
            out[h - q.shape[0]:, ox:ox + q.shape[1]] = q
        Image.fromarray(out, "RGBA").save(cartella / f"{anim}.png")
        man["animations"][anim] = dict(file=f"oggetti/{anim}.png", frames=len(quadri), fps=fps, loop=loop,
                                       frame_w=w, frame_h=h)

    # il carrello senza il mucchio di sale più alto: Nives ci sta sopra, nel sale
    striscia("carrello", [_riduci(_pezzo(rgb, fg, (668, 972, 1576, 2000)), 0.14)], 1, True)
    striscia("lanterna_spenta", [_riduci(_pezzo(rgb, fg, (1144, 1488, 1508, 1692)), 0.15)], 1, True)
    striscia("lanterna_accesa", [_riduci(_pezzo(rgb, fg, (1144, 1488, 1772, 1956)), 0.15)], 1, True)
    sfi = [(1816, 1996, 52, 408), (1756, 1996, 460, 820), (1588, 1996, 872, 1228)]
    striscia("soffione", [_solo_cratere(_riduci(_pezzo(rgb, fg, b), 0.13)) for b in sfi], 8, False)
    man["frame_w"] = man["animations"]["soffione"]["frame_w"]
    man["frame_h"] = man["animations"]["soffione"]["frame_h"]
    print("scena: fatto")
    return man


if __name__ == "__main__":
    mf = OUT / "animazioni.json"
    manifest = json.loads(mf.read_text()) if mf.exists() else {}
    for nome, cfg in TAVOLE.items():
        manifest[nome] = ritaglia(nome, cfg)
    manifest["oggetti"] = scena()
    mf.write_text(json.dumps(manifest, indent=1, ensure_ascii=False))
    fondali()
