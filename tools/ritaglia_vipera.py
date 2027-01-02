#!/usr/bin/env python3
"""Ritaglia le tavole della Vipera Cornuta e dell'Ultima Duna (assets/d_4_vipera/originali, approvate
da Francesco) in strisce di fotogrammi per Godot, più assets/d_4_vipera/vipera.json.

  python3 tools/ritaglia_vipera.py

Usa le funzioni di ritaglia_talpa.py. La gola accesa (il punto debole) è arancio come metà della
Vipera in muta, quindi la sua posizione è misurata a mano, fotogramma per fotogramma.
"""
import json
import os
import numpy as np
from PIL import Image

import ritaglia_talpa as t
from ritaglia_gipeto import componenti

QUI = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(QUI), "assets/d_4_vipera")
ORIG = os.path.join(OUT, "originali")
t.OUT = OUT
SCALA = 0.55
K = 2720 / 1400  # i riquadri sono misurati su copie larghe 1400

# tavola -> (x0 e passo delle colonne, bordi delle file, animazioni).
# Ogni animazione: nome, fps, ciclo, gola per fotogramma (None: bocca chiusa).
TAVOLE = {
    "vipera-fase1": (38, 221, (0, 200, 394, 585, 788), [
        ("f1_striscia", 9, True, None),
        ("f1_raccolta", 8, False, None),
        ("f1_scatto", 14, False, [(112, 468), (333, 468), (525, 490), (745, 490), (958, 515), (1180, 520)]),
        ("f1_conficcata", 7, False, [(88, 728), (302, 728), (525, 712), (748, 688), (992, 662), (1222, 645)]),
    ]),
    "vipera-fase2": (11, 233.8, (0, 200, 397, 594, 788), [
        ("f2_colonna", 7, True, None),
        ("f2_scaglie", 9, False, None),
        ("f2_soffio", 8, False, [None, (282, 508), (510, 530), (738, 535), None, None]),
        ("f2_caduta", 9, False, [(55, 682), None, None, (745, 730), None, None]),
    ]),
    "vipera-fase3": (21, 228, (0, 225, 390, 590, 788), [
        ("f3_muta", 6, False, None),
        ("f3_striscia", 14, True, None),
        ("f3_sputo", 8, False, [(98, 465), (341, 480), (562, 455), (800, 457), (1035, 470), None]),
        ("f3_statua", 3, False, [(117, 665), None, None, None, None, None]),
    ]),
}


def apri(nome):
    return t.senza_verde(Image.open(os.path.join(ORIG, nome + ".jpg")))


def cancella(img, riquadri):
    """Toglie i disegni il cui centro cade in un riquadro (misure della copia larga 1400)."""
    for bb in componenti(img, 1):
        cx, cy = (bb[0] + bb[2]) / 2 / K, (bb[1] + bb[3]) / 2 / K
        if any(x0 <= cx < x1 and y0 <= cy < y1 for (x0, y0, x1, y1) in riquadri):
            img.paste((0, 0, 0, 0), bb)


def vipera(man):
    for tavola, (x0, passo, bordi, anim) in TAVOLE.items():
        img = apri(tavola)
        if tavola == "vipera-fase3":
            cancella(img, [(490, 455, 536, 492), (700, 455, 770, 495)])  # le gocce sputate sono proiettili
        file = [(round(a * K), round(b * K)) for a, b in zip(bordi, bordi[1:])]
        for (nome, fps, loop, gola), celle, (y0, _) in zip(anim, t.in_celle(img, x0 * K, passo * K, 6, file), file):
            base = y0 + max(c.getbbox()[3] for c in celle)
            t.striscia(nome, t.fila(celle), SCALA, fps, loop, man, "vipera")
            if gola:
                man[nome]["gola"] = [None if g is None else [
                    round((g[0] - x0 - passo * (i + 0.5)) * K * SCALA, 1), round((g[1] * K - base) * SCALA, 1)]
                    for i, g in enumerate(gola)]
    colonna(man)


def colonna(man):
    """La colonna monca, senza la Vipera: nella tavola la si vede solo fra le spire. La cima e la base
    vengono dal primo fotogramma, il tratto coperto ripete il fusto."""
    img = apri("vipera-fase2")
    pezzo = lambda x0, y0, x1, y1: img.crop(tuple(round(v * K) for v in (x0, y0, x1, y1)))
    tela = Image.new("RGBA", (round(62 * K), round(170 * K)))
    fusto = pezzo(110, 48, 147, 80)
    for y in (63, 95, 112):
        tela.paste(fusto, (round(13 * K), round(y * K)), fusto)
    cima = pezzo(110, 16, 147, 80)
    tela.paste(cima, (round(13 * K), 0), cima)
    base = pezzo(97, 158, 159, 186)
    tela.paste(base, (0, round(142 * K)), base)
    t.striscia("colonna_monca", [tela], SCALA, 1, False, man, "arena")


def effetti(man):
    img = apri("effetti")
    file = [(40, 180), (195, 299), (365, 455), (480, 583), (610, 728)]  # sopra le righe nere di terra
    c = t.in_celle(img.copy(), 77 * K, 155.6 * K, 8, [(round(a * K), round(b * K)) for a, b in file])
    # dove il disegno tocca la riga di terra si ritaglia la cella intera, poi si toglie la riga
    for r in (1, 3, 4):
        for i in range(8):
            x0, y0 = 77 + 155.6 * i, file[r][0]
            c[r][i] = img.crop((round(x0 * K), round(y0 * K), round((x0 + 155.6) * K), round(file[r][1] * K)))
    t.striscia("scheggia", t.fila(c[0]), 0.2, 14, True, man, "effetti")
    t.striscia("goccia", t.fila(c[1][:3]), 0.32, 10, True, man, "effetti")
    t.striscia("schizzo", t.fila(c[1][4:]), 0.35, 12, False, man, "effetti")
    t.striscia("pozza", t.fila(c[2]), 0.36, 4, False, man, "effetti")
    t.striscia("ondata", t.fila(c[3][:4]), 0.33, 12, False, man, "effetti")
    t.striscia("ondata_fine", t.fila(c[3][4:]), 0.33, 12, False, man, "effetti")
    t.striscia("folata", t.fila(c[4][:4]), 0.33, 9, False, man, "effetti")
    t.striscia("scaglia", t.fila(c[4][4:5]), 0.24, 1, False, man, "effetti")
    t.striscia("scaglia_rotta", t.fila(c[4][5:]), 0.3, 12, False, man, "effetti")


def sfuma_giunte(img, lato, largo=14):
    """Fra due tessere vicine il taglio netto si vede: vicino a ogni giunta i pixel delle due si
    mescolano a retino (ogni tessera continua, specchiata, dentro l'altra)."""
    a = np.array(img)
    b = a.copy()
    bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
    w = a.shape[1]
    for g in range(0, w, lato):
        for d in range(largo):
            for x, specchio in ((g + d, g - 1 - d), (g - 1 - d, g + d)):
                for y in range(a.shape[0]):
                    if bayer[y % 4, x % 4] < 0.5 - 0.5 * d / largo:
                        b[y, x % w] = a[y, specchio % w]
    return Image.fromarray(b, img.mode)


def elementi(man):
    img = apri("elementi")
    tav = Image.open(os.path.join(ORIG, "elementi.jpg")).convert("RGB")
    k = 2336 / 1400
    pezzi = componenti(img)

    def prendi(nome, riquadri, sc):
        fot = []
        for (x0, y0, x1, y1) in riquadri:
            tela = Image.new("RGBA", (round((x1 - x0) * k), round((y1 - y0) * k)))
            for bb in pezzi:
                if x0 * k <= (bb[0] + bb[2]) / 2 < x1 * k and y0 * k <= (bb[1] + bb[3]) / 2 < y1 * k:
                    pz = img.crop(bb)
                    tela.paste(pz, (round(bb[0] - x0 * k), round(bb[1] - y0 * k)), pz)
            fot.append(tela)
        largo = max(f.size[0] for f in fot)
        uguali = []
        for f in fot:
            g = Image.new("RGBA", (largo, max(h.size[1] for h in fot)))
            g.paste(f, ((largo - f.size[0]) // 2, 0))
            uguali.append(g)
        t.striscia(nome, t.fila(uguali), sc, 1, False, man, "arena")

    prendi("colonna_intera", [(45, 222, 175, 532)], 0.36)
    prendi("colonna_spezzata", [(385, 355, 690, 545)], 0.36)
    prendi("lampione", [(710, 375, 1030, 535)], 0.32)
    prendi("muro", [(40, 578, 354, 850), (381, 578, 687, 850), (713, 578, 1019, 850), (1046, 578, 1360, 850)], 0.42)
    prendi("riparo", [(38, 865, 255, 1012), (270, 880, 502, 1012)], 0.32)
    prendi("pelle", [(528, 900, 748, 1012)], 0.36)
    prendi("macerie_0", [(772, 920, 918, 1012)], 0.3)
    prendi("macerie_1", [(935, 895, 1125, 1012)], 0.3)
    prendi("macerie_2", [(1138, 905, 1362, 1012)], 0.3)
    # terreno: cima e pieno che si ripetono, per lo shader del terreno
    lato = 64
    for nome, xs, y in (("vetro", ((213, 347), (388, 513)), 43), ("sabbia", ((1053, 1187), (1228, 1353)), 47)):
        cima = Image.new("RGBA", (lato * 2, 42))
        for i, (a, b) in enumerate(xs):
            pz = img.crop((round(a * k), round(y * k), round(b * k), round((y + 88) * k)))
            cima.paste(t.riduci(pz, lato, 42), (i * lato, 0))
        cima = sfuma_giunte(cima, lato)
        cima.save(os.path.join(OUT, "arena/%s_cima.png" % nome))
    for nome, xs, ys in (("vetro", ((721, 846), (887, 1012)), (52, 173)), ("sabbia", ((1053, 1187), (1228, 1353)), (75, 150))):
        pieno = Image.new("RGB", (lato * 2, lato))
        for i, (a, b) in enumerate(xs):
            pz = tav.crop((round(a * k), round(ys[0] * k), round(b * k), round(ys[1] * k)))
            pieno.paste(pz.resize((lato, lato), Image.BOX), (i * lato, 0))
        pieno = sfuma_giunte(pieno, lato)
        pieno.save(os.path.join(OUT, "arena/%s_pieno.png" % nome))


def main():
    man = {}
    vipera(man)
    effetti(man)
    elementi(man)
    for nome in ("fondale-duna", "fondale-citta"):
        f = Image.open(os.path.join(ORIG, nome + ".jpg")).convert("RGB").resize((900, 450), Image.LANCZOS)
        f.save(os.path.join(OUT, nome.replace("-", "_") + ".png"))
    with open(os.path.join(OUT, "vipera.json"), "w") as fh:
        json.dump(man, fh, indent=1)
    print(len(man), "voci ->", os.path.join(OUT, "vipera.json"))


if __name__ == "__main__":
    main()
