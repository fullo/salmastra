#!/usr/bin/env python3
"""Ritaglia le tavole della Piovra di Ruggine e del Cimitero delle Macchine (assets/e_4_piovra/originali,
approvate da Francesco) in strisce di fotogrammi per Godot, più assets/e_4_piovra/piovra.json.

  python3 tools/ritaglia_piovra.py

Usa le funzioni di ritaglia_talpa.py. La posizione del cuore (il punto debole) è misurata a mano,
fotogramma per fotogramma, su copie delle tavole larghe 1400.
"""
import json
import os
from collections import deque

import numpy as np
from PIL import Image

import ritaglia_talpa as t
from ritaglia_gipeto import componenti

QUI = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(QUI), "assets/e_4_piovra")
ORIG = os.path.join(OUT, "originali")
t.OUT = OUT
SCALA = 0.62  # la Piovra
SCALA_APPESA = 0.8  # nella tavola della fase 3 è disegnata più piccola
SCALA_ATTREZZI = 0.29
K = 2720 / 1400
PASSO = 1400 / 6
# Nella fase 2 le colonne sono più fitte di un sesto di tavola: col passo teorico la cabina scivolava di 50 pixel a giro.
PASSI = {"piovra-fase2": 224.7}
BUIO = (34, 21, 27, 255)  # l'interno della cabina

# tavola -> (bordi delle file, animazioni). Ogni animazione: nome, fps, ciclo, fotogrammi della tavola
# nell'ordine in cui si usano, cuore scoperto (posizione nella tavola) per fotogramma.
TAVOLE = {
    "piovra-fase1": ((0, 205, 403, 595, 788), [
        ("f1_attesa", 6, True, (0, 1, 2, 3, 5), None),
        ("f1_colpo", 9, False, (0, 1, 2, 3, 4, 5), None),
        ("f1_spazzata", 9, False, (0, 1, 2, 3, 4, 5), None),
        ("f1_incastrata", 7, False, (0, 1, 2, 3, 4, 5), [None, None, (590, 685), (822, 686), None, None]),
    ]),
    "piovra-sconfitta": ((0, 205, 403, 595, 788), [
        None,
        ("f1_minaccia", 7, False, (0, 1, 2, 3, 4, 5), None),
        ("f1_stordita", 6, False, (1, 2, 3, 4, 5), [None, (590, 483), (823, 483), (1057, 483), (1290, 483)]),
        None,
    ]),
    "piovra-fase2": ((0, 210, 400, 585, 788), [
        ("f2_passo", 9, True, (0, 2, 3, 4, 5), None),
        ("f2_carica", 12, False, (0, 2, 3, 4, 5), None),
        ("f2_urto", 8, False, (0, 1, 2, 3, 4, 5), [None, None, None, (800, 481), (1028, 485), (1252, 486)]),
        ("f2_esce", 6, False, (0, 1, 2, 3, 4, 5), None),
    ]),
    "piovra-fase3": ((0, 159, 317, 474, 631, 788), [
        ("f3_dondola", 6, True, (0, 1, 2, 3, 4, 5), None),
        ("f3_sputo", 8, False, (0, 1, 4, 5), None),
        ("f3_schiaffo", 9, False, (0, 1, 2, 3, 4, 5), None),
        ("f3_stanca", 6, False, (0, 1, 2, 3, 4, 5), [None, (336, 543), (568, 544), (802, 544), (1035, 544), (1269, 544)]),
        ("f3_sconfitta", 4, False, (0, 1, 2, 3, 4, 5), None),
    ]),
}


def apri(nome):
    return t.senza_verde(Image.open(os.path.join(ORIG, nome + ".jpg")))


def riempi_buchi(img, y1):
    """Il verde chiuso dentro la cabina (finestrini, sbarre, squarci) diventa il buio dell'interno.
    Solo fino alla riga y1: fra i tentacoli e le zampe il vuoto resta vuoto."""
    k = 2
    a = np.array(img)
    vuoto = a[::k, ::k, 3] == 0
    fuori = np.zeros_like(vuoto)
    h, w = vuoto.shape
    q = deque([(0, 0)])
    fuori[0, 0] = True
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and vuoto[ny, nx] and not fuori[ny, nx]:
                fuori[ny, nx] = True
                q.append((ny, nx))
    dentro = np.repeat(np.repeat(vuoto & ~fuori, k, 0), k, 1)[:a.shape[0], :a.shape[1]]
    dentro &= a[..., 3] == 0
    dentro[y1:] = False
    a[dentro] = BUIO
    return Image.fromarray(a, "RGBA")


def cancella(img, riquadri):
    """Toglie i disegni il cui centro cade in un riquadro (misure della copia larga 1400)."""
    for bb in componenti(img, 1):
        cx, cy = (bb[0] + bb[2]) / 2 / K, (bb[1] + bb[3]) / 2 / K
        if any(x0 <= cx < x1 and y0 <= cy < y1 for (x0, y0, x1, y1) in riquadri):
            img.paste((0, 0, 0, 0), bb)


def allunga(nome, man, righe=38, volte=5):
    """La Piovra appesa: le due braccia continuano sopra il bordo della tavola. Si ripete, a specchio,
    il tratto di braccia sopra la testa. Annota quanto è stato aggiunto."""
    f = os.path.join(OUT, "piovra", nome + ".png")
    img = Image.open(f)
    w, h = img.size
    tratto = img.crop((0, 3, w, 3 + righe))
    specchio = tratto.transpose(Image.FLIP_TOP_BOTTOM)
    tela = Image.new("RGBA", (w, h - 3 + righe * volte))
    for i in range(volte):
        # l'ultimo tratto, quello che tocca il disegno, è a specchio
        tela.paste(specchio if (volte - i) % 2 else tratto, (0, i * righe))
    tela.paste(img.crop((0, 3, w, h)), (0, righe * volte))
    tela.save(f)
    man[nome]["frame_h"] = tela.size[1]


def piovra(man):
    for tavola, (bordi, anim) in TAVOLE.items():
        img = apri(tavola)
        if tavola == "piovra-fase3":
            cancella(img, [(930, 230, 1000, 312)])  # il fiotto d'olio è un proiettile
        if tavola == "piovra-fase2":
            # le righe di movimento e i frammenti in volo li fa il gioco
            cancella(img, [(293, 230, 312, 275), (410, 230, 446, 305), (38, 485, 62, 512)])
        passo = PASSI.get(tavola, PASSO)
        x0 = 700 - 3 * passo
        file = [(round(a * K), round(b * K)) for a, b in zip(bordi, bordi[1:])]
        for riga, (voce, celle, (y0, _)) in enumerate(zip(anim, t.in_celle(img, x0 * K, passo * K, 6, file), file)):
            if voce is None:
                continue
            nome, fps, loop, quali, cuore = voce
            if tavola == "piovra-fase2":
                celle = [riempi_buchi(c, round((150 if riga < 3 else 135) * K)) for c in celle]
            base = y0 + max(c.getbbox()[3] for c in celle)
            fot = t.fila(celle)
            sc = SCALA_APPESA if tavola == "piovra-fase3" and nome != "f3_sconfitta" else SCALA
            t.striscia(nome, [fot[i] for i in quali], sc, fps, loop, man, "piovra")
            if cuore:
                man[nome]["cuore"] = [None if g is None else [
                    round((g[0] - x0 - passo * (i + 0.5)) * K * sc, 1), round((g[1] * K - base) * sc, 1)]
                    for i, g in zip(quali, cuore)]
    for nome in ("f3_dondola", "f3_sputo", "f3_schiaffo", "f3_stanca"):
        allunga(nome, man)


def braccia(man):
    """Segmenti e punta del braccio che regge gli attrezzi: si compone nel gioco lungo una curva."""
    img = apri("piovra-braccia")
    for i, (x0, y0, x1, y1) in enumerate(((24, 55, 270, 235), (296, 72, 505, 218), (532, 74, 739, 216),
                                          (766, 92, 956, 196), (982, 102, 1168, 186), (1194, 110, 1366, 178))):
        c = img.crop(tuple(round(v * K) for v in (x0, y0, x1, y1)))
        t.striscia("segmento_%d" % i, [c.crop(c.getbbox())], 0.24, 1, False, man, "braccio")


def attrezzi(man):
    img = apri("piovra-attrezzi")
    # riquadro, presa (dove il braccio si attacca), punta (dove colpisce)
    for nome, bb, presa, punta in (
            ("benna", (25, 45, 280, 246), (272, 118), (85, 236)),
            ("maglio", (302, 58, 566, 226), (556, 122), (352, 220)),
            ("ancora", (878, 50, 1120, 244), (1108, 112), (905, 236)),
            ("gancio", (1142, 84, 1378, 211), (1366, 112), (1150, 160))):
        c = img.crop(tuple(round(v * K) for v in bb))
        t.striscia(nome, [c], SCALA_ATTREZZI, 1, False, man, "attrezzi")
        s = K * SCALA_ATTREZZI
        cx, cy = (bb[0] + bb[2]) / 2, (bb[1] + bb[3]) / 2
        man[nome]["presa"] = [round((presa[0] - cx) * s, 1), round((presa[1] - cy) * s, 1)]
        man[nome]["punta"] = [round((punta[0] - cx) * s, 1), round((punta[1] - cy) * s, 1)]
    # la sega: il disco gira, il manico no. La metà destra del disco, coperta dal manico, è la sinistra
    # girata di mezzo giro.
    cx, cy, r = round(686 * K), round(146 * K), round(92 * K)
    d = np.array(img.crop((cx - r, cy - r, cx + r, cy + r)))
    yy, xx = np.mgrid[0:2 * r, 0:2 * r]
    d[np.hypot(xx - r, yy - r) > r] = 0
    g = d[::-1, ::-1]
    d[:, r:] = g[:, r:]
    t.striscia("sega_disco", [Image.fromarray(d, "RGBA")], SCALA_ATTREZZI, 1, False, man, "attrezzi")
    m = np.array(img.crop((round(662 * K), round(90 * K), round(848 * K), round(184 * K))))
    c = m[..., :3].astype(int)
    yy, xx = np.mgrid[0:m.shape[0], 0:m.shape[1]] / K
    m[(xx < 90) & ((c[..., 0] < c[..., 2] + 14) | (yy < 36) | (yy > 76) | (xx < 10))] = 0
    t.striscia("sega_manico", [Image.fromarray(m, "RGBA")], SCALA_ATTREZZI, 1, False, man, "attrezzi")
    s = K * SCALA_ATTREZZI
    man["sega_manico"]["perno"] = [round((686 - 755) * s, 1), round((146 - 137) * s, 1)]
    man["sega_manico"]["presa"] = [round((838 - 755) * s, 1), round((150 - 137) * s, 1)]
    for nome, bb in (("rotto_0", (28, 298, 235, 490)), ("rotto_1", (300, 312, 548, 480)), ("rotto_2", (616, 300, 785, 490)),
                     ("rotto_3", (882, 296, 1090, 490)), ("cabina", (34, 538, 256, 754)), ("cabina_aperta", (542, 540, 762, 754))):
        c = img.crop(tuple(round(v * K) for v in bb))
        if nome.startswith("cabina"):
            c = riempi_buchi(c, c.size[1])
        t.striscia(nome, [c], 0.42 if nome.startswith("cabina") else SCALA_ATTREZZI, 1, False, man, "attrezzi")
    img = apri("piovra-pezzi")
    for i, bb in enumerate(((893, 566, 1036, 660), (1062, 545, 1210, 684), (1236, 542, 1340, 686))):
        t.striscia("piastra_%d" % i, [img.crop(tuple(round(v * K) for v in bb))], 0.26, 1, False, man, "attrezzi")


def effetti(man):
    img = apri("effetti")
    file = [(38, 150), (165, 306), (334, 464), (488, 616), (644, 776)]
    c = t.in_celle(img, 0, 175 * K, 8, [(round(a * K), round(b * K)) for a, b in file])
    # l'onda è tagliata dritta a destra: si smussa il bordo
    for cel in c[2][1:6]:
        a = np.array(cel)
        bb = cel.getbbox()
        for y in range(bb[1], bb[3]):
            via = int(10 + 14 * abs(np.sin(y / 23.0)) + 40 * max(0.0, 1.0 - (y - bb[1]) / 90.0))
            a[y, max(0, bb[2] - via):] = 0
        cel.paste(Image.fromarray(a, "RGBA"))
    t.striscia("olio", t.fila(c[0][:4]), 0.27, 10, True, man, "effetti")
    t.striscia("schizzo", t.fila(c[0][4:]), 0.3, 12, False, man, "effetti")
    t.striscia("fuoco", t.fila(c[1]), 0.42, 8, False, man, "effetti")
    t.striscia("ondata", t.fila(c[2][:4]), 0.33, 12, False, man, "effetti")
    t.striscia("ondata_fine", t.fila(c[2][5:]), 0.33, 12, False, man, "effetti")
    for i in range(4):
        fot = [f.crop(f.getbbox()) for f in c[3][i * 2:i * 2 + 1]]
        t.striscia("rottame_%d" % i, fot, 0.17, 1, False, man, "effetti")
    t.striscia("ingranaggio_corre", [c[3][2].crop(c[3][2].getbbox())], 0.26, 1, False, man, "effetti")
    t.striscia("urto", t.fila(c[4][:4]), 0.4, 14, False, man, "effetti")
    t.striscia("polvere", t.fila(c[4][4:7]), 0.36, 10, False, man, "effetti")


def draga(man):
    k = 2336 / 1400
    img = apri("draga-pezzi")

    def prendi(nome, riquadri, sc, cartella="draga"):
        t.striscia(nome, [img.crop(tuple(round(v * k) for v in bb)) for bb in riquadri], sc, 1, False, man, cartella)

    prendi("ruota", [(335 - 304, 328 - 304, 335 + 304, 328 + 304)], 200 / (608 * k))
    prendi("ingranaggio", [(805 - 126, 431 - 126, 805 + 126, 431 + 126)], 0.3)
    prendi("ingranaggio_piccolo", [(1025 - 64, 431 - 64, 1025 + 64, 431 + 64)], 0.34)
    prendi("tazza", [(750, 56, 1006, 256)], 0.3)
    prendi("pistone_fuori", [(42, 656, 540, 738)], 0.24)
    prendi("pistone_dentro", [(42, 758, 394, 838)], 0.24)
    prendi("lampada", [(38, 872, 196, 1008), (218, 872, 376, 1008), (398, 872, 556, 1008)], 0.24)
    prendi("vapore", [(1050, 846, 1370, 1026)], 0.3)
    prendi("tubo", [(592, 650, 948, 808)], 0.3)

    img = apri("elementi")
    for nome, bb, sc in (("mucchio_0", (626, 688, 782, 788), 0.34), ("mucchio_1", (808, 655, 1036, 790), 0.34),
                         ("mucchio_2", (1066, 614, 1370, 790), 0.36), ("pompa", (386, 598, 594, 788), 0.36),
                         ("escavatore", (1078, 292, 1360, 476), 0.44), ("serbatoio", (28, 534, 172, 790), 0.36),
                         ("catena", (52, 834, 124, 1020), 0.36), ("cartello", (200, 850, 326, 1030), 0.3)):
        prendi(nome, [bb], sc, "arena")
    # i vetri della lanterna lasciano vedere il verde: spenta grigio prugna, accesa ambra
    bb = tuple(round(v * k) for v in (566, 848, 662, 1030))
    a = np.array(img.crop(bb))
    vetro = np.zeros(a.shape[:2], bool)
    vetro[round(70 * k):round(118 * k), round(52 * k):round(90 * k)] = True
    a[vetro & (a[..., 3] == 0)] = (255, 190, 92, 255)
    larga = np.array([0 if y < 70 * k or y > 118 * k else 1 for y in range(a.shape[0])], bool)
    for y in np.nonzero(larga)[0]:  # fuori dal contorno della lanterna resta vuoto
        piene = np.nonzero((a[y, :, 3] > 0) & ~((a[y, :, 0] == 255) & (a[y, :, 1] == 190) & (a[y, :, 2] == 92)))[0]
        piene = piene[piene > 44 * k]
        if len(piene):
            a[y, piene.max():] = 0
            a[y, round(44 * k):piene.min()] = 0
    t.striscia("lanterna", [Image.fromarray(a, "RGBA")], 0.32, 1, False, man, "arena")
    # terreno: cima e pieno che si ripetono, per lo shader del terreno
    from ritaglia_vipera import sfuma_giunte
    tav = Image.open(os.path.join(ORIG, "elementi.jpg")).convert("RGB")
    lato = 64
    os.makedirs(os.path.join(OUT, "arena"), exist_ok=True)

    def cima(nome, xs, y, alto):
        c = Image.new("RGBA", (lato * len(xs), 42))
        for i, (x0, x1) in enumerate(xs):
            pz = img.crop((round(x0 * k), round(y * k), round(x1 * k), round((y + alto) * k)))
            c.paste(t.riduci(pz, lato, 42), (i * lato, 0))
        return c

    sfuma_giunte(cima("metallo", ((198, 340), (370, 512)), 61, 93), lato).save(os.path.join(OUT, "arena/metallo_cima.png"))
    # il nastro della draga: una maglia che si ripete e scorre
    n = np.array(t.riduci(img.crop((round(1134 * k), round(63 * k), round(1240 * k), round(107 * k))), lato, 26))
    for y in range(24, -1, -1):  # le tacche fra una piastra e l'altra: buio, non vuoto
        for x in range(lato):
            if n[y, x, 3] == 0:
                n[y, x] = (38, 26, 32, 255) if y > 1 else (0, 0, 0, 0)
    n[25, n[25, :, 3] == 0] = (38, 26, 32, 255)
    Image.fromarray(n, "RGBA").save(os.path.join(OUT, "arena/nastro.png"))
    pieno = Image.new("RGB", (lato * 2, lato))
    for i, x in enumerate((702, 859)):
        pz = tav.crop((round(x * k), round(25 * k), round((x + 144) * k), round(168 * k)))
        pieno.paste(pz.resize((lato, lato), Image.BOX), (i * lato, 0))
    sfuma_giunte(pieno, lato).save(os.path.join(OUT, "arena/metallo_pieno.png"))


def main():
    man = {}
    piovra(man)
    braccia(man)
    attrezzi(man)
    effetti(man)
    draga(man)
    f = Image.open(os.path.join(ORIG, "fondale-cimitero.jpg")).convert("RGB").resize((1040, 520), Image.LANCZOS)
    f.save(os.path.join(OUT, "fondale_cimitero.png"))
    with open(os.path.join(OUT, "piovra.json"), "w") as fh:
        json.dump(man, fh, indent=1)
    print(len(man), "voci ->", os.path.join(OUT, "piovra.json"))


if __name__ == "__main__":
    main()
