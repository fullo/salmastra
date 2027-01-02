"""Ritaglia le tavole del livello 3 del bioma C («Il Geode») e scrive assets/c_3_geode.

Uso: python3 tools/ritaglia_c3.py [cartella con originali/ e prime-versioni/]
(predefinita: /mnt/project-files/salmastra/bioma-c/livello3). Poi: godot --headless --import

Le tavole originali restano nella cartella del progetto, non nel repository.

Uscite:
- assets/c_3_geode/fondali/{geode,cristalli,primo_piano,arena}.png
- assets/c_3_geode/mostri/<specie>/<animazione>.png e animazioni.json (Lepisma, Campana, onda; a sinistra)
- assets/c_3_geode/cervo/: strisce del Cervo Volante (cammina, carica, incastrato, aperto, sconfitta),
  ali, schegge, scoppio e cervo.json (misura, piedi, geode e mandibole nel fotogramma)
- assets/c_3_geode/terreno/: cime, riempimenti, volta e terreno.json
- assets/c_3_geode/oggetti/: piattaforme risonanti (5 stati, 2 misure), diapason, specchi, punte, decori
"""
from pathlib import Path
import json
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

sys.path.insert(0, str(Path(__file__).resolve().parent))
from prepara_livello3 import chiave, riduci, ripetibile, affianca, bordo_pieno  # noqa: E402
from ritaglia_b3 import pulisci, riquadro_di, striscia, salva_png, ripetibile_alfa  # noqa: E402

RADICE = Path(__file__).resolve().parent.parent
C3 = RADICE / "assets/c_3_geode"
FONTE = Path(sys.argv[1] if len(sys.argv) > 1 else "/mnt/project-files/salmastra/bioma-c/livello3")
# I disegni delle due tavole sono più fitti di un sesto di tavola: a ogni colonna si trovano più a sinistra di tanti
# pixel (misura originale). Senza correzione l'animale scivola a ogni giro dell'animazione e poi scatta indietro.
DERIVA_LEPISMA = -2.8 / 0.165
DERIVA_CERVO = -6.8 / 0.54
V = 1400  # i riquadri qui sotto sono misurati sulle tavole ridotte a 1400 pixel di larghezza


def apri(nome):
    return np.asarray(Image.open(FONTE / nome).convert("RGB"))


def senza_verde(a, soglia=14):
    """Maschera senza aloni: via lo sfondo e ogni pixel mescolato col verde."""
    rgb, fg = chiave(a)
    r, g, b = [a[..., i].astype(int) for i in range(3)]
    fg &= ~(g > np.maximum(r, b) + soglia)
    return rgb, fg


class Tavola:
    def __init__(self, nome, soglia=14):
        self.a = apri(nome)
        self.rgb, self.fg = senza_verde(self.a, soglia)
        self.f = self.a.shape[1] / V

    def pezzo(self, x0, y0, x1, y1, quota=0.02, stretto=True):
        x0, y0, x1, y1 = [int(round(v * self.f)) for v in (x0, y0, x1, y1)]
        m = self.fg[y0:y1, x0:x1].copy()
        if quota:
            m = pulisci(m, quota)
        out = np.dstack([self.rgb[y0:y1, x0:x1], (m * 255).astype(np.uint8)])
        if stretto:
            ys, xs = np.nonzero(m)
            out = out[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        return out

    def righe(self, tagli_y, colonne, quota=0.004):
        """Celle: tagli_y = bordi delle righe (misure ridotte), colonne uguali."""
        w = V / colonne
        return [[self.pezzo(c * w, tagli_y[r], (c + 1) * w, tagli_y[r + 1], quota, False) for c in range(colonne)]
                for r in range(len(tagli_y) - 1)]


def allinea(pose, ancora):
    """Sposta le pose perché l'ancora (x, y) cada nello stesso punto; tela comune."""
    sx = max(a[0] for a in ancora)
    su = max(a[1] for a in ancora)
    dx = max(p.shape[1] - a[0] for p, a in zip(pose, ancora))
    giu = max(p.shape[0] - a[1] for p, a in zip(pose, ancora))
    out = []
    for p, (ax, ay) in zip(pose, ancora):
        t = np.zeros((su + giu, sx + dx, 4), np.uint8)
        t[su - ay:su - ay + p.shape[0], sx - ax:sx - ax + p.shape[1]] = p
        out.append(t)
    return out


def scrivi_specie(man, nome, pivot, anim, scala, fps, colori=32):
    tutte = [c for v in anim.values() for c in v]
    y0, y1, x0, x1 = riquadro_di(tutte)
    voce = {"pivot": pivot, "animations": {}}
    for a, celle in anim.items():
        pose = [riduci(c[y0:y1, x0:x1], scala, colori=colori) for c in celle]
        salva_png(striscia(pose), C3 / "mostri" / nome / f"{a}.png")
        voce["frame_h"], voce["frame_w"] = pose[0].shape[:2]
        voce["animations"][a] = {"file": f"{nome}/{a}.png", "frames": len(pose), "fps": fps[a][0], "loop": fps[a][1]}
    man[nome] = voce
    print(nome, voce["frame_w"], voce["frame_h"])


# --- Nemici ----------------------------------------------------------------------------------

def mostri():
    man = {}
    t = Tavola("originali/lepisma-tavola.jpg")
    r = t.righe([60, 215, 400, 590, 788], 6)
    # ogni riga ha la sua linea dei piedi: si riportano tutte sulla stessa
    pose, ancore, nomi = [], [], []
    for i, riga in enumerate(r):
        ys = [np.nonzero(p[..., 3].any(1))[0].max() for p in riga[:4 if i == 3 else 6]]
        base = int(np.median(ys)) + 1
        for j, p in enumerate(riga):
            if i in (0, 2):  # corsa e rovesciata: via le punte delle antenne della posa accanto
                p[..., 3] = np.where(pulisci(p[..., 3] > 0, 0.05), 255, 0)
            cx = p.shape[1] // 2 + round((j - 2.5) * DERIVA_LEPISMA)
            pose.append(p)
            ancore.append((cx, base))
            nomi.append(i)
    # l'arco è più alto dei passi: le antenne giù escono sotto i piedi, si tiene la linea delle zampe
    pose = allinea(pose, ancore)
    f = [[p for p, n in zip(pose, nomi) if n == i] for i in range(4)]
    scrivi_specie(man, "lepisma", "bottom-center", {
        "corsa": f[0], "arco": f[1][:4], "riflesso": [f[1][4], f[1][3]], "rovesciata": f[2],
        "colpito": f[3][:2], "distruzione": f[3][2:],
    }, 0.165, {"corsa": (14, True), "arco": (9, False), "riflesso": (10, False), "rovesciata": (9, True),
               "colpito": (12, False), "distruzione": (10, False)})

    t = Tavola("originali/campana-tavola.jpg")
    r = t.righe([36, 178, 322, 464, 608, 768], 6, quota=0.001)
    pose, ancore, nomi = [], [], []
    for i in (0, 1, 2, 4):
        for p in r[i]:
            m = p[..., 3] > 0
            alto = np.nonzero(m.any(1))[0].min()
            gambo = np.nonzero(m[alto:alto + 8].any(0))[0]
            pose.append(p)
            ancore.append((int(gambo.mean()), alto))
            nomi.append(i)
    pose = allinea(pose, ancore)
    f = {i: [p for p, n in zip(pose, nomi) if n == i] for i in (0, 1, 2, 4)}
    scrivi_specie(man, "campana", "top-center", {
        "attesa": f[0], "sveglia": f[1], "suona": f[2], "colpito": f[4][:2], "distruzione": f[4][2:],
    }, 0.22, {"attesa": (5, True), "sveglia": (7, False), "suona": (12, True), "colpito": (12, False), "distruzione": (10, False)})
    scrivi_specie(man, "onda", "center", {"onda": r[3][:5], "fine": r[3][5:]}, 0.27,
                  {"onda": (9, False), "fine": (8, False)}, 12)
    (C3 / "mostri/animazioni.json").write_text(json.dumps(man, indent=1))


# --- Cervo Volante di Quarzo -------------------------------------------------------------------

S_CER = 0.54


def cervo():
    t = Tavola("originali/cervo-momenti.jpg", 10)
    r = t.righe([25, 215, 400, 592, 788], 6, quota=0.0015)
    pose, ancore, nomi = [], [], []
    for i, riga in enumerate(r):
        for j, p in enumerate(riga):
            if i == 2 and j < 2:
                # la riga di crepe disegnata sul bordo della cella è della parete: via (la parete è nel gioco)
                m = p[..., 3] > 0
                p = p.copy()
                lab, n = nd.label(m)
                tot = nd.sum(m, lab, range(1, n + 1))
                p[..., 3] = np.where(lab == int(np.argmax(tot)) + 1, 255, 0)
            if i == 1:
                # la polvere tagliata dal bordo della cella: la fa il gioco
                rgb = p[..., :3].astype(int)
                polvere = (p[..., 3] > 0) & (rgb.min(-1) > 125) & (rgb[..., 0] > rgb[..., 2] + 8)
                polvere = nd.binary_dilation(nd.binary_opening(polvere, iterations=2), iterations=5)
                polvere[:, :int(p.shape[1] * .5)] = False
                p = p.copy()
                p[polvere, 3] = 0
                m = pulisci(p[..., 3] > 0, 0.05, 1)
                p[..., 3] = np.where(m, 255, 0)
            m = p[..., 3] > 0
            pose.append(p)
            ancore.append((p.shape[1] // 2 + round((j - 2.5) * DERIVA_CERVO), 0))
            nomi.append((i, j))
    # linea dei piedi per riga (mediana delle pose: la zampa sollevata non conta)
    for i in range(4):
        idx = [k for k, n in enumerate(nomi) if n[0] == i]
        base = int(np.median([np.nonzero(pose[k][..., 3].any(1))[0].max() for k in idx])) + 1
        for k in idx:
            ancore[k] = (ancore[k][0], base)
    pose = [np.pad(p, ((0, 0), (round(18 / S_CER), 0), (0, 0))) for p in allinea(pose, ancore)]
    y0, y1, x0, x1 = riquadro_di(pose)
    x0 -= round(18 / S_CER)  # il corpo resta dov'era rispetto ai bersagli (9 pixel più a destra del centro della tela)
    base = max(a[1] for a in ancore) - y0
    ridotte = {n: riduci(p[y0:y1, x0:x1], S_CER, colori=40) for p, n in zip(pose, nomi)}
    gruppi = {"cammina": [(0, j) for j in range(6)], "carica": [(1, j) for j in range(6)],
              "incastrato": [(2, 0), (2, 1), (2, 1)], "aperto": [(2, j) for j in range(2, 6)],
              "sconfitta": [(3, j) for j in range(6)]}
    cart = C3 / "cervo"
    for a, ch in gruppi.items():
        salva_png(striscia([ridotte[c] for c in ch]), cart / f"{a}.png")
    fh, fw = ridotte[(0, 0)].shape[:2]
    # il geode acceso: i viola chiari nella metà destra della posa ad ali aperte
    p = ridotte[(2, 2)].astype(int)
    g = (p[..., 3] > 0) & (p[..., 2] > 170) & (p[..., 2] > p[..., 1] + 40)
    g[:, :fw // 2] = False
    ys, xs = np.nonzero(g)
    m = ridotte[(2, 0)][..., 3] > 0  # la posa conficcata nella parete
    info = {"frame_w": fw, "frame_h": fh, "piedi": round(base * S_CER),
            "geode": [int(np.percentile(xs, 3)), int(np.percentile(ys, 3)), int(np.percentile(xs, 97)), int(np.percentile(ys, 97))],
            "mandibole": int(np.nonzero(m.any(0))[0].min())}
    # ali, dalla prima versione della tavola (nella seconda sono tinte di verde)
    prima = Tavola("prime-versioni/cervo-pezzi.jpg", 22)
    for n, q in (("ala_chiusa", (935, 250, 1118, 370)), ("ala_aperta", (1120, 235, 1355, 380))):
        out = riduci(prima.pezzo(*q), S_CER, colori=20)
        c = out[..., :3].astype(int)
        c[..., 1] = np.minimum(c[..., 1], (c[..., 0] + c[..., 2]) // 2)  # niente verde nel velo
        out[..., :3] = c.astype(np.uint8)
        salva_png(out, cart / f"{n}.png")
    k = Tavola("originali/cervo-pezzi.jpg")
    for i, q in enumerate([(828, 640, 870, 705), (888, 638, 935, 705), (950, 645, 1002, 702)]):
        salva_png(riduci(k.pezzo(*q), 0.2, colori=16), cart / f"scheggia_{i}.png")
    scoppio = [k.pezzo(*q, quota=0, stretto=False) for q in ((1005, 605, 1121, 738), (1097, 605, 1213, 738), (1230, 605, 1346, 738))]
    scoppio[0][:, int(108 * k.f):] = 0
    scoppio[1][:, :int(12 * k.f)] = 0
    salva_png(striscia([riduci(p, 0.3, colori=16) for p in scoppio]), cart / "scoppio.png")
    (cart / "cervo.json").write_text(json.dumps(info, indent=1))
    print("cervo", info)


# --- Fondali -------------------------------------------------------------------------------------

def fondali():
    cart = C3 / "fondali"
    a = apri("originali/fondale-geode.jpg")
    pieno = np.full(a.shape[:2], 255, np.uint8)
    out = riduci(np.dstack([a, pieno]), misura=(1440, 360), colori=48)
    salva_png(ripetibile(out, 60, 1), cart / "geode.png")
    a = apri("originali/fondale-cristalli.jpg")
    rgb, fg = senza_verde(a, 40)
    # i vetri lontani sono velati di verde: si riportano al grigio lilla
    c = rgb.astype(int)
    c[..., 1] = np.minimum(c[..., 1], np.minimum(c[..., 0], c[..., 2]) + 2)
    fg = pulisci(nd.binary_opening(fg, iterations=2), 0.002)
    out = riduci(np.dstack([c.astype(np.uint8), (fg * 255).astype(np.uint8)]), misura=(1440, 360), colori=48)
    salva_png(ripetibile_alfa(out, 40), cart / "cristalli.png")
    rgb, fg = senza_verde(apri("originali/fondale-primo-piano.jpg"))
    h = fg.shape[0]
    ys = np.nonzero(fg[h // 2:].any(1))[0].min() + h // 2
    out = riduci(np.dstack([rgb, (fg * 255).astype(np.uint8)])[ys:], 0.3, colori=24)
    salva_png(ripetibile_alfa(out, 24), cart / "primo_piano.png")
    a = apri("originali/fondale-arena.jpg")
    out = riduci(np.dstack([a, np.full(a.shape[:2], 255, np.uint8)]), misura=(800, 400), colori=64)
    salva_png(out, cart / "arena.png")


# --- Terreno ----------------------------------------------------------------------------------------

S_TER = 0.25


def terreno():
    t = Tavola("originali/tavola-cristallo.jpg")
    cart = C3 / "terreno"
    cart.mkdir(parents=True, exist_ok=True)
    X = [103, 256, 408, 561, 713, 866, 1018, 1170]
    W = 126
    info = {}

    def cella(r_y, c, h, taglia=1.5):
        return t.pezzo(X[c] + taglia, r_y[0], X[c] + W - taglia, r_y[1], quota=0, stretto=False)

    def pieno(celle, scuro=1.0, giunta=8):
        a = np.concatenate([c[6:-6, 6:-6, :3] for c in celle], axis=1)
        a = (a.astype(float) * scuro).astype(np.uint8)
        a = riduci(np.dstack([a, np.full(a.shape[:2], 255, np.uint8)]), S_TER, colori=40)[..., :3]
        return ripetibile(ripetibile(a, giunta, 1), giunta, 0)

    cristallo = [cella((234, 361), c, W) for c in (4, 5, 6, 7)]
    fasce = [cella((234, 361), c, W) for c in (0, 1, 2, 3)]
    # roccia: cristalli fitti molto scuriti, che si legano al bruno viola sotto la crosta
    roccia = pieno(cristallo, 0.5)
    salva_png(roccia, cart / "geode_pieno.png")
    salva_png(pieno(fasce, 0.62), cart / "agata_pieno.png")
    salva_png(pieno([cella((842, 968), c, W) for c in (0, 1)], 0.8), cart / "scura_pieno.png")

    def cima(nome, celle, colori=40):
        # sotto la crosta il bruno piatto diventa trasparente: si vede il riempimento
        a = affianca(celle)
        c = riduci(a, S_TER, colori=colori)
        ys = c[..., :3].astype(int)
        piatto = ys.sum(-1) < 165
        piatto = nd.binary_opening(piatto, iterations=2)
        piatto[:10] = False
        c[piatto, 3] = 0
        c = ripetibile_alfa(c, 6)
        # la quota del piano: prima riga coperta quasi per intero
        bordo = bordo_pieno(c, 0.9)
        tolte = max(0, bordo - 6)
        c = c[tolte:]
        salva_png(c, cart / f"{nome}_cima.png")
        info[nome] = {"cima_h": c.shape[0], "cima_bordo": min(bordo, 6)}

    cima("geode", [cella((84, 208), 1, W), cella((84, 208), 2, W), cella((84, 208), 1, W)[:, ::-1]])
    liscia = [t.pezzo(X[c] + 1.5, 753, X[c] + W - 1.5, 815, quota=0, stretto=False) for c in (1, 0)]
    a = affianca(liscia)
    c = riduci(a, S_TER, colori=32)
    c = ripetibile(c, 8, 1)
    c = c[int(np.argmax((c[..., 3] > 0).mean(1) > .9)):]
    salva_png(c, cart / "agata_cima.png")
    info["agata"] = {"cima_h": c.shape[0], "cima_bordo": 1}
    # blocchi incrinati: mattoni di cristallo chiaro
    b = [t.pezzo(X[c], 386, X[c] + W + 2, 513, 0.2) for c in (5, 6)]
    h = min(p.shape[0] for p in b) - 24
    frag = np.concatenate([p[12:12 + h, 14:-14, :3] for p in b], axis=1)
    frag = riduci(np.dstack([frag, np.full(frag.shape[:2], 255, np.uint8)]), S_TER, colori=32)[..., :3]
    salva_png(ripetibile(ripetibile(frag, 4, 1), 4, 0), cart / "fragile_c3_pieno.png")
    # solo il filo di sale in cima: sotto si devono vedere i cristalli incrinati
    sottile = np.asarray(Image.open(cart / "geode_cima.png"))[:14]
    salva_png(sottile, cart / "fragile_c3_cima.png")
    info["fragile_c3"] = {"cima_h": 14, "cima_bordo": info["geode"]["cima_bordo"]}
    # la volta: bordo inferiore coi cristalli che pendono (riga 4)
    v = affianca([t.pezzo(X[c] + 1.5, 539, X[c] + W - 1.5, 660, quota=0, stretto=False) for c in (1, 4, 2, 6, 5, 3)])
    v = riduci(v, S_TER, colori=40)
    piatto = nd.binary_opening(v[..., :3].astype(int).sum(-1) < 165, iterations=2)
    piatto[14:] = False
    v[piatto, 3] = 0
    corpo = int(np.nonzero((v[..., 3] > 0).mean(1) > .9)[0].max()) + 1
    v = ripetibile_alfa(v, 5)
    salva_png(v, cart / "volta.png")
    info["volta"] = {"corpo": corpo}
    (cart / "terreno.json").write_text(json.dumps(info, indent=1))
    print("terreno", info)


# --- Oggetti -----------------------------------------------------------------------------------------

def oggetti():
    t = Tavola("originali/tavola-risonanza.jpg")
    cart = C3 / "oggetti"
    # piattaforme risonanti: tutti gli stati nella stessa tela, col piano alla stessa riga
    S = 0.3
    for nome, celle, meta, y0, y1, piano in (
            ("grande", (175, 438, 700, 963, 1225), 125, 72, 245, 110),
            ("piccola", (175, 438, 700, 963, 1225), 95, 285, 425, 308)):
        pose = []
        for i, cx in enumerate(celle):
            p = t.pezzo(cx - meta, y0, cx + meta, y1, quota=0, stretto=False)
            pose.append(riduci(p, S, colori=24))
        salva_png(striscia(pose), cart / f"piattaforma_{nome}.png")
    dati = {"piattaforme": {
        "grande": {"piano": round((110 - 72) * t.f * S) + 1, "largo": round(210 * t.f * S)},
        "piccola": {"piano": round((308 - 285) * t.f * S) + 1, "largo": round(140 * t.f * S)}}}
    pose = [riduci(t.pezzo(cx - 70, 455, cx + 70, 631, quota=0, stretto=False), S, colori=24) for cx in (150, 315, 479)]
    salva_png(striscia(pose), cart / "diapason.png")
    pose = [riduci(t.pezzo(cx - 70, 455, cx + 70, 631, quota=0.05, stretto=False), S, colori=24) for cx in (710, 886, 1060)]
    salva_png(striscia(pose), cart / "specchio.png")
    for nome, q, s in (("punte", (70, 688, 351, 788), 0.25), ("punte_volta", (416, 688, 698, 788), 0.25),
                       ("gruppo_1", (95, 852, 220, 980), 0.25), ("gruppo_2", (270, 840, 425, 980), 0.25),
                       ("geode_rotto", (480, 850, 640, 980), 0.25), ("trave", (734, 688, 1051, 981), 0.4),
                       ("telescopio", (1105, 770, 1310, 980), 0.22)):
        out = riduci(t.pezzo(*q), s, colori=32)
        salva_png(out, cart / f"{nome}.png")
        print(nome, out.shape[1], out.shape[0])  # per le punte poi serve tools/ricolora_punte.py, che le fa rosse
    (cart / "oggetti.json").write_text(json.dumps(dati, indent=1))


if __name__ == "__main__":
    mostri()
    cervo()
    fondali()
    terreno()
    oggetti()
