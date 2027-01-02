"""Prepara la grafica della scena finale (scenes/finale.tscn) dalle tavole 47-67 del bioma E e da alcune
tavole dello stage del boss (assets/e_finale/originali, ricompresse; le intere stanno nella cartella del progetto).

Uso: python3 tools/prepara_finale.py

Uscite in assets/e_finale/:
- quadri/<nome>_prima.png e _dopo.png: le coppie asciutto/acqua, 720x360 (la draga 1040x520)
- quadri/<nome>_corso.png: la mappa che dice allo shader quando l'acqua arriva in ogni punto
  (rosso e blu = distanza dalla sorgente seguendo l'acqua, alto e basso; verde = è acqua)
- quadri/: pozza, germoglio_1..4, titoli
- figure/*.png e figure.json: strisce di Nives, mano, animali, gocce, rivolo, ruota, Piovra
"""
from pathlib import Path
import importlib.util
import json
import numpy as np
from PIL import Image
from scipy import ndimage as nd

RADICE = Path(__file__).resolve().parent.parent
ORIG = RADICE / "assets/e_finale/originali"
OUT = RADICE / "assets/e_finale"

_spec = importlib.util.spec_from_file_location("prepara_grotta", RADICE / "tools/prepara_grotta.py")
pg = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(pg)
pg.ORIG = ORIG
carica, stringi, salva, tavolozza, rimpicciolisci = pg.carica, pg.stringi, pg.salva, pg.tavolozza, pg.rimpicciolisci

INFO = {}


# --- Quadri interi ---------------------------------------------------------------------------------

def quadro(file, misura=(720, 360)):
    return np.asarray(Image.open(ORIG / f"{file}.jpg").convert("RGB").resize(misura, Image.BOX)).copy()


def stessi_colori(quadri, colori=160):
    """Una sola tavolozza per i quadri che si dissolvono l'uno nell'altro."""
    pal = Image.fromarray(np.concatenate(quadri)).quantize(colori, method=Image.Quantize.MAXCOVERAGE, kmeans=1)
    return [np.asarray(Image.fromarray(q).quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB")) for q in quadri]


def verso_ardesia(q, maschera, forza):
    """Sposta l'acqua dal grigio verde al blu ardesia: meno verde, più blu."""
    a = q.astype(float)
    m = maschera * forza
    luce = a.mean(2)
    a[..., 0] += m * (luce * 0.86 - a[..., 0]) * 0.5
    a[..., 1] += m * (luce * 0.98 - a[..., 1])
    a[..., 2] += m * (luce * 1.24 - a[..., 2])
    return np.clip(a, 0, 255).astype(np.uint8)


def pulisci(m, minimo):
    """Chiude i buchi piccoli e toglie le macchie isolate."""
    m = nd.binary_closing(m, iterations=2)
    et, n = nd.label(m, np.ones((3, 3)))
    if n == 0:
        return m
    grandi = np.flatnonzero(nd.sum(m, et, range(1, n + 1)) >= minimo) + 1
    return np.isin(et, grandi)


def corso(m, sorgente):
    """Distanza dalla sorgente (x, y in pixel, oppure "alto") restando dentro l'acqua; 0..1."""
    largo = nd.binary_dilation(m, iterations=2)
    fronte = np.zeros_like(m)
    if sorgente == "alto":
        fronte[:np.nonzero(m.any(1))[0].min() + 3] = True
        fronte &= largo
    else:
        ys, xs = np.nonzero(m)
        k = np.argmin((xs - sorgente[0]) ** 2 + (ys - sorgente[1]) ** 2)
        fronte[ys[k], xs[k]] = True
    d = np.where(fronte, 0.0, np.inf)
    croce, pieno = nd.generate_binary_structure(2, 1), np.ones((3, 3), bool)
    raggiunto, i = fronte, 0
    while True:
        nuovo = nd.binary_dilation(raggiunto, croce if i % 2 else pieno, mask=largo)
        if not (nuovo & ~raggiunto).any():
            break
        i += 1
        d[nuovo & ~raggiunto] = i
        raggiunto = nuovo
    # le pozze staccate si riempiono quando l'acqua passa loro accanto
    vicino = nd.distance_transform_edt(~raggiunto, return_distances=False, return_indices=True)
    d = d[tuple(vicino)]
    d = nd.gaussian_filter(d, 1.2)
    return d / max(d[m].max(), 1)


def dal_largo(forma):
    """Nella salina l'acqua arriva dall'orizzonte e si allarga verso chi guarda, con un bordo irregolare."""
    y, x = np.mgrid[:forma[0], :forma[1]]
    caso = nd.gaussian_filter(np.random.default_rng(3).standard_normal(forma), (4, 16))
    d = (y - CIELO - 184) / 176 * 0.85 + np.abs(x - 360) / 360 * 0.1 + caso / caso.std() * 0.035
    return np.clip(d + 0.03, 0, 1)


def salva_corso(nome, d, m):
    v = (np.clip(d, 0, 1) * 65535).astype(int)
    salva(np.dstack([v >> 8, m * 255, v & 255]).astype(np.uint8), OUT / f"quadri/{nome}_corso.png")


COPPIE = {
    # nome: (asciutto, acqua, sorgente, soglia, macchia minima, spinta verso il blu)
    "bocca": ("bocca-asciutta", "bocca-acqua", (378, 226), 22, 60, 0.0),
    "citta": ("citta-asciutta", "citta-acqua", "alto", 18, 40, 0.0),
    "deserto": ("deserto-asciutto", "deserto-acqua", "alto", 14, 30, 0.0),
    "grotta": ("grotta-asciutta", "grotta-acqua", "alto", 30, 400, 0.7),
    "montagna": ("montagna-asciutta", "montagna-acqua", "alto", 18, 60, 0.0),
}


def quadri():
    for nome, (a, b, sorgente, soglia, minimo, blu) in COPPIE.items():
        prima, dopo = quadro(a), quadro(b)
        m = pulisci(np.abs(prima.astype(int) - dopo).max(2) > soglia, minimo)
        if blu:
            dopo = verso_ardesia(dopo, nd.gaussian_filter(m.astype(float), 1), blu)
        # fuori dall'acqua i due quadri devono essere identici: restano solo le differenze vere
        dopo = np.where(nd.binary_dilation(m, iterations=2)[..., None], dopo, prima)
        prima, dopo = stessi_colori([prima, dopo])
        salva(prima, OUT / f"quadri/{nome}_prima.png")
        salva(dopo, OUT / f"quadri/{nome}_dopo.png")
        salva_corso(nome, corso(m, sorgente), m)
        print(nome, "acqua", round(m.mean() * 100, 1), "%")
    # la salina: tre momenti, e un pezzo di cielo in più in alto per l'inquadratura che sale
    t = stessi_colori([cielo_in_piu(quadro(f"salina-{n}")) for n in ("asciutta", "pozze", "mare")], 200)
    suolo = np.zeros(t[0].shape[:2], bool)
    suolo[CIELO + 184:] = True
    for n, q in zip(("asciutta", "pozze", "mare"), t):
        salva(q, OUT / f"quadri/salina_{n}.png")
    for n, i, soglia in (("pozze", 0, 26), ("mare", 1, 26)):
        m = pulisci((np.abs(t[i].astype(int) - t[i + 1]).max(2) > soglia) & suolo, 60)
        salva_corso(f"salina_{n}", dal_largo(m.shape), m)
    # la draga accesa e ferma, più vicina come nello stage
    a, b = stessi_colori([quadro("fondale-cimitero", (1040, 520)), quadro("fondale-cimitero-fermo", (1040, 520))])
    salva(a, OUT / "quadri/draga_accesa.png")
    salva(b, OUT / "quadri/draga_ferma.png")
    salva(luci(a, b), OUT / "quadri/draga_luci.png")
    salva(stessi_colori([quadro("fondale-cimitero-fermo")])[0], OUT / "quadri/cimitero.png")
    p = quadro("pozza")
    c = p.astype(int)
    acqua = pulisci((c[..., 2] - c[..., 0] > 2) & (np.arange(360)[:, None] > 110), 300)
    p = verso_ardesia(p, nd.gaussian_filter((acqua & (c[..., 1] >= c[..., 2] - 4)).astype(float), 1), 0.8)
    acqua = nd.binary_fill_holes(nd.binary_closing(acqua, iterations=5))
    salva(stessi_colori([p])[0], OUT / "quadri/pozza.png")
    salva_corso("pozza", np.zeros((360, 720)), acqua)
    g = Image.open(ORIG / "germoglio.jpg").convert("RGB")
    W, H = g.width // 2, g.height // 2
    pose = [np.asarray(g.crop((x * W + 10, y * H + 10, (x + 1) * W - 10, (y + 1) * H - 10)).resize((640, 360), Image.BOX))
            for y in (0, 1) for x in (0, 1)]
    for i, q in enumerate(stessi_colori(pose, 128)):
        salva(q, OUT / f"quadri/germoglio_{i + 1}.png")
    t = quadro("fondale-titoli", (1440, 360)).astype(float)
    # il piccolo salto di tono fra i due bordi si spalma su 60 pixel per lato
    salto = nd.gaussian_filter1d(t[:, :4].mean(1) - t[:, -4:].mean(1), 6, axis=0)
    k = np.clip(1 - np.arange(60) / 60, 0, 1)
    t[:, :60] -= salto[:, None] * k[None, :, None] / 2
    t[:, -60:] += salto[:, None] * k[None, ::-1, None] / 2
    salva(stessi_colori([np.clip(t, 0, 255).astype(np.uint8)])[0], OUT / "quadri/titoli.png")


CIELO = 140


def cielo_in_piu(q):
    """Aggiunge CIELO righe sopra il quadro: lo stesso colore che si scurisce salendo, a retino, con le stelle."""
    base = np.median(q[:6], axis=(0, 1)).astype(float)
    alto = base * np.array([0.62, 0.62, 0.76])
    retino = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - 0.5
    y = np.linspace(1, 0, CIELO)[:, None] * 9 + np.tile(retino, (CIELO // 4, 180))
    k = np.clip(np.round(y) / 9, 0, 1)[..., None]
    pezzo = base * (1 - k) + alto * k
    caso = np.random.default_rng(7)
    for _ in range(46):
        sy, sx = int(caso.uniform(0, 1) ** 1.5 * (CIELO - 6)), caso.integers(0, 720)
        pezzo[sy, sx] = pezzo[sy, sx] * 0.4 + np.array([255, 238, 226]) * caso.uniform(0.35, 0.6)
    return np.concatenate([np.clip(pezzo, 0, 255).astype(np.uint8), q])


def luci(a, b):
    """Quando cambia ogni punto della draga: le finestre una per una, poi il nastro che crolla, poi il cielo."""
    diff = a.astype(int) - b
    ordine = np.full(a.shape[:2], 0.98)
    finestre = nd.binary_dilation((diff[..., 0] > 60) & (np.arange(520)[:, None] < 125), iterations=3)
    et, n = nd.label(finestre)
    centri = nd.center_of_mass(finestre, et, range(1, n + 1))
    for i, k in enumerate(np.argsort([c[1] for c in centri])):
        ordine[et == k + 1] = 0.12 + 0.6 * i / max(n - 1, 1)
    nastro = np.zeros_like(finestre)
    nastro[285:430, 590:725] = nd.binary_closing(np.abs(diff).max(2)[285:430, 590:725] > 40, iterations=2)
    ordine[nd.binary_dilation(nastro, iterations=2)] = 0.03
    print("luci", n)
    v = (ordine * 255).astype(np.uint8)
    return np.dstack([v, np.where(ordine < 0.9, 255, 0).astype(np.uint8), np.zeros_like(v)])


# --- Figure ritagliate -----------------------------------------------------------------------------

def striscia(nome, celle, s, colori=40, per_riga=False):
    """Celle tutte uguali, già allineate: si riducono insieme e si affiancano."""
    h, w = celle[0].shape[:2]
    m = (round(w * s), round(h * s))
    pose = tavolozza([rimpicciolisci(c, m) for c in celle], colori)
    salva(np.concatenate(pose, axis=1), OUT / f"figure/{nome}.png")
    INFO[nome] = {"w": m[0], "h": m[1], "n": len(pose)}


def celle(t, y0, y1, cx, passo, n, mezza, k=1 / 0.7, base=True):
    """n celle centrate in cx + i * passo (misure della tavola vista al 70%), con i piedi sul bordo basso."""
    fuori = []
    for i in range(n):
        c = int((cx + passo * i) * k)
        m = int(mezza * k)
        pezzo = np.zeros((int((y1 - y0) * k), 2 * m, 4), np.uint8)
        x0, x1 = max(0, c - m), min(t.shape[1], c + m)
        pezzo[:, x0 - c + m:x1 - c + m] = t[int(y0 * k):int(y0 * k) + pezzo.shape[0], x0:x1]
        fuori.append(pezzo)
    if base:
        fondo = max(np.nonzero(p[..., 3].any(1))[0].max() for p in fuori) + 1
        fuori = [p[:fondo] for p in fuori]
    return fuori


def blob(t, y0, y1, n):
    """Le n figure più grandi della fascia, da sinistra, in celle uguali con la base comune."""
    f = t[y0:y1]
    et, tot = nd.label(nd.binary_dilation(f[..., 3] > 0, iterations=7))
    aree = nd.sum(f[..., 3] > 0, et, range(1, tot + 1))
    scelti = np.argsort(aree)[::-1][:n] + 1
    tagli = []
    for k in scelti:
        g = np.where((et == k)[..., None], f, 0)
        ys, xs = np.nonzero(g[..., 3])
        tagli.append((xs.min(), g[:, xs.min():xs.max() + 1]))
    tagli = [g for _, g in sorted(tagli, key=lambda v: v[0])]
    W = max(g.shape[1] for g in tagli) + 4
    righe = np.nonzero(sum(g[..., 3].any(1).astype(int) for g in tagli))[0]
    fuori = []
    for g in tagli:
        c = np.zeros((righe.max() + 1 - righe.min(), W, 4), np.uint8)
        x = (W - g.shape[1]) // 2
        c[:, x:x + g.shape[1]] = g[righe.min():righe.max() + 1]
        fuori.append(c)
    return fuori


def figure():
    t = carica("nives-tavola.jpg")
    for nome, (y0, y1) in {"stanca": (8, 214), "cammina": (226, 428), "ginocchio": (470, 636), "tocca": (682, 848),
                           "si_alza": (866, 1068)}.items():
        # tutte le righe nella stessa cella, alta quanto la figura in piedi
        c = celle(t, y0, y1, 158 if nome != "stanca" else 165, 317.3, 6, 157)
        H = int(212 / 0.7)
        c = [np.concatenate([np.zeros((H - p.shape[0], p.shape[1], 4), np.uint8), p]) for p in c]
        striscia(f"nives_{nome}", c, 0.235, 36)
    spalle()
    t = carica("mano-tavola.jpg")
    W, H = t.shape[1] // 3, t.shape[0] // 2
    striscia("mano", [t[r * H:(r + 1) * H, c * W + 4:(c + 1) * W - 4] for r in (0, 1) for c in (0, 1, 2)], 0.55, 40)
    t = carica("animali-tavola.jpg")
    k = 2720 / 475
    for nome, y0, y1, s in (("volpe", 24, 66, 0.18), ("volpe_beve", 72, 112, 0.18), ("granchio", 114, 154, 0.105),
                            ("uccello", 162, 206, 0.14), ("falena", 210, 248, 0.09)):
        striscia(nome, blob(t, int(y0 * k), int(y1 * k), 6), s, 24)
    t = carica("acqua-tavola.jpg")
    P = 340
    striscia("goccia", [t[0:308, i * P:(i + 1) * P] for i in range(8)], 0.13, 16)
    striscia("anelli", [t[1310:1500, i * P:(i + 1) * P] for i in range(4)], 0.5, 12)
    striscia("luccichio", [t[1310:1500, i * P:(i + 1) * P] for i in range(4, 8)], 0.16, 6)
    # il rivolo, che viene da destra: testa (terza riga) e corpo che scorre (quarta riga, senza la fascia scura)
    striscia("rivolo_testa", [t[730:882, i * P:(i + 1) * P][:, ::-1] for i in (4, 5)], 0.16, 16)
    corpo = t[930:1060].copy()
    a = corpo[..., :3].astype(int)
    scuro = (a.sum(2) < 260) & (np.arange(130)[:, None] > 80)
    corpo[scuro] = 0
    striscia("rivolo", [corpo[:, ::-1]], 0.16, 16)
    macchina()
    (OUT / "figure/figure.json").write_text(json.dumps(INFO, indent=1))
    print(INFO)


def spalle():
    """Nives di spalle: in piedi (con le due antenne), posa il fucile, si siede; il fucile a terra a parte."""
    t = carica("nives-spalle.jpg")
    k = 1 / 0.7
    v = lambda x: int(x * k)  # noqa: E731
    # antenne mancanti: si copiano da quelle della prima posa della seconda riga
    sin, des = t[v(404):v(470), v(169):v(181)].copy(), t[v(404):v(470), v(230):v(243)].copy()
    for i in range(6):
        riga = t[v(76), v(150 + 297.5 * i):v(262 + 297.5 * i), 3]
        xs = np.nonzero(riga)[0]
        gruppi = np.split(xs, np.flatnonzero(np.diff(xs) > 3) + 1)
        elmo = max(gruppi, key=len)
        c = v(150 + 297.5 * i) + (elmo[0] + elmo[-1]) // 2
        for pezzo, dx in ((sin, -205.5 + 169), (des, -205.5 + 230)):
            x, y = c + v(dx) if dx > 0 else c - v(-dx), v(404 - 350)
            sotto = t[y:y + pezzo.shape[0], x:x + pezzo.shape[1]]
            np.copyto(sotto, pezzo, where=(sotto[..., 3:] == 0) & (pezzo[..., 3:] > 0))
    s = 0.25
    H = int(330 * k)

    def alte(c):
        return [np.concatenate([np.zeros((H - p.shape[0], p.shape[1], 4), np.uint8), p]) for p in c]
    striscia("spalle_piedi", alte(celle(t, 48, 368, 205, 297.5, 6, 146)), s)
    striscia("spalle_posa", alte(celle(t, 398, 726, 205, 297.5, 3, 146)), s)
    striscia("spalle_seduta", alte(celle(t, 770, 1018, 205, 297.5, 6, 146)), s)
    f = t[v(655):v(726), v(1746):v(1846)]
    striscia("fucile", [stringi(f)], s, 16)


def macchina():
    t = carica("draga-pezzi.jpg")
    r = blob(t[:, :1080], 20, 1060, 1)[0]
    # centro vero del disco: quello che rende la ruota più simile a sé stessa girata di mezzo giro
    lato = max(r.shape[:2]) + 40
    q = np.zeros((lato, lato, 4), np.uint8)
    y, x = (lato - r.shape[0]) // 2, (lato - r.shape[1]) // 2
    q[y:y + r.shape[0], x:x + r.shape[1]] = r
    grigio = np.asarray(Image.fromarray(q).convert("RGBa").convert("RGB").resize((lato // 4, lato // 4))).astype(float).mean(2)
    giro = grigio[::-1, ::-1]
    prove = {(dy, dx): np.abs(grigio - np.roll(giro, (dy, dx), (0, 1))).mean() for dy in range(-12, 13) for dx in range(-12, 13)}
    dy, dx = min(prove, key=prove.get)
    q = np.roll(q, (-dy * 2, -dx * 2), (0, 1))
    print("ruota, centro spostato di", dy * 2, dx * 2)
    striscia("ruota", [q], 204 / lato, 40)
    striscia("ruota_lontana", [q], 204 / lato * 720 / 1040, 32)
    t = carica("piovra-fase3.jpg")
    striscia("piovra_lontana", [t[1226:1530, 5 * 453 + 1:]], 0.62 * 720 / 1040, 32)
    striscia("piovra", [t[1226:1530, int(i * 453.3):int(i * 453.3) + 452] for i in range(6)], 0.62, 40)
    t = carica("piovra-braccia.jpg")
    k = 2720 / 955
    f = t[int(365 * k):int(495 * k)]
    striscia("spira", [stringi(f[:, int(735 * k):int(905 * k)])], 0.24, 24)
    striscia("ricciolo", [stringi(f[:, int(45 * k):int(215 * k)])], 0.24, 24)
    f = t[int(40 * k):int(130 * k)]
    striscia("braccio", [stringi(f[:, int(500 * k):int(655 * k)])], 0.17, 24)


if __name__ == "__main__":
    quadri()
    figure()
