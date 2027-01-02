"""Ritaglia le tavole del livello 2 della città riemersa («Le Condotte»), approvate da Francesco.

Uso: python3 tools/ritaglia_condotte.py   (poi: godot --headless --path . --import)

Originali in assets/e_2_condotte/originali. Usa gli strumenti di tools/ritaglia_grotta2.py. Scrive:
- assets/e_2_condotte/<creatura>/<animazione>.png e assets/e_2_condotte/animazioni.json: anguilla, patella,
  siluro (rivolti a sinistra) e gli oggetti animati (bocchetta, valvola, manometro, bocca, finestra,
  paratoia, sbuffi di vapore).
- assets/e_2_condotte/scena/*.png: mattoni, tubi, passerelle, pareti di fondo, decori.
- assets/e_2_condotte/fondali/*.png: condotte, tubi, primo piano, arena.

Il Siluro usa le pose di siluro-momenti (22): la tavola dei pezzi (21) mostra un altro pesce e resta di
riserva. Le palle di fuoco disegnate accanto alla patella sono tolte: nel gioco sono proiettili veri.
"""
import importlib.util
import json
from pathlib import Path

import numpy as np
from PIL import Image

RADICE = Path(__file__).resolve().parent.parent
_spec = importlib.util.spec_from_file_location("ritaglia_grotta2", RADICE / "tools/ritaglia_grotta2.py")
g = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(g)
g.ORIG = RADICE / "assets/e_2_condotte/originali"
g.OUT = OUT = RADICE / "assets/e_2_condotte"
apri, pulisci, rimpicciolisci, scrivi = g.apri, g.pulisci, g.rimpicciolisci, g.scrivi

TUBO = 0.22  # il tubo della tavola (200 pixel) diventa di 44: la sfera di Nives ci sta giusta

# file, passo (x, y della cella), x0, cima di ogni riga, scala, righe con aloni, pezzo minimo per riga;
# animazioni: (nome, celle, fps, ciclo)
GRIGLIE = {
    "siluro": dict(file="siluro-momenti", passo=(440, 270), x0=30, righe=[79, 455, 838, 1210], scala=0.56,
        severe=(2, 3), minimo={}, anim=[
            ("striscia", [(0, c) for c in range(6)], 9, True),
            ("inspira", [(1, 0), (1, 1), (1, 2)], 8, False),
            ("gonfia", [(1, 4), (1, 5), (1, 3)], 9, False),
            ("gonfio", [(2, 0), (2, 1), (2, 3)], 5, True),
            ("sgonfia", [(2, 4), (2, 5)], 8, False),
            ("sconfitta", [(3, 0), (3, 1), (3, 3), (3, 4), (3, 5)], 5, False)]),
    "anguilla": dict(file="anguilla-tavola", passo=(436, 240), x0=34, righe=[90, 390, 680, 968], scala=0.23,
        severe=(2, 3), minimo={}, anim=[
            ("esce", [(0, c) for c in range(6)], 9, False),
            ("striscia", [(1, c) for c in range(6)], 10, True),
            ("carica", [(2, c) for c in range(4)], 6, False),
            ("scarica", [(2, 4), (2, 5)], 6, False),
            ("colpita", [(3, 0), (3, 1)], 14, False),
            ("distruzione", [(3, c) for c in range(2, 6)], 10, False)]),
    "patella": dict(file="patella-tavola", passo=(423, 250), x0=120, righe=[138, 469, 800, 1150], scala=0.19,
        severe=(1, 3), minimo={0: 4000, 1: 4000, 2: 4000}, anim=[
            ("chiusa", [(0, 0)], 1, True),
            ("trema", [(0, 1), (0, 2)], 14, True),
            ("apre", [(0, 3), (0, 4), (0, 5)], 10, False),
            ("mira", [(1, 0)], 1, True),
            ("spara", [(1, 1), (1, 5)], 8, False),
            ("aperta", [(2, c) for c in range(6)], 7, True),
            ("distruzione", [(3, c) for c in range(2, 6)], 10, False)]),
}


def griglia(nome, cfg):
    fonte, severa = apri(cfg["file"]), apri(cfg["file"], True)
    px, py = cfg["passo"]
    w, h = round(px * cfg["scala"]), round(py * cfg["scala"])
    quadri = []
    for anim, celle, fps, ciclo in cfg["anim"]:
        for r, c in celle:
            t = severa if r in cfg["severe"] else fonte
            y0, x0 = cfg["righe"][r], cfg["x0"] + c * px
            cella = np.zeros((py, px, 4), np.uint8)
            pezzo = t[y0:y0 + py, x0:x0 + px]
            cella[:pezzo.shape[0], :pezzo.shape[1]] = pezzo
            quadri.append((anim, fps, ciclo, rimpicciolisci(pulisci(cella, cfg["minimo"].get(r, 60)), w, h)))
    return scrivi(nome, quadri)


def oggetti():
    """Pose allineate: (centro x, mezza larghezza, y0, y1) in pixel della tavola."""
    va, vas = apri("tavola-valvole"), apri("tavola-valvole", True)
    an, pa, rif = apri("anguilla-tavola", True), apri("patella-tavola", True), apri("siluro-riferimento")
    gruppi = {
        "bocchetta": [
            ("ferma", va, 0.2, [(161, 104, 160, 288)], 1, True), ("trema", vas, 0.2, [(449, 104, 160, 288)], 1, True),
            ("spruzza", vas, 0.2, [(740, 104, 160, 288)], 1, True)],
        "valvola": [("valvola", va, TUBO, [(161, 127, 346, 567)], 1, True)],
        "manometro": [("manometro", va, 0.2, [(1313, 96, 364, 578), (1602, 96, 364, 578), (1892, 96, 364, 578)], 1, False)],
        "bocca": [
            ("aperta", va, TUBO, [(162, 126, 630, 860)], 1, True), ("chiusa", va, TUBO, [(449, 126, 630, 860)], 1, True)],
        "finestra": [("intera", va, TUBO, [(1026, 126, 645, 842)], 1, True), ("rotta", va, TUBO, [(1313, 126, 645, 842)], 1, True)],
        "paratoia": [
            ("chiusa", va, 0.24, [(210, 175, 1446, 1718)], 1, True), ("piegata", va, 0.24, [(593, 175, 1446, 1718)], 1, True),
            ("aperta", va, 0.24, [(976, 175, 1446, 1718)], 1, True)],
        "sbuffo": [
            ("sbuffo", vas, 0.26, [(160, 80, 1006, 1165), (440, 100, 944, 1130), (738, 108, 900, 1100)], 1, True),
            ("ciuffo", vas, 0.26, [(1055, 46, 900, 986), (955, 50, 940, 1068), (1077, 64, 1016, 1086)], 1, True)],
        "scintilla": [("scintilla", an, 0.26, [(268, 95, 1336, 1432), (706, 95, 1336, 1432), (1144, 95, 1336, 1432), (1576, 95, 1336, 1432)], 14, True)],
        "palla": [("palla", pa, 0.26, [(1826, 28, 469, 525)], 1, True)],
        "fronte": [("fronte", rif, 0.2, [(2440, 236, 549, 975)], 1, True)],
    }
    man = {}
    for gruppo, voci in gruppi.items():
        quadri = []
        for anim, t, s, pose, fps, ciclo in voci:
            meta, alto = max(p[1] for p in pose), max(p[3] - p[2] for p in pose)
            for cx, mezza, y0, y1 in pose:
                c = np.zeros((alto, meta * 2, 4), np.uint8)
                p = t[y0:y1, cx - mezza:cx + mezza]
                c[alto - (y1 - y0):, meta - mezza:meta - mezza + p.shape[1]] = p
                quadri.append((anim, fps, ciclo, rimpicciolisci(pulisci(c, 40), round(meta * 2 * s), round(alto * s))))
        man[gruppo] = scrivi(gruppo, quadri)
    return man


def scena():
    dest = OUT / "scena"
    dest.mkdir(parents=True, exist_ok=True)
    co, va = apri("tavola-condotte"), apri("tavola-valvole")

    def salva(nome, arr):
        Image.fromarray(arr, "RGBA").save(dest / f"{nome}.png")

    def casella(x0, y0, x1, y1, w, h, colori=32):
        a = rimpicciolisci(co[y0:y1, x0:x1], w, h)
        q = np.asarray(Image.fromarray(a[..., :3]).quantize(colori, dither=Image.Dither.NONE).convert("RGB"))
        a = np.dstack([q, a[..., 3]])
        a[a[..., 3] == 0] = 0
        return a

    COL = [38, 325, 612, 900, 1187, 1475, 1762, 2050]

    def fila(cs, y0, y1, w, h):
        return np.concatenate([casella(COL[c] + 3, y0, COL[c] + 246, y1, w, h) for c in cs], axis=1)

    # cima: lastre di pietra; il bordo su cui si cammina è 5 pixel sotto il primo
    salva("cima", fila([1, 2], 99, 284, 48, 36))
    salva("cima_sx", casella(46, 99, 160, 284, 23, 36))
    salva("cima_dx", casella(1020, 99, 1136, 284, 23, 36))
    # mattoni sotto la cima, che svaniscono a retino nel riempimento scuro
    vene = fila([0, 1, 2, 3], 326, 568, 48, 48)
    bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
    for y in range(48):
        k = np.clip((48 - y) / 26.0, 0, 1)
        vene[y][np.tile(bayer[y % 4], vene.shape[1] // 4) >= k] = 0
    salva("vene", vene)

    def ripetibile(cs, y0, y1, nome, w=184, h=44):
        a = np.concatenate([co[y0:y1, COL[c] + 3:COL[c] + 246, :3] for c in cs], axis=1)
        im = Image.fromarray(g._ripetibile(a, 30)).resize((w, h), Image.BOX)
        im.quantize(32, dither=Image.Dither.NONE).convert("RGB").save(dest / f"{nome}.png")

    ripetibile([4, 5, 6, 7], 326, 568, "pieno")
    ripetibile([0, 3], 1470, 1712, "parete", 92, 44)  # fondo delle stanze: mattoni prugna
    ripetibile([4, 5, 6, 7], 1470, 1712, "impianti", 184, 44)  # fondo con le tubature
    # fianchi sbrecciati e sotto delle volte
    salva("lato_dx", casella(66, 610, 178, 855, 22, 48))
    salva("lato_sx", casella(435, 610, 547, 855, 22, 48))
    orlo = np.zeros((48, 192, 4), np.uint8)
    for i, c in enumerate((4, 5, 6, 7)):
        orlo[:, i * 48:i * 48 + 48] = casella(COL[c] + 3, 1184, COL[c] + 246, 1430, 48, 48)
    salva("orlo", orlo)
    for i, x in enumerate((1488, 1776, 2062)):
        salva(f"fragile_{i}", casella(x, 668, x + 164, 846, 40, 40))
    # passerella: nelle fessure restava il verde, ora sono scure
    pas = co.copy()
    buchi = (pas[1290:1412, :, 3] == 0)
    pas[1290:1412][buchi] = (30, 20, 28, 255)
    vecchia, co_ = co, pas

    def passo(x0, y0, x1, y1, w, h):
        a = rimpicciolisci(co_[y0:y1, x0:x1], w, h)
        return a
    salva("passerella", np.concatenate([passo(325, 1287, 574, 1414, 48, 24), passo(612, 1287, 861, 1414, 48, 24)], axis=1))
    salva("ringhiera_sx", rimpicciolisci(vecchia[1192:1290, 120:286], 32, 19))
    salva("ringhiera_dx", rimpicciolisci(vecchia[1192:1290, 900:1135], 45, 19))
    # tubi: tratto dritto, bocche, gomiti (sinistra-su e sinistra-giù), flangia, tubo rotto
    salva("tubo", np.concatenate([rimpicciolisci(co[919:1121, x + 2:x + 247], 54, 44) for x in (325, 612)], axis=1))
    salva("tubo_sx", rimpicciolisci(co[912:1128, 50:286], 52, 48))
    salva("tubo_dx", rimpicciolisci(co[912:1128, 900:1137], 52, 48))
    salva("gomito_su", rimpicciolisci(co[893:1128, 1187:1432], 65, 62))
    salva("gomito_giu", rimpicciolisci(co[912:1146, 1475:1720], 65, 62))
    salva("flangia", rimpicciolisci(co[900:1142, 1820:1955], 30, 53))
    salva("tubo_rotto", rimpicciolisci(co[919:1121, 2050:2284], 51, 44))
    # decori
    for nome, (x0, y0, x1, y1), s in [("attrezzi", (1186, 1526, 1518, 1716), 0.2), ("fontana", (1555, 1464, 1834, 1716), 0.3)]:
        salva(nome, g._riduci(pulisci(va[y0:y1, x0:x1].copy(), 60), s, 28))
    print("scena: fatto")


def fondali():
    dest = OUT / "fondali"
    dest.mkdir(parents=True, exist_ok=True)
    g.striscia(apri("fondale-condotte"), 360, 56, 60, False).save(dest / "condotte.png")
    tubi = apri("fondale-tubi", True)
    # i pilastri lontani hanno preso una tinta verdastra: si riportano verso il prugna
    t = tubi[..., :3].astype(float)
    freddo = (t[..., 1] + 4 > t[..., 0]) & (tubi[..., 3] > 0)
    grigio = t.mean(axis=2)
    for i, k in enumerate((1.02, 0.82, 0.98)):
        t[..., i] = np.where(freddo, grigio * k, t[..., i])
    tubi[..., :3] = np.clip(t, 0, 255).astype(np.uint8)
    g.striscia(tubi, 330, 48, 60, True).save(dest / "tubi.png")
    g.striscia(apri("fondale-primo-piano")[730:], 100, 24, 60, True).save(dest / "primo_piano.png")
    ar = Image.open(g.ORIG / "fondale-arena.jpg").convert("RGB")
    x0 = (ar.width - 2560) // 2
    ar = ar.crop((x0, 0, x0 + 2560, 1440)).resize((640, 360), Image.BOX)
    ar.quantize(64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB").save(dest / "arena.png")
    print("fondali: fatto")


if __name__ == "__main__":
    manifesto = {nome: griglia(nome, cfg) for nome, cfg in GRIGLIE.items()}
    manifesto.update(oggetti())
    (OUT / "animazioni.json").write_text(json.dumps(manifesto, indent=1, ensure_ascii=False))
    scena()
    fondali()
