"""Prepara la grafica del bioma B (montagna) dalle immagini di Francesco in assets/b_1_montagna/originali.

Uso: python3 tools/prepara_montagna.py   (i nemici comuni li ritaglia tools/ritaglia_montagna.py)

Uscite:
- assets/b_1_montagna/fondali/*.png: cielo, catena lontana, pendii coi tornanti, rocce vicine,
  cresta (fondo dell'arena della Testuggine). Strisce ripetibili in orizzontale.
- assets/b_1_montagna/terreno/<materiale>_cima.png, _pieno.png e terreno.json, lette da
  shaders/roccia.gdshader come le tavole dei livelli del bioma A: roccia (cima di sale),
  sentiero (terra battuta), frana (terreno crepato che cede), muro (muretto a secco), fondo scuro.
- assets/b_1_montagna/testuggine/: pezzi e momenti della Testuggine della Frana.
Le tavole di terreno sono griglie di 8 colonne (7 righe la roccia, 6 il sentiero).
"""
from pathlib import Path
import importlib.util
import json
import numpy as np
from PIL import Image
from scipy import ndimage as nd

RADICE = Path(__file__).resolve().parent.parent
ORIG = RADICE / "assets/b_1_montagna/originali"
OUT = RADICE / "assets/b_1_montagna"

_spec = importlib.util.spec_from_file_location("prepara_livello3", RADICE / "tools/prepara_livello3.py")
p3 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(p3)


class Griglia:
    """Tavola a griglia regolare (colonne x righe), sfondo verde."""

    def __init__(self, file, colonne, righe, alone=True):
        a = np.asarray(Image.open(ORIG / file).convert("RGB"))
        self.rgb, self.fg = p3.chiave(a, alone)
        self.cw = a.shape[1] / colonne
        self.ch = a.shape[0] / righe

    def cella(self, r, c, stretta=True):
        y0, y1 = int(r * self.ch), int((r + 1) * self.ch)
        x0, x1 = int(c * self.cw), int((c + 1) * self.cw)
        m = self.fg[y0:y1, x0:x1].copy()
        lab, n = nd.label(nd.binary_dilation(m, iterations=2))
        if n > 1:
            tot = nd.sum(m, lab, range(1, n + 1))
            m &= np.isin(lab, [i + 1 for i, t in enumerate(tot) if t > tot.max() * 0.05])
        rgba = np.dstack([self.rgb[y0:y1, x0:x1], (m * 255).astype(np.uint8)])
        if not stretta:
            return rgba
        ys, xs = np.nonzero(m)
        return rgba[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


S = 0.42  # una cella (~150 px disegnati) diventa ~63 px: poco più di due unità, come nel bioma A


def _pieno(celle, taglio=6):
    return p3.pieno_da(celle, S, taglio)


def terreno():
    roccia = Griglia("tavola-roccia.jpg", 8, 7)
    sentiero = Griglia("tavola-sentiero.jpg", 8, 6)
    cartella = OUT / "terreno"
    cartella.mkdir(parents=True, exist_ok=True)
    info = {}

    def salva_cima(nome, celle, pieno, giunta=10):
        cima = p3.affianca(celle)
        cima = p3.riduci(cima, S, colori=40)
        cima = p3.ripetibile(cima, giunta, 1)
        bordo = min(p3.bordo_pieno(cima), 6)
        Image.fromarray(cima, "RGBA").save(cartella / f"{nome}_cima.png")
        Image.fromarray(pieno, "RGB").save(cartella / f"{nome}_pieno.png")
        info[nome] = {"cima_h": cima.shape[0], "cima_bordo": bordo}

    def stringi(c, lato=6):
        return c[:, lato:c.shape[1] - lato]

    strati = _pieno([roccia.cella(3, c) for c in range(4)])
    # roccia: crosta di sale (riga 0, colonne centrali) sugli strati con le vene di sale (riga 3)
    salva_cima("roccia", [stringi(roccia.cella(0, 1)), stringi(roccia.cella(0, 2)), stringi(roccia.cella(0, 1))[:, ::-1]], strati)
    # sentiero: terra battuta (tavola sentiero, riga 0) sugli stessi strati
    salva_cima("sentiero", [stringi(sentiero.cella(0, 1)), stringi(sentiero.cella(0, 2))], strati)
    # frana: terreno crepato che sta per cedere (riga 3, colonne 0-1), riempimento crepato
    salva_cima("frana", [stringi(sentiero.cella(3, 0)), stringi(sentiero.cella(3, 1))],
               _pieno([sentiero.cella(3, 0), sentiero.cella(3, 3)], taglio=24))
    # muretto a secco (riga 1, colonne 0-1) come riempimento, cima di sentiero
    salva_cima("muro", [stringi(sentiero.cella(0, 2)), stringi(sentiero.cella(0, 1))],
               _pieno([sentiero.cella(1, 0), sentiero.cella(1, 1)], taglio=10))
    # fondi scuri: roccia profonda coi cristalli (riga 3, colonne 4-7) e pareti di fondo (riga 6)
    Image.fromarray(_pieno([roccia.cella(3, c) for c in range(4, 8)]), "RGB").save(cartella / "profonda_pieno.png")
    Image.fromarray(_pieno([roccia.cella(6, c) for c in range(4)]), "RGB").save(cartella / "scura_pieno.png")
    # ghiaione (riga 2, colonne 4-6): pieno e cima
    salva_cima("ghiaione", [stringi(sentiero.cella(2, 6)), stringi(sentiero.cella(2, 5))],
               _pieno([sentiero.cella(2, 6), sentiero.cella(2, 5)], taglio=30))
    (cartella / "terreno.json").write_text(json.dumps(info, indent=1))
    print("terreno", info)
    # decori dalla roccia (riga 0, colonne 5-7: erba secca, cristalli, sassi)
    dec = OUT / "decori"
    dec.mkdir(exist_ok=True)
    for nome, (r, c) in {"erba": (0, 5), "cristalli": (0, 6), "sassi": (0, 7)}.items():
        Image.fromarray(p3.riduci(roccia.cella(r, c), S * 0.8, colori=24), "RGBA").save(dec / f"{nome}.png")


def _togli_verde(img):
    a = np.asarray(img.convert("RGB"))
    rgb, fg = p3.chiave(a, alone=True)
    return Image.fromarray(np.dstack([rgb, (fg * 255).astype(np.uint8)]), "RGBA")


# nome: (file, altezza, colori, scurisci, giunzione, verde)
FONDALI = {
    "cielo": ("fondale-cielo.jpg", 360, 48, 1.0, 40, False),
    "catena": ("fondale-catena.jpg", 300, 48, 0.96, 40, True),
    "pendii": ("fondale-pendii.jpg", 300, 56, 0.92, 50, True),
    "rocce": ("fondale-rocce.jpg", 200, 48, 0.78, 40, True),
    "cresta": ("fondale-cresta.jpg", 360, 64, 1.0, 40, False),
}


def fondali():
    spec = importlib.util.spec_from_file_location("pf", RADICE / "tools/prepara_fondali.py")
    src = (RADICE / "tools/prepara_fondali.py").read_text().split("\nfor nome, (h, colori")[0]
    f = {"__file__": str(RADICE / "tools/prepara_fondali.py")}
    exec(compile(src, "prepara_fondali.py", "exec"), f)
    dest = RADICE / "assets/b_1_montagna/fondali"
    dest.mkdir(parents=True, exist_ok=True)
    for nome, (file, h, colori, scuro, k, verde) in FONDALI.items():
        img = Image.open(ORIG / file)
        img = _togli_verde(img) if verde else img.convert("RGBA")
        img = f["riduci"](img, h)
        img = f["ripetibile"](img, k)
        img = f["tavolozza"](img, colori, scuro)
        if verde:  # il verde rimasto dopo la riduzione dei colori diventa trasparente
            a = np.array(img.convert("RGBA"))
            c = a.astype(int)
            a[c[..., 1] > np.maximum(c[..., 0], c[..., 2]) * 1.25 + 15, 3] = 0
            img = Image.fromarray(a)
        img.save(dest / f"{nome}.png")
        print(nome, img.size)


# --- Testuggine della Frana ----------------------------------------------------------------

def testuggine():
    """Fotogrammi interi dalla tavola dei momenti speciali (griglia 6x4) e i massi dalla tavola dei
    pezzi. Ogni fotogramma allineato sulla base della figura; riduzione comune."""
    spec = importlib.util.spec_from_file_location("rm", RADICE / "tools/ritaglia_montagna.py")
    rm = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(rm)
    rp = rm.rp
    rp.ORIG = ORIG
    rp.OUT = OUT
    cfg = dict(file="testuggine-momenti.jpg", misura=("h", "attesa", 96), align="bottom", rows=[
        [("risveglio", 5, 8, False), ("attesa", 1, 1, True)],
        [("scuote", 6, 10, False)],
        [("chiusura", 1, 1, False), ("rotola", 2, 14, True), ("ribalta", 1, 1, False), ("ribaltata", 2, 6, True)],
        [("sconfitta", 6, 7, False)]],
        gruppi=[["risveglio", "attesa", "scuote", "chiusura", "rotola", "ribalta", "ribaltata", "sconfitta"]])
    man = {"testuggine": rp.ritaglia("testuggine", cfg)}
    # massi dalla tavola dei pezzi: le sei figure nella fascia a destra (due per misura)
    a = np.asarray(Image.open(ORIG / "testuggine-pezzi.jpg").convert("RGB"))
    rgb, fg = p3.chiave(a, alone=True)
    y0, y1, x0, x1 = 400, 500, 730, 1240
    lab, n = nd.label(fg[y0:y1, x0:x1])
    figure = [s for s in nd.find_objects(lab) if (s[0].stop - s[0].start) > 25]
    figure.sort(key=lambda s: s[1].start)
    cart = OUT / "testuggine"
    for i, (nome, scala) in enumerate([("masso_grande", 0.42), ("masso_medio", 0.42), ("masso_piccolo", 0.42)]):
        s = figure[i * 2]
        pezzo = np.dstack([rgb[y0:y1, x0:x1][s], (fg[y0:y1, x0:x1][s] * 255).astype(np.uint8)])
        Image.fromarray(p3.riduci(pezzo, scala, colori=24), "RGBA").save(cart / f"{nome}.png")
    # ghiaia (3 fotogrammi) e polvere: in basso a destra
    for nome, box in {"ghiaia": (500, 620, 890, 1320), "polvere": (620, 740, 890, 1320)}.items():
        yy0, yy1, xx0, xx1 = box
        lab, n = nd.label(nd.binary_dilation(fg[yy0:yy1, xx0:xx1], iterations=14))
        gruppi = sorted(nd.find_objects(lab), key=lambda s: s[1].start)
        gruppi = [g for g in gruppi if (g[1].stop - g[1].start) > 40][:3]
        fotogrammi = []
        for g in gruppi:
            pezzo = np.dstack([rgb[yy0:yy1, xx0:xx1][g], (fg[yy0:yy1, xx0:xx1][g] * 255).astype(np.uint8)])
            fotogrammi.append(p3.riduci(pezzo, 0.3, colori=16))
        h = max(f.shape[0] for f in fotogrammi); w = max(f.shape[1] for f in fotogrammi)
        striscia = np.zeros((h, w * len(fotogrammi), 4), np.uint8)
        for i, f in enumerate(fotogrammi):
            striscia[h - f.shape[0]:, i * w + (w - f.shape[1]) // 2:i * w + (w - f.shape[1]) // 2 + f.shape[1]] = f
        Image.fromarray(striscia, "RGBA").save(cart / f"{nome}.png")
        man["testuggine"]["animations"][nome] = {"file": f"testuggine/{nome}.png", "frames": len(fotogrammi), "fps": 10,
                                                 "loop": False, "frame_w": w, "frame_h": h}
    (cart / "animazioni.json").write_text(json.dumps(man, indent=1))


# --- Passerelle e oggetti di scena ---------------------------------------------------------

def _figure(file):
    """Figure isolate sul verde: (rgb, fg, etichette, riquadri)."""
    a = np.asarray(Image.open(ORIG / file).convert("RGB"))
    rgb, fg = p3.chiave(a, alone=True)
    lab, n = nd.label(nd.binary_dilation(fg, iterations=4))
    return rgb, fg, lab, nd.find_objects(lab)


def _prendi(fig, x, y):
    """La figura che contiene il punto (x, y) della tavola, come RGBA ritagliato."""
    rgb, fg, lab, boxes = fig
    i = lab[y, x]
    if i == 0:
        raise SystemExit(f"nessuna figura in {x},{y}")
    s = boxes[i - 1]
    m = (lab[s] == i) & fg[s]
    return np.dstack([rgb[s], (m * 255).astype(np.uint8)])


# punti (x, y) dentro ogni figura, letti sulle tavole di Francesco
OGGETTI_MONTAGNA = {
    "lanterna_spenta": (109, 265), "lanterna_1": (329, 265), "lanterna_2": (548, 265), "lanterna_3": (766, 265),
    "ometto_basso": (982, 352), "ometto_alto": (1203, 297), "palo": (1433, 293),
    "masso_grande_1": (146, 686), "masso_grande_2": (440, 686), "masso_grande_3": (728, 686), "masso_grande_4": (1020, 686),
    "mucchio": (1459, 702),
    "masso_medio_1": (109, 1019), "masso_medio_2": (327, 1013), "masso_medio_3": (546, 1012), "masso_medio_4": (766, 1019),
    "masso_piccolo_1": (987, 1034), "masso_piccolo_2": (1203, 1034),
    "cespuglio": (108, 1287), "arbusto": (323, 1291), "teschio": (549, 1297), "cristalli_1": (768, 1311),
    "cristalli_2": (982, 1296), "cristalli_3": (1202, 1283), "cassa_rotta": (1425, 1294), "corda": (1642, 1310),
    "scrigno": (146, 1622), "scrigno_aperto": (439, 1613),
    "valanga_1": (109, 1935), "valanga_2": (328, 1935), "valanga_3": (547, 1935), "valanga_4": (766, 1935),
    "pezzo_canna": (109, 2229), "pezzo_tamburo": (326, 2226), "pezzo_nucleo": (549, 2234), "icona_valanga": (768, 2228),
}
IMPATTO_VALANGA = [(880, 1095), (1095, 1310), (1310, 1530), (1530, 1752)]  # colonne x0, x1 (righe 1830-2060)
PASSERELLE = {  # (riga, colonne) nella griglia 8x6 da 292 pixel
    "passerella": (0, (0, 1, 2, 3)), "ponte_corda": (1, (1, 2, 3)),
}


def scena():
    ogg = OUT / "oggetti"
    ogg.mkdir(exist_ok=True)
    fig = _figure("tavola-oggetti.jpg")
    info = {}
    scala = 0.2  # le figure da ~200 px diventano ~40 px
    for nome, (x, y) in OGGETTI_MONTAGNA.items():
        s = scala * (0.6 if nome.startswith("valanga") else 1.0)
        img = p3.riduci(_prendi(fig, x, y), s, colori=24)
        Image.fromarray(img, "RGBA").save(ogg / f"{nome}.png")
        info[nome] = list(img.shape[1::-1])
    # impatto della Valanga: striscia di 4 fotogrammi allineati in basso
    rgb, fg = fig[0], fig[1]
    fot = []
    for x0, x1 in IMPATTO_VALANGA:
        m = fg[1830:2060, x0:x1]
        ys, xs = np.nonzero(m)
        s = (slice(1830 + ys.min(), 1830 + ys.max() + 1), slice(x0 + xs.min(), x0 + xs.max() + 1))
        fot.append(p3.riduci(np.dstack([rgb[s], (fg[s] * 255).astype(np.uint8)]), scala * 0.7, colori=16))
    h = max(f.shape[0] for f in fot); w = max(f.shape[1] for f in fot)
    st = np.zeros((h, w * 4, 4), np.uint8)
    for i, f in enumerate(fot):
        ox = i * w + (w - f.shape[1]) // 2
        st[h - f.shape[0]:, ox:ox + f.shape[1]] = f
    Image.fromarray(st, "RGBA").save(ogg / "impatto_valanga.png")
    info["impatto_valanga"] = [w, h, 4]
    (ogg / "oggetti.json").write_text(json.dumps(info, indent=1))
    # piattaforme: passerella di assi e ponte di corda, in tre parti come nel bioma A
    pas = Griglia("tavola-passerelle.jpg", 8, 6)
    ter = OUT / "terreno"
    tinfo = json.loads((ter / "terreno.json").read_text())
    for nome, (r, cols) in PASSERELLE.items():
        p = p3.affianca([pas.cella(r, c) for c in cols], alto=True)
        p = p3.riduci(p, 0.2, colori=32)
        Image.fromarray(p, "RGBA").save(ter / f"{nome}_piattaforma.png")
        cop = (p[..., 3] > 0).mean(1)
        tinfo[nome] = {"piattaforma_bordo": int(np.argmax(cop > 0.6)), "estremi": round(pas.cella(r, cols[0]).shape[1] * 0.2)}
    (ter / "terreno.json").write_text(json.dumps(tinfo, indent=1))
    print("oggetti", len(info), "piattaforme", {k: tinfo[k] for k in PASSERELLE})


if __name__ == "__main__":
    terreno()
    fondali()
    testuggine()
    scena()
