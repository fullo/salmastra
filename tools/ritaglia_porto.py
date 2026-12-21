"""Ritaglia le tavole di Francesco per il livello 2 (Il porto arenato) e prepara i fondali.

Uso: python3 tools/ritaglia_porto.py   (dopo tools/disegna_porto.py, che disegna gli oggetti)

Mostri (assets/porto/originali/*-tavola.jpg, sfondo verde): ogni fila della tavola è divisa
nei suoi fotogrammi cercando le colonne di verde tra una figura e l'altra (le tavole non hanno
una griglia regolare). Ogni fotogramma si allinea sulla sua figura più grande (centro o base),
così le schegge della distruzione non spostano il corpo. Poi riduzione alla misura del gioco,
tavolozza comune per creatura e scrittura in assets/porto/<creatura>/ e in animazioni.json
(le voci degli oggetti disegnati da disegna_porto.py restano).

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
ORIG = RADICE / "assets/porto/originali"
OUT = RADICE / "assets/porto"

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
        img.save(dest / f"{nome}.png")
        print(nome, img.size)
    bac = Image.open(ORIG / "bacino.jpg").convert("RGB")
    # 16:9 come lo schermo
    bac = bac.resize((640, 360), Image.BOX)
    bac = bac.quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    bac.save(dest / "bacino.png")
    print("bacino", bac.size)


if __name__ == "__main__":
    mf = OUT / "animazioni.json"
    manifest = json.loads(mf.read_text()) if mf.exists() else {}
    for nome, cfg in TAVOLE.items():
        manifest[nome] = ritaglia(nome, cfg)
    mf.write_text(json.dumps(manifest, indent=1, ensure_ascii=False))
    fondali()
