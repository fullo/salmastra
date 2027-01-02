"""Ritaglia le tavole del livello 2 della grotta («Il Bosco Pallido»), approvate da Francesco.

Uso: python3 tools/ritaglia_grotta2.py   (poi: godot --headless --path . --import)

Originali in assets/c_2_bosco/originali. Scrive:
- assets/c_2_bosco/<creatura>/<animazione>.png e assets/c_2_bosco/animazioni.json (vescia, larva, agarico
  e gli oggetti animati: cappelli, sfiatatoio, nube, semi, polvere). Tutte rivolte a sinistra: la
  tavola della vescia guarda a destra e viene specchiata cella per cella.
- assets/c_2_bosco/scena/*.png: terreno, tronchi, mensole, radici, decori.
- assets/c_2_bosco/fondali/*.png: caverna, funghi, primo piano, arena.

Le nubi e le luci delle tavole sfumano nel verde: con `severo` si scartano i pixel mescolati, così
non resta l'alone. Il soffio dell'Agarico è tagliato al bordo della cella: si usano solo le prime tre
pose, senza spore (SOFFIO), e nel gioco soffia le nubi intere di tavola-funghi.
"""
import importlib.util
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

RADICE = Path(__file__).resolve().parent.parent
ORIG = RADICE / "assets/c_2_bosco/originali"
OUT = RADICE / "assets/c_2_bosco"

_spec = importlib.util.spec_from_file_location("ritaglia_porto", RADICE / "tools/ritaglia_porto.py")
_rp = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_rp)
_riduci, _ripetibile = _rp._riduci, _rp._ripetibile

NCOL = 24
T = 48 / 213  # le caselle di terreno (213 pixel) diventano di 48


def apri(nome, severo=False):
    """RGBA dell'originale senza il verde. severo: via anche i pixel solo un po' verdi (aloni)."""
    a = np.asarray(Image.open(ORIG / f"{nome}.jpg").convert("RGB"))
    r, g, b = [a[..., i].astype(int) for i in range(3)]
    mx = np.maximum(r, b)
    fg = ~((g - mx > 12) if severo else ((g > 110) & (g - mx > 55)))
    fg = nd.binary_opening(fg, iterations=1)
    out = a.copy()
    out[..., 1] = np.where(fg & (g > mx), mx, g).astype(np.uint8)
    return np.dstack([out, (fg * 255).astype(np.uint8)])


def pulisci(m, minimo):
    """Toglie i pezzetti staccati più piccoli di `minimo` pixel."""
    lab, k = nd.label(m[..., 3] > 0)
    if k:
        aree = nd.sum(m[..., 3] > 0, lab, range(1, k + 1))
        m = m.copy()
        m[~np.isin(lab, [i + 1 for i, z in enumerate(aree) if z >= minimo])] = 0
    return m


def rimpicciolisci(cella, w, h):
    im = Image.fromarray(cella, "RGBA").convert("RGBa").resize((w, h), Image.BOX).convert("RGBA")
    arr = np.asarray(im).copy()
    arr[..., 3] = np.where(arr[..., 3] >= 110, 255, 0)
    return arr


# --- Creature e oggetti animati -----------------------------------------------------

# passo e origine in pixel della tavola; righe: cima di ogni fila; anim: (nome, celle, fps, ciclo)
GRIGLIE = {
    "vescia": dict(file="vescia-tavola", passo=(425, 340), x0=83, righe=[20, 390, 768, 1120], scala=0.15,
        specchia=True, severe=(2, 3), anim=[
            ("cammina", [(0, c) for c in range(6)], 9, True),
            ("gonfia", [(1, c) for c in range(6)], 7, False),
            ("scoppia", [(2, c) for c in range(6)], 14, False),
            ("guscio", [(3, 4), (3, 5)], 3, False)]),
    "larva": dict(file="larva-tavola", passo=(390, 330), x0=190, righe=[74, 432, 796, 1166], scala=0.2,
        specchia=False, severe=(), anim=[
            ("riposo", [(0, c) for c in range(6)], 6, True),
            ("cala", [(1, c) for c in range(6)], 10, False),
            ("fili", [(2, c) for c in range(4)], 5, True),
            ("ritira", [(2, 4), (2, 5)], 8, False),
            ("colpita", [(3, 0), (3, 1)], 14, False),
            ("distruzione", [(3, c) for c in range(2, 6)], 10, False)]),
    "agarico": dict(file="agarico-momenti", passo=(2720 / 6, 382.5), x0=0, righe=[0, 382, 765, 1147], scala=0.48,
        specchia=False, severe=(), anim=[
            ("cammina", [(0, c) for c in range(6)], 7, True),
            ("soffia", [(1, 0), (1, 1), (1, 2)], 8, False),
            ("schianto", [(2, c) for c in range(6)], 10, False),
            ("sconfitta", [(3, c) for c in range(6)], 6, False)]),
}

# Riquadri (x0, y0, x1, y1), in pixel della tavola, da svuotare: le spore del soffio dell'Agarico.
SOFFIO = [(906, 440, 1040, 636), (1040, 536, 1104, 616)]


def griglia(nome, cfg):
    fonte = apri(cfg["file"])
    severa = apri(cfg["file"], True) if cfg["severe"] else None
    if nome == "agarico":
        for x0, y0, x1, y1 in SOFFIO:
            fonte[y0:y1, x0:x1] = 0
    px, py = cfg["passo"]
    w, h = round(px * cfg["scala"]), round(py * cfg["scala"])
    quadri = []
    for anim, celle, fps, ciclo in cfg["anim"]:
        for r, c in celle:
            t = severa if r in cfg["severe"] else fonte
            x0, y0 = round(cfg["x0"] + c * px), cfg["righe"][r]
            cella = np.zeros((round(py), round(px), 4), np.uint8)
            pezzo = t[y0:y0 + cella.shape[0], x0:x0 + cella.shape[1]]
            cella[:pezzo.shape[0], :pezzo.shape[1]] = pezzo
            cella = pulisci(cella, 60)
            if cfg["specchia"]:
                cella = cella[:, ::-1].copy()
            quadri.append((anim, fps, ciclo, rimpicciolisci(cella, w, h)))
    return scrivi(nome, quadri)


def scrivi(nome, quadri, per_frequenza=False):
    """Tavolozza comune, una striscia per animazione; ritorna la voce del manifesto."""
    opachi = np.concatenate([q[3][q[3][..., 3] > 0][:, :3] for q in quadri])
    uniq = np.unique((opachi >> 3) << 3, axis=0).astype(np.uint8)
    pal = Image.fromarray(uniq.reshape(-1, 1, 3)).quantize(NCOL, method=Image.Quantize.MAXCOVERAGE, kmeans=2)
    if per_frequenza:
        pal = Image.fromarray(opachi.reshape(-1, 1, 3)).quantize(NCOL, method=Image.Quantize.MEDIANCUT)
    cartella = OUT / nome
    cartella.mkdir(parents=True, exist_ok=True)
    for f in cartella.glob("*.png"):
        f.unlink()
    strisce = {}
    for anim, fps, ciclo, arr in quadri:
        q = np.asarray(Image.fromarray(arr[..., :3]).quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB"))
        arr = np.dstack([q, arr[..., 3]])
        arr[arr[..., 3] == 0] = 0
        strisce.setdefault(anim, (fps, ciclo, []))[2].append(arr)
    man = {}
    for anim, (fps, ciclo, fotogrammi) in strisce.items():
        Image.fromarray(np.concatenate(fotogrammi, axis=1), "RGBA").save(cartella / f"{anim}.png")
        fh, fw = fotogrammi[0].shape[:2]
        man[anim] = dict(file=f"{nome}/{anim}.png", frames=len(fotogrammi), fps=fps, loop=ciclo, frame_w=fw, frame_h=fh)
    print(nome, {k: (v["frames"], v["frame_w"], v["frame_h"]) for k, v in man.items()})
    return dict(animations=man)


def oggetti():
    """Pose allineate su un centro x e una base y comuni: (centro x, mezza larghezza, y0, y1)."""
    fu, fus, pz = apri("tavola-funghi"), apri("tavola-funghi", True), apri("agarico-pezzi", True)
    gruppi = [
        ("grande", fu, 0.25, [(378, 215, 90, 351), (904, 215, 90, 351), (1429, 215, 90, 351), (1957, 215, 90, 351)], 12, False),
        ("piccolo", fu, 0.25, [(378, 170, 398, 613), (904, 170, 398, 613), (1430, 170, 398, 613), (1958, 170, 398, 613)], 12, False),
        ("sfiatatoio", fu, 0.2, [(1336, 132, 645, 860), (1641, 132, 645, 860), (1950, 132, 645, 860)], 6, False),
        ("nube", fus, 0.33, [(383, 165, 895, 1145), (922, 165, 895, 1145), (1429, 185, 895, 1145), (1940, 185, 895, 1145)], 8, False),
        ("seme", pz, 0.17, [(1222, 84, 1240, 1385), (1440, 84, 1255, 1400)], 10, True),
        ("polvere", pz, 0.4, [(1721, 160, 1240, 1432), (2082, 160, 1240, 1432), (2458, 160, 1240, 1432)], 12, False),
        ("onda", pz, 0.22, [(2082, 160, 1315, 1432), (2458, 160, 1315, 1432)], 10, True),
    ]
    quadri = []
    for anim, t, s, pose, fps, ciclo in gruppi:
        meta = max(p[1] for p in pose)
        for cx, mezza, y0, y1 in pose:
            c = np.zeros((y1 - y0, meta * 2, 4), np.uint8)
            c[:, meta - mezza:meta + mezza] = t[y0:y1, cx - mezza:cx + mezza]
            c = pulisci(c, 40)
            quadri.append((anim, fps, ciclo, rimpicciolisci(c, round(meta * 2 * s), round((y1 - y0) * s))))
    # i cappelli hanno la loro tavolozza: insieme alle nubi arancio perderebbero il rosa
    cappelli = [q for q in quadri if q[0] in ("grande", "piccolo", "sfiatatoio")]
    return {"cappelli": scrivi("cappelli", cappelli, True),
            "oggetti": scrivi("oggetti", [q for q in quadri if q[0] in ("nube", "seme", "polvere", "onda")])}


# --- Terreno ed elementi di scena ------------------------------------------------------

def scena():
    dest = OUT / "scena"
    dest.mkdir(parents=True, exist_ok=True)
    bosco, funghi = apri("tavola-bosco"), apri("tavola-funghi")

    def salva(nome, arr):
        Image.fromarray(arr, "RGBA").save(dest / f"{nome}.png")

    def casella(x0, y0, x1, y1, w, h, colori=32):
        a = rimpicciolisci(bosco[y0:y1, x0:x1], w, h)
        q = np.asarray(Image.fromarray(a[..., :3]).quantize(colori, dither=Image.Dither.NONE).convert("RGB"))
        a = np.dstack([q, a[..., 3]])
        a[a[..., 3] == 0] = 0
        return a

    # cima: due caselle centrali e le due estremità; 10 pixel stanno sopra il bordo (funghetti)
    salva("cima", np.concatenate([casella(429, 206, 641, 355, 48, 34), casella(683, 206, 893, 355, 48, 34)], axis=1))
    salva("cima_sx", casella(206, 206, 388, 355, 41, 34))
    salva("cima_dx", casella(935, 206, 1117, 355, 41, 34))
    # prima fila sotto la cima: radici chiare, che in basso svaniscono a retino nel riempimento scuro
    radici = np.concatenate([casella(429, 395, 641, 605, 48, 48), casella(683, 395, 893, 605, 48, 48)], axis=1)
    bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
    for y in range(48):
        k = np.clip((48 - y) / 30.0, 0, 1)
        radici[y][np.tile(bayer[y % 4], 24) >= k] = 0
    salva("radici", radici)
    # riempimento scuro, ripetibile sui due assi
    scuro = np.concatenate([bosco[396:604, x:x + 210, :3] for x in (1190, 1443, 1696, 1949)], axis=1)
    scuro = Image.fromarray(_ripetibile(scuro, 34)).resize((184, 40), Image.BOX)
    scuro.quantize(32, dither=Image.Dither.NONE).convert("RGB").save(dest / "pieno.png")
    # fianchi: solo la fascia di sassi all'esterno
    salva("lato_sx", casella(204, 395, 312, 606, 24, 48))
    salva("lato_dx", casella(1009, 395, 1117, 606, 24, 48))
    # sotto dei soffitti: radici lunghe; sotto delle lastre: orlo corto
    salva("sotto", np.concatenate([casella(x, 1146, x + 212, 1355, 48, 47) for x in (1189, 1443, 1696, 1949)], axis=1))
    salva("orlo", casella(683, 700, 893, 805, 48, 24))
    # roccia incrinata: tre stadi
    for i, x in enumerate((1448, 1701, 1953)):
        salva(f"fragile_{i}", casella(x, 650, x + 200, 850, 48, 48))
    # gambi dei cappelli alti
    salva("tronco", casella(478, 894, 594, 1108, 28, 48))
    salva("tronco_mensole", casella(691, 895, 877, 1108, 44, 48))
    salva("tronco_piede", casella(175, 895, 388, 1107, 52, 48))
    salva("ceppo", casella(1188, 942, 1402, 1107, 52, 40))

    for nome, (x0, y0, x1, y1), s in [
            ("mensola", (178, 727, 584, 833), 0.2572), ("mensola_rotta", (701, 727, 1107, 840), 0.2572),
            ("funghetti_a", (176, 1222, 320, 1346), 0.25), ("tronchetto", (405, 1218, 647, 1346), 0.25),
            ("funghetti_b", (732, 1199, 871, 1346), 0.25), ("radice_appesa", (960, 1212, 1140, 1632), 0.3),
            ("tronco_cavo", (171, 1424, 586, 1655), 0.3)]:
        salva(nome, _riduci(pulisci(funghi[y0:y1, x0:x1].copy(), 60), s, 28))
    print("scena: fatto")


# --- Fondali --------------------------------------------------------------------------------

def striscia(rgba, h, colori, k, alfa):
    w = round(rgba.shape[1] * h / rgba.shape[0])
    a = rimpicciolisci(rgba, w, h).astype(np.float32)
    n = w - k
    out = a[:, :n].copy()
    t = (np.arange(k) / k).reshape(1, k, 1)
    out[:, :k] = a[:, :k] * t + a[:, n:] * (1 - t)
    out = out.astype(np.uint8)
    im = Image.fromarray(out[..., :3]).quantize(colori, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    if alfa:
        im.putalpha(Image.fromarray(np.where(out[..., 3] > 127, 255, 0).astype(np.uint8)))
    return im


def fondali():
    dest = OUT / "fondali"
    dest.mkdir(parents=True, exist_ok=True)
    striscia(apri("fondale-caverna"), 360, 48, 90, False).save(dest / "caverna.png")
    striscia(apri("fondale-funghi"), 400, 48, 80, True).save(dest / "funghi.png")
    striscia(apri("fondale-primo-piano")[640:], 120, 24, 60, True).save(dest / "primo_piano.png")
    ar = Image.open(ORIG / "fondale-arena.jpg").convert("RGB")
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
