"""Ritaglia le tavole del livello 3 del bioma E («Il Cantiere») e scrive assets/e_3_cantiere.

Uso: python3 tools/ritaglia_e3.py [cartella con originali/]
(predefinita: /mnt/project-files/salmastra/bioma-e/livello3). Poi: godot --headless --path . --import

Le tavole originali restano nella cartella del progetto, non nel repository.

Uscite:
- assets/e_3_cantiere/fondali/{notte,gru,primo_piano,arena}.png
- assets/e_3_cantiere/mostri/<specie>/<animazione>.png e animazioni.json (Cane tenaglia, Rana pressa; a sinistra)
- assets/e_3_cantiere/gru/: strisce della Gru, gancio, penna e gru.json (perno, piedi, forno, becco nel fotogramma)
- assets/e_3_cantiere/terreno/: cime, riempimenti, nastro, trave e terreno.json
- assets/e_3_cantiere/oggetti/: magnete, pressa a pezzi, piattaforme appese, volano, forni, leve, decori
"""
from pathlib import Path
import json
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ritaglia_c3 as base  # noqa: E402
from prepara_livello3 import riduci, ripetibile, affianca, bordo_pieno  # noqa: E402
from ritaglia_b3 import pulisci, striscia, salva_png, ripetibile_alfa  # noqa: E402

E3 = Path(__file__).resolve().parent.parent / "assets/e_3_cantiere"
base.FONTE = Path(sys.argv[1] if len(sys.argv) > 1 else "/mnt/project-files/salmastra/bioma-e/livello3") / "originali"


def tavola(nome, soglia=14):
    """I riquadri qui sotto sono misurati sulle tavole ridotte a 1400 pixel di larghezza."""
    return base.Tavola(nome + ".jpg", soglia)


def viola(rgb, quanto=1.0):
    """Riporta i verdi acqua verso il viola ardesia: il freddo e l'acqua arrivano solo nel finale."""
    a = rgb.astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    k = np.clip((np.minimum(g, b) - r - 4) / 14.0, 0, 1) * quanto
    m = a.mean(-1)
    for i, v in enumerate((0.98, 0.93, 1.09)):
        a[..., i] = a[..., i] * (1 - k) + m * v * k
    return a.clip(0, 255).astype(np.uint8)


def opaca(a):
    return np.dstack([a, np.full(a.shape[:2], 255, np.uint8)])


# --- Nemici ----------------------------------------------------------------------------------

def posa(t, cx, fondo, larga, alta, quota=0.0015, giu=3):
    """Una posa in una finestra fissa: larga e alta in misure ridotte, centro in cx, piedi sul fondo.
    Le finestre che escono dalla tavola si completano col vuoto."""
    f = t.f
    w, h = int(round(larga * f)), int(round((alta + giu) * f))
    x0, y0 = int(round((cx - larga / 2) * f)), int(round((fondo - alta) * f))
    H, W = t.fg.shape
    tela = np.zeros((h, w, 4), np.uint8)
    xa, xb, ya, yb = max(0, x0), min(W, x0 + w), max(0, y0), min(H, y0 + h)
    m = pulisci(t.fg[ya:yb, xa:xb].copy(), quota)
    tela[ya - y0:yb - y0, xa - x0:xb - x0] = np.dstack([t.rgb[ya:yb, xa:xb], (m * 255).astype(np.uint8)])
    tela[tela[..., 3] == 0] = 0
    return tela


def a_terra(p, giu=3):
    """Abbassa una posa disegnata in volo finché tocca il fondo: l'altezza del salto la dà il codice."""
    ys = np.nonzero(p[..., 3].any(1))[0]
    return np.roll(p, p.shape[0] - giu - 1 - ys.max(), axis=0)


def scrivi_specie(man, nome, anim, scala, fps, colori=64):
    voce = {"pivot": "bottom-center", "animations": {}}
    for a, v in anim.items():
        ridotte = [riduci(p, scala, colori=colori) for p in v]
        salva_png(striscia(ridotte), E3 / "mostri" / nome / f"{a}.png")
        voce["frame_h"], voce["frame_w"] = ridotte[0].shape[:2]
        voce["animations"][a] = {"file": f"{nome}/{a}.png", "frames": len(v), "fps": fps[a][0], "loop": fps[a][1]}
    man[nome] = voce
    print(nome, voce["frame_w"], voce["frame_h"])


def mostri():
    man = {}
    t = tavola("cane-tenaglia-tavola")
    r = [[posa(t, 158 + 217.5 * c, b, 214, 128) for c in range(6)] for b in (174, 315, 460, 606, 750)]
    scrivi_specie(man, "cane", {
        "siede": r[0][:3], "sveglia": r[0][3:], "corsa": r[1], "balzo": r[2][:3] + [r[2][4]], "atterra": [r[2][5]],
        "piantato": r[3][:4], "colpito": r[3][4:], "distruzione": r[4],
    }, 0.21, {"siede": (4, True), "sveglia": (8, False), "corsa": (15, True), "balzo": (9, False), "atterra": (8, False),
              "piantato": (6, False), "colpito": (16, False), "distruzione": (11, False)})
    t = tavola("rana-pressa-tavola")
    r = [[posa(t, 118 + 233 * c, b, 226, 168) for c in range(6)] for b in (182, 377, 573, 767)]
    salto = [r[1][0]] + [a_terra(p) for p in r[1][1:4]]
    scrivi_specie(man, "rana", {
        "ferma": r[0][:5], "carica": [r[0][5]], "salto": salto, "schianto": r[1][4:],
        "sfiata": r[2][:4], "colpito": r[2][4:], "distruzione": r[3],
    }, 0.235, {"ferma": (5, True), "carica": (6, False), "salto": (7, False), "schianto": (9, False),
               "sfiata": (5, False), "colpito": (16, False), "distruzione": (11, False)})
    (E3 / "mostri/animazioni.json").write_text(json.dumps(man, indent=1))


# --- La Gru ---------------------------------------------------------------------------------------

S_GRU = 0.6
L_GRU, A_GRU = 268, 182  # finestra di ogni posa (misure ridotte)
PERNO = 134


def gru():
    a, b = tavola("gru-momenti", 10), tavola("gru-momenti-2", 10)
    fondi = [191, 389, 585, 775]
    pose = {}
    # il corpo sta fermo e si muovono collo e ali: si allinea sul petto, misurato a mano per ogni riga
    centri = {("a", 1): [122, 357, 590, 822, 1052, 1286], ("a", 2): [124, 358, 599, 838, 1070, 1306],
              ("b", 0): [122, 356, 592, 822, 1056, 1290], ("b", 3): [146, 378, 612, 836, 1058, 1284]}
    for (q, r), cc in centri.items():
        t = a if q == "a" else b
        for c, cx in enumerate(cc):
            pose[(q, r, c)] = posa(t, cx, fondi[r], L_GRU, A_GRU, 0.08)  # via anche penne e scintille: le fa il codice
    gruppi = {"cammina": [("b", 0, c) for c in range(6)],
              "ali": [("a", 1, 0), ("a", 1, 4), ("a", 1, 1)], "lancia": [("a", 1, 2), ("a", 1, 3), ("a", 1, 4)],
              "mira": [("a", 2, 0)], "piega": [("a", 2, 1)], "becca": [("a", 2, 2), ("a", 2, 3)],
              "piantata": [("a", 2, 4), ("a", 2, 5)], "sconfitta": [("b", 3, c) for c in range(6)]}
    cart = E3 / "gru"
    for nome, ch in gruppi.items():
        ridotte = [riduci(pose[c], S_GRU, colori=128) for c in ch]
        salva_png(striscia(ridotte), cart / f"{nome}.png")
    fh, fw = ridotte[0].shape[:2]
    p = riduci(pose[("a", 2, 4)], S_GRU, colori=128).astype(int)
    # il forno acceso: gli aranci chiari nel petto; il becco: il punto più basso a sinistra
    g = (p[..., 3] > 0) & (p[..., 0] > 195) & (p[..., 0] - p[..., 2] > 120)
    g[:, :int(fw * .35)] = g[:, int(fw * .6):] = False
    g[:int(fh * .3)] = False
    ys, xs = np.nonzero(g)
    bx = np.nonzero(p[fh - 13:fh - 9, :int(fw * .38), 3].any(0))[0]
    info = {"frame_w": fw, "frame_h": fh, "piedi": round(A_GRU * a.f * S_GRU), "perno": round(PERNO * a.f * S_GRU),
            "forno": [int(np.median(xs)), int(np.median(ys))], "becco": int(bx.min()) + 5}
    (cart / "gru.json").write_text(json.dumps(info, indent=1))
    # la posa col gancio calato: si toglie quello corto dipinto sotto il petto, quello vero lo muove il codice
    q = riduci(pose[("b", 0, 0)], S_GRU, colori=128)
    q[146:184, 112:137, 3] = 0
    q[q[..., 3] == 0] = 0
    salva_png(q, cart / "cala.png")
    k = tavola("gru-pezzi")
    salva_png(riduci(k.pezzo(552, 508, 594, 586), 0.42, colori=20), cart / "gancio.png")
    salva_png(riduci(k.pezzo(630, 440, 775, 484), 0.22, colori=16), cart / "penna.png")
    print("gru", info)


# --- Fondali -------------------------------------------------------------------------------------

def fondali():
    cart = E3 / "fondali"
    salva_png(ripetibile(riduci(opaca(viola(base.apri("fondale-notte.jpg"), 0.6)), misura=(1440, 360), colori=56), 60, 1), cart / "notte.png")
    rgb, fg = base.senza_verde(base.apri("fondale-gru.jpg"), 16)
    rgb = viola(rgb)
    # due figure nel buio del portone: si coprono col nero del portone
    f = rgb.shape[1] / 1400
    y0, y1, x0, x1 = [int(v * f) for v in (248, 292, 856, 904)]
    zona = rgb[y0:y1, x0:x1]
    zona[:] = np.minimum(zona, np.array([34, 26, 34], np.uint8))
    fg = pulisci(fg, 0.0005)
    out = riduci(np.dstack([rgb, (fg * 255).astype(np.uint8)]), misura=(1440, 360), colori=56)
    salva_png(ripetibile_alfa(out, 24), cart / "gru.png")
    rgb, fg = base.senza_verde(base.apri("fondale-primo-piano.jpg"))
    ys = np.nonzero(fg.any(1))[0].min()
    out = riduci(np.dstack([viola(rgb), (pulisci(fg, 0.001) * 255).astype(np.uint8)])[ys:], 0.3, colori=28)
    salva_png(ripetibile_alfa(out, 24), cart / "primo_piano.png")
    salva_png(riduci(opaca(viola(base.apri("fondale-arena.jpg"), 0.7)), misura=(800, 400), colori=72), cart / "arena.png")


# --- Terreno ----------------------------------------------------------------------------------------

S_TER = 0.25
X = [22, 194.5, 367, 539.5, 711.5, 884, 1056, 1228.5]
W = 149


def lamiere(cella, colonne=5, file=4):
    """Una parete di lastre diverse una dall'altra: file sfalsate, lastre più chiare o più scure, colate di ruggine.
    Il tono cambia sulle giunture, mai a metà lastra. Il viola della tavola va verso il ferro bruno, come la
    banchina e i tubi che le stanno accanto."""
    caso = np.random.default_rng(34)
    h, w, _ = cella.shape
    giunto = 24                 # riga fra la lastra di sopra e quella di sotto
    fasce = ((0, giunto + 1, 24), (giunto + 1, h, 14))   # da, a, colonna della giuntura verticale
    esito = np.zeros((h * file, w * colonne, 3))
    for r in range(file):
        fila = np.tile(cella, (1, colonne, 1)).astype(float)
        luce = fila.mean(-1, keepdims=True)
        for da, a, x0 in fasce:
            for n in range(colonne):
                x = (x0 + n * w + np.arange(w)) % (w * colonne)
                y = np.arange(da, a)[:, None]
                tinta = np.array((1.06, 0.93, 0.98)) if caso.random() < 0.7 else np.array((1.0, 0.94, 1.05))
                fila[y, x] = (fila[y, x] * 0.3 + luce[y, x] * tinta * 0.7) * caso.uniform(0.64, 0.8)
                # colate di ruggine: nascono dai chiodi del bordo alto e si assottigliano
                for _ in range(caso.integers(0, 3)):
                    c, lungo = caso.integers(5, w - 6), caso.integers(8, a - da - 2)
                    for j in range(lungo):
                        k = 0.42 * (1 - j / lungo)
                        for d in range(2 if j < lungo * 0.55 else 1):
                            q = (x[0] + c + d) % (w * colonne)
                            fila[da + j, q] = fila[da + j, q] * (1 - k) + luce[da + j, q] * np.array((1.1, 0.72, 0.52)) * k
        if r % 2:
            fila = fila[:, ::-1]
        esito[r * h:(r + 1) * h] = np.roll(fila, (r % 2) * (w // 2) + r * 7, axis=1)
    return esito.clip(0, 255).astype(np.uint8)


def terreno():
    t = tavola("tavola-cantiere")
    t.rgb = viola(t.rgb)
    cart = E3 / "terreno"
    info = {}

    def cella(c, y0, y1, taglia=1.5):
        return t.pezzo(X[c] + taglia, y0, X[c] + W - taglia, y1, quota=0, stretto=False)

    def pieno(celle, scuro=1.0, giunta=8, bordo=6):
        a = np.concatenate([c[bordo:-bordo, bordo:-bordo, :3] for c in celle], axis=1)
        a = (a.astype(float) * scuro).astype(np.uint8)
        a = riduci(opaca(a), S_TER, colori=40)[..., :3]
        return ripetibile(ripetibile(a, giunta, 1), giunta, 0)

    def cima(nome, celle, giunta=6, sopra=4):
        c = riduci(affianca(celle), S_TER, colori=36)
        bordo = bordo_pieno(c, 0.9)
        tolte = max(0, bordo - sopra)
        c = ripetibile_alfa(c[tolte:], giunta)
        salva_png(c, cart / f"{nome}_cima.png")
        info[nome] = {"cima_h": c.shape[0], "cima_bordo": bordo - tolte}

    # banchina: lastre chiodate sopra, mattoni sotto (la sabbia dipinta in fondo alla cella non serve)
    cima("banchina", [cella(1, 56, 134), cella(2, 56, 134)])
    mattoni = [t.pezzo(24, 366, 92, 512, 0, False), t.pezzo(276, 366, 342, 512, 0, False)]
    salva_png(pieno(mattoni, 0.62, 5), cart / "banchina_pieno.png")
    # rottami pressati
    cima("rottami", [cella(c, 200, 270) for c in (0, 1, 2, 3)])
    salva_png(pieno([cella(c, 232, 341) for c in (1, 2, 1)], 0.66, 6, 3), cart / "rottami_pieno.png")
    # lamiera chiodata: pareti e soffitti dello scafo e delle officine
    salva_png(lamiere(pieno([cella(0, 880, 1027)], 1.35, 4, 4)), cart / "lamiera_pieno.png")
    salva_png(np.asarray(Image.open(cart / "banchina_cima.png"))[:9], cart / "lamiera_cima.png")
    info["lamiera"] = {"cima_h": 9, "cima_bordo": info["banchina"]["cima_bordo"]}
    # sfondo di tubi per gli interni
    salva_png(pieno([cella(c, 880, 1027) for c in (4, 5, 6, 7)], 1.1, 3, 3), cart / "tubi_pieno.png")
    # mattoni rotti: la faccia davanti dei tre blocchi, senza il fianco di destra
    facce = [t.pezzo(x0, 402, x0 + 74, 502, 0, False)[4:-4, 4:-4] for x0 in (893, 1066, 1239)]
    a = np.concatenate([f[..., :3] for f in facce], axis=1)
    a = riduci(opaca(a), S_TER, colori=32)[..., :3]
    salva_png(ripetibile(ripetibile(a, 4, 1), 4, 0), cart / "fragile_pieno.png")
    salva_png(np.asarray(Image.open(cart / "banchina_cima.png"))[:6], cart / "fragile_cima.png")
    info["fragile"] = {"cima_h": 6, "cima_bordo": info["banchina"]["cima_bordo"]}

    # nastro e trave: estremità, due centri, estremità, tutti alti uguali
    def pezzi(nome, y0, y1, colonne):
        out = []
        for i, c in enumerate(colonne):
            x0 = X[c] - (4 if i == 0 else 0) + (0 if i == 0 else 1.5)
            x1 = X[c] + W + (4 if i == len(colonne) - 1 else -1.5)
            p = t.pezzo(x0, y0, x1, y1, 0.004, False)
            out.append(riduci(p, S_TER, colori=36))
        for i, p in enumerate(out):
            salva_png(p, cart / f"{nome}_{i}.png")
        info[nome] = {"h": out[0].shape[0], "w": [p.shape[1] for p in out]}

    pezzi("nastro", 550, 674, (0, 1, 2, 3))
    pezzi("trave", 718, 848, (0, 1, 2, 3))
    montante = t.pezzo(748, 710, 824, 856, 0, False)
    salva_png(ripetibile_alfa(riduci(montante, S_TER, colori=24).transpose(1, 0, 2), 4).transpose(1, 0, 2), cart / "montante.png")
    (cart / "terreno.json").write_text(json.dumps(info, indent=1))
    print("terreno", info)
    ogg = E3 / "oggetti"
    for nome, q in (("trave_rotta", (1056, 706, 1200, 814)), ("trave_catena", (1229, 706, 1362, 846))):
        salva_png(riduci(t.pezzo(*q, quota=0.003), S_TER, colori=24), ogg / f"{nome}.png")


# --- Oggetti -----------------------------------------------------------------------------------------

def oggetti():
    t = tavola("tavola-macchine")
    cart = E3 / "oggetti"
    # il magnete spento e acceso, senza catena né fulmini (li disegna il codice)
    for nome, cx, y0 in (("magnete_0", 145.5, 96), ("magnete_1", 700, 90)):
        p = t.pezzo(cx - 67, y0, cx + 67, y0 + 65, 0.05, True)
        salva_png(riduci(p, 0.36, colori=28), cart / f"{nome}.png")
    salva_png(riduci(t.pezzo(132, 2, 158, 52, 0.02), 0.3, colori=16), cart / "catena.png")
    # la pressa a pezzi: telaio svuotato, stelo e maglio
    S = 0.45
    p = t.pezzo(38, 216, 254, 498, 0.01, False)
    f = t.f

    def buco(x0, y0, x1, y1):
        p[int((y0 - 216) * f):int((y1 - 216) * f), int((x0 - 38) * f):int((x1 - 38) * f), 3] = 0
    buco(105, 322, 187, 479)
    buco(92, 344, 105, 390)
    # il montante sinistro, coperto in parte dal maglio: si ricopia da un tratto libero più in basso
    alto = int(48 * f)
    y_da, y_a = int((394 - 216) * f), int((343 - 216) * f)
    x0, x1 = int((62 - 38) * f), int((105 - 38) * f)
    p[y_a:y_a + alto, x0:x1] = p[y_da:y_da + alto, x0:x1]
    salva_png(riduci(p, S, colori=40), cart / "pressa_telaio.png")
    salva_png(riduci(t.pezzo(93, 346, 187, 389, 0.05), S, colori=24), cart / "pressa_maglio.png")
    salva_png(riduci(t.pezzo(688, 352, 710, 412, 0.05), S, colori=12), cart / "pressa_stelo.png")
    salva_png(riduci(t.pezzo(34, 524, 256, 684, 0.002), 0.3, colori=32), cart / "appesa.png")
    salva_png(riduci(t.pezzo(312, 524, 532, 684, 0.002), 0.3, colori=32), cart / "appesa_rotta.png")
    salva_png(riduci(t.pezzo(626, 534, 776, 682, 0.02), 0.4, colori=28), cart / "volano.png")
    # forni: spento e acceso (la fiamma è a parte)
    for i, x0 in enumerate((40, 318)):
        salva_png(riduci(t.pezzo(x0, 706, x0 + 214, 852, 0.05, True), 0.36, colori=48), cart / f"forno_{i}.png")
    fiamma = t.pezzo(544, 732, 740, 830, 0.02, False)
    c = fiamma[..., :3].astype(int)
    fuoco = (c[..., 0] > 205) & (c[..., 0] - c[..., 2] > 60) & (fiamma[..., 3] > 0)
    fuoco = nd.binary_fill_holes(nd.binary_closing(pulisci(fuoco, 0.02), iterations=2))
    fiamma[..., 3] = np.where(fuoco, 255, 0)
    salva_png(riduci(fiamma, 0.4, colori=24), cart / "fiamma.png")
    for nome, q, s in (("leva_0", (44, 892, 150, 1032), 0.24), ("leva_1", (208, 900, 324, 1032), 0.24),
                       ("elica", (374, 880, 536, 1032), 0.32), ("ancora", (580, 880, 790, 1032), 0.32),
                       ("lastre", (826, 898, 1032, 1032), 0.3), ("lampada_0", (1078, 892, 1184, 1010), 0.26)):
        salva_png(riduci(t.pezzo(*q, quota=0.004), s, colori=28), cart / f"{nome}.png")
    # la lampada accesa senza l'alone tondo: la luce la fa il gioco
    p = t.pezzo(1246, 892, 1352, 1010, 0.004, False)
    c = p[..., :3].astype(int)
    h, w = p.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    fuori = (np.abs(xx - (1311 - 1246) * f) > 21 * f) & (yy > 48 * f)
    p[fuori, 3] = 0
    p[(yy > (1006 - 892) * f), 3] = 0
    salva_png(riduci(p, 0.26, colori=28), cart / "lampada_1.png")
    k = tavola("gru-pezzi")
    for nome, q in (("cassa", (36, 622, 192, 768)), ("cassa_rotta", (212, 624, 402, 770))):
        salva_png(riduci(k.pezzo(*q, quota=0.004), 0.2, colori=32), cart / f"{nome}.png")


if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(4) as ex:
        for f in [ex.submit(g) for g in (mostri, gru, fondali, terreno, oggetti)]:
            f.result()
