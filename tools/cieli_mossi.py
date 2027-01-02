"""Separa le nuvole dai cieli già pronti, così nel gioco possono scorrere piano (shaders/nuvole.gdshader).

Uso: python3 tools/cieli_mossi.py. Poi: godot --headless --path . --import
Non cambia i cieli di partenza. Accanto a <cielo>.png scrive:
- <cielo>_sgombro.png: lo stesso cielo senza nuvole, coi colori (e la retinatura) della riga in cui stavano
- <cielo>_nuvole.png: solo le nuvole
- <cielo>_davanti.png: bianco dove le nuvole non devono passare (edifici, tralicci, terra, sole e luna)
"""
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

RADICE = Path(__file__).resolve().parent.parent / "assets"

# file, riga da cui comincia la terra, riga fin dove si staccano le nuvole (sotto restano dipinte), dischi fermi (x, y, raggio), scarto minimo dal cielo, modo
#   "nuvole": si staccano dal cielo; "coltre": tutto il cielo è nuvole e scorre intero; "stelle": palpitano ferme
CIELI = [
    ("b_1_montagna/fondali/cielo", 360, 300, [(312, 122, 40)], 20, "nuvole"),
    ("b_2_monte/fondali/cielo", 350, 238, [], 11, "nuvole"),
    ("b_3_cresta/fondali/cielo", 360, 300, [], 11, "nuvole"),
    ("e_1_citta/fondali/cielo", 285, 128, [(861, 235, 100)], 11, "nuvole"),
    ("d_3_cattedrale/fondali/tramonto", 262, 172, [], 13, "nuvole"),
    ("d_1_deserto/fondali/cielo", 262, 262, [(682, 136, 42)], 0, "coltre"),
    ("d_2_fulmini/fondali/tempesta", 205, 205, [], 0, "coltre"),
    ("e_3_cantiere/fondali/notte", 130, 130, [], 16, "stelle"),
]
SCURI = {"e_1_citta/fondali/cielo": 16, "b_2_monte/fondali/cielo": 30, "d_3_cattedrale/fondali/tramonto": 22}
# soli col loro alone (x, y, raggio dell'alone): le nuvole ci passano davanti, come nella tavola
SOLI = {"b_2_monte/fondali/cielo": (338, 273, 84), "b_3_cresta/fondali/cielo": (256, 274, 84)}
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 + 1 / 32


def retina(a):
    """Sfumatura a pixel pieni, con la stessa retinatura dei fondali."""
    h, w = a.shape
    return a > np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]


def dietro(a, peso, su=0.9):
    """Il cielo dietro le nuvole: media dei pixel liberi vicini, soprattutto sulla stessa riga, separata per le sedici
    posizioni della retinatura (così la retinatura resta)."""
    esito = np.zeros_like(a)
    for r in range(4):
        for k in range(4):
            p = peso[r::4, k::4].astype(float)
            stretta = lambda v: nd.gaussian_filter(v, (su, 22), mode=("nearest", "wrap"))
            larga = lambda v: nd.gaussian_filter(v, (su * 2, 90), mode=("nearest", "wrap"))
            den = stretta(p) + 0.02 * larga(p) + 1e-9
            for c in range(3):
                v = a[r::4, k::4, c] * p
                esito[r::4, k::4, c] = (stretta(v) + 0.02 * larga(v)) / den
    return esito


def alone(a, fondo, sole, xx, yy):
    """Aggiunge al cielo il sole e il suo alone: a ogni distanza dal centro, il colore mediano di quell'anello."""
    x, y, r = sole
    d = np.hypot(xx - x, yy - y).astype(int)
    for q in range(r):
        anello = d == q
        fondo[anello] += np.median((a - fondo)[anello], axis=0) * min(1.0, (r - q) / 10.0)
    return fondo


def prepara(nome, terra, fino, dischi, scarto, modo):
    a = np.asarray(Image.open(RADICE / f"{nome}.png").convert("RGB")).astype(float)
    h, w, _ = a.shape
    yy, xx = np.mgrid[:h, :w]
    fermo = np.zeros((h, w))
    for x, y, r in dischi:
        d = np.hypot(xx - x, yy - y)
        fermo = np.maximum(fermo, np.clip((r * 1.25 - d) / (r * 0.25), 0, 1))
    davanti = yy >= terra
    if modo == "coltre":
        nuvole = a.copy()
        for x, y, r in dischi:  # nella coltre che scorre il disco non c'è: al suo posto il cielo accanto
            R = int(r * 1.3)
            nuvole[y - R:y + R, x - R:x + R] = a[y - R:y + R, x + R + 8:x + 3 * R + 8]
        alfa = np.clip((terra - yy) / 60.0, 0, 1)
        fuori = np.dstack([nuvole, retina(alfa) * 255.0])
        sgombro = a
    else:
        cielo = ~davanti & (fermo == 0)
        # edifici e tralicci: più scuri del cielo della loro riga e attaccati alla terra
        luce = a.mean(-1)
        riga = nd.gaussian_filter1d(np.percentile(luce, 75, axis=1), 3)[:, None]
        scuri = nd.binary_closing(luce < riga - SCURI.get(nome, 999), np.ones((3, 3))) | davanti
        lab, _ = nd.label(scuri)
        sotto = np.unique(lab[terra - 1:min(terra + 1, h)])
        davanti = davanti | nd.binary_dilation(np.isin(lab, sotto[sotto > 0]) & (scuri), iterations=2)
        cielo &= ~davanti
        sole = SOLI.get(nome)
        if sole:
            cielo &= np.hypot(xx - sole[0], yy - sole[1]) > sole[2]
        su = 0.01 if nome == "b_1_montagna/fondali/cielo" else 0.9  # lì la retinatura cambia da una riga all'altra
        fondo = dietro(a, cielo, su)
        for _ in range(4):
            diverso = np.abs(a - fondo).max(-1)
            fondo = dietro(a, cielo & (diverso < scarto * (1.0 if modo != "stelle" else 0.8)), su)
        if sole:
            fondo = alone(a, fondo, sole, xx, yy)
        delta = a - fondo
        morbido = np.abs(np.dstack([nd.uniform_filter(delta[..., c], 5, mode="wrap") for c in range(3)])).max(-1)
        if modo == "stelle":
            m = (a.mean(-1) - fondo.mean(-1) > scarto) & (yy < terra)
            davanti = yy >= terra
        else:
            m = (morbido > scarto * 0.55) & (np.abs(delta).max(-1) > scarto * 0.35)
            m = nd.binary_closing(m, np.ones((3, 5)))
            lab, n = nd.label(m)
            if n:
                m &= nd.sum(m, lab, range(n + 1))[lab] > 60
            m &= ~davanti & (fermo == 0) & (yy < fino)
            if sole:  # il disco del sole non è una nuvola
                m &= np.hypot(xx - sole[0], yy - sole[1]) > sole[2] * 0.62
        fuori = np.dstack([a, m * 255.0])
        sgombro = np.where(m[..., None], fondo, a)
    maschera = davanti | retina(fermo)
    base = RADICE / nome
    Image.fromarray(sgombro.clip(0, 255).astype(np.uint8)).save(f"{base}_sgombro.png", optimize=True)
    fuori[fuori[..., 3] == 0] = 0
    Image.fromarray(fuori.clip(0, 255).astype(np.uint8)).save(f"{base}_nuvole.png", optimize=True)
    Image.fromarray((maschera * 255).astype(np.uint8)).save(f"{base}_davanti.png", optimize=True)


if __name__ == "__main__":
    with ProcessPoolExecutor() as gruppo:
        list(gruppo.map(prepara, *zip(*CIELI)))
