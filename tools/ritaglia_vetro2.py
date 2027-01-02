"""Ritaglia le tavole del livello 2 del deserto di vetro («Il Bosco dei Fulmini»), approvate da Francesco.

Uso: python3 tools/ritaglia_vetro2.py   (poi: godot --headless --path . --import)

Originali in assets/d_2_fulmini/originali. Usa gli strumenti di tools/ritaglia_grotta2.py. Scrive:
- assets/d_2_fulmini/<creatura>/<animazione>.png e assets/d_2_fulmini/animazioni.json: istrice, lucciola,
  tarantola, scorpione (rivolti a sinistra) e gli oggetti animati (albero, saette, sabbia fusa, porta).
- assets/d_2_fulmini/scena/*.png: terreno di sabbia, tronchi di folgorite, decori.
- assets/d_2_fulmini/fondali/*.png: tempesta, folgoriti, primo piano, arena.

Le scintille delle tavole sfumano nel verde: le righe in `severe` scartano i pixel mescolati. Gli aculei
in volo dell'istrice sono tolti dalle pose di lancio (nel gioco sono proiettili veri). Le pose dello
scorpione non sono equidistanti: si riallineano sulle zampe.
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
g.ORIG = RADICE / "assets/d_2_fulmini/originali"
g.OUT = OUT = RADICE / "assets/d_2_fulmini"
apri, pulisci, rimpicciolisci, scrivi = g.apri, g.pulisci, g.rimpicciolisci, g.scrivi

T = 48 / 230  # le caselle di terreno (230 pixel) diventano di 48


# file, passo (x, y della cella), x0, cima di ogni riga, scala, righe severe, pezzo minimo per riga,
# riga da allineare; animazioni: (nome, celle, fps, ciclo)
GRIGLIE = {
    "istrice": dict(file="istrice-tavola", passo=(410, 290), x0=135, righe=[54, 358, 668, 971], scala=0.2,
        severe=(3,), minimo={2: 9000}, allinea=None, anim=[
            ("cammina", [(0, c) for c in range(6)], 9, True),
            ("carica", [(1, c) for c in range(6)], 8, False),
            ("lancia", [(2, c) for c in range(4)], 12, False),
            ("nudo", [(2, 4), (2, 5)], 4, True),
            ("colpita", [(3, 0), (3, 1)], 14, False),
            ("distruzione", [(3, c) for c in range(2, 6)], 10, False)]),
    "lucciola": dict(file="lucciola-tavola", passo=(422, 250), x0=100, righe=[90, 387, 683, 984], scala=0.18,
        severe=(2, 3), minimo={}, allinea=None, anim=[
            ("vola", [(0, c) for c in range(6)], 14, True),
            ("carica", [(1, c) for c in range(6)], 10, True),
            ("arco", [(2, c) for c in range(4)], 12, True),
            ("colpita", [(2, 4), (2, 5)], 14, False),
            ("distruzione", [(3, c) for c in range(6)], 12, False)]),
    "tarantola": dict(file="tarantola-tavola", passo=(422, 205), x0=130, righe=[0, 497, 722, 945], scala=0.2,
        severe=(3,), minimo={}, allinea=None, anim=[
            ("corre", [(2, c) for c in range(6)], 14, True),
            ("colpita", [(3, 0), (3, 1)], 14, False),
            ("distruzione", [(3, c) for c in range(2, 6)], 10, False)]),
    "scorpione": dict(file="scorpione-momenti", passo=(436, 340), x0=50, righe=[57, 416, 773, 1129], scala=0.55,
        severe=(3,), minimo={}, allinea=True, anim=[
            ("cammina", [(0, c) for c in range(3)] + [(0, 5)], 7, True),
            ("rovente", [(0, 3), (0, 4)], 8, True),
            ("carica", [(1, c) for c in range(6)], 8, False),
            ("pungiglione", [(2, c) for c in range(6)], 10, False),
            ("sconfitta", [(3, c) for c in range(6)], 6, False)]),
}


def griglia(nome, cfg):
    fonte, severa = apri(cfg["file"]), apri(cfg["file"], True) if cfg["severe"] else None
    px, py = cfg["passo"]
    w, h = round(px * cfg["scala"]), round(py * cfg["scala"])
    quadri, primo = [], None
    for anim, celle, fps, ciclo in cfg["anim"]:
        for r, c in celle:
            t = severa if r in cfg["severe"] else fonte
            y0, x0 = cfg["righe"][r], cfg["x0"] + c * px
            if cfg["allinea"]:
                # la fascia delle zampe posteriori (la metà destra, in basso) non cambia fra le pose
                def zampe(x):
                    return t[y0 + py - 125:y0 + py - 8, x + 190:x + 400, 3] > 0
                if primo is None:
                    primo = zampe(x0)
                x0 = max(range(x0 - 14, min(x0 + 50, t.shape[1] - 401)), key=lambda x: (zampe(x) == primo).sum())
            cella = np.zeros((py, px, 4), np.uint8)
            pezzo = t[y0:y0 + py, max(x0, 0):x0 + px]
            cella[:pezzo.shape[0], :pezzo.shape[1]] = pezzo
            cella = pulisci(cella, cfg["minimo"].get(r, 60))
            quadri.append((anim, fps, ciclo, rimpicciolisci(cella, w, h)))
    return scrivi(nome, quadri)


def oggetti():
    """Pose allineate: (centro x, mezza larghezza, y0, y1) in pixel della tavola."""
    fu, fus = apri("tavola-fulmini"), apri("tavola-fulmini", True)
    ta = apri("tarantola-tavola")
    lu, isp, sc = apri("lucciola-tavola", True), apri("istrice-tavola", True), apri("scorpione-pezzi", True)
    gruppi = {
        "albero": [
            ("spento", fu, 0.3, [(242, 100, 90, 484)], 1, False), ("carico", fu, 0.3, [(506, 100, 90, 484)], 1, False),
            ("colpito", fus, 0.3, [(772, 105, 90, 484)], 1, False), ("caldo", fu, 0.3, [(1036, 100, 90, 484)], 1, False)],
        "saetta": [
            ("saetta", fus, 0.5, [(242, 100, 549, 988), (506, 100, 549, 988), (772, 105, 549, 988)], 20, True),
            ("urto", fus, 0.3, [(1298, 125, 760, 994), (1599, 125, 760, 994), (1903, 125, 760, 994)], 12, False),
            ("arco", lu, 0.2, [(307 + 422 * i, 166, 1300, 1445) for i in range(6)], 16, True),
            ("scintilla", sc, 0.24, [(293, 150, 1300, 1430), (551, 150, 1300, 1430), (850, 150, 1300, 1430), (1160, 150, 1300, 1430)], 14, True)],
        "sabbia": [
            ("sabbia", fu, 0.3, [(310, 182, 1085, 1243)], 1, False), ("fusa", fu, 0.3, [(728, 182, 1085, 1243)], 1, False),
            ("vetro", fu, 0.3, [(1145, 182, 1085, 1243)], 1, False), ("crepata", fu, 0.3, [(1560, 182, 1085, 1243)], 1, False)],
        "porta": [
            ("chiusa", fu, 0.28, [(260, 142, 1325, 1670)], 1, False), ("accesa", fu, 0.28, [(581, 142, 1325, 1670)], 1, False),
            ("aperta", fu, 0.28, [(902, 142, 1325, 1670)], 1, False)],
        "tubo": [
            ("spia", ta, 0.21, [(302 + 422 * i, 108, 70, 352) for i in range(6)], 9, False),
            ("chiuso", ta, 0.21, [(302, 108, 1170, 1452)], 1, False), ("aperto", ta, 0.21, [(1146, 108, 1170, 1452)], 1, False),
            ("rotto", ta, 0.21, [(1568, 160, 1170, 1460), (1990, 160, 1170, 1460), (2412, 160, 1170, 1460)], 10, False)],
        "aculeo": [
            ("aculeo", isp, 0.2, [(328, 80, 1365, 1405)], 1, True),
            ("scheggia", isp, 0.2, [(1962, 70, 1320, 1452), (2384, 70, 1320, 1452)], 10, False)],
    }
    man = {}
    for gruppo, voci in gruppi.items():
        quadri = []
        for anim, t, s, pose, fps, ciclo in voci:
            meta = max(p[1] for p in pose)
            for cx, mezza, y0, y1 in pose:
                c = np.zeros((y1 - y0, meta * 2, 4), np.uint8)
                p = t[y0:y1, cx - mezza:cx + mezza]
                c[:, meta - mezza:meta - mezza + p.shape[1]] = p
                quadri.append((anim, fps, ciclo, rimpicciolisci(pulisci(c, 40), round(meta * 2 * s), round((y1 - y0) * s))))
        man[gruppo] = scrivi(gruppo, quadri)
    return man


def scena():
    dest = OUT / "scena"
    dest.mkdir(parents=True, exist_ok=True)
    fo, fu = apri("tavola-folgoriti"), apri("tavola-fulmini")

    def salva(nome, arr):
        Image.fromarray(arr, "RGBA").save(dest / f"{nome}.png")

    def casella(x0, y0, x1, y1, w, h, colori=32):
        a = rimpicciolisci(fo[y0:y1, x0:x1], w, h)
        q = np.asarray(Image.fromarray(a[..., :3]).quantize(colori, dither=Image.Dither.NONE).convert("RGB"))
        a = np.dstack([q, a[..., 3]])
        a[a[..., 3] == 0] = 0
        return a

    def fila(xs, y0, y1, w, h):  # senza il bordo scuro delle caselle
        return np.concatenate([casella(x + 7, y0, x + 224, y1, w, h) for x in xs], axis=1)

    COL = [117, 384, 651, 919]
    # cima: quattro caselle di sabbia; i primi pixel sporgono sopra il bordo (bozzi di vetro)
    salva("cima", fila(COL, 194, 319, 48, 26))
    salva("cima_sx", casella(395, 636, 510, 780, 24, 30))
    salva("cima_dx", casella(218, 636, 334, 780, 24, 30))
    # prima fila sotto la cima: sabbia rossa con le vene di folgorite, che svanisce a retino
    vene = fila(COL, 362, 586, 48, 48)
    bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
    for y in range(48):
        k = np.clip((48 - y) / 26.0, 0, 1)
        vene[y][np.tile(bayer[y % 4], vene.shape[1] // 4) >= k] = 0
    salva("vene", vene)
    # riempimento scuro, ripetibile
    scuro = np.concatenate([fo[362:586, x:x + 228, :3] for x in (1188, 1455, 1722, 1989)], axis=1)
    scuro = Image.fromarray(g._ripetibile(scuro, 34)).resize((184, 40), Image.BOX)
    scuro.quantize(32, dither=Image.Dither.NONE).convert("RGB").save(dest / "pieno.png")
    # fianchi e sotto dei soffitti
    salva("lato_sx", casella(934, 634, 1040, 780, 22, 30))
    salva("lato_dx", casella(1296, 634, 1402, 780, 22, 30))
    salva("orlo", casella(652, 640, 880, 770, 48, 27))
    for i, x in enumerate((1454, 1721, 1995)):
        salva(f"fragile_{i}", casella(x, 630, x + 230, 856, 48, 48))
    # tronchi di folgorite: centro ripetibile, piede, cime spezzate
    salva("tronco", casella(684, 896, 848, 1122, 36, 48))
    salva("tronco_rami", casella(396, 896, 586, 1122, 42, 48))
    salva("tronco_piede", casella(117, 896, 347, 1122, 51, 48))
    salva("tronco_cima", casella(944, 904, 1134, 1122, 42, 48))
    salva("ceppo", casella(1196, 970, 1412, 1122, 60, 42))
    salva("ceppo_alto", casella(1474, 926, 1658, 1122, 46, 49))
    # tronchi coricati: passerelle
    salva("ramo_sx", casella(174, 1220, 347, 1342, 40, 28))
    salva("ramo", np.concatenate([casella(384, 1220, 614, 1342, 48, 28), casella(651, 1220, 881, 1342, 48, 28)], axis=1))
    salva("ramo_dx", casella(1187, 1220, 1400, 1342, 48, 28))
    for i, (x0, x1) in enumerate(((1490, 1645), (1758, 1925), (2050, 2170))):
        salva(f"radice_{i}", rimpicciolisci(pulisci(fo[1162:1384, x0:x1].copy(), 60), round((x1 - x0) * 0.24), 53))
    for nome, (x0, y0, x1, y1), s in [
            ("palo", (1145, 1335, 1400, 1672), 0.32), ("bobina", (1390, 1490, 1706, 1672), 0.24),
            ("corallo", (1755, 1530, 1980, 1672), 0.24), ("cartello", (2045, 1410, 2195, 1672), 0.24)]:
        salva(nome, g._riduci(pulisci(fu[y0:y1, x0:x1].copy(), 60), s, 28))
    print("scena: fatto")


def fondali():
    dest = OUT / "fondali"
    dest.mkdir(parents=True, exist_ok=True)
    g.striscia(apri("fondale-tempesta"), 360, 48, 90, False).save(dest / "tempesta.png")
    g.striscia(apri("fondale-folgoriti"), 330, 48, 80, True).save(dest / "folgoriti.png")
    g.striscia(apri("fondale-primo-piano")[600:], 120, 24, 60, True).save(dest / "primo_piano.png")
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
