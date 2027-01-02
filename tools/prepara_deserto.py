"""Prepara la grafica comune del bioma D (il deserto di vetro) e del suo livello 1 («Le Dune Lucide»)
dalle tavole approvate da Francesco (assets/d_1_deserto/originali).

Uso: python3 tools/prepara_deserto.py

Uscite:
- assets/d_1_deserto/nemici/<specie>/*.png e animazioni.json (stercorario, sfera, locusta, geco; verso sinistra)
- assets/d_1_deserto/terreno/: cima e riempimento di vetro, sabbia, fragile, fondo; lastre; terreno.json
- assets/d_1_deserto/oggetti/: bandiera, vento, onda, decori, folgorite, porta, pezzi e arco della Folgore
- assets/d_1_deserto/formicaleone/: le pose del boss, la zolla di sabbia, lo spruzzo, l'imbuto
- assets/d_1_deserto/fondali/: cielo, dune, primo_piano, arena
Le coordinate sono quelle delle tavole viste a 2000 pixel di larghezza (nemici: 1344, a misura vera).
"""
from pathlib import Path
import importlib.util
import json
import numpy as np
from PIL import Image
from scipy import ndimage

RADICE = Path(__file__).resolve().parent.parent
ORIG = RADICE / "assets/d_1_deserto/originali"
OUT = RADICE / "assets/d_1_deserto"

_spec = importlib.util.spec_from_file_location("prepara_grotta", RADICE / "tools/prepara_grotta.py")
pg = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(pg)
pg.ORIG = ORIG  # carica() legge da qui; nel deserto, come nella grotta, nessun colore ha il verde dominante
p3, carica, stringi, salva, riduci = pg.p3, pg.carica, pg.stringi, pg.salva, pg.riduci
rimpicciolisci, tavolozza = pg.rimpicciolisci, pg.tavolozza

G = 2336 / 2000
B = 2720 / 2000


def ritaglio(t, k, x0, y0, x1, y1):
    return t[int(y0 * k):int(y1 * k), int(x0 * k):int(x1 * k)]


def striscia(figure, dove="basso"):
    """Affianca pose già ridotte in celle uguali, allineate in basso, al centro o in alto."""
    H, W = max(f.shape[0] for f in figure), max(f.shape[1] for f in figure) // 2 * 2 + 2
    tela = np.zeros((H, W * len(figure), 4), np.uint8)
    for i, f in enumerate(figure):
        oy = {"basso": H - f.shape[0], "alto": 0, "mezzo": (H - f.shape[0]) // 2}[dove]
        ox = i * W + (W - f.shape[1]) // 2
        tela[oy:oy + f.shape[0], ox:ox + f.shape[1]] = f
    return tela


# --- Creature: celle centrate su colonne regolari, base comune a tutta la riga ----------------------

NEMICI = {
    "stercorario": dict(file="stercorario-tavola.jpg", k=1.0, x0=168, passo=201.5, lato=200, s=0.386, righe=[
        ((52, 158), 0, [("spinge", 6, 9, True)]),
        ((178, 304), 0, [("calcio", 4, 8, False)]),
        ((355, 438), 0, [("cammina", 4, 9, True), ("colpito", 2, 12, False)]),
        ((466, 578), 0, [("distruzione", 6, 13, False)])]),
    "sfera": dict(file="stercorario-tavola.jpg", k=1.0, x0=168, passo=201.5, lato=150, s=0.386, centro=True, righe=[
        ((608, 714), 0, [("rotola", 4, 10, True), ("crepata", 1, 10, False), ("rotta", 1, 6, False)])]),
    "locusta": dict(file="locusta-tavola.jpg", k=1.0, x0=162, passo=203.5, lato=200, s=0.34, righe=[
        ((88, 194), 0, [("ferma", 4, 6, True), ("carica", 2, 8, False)]),
        ((224, 377), 0, [("vola", 5, 16, True), ("plana", 1, 6, True)]),
        ((402, 544), 0, [("salta", 4, 8, False), ("colpito", 2, 12, False)]),
        ((580, 712), 0, [("distruzione", 6, 13, False)])]),
    "geco": dict(file="geco-tavola.jpg", k=1.0, x0=170, passo=201, lato=240, s=0.36, taglio=0.5, righe=[
        ((78, 186), 0, [("nascosto", 3, 2, True), ("rivelato", 3, 9, False)]),
        ((248, 354), 0, [("cammina", 6, 10, True)]),
        ((415, 522), 0, [("lingua", 6, 10, False)]),
        ((582, 692), 0, [("colpito", 2, 12, False), ("distruzione", 4, 10, False)])]),
}
BOSS = {
    "formicaleone": dict(file="formicaleone-momenti.jpg", k=B, x0=215, passo=321, lato=384, s=0.52, taglio=0.62, righe=[
        ((55, 277), 0, [("emerge", 6, 9, False)]),
        ((330, 549), 5, [("lancia", 5, 9, False), ("scatta", 1, 9, False)]),
        ((636, 808), -22, [("disteso", 6, 8, True)]),
        ((910, 1082), -18, [("sconfitta", 6, 6, False)])]),
}


def di_chi(fascia, centri, taglio):
    """Per ogni disegno staccato della fila, la colonna a cui appartiene: conta il suo centro, non dove arriva. Così la
    lingua del geco o la sabbia lanciata non finiscono tagliate sul bordo della posa accanto.
    taglio: quanta parte del passo sta a sinistra del centro della colonna."""
    et, n = ndimage.label(fascia[..., 3] > 0, np.ones((3, 3)))
    if not n:
        return et
    cx = np.array([c[1] for c in ndimage.center_of_mass(et > 0, et, range(1, n + 1))])
    passo = centri[1] - centri[0]
    col = np.floor((cx - centri[0]) / passo + taglio).astype(int)
    return np.concatenate([[-1], col])[et]


def senza_briciole(m, minimo):
    """I pixel dei frammenti staccati più piccoli di `minimo`: polvere rimasta dalle pose vicine."""
    et, n = ndimage.label(m, np.ones((3, 3)))
    return np.isin(et, [i + 1 for i, q in enumerate(ndimage.sum(m, et, range(1, n + 1))) if q < minimo])


def creature(quali, cart, colori=30):
    man = {}
    for nome, c in quali.items():
        t = carica(c["file"])
        k, s = c["k"], c["s"]
        alto = max(b - a for (a, b), _, _ in c["righe"])
        W, H = round(c["lato"] * s) // 2 * 2, round(alto * s) // 2 * 2
        m = int(c["lato"] * k / 2)
        pose, chi = [], []
        for (a, b), dx, anim in c["righe"]:
            fascia = t[int(a * k):int(b * k)]
            base = np.nonzero(fascia[..., 3].sum(1) > 255 * 8)[0].max() + 1
            i = 0
            chi_e = None
            if "taglio" in c:
                chi_e = di_chi(fascia, [(c["x0"] + dx + c["passo"] * j) * k for j in range(2)], c["taglio"])
            for nome_a, n, fps, ciclo in anim:
                for _ in range(n):
                    cx = int((c["x0"] + dx + c["passo"] * i) * k)
                    cella = np.zeros((int(alto * k), 2 * m, 4), np.uint8)
                    x0, x1 = max(0, cx - m), min(t.shape[1], cx + m)
                    pezzo = fascia[:base, x0:x1]
                    if chi_e is not None:
                        pezzo = np.where((chi_e[:base, x0:x1] == i)[..., None], pezzo, 0)
                    oy = (cella.shape[0] - pezzo.shape[0]) // (2 if c.get("centro") else 1)
                    cella[oy:oy + pezzo.shape[0], x0 - (cx - m):x1 - (cx - m)] = pezzo
                    pose.append(rimpicciolisci(cella, (W, H)))
                    chi.append((nome_a, n, fps, ciclo))
                    i += 1
        if "briciole" in c:
            for p in pose:
                p[senza_briciole(p[..., 3] > 0, c["briciole"])] = 0
        pose = tavolozza(pose, colori)
        voce = {"frame_w": W, "frame_h": H, "animations": {}}
        for anim, n, fps, ciclo in dict.fromkeys(chi):
            salva(np.concatenate([p for p, q in zip(pose, chi) if q[0] == anim], axis=1), cart / nome / f"{anim}.png")
            voce["animations"][anim] = {"file": f"{nome}/{anim}.png", "frames": n, "fps": fps, "loop": ciclo}
        man[nome] = voce
        print(nome, W, H)
    return man


# --- Terreno ---------------------------------------------------------------------------------------

COLONNE = [100, 331, 565, 800, 1031, 1265, 1500, 1731]
RIGHE = [(88, 222), (256, 425), (495, 631), (704, 834), (872, 1040), (1078, 1246), (1281, 1450)]


def terreno():
    t = carica("tavola-vetro.jpg")
    cart = OUT / "terreno"
    S = 62 / (169 * G)

    def cella(r, c):
        a, b = RIGHE[r]
        return ritaglio(t, G, COLONNE[c] + 2, a, COLONNE[c] + 167, b)

    def pieno(celle, luce):
        p = p3.pieno_da([stringi(c) for c in celle], S, 8).astype(float) * luce
        return np.clip(p, 0, 255).astype(np.uint8)

    info = {}
    cime = {}
    for nome, r in (("vetro", 0), ("sabbia", 3)):
        c = p3.affianca([cella(r, 1), cella(r, 2), cella(r, 1)[:, ::-1]])
        c = p3.ripetibile(riduci(c, S, 40), 8, 1)
        c = c[np.nonzero(c[..., 3].any(1))[0].min():]
        cime[nome] = c
        info[nome] = {"cima_h": c.shape[0], "cima_bordo": min(p3.bordo_pieno(c), 6)}
    cubo = stringi(cella(5, 5))
    cubo = cubo[int(cubo.shape[0] * 0.25):-8, 6:int(cubo.shape[1] * 0.74)]
    riemp = {
        "vetro": pieno([cella(4, c) for c in (4, 5, 6, 7)], 1.15),
        "sabbia": pieno([cella(4, c) for c in (0, 1, 2, 3)], 0.66),
        "fragile": pieno([cubo, cubo[:, ::-1]], 0.95),
        "fondo": pieno([cella(6, c) for c in (0, 1, 2, 3)], 1.0),
    }
    cime["fragile"] = cime["vetro"]
    info["fragile"] = dict(info["vetro"])
    for nome, c in cime.items():
        salva(c, cart / f"{nome}_cima.png")
    for nome, p in riemp.items():
        salva(p, cart / f"{nome}_pieno.png")
    # bordo inferiore delle tettoie di sabbia (sotto le sporgenze)
    sotto = p3.affianca([cella(5, 2), cella(5, 2)[:, ::-1]])
    salva(p3.ripetibile(riduci(sotto, S, 30), 8, 1), cart / "sotto.png")
    # decori della prima riga
    for i, n in enumerate(["schegge", "ricciolo", "ossa"]):
        salva(riduci(stringi(cella(0, 5 + i)), S * 0.9, 24), OUT / f"oggetti/{n}.png")
    # lastre sospese: intera, incrinata, che si spezza
    o = carica("tavola-oggetti.jpg")
    for nome, (x0, y0, x1, y1) in {"lastra": (125, 904, 505, 998), "lastra_rotta": (580, 904, 960, 998)}.items():
        p = riduci(stringi(ritaglio(o, G, x0, y0, x1, y1)), 104 / (372 * G), 28)
        salva(p, cart / f"{nome}_piattaforma.png")
        info[nome] = {"piattaforma_bordo": int(np.argmax((p[..., 3] > 0).mean(1) > 0.8)), "estremi": 20}
    p = riduci(stringi(ritaglio(o, G, 1035, 904, 1415, 1050)), 104 / (372 * G), 28)
    salva(p, OUT / "oggetti/lastra_pezzi.png")
    (cart / "terreno.json").write_text(json.dumps(info, indent=1))
    print("terreno", info)


# --- Oggetti ------------------------------------------------------------------------------------------

STRISCE = {
    # nome: (tavola, fascia y, colonne x, altezza nel gioco della figura più alta, allineamento, stringere?)
    "bandiera": ("tavola-oggetti.jpg", (360, 577), [(c - 132, c + 26) for c in (250, 474, 698, 922)], 78, "basso", False),
    "vento": ("tavola-oggetti.jpg", (640, 784), [(104, 360), (408, 662), (712, 976), (1024, 1284), (1332, 1596), (1636, 1904)], 38, "mezzo", True),
    "arco": ("tavola-oggetti.jpg", (1295, 1400), [(126, 290), (342, 570), (626, 924), (976, 1308)], 26, "mezzo", True),
    "arco_impatto": ("tavola-oggetti.jpg", (1268, 1428), [(1376, 1464), (1516, 1658), (1710, 1875)], 38, "mezzo", True),
    "folgorite": ("tavola-fulmini.jpg", (82, 412), [(125, 290), (350, 515), (575, 750), (805, 970)], 84, "basso", True),
    "porta": ("tavola-fulmini.jpg", (1138, 1432), [(103, 342), (378, 617), (653, 892)], 84, "basso", True),
}
SINGOLI = {
    "onda": ("tavola-oggetti.jpg", (1480, 848, 1776, 1058), 84),
    "cassa_campo": ("tavola-oggetti.jpg", (1022, 190, 1202, 314), 28),
    "coperta": ("tavola-oggetti.jpg", (1262, 214, 1410, 314), 21),
    "borraccia": ("tavola-oggetti.jpg", (1528, 214, 1594, 314), 20),
    "pezzo_punta": ("tavola-oggetti.jpg", (124, 1132, 330, 1194), 14),
    "pezzo_bobina": ("tavola-oggetti.jpg", (404, 1124, 530, 1202), 16),
    "pezzo_ampolla": ("tavola-oggetti.jpg", (618, 1108, 702, 1222), 22),
    "folgore_arma": ("tavola-oggetti.jpg", (784, 1098, 1066, 1234), 28),
}


def oggetti():
    tav = {f: carica(f) for f in ("tavola-oggetti.jpg", "tavola-fulmini.jpg")}
    info = {}
    for nome, (file, (y0, y1), colonne, h, dove, stretta) in STRISCE.items():
        fig = [ritaglio(tav[file], G, a, y0, b, y1) for a, b in colonne]
        if stretta:
            fig = [stringi(f) for f in fig]
        s = h / max(f.shape[0] for f in fig)
        fig = tavolozza([rimpicciolisci(f, (max(1, round(f.shape[1] * s)), max(1, round(f.shape[0] * s)))) for f in fig], 28)
        tela = striscia(fig, dove)
        salva(tela, OUT / f"oggetti/{nome}.png")
        info[nome] = {"w": tela.shape[1] // len(fig), "h": tela.shape[0], "fotogrammi": len(fig)}
    for nome, (file, r, h) in SINGOLI.items():
        f = stringi(ritaglio(tav[file], G, *r))
        f = riduci(f, h / f.shape[0], 28)
        salva(f, OUT / f"oggetti/{nome}.png")
        info[nome] = {"w": f.shape[1], "h": f.shape[0], "fotogrammi": 1}
    (OUT / "oggetti/oggetti.json").write_text(json.dumps(info, indent=1))
    print("oggetti", info)


def formicaleone():
    cart = OUT / "formicaleone"
    (cart).mkdir(parents=True, exist_ok=True)
    man = creature(BOSS, cart, 40)
    t = carica("formicaleone-pezzi.jpg")
    s = 0.36 / B

    def strisce(xs, y0, y1, dove):
        return striscia(tavolozza([rimpicciolisci(f, (round(f.shape[1] * s), round(f.shape[0] * s)))
                                   for f in (stringi(ritaglio(t, B, a, y0, b, y1)) for a, b in xs)], 16), dove)
    salva(strisce([(82, 184), (226, 386), (430, 616)], 912, 1048, "mezzo"), cart / "zolla.png")
    salva(strisce([(664, 776), (816, 970), (1000, 1208), (1234, 1440)], 890, 1070, "basso"), cart / "spruzzo.png")
    salva(riduci(stringi(ritaglio(t, B, 1470, 940, 1962, 1070)), 0.36 / B, 20), cart / "imbuto.png")
    (cart / "animazioni.json").write_text(json.dumps(man, indent=1))


# --- Fondali ---------------------------------------------------------------------------------------------

def fondali():
    dest = RADICE / "assets/d_1_deserto/fondali"
    for nome, h, colori, luce in [("cielo", 440, 56, 0.8), ("dune", 440, 56, 0.66), ("primo-piano", 360, 24, 0.75)]:
        a = np.asarray(Image.open(ORIG / f"fondale-{nome}.jpg").convert("RGB"))
        a = np.dstack([a, np.full(a.shape[:2], 255, np.uint8)]) if nome == "cielo" else carica(f"fondale-{nome}.jpg")
        p = p3.ripetibile(riduci(a, h / a.shape[0], colori), 24, 1)
        p[..., 3] = np.where(p[..., 3] > 127, 255, 0)
        p[..., :3] = np.clip(p[..., :3] * luce, 0, 255).astype(np.uint8)
        if nome != "cielo":
            p = p[np.nonzero(p[..., 3].any(1))[0].min():]
        salva(p, dest / f"{nome.replace('-', '_')}.png")
        print(nome, p.shape)
    a = Image.open(ORIG / "fondale-arena.jpg").convert("RGB").resize((720, 360), Image.BOX)
    a = a.quantize(72, method=Image.Quantize.MAXCOVERAGE, kmeans=2, dither=Image.Dither.NONE).convert("RGB")
    salva((np.asarray(a) * 0.72).astype(np.uint8), dest / "arena.png")


if __name__ == "__main__":
    nem = creature(NEMICI, OUT / "nemici")
    (OUT / "nemici/animazioni.json").write_text(json.dumps(nem, indent=1))
    terreno()
    oggetti()
    formicaleone()
    fondali()
