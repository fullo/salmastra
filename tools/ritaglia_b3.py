"""Ritaglia le tavole di Francesco per il livello 3 del bioma B («La Cresta Bianca»), in
assets/b_3_cresta/originali, e sostituisce la grafica provvisoria di tools/genera_provvisori_b3.py
(stessi nomi di file: va lanciato DOPO quello script).

Uso: python3 tools/ritaglia_b3.py

Uscite:
- assets/b_3_cresta/fondali/{cielo,vette,creste,primo_piano,sella}.png
- assets/b_3_cresta/mostri/<specie>/<animazione>.png e animazioni.json (Slittone, Mantice, soffio,
  Pendente; tutti rivolti a sinistra, ogni specie con una sola misura di fotogramma)
- assets/b_3_cresta/salamandra/: strisce intere della Salamandra (cammina, carica, soffio, coda,
  sconfitta) con salamandra.json (misura, gola e bocca nel fotogramma), più fiato, scheggia
  e blocco dalla tavola dei pezzi
- assets/b_3_cresta/valanga/{fronte,corpo,masso}.png (fotogrammi da 128x128)
- assets/b_3_cresta/terreno/: cima e riempimento di neve, lastre e neve fragile, piattaforma, cornici
  (intera e incrinata) e terreno.json
- assets/b_3_cresta/oggetti/<nome>.png e oggetti.json: oggetti di scena della cresta
"""
from pathlib import Path
import json
import shutil
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

sys.path.insert(0, str(Path(__file__).resolve().parent))
from prepara_livello3 import chiave, riduci, ripetibile, affianca, bordo_pieno  # noqa: E402

RADICE = Path(__file__).resolve().parent.parent
B3 = RADICE / "assets/b_3_cresta"
ORIG = B3 / "originali"

# file caricati da Francesco (2026-12-21) -> nome in assets/b_3_cresta/originali
CARICATI = {
    "Gemini_Generated_Image_4d2c0f5aecc62a81.jpeg": "cielo.jpg",
    "Gemini_Generated_Image_4d2c0f5aecc62a81(1).jpeg": "vette.jpg",
    "9e3f6d04-image.jpg": "creste.jpg",
    "647fd739-image.jpg": "primo-piano.jpg",
    "e7ae75c6-image.jpg": "sella.jpg",
    "d85becfb-image.jpg": "terreno.jpg",
    "fdbace06-image.jpg": "cornici-lastre.jpg",
    "243c84fd-image.jpg": "oggetti.jpg",
    "8d9ab9d2-image.jpg": "salamandra-animazioni.jpg",
    "eea109c4-image.jpg": "salamandra-pezzi.jpg",
    "5e0e9002-image.jpg": "salamandra-riferimento.jpg",
    "4c55567f-image.jpg": "valanga.jpg",
    "4b59be91-image.jpg": "pendente.jpg",
    "1df0b0a1-image.jpg": "pendente-riferimento.jpg",
    "ae1a750e-image.jpg": "mantice.jpg",
    "120b1438-image.jpg": "mantice-riferimento.jpg",
    "39ba41b1-image.jpg": "slittone.jpg",
    "712a05c8-image.jpg": "slittone-riferimento.jpg",
}


def copia_originali(cartelle):
    ORIG.mkdir(parents=True, exist_ok=True)
    for src, dst in CARICATI.items():
        if (ORIG / dst).exists():
            continue
        for c in cartelle:
            p = Path(c) / src
            if p.exists():
                shutil.copy(p, ORIG / dst)
                break
        else:
            raise SystemExit(f"manca {src}")


def leggi(nome, alone=True):
    a = np.asarray(Image.open(ORIG / nome).convert("RGB"))
    return chiave(a, alone)


def pulisci(m, quota=0.01, it=3):
    """Toglie le briciole (pezzi staccati piccoli) da una maschera."""
    lab, n = nd.label(nd.binary_dilation(m, iterations=it))
    if n > 1:
        tot = nd.sum(m, lab, range(1, n + 1))
        m = m & np.isin(lab, [i + 1 for i, t in enumerate(tot) if t > tot.max() * quota])
    return m


def griglia(nome, colonne, righe, bordo=8, colonne_riga=None):
    """Celle di una tavola di animazioni. colonne_riga: {riga: colonne} per le righe con celle
    di larghezza diversa."""
    rgb, fg = leggi(nome)
    ch = rgb.shape[0] // righe
    celle = {}
    for r in range(righe):
        nc = (colonne_riga or {}).get(r, colonne)
        cw = rgb.shape[1] // nc
        for c in range(nc):
            y0, x0 = r * ch + bordo, c * cw + bordo
            m = fg[y0:y0 + ch - 2 * bordo, x0:x0 + cw - 2 * bordo].copy()
            if m.sum() < 200:
                m[:] = False
            m = pulisci(m)
            celle[(r, c)] = np.dstack([rgb[y0:y0 + ch - 2 * bordo, x0:x0 + cw - 2 * bordo], (m * 255).astype(np.uint8)])
    return celle


def riquadro_di(celle):
    ys = [np.nonzero(x[..., 3].any(1))[0] for x in celle if x[..., 3].any()]
    xs = [np.nonzero(x[..., 3].any(0))[0] for x in celle if x[..., 3].any()]
    return min(y.min() for y in ys), max(y.max() for y in ys) + 1, min(x.min() for x in xs), max(x.max() for x in xs) + 1


def finestra(celle, y0, y1, x0, x1):
    """Stessa finestra per tutte le pose (il personaggio non saltella), larga in modo
    simmetrico attorno al centro (per lo specchio)."""
    return [c[y0:y1, x0:x1] for c in celle]


def poggia(p, h, w, alto=False):
    """Mette il disegno p (ritagliato stretto) in una tela h x w: centrato in orizzontale,
    appoggiato in basso (o in alto)."""
    ys = np.nonzero(p[..., 3].any(1))[0]
    xs = np.nonzero(p[..., 3].any(0))[0]
    p = p[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    tela = np.zeros((h, w, 4), np.uint8)
    ph, pw = min(p.shape[0], h), min(p.shape[1], w)
    x = (w - pw) // 2
    y = 0 if alto else h - ph
    tela[y:y + ph, x:x + pw] = p[:ph, :pw] if alto else p[p.shape[0] - ph:, :pw]
    return tela


def striscia(pose):
    return np.concatenate(pose, axis=1)


def salva_png(arr, percorso):
    percorso.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(arr, "RGBA" if arr.shape[2] == 4 else "RGB").save(percorso)


# --- Nemici --------------------------------------------------------------------------------

def specie(manifesto, nome, pivot, anim, scala, fps, extra=None):
    """anim: {animazione: [celle]} tutte della stessa misura; extra: {animazione: [pose
    già pronte nella misura finale]} (per le righe con celle diverse)."""
    tutte = [c for v in anim.values() for c in v]
    y0, y1, x0, x1 = riquadro_di(tutte)
    if extra:
        # le pose con celle diverse decidono anche loro la larghezza
        ew = max(e.shape[1] for v in extra.values() for e in v)
        larg = max(x1 - x0, ew)
        cx = (x0 + x1) // 2
        x0, x1 = cx - larg // 2, cx - larg // 2 + larg
    voce = {"pivot": pivot, "animations": {}}
    cart = B3 / "mostri" / nome
    fw = fh = None
    for a, celle in list(anim.items()) + list((extra or {}).items()):
        if a in anim:
            pose = []
            for c in celle:
                tela = np.zeros((y1 - y0, x1 - x0, 4), np.uint8)
                sx0, sx1 = max(x0, 0), min(x1, c.shape[1])
                tela[:, sx0 - x0:sx1 - x0] = c[y0:y1, sx0:sx1]
                pose.append(riduci(tela, scala, colori=32))
        else:
            pose = [riduci(p, misura=(fw, fh), colori=32) for p in celle]
        fh, fw = pose[0].shape[:2]
        salva_png(striscia(pose), cart / f"{a}.png")
        voce["animations"][a] = {"file": f"{nome}/{a}.png", "frames": len(pose), "fps": fps[a][0], "loop": fps[a][1]}
    voce["frame_w"], voce["frame_h"] = fw, fh
    manifesto[nome] = voce
    print(nome, fw, fh)


def mostri():
    man = {}
    S = 0.2
    c = griglia("slittone.jpg", 8, 4)
    specie(man, "slittone", "bottom-center", {
        "camminata": [c[(0, i)] for i in range(6)],
        "scivolata": [c[(1, i)] for i in range(4)],
        "colpito": [c[(2, i)] for i in range(2)],
        "distruzione": [c[(3, i)] for i in range(6)],
    }, S, {"camminata": (12, True), "scivolata": (14, True), "colpito": (12, False), "distruzione": (12, False)})

    c = griglia("mantice.jpg", 8, 5)
    specie(man, "mantice", "bottom-center", {
        "attesa": [c[(0, i)] for i in (0, 1, 2, 3, 4, 7)],
        "gonfia": [c[(1, i)] for i in range(6)],
        "soffia": [c[(2, i)] for i in range(6)],
        "colpito": [c[(4, i)] for i in range(2)],
        "distruzione": [c[(4, i)] for i in range(3, 8)],
    }, 0.19, {"attesa": (6, True), "gonfia": (6, False), "soffia": (6, False), "colpito": (12, False), "distruzione": (12, False)})
    # il soffio di vento gelato: lungo quanto il getto del Mantice (6,5 unità)
    soffi = [c[(3, i)] for i in range(3)]  # la quarta posa è sbiadita nel verde
    y0, y1, x0, x1 = riquadro_di(soffi)
    pose = [riduci(p[y0:y1, x0:x1], misura=(188, 60), colori=24) for p in soffi]
    salva_png(striscia(pose), B3 / "mostri/soffio/soffio.png")
    man["soffio"] = {"pivot": "center", "animations": {"soffio": {"file": "soffio/soffio.png", "frames": 3, "fps": 12, "loop": True}},
                     "frame_w": 188, "frame_h": 60}

    # Pendente: appeso a testa in giù (righe 0, 1, 3) e, spezzato, cammina (riga 2, 6 celle)
    c = griglia("pendente.jpg", 8, 4, colonne_riga={2: 6})
    anim = {
        "appeso": [c[(0, i)] for i in range(4)],
        "sveglia": [c[(0, i)] for i in range(4, 8)],
        "caduta": [c[(1, i)] for i in range(2)],
        "colpito": [c[(3, i)] for i in range(2)],
        "distruzione": [c[(3, i)] for i in range(2, 8)],
    }
    y0, y1, x0, x1 = riquadro_di([x for v in anim.values() for x in v])
    S = 0.115
    fh = round((y1 - y0) * S)
    cammina = [c[(2, i)] for i in range(6)]
    cy0, cy1, cx0, cx1 = riquadro_di(cammina)
    larg = max(x1 - x0, cx1 - cx0)
    # le pose a terra, appoggiate in fondo al fotogramma, nella stessa scala
    tela_h = y1 - y0
    pose = [poggia(p[cy0:cy1, cx0:cx1], tela_h, larg) for p in cammina]
    specie(man, "pendente", "top-center", anim, S,
           {"appeso": (5, True), "sveglia": (8, False), "caduta": (10, True), "colpito": (12, False), "distruzione": (12, False),
            "cammina": (10, True)}, extra={"cammina": pose})
    (B3 / "mostri/animazioni.json").write_text(json.dumps(man, indent=1))


# --- Salamandra di Brina -----------------------------------------------------------------

S_SAL = 0.6
SUOLO_SAL = 173  # la riga del suolo nel fotogramma ridotto: lì arrivano tutte le zampe posate


def appoggia(p, da_x=0):
    """Porta a terra tutte le zampe posate. Nella tavola la bestia è vista un po' dall'alto: le zampe
    lontane e quelle di dietro finiscono 4-9 pixel più su di quella davanti, e sulla neve, che in gioco
    è una linea dritta, sembrano sospese. Si allungano solo le zampe, sotto il ventre; il corpo, la
    gola e le zampe alzate a metà passo restano dove sono. da_x: prima di lì non ci sono zampe ma schizzi.
    Lavora sul disegno grande, prima della riduzione, così i bordi restano sfumati come gli altri."""
    suolo = SUOLO_SAL / S_SAL
    m = p[..., 3] > 127
    h, w = m.shape
    fondo = np.where(m.any(0), h - np.argmax(m[::-1], axis=0), 0).astype(float)
    fondo[:int(da_x / S_SAL)] = 0
    if fondo.max() < suolo - 1:  # posa disegnata tutta più su (la sconfitta)
        giu = int(round(suolo - fondo.max()))
        p = np.concatenate([np.zeros((giu, w, 4), np.uint8), p[:h - giu]])
        fondo = np.where(fondo > 0, fondo + giu, 0)
    posata = fondo > suolo - 12 / S_SAL
    lab, n = nd.label(nd.binary_closing(np.pad(posata, 9), iterations=4)[9:-9])
    px, pd = [], []
    for i in range(1, n + 1):
        xs = np.nonzero((lab == i) & posata)[0]
        if len(xs) < 12:
            continue
        # zampe vicine si toccano nel profilo: un tratto lungo si divide dove cambia la quota
        for t in np.array_split(xs, max(1, round(len(xs) / (22 / S_SAL)))):
            x = t[np.argmax(fondo[t])]
            px.append(x)
            pd.append(max(suolo - fondo[x], 0.0))
    if not px:
        return p
    d = np.interp(np.arange(w), px, pd)
    d = nd.gaussian_filter1d(d, 4 / S_SAL, mode="nearest")
    su, giu = 142 / S_SAL, 163 / S_SAL  # fra queste quote la zampa si allunga, sotto scende intera
    fuori = np.empty_like(p)
    righe = np.arange(h, dtype=float)
    for x in range(w):
        k = np.clip((righe - su) / (giu - su), 0, 1)
        arrivo = righe + d[x] * k
        da = np.clip(np.interp(righe, arrivo, righe).round().astype(int), 0, h - 1)
        fuori[:, x] = p[da, x]
    return fuori


def salamandra():
    c = griglia("salamandra-animazioni.jpg", 6, 4)
    anim = {
        "cammina": [c[(0, i)] for i in range(6)],
        "carica": [c[(1, i)] for i in range(3)],
        "soffio": [c[(1, i)] for i in range(3, 6)],
        "coda": [c[(2, i)] for i in range(4)],
        "sconfitta": [c[(3, i)] for i in range(6)],
    }
    y0, y1, x0, x1 = riquadro_di([x for v in anim.values() for x in v])
    cart = B3 / "salamandra"
    info = {}
    for a, celle in anim.items():
        # nelle ultime due pose della coda davanti c'è lo schizzo di ghiaccio, non una zampa
        pose = [riduci(appoggia(p[y0:y1, x0:x1], 85 if a == "coda" and i >= 2 else 0), S_SAL, colori=40)
                for i, p in enumerate(celle)]
        salva_png(striscia(pose), cart / f"{a}.png")
        info[a] = len(pose)
        fh, fw = pose[0].shape[:2]
    # la gola che si accende (arancio) nell'ultima posa di carica, e la bocca nel soffio
    car = riduci(anim["carica"][2][y0:y1, x0:x1], S_SAL, colori=40)
    r, g, b = [car[..., i].astype(int) for i in range(3)]
    gola = (car[..., 3] > 0) & (r - b > 45)
    gola[:, int(car.shape[1] * 0.4):] = False  # a destra c'è la catena, anche lei calda
    ys, xs = np.nonzero(gola)
    # bocca: estremo sinistro del corpo (senza il getto) all'altezza della testa, nella posa ferma
    cam = riduci(anim["cammina"][0][y0:y1, x0:x1], S_SAL, colori=40)
    m = cam[..., 3] > 0
    xs_c = np.nonzero(m.any(0))[0]
    testa_x = int(xs_c.min())
    righe = np.nonzero(m[:, testa_x:testa_x + 4].any(1))[0]
    info.update({"frame_w": fw, "frame_h": fh, "gola": [round(float(xs.mean()), 1), round(float(ys.mean()), 1)],
                 "bocca": [testa_x, int(righe.mean())], "piedi": SUOLO_SAL - 1})
    # pezzi: fiato (3 pose), schegge, blocchi (riquadri sull'originale 2336x1752)
    rgb, fg = leggi("salamandra-pezzi.jpg")

    def pezzo(x0, y0, x1, y1):
        m = pulisci(fg[y0:y1, x0:x1].copy(), 0.05)
        ys, xs = np.nonzero(m)
        out = np.dstack([rgb[y0:y1, x0:x1], (m * 255).astype(np.uint8)])
        return out[ys.min():ys.max() + 1, xs.min():xs.max() + 1]

    F = 2336 / 1400
    def q(x0, y0, x1, y1):
        return pezzo(int(x0 * F), int(y0 * F), int(x1 * F), int(y1 * F))
    for i, r in enumerate([(80, 805, 275, 905), (290, 775, 505, 935), (525, 750, 745, 940)]):
        p = q(*r)
        # il getto in gioco è lungo 6 unità (174 px) e alto 70
        salva_png(riduci(p, misura=(200, 70), colori=24), cart / f"fiato_{i}.png")
    salva_png(riduci(q(830, 825, 1015, 885), misura=(24, 9), colori=16), cart / "scheggia.png")
    blocco = q(1095, 705, 1205, 825)
    salva_png(riduci(blocco, misura=(28, 28), colori=24), cart / "blocco.png")
    (cart / "salamandra.json").write_text(json.dumps(info, indent=1))
    print("salamandra", info)


# --- Valanga ---------------------------------------------------------------------------------

def valanga():
    rgb, fg = leggi("valanga.jpg")
    cw = ch = 584
    cart = B3 / "valanga"
    for riga, nome in ((0, "fronte"), (1, "corpo")):
        pose = []
        for i in range(4):
            y0, x0 = riga * ch, i * cw
            m = fg[y0:y0 + ch, x0:x0 + cw]
            p = np.dstack([rgb[y0:y0 + ch, x0:x0 + cw], (m * 255).astype(np.uint8)])
            pose.append(riduci(p, misura=(128, 128), colori=24))
        salva_png(striscia(pose), cart / f"{nome}.png")
    # masso: il più grande della terza riga
    y0 = 2 * ch
    m = pulisci(fg[y0:y0 + ch, 1180:1430].copy(), 0.1)
    ys, xs = np.nonzero(m)
    p = np.dstack([rgb[y0:y0 + ch, 1180:1430], (m * 255).astype(np.uint8)])[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    salva_png(riduci(p, misura=(26, 26), colori=16), cart / "masso.png")


def ripetibile_alfa(img, k):
    """Come ripetibile in orizzontale, ma dove solo una delle due parti è disegnata tiene quella
    (senza scurirla mescolandola col vuoto)."""
    n = img.shape[1]
    testa, coda, mezzo = img[:, :k].astype(float), img[:, n - k:].astype(float), img[:, k:n - k]
    t = np.linspace(0, 1, k)[None, :, None]
    at, ac = testa[..., 3:] / 255, coda[..., 3:] / 255
    peso_t = t * at
    peso_c = (1 - t) * ac
    tot = np.maximum(peso_t + peso_c, 1e-6)
    rgb = (coda[..., :3] * peso_c + testa[..., :3] * peso_t) / tot
    alfa = np.where(t * at + (1 - t) * ac > 0.5, 255.0, 0.0)
    giunta = np.concatenate([rgb, alfa], axis=2).round().astype(np.uint8)
    return np.concatenate([mezzo, giunta], axis=1)


# --- Fondali -------------------------------------------------------------------------------

def fondali():
    cart = B3 / "fondali"
    # cielo: intero, 1440x360, ripetibile
    a = np.asarray(Image.open(ORIG / "cielo.jpg").convert("RGB"))
    out = riduci(np.dstack([a, np.full(a.shape[:2], 255, np.uint8)]), misura=(1440, 360), colori=48)
    salva_png(ripetibile(out, 80, 1), cart / "cielo.png")
    # vette e creste: 1280x320 come i provvisori (le quote nello Sfondo restano quelle)
    for nome, file, colori in (("vette", "vette.jpg", 40), ("creste", "creste.jpg", 56)):
        rgb, fg = leggi(file)
        # i fili di vapore verdi semitrasparenti: via tutto ciò che tende al verde
        a = np.asarray(Image.open(ORIG / file).convert("RGB")).astype(int)
        fg &= ~(a[..., 1] > np.maximum(a[..., 0], a[..., 2]) + 12)
        fg = nd.binary_opening(fg, iterations=2)
        rgba = np.dstack([rgb, (fg * 255).astype(np.uint8)])
        out = riduci(rgba, misura=(1280, 320), colori=colori)
        out = ripetibile_alfa(out, 60)
        salva_png(out, cart / f"{nome}.png")
    # primo piano: solo la striscia della cresta, ritagliata in alto
    rgb, fg = leggi("primo-piano.jpg")
    ys = np.nonzero(fg.mean(1) > 0.02)[0]
    rgba = np.dstack([rgb, (fg * 255).astype(np.uint8)])[ys.min():]
    h = round(rgba.shape[0] * 1280 / rgba.shape[1])
    out = riduci(rgba, misura=(1280, h), colori=32)
    out = ripetibile_alfa(out, 40)
    salva_png(out, cart / "primo_piano.png")
    # l'ultima sella (arena del boss): opaca, 1440x360
    a = np.asarray(Image.open(ORIG / "sella.jpg").convert("RGB"))
    out = riduci(np.dstack([a, np.full(a.shape[:2], 255, np.uint8)]), misura=(1440, 360), colori=64)
    salva_png(out, cart / "sella.png")


# --- Terreno, cornici, oggetti -------------------------------------------------------------

CELLA = 292
S_TER = 0.24


class Tavola:
    def __init__(self, file):
        self.rgb, self.fg = leggi(file)

    def cella(self, r, c, taglia=0):
        y0, x0 = r * CELLA, c * CELLA
        m = pulisci(self.fg[y0:y0 + CELLA, x0:x0 + CELLA].copy(), 0.05, 2)
        rgba = np.dstack([self.rgb[y0:y0 + CELLA, x0:x0 + CELLA], (m * 255).astype(np.uint8)])
        ys, xs = np.nonzero(m)
        return rgba[ys.min():ys.max() + 1, xs.min() + taglia:xs.max() + 1 - taglia]

    def riquadro(self, x0, y0, x1, y1, quota=0.05):
        m = pulisci(self.fg[y0:y1, x0:x1].copy(), quota)
        ys, xs = np.nonzero(m)
        rgba = np.dstack([self.rgb[y0:y1, x0:x1], (m * 255).astype(np.uint8)])
        return rgba[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def pieno_da(celle, scala, taglio=8):
    h = min(c.shape[0] for c in celle) - 2 * taglio
    pezzi = [c[taglio:taglio + h, taglio:c.shape[1] - taglio, :3] for c in celle]
    a = np.concatenate(pezzi, axis=1)
    a = riduci(np.dstack([a, np.full(a.shape[:2], 255, np.uint8)]), scala, colori=40)[..., :3]
    return ripetibile(ripetibile(a, 10, 1), 8, 0)


def terreno():
    t = Tavola("terreno.jpg")
    k = Tavola("cornici-lastre.jpg")
    cart = B3 / "terreno"
    cart.mkdir(parents=True, exist_ok=True)
    info = {}

    def salva_cima(nome, cima, pieno):
        cima = riduci(cima, S_TER, colori=40) if cima.shape[0] > 80 else cima
        cima = ripetibile(cima, 10, 1)
        bordo = min(bordo_pieno(cima), 6)
        salva_png(cima, cart / f"{nome}_cima.png")
        salva_png(pieno, cart / f"{nome}_pieno.png")
        info[nome] = {"cima_h": cima.shape[0], "cima_bordo": bordo}

    # riempimento: solo la fascia di roccia fra le due strisce di neve (righe 80-134 delle
    # celle della riga 2): ripetuta in verticale non fa le righe di neve
    bande = [t.cella(2, c)[80:134, 6:-6] for c in (1, 2, 3)]
    w = min(b.shape[1] for b in bande)
    file = [np.concatenate([np.roll(b[:, :w], k * w // 3, axis=1) for b in bande], axis=1) for k in range(3)]
    a = np.concatenate(file, axis=0)[..., :3]
    a = riduci(np.dstack([a, np.full(a.shape[:2], 255, np.uint8)]), S_TER, colori=40)[..., :3]
    roccia = ripetibile(ripetibile(a, 8, 1), 3, 0)
    # neve: cappello di neve coi ghiaccioli sulla roccia (riga 0)
    salva_cima("neve", affianca([t.cella(0, c, taglia=6) for c in (0, 1, 2, 3)]), roccia)
    # lastre vetrate: la lastra lunga della tavola delle cornici (riquadro 40,390-485,525 sulla
    # miniatura da 1400), senza le estremità arrotondate
    F = 2336 / 1400
    lastra = k.riquadro(int(40 * F), int(390 * F), int(485 * F), int(525 * F))
    lastra = lastra[:, 50:-50]
    salva_cima("lastra", lastra, roccia)
    # neve fragile: cappello della quinta cella, blocchi incrinati sotto (riga 3, col. 5-7)
    salva_cima("fragile_neve", affianca([t.cella(0, 4, taglia=6), t.cella(0, 4, taglia=6)[:, ::-1]]),
               pieno_da([t.cella(3, c) for c in (5, 6, 7)], S_TER, taglio=12))
    # roccia scura (pareti di fondo): riga 5
    salva_png(pieno_da([t.cella(5, c) for c in (1, 2, 3)], S_TER), cart / "roccia_scura_pieno.png")
    # piattaforme e cornici: la cornice intera e quella incrinata (riga 0 della tavola 2)
    intera = k.riquadro(int(35 * F), int(40 * F), int(665 * F), int(180 * F))
    incrinata = k.riquadro(int(735 * F), int(40 * F), int(1300 * F), int(180 * F), quota=0.3)
    for nome, p in (("cornice", intera), ("cornice_incrinata", incrinata)):
        out = riduci(p, misura=(round(p.shape[1] * 30 / p.shape[0]), 30), colori=32)
        salva_png(out, cart / f"{nome}.png")
        cop = (out[..., 3] > 0).mean(1)
        info[nome] = {"piattaforma_bordo": int(np.argmax(cop > 0.6)), "estremi": 18}
    # pezzi che cadono quando la cornice si stacca
    for i, r in enumerate([(200, 210, 312, 300), (390, 215, 480, 315), (560, 225, 655, 315)]):
        p = k.riquadro(int(r[0] * F), int(r[1] * F), int(r[2] * F), int(r[3] * F), quota=0.3)
        salva_png(riduci(p, 12 / max(p.shape[:2]), colori=16), cart / f"zolla_{i}.png")
    (cart / "terreno.json").write_text(json.dumps(info, indent=1))
    print("terreno", info)


# riquadri sulla miniatura 1050x1400 della tavola degli oggetti (originale 1752x2336) e altezza
OGGETTI = {
    "palo_lanterna": ((35, 300, 115, 410), 34), "lanterna_spenta": ((170, 305, 240, 405), 18),
    "lanterna": ((300, 305, 370, 405), 18), "cumulo_sale": ((535, 310, 650, 410), 20),
    "cumulo_sale_basso": ((660, 330, 770, 410), 16), "bandiera": ((800, 305, 885, 410), 32),
    "bandiera_strappata": ((920, 305, 1020, 410), 32),
    "cristalli_1": ((45, 490, 110, 550), 9), "cristalli_2": ((170, 480, 240, 550), 12),
    "cristalli_3": ((285, 465, 380, 550), 16), "cristalli_4": ((405, 440, 515, 550), 22),
    "campana": ((545, 445, 630, 545), 18), "corda": ((665, 460, 770, 545), 12),
    "slitta": ((790, 470, 895, 535), 12), "teschio": ((915, 455, 1025, 545), 16),
    "traliccio": ((25, 595, 260, 820), 76), "relitto": ((285, 610, 515, 820), 56),
    "guglia": ((535, 595, 770, 820), 64), "masso": ((790, 630, 1025, 820), 42),
    "forziere": ((25, 905, 260, 1085), 26), "forziere_aperto": ((280, 885, 515, 1085), 30),
}


def oggetti():
    o = Tavola("oggetti.jpg")
    cart = B3 / "oggetti"
    cart.mkdir(parents=True, exist_ok=True)
    F = 1752 / 1050
    info = {}
    for nome, ((x0, y0, x1, y1), h) in OGGETTI.items():
        p = o.riquadro(int(x0 * F), int(y0 * F), int(x1 * F), int(y1 * F))
        out = riduci(p, h / p.shape[0], colori=32)
        salva_png(out, cart / f"{nome}.png")
        info[nome] = [out.shape[1], out.shape[0]]
    # dalla tavola del terreno: brina e cristallo viola
    t = Tavola("terreno.jpg")
    for nome, (r, c), h in (("brina", (0, 5), 9), ("viola", (0, 6), 12)):
        p = t.cella(r, c)
        out = riduci(p, h / p.shape[0], colori=24)
        salva_png(out, cart / f"{nome}.png")
        info[nome] = [out.shape[1], out.shape[0]]
    # dalla tavola delle cornici: cassa e barile gelati
    k = Tavola("cornici-lastre.jpg")
    F2 = 2336 / 1400
    for nome, r, h in (("cassa", (1065, 725, 1205, 860), 24), ("barile", (1245, 720, 1375, 860), 24)):
        p = k.riquadro(int(r[0] * F2), int(r[1] * F2), int(r[2] * F2), int(r[3] * F2))
        out = riduci(p, h / p.shape[0], colori=24)
        salva_png(out, cart / f"{nome}.png")
        info[nome] = [out.shape[1], out.shape[0]]
    (cart / "oggetti.json").write_text(json.dumps(info, indent=1))
    print("oggetti", len(info))


if __name__ == "__main__":
    copia_originali(sys.argv[1:] or ["/mnt/user-data/uploads", "/mnt/project-files"])
    mostri()
    salamandra()
    valanga()
    fondali()
    terreno()
    oggetti()
