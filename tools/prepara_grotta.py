"""Prepara la grafica del livello 1 del bioma C («La Gola Buia») dalle tavole approvate da Francesco
(assets/c_1_grotta/originali). I nemici comuni servono a tutto il bioma.

Uso: python3 tools/prepara_grotta.py

Uscite:
- assets/c_1_grotta/nemici/<specie>/*.png e animazioni.json (nottola, grillo, chiocciola; verso sinistra)
- assets/c_1_grotta/terreno/: cima e riempimento dei materiali, cornici, soffitto, terreno.json
- assets/c_1_grotta/oggetti/: lanterne, campo, cristalli, stalattiti, colonne, pezzi e colpo dell'Eco
- assets/c_1_grotta/opilione/: pezzi dell'Opilione delle Volte (opilione.json dà gli estremi delle zampe)
- assets/c_1_grotta/fondali/: buio, colonne, primo_piano, arena
"""
from pathlib import Path
import importlib.util
import json
import numpy as np
from PIL import Image
from scipy import ndimage as nd

RADICE = Path(__file__).resolve().parent.parent
ORIG = RADICE / "assets/c_1_grotta/originali"
OUT = RADICE / "assets/c_1_grotta"

_spec = importlib.util.spec_from_file_location("prepara_livello3", RADICE / "tools/prepara_livello3.py")
p3 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(p3)


def carica(file):
    """RGBA della tavola senza il verde e senza gli aloni: nella grotta nessun colore ha il verde
    dominante, quindi ogni pixel in cui il verde supera gli altri due è sfondo o alone mescolato."""
    a = np.asarray(Image.open(ORIG / file).convert("RGB"))
    r, g, b = [a[..., i].astype(np.int16) for i in range(3)]
    fg = ~((g > np.maximum(r, b) + 6) | ((g > 150) & (g > np.minimum(r, b) + 75) & (g > r - 12)))
    fg = nd.binary_opening(fg, iterations=1)
    return np.dstack([a, (fg * 255).astype(np.uint8)])


def stringi(rgba):
    ys, xs = np.nonzero(rgba[..., 3])
    return rgba[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def salva(img, percorso):
    percorso.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(img, "RGBA" if img.shape[2] == 4 else "RGB").save(percorso)


def tavolozza(pose, colori):
    """Stessa tavolozza per tutte le pose di una creatura, così i colori non tremano."""
    opachi = np.concatenate([p[p[..., 3] > 0][:, :3] for p in pose])
    uniq = np.unique((opachi >> 3) << 3, axis=0).astype(np.uint8)
    pal = Image.fromarray(uniq.reshape(-1, 1, 3)).quantize(colori, method=Image.Quantize.MAXCOVERAGE, kmeans=2)
    fuori = []
    for p in pose:
        q = np.asarray(Image.fromarray(p[..., :3]).quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB"))
        o = np.dstack([q, p[..., 3]])
        o[o[..., 3] == 0] = 0
        fuori.append(o)
    return fuori


def rimpicciolisci(rgba, misura):
    im = np.asarray(Image.fromarray(rgba, "RGBA").convert("RGBa").resize(misura, Image.BOX).convert("RGBA")).copy()
    im[..., 3] = np.where(im[..., 3] >= 110, 255, 0)
    return im


def riduci(rgba, scala, colori):
    """Come p3.riduci, ma la tavolozza conserva anche i colori rari (i viola dei cristalli)."""
    m = (max(1, round(rgba.shape[1] * scala)), max(1, round(rgba.shape[0] * scala)))
    return tavolozza([rimpicciolisci(rgba, m)], colori)[0]


# --- Nemici comuni ---------------------------------------------------------------------------
# centri delle colonne e fasce delle righe in pixel della tavola vista a 1500 di larghezza

F = 2720 / 1500
NEMICI = {
    "nottola": dict(x0=125, passo=250, righe=[(15, 200), (222, 418), (438, 612), (645, 835)], lato=250,
                    larga=46, rif=("vola", 160), centro=True, anim=[
                        [("dorme", 4, 3, True), ("sveglia", 2, 7, False)], [("vola", 6, 13, True)],
                        [("picchiata", 4, 12, True), ("colpito", 2, 12, False)], [("distruzione", 6, 13, False)]]),
    "grillo": dict(x0=185, passo=227.4, righe=[(80, 222), (262, 400), (425, 612), (645, 805)], lato=226,
                   larga=54, rif=("ascolta", 190), centro=False, anim=[
                       [("ascolta", 6, 7, True)], [("cammina", 6, 10, True)], [("salto", 6, 8, False)],
                       [("colpito", 2, 12, False), ("distruzione", 4, 9, False)]]),
    "chiocciola": dict(x0=183, passo=225, righe=[(60, 190), (265, 395), (462, 598), (662, 806)], lato=226,
                       larga=52, rif=("cammina", 180), centro=False, anim=[
                           [("cammina", 6, 7, True)], [("chiusura", 4, 12, False), ("chiusa", 2, 5, True)],
                           [("apertura", 4, 10, False), ("sputa", 2, 5, False)],
                           [("colpito", 2, 12, False), ("distruzione", 4, 9, False)]]),
}


def nemici():
    man = {}
    for nome, c in NEMICI.items():
        t = carica(f"{nome}-tavola.jpg")
        s = c["larga"] / (c["rif"][1] * F)
        alto = max(b - a for a, b in c["righe"])
        W, H = round(c["lato"] * F * s) // 2 * 2, round(alto * F * s) // 2 * 2
        pose, chi = [], []
        for r, riga in enumerate(c["anim"]):
            a, b = [int(v * F) for v in c["righe"][r]]
            fascia = t[a:b]
            # la base è comune a tutta la riga: il salto resta in aria rispetto alle altre pose
            base = np.nonzero(fascia[..., 3].sum(1) > 255 * 8)[0].max() + 1
            i = 0
            for anim, n, fps, ciclo in riga:
                for _ in range(n):
                    cx = int((c["x0"] + c["passo"] * i) * F)
                    m = int(c["lato"] * F / 2)
                    cella = np.zeros((int(alto * F), 2 * m, 4), np.uint8)
                    x0, x1 = max(0, cx - m), min(t.shape[1], cx + m)
                    pezzo = fascia[:base, x0:x1]
                    oy = (cella.shape[0] - pezzo.shape[0]) // (2 if c["centro"] else 1)
                    cella[oy:oy + pezzo.shape[0], x0 - (cx - m):x1 - (cx - m)] = pezzo
                    pose.append(rimpicciolisci(cella, (W, H)))
                    chi.append((anim, n, fps, ciclo))
                    i += 1
        pose = tavolozza(pose, 28)
        voce = {"frame_w": W, "frame_h": H, "animations": {}}
        for anim, n, fps, ciclo in dict.fromkeys(chi):
            salva(np.concatenate([p for p, k in zip(pose, chi) if k[0] == anim], axis=1), OUT / f"nemici/{nome}/{anim}.png")
            voce["animations"][anim] = {"file": f"{nome}/{anim}.png", "frames": n, "fps": fps, "loop": ciclo}
        man[nome] = voce
        print(nome, W, H)
    (OUT / "nemici/animazioni.json").write_text(json.dumps(man, indent=1))


# --- Terreno ------------------------------------------------------------------------------------

G = 2336 / 1467


def terreno():
    t = carica("tavola-roccia.jpg")
    cart = OUT / "terreno"
    S = 62 / (128 * G)

    def cella(r, c, y0=None, y1=None):
        x = (136 + 152 * c) * G
        alto = [28, 181, 333, 485, 638, 790, 941][r]
        a = int((y0 if y0 is not None else alto) * G)
        b = int((y1 if y1 is not None else alto + 128) * G)
        return t[a:b, int(x) + 3:int(x + 128 * G) - 3]

    def pieno(celle, luce=1.0):
        p = p3.pieno_da([stringi(c) for c in celle], S, 8).astype(float) * luce
        return np.clip(p, 0, 255).astype(np.uint8)

    info = {}
    scuro = pieno([cella(3, c) for c in (4, 5, 6, 7)], 1.12)
    vena = pieno([cella(3, c) for c in (0, 1, 2, 3)], 0.86)
    fragile = pieno([stringi(cella(4, 5))[14:-14, 14:-14], stringi(cella(4, 5))[14:-14, 14:-14][:, ::-1]])
    fondo = pieno([cella(6, c) for c in (4, 5, 6, 7)], 1.0)
    cima = p3.affianca([cella(0, 1, 66, 156), cella(0, 2, 66, 156), cella(0, 1, 66, 156)[:, ::-1]])
    cima = p3.ripetibile(p3.riduci(cima, S, colori=40), 8, 1)
    bordo = min(p3.bordo_pieno(cima), 6)
    for nome, p in {"roccia": scuro, "vena": vena, "fragile": fragile}.items():
        salva(cima, cart / f"{nome}_cima.png")
        salva(p, cart / f"{nome}_pieno.png")
        info[nome] = {"cima_h": cima.shape[0], "cima_bordo": bordo}
    salva(fondo, cart / "fondo_pieno.png")
    # soffitto: bordo di sotto con le colature di sale (riga 5, colonne 1 e 2)
    soff = p3.affianca([cella(5, 1, 791, 908), cella(5, 2, 791, 908), cella(5, 1, 791, 908)[:, ::-1]])
    soff = p3.ripetibile(p3.riduci(soff, S, colori=40), 8, 1)
    salva(soff, cart / "soffitto.png")
    info["soffitto"] = {"h": soff.shape[0], "pieno": int(np.argmin((soff[..., 3] > 0).mean(1) > 0.97))}
    for i in range(4):
        salva(p3.riduci(stringi(cella(5, 4 + i)), S, colori=20), OUT / f"oggetti/punta_{i + 1}.png")
    for i, n in enumerate(["cristallini", "sassi", "stalagmite"]):
        salva(p3.riduci(stringi(cella(0, 5 + i)), S, colori=20), OUT / f"oggetti/{n}.png")
    # cornici sospese (tavola degli oggetti): intera e crepata, in tre parti
    o = carica("tavola-oggetti.jpg")
    for nome, (x0, x1) in {"cornice": (76, 406), "cornice_rotta": (440, 770)}.items():
        p = p3.riduci(stringi(o[int(670 * G):int(738 * G), int(x0 * G):int(x1 * G)]), 100 / (326 * G), colori=28)
        salva(p, cart / f"{nome}_piattaforma.png")
        info[nome] = {"piattaforma_bordo": int(np.argmax((p[..., 3] > 0).mean(1) > 0.8)), "estremi": 18}
    (cart / "terreno.json").write_text(json.dumps(info, indent=1))
    print("terreno", info)


# --- Oggetti: ogni striscia ha pose della stessa misura, allineate in basso (o in alto) -----------

STRISCE = {
    # nome: (fascia y, [colonne x], altezza nel gioco della prima posa, allineamento)
    "lanterna": ((50, 236), [(110, 210), (274, 374), (437, 537), (602, 702)], 56, "basso"),
    "cristallo": ((262, 408), [(95, 222), (258, 395), (420, 552), (590, 712)], 40, "basso"),
    "stalattite": ((436, 634), [(88, 230), (250, 394), (424, 550), (566, 740)], 46, "alto"),
    "eco": ((915, 1072), [(130, 186), (290, 358), (455, 528), (612, 702)], 26, "mezzo"),
    "eco_impatto": ((925, 1072), [(758, 880), (906, 1058), (1080, 1210)], 34, "mezzo"),
}
SINGOLI = {
    "cassa_campo": (764, 146, 870, 234, 26), "coperta": (922, 158, 1036, 234, 18), "piccone": (1078, 140, 1208, 234, 24),
    "colonna": (862, 438, 1034, 736, 130), "colonna_rotta": (1056, 438, 1228, 736, 130),
    "pezzo_diapason": (90, 804, 228, 850, 14), "pezzo_corno": (264, 792, 384, 860, 20),
    "pezzo_risonatore": (432, 800, 538, 854, 16), "eco_arma": (590, 782, 804, 878, 26),
}


def oggetti():
    t = carica("tavola-oggetti.jpg")
    info = {}

    def taglia(x0, y0, x1, y1):
        return stringi(t[int(y0 * G):int(y1 * G), int(x0 * G):int(x1 * G)])

    for nome, ((y0, y1), colonne, h, dove) in STRISCE.items():
        figure = [taglia(a, y0, b, y1) for a, b in colonne]
        s = h / figure[0].shape[0]
        figure = [riduci(f, s, colori=28) for f in figure]
        H, W = max(f.shape[0] for f in figure), max(f.shape[1] for f in figure) // 2 * 2 + 2
        tela = np.zeros((H, W * len(figure), 4), np.uint8)
        for i, f in enumerate(figure):
            oy = {"basso": H - f.shape[0], "alto": 0, "mezzo": (H - f.shape[0]) // 2}[dove]
            # la frantumazione della stalattite poggia in basso; l'onda dell'Eco avanza col fronte a destra
            if nome == "stalattite" and i == 3:
                oy = H - f.shape[0]
            ox = i * W + (W - f.shape[1]) // 2
            tela[oy:oy + f.shape[0], ox:ox + f.shape[1]] = f
        salva(tela, OUT / f"oggetti/{nome}.png")
        info[nome] = {"w": W, "h": H, "fotogrammi": len(figure)}
    for nome, (x0, y0, x1, y1, h) in SINGOLI.items():
        f = taglia(x0, y0, x1, y1)
        f = riduci(f, h / f.shape[0], colori=28)
        salva(f, OUT / f"oggetti/{nome}.png")
        info[nome] = {"w": f.shape[1], "h": f.shape[0], "fotogrammi": 1}
    (OUT / "oggetti/oggetti.json").write_text(json.dumps(info, indent=1))
    print("oggetti", info)


# --- Opilione delle Volte -------------------------------------------------------------------------

# riquadro (x0, y0, x1, y1) e, per le zampe, i due capi (dal corpo verso la punta) a 1500 di larghezza
OPILIONE = {
    "corpo": ((95, 50, 360, 275), None), "corpo_aperto": ((435, 50, 725, 275), None),
    "gemma": ((815, 100, 902, 220), None), "gemma_accesa": ((970, 100, 1058, 220), None),
    "gemma_colpita": ((1098, 75, 1246, 246), None), "gemma_rotta": ((1276, 96, 1382, 226), None),
    "coscia": ((66, 315, 190, 432), ((170, 341), (89, 411))), "tibia": ((186, 312, 298, 438), ((283, 330), (204, 420))),
    "lancia": ((325, 315, 420, 524), ((341, 331), (408, 517))),
    "coscia_scura": ((474, 315, 598, 432), ((577, 341), (496, 411))),
    "tibia_scura": ((598, 312, 710, 438), ((694, 330), (616, 420))),
    "lancia_scura": ((736, 315, 832, 524), ((752, 331), (820, 517))),
    "zampa_rotta": ((1212, 315, 1432, 534), None),
}


def opilione():
    t = carica("opilione-pezzi.jpg")
    cart = OUT / "opilione"
    s = 94 / (246 * F)  # il corpo diventa largo 94 pixel
    info = {}
    for nome, ((x0, y0, x1, y1), capi) in OPILIONE.items():
        q = 0.6 * s if nome.startswith("gemma") else s
        a = t[int(y0 * F):int(y1 * F), int(x0 * F):int(x1 * F)]
        p = riduci(a, q, colori=28)
        salva(p, cart / f"{nome}.png")
        info[nome] = {"w": p.shape[1], "h": p.shape[0]}
        if capi:
            info[nome]["capi"] = [[round((cx - x0) * F * q, 1), round((cy - y0) * F * q, 1)] for cx, cy in capi]
    # nuvola di polvere: tre pose
    figure = [riduci(stringi(t[int(y0 * F):int(y1 * F), int(x0 * F):int(x1 * F)]), 0.2, colori=12)
              for x0, y0, x1, y1 in [(760, 615, 905, 755), (950, 585, 1162, 780), (1205, 582, 1425, 780)]]
    H, W = max(f.shape[0] for f in figure), max(f.shape[1] for f in figure)
    tela = np.zeros((H, W * 3, 4), np.uint8)
    for i, f in enumerate(figure):
        tela[H - f.shape[0]:, i * W + (W - f.shape[1]) // 2:][:, :f.shape[1]] = f
    salva(tela, cart / "polvere.png")
    info["polvere"] = {"w": W, "h": H}
    # sconfitta: l'ultima riga della tavola dei momenti
    m = carica("opilione-momenti.jpg")
    pose = []
    s2 = 94 / (84 * F)
    for i in range(6):
        c = m[int(612 * F):int(826 * F), int(max(0, 4 + 250 * i) * F):int((250 + 250 * i) * F)]
        cella = np.zeros((int(214 * F), int(250 * F), 4), np.uint8)
        cella[:c.shape[0], :c.shape[1]] = c[:cella.shape[0], :cella.shape[1]]
        pose.append(rimpicciolisci(cella, (round(250 * F * s2), round(214 * F * s2))))
    pose = tavolozza(pose, 36)
    salva(np.concatenate(pose, axis=1), cart / "sconfitta.png")
    info["sconfitta"] = {"w": pose[0].shape[1], "h": pose[0].shape[0]}
    (cart / "opilione.json").write_text(json.dumps(info, indent=1))
    print("opilione", info)


# --- Fondali ----------------------------------------------------------------------------------------

def fondali():
    dest = RADICE / "assets/c_1_grotta/fondali"
    for nome, h, colori, luce in [("buio", 440, 40, 1.9), ("colonne", 440, 56, 0.52), ("primo-piano", 360, 24, 0.8)]:
        a = np.asarray(Image.open(ORIG / f"fondale-{nome}.jpg").convert("RGB"))
        a = np.dstack([a, np.full(a.shape[:2], 255, np.uint8)]) if nome == "buio" else carica(f"fondale-{nome}.jpg")
        # il disegno si ripete già tre volte nella striscia: basta la dissolvenza sulla giunzione
        p = riduci(a, h / a.shape[0], colori)
        p = p3.ripetibile(p, 24, 1)
        p[..., 3] = np.where(p[..., 3] > 127, 255, 0)
        p[..., :3] = np.clip(p[..., :3] * luce, 0, 255).astype(np.uint8)
        if nome == "primo-piano":  # solo le stalagmiti in basso: in alto c'è già il soffitto del livello
            p = p[int(p.shape[0] * 0.66):]
            p = p[np.nonzero(p[..., 3].any(1))[0].min():]
        salva(p, dest / f"{nome.replace('-', '_')}.png")
        print(nome, p.shape)
    a = Image.open(ORIG / "fondale-arena.jpg").convert("RGB").resize((720, 360), Image.BOX)
    a = a.quantize(72, method=Image.Quantize.MAXCOVERAGE, kmeans=2, dither=Image.Dither.NONE).convert("RGB")
    salva((np.asarray(a) * 0.8).astype(np.uint8), dest / "arena.png")


if __name__ == "__main__":
    nemici()
    terreno()
    oggetti()
    opilione()
    fondali()
