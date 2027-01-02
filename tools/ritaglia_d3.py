"""Ritaglia le tavole del livello 3 del bioma D («La Cattedrale del Vento») e scrive assets/d_3_cattedrale.

Uso: python3 tools/ritaglia_d3.py [cartella con originali/]
(predefinita: /mnt/project-files/salmastra/bioma-d/livello3). Poi: godot --headless --path . --import

Le tavole originali restano nella cartella del progetto, non nel repository.

Uscite:
- assets/d_3_cattedrale/fondali/{tramonto,arcate,primo_piano,arena}.png
- assets/d_3_cattedrale/mostri/<specie>/<animazione>.png e animazioni.json (Libellula, Rotolacampo; a sinistra)
- assets/d_3_cattedrale/mantide/: strisce della Mantide di Vetro, lame di vento e mantide.json
- assets/d_3_cattedrale/terreno/: cime, riempimenti, piattaforma, volta e terreno.json
- assets/d_3_cattedrale/oggetti/: bocche d'aria, vortice, vele, lenti, canne, colonne, archi, bandiera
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

D3 = Path(__file__).resolve().parent.parent / "assets/d_3_cattedrale"
base.FONTE = Path(sys.argv[1] if len(sys.argv) > 1 else "/mnt/project-files/salmastra/bioma-d/livello3") / "originali"


def tavola(nome, larghezza, soglia=14):
    """Tavola i cui riquadri sono misurati su una riduzione di `larghezza` pixel."""
    t = base.Tavola(nome + ".jpg", soglia)
    t.f = t.a.shape[1] / larghezza
    return t


def righe(t, tagli_y, centro, passo, quota=0.003):
    """Sei celle per riga: centro della prima e passo misurati sul disegno (non sono 1/6 di tavola)."""
    return [[t.pezzo(max(0, centro + (c - 0.5) * passo), y0, centro + (c + 0.5) * passo, y1, quota, False) for c in range(6)]
            for y0, y1 in tagli_y]


def quadro(pose):
    """Finestra comune a tutte le pose, simmetrica in orizzontale (lo sprite si specchia)."""
    h = max(p.shape[0] for p in pose)
    w = max(p.shape[1] for p in pose)
    tele = []
    for p in pose:
        t = np.zeros((h, w, 4), np.uint8)
        t[:p.shape[0], :p.shape[1]] = p
        tele.append(t)
    m = np.any([t[..., 3] > 0 for t in tele], axis=0)
    ys, xs = np.nonzero(m)
    meta = max(w / 2 - xs.min(), xs.max() + 1 - w / 2)
    x0, x1 = max(0, int(w / 2 - meta)), min(w, int(np.ceil(w / 2 + meta)))
    return [t[ys.min():ys.max() + 1, x0:x1] for t in tele]


def scrivi_specie(man, nome, pivot, anim, scala, fps, colori=72):
    chiavi = [(a, i) for a, v in anim.items() for i in range(len(v))]
    pose = dict(zip(chiavi, quadro([anim[a][i] for a, i in chiavi])))
    voce = {"pivot": pivot, "animations": {}}
    for a, v in anim.items():
        ridotte = [riduci(pose[(a, i)], scala, colori=colori) for i in range(len(v))]
        salva_png(striscia(ridotte), D3 / "mostri" / nome / f"{a}.png")
        voce["frame_h"], voce["frame_w"] = ridotte[0].shape[:2]
        voce["animations"][a] = {"file": f"{nome}/{a}.png", "frames": len(v), "fps": fps[a][0], "loop": fps[a][1]}
    man[nome] = voce
    print(nome, voce["frame_w"], voce["frame_h"])


# --- Nemici ----------------------------------------------------------------------------------

def mostri():
    man = {}
    t = tavola("libellula-tavola", 1400)
    r = righe(t, [(45, 205), (225, 385), (408, 568), (588, 748)], 163, 215.5, 0.0015)
    scrivi_specie(man, "libellula", "center", {
        "ferma": r[0], "sale": r[1], "picchiata": r[2][:4], "colpito": r[2][4:], "distruzione": r[3],
    }, 0.2, {"ferma": (18, True), "sale": (18, True), "picchiata": (16, True), "colpito": (14, False), "distruzione": (12, False)})
    t = tavola("rotolacampo-tavola", 1400)
    # le righe poggiano tutte sul fondo della cella; la seconda ha un fotogramma in volo
    fondo = [167, 325, 482, 640]
    r = righe(t, [(b - 135, b + 4) for b in fondo], 155, 218, 0.0015)
    scrivi_specie(man, "rotolacampo", "bottom-center", {
        "rotola": r[0], "rimbalza": r[1], "gonfia": r[2][:4], "colpito": r[2][4:], "distruzione": r[3],
    }, 0.17, {"rotola": (12, True), "rimbalza": (10, False), "gonfia": (7, False), "colpito": (14, False), "distruzione": (14, False)})
    (D3 / "mostri/animazioni.json").write_text(json.dumps(man, indent=1))
    for i, q in enumerate([(125, 682, 190, 748), (335, 678, 410, 750), (558, 682, 620, 748)]):
        salva_png(riduci(t.pezzo(*q), 0.13, colori=12), D3 / "mostri/rotolacampo" / f"scheggia_{i}.png")


# --- Mantide di Vetro --------------------------------------------------------------------------

S_MAN = 0.5
MARGINE = 24  # misure della tavola ridotta a 1400


def mantide():
    t = tavola("mantide-momenti", 1400, 10)
    passo = 223.8
    fondo = [199, 391, 583, 766]  # linea dei piedi di ogni riga
    pose = {}
    for i, b in enumerate(fondo):
        for c in range(6):
            # nel fendente il corpo si allunga in avanti: le zampe di dietro restano ferme
            scarto = {(1, 2): 18, (1, 3): 24}.get((i, c), 0)
            cx = 138 + c * passo
            # la riga alta delle ali e delle lame arriva a 183 dai piedi
            p = t.pezzo(max(0, cx - 112), b - 183, cx + 112, b + 3, 0.0015, False)
            # margine a sinistra per l'affondo, uguale per tutte
            pose[(i, c)] = np.pad(p, ((0, 0), (int((MARGINE - scarto) * t.f), int(scarto * t.f)), (0, 0)))
    h = max(p.shape[0] for p in pose.values())
    w = max(p.shape[1] for p in pose.values())
    tele = {}
    for k, p in pose.items():
        q = np.zeros((h, w, 4), np.uint8)
        q[:p.shape[0], :p.shape[1]] = p
        tele[k] = riduci(q, S_MAN, colori=96)
    fh, fw = tele[(0, 0)].shape[:2]
    gruppi = {"cammina": [(0, c) for c in range(6)], "alza": [(2, 0), (1, 0), (1, 1)],
              "fendente": [(1, 2), (1, 3), (1, 4), (1, 5)], "ali": [(2, 1), (2, 2)],
              "raffica": [(2, 3), (2, 4), (2, 5), (2, 4)], "colpita": [(3, 0)],
              "sconfitta": [(3, c) for c in range(6)]}
    cart = D3 / "mantide"
    for a, ch in gruppi.items():
        salva_png(striscia([tele[c] for c in ch]), cart / f"{a}.png")
    # il cuore acceso: i gialli chiari nel petto della posa con le ali aperte
    p = tele[(2, 3)].astype(int)
    g = (p[..., 3] > 0) & (p[..., 0] > 225) & (p[..., 1] > 150) & (p[..., 2] < 150)
    g[:int(fh * .45)] = False
    ys, xs = np.nonzero(g)
    info = {"frame_w": fw, "frame_h": fh, "piedi": round(183 * t.f * S_MAN), "perno": round((124 + MARGINE) * t.f * S_MAN),
            "cuore": [int(np.median(xs)), int(np.median(ys))]}
    k = tavola("mantide-pezzi", 1400)
    for i, q in enumerate([(108, 640, 198, 742), (248, 630, 368, 752), (390, 630, 540, 752)]):
        salva_png(riduci(k.pezzo(*q, quota=0.001), 0.27, colori=12), cart / f"lama_{i}.png")
    (cart / "mantide.json").write_text(json.dumps(info, indent=1))
    print("mantide", info)


# --- Fondali -------------------------------------------------------------------------------------

def fondali():
    cart = D3 / "fondali"

    def opaca(a):
        return np.dstack([a, np.full(a.shape[:2], 255, np.uint8)])

    salva_png(ripetibile(riduci(opaca(base.apri("fondale-tramonto.jpg")), misura=(1440, 360), colori=48), 60, 1), cart / "tramonto.png")
    rgb, fg = base.senza_verde(base.apri("fondale-arcate.jpg"), 20)
    fg = pulisci(nd.binary_opening(fg, iterations=2), 0.002)
    out = riduci(np.dstack([rgb, (fg * 255).astype(np.uint8)]), misura=(1440, 360), colori=48)
    salva_png(ripetibile_alfa(out, 40), cart / "arcate.png")
    rgb, fg = base.senza_verde(base.apri("fondale-primo-piano.jpg"))
    h = fg.shape[0]
    ys = np.nonzero(fg[h // 2:].any(1))[0].min() + h // 2
    out = riduci(np.dstack([rgb, (fg * 255).astype(np.uint8)])[ys:], 0.3, colori=24)
    salva_png(ripetibile_alfa(out, 24), cart / "primo_piano.png")
    salva_png(riduci(opaca(base.apri("fondale-arena.jpg")), misura=(800, 400), colori=64), cart / "arena.png")


# --- Terreno ----------------------------------------------------------------------------------------

S_TER = 0.25
X = [26, 172, 319, 465, 611, 757, 904, 1050]
W = 122


def terreno():
    t = tavola("tavola-arcate", 1200)
    cart = D3 / "terreno"
    cart.mkdir(parents=True, exist_ok=True)
    info = {}

    def cella(c, y0, y1, taglia=1.5):
        return t.pezzo(X[c] + taglia, y0, X[c] + W - taglia, y1, quota=0, stretto=False)

    def pieno(celle, scuro=1.0, giunta=8):
        a = np.concatenate([c[6:-6, 6:-6, :3] for c in celle], axis=1)
        a = (a.astype(float) * scuro).astype(np.uint8)
        a = riduci(np.dstack([a, np.full(a.shape[:2], 255, np.uint8)]), S_TER, colori=40)[..., :3]
        return ripetibile(ripetibile(a, giunta, 1), giunta, 0)

    salva_png(pieno([cella(c, 169, 291) for c in (0, 1, 2, 3)], 0.66), cart / "vetro_pieno.png")
    salva_png(pieno([cella(c, 169, 291) for c in (4, 5, 6, 7)]), cart / "sabbia_pieno.png")
    salva_png(pieno([cella(c, 754, 876) for c in (4, 5, 6, 7)], 0.8), cart / "scura_pieno.png")

    # il pavimento lucido: solo la lastra, sotto si vede il riempimento
    lastra = affianca([cella(1, 87, 131), cella(2, 87, 131)])
    c = ripetibile(riduci(lastra, S_TER, colori=32), 8, 1)
    c = c[int(np.argmax((c[..., 3] > 0).mean(1) > .9)):]
    salva_png(c, cart / "vetro_cima.png")
    info["vetro"] = {"cima_h": c.shape[0], "cima_bordo": 1}
    # la stessa lastra in tre parti (estremità e centro) per le piattaforme sottili
    p = np.concatenate([t.pezzo(X[0], 87, X[0] + W - 1.5, 131, 0, False), cella(1, 87, 131), t.pezzo(X[3] + 1.5, 87, X[3] + W, 131, 0, False)], axis=1)
    p = riduci(p, S_TER, colori=32)
    p = p[int(np.argmax((p[..., 3] > 0).mean(1) > .8)):]
    salva_png(p, cart / "vetro_piattaforma.png")
    info["vetro"]["piattaforma_bordo"] = 1
    info["vetro"]["piattaforma_w"] = p.shape[1]
    # sabbia opaca: la cima delle sponde (la parte piatta), senza riflessi
    s = t.pezzo(X[0] + 1.5, 317, X[0] + 84, 347, 0, False)
    s = affianca([s, s[:, ::-1]])
    c = riduci(s, S_TER, colori=28)
    bordo = bordo_pieno(c, 0.9)
    tolte = max(0, bordo - 4)
    c = ripetibile_alfa(c[tolte:], 6)
    salva_png(c, cart / "sabbia_cima.png")
    info["sabbia"] = {"cima_h": c.shape[0], "cima_bordo": bordo - tolte}
    # vetro sottile incrinato
    b = t.pezzo(X[5], 317, X[5] + W, 436, 0.2)
    b = b[12:-12, 12:-12, :3]
    b = riduci(np.dstack([b, np.full(b.shape[:2], 255, np.uint8)]), S_TER, colori=28)[..., :3]
    salva_png(ripetibile(ripetibile(b, 4, 1), 4, 0), cart / "fragile_pieno.png")
    salva_png(np.asarray(Image.open(cart / "vetro_cima.png"))[:6], cart / "fragile_cima.png")
    info["fragile"] = {"cima_h": 6, "cima_bordo": 1}
    # la volta: bordo con le costole curve e le punte di vetro
    v = affianca([cella(c, 607, 728) for c in (4, 0, 1, 5, 7, 2, 3, 6)])
    v = riduci(v, S_TER, colori=40)
    corpo = int(np.nonzero((v[..., 3] > 0).mean(1) > .9)[0].max()) + 1
    salva_png(ripetibile_alfa(v, 5), cart / "volta.png")
    info["volta"] = {"corpo": corpo}
    (cart / "terreno.json").write_text(json.dumps(info, indent=1))
    print("terreno", info)

    # colonne a canne d'organo e archi, per lo sfondo vicino
    ogg = D3 / "oggetti"

    def impila(celle):
        w = max(c.shape[1] for c in celle)
        return np.concatenate([np.pad(c, ((0, 0), ((w - c.shape[1]) // 2, w - c.shape[1] - (w - c.shape[1]) // 2), (0, 0))) for c in celle])

    def canna(c, y0=461, y1=583):
        return t.pezzo(X[c], y0, X[c] + W, y1, 0.02, False)

    for nome, pezzi in (("capitello", [canna(3)]), ("fusto", [canna(1)]), ("base", [canna(0)]),
                        ("colonna_rotta", [canna(7), canna(1), canna(0)]), ("moncone", [canna(4)])):
        salva_png(riduci(impila(pezzi), S_TER, colori=28), ogg / f"{nome}.png")
    arco = np.concatenate([t.pezzo(X[c], 754, X[c] + W, 876, 0, False) for c in (0, 1, 3)], axis=1)
    # via il muro scuro negli angoli: resta solo l'arco, che si vede contro il cielo
    scuro = nd.binary_opening(arco[..., :3].astype(int).sum(-1) < 190, iterations=5)
    lab, _ = nd.label(scuro)
    for angolo in (lab[8, 8], lab[8, -9]):
        if angolo:
            arco[nd.binary_dilation(lab == angolo, iterations=6) & (arco[..., :3].astype(int).sum(-1) < 260), 3] = 0
    arco[~pulisci(arco[..., 3] > 0, 0.05, 1), 3] = 0
    salva_png(riduci(arco, 0.36, colori=28), ogg / "arco.png")


# --- Oggetti -----------------------------------------------------------------------------------------

def oggetti():
    t = tavola("tavola-vento", 1200)
    cart = D3 / "oggetti"
    S = 0.24
    pose = [riduci(t.pezzo(cx - 110, 28, cx + 110, 169, 0.001, False), S, colori=24) for cx in (194, 465, 734, 1005)]
    salva_png(striscia(pose), cart / "bocca.png")
    pose = [riduci(t.pezzo(cx - 72, 196, cx + 72, 388, 0.001, False), S, colori=20) for cx in (194, 465, 735, 1005)]
    salva_png(striscia(pose), cart / "vortice.png")
    pose = [riduci(t.pezzo(cx - 84, 404, cx + 84, 574, 0.02, False), S, colori=28) for cx in (168, 384, 600, 817, 1034)]
    salva_png(striscia(pose), cart / "vela.png")
    pose = [riduci(t.pezzo(cx - 53, 590, cx + 53, 692, 0.02, False), S, colori=24) for cx in (151, 331, 512)]
    salva_png(striscia(pose), cart / "lente.png")
    pose = [riduci(t.pezzo(cx - 72, 610, cx + 72, 694, 0.001, False), S, colori=20) for cx in (690, 869, 1049)]
    salva_png(striscia(pose), cart / "brace.png")
    for nome, q in (("canna", (126, 716, 178, 874)), ("canna_rotta", (296, 726, 372, 874)), ("bandiera_0", (466, 724, 550, 870)),
                    ("bandiera_1", (618, 724, 740, 870)), ("cocci", (792, 786, 942, 874)), ("scacciavento", (986, 724, 1084, 870))):
        out = riduci(t.pezzo(*q, quota=0.003), S, colori=24)
        salva_png(out, cart / f"{nome}.png")
        print(nome, out.shape[1], out.shape[0])


if __name__ == "__main__":
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(4) as ex:
        for f in [ex.submit(g) for g in (mostri, mantide, fondali, terreno, oggetti)]:
            f.result()
