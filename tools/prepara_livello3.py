"""Prepara per il livello 3 le otto immagini di Francesco (assets/a_3_tempesta/originali):
quattro tavole (terreno di sale, scafi, sartiame, oggetti) e quattro fondali della flotta.

Uso: python3 tools/prepara_livello3.py   (dopo tools/genera_grafica_livello3.py, perché
sostituisce i fanali disegnati da quello script con le lanterne di Francesco)

Uscite:
- assets/a_3_tempesta/terreno/<materiale>_cima.png, _pieno.png, _piattaforma.png e terreno.json:
  stesse regole delle tavole del livello 1 (cima ripetibile in orizzontale, riempimento
  ripetibile nei due sensi, piattaforma in tre parti), lette da shaders/roccia.gdshader.
- assets/a_3_tempesta/oggetti/<nome>.png e oggetti.json: oggetti di scena, alberi, catene, vele.
- assets/a_3_tempesta/fondali/*.png: piani della flotta e il ponte dell'ammiraglia (arena).
- assets/a_3_tempesta/mostri/fanale/: il fanale spento e acceso dalle lanterne appese.
Le tavole sono griglie di 8 colonne per 6 righe, celle di 292 pixel.
"""
from pathlib import Path
import json
import numpy as np
from PIL import Image
from scipy import ndimage as nd

RADICE = Path(__file__).resolve().parent.parent
ORIG = RADICE / "assets/a_3_tempesta/originali"
OUT = RADICE / "assets/a_3_tempesta"
CELLA = 292

TAVOLE = {
    "terreno": "terreno-sale.jpg",
    "scafi": "scafi.jpg",
    "sartiame": "sartiame.jpg",
    "oggetti": "oggetti.jpg",
}


def chiave(a, alone=False):
    """Toglie il verde: RGB senza riflessi verdi e maschera del disegno."""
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


def riduci(rgba, scala=None, misura=None, colori=32):
    im = Image.fromarray(rgba, "RGBA").convert("RGBa")
    if misura is None:
        misura = (max(1, round(im.width * scala)), max(1, round(im.height * scala)))
    im = np.asarray(im.resize(misura, Image.BOX).convert("RGBA")).copy()
    im[..., 3] = np.where(im[..., 3] >= 120, 255, 0)
    q = Image.fromarray(im[..., :3]).quantize(colori, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    out = np.dstack([np.asarray(q), im[..., 3]])
    out[out[..., 3] == 0] = 0
    return out


def ripetibile(img, k, asse):
    """Dissolvenza sul punto di giunzione: l'immagine si ripete lungo l'asse senza cucitura."""
    a = img.astype(float)
    n = a.shape[asse]
    if asse == 1:
        testa, coda, mezzo = a[:, :k], a[:, n - k:], a[:, k:n - k]
        t = np.linspace(0, 1, k)[None, :, None]
        return np.concatenate([mezzo, coda * (1 - t) + testa * t], axis=1).round().astype(np.uint8)
    testa, coda, mezzo = a[:k], a[n - k:], a[k:n - k]
    t = np.linspace(0, 1, k)[:, None, None]
    return np.concatenate([mezzo, coda * (1 - t) + testa * t], axis=0).round().astype(np.uint8)


class Tavola:
    def __init__(self, nome, alone=False):
        a = np.asarray(Image.open(ORIG / TAVOLE[nome]).convert("RGB"))
        self.rgb, self.fg = chiave(a, alone)

    def cella(self, r, c, stretta=True):
        """RGBA della cella (riga, colonna), ritagliata sul disegno."""
        y0, x0 = r * CELLA, c * CELLA
        m = self.fg[y0:y0 + CELLA, x0:x0 + CELLA].copy()
        lab, n = nd.label(nd.binary_dilation(m, iterations=2))
        if n > 1:  # niente briciole delle celle vicine
            tot = nd.sum(m, lab, range(1, n + 1))
            m &= np.isin(lab, [i + 1 for i, t in enumerate(tot) if t > tot.max() * 0.05])
        rgba = np.dstack([self.rgb[y0:y0 + CELLA, x0:x0 + CELLA], (m * 255).astype(np.uint8)])
        if not stretta:
            return rgba
        ys, xs = np.nonzero(m)
        return rgba[ys.min():ys.max() + 1, xs.min():xs.max() + 1]

    def riquadro(self, x0, y0, x1, y1):
        m = self.fg[y0:y1, x0:x1].copy()
        lab, n = nd.label(nd.binary_dilation(m, iterations=3))
        if n > 1:
            tot = nd.sum(m, lab, range(1, n + 1))
            m &= np.isin(lab, [i + 1 for i, t in enumerate(tot) if t > tot.max() * 0.06])
        ys, xs = np.nonzero(m)
        rgba = np.dstack([self.rgb[y0:y1, x0:x1], (m * 255).astype(np.uint8)])
        return rgba[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def pieno_da(celle, scala, taglio=6):
    """Riempimento: le celle (piene) affiancate, ripetibile nei due sensi."""
    h = min(c.shape[0] for c in celle) - 2 * taglio
    pezzi = [c[taglio:taglio + h, taglio:c.shape[1] - taglio, :3] for c in celle]
    a = np.concatenate(pezzi, axis=1)
    a = riduci(np.dstack([a, np.full(a.shape[:2], 255, np.uint8)]), scala, colori=40)[..., :3]
    return ripetibile(ripetibile(a, 10, 1), 8, 0)


def affianca(celle, alto=True):
    """Affianca celle di altezze diverse, allineate in alto (o in basso)."""
    h = max(c.shape[0] for c in celle)
    out = []
    for c in celle:
        tela = np.zeros((h, c.shape[1], 4), np.uint8)
        if alto:
            tela[:c.shape[0]] = c
        else:
            tela[h - c.shape[0]:] = c
        out.append(tela)
    return np.concatenate(out, axis=1)


def bordo_pieno(img, soglia=0.97):
    return int(np.argmax((img[..., 3] > 0).mean(1) > soglia))


# --- Terreno: sale sulla sabbia, scafi, ponti e pennoni ------------------------------------

S = 0.26  # una cella (~250 px disegnati) diventa ~65 px: poco più di due unità


def terreno(t, s, r):
    cartella = OUT / "terreno"
    cartella.mkdir(parents=True, exist_ok=True)
    info = {}

    def salva_cima(nome, celle, pieno, togli_sopra=0, giunta=10):
        cima = affianca([c[togli_sopra:] for c in celle])
        cima = riduci(cima, S, colori=40)
        cima = ripetibile(cima, giunta, 1)
        bordo = min(bordo_pieno(cima), 6)  # MARGINE_SU di LivelloBase: oltre non si disegna
        Image.fromarray(cima, "RGBA").save(cartella / f"{nome}_cima.png")
        Image.fromarray(pieno, "RGB").save(cartella / f"{nome}_pieno.png")
        info[nome] = {"cima_h": cima.shape[0], "cima_bordo": bordo}

    # duna: crosta di sale che cola sulla sabbia (riga 0: cime; riga 2: sabbia)
    sabbia = pieno_da([t.cella(2, c) for c in range(4)], S)
    salva_cima("duna", [t.cella(0, 1), t.cella(0, 2), t.cella(0, 1)[:, ::-1]], sabbia)
    # sabbia scura (pareti di fondo delle buche): riga 5
    Image.fromarray(pieno_da([t.cella(5, 0), t.cella(5, 1)], S), "RGB").save(cartella / "duna_scura_pieno.png")
    # sale incrinato (blocchi fragili di sale): riga 3, colonne 5-6
    Image.fromarray(pieno_da([t.cella(3, 5), t.cella(3, 6)], S, taglio=14), "RGB").save(cartella / "sale_incrinato_pieno.png")

    # scafo: ponte di tavole (riga 0, sotto la ringhiera) sopra le tavole della murata (riga 2)
    ponte = [s.cella(0, 1, stretta=False), s.cella(0, 2, stretta=False)]
    # la ringhiera occupa la parte alta della cella: si tiene dal piano del ponte in giù
    # (prima riga piena dopo i balaustrini)
    tagli = []
    for c in ponte:
        cop = (c[..., 3] > 0).mean(1)
        piena = cop > cop.max() * 0.95
        primo = int(np.argmax(piena))
        buco = primo + int(np.argmax(~piena[primo:]))
        tagli.append(buco + int(np.argmax(piena[buco:])))
    taglio = max(tagli)
    def stringi(c):
        ys = np.nonzero((c[..., 3] > 0).any(1))[0]
        xs = np.nonzero((c[..., 3] > 0).any(0))[0]
        return c[ys.min():ys.max() + 1, xs.min() + 6:xs.max() - 5]
    ring = stringi(ponte[0][:taglio + 3])
    ponte = [stringi(c[taglio:]) for c in ponte]
    tavole = pieno_da([s.cella(2, c) for c in range(3)], S)
    salva_cima("scafo", ponte, tavole)
    # ringhiera del ponte, da mettere dietro il percorso sui ponti delle navi
    ring = riduci(ring, S, colori=32)
    Image.fromarray(ripetibile(ring, 8, 1), "RGBA").save(cartella / "ringhiera.png")
    # pareti delle stive (riga 3) e lamiere scure: fondi
    Image.fromarray(pieno_da([s.cella(3, c) for c in range(4)], S), "RGB").save(cartella / "stiva_pieno.png")
    Image.fromarray(pieno_da([s.cella(5, 2), s.cella(5, 3)], S), "RGB").save(cartella / "lamiera_scura_pieno.png")
    # fragile: tavole sfondate in cima, lamiere crepate sotto (riga 0 col. 4-7, riga 4 col. 6-7)
    rotte = [stringi(s.cella(0, c, stretta=False))[:, 2:-2] for c in (5, 6)]
    salva_cima("fragile", rotte, pieno_da([s.cella(4, 6), s.cella(4, 7)], S, taglio=10))

    # piattaforme dal sartiame: assi legate (riga 0, col. 0-3) e pennone di bronzo (col. 4-6)
    for nome, cols in (("ponte", (0, 1, 2, 3)), ("pennone", (4, 5, 6))):
        p = affianca([r.cella(0, c) for c in cols], alto=False)
        # le estremità tagliano la giunzione tra le celle centrali
        p = riduci(p, S * 0.9, colori=32)
        Image.fromarray(p, "RGBA").save(cartella / f"{nome}_piattaforma.png")
        cop = (p[..., 3] > 0).mean(1)
        info[nome] = {"piattaforma_bordo": int(np.argmax(cop > 0.6)),
                      "estremi": round(r.cella(0, cols[0]).shape[1] * S * 0.9)}
    (cartella / "terreno.json").write_text(json.dumps(info, indent=1))
    print("terreno", info)


# --- Oggetti --------------------------------------------------------------------------------

def salva(cartella, nome, rgba, altezza, info, colori=32):
    out = riduci(rgba, altezza / rgba.shape[0], colori=colori)
    Image.fromarray(out, "RGBA").save(cartella / f"{nome}.png")
    info[nome] = [out.shape[1], out.shape[0]]


# riquadri sulla tavola degli oggetti (pixel dell'originale 2336x1752) e altezza nel gioco
F = 2336 / 1400
OGGETTI = {
    "cassa": ((20, 195, 155, 345), 26), "cassa_rotta": ((185, 195, 330, 345), 24),
    "barile": ((385, 195, 490, 345), 26), "barile_steso": ((540, 195, 690, 345), 20),
    "cima_arrotolata": ((715, 225, 862, 345), 12), "campana": ((895, 195, 1005, 345), 30),
    "timone": ((1062, 210, 1212, 345), 34), "secchio": ((1258, 210, 1368, 345), 18),
    "ancora": ((20, 395, 312, 690), 74), "cannone": ((358, 455, 682, 690), 36),
    "polena": ((712, 405, 1032, 690), 60), "mucchio_sale": ((1058, 450, 1392, 690), 40),
    "cristalli_1": ((45, 770, 140, 850), 10), "cristalli_2": ((190, 750, 330, 850), 16),
    "cristalli_3": ((360, 740, 515, 850), 22), "cristalli_4": ((535, 715, 695, 850), 30),
    "lisca": ((712, 740, 862, 850), 14), "stella": ((895, 740, 1035, 850), 14),
    "conchiglie": ((1058, 740, 1218, 850), 12), "increspatura": ((1232, 750, 1395, 850), 16),
    "forziere": ((80, 880, 270, 1050), 24), "forziere_aperto": ((425, 880, 625, 1050), 28),
    "botola": ((740, 920, 1005, 1050), 16), "botola_aperta": ((1130, 880, 1398, 1050), 24),
}


def oggetti(o, r, t):
    cartella = OUT / "oggetti"
    cartella.mkdir(parents=True, exist_ok=True)
    info = {}
    for nome, ((x0, y0, x1, y1), h) in OGGETTI.items():
        salva(cartella, nome, o.riquadro(int(x0 * F), int(y0 * F), int(x1 * F), int(y1 * F)), h, info)
    # sartiame: alberi (fusto ripetibile in verticale), coffa, vele, catene, scale di corda
    fusto = r.cella(1, 5)
    fusto = riduci(fusto, 0.2, colori=24)
    Image.fromarray(ripetibile(fusto, 6, 0), "RGBA").save(cartella / "fusto.png")
    info["fusto"] = [fusto.shape[1], fusto.shape[0] - 6]
    for nome, (rr, cc), h in (("cima_spezzata", (1, 0), 44), ("piede_sabbia", (1, 7), 44),
                              ("piede_ponte", (1, 3), 44), ("crocetta", (1, 4), 44),
                              ("coffa", (0, 7), 44), ("vela_1", (4, 0), 46), ("vela_2", (4, 1), 46),
                              ("vela_3", (4, 2), 46), ("vela_raccolta", (4, 5), 22),
                              ("carrucola", (2, 4), 34), ("scala_corda", (2, 3), 40),
                              ("cima_pendente", (2, 6), 34), ("anello", (3, 6), 30),
                              ("catena_rotta", (3, 7), 34)):
        salva(cartella, nome, r.cella(rr, cc), h, info)
    # catena orizzontale (per Line2D a texture ripetuta) e verticale
    cat = r.cella(3, 0)
    cat = riduci(cat, 7 / cat.shape[0], colori=16)
    Image.fromarray(cat, "RGBA").save(cartella / "catena.png")
    info["catena"] = [cat.shape[1], cat.shape[0]]
    cv = r.cella(3, 4)
    cv = riduci(cv, 0.12, colori=16)
    Image.fromarray(ripetibile(cv, 4, 0), "RGBA").save(cartella / "catena_verticale.png")
    info["catena_verticale"] = [cv.shape[1], cv.shape[0] - 4]
    # pilone scuro sotto le isole del ponte di catene
    pil = riduci(r.cella(5, 4), 0.2, colori=24)
    Image.fromarray(ripetibile(pil, 6, 0), "RGBA").save(cartella / "pilone.png")
    info["pilone"] = [pil.shape[1], pil.shape[0] - 6]
    # decori dalla tavola del terreno: cristalli e erba secca sulla duna
    for nome, (rr, cc), h in (("sale_cristalli", (0, 5), 22), ("viola_cristalli", (0, 6), 22), ("erba", (0, 7), 22)):
        salva(cartella, nome, t.cella(rr, cc), h, info)
    (cartella / "oggetti.json").write_text(json.dumps(info, indent=1))
    print("oggetti", len(info))


def griglia(file, colonne, righe, alone=True, bordo=8):
    """Celle di una tavola di animazioni (righe di pose separate da linee scure)."""
    a = np.asarray(Image.open(ORIG / file).convert("RGB"))
    rgb, fg = chiave(a, alone)
    cw, ch = a.shape[1] // colonne, a.shape[0] // righe
    celle = {}
    for r in range(righe):
        for c in range(colonne):
            y0, x0 = r * ch + bordo, c * cw + bordo
            m = fg[y0:y0 + ch - 2 * bordo, x0:x0 + cw - 2 * bordo].copy()
            if m.sum() < 200:
                m[:] = False
            lab, n = nd.label(nd.binary_dilation(m, iterations=3))
            if n > 1:
                tot = nd.sum(m, lab, range(1, n + 1))
                m &= np.isin(lab, [i + 1 for i, t in enumerate(tot) if t > tot.max() * 0.01])
            celle[(r, c)] = np.dstack([rgb[y0:y0 + ch - 2 * bordo, x0:x0 + cw - 2 * bordo], (m * 255).astype(np.uint8)])
    return celle


def animazioni(nome, file, colonne, righe, anim, scala, pivot, fps):
    """anim: {nome: (riga, fotogrammi)}. Tutte le pose nella stessa finestra (unione dei
    riquadri), così il personaggio non saltella; pivot 'bottom-center' o 'center'."""
    celle = griglia(file, colonne, righe)
    usate = [celle[(r, c)] for r, k in anim.values() for c in range(k)]
    usate = [x for x in usate if x[..., 3].any()]
    ys = [np.nonzero(x[..., 3].any(1))[0] for x in usate]
    xs = [np.nonzero(x[..., 3].any(0))[0] for x in usate]
    y0, y1 = min(y.min() for y in ys), max(y.max() for y in ys) + 1
    x0, x1 = min(x.min() for x in xs), max(x.max() for x in xs) + 1
    # finestra simmetrica attorno al centro orizzontale (per lo specchio a destra)
    cx = (x0 + x1) / 2
    cartella = RADICE / "assets/a_3_tempesta/mostri" / nome
    cartella.mkdir(parents=True, exist_ok=True)
    man = RADICE / "assets/a_3_tempesta/mostri/animazioni.json"
    d = json.loads(man.read_text())
    voce = {"pivot": pivot, "animations": {}}
    for a, (r, k) in anim.items():
        pose = [riduci(celle[(r, c)][y0:y1, x0:x1], scala, colori=32) for c in range(k)]
        Image.fromarray(np.concatenate(pose, axis=1), "RGBA").save(cartella / f"{a}.png")
        voce["frame_w"], voce["frame_h"] = pose[0].shape[1], pose[0].shape[0]
        voce["animations"][a] = {"file": f"{nome}/{a}.png", "frames": k, "fps": fps[a][0], "loop": fps[a][1]}
    d[nome] = voce
    man.write_text(json.dumps(d, indent=1))
    print(nome, voce["frame_w"], voce["frame_h"])


def mostri():
    animazioni("velaio", "velaio-animazioni.jpg", 8, 4,
               {"camminata": (0, 6), "vela": (1, 4), "colpito": (2, 2), "distruzione": (3, 6)}, 0.17, "bottom-center",
               {"camminata": (10, True), "vela": (14, True), "colpito": (12, False), "distruzione": (12, False)})
    animazioni("razza", "razza-animazioni.jpg", 8, 4,
               {"volo": (0, 6), "picchiata": (1, 2), "colpita": (2, 2), "distruzione": (3, 6)}, 0.2, "center",
               {"volo": (10, True), "picchiata": (10, True), "colpita": (12, False), "distruzione": (12, False)})
    animazioni("medusa", "medusa-animazioni.jpg", 8, 2,
               {"deriva": (0, 6), "scoppio": (1, 6)}, 0.13, "center",
               {"deriva": (8, True), "scoppio": (14, False)})
    # fanale: le lanterne appese (riga 0: spenta; riga 1: accesa), senza la cima di corda
    celle = griglia("lanterne.jpg", 6, 2)
    pose = [celle[(0, 0)]] + [celle[(1, c)] for c in range(4)]
    tagliate = []
    for p in pose:
        larg = (p[..., 3] > 0).sum(1)
        corpo = int(np.argmax(larg > larg.max() * 0.45))  # sotto l'anello
        tagliate.append(p[corpo - 4:])
    ys = [np.nonzero(x[..., 3].any(1))[0].max() for x in tagliate]
    xs = [np.nonzero(x[..., 3].any(0))[0] for x in tagliate]
    x0, x1 = min(x.min() for x in xs), max(x.max() for x in xs) + 1
    h = max(ys) + 1
    tele = [riduci(t[:h, x0:x1], 0.07, colori=24) for t in tagliate]
    cart = RADICE / "assets/a_3_tempesta/mostri/fanale"
    Image.fromarray(tele[0], "RGBA").save(cart / "spento.png")
    Image.fromarray(np.concatenate(tele[1:], axis=1), "RGBA").save(cart / "acceso.png")
    man = RADICE / "assets/a_3_tempesta/mostri/animazioni.json"
    d = json.loads(man.read_text())
    d["fanale"]["frame_w"], d["fanale"]["frame_h"] = tele[0].shape[1], tele[0].shape[0]
    man.write_text(json.dumps(d, indent=1))
    print("fanale", tele[0].shape[1], tele[0].shape[0])


# pezzi della Manta (riquadri sull'originale 2720x1530)
PEZZI_MANTA = {
    "corpo": (108, 926, 1294, 1406), "ala": (1639, 103, 2118, 723), "ala_dietro": (2191, 103, 2653, 715),
    "coda": (1766, 846, 2526, 960), "occhio": (1501, 1071, 1614, 1153), "occhio_chiuso": (1686, 1101, 1779, 1130),
    "dardo": (1942, 1288, 2105, 1363),
}
BRANCHIE = [(1755, 1225, 1851, 1432), (1660, 1230, 1736, 1422), (1568, 1235, 1639, 1421), (1485, 1241, 1542, 1416)]
ZOLLE = [(2217, 1240, 2410, 1406), (2435, 1235, 2484, 1289), (2467, 1309, 2559, 1395)]
S_MANTA = 0.111


def manta():
    a = np.asarray(Image.open(ORIG / "manta-pezzi.jpg").convert("RGB"))
    rgb, fg = chiave(a, True)
    cart = RADICE / "assets/a_3_tempesta/mostri/manta"

    def pezzo(r):
        x0, y0, x1, y1 = r
        m = fg[y0:y1, x0:x1]
        return np.dstack([rgb[y0:y1, x0:x1], (m * 255).astype(np.uint8)])

    misure = {}
    for nome, r in PEZZI_MANTA.items():
        out = riduci(pezzo(r), S_MANTA, colori=40)
        Image.fromarray(out, "RGBA").save(cart / f"{nome}.png")
        misure[nome] = out.shape[1::-1]
    # branchie: quattro fessure per posa; pose 0-2 accese (dalla più viva), 3 chiusa
    fot = []
    for r in BRANCHIE:
        f = riduci(pezzo(r), misura=(7, 20), colori=16)
        h, w = f.shape[:2]
        tela = np.zeros((h + 4, 4 * (w + 4), 4), np.uint8)
        for i in range(4):
            dy = abs(i - 1.5) > 1 and 3 or 1
            tela[dy:dy + h, i * (w + 4):i * (w + 4) + w] = f
        fot.append(tela)
    Image.fromarray(np.concatenate(fot, axis=1), "RGBA").save(cart / "branchie.png")
    misure["branchie"] = (fot[0].shape[1], fot[0].shape[0])
    for i, r in enumerate(ZOLLE):
        p = pezzo(r)
        out = riduci(p, 12 / max(p.shape[:2]), colori=16)
        Image.fromarray(out, "RGBA").save(cart / f"zolla_{i}.png")
    # sconfitta: la Manta si accascia e si sgretola in un mucchio di sabbia (terza riga)
    celle = griglia("manta-animazioni.jpg", 6, 3)
    pose = [celle[(2, c)].copy() for c in range(6)]
    # via la striscia di sabbia del pavimento (la Manta si sgretola sul ponte): si tiene
    # il disegno fino a pochi pixel sotto il bordo della striscia
    for p in pose:
        cop = (p[..., 3] > 0).mean(1)
        striscia = int(np.argmax(cop > 0.97))
        if striscia > 0:
            p[striscia + 45:] = 0
    ys = [np.nonzero(x[..., 3].any(1))[0] for x in pose]
    xs = [np.nonzero(x[..., 3].any(0))[0] for x in pose]
    y0, y1 = min(y.min() for y in ys), max(y.max() for y in ys) + 1
    x0, x1 = min(x.min() for x in xs), max(x.max() for x in xs) + 1
    pose = [riduci(p[y0:y1, x0:x1], 0.36, colori=40) for p in pose]
    Image.fromarray(np.concatenate(pose, axis=1), "RGBA").save(cart / "crollo.png")
    misure["crollo"] = (pose[0].shape[1], pose[0].shape[0])
    (cart / "misure.json").write_text(json.dumps(misure, indent=1))
    print("manta", misure)


# --- Fondali -------------------------------------------------------------------------------

FONDALI = {
    # nome: (file, altezza, colori, giunzione, chiave del verde)
    "flotta_lontanissima": ("flotta-lontanissima.jpg", 300, 32, 60, True),
    "flotta_lontana": ("flotta-lontana.jpg", 330, 40, 60, True),
    "flotta": ("flotta-vicina.jpg", 380, 56, 60, True),
    "ammiraglia": ("ponte-ammiraglia.jpg", 360, 64, 0, False),
    "cielo_tramonto": ("cielo.jpg", 360, 48, 80, False),
}


def fondali():
    cartella = RADICE / "assets/a_3_tempesta/fondali"
    for nome, (file, h, colori, k, verde) in FONDALI.items():
        a = np.asarray(Image.open(ORIG / file).convert("RGB"))
        if verde:
            rgb, fg = chiave(a)
            rgba = np.dstack([rgb, (fg * 255).astype(np.uint8)])
            ys = np.nonzero(fg.any(1))[0]
            rgba = rgba[ys.min():]
        else:
            rgba = np.dstack([a, np.full(a.shape[:2], 255, np.uint8)])
        alt = round(rgba.shape[0] * h / a.shape[0])
        w = round(rgba.shape[1] * h / a.shape[0])
        out = riduci(rgba, misura=(w, alt), colori=colori)
        if k:
            out = ripetibile(out, k, 1)
            out[..., 3] = np.where(out[..., 3] > 127, 255, 0)
        Image.fromarray(out, "RGBA").save(cartella / f"{nome}.png")
        print("fondale", nome, out.shape[1], out.shape[0])


if __name__ == "__main__":
    t, s, r = Tavola("terreno"), Tavola("scafi"), Tavola("sartiame")
    o = Tavola("oggetti", alone=True)
    terreno(t, s, r)
    oggetti(o, r, t)
    fondali()
    mostri()
    manta()
