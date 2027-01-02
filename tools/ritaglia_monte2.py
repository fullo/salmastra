"""Ritaglia le tavole di Francesco per il livello 2 del bioma B («Le Teleferiche»).

Uso: python3 tools/ritaglia_monte2.py

Originali in assets/b_2_monte/originali (copie anche in /mnt/project-files/salmastra/montagna/livello2/originali).

Mostri e boss (manutentore, rocchetto, cabina madre, proiettili): le tavole di Gemini hanno una
griglia regolare (passo misurato a mano qui sotto). Ogni cella resta intera, così la posizione
della figura nella cella non balla da un fotogramma all'altro; sotto il verde, riduzione alla
misura del gioco e una tavolozza comune per creatura. Nelle tavole con la fune disegnata
(manutentore, cabina) la fune si toglie fuori dal carrello: nel gioco la disegna il codice.
Scrive assets/b_2_monte/<nome>/<animazione>.png e assets/b_2_monte/animazioni.json.

Elementi di scena (tavola_roccia.jpg, tavola_teleferica.jpg): riempimenti ripetibili della roccia,
cime, bordi, decori, vagoni, piloni, funi, passerelle e oggetti in assets/b_2_monte/scena/.

Fondali (sfondo verde): cielo, vette, impianti in strisce ripetibili 1440x360; la stazione di
vetta diventa il quadro fisso dell'arena (640x360, la parte centrale con la ruota dell'argano).
"""
import importlib.util
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

RADICE = Path(__file__).resolve().parent.parent
ORIG = RADICE / "assets/b_2_monte/originali"
OUT = RADICE / "assets/b_2_monte"

_spec = importlib.util.spec_from_file_location("ritaglia_porto", RADICE / "tools/ritaglia_porto.py")
_rp = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_rp)
key, _pezzo, _riduci, _ripetibile = _rp.key, _rp._pezzo, _rp._riduci, _rp._ripetibile

NCOL = 24

# file, passo (x, y) della griglia, scala, togli fune (y massima della fune nella cella, x0, x1 del
# carrello da salvare), animazioni: (nome, [(fila, colonna), ...], fps, ciclo)
GRIGLIE = {
    "manutentore": dict(file="manutentore_tavola.jpg", passo=(360, 360), scala=0.17,
        fune=(95, 110, 240),
        anim=[("scorre", [(0, c) for c in range(6)], 8, True),
              ("mira", [(1, 0), (1, 1)], 10, False),
              ("lascia", [(1, 2), (1, 3)], 10, False),
              ("bullone", [(1, 4), (1, 5)], 12, True),
              ("colpito", [(2, 0), (2, 1)], 14, False),
              ("impatto", [(2, 2), (2, 3)], 12, False),
              ("distruzione", [(3, c) for c in range(6)], 12, False)]),
    "rocchetto": dict(file="rocchetto_tavola.jpg", passo=(360, 360), scala=0.15, fune=None,
        anim=[("cammina", [(0, c) for c in range(6)], 12, True),
              ("carica", [(1, 0), (1, 1)], 10, True),
              ("frusta", [(1, 2), (1, 3), (1, 4), (1, 5)], 10, False),
              ("colpito", [(2, 0), (2, 1)], 14, False),
              ("inceppato", [(2, 3)], 1, True),
              ("distruzione", [(3, c) for c in range(6)], 12, False)]),
    "cabina_madre": dict(file="cabina_tavola.jpg", passo=(2336 / 6, 360), righe=[28, 378, 729, 1054, 1422],
        scala=0.56, fune=(75, 110, 285),
        anim=[("corsa", [(0, c) for c in range(4)], 6, True),
              ("rabbia", [(0, 4), (0, 5)], 10, True),
              ("benna", [(1, c) for c in range(6)], 8, False),
              ("apertura", [(2, 0), (2, 1), (2, 2), (2, 3)], 10, False),
              ("aperta", [(2, 3), (2, 4)], 6, True),
              ("colpito", [(2, 5)], 1, False),
              ("pendolo", [(3, c) for c in range(6)], 8, True),
              ("sconfitta", [(4, c) for c in range(6)], 8, False)]),
    "colpi_cabina": dict(file="cabina_proiettili.jpg", passo=(340, 500), scala=0.18, fune=None,
        anim=[("masso", [(0, c) for c in range(4)], 10, True),
              ("masso_rotto", [(0, c) for c in range(4, 8)], 14, False),
              ("bullone", [(1, 0), (1, 1)], 12, True),
              ("benna", [(1, 2), (1, 3)], 8, True),
              ("scintille", [(1, c) for c in range(4, 8)], 14, True),
              ("polvere", [(2, c) for c in range(4)], 12, False),
              ("vapore", [(2, c) for c in range(4, 8)], 10, False)]),
}


def griglia(nome, cfg):
    a = np.asarray(Image.open(ORIG / cfg["file"]).convert("RGB"))
    rgb, fg = key(a)
    # margine verde in fondo, perché l'ultima fila non esca dalla tavola
    rgb = np.pad(rgb, ((0, 400), (0, 0), (0, 0)))
    fg = np.pad(fg, ((0, 400), (0, 0)))
    px, py = cfg["passo"]
    s = cfg["scala"]
    W, H = int(round(px * s)), int(round(py * s))
    quadri = []  # (anim, fps, loop, rgba piccolo)
    for anim, celle, fps, loop in cfg["anim"]:
        for r, c in celle:
            x0 = int(round(c * px))
            y0 = cfg["righe"][r] if "righe" in cfg else int(round(r * py))
            x1, y1 = int(round(x0 + px)), int(round(y0 + py))
            m = fg[y0:y1, x0:x1].copy()
            if cfg["fune"]:
                fy, fx0, fx1 = cfg["fune"]
                m[:fy, :fx0] = False
                m[:fy, fx1:] = False
            # via i pezzetti staccati (resti della fune, puntini)
            lab, k = nd.label(m)
            if k:
                sizes = nd.sum(m, lab, range(1, k + 1))
                m = np.isin(lab, [i + 1 for i, z in enumerate(sizes) if z > 60])
            cella = np.dstack([rgb[y0:y1, x0:x1], (m * 255).astype(np.uint8)])
            im = Image.fromarray(cella, "RGBA").convert("RGBa").resize((W, H), Image.BOX).convert("RGBA")
            arr = np.asarray(im).copy()
            arr[..., 3] = np.where(arr[..., 3] >= 110, 255, 0)
            quadri.append((anim, fps, loop, arr))
    opachi = np.concatenate([q[3][q[3][..., 3] > 0][:, :3] for q in quadri])
    uniq = np.unique((opachi >> 3) << 3, axis=0).astype(np.uint8)
    pal = Image.fromarray(uniq.reshape(-1, 1, 3)).quantize(NCOL, method=Image.Quantize.MAXCOVERAGE, kmeans=2)
    strisce = {}
    for anim, fps, loop, arr in quadri:
        q = np.asarray(Image.fromarray(arr[..., :3]).quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB"))
        arr = np.dstack([q, arr[..., 3]])
        arr[arr[..., 3] == 0] = 0
        strisce.setdefault(anim, dict(fps=fps, loop=loop, frames=[]))["frames"].append(arr)
    cartella = OUT / nome
    cartella.mkdir(parents=True, exist_ok=True)
    for f in cartella.glob("*.png"):
        f.unlink()
    man = dict(frame_w=W, frame_h=H, animations={})
    for anim, d in strisce.items():
        Image.fromarray(np.concatenate(d["frames"], axis=1), "RGBA").save(cartella / f"{anim}.png")
        man["animations"][anim] = dict(file=f"{nome}/{anim}.png", frames=len(d["frames"]), fps=d["fps"],
                                       loop=d["loop"], frame_w=W, frame_h=H)
    print(nome, W, H, {k: len(v["frames"]) for k, v in strisce.items()})
    return man


# --- Fondali ---------------------------------------------------------------------

def _alfa_verde(img):
    a = np.asarray(img.convert("RGB"))
    rgb, fg = key(a)
    fg = nd.binary_opening(fg, iterations=1)
    return Image.fromarray(np.dstack([rgb, (fg * 255).astype(np.uint8)]), "RGBA")


def _striscia(img, h, colori, k, alfa):
    w = round(img.width * h / img.height)
    if alfa:
        im = img.convert("RGBa").resize((w, h), Image.BOX).convert("RGBA")
        arr = np.asarray(im).copy()
        arr[..., 3] = np.where(arr[..., 3] > 140, 255, 0)
        im = Image.fromarray(arr, "RGBA")
    else:
        im = img.convert("RGB").resize((w, h), Image.BOX)
    a = np.asarray(im).astype(np.float32)
    lung = a.shape[1] - k
    out = a[:, :lung].copy()
    for x in range(k):
        t = x / k
        out[:, x] = a[:, x] * t + a[:, lung + x] * (1 - t)
    if alfa:
        out[..., 3] = np.where(out[..., 3] > 127, 255, 0)
    out = out.astype(np.uint8)
    rgb = Image.fromarray(out[..., :3]).quantize(colori, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    if alfa:
        rgb.putalpha(Image.fromarray(out[..., 3]))
    return rgb


def fondali():
    dest = OUT / "fondali"
    dest.mkdir(parents=True, exist_ok=True)
    _striscia(Image.open(ORIG / "fondale_cielo.jpg"), 360, 48, 90, False).save(dest / "cielo.png")
    _striscia(_alfa_verde(Image.open(ORIG / "fondale_vette.jpg")), 300, 48, 90, True).save(dest / "vette.png")
    _striscia(_alfa_verde(Image.open(ORIG / "fondale_impianti.jpg")), 300, 56, 90, True).save(dest / "impianti.png")
    st = Image.open(ORIG / "fondale_stazione.jpg").convert("RGB")
    w = round(st.height * 16 / 9)
    x0 = (st.width - w) // 2
    st = st.crop((x0, 0, x0 + w, st.height)).resize((640, 360), Image.BOX)
    st.quantize(64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB").save(dest / "stazione.png")
    print("fondali: fatto")


# --- Elementi di scena -------------------------------------------------------------

RIEMPIMENTI = {"roccia_a": (48, 416, 42, 499), "roccia_b": (464, 832, 42, 499),
               "fragile_a": (48, 416, 646, 1018), "fragile_b": (464, 832, 646, 1019),
               "ghiaia_a": (43, 416, 1207, 1622), "ghiaia_b": (459, 832, 1207, 1622)}
PEZZI_ROCCIA = {
    "roccia_cima_a": ((895, 998, 42, 603), 0.28), "roccia_cima_b": ((1030, 1123, 42, 603), 0.28),
    "roccia_cima_c": ((1155, 1248, 42, 540), 0.28),
    "cengia_a": ((885, 1040, 687, 1248), 0.28), "cengia_b": ((1077, 1248, 687, 1248), 0.28),
    "roccia_sx": ((916, 1248, 1332, 1456), 0.28), "roccia_dx": ((916, 1248, 1498, 1622), 0.28),
    "tetto_roccia": ((1748, 2012, 42, 790), 0.25), "guglia": ((1945, 2412, 765, 1055), 0.25),
}
DECORI = [(2174, 2262, 56, 154), (2179, 2262, 203, 327), (2169, 2262, 374, 462), (2211, 2262, 509, 556),
          (2153, 2272, 604, 754), (2293, 2412, 42, 166), (2325, 2408, 208, 326), (2356, 2412, 370, 530),
          (2315, 2412, 609, 702)]
OGGETTI = {
    "cabina": ((52, 455, 68, 377), 0.26), "cabina_rotta": ((59, 471, 446, 780), 0.26),
    "benna": ((107, 393, 868, 1088), 0.24), "benna_inclinata": ((107, 413, 1122, 1345), 0.24),
    "benna_rovesciata": ((107, 410, 1388, 1602), 0.24),
    "pianale": ((515, 835, 78, 513), 0.27), "carrello": ((580, 832, 600, 994), 0.2),
    "contrappeso": ((516, 838, 1079, 1287), 0.2),
    "fune": ((898, 952, 52, 1612), 0.2), "passerella": ((992, 1138, 52, 1612), 0.2),
    "trave": ((1167, 1251, 52, 1612), 0.2), "binario": ((1300, 1398, 52, 1612), 0.2),
    "pilone_testa": ((1459, 1872, 52, 647), 0.22), "pilone_mezzo": ((1460, 1872, 712, 972), 0.22),
    "pilone_base": ((1498, 1872, 1070, 1514), 0.22),
    "lampione": ((1976, 2210, 65, 153), 0.2), "lampione_acceso": ((1976, 2210, 213, 310), 0.2),
    "manica_0": ((1967, 2203, 413, 500), 0.2), "manica_1": ((1967, 2203, 553, 677), 0.2),
    "manica_2": ((1967, 2203, 718, 887), 0.2), "capanno": ((1928, 2210, 956, 1225), 0.2),
    "scrigno": ((2083, 2210, 1277, 1417), 0.2), "scrigno_aperto": ((2048, 2210, 1456, 1612), 0.2),
}
OGGETTI_PICCOLI = [(2285, 2447, 52, 266), (2305, 2444, 322, 497), (2275, 2444, 533, 734), (2275, 2424, 800, 868),
                   (2363, 2444, 923, 1036), (2260, 2444, 1082, 1244), (2275, 2428, 1300, 1410), (2278, 2440, 1463, 1612)]


# Tavola in più di Francesco (extra_oggetti.jpg): trappole e decori dell'impianto. Riquadri (y0, y1, x0, x1).
# Stalattiti, geyser e mine di cristallo restano per la grotta.
EXTRA = {
    "contrappeso_appeso": (544, 794, 1275, 1427),
    "contrappeso_a_terra": (633, 886, 1427, 1637),
    "passerella_intera": (1766, 1858, 722, 1097),
    "passerella_crepata": (1899, 2030, 722, 1097),
    "passerella_rotta": (2033, 2190, 722, 1097),
    "catena_gancio": (499, 874, 240, 322),
    "ruota_argano": (571, 886, 571, 811),
    "carrello_cristalli": (1043, 1248, 731, 972),
    "tubo_vapore": (999, 1293, 1418, 1627),
    "cancello_lucchetto": (1382, 1619, 1127, 1248),
    "armadio_cristallo": (1400, 1619, 1436, 1637),
}


def _arco_di_tubi(img):
    """Nella tavola il tubo a T e quello verticale sono due pezzi staccati, e il primo resterebbe a mezz'aria.
    Qui diventano una condotta sola: esce dal terreno, passa per la T e rientra nel terreno."""
    t = img.copy()
    ti = t.crop((1, 0, 50, 39))
    ti.paste((0, 0, 0, 0), (35, 27, 49, 39))  # il gomito del tubo verticale non fa parte della T
    tronco = t.crop((0, 27, 51, t.height))
    tronco.paste((0, 0, 0, 0), (0, 0, 36, 12))  # la nuvola della T non fa parte del tronco
    dritto = tronco.crop((0, 40, 51, 44))
    ribaltato = dritto.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
    alto = 70
    sinistra = Image.new("RGBA", (51, alto))
    sinistra.paste(tronco.crop((0, 0, 51, 40)), (0, 0))
    destra = Image.new("RGBA", (51, alto))
    destra.paste(tronco.crop((0, 0, 51, 17)), (0, 0))  # solo gomito e flangia, senza lo sfiato
    for colonna, y0 in ((sinistra, 40), (destra, 17)):
        for k, y in enumerate(range(y0, alto, 4)):
            colonna.paste(ribaltato if k % 2 else dritto, (0, y))
    destra = destra.crop((33, 0, 51, alto)).transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    # i pezzi si sovrappongono di un pixel, perché i bordi tagliati sono semitrasparenti
    o = Image.new("RGBA", (49 + ti.width + destra.width, alto + 2))
    o.paste(sinistra, (0, 2))
    o.paste(destra, (49 + ti.width, 2))
    o.alpha_composite(ti, (50, 1))
    return o


def scena():
    dest = OUT / "scena"
    dest.mkdir(parents=True, exist_ok=True)
    a = np.asarray(Image.open(ORIG / "tavola_roccia.jpg").convert("RGB"))
    rgb, fg = key(a)
    for nome, (y0, y1, x0, x1) in RIEMPIMENTI.items():
        # sotto la cima marrone della tavola: solo il corpo della roccia, ripetibile
        blocco = a[y0 + 60:y1 - 6, x0 + 6:x1 - 6]
        blocco = _ripetibile(blocco, 40)
        im = Image.fromarray(blocco).resize((112, 112), Image.BOX)
        im.quantize(40, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB").save(dest / f"{nome}.png")
    for nome, (box, s) in PEZZI_ROCCIA.items():
        Image.fromarray(_riduci(_pezzo(rgb, fg, box, 0), s), "RGBA").save(dest / f"{nome}.png")
    for i, box in enumerate(DECORI):
        Image.fromarray(_riduci(_pezzo(rgb, fg, box), 0.25, 24), "RGBA").save(dest / f"decoro_{i:02d}.png")
    a = np.asarray(Image.open(ORIG / "tavola_teleferica.jpg").convert("RGB"))
    rgb, fg = key(a)
    for nome, (box, s) in OGGETTI.items():
        Image.fromarray(_riduci(_pezzo(rgb, fg, box, 2), s), "RGBA").save(dest / f"{nome}.png")
    for i, box in enumerate(OGGETTI_PICCOLI):
        Image.fromarray(_riduci(_pezzo(rgb, fg, box), 0.2, 24), "RGBA").save(dest / f"oggetto_{i:02d}.png")
    a = np.asarray(Image.open(ORIG / "extra_oggetti.jpg").convert("RGB"))
    rgb, fg = key(a)
    for nome, box in EXTRA.items():
        im = Image.fromarray(_riduci(_pezzo(rgb, fg, box, 2), 0.25, 32), "RGBA")
        (_arco_di_tubi(im) if nome == "tubo_vapore" else im).save(dest / f"{nome}.png")
    print("scena: fatto")


if __name__ == "__main__":
    manifest = {nome: griglia(nome, cfg) for nome, cfg in GRIGLIE.items()}
    (OUT / "animazioni.json").write_text(json.dumps(manifest, indent=1, ensure_ascii=False))
    scena()
    fondali()
