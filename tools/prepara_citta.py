"""Prepara la grafica comune del bioma E (la città riemersa) e del suo livello 1 («I Tetti Sepolti»)
dalle tavole approvate da Francesco (assets/e_1_citta/originali).

Uso: python3 tools/prepara_citta.py

Uscite:
- assets/e_1_citta/nemici/<specie>/*.png e animazioni.json (piccione, topo, vapore, ragno, gargolla; verso sinistra)
- assets/e_1_citta/terreno/: cima e riempimento di terrazza, tegole, fragile, fondo, muro; solai; terreno.json
- assets/e_1_citta/oggetti/: ruota a sfera, ponte, saracinesca, contrappeso, lampione, decori, Calamita
- assets/e_1_citta/battitore/: pose del Battitore d'Ore, campana, onda, schegge del pavimento
- assets/e_1_citta/fondali/: cielo, tetti, primo_piano, arena
Le coordinate sono quelle delle tavole viste a 1360 pixel di larghezza (nemici e boss) o a 1557 (terreno, oggetti).
"""
from pathlib import Path
import importlib.util
import json
import math
import numpy as np
from PIL import Image, ImageDraw

RADICE = Path(__file__).resolve().parent.parent
ORIG = RADICE / "assets/e_1_citta/originali"
OUT = RADICE / "assets/e_1_citta"

_spec = importlib.util.spec_from_file_location("prepara_deserto", RADICE / "tools/prepara_deserto.py")
pd = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(pd)
pd.pg.ORIG = ORIG
p3, carica, stringi, salva, riduci = pd.p3, pd.carica, pd.stringi, pd.salva, pd.riduci
rimpicciolisci, tavolozza, ritaglio, striscia = pd.rimpicciolisci, pd.tavolozza, pd.ritaglio, pd.striscia

F = 2.0          # nemici e boss: 2720 / 1360
G = 2336 / 1557  # terreno e oggetti

NEMICI = {
    # nel volo il bullone c'è solo in due pose: si usano le altre quattro, il bullone è un disegno a parte
    "piccione": dict(file="piccione-tavola.jpg", k=F, x0=155, passo=212.4, lato=172, s=0.30, righe=[
        ((56, 184), 0, [("ferma", 6, 7, True)]),
        ((212, 368), 212, [("vola", 4, 14, True)]),
        ((396, 536), 850, [("colpito", 2, 12, False)]),
        ((576, 730), 0, [("distruzione", 6, 13, False)])]),
    "topo": dict(file="topo-tavola.jpg", k=F, x0=178, passo=203.4, lato=196, s=0.33, taglio=0.5, briciole=12, righe=[
        ((60, 170), 0, [("corre", 6, 12, True)]),
        ((196, 310), 0, [("gonfia", 6, 7, False)]),
        ((338, 446), 0, [("soffia", 6, 10, True)]),
        ((476, 586), 0, [("colpito", 1, 12, False)]),
        ((476, 586), 407, [("distruzione", 4, 10, False)])]),
    "vapore": dict(file="topo-tavola.jpg", k=F, x0=178, passo=203.4, lato=130, s=0.62, righe=[
        ((622, 712), 0, [("nuvola", 6, 11, False)])]),
    "ragno": dict(file="ragno-tavola.jpg", k=F, x0=115, passo=225.6, lato=200, s=0.34, righe=[
        ((50, 142), 0, [("cammina", 6, 11, True)]),
        ((196, 334), 0, [("scende", 6, 8, True)]),
        ((354, 446), 0, [("ripara", 6, 10, True)]),
        ((498, 588), 902, [("colpito", 2, 12, False)]),
        ((636, 728), 0, [("distruzione", 6, 11, False)])]),
    "gargolla": dict(file="gargolla-tavola.jpg", k=F, x0=158, passo=210.6, lato=186, s=0.46, righe=[
        ((46, 143), 0, [("statua", 3, 3, True), ("sveglia", 3, 9, False)]),
        ((210, 308), 0, [("sputa", 2, 8, False)]),
        ((343, 471), 0, [("salto", 3, 8, False), ("cammina", 3, 8, True)]),
        ((510, 610), 0, [("colpito", 2, 12, False), ("distruzione", 4, 9, False)])]),
}


def nemici():
    man = pd.creature(NEMICI, OUT / "nemici")
    # al topo che soffia si tolgono le nuvolette: il vapore è un disegno a parte
    f = OUT / "nemici/topo/soffia.png"
    a = np.asarray(Image.open(f)).copy()
    chiaro = (a[..., :3].min(2) > 150) & (a[..., :3].max(2).astype(int) - a[..., :3].min(2) < 34)
    w = man["topo"]["frame_w"]
    for i in range(6):
        c = a[:, i * w:i * w + int(w * 0.24)]
        c[chiaro[:, i * w:i * w + int(w * 0.24)]] = 0
        a[:, i * w:i * w + 9] = 0
    salva(a, f)
    (OUT / "nemici/animazioni.json").write_text(json.dumps(man, indent=1))
    t = carica("piccione-tavola.jpg")
    salva(riduci(stringi(ritaglio(t, F, 308, 524, 357, 554)), 0.42 / F, 12), OUT / "nemici/bullone.png")
    t = carica("gargolla-tavola.jpg")
    getto = [stringi(ritaglio(t, F, a, 640, b, 732))[:, ::-1] for a, b in ((86, 216), (294, 430), (502, 640))]
    salva(striscia(tavolozza([rimpicciolisci(g, (128, 34)) for g in getto], 16), "mezzo"), OUT / "nemici/getto.png")


# --- Terreno ---------------------------------------------------------------------------------------

COLONNE = [78 + 181.6 * i for i in range(8)]
RIGHE = [(51, 168), (211, 326), (359, 489), (519, 649), (679, 809), (839, 969), (999, 1129)]


def terreno():
    t = carica("tavola-tetti.jpg")
    cart = OUT / "terreno"
    S = 62 / (130 * G)

    def cella(r, c, y0=None):
        a, b = RIGHE[r]
        return ritaglio(t, G, COLONNE[c] + 2, y0 or a, COLONNE[c] + 128, b)

    def pieno(celle, luce, tinta=(1, 1, 1)):
        p = p3.pieno_da([stringi(c) for c in celle], S, 8).astype(float)
        p[..., :3] *= luce * np.array(tinta)
        return np.clip(p, 0, 255).astype(np.uint8)

    info, cime = {}, {}
    # terrazza: la linea su cui si cammina è il bordo davanti; del piano in prospettiva resta una striscia
    for nome, r, y0, celle in (("terrazza", 0, 95, (1, 2)), ("tegole", 1, None, (1, 2, 5))):
        c = p3.affianca([cella(r, i, y0) for i in celle])
        c = p3.ripetibile(riduci(c, S, 36), 8, 1)
        cime[nome] = c[np.nonzero(c[..., 3].mean(1) > 100)[0].min():]
        info[nome] = {"cima_h": cime[nome].shape[0], "cima_bordo": 5 if nome == "terrazza" else 1}
    cubi = [stringi(cella(4, i)) for i in (5, 6, 7)]
    cubi = [c[int(c.shape[0] * 0.24):-10, 6:int(c.shape[1] * 0.72)] for c in cubi]
    riemp = {
        "terrazza": pieno([cella(3, c) for c in (0, 1, 2, 3)], 0.72, (1.0, 0.93, 0.97)),
        "tegole": pieno([cella(3, c) for c in (0, 1, 2, 3)], 0.72, (1.0, 0.93, 0.97)),
        "fragile": pieno(cubi[:2], 1.0),
        "fondo": pieno([cella(6, c) for c in (0, 1, 2, 3)], 1.0),
        "muro": pieno([cella(3, c) for c in (4, 5, 6, 7)], 1.0),
    }
    cime["fragile"] = cime["terrazza"]
    for nome, c in cime.items():
        salva(c, cart / f"{nome}_cima.png")
    for nome, p in riemp.items():
        salva(p, cart / f"{nome}_pieno.png")
    # solai sospesi: intero, incrinato, che crolla
    o = carica("tavola-oggetti.jpg")
    for nome, (x0, x1) in {"solaio": (98, 414), "solaio_rotto": (520, 834)}.items():
        p = riduci(stringi(ritaglio(o, G, x0, 750, x1, 811)), 104 / (314 * G), 28)
        salva(p, cart / f"{nome}_piattaforma.png")
        info[nome] = {"piattaforma_bordo": 2, "estremi": 20}
        print(nome, p.shape)
    salva(riduci(stringi(ritaglio(o, G, 940, 740, 1318, 862)), 104 / (372 * G), 28), OUT / "oggetti/solaio_pezzi.png")
    (cart / "terreno.json").write_text(json.dumps(info, indent=1))
    print("terreno", info)


# --- Oggetti ------------------------------------------------------------------------------------------

SINGOLI = {
    "comignolo": ("tavola-tetti.jpg", (802, 50, 938, 170), 52),
    "corallo": ("tavola-tetti.jpg", (1000, 56, 1100, 166), 40),
    "tegole_rotte": ("tavola-tetti.jpg", (1168, 80, 1296, 162), 26),
    "banderuola": ("tavola-tetti.jpg", (1364, 36, 1464, 168), 62),
    "finestra_chiusa": ("tavola-tetti.jpg", (78, 839, 208, 969), 62),
    "finestra": ("tavola-tetti.jpg", (260, 839, 390, 969), 62),
    "mensola": ("tavola-tetti.jpg", (986, 839, 1116, 969), 62),
    "catena": ("tavola-tetti.jpg", (1168, 839, 1280, 969), 62),
    "colonna": ("tavola-tetti.jpg", (1368, 839, 1460, 969), 70),
    "timpano": ("tavola-tetti.jpg", (1168, 205, 1298, 329), 62),
    "cassa_campo": ("tavola-oggetti.jpg", (800, 128, 930, 242), 32),
    "coperta": ("tavola-oggetti.jpg", (974, 156, 1104, 242), 22),
    "mappa": ("tavola-oggetti.jpg", (1142, 146, 1294, 242), 24),
    "contrappeso": ("tavola-oggetti.jpg", (1066, 520, 1148, 655), 62),
    "carrucola": ("tavola-oggetti.jpg", (1028, 482, 1122, 570), 40),
    "pezzo_ferro": ("tavola-oggetti.jpg", (112, 850, 230, 962), 22),
    "pezzo_nucleo": ("tavola-oggetti.jpg", (284, 856, 412, 956), 20),
    "pezzo_manovella": ("tavola-oggetti.jpg", (462, 860, 604, 940), 16),
    "calamita_arma": ("tavola-oggetti.jpg", (650, 844, 890, 970), 30),
    # il ponte visto di fronte: il lato in prospettiva si taglia
    "ponte": ("tavola-oggetti.jpg", (97, 542, 484, 664), 58),
}


def _riempi_vetri(img, riquadro, colore):
    """I vetri del lampione lasciano vedere il verde: dentro la lanterna i vuoti diventano vetro."""
    x0, y0, x1, y1 = riquadro
    for y in range(y0, y1):
        xs = np.nonzero(img[y, x0:x1, 3])[0]
        if len(xs) > 1:
            r = img[y, x0 + xs[0]:x0 + xs[-1] + 1]
            r[r[..., 3] == 0] = (*colore, 255)


def ruota():
    """La ruota a sfera vista esattamente di profilo: la tavola la mostra di tre quarti e non può girare.
    Colori presi dalla tavola. ruota.png gira col codice; telaio.png resta fermo davanti."""
    R, D = 64, 132
    im = Image.new("RGBA", (D, D))
    d = ImageDraw.Draw(im)
    c = (D - 1) / 2
    scuro, bruno, bronzo, chiaro, luce = (52, 30, 34), (96, 56, 42), (146, 90, 52), (186, 124, 66), (226, 170, 100)

    def disco(r, col):
        d.ellipse([c - r, c - r, c + r, c + r], fill=col)

    disco(R, scuro)
    disco(R - 1.5, bronzo)
    disco(R - 4, chiaro)
    disco(R - 7, bruno)
    disco(R - 12, scuro)
    disco(R - 14, (0, 0, 0, 0))
    for i in range(16):  # assi della corsia, con un chiodo per testa
        a = 2 * math.pi * i / 16
        p = lambda r, da=0.0: (c + r * math.cos(a + da), c + r * math.sin(a + da))  # noqa: E731
        d.line([p(R - 13), p(R - 2)], fill=scuro, width=2)
        x, y = p(R - 5.5, math.pi / 16)
        d.ellipse([x - 1.5, y - 1.5, x + 1.5, y + 1.5], fill=luce)
    for i in range(4):  # quattro raggi
        a = math.pi / 4 + math.pi / 2 * i
        q = [(c + 8 * math.cos(a), c + 8 * math.sin(a)), (c + (R - 13) * math.cos(a), c + (R - 13) * math.sin(a))]
        d.line(q, fill=scuro, width=8)
        d.line(q, fill=bruno, width=5)
        d.line(q, fill=bronzo, width=2)
    disco(11, scuro)
    disco(9, bronzo)
    disco(6, chiaro)
    disco(3, scuro)
    salva(np.asarray(im), OUT / "oggetti/ruota.png")
    # il telaio: due gambe di ferro sul perno
    im = Image.new("RGBA", (92, 84))
    d = ImageDraw.Draw(im)
    ferro, fs, fl = (112, 104, 108), (58, 48, 56), (150, 142, 144)
    for x in (8, 83):
        d.line([(46, 10), (x, 80)], fill=fs, width=11)
        d.line([(46, 10), (x, 80)], fill=ferro, width=8)
        d.line([(44 if x < 46 else 47, 10), (x - 2, 80)], fill=fl, width=2)
    d.rectangle([0, 77, 91, 83], fill=fs)
    d.rectangle([1, 78, 90, 81], fill=ferro)
    d.ellipse([35, 1, 57, 23], fill=fs)
    d.ellipse([37, 3, 55, 21], fill=ferro)
    d.ellipse([41, 7, 51, 17], fill=chiaro)
    d.ellipse([44, 10, 48, 14], fill=scuro)
    salva(np.asarray(im), OUT / "oggetti/ruota_telaio.png")


def oggetti():
    tav = {f: carica(f) for f in ("tavola-oggetti.jpg", "tavola-tetti.jpg")}
    info = {}
    for nome, (file, r, h) in SINGOLI.items():
        f = stringi(ritaglio(tav[file], G, *r))
        f = riduci(f, h / f.shape[0], 28)
        salva(f, OUT / f"oggetti/{nome}.png")
        info[nome] = {"w": f.shape[1], "h": f.shape[0], "fotogrammi": 1}
    o = tav["tavola-oggetti.jpg"]

    def fila(nome, riquadri, scala, colori, dove="basso", stretta=True):
        fig = [ritaglio(o, G, *r) for r in riquadri]
        fig = [stringi(f) for f in fig] if stretta else fig
        fig = tavolozza([rimpicciolisci(f, (round(f.shape[1] * scala), round(f.shape[0] * scala))) for f in fig], colori)
        info[nome] = {"w": max(f.shape[1] for f in fig) // 2 * 2 + 2, "h": max(f.shape[0] for f in fig), "fotogrammi": len(fig)}
        return fig

    # lampione: spento e tre pose di fiamma
    lamp = fila("lampione", [(118 + 173.3 * i, 36, 226 + 173.3 * i, 240) for i in range(4)], 96 / (204 * G), 28, stretta=False)
    for i, f in enumerate(lamp):
        h, w = f.shape[:2]
        _riempi_vetri(f, (int(w * 0.44), int(h * 0.2), int(w * 0.96), int(h * 0.55)), (74, 64, 86) if i == 0 else (236, 150, 62))
    salva(striscia(lamp), OUT / "oggetti/lampione.png")
    info["lampione"] = {"w": striscia(lamp).shape[1] // 4, "h": lamp[0].shape[0], "fotogrammi": 4}
    salva(striscia(fila("saracinesca", [(597, 484, 760, 662), (819, 476, 983, 662)], 90 / (178 * G), 24)), OUT / "oggetti/saracinesca.png")
    palla = fila("calamita", [(x - 68, 1064 - 74, x + 68, 1064 + 74) for x in (171, 348, 763, 935, 1133, 1338)], 0.32 / G, 24, "mezzo", False)
    salva(striscia(palla, "mezzo"), OUT / "oggetti/calamita.png")
    info["calamita"] = {"w": striscia(palla).shape[1] // 6, "h": palla[0].shape[0], "fotogrammi": 6}
    ruota()
    (OUT / "oggetti/oggetti.json").write_text(json.dumps(info, indent=1))
    print("oggetti", info)


# --- Il Battitore d'Ore ----------------------------------------------------------------------------------

RIGHE_BOSS = [(12, 181), (196, 371), (394, 561), (596, 739)]
POSE_BOSS = {
    # animazione: [(riga, centro del carrello)]; del crollo si usano solo le pose col petto coerente
    "scorre": [(0, x) for x in (115, 341, 568, 795, 1022, 1248)],
    "campana": [(1, x) for x in (116, 340, 567, 794, 1022, 1248)],
    "martello": [(2, x) for x in (116, 344, 588, 810, 1038, 1264)],
    "sconfitta": [(3, x) for x in (120, 343, 581, 1258)],
}


def battitore():
    t = carica("battitore-momenti.jpg")
    cart = OUT / "battitore"
    s, m, alto = 0.94, 119, 176
    W, H = round(2 * m * s) // 2 * 2, round(alto * s) // 2 * 2
    pose, chi = [], []
    for anim, elenco in POSE_BOSS.items():
        for r, cx in elenco:
            a, b = RIGHE_BOSS[r]
            cella = np.zeros((int(alto * F), int(2 * m * F), 4), np.uint8)
            x0, x1 = max(0, int((cx - m) * F)), min(t.shape[1], int((cx + m) * F))
            pezzo = t[int(a * F):int(b * F), x0:x1]
            ox = x0 - int((cx - m) * F)
            cella[cella.shape[0] - pezzo.shape[0]:, ox:ox + pezzo.shape[1]] = pezzo
            pose.append(rimpicciolisci(cella, (W, H)))
            chi.append(anim)
    pose = tavolozza(pose, 40)
    man = {"frame_w": W, "frame_h": H, "animations": {}}
    for anim, elenco in POSE_BOSS.items():
        salva(np.concatenate([p for p, q in zip(pose, chi) if q == anim], axis=1), cart / f"{anim}.png")
        man["animations"][anim] = {"file": f"{anim}.png", "frames": len(elenco)}
    (cart / "animazioni.json").write_text(json.dumps(man, indent=1))
    print("battitore", W, H)
    p = carica("battitore-pezzi.jpg")
    camp = [stringi(ritaglio(p, F, a, 466, b, 722)) for a, b in ((70, 284), (314, 528))]
    salva(striscia(tavolozza([rimpicciolisci(c, (round(c.shape[1] * 0.36), round(c.shape[0] * 0.36))) for c in camp], 28)), cart / "campana_bronzo.png")
    urti = [stringi(ritaglio(p, F, a, 634, b, 730)) for a, b in ((566, 750), (778, 1026), (1046, 1302))]
    salva(striscia(tavolozza([rimpicciolisci(c, (round(c.shape[1] * 0.3), round(c.shape[0] * 0.3))) for c in urti], 20)), cart / "urto.png")


# --- Fondali ---------------------------------------------------------------------------------------------

def fondali():
    dest = RADICE / "assets/e_1_citta/fondali"
    for nome, h, colori, luce in [("cielo", 440, 56, 0.86), ("tetti", 400, 56, 0.6), ("primo-piano", 360, 24, 0.75)]:
        a = np.asarray(Image.open(ORIG / f"fondale-{nome}.jpg").convert("RGB"))
        a = np.dstack([a, np.full(a.shape[:2], 255, np.uint8)]) if nome == "cielo" else carica(f"fondale-{nome}.jpg")
        if nome == "tetti":  # la luce cambia fra i due lati: i toni si avvicinano verso la giunta
            v = a.astype(float)
            n = 420
            m = a[..., 3] > 0
            sx, dx = v[:, :n][m[:, :n]][:, :3].mean(0), v[:, -n:][m[:, -n:]][:, :3].mean(0)
            k = np.zeros(a.shape[1])
            k[:n], k[-n:] = np.linspace(0.5, 0, n), np.linspace(0, -0.5, n)
            v[..., :3] += k[None, :, None] * (dx - sx)
            a = np.clip(v, 0, 255).astype(np.uint8)
        p = p3.ripetibile(riduci(a, h / a.shape[0], colori), 24, 1)
        p[..., 3] = np.where(p[..., 3] > 127, 255, 0)
        q = p[..., :3].astype(float)
        if nome == "cielo":  # le rovine in basso sono troppo contrastate per lo strato più lontano: velo di polvere
            k = np.clip((np.arange(p.shape[0]) - 200) / 120, 0, 1)[:, None, None] * 0.55
            q = q * (1 - k) + np.array([150, 112, 128]) * k
        p[..., :3] = np.clip(q * luce, 0, 255).astype(np.uint8)
        if nome != "cielo":
            p = p[np.nonzero(p[..., 3].any(1))[0].min():]
        salva(p, dest / f"{nome.replace('-', '_')}.png")
        print(nome, p.shape)
    a = Image.open(ORIG / "fondale-arena.jpg").convert("RGB").resize((720, 360), Image.BOX)
    a = a.quantize(72, method=Image.Quantize.MAXCOVERAGE, kmeans=2, dither=Image.Dither.NONE).convert("RGB")
    salva((np.asarray(a) * 0.68).astype(np.uint8), dest / "arena.png")
    # il quadrante dell'orologio dell'arena, da solo: decora la torre del terzo segreto
    q = Image.open(ORIG / "fondale-arena.jpg").convert("RGB").crop((1068, 306, 1812, 1056)).resize((124, 125), Image.BOX)
    m = Image.new("L", q.size)
    ImageDraw.Draw(m).ellipse([1, 1, 122, 123], fill=255)
    q = np.dstack([np.asarray(q), np.asarray(m)])
    q[..., 3] = np.where(q[..., 3] > 127, 255, 0)
    salva(tavolozza([q], 32)[0], OUT / "oggetti/quadrante.png")


if __name__ == "__main__":
    nemici()
    terreno()
    oggetti()
    battitore()
    fondali()
