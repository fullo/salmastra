#!/usr/bin/env python3
"""Suoni e musica originali del bioma E (la città riemersa), con i mattoni di tools/genera_suoni.py.

  musica_citta.ogg      brano dei livelli: la minore, passo d'orologio, campane lontane
  musica_battitore.ogg  brano dei boss intermedi: mi minore armonico, martellante
  calamita, calamita_tira, calamita_scoppio, saracinesca, ruota, piccione, carica_molla, bullone, caldaia,
  vapore, ragno, gargolla, ferraglia, campana_ore, onda_campana, martello (.wav)
    python3 tools/genera_suoni_citta.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from genera_suoni import (SR, Brano, decadimento, dente, inviluppo, mescola, normalizza, passa_basso,  # noqa: E402
                          passa_basso_fisso, quadra, ritmo_batteria, rumore, salva_wav, scivola, seno, triangolo)


def effetti():
    E = {}
    n = lambda d: int(SR * d)  # noqa: E731

    def metallo(d, parti, cala):
        return sum(seno(f, d) * decadimento(n(d), cala * k) * v for f, v, k in parti)

    E["calamita"] = mescola(seno(scivola(420, 120, 0.2), 0.2) * decadimento(n(0.2), 0.07), rumore(0.2, 601) * decadimento(n(0.2), 0.02) * 0.6)
    E["calamita_tira"] = triangolo(90 + 45 * np.sin(np.arange(n(0.7)) / SR * 2 * np.pi * 11), 0.7) * inviluppo(n(0.7), 0.15, 0.2)
    E["calamita_scoppio"] = mescola(rumore(0.35, 602) * decadimento(n(0.35), 0.06), metallo(0.35, [(690, 0.5, 1), (1130, 0.4, 0.7), (1870, 0.3, 0.5)], 0.09))
    E["saracinesca"] = mescola(dente(scivola(150, 320, 0.55), 0.55) * inviluppo(n(0.55), 0.1, 0.2) * 0.5,
                               metallo(0.55, [(233, 0.6, 1), (391, 0.5, 0.8), (877, 0.3, 0.5)], 0.2))
    E["ruota"] = mescola(passa_basso_fisso(rumore(0.09, 603), 1400) * decadimento(n(0.09), 0.02), seno(145, 0.09) * decadimento(n(0.09), 0.03))
    E["piccione"] = np.concatenate([passa_basso_fisso(rumore(0.05, 604 + k), 2600) * inviluppo(n(0.05), 0.01, 0.025) for k in range(4)])
    E["carica_molla"] = np.concatenate([quadra(520 + 70 * k, 0.03, 0.3) * decadimento(n(0.03), 0.01) for k in range(8)])
    E["bullone"] = metallo(0.22, [(1450, 0.6, 1), (2290, 0.4, 0.7), (3370, 0.25, 0.5)], 0.05)
    E["caldaia"] = mescola(passa_basso(rumore(0.8, 611), scivola(300, 1500, 0.8)) * inviluppo(n(0.8), 0.6, 0.1),
                           triangolo(scivola(70, 190, 0.8), 0.8) * inviluppo(n(0.8), 0.5, 0.1) * 0.6)
    E["vapore"] = (rumore(0.7, 612) - passa_basso_fisso(rumore(0.7, 612), 1800)) * inviluppo(n(0.7), 0.03, 0.45)
    E["ragno"] = np.concatenate([metallo(0.045, [(1900 + 300 * (k % 2), 0.7, 1)], 0.012) for k in range(6)])
    E["gargolla"] = mescola(passa_basso_fisso(rumore(0.6, 613), 700) * inviluppo(n(0.6), 0.1, 0.3) * 1.4,
                            dente(scivola(60, 105, 0.6), 0.6) * inviluppo(n(0.6), 0.2, 0.25) * 0.5)
    E["ferraglia"] = mescola(rumore(0.4, 614) * decadimento(n(0.4), 0.03) * 0.7,
                             metallo(0.4, [(523, 0.4, 1), (811, 0.4, 0.8), (1373, 0.3, 0.6), (2110, 0.2, 0.4)], 0.11))
    E["campana_ore"] = metallo(2.4, [(98, 0.7, 1.3), (196, 0.6, 1), (233, 0.4, 0.8), (294, 0.35, 0.7), (392, 0.35, 0.5), (529, 0.2, 0.35)], 0.7)
    E["onda_campana"] = seno(scivola(240, 160, 0.6), 0.6) * inviluppo(n(0.6), 0.05, 0.4)
    E["martello"] = mescola(seno(scivola(130, 38, 0.6), 0.6) * decadimento(n(0.6), 0.16) * 1.3, rumore(0.6, 615) * decadimento(n(0.6), 0.05),
                            metallo(0.6, [(311, 0.35, 1), (587, 0.25, 0.7)], 0.14))
    for nome, x in E.items():
        x = normalizza(x, 0.85)
        rms = np.sqrt(np.mean(x ** 2))
        if rms > 0.22:
            x = x * 0.22 / rms
        salva_wav(nome, x * inviluppo(len(x), 0.002, 0.01))
    print("effetti della città:", len(E))


def musica():
    b = Brano(96, 16, "A", "armonico", 621)
    giro = [0, 0, 5, 5, 3, 3, 4, 4]
    for i, g in enumerate(giro * 2):
        b.tappeto(i * 4, 4, b.accordo(g, 0), 0.3)
        for k in (0, 1.5, 2, 3.5):
            b.basso(i * 4 + k, 0.5, b.grado(g + (4 if k == 3.5 else 0), -1), 0.42)
        acc = b.accordo(g, 2)
        for k in range(8):  # tic tac d'orologio: due note che si alternano
            b.arpeggio(i * 4 + k * 0.5, 0.2, acc[0 if k % 2 == 0 else 1], 0.06)
        b.campana(i * 4, 2.0, b.accordo(g, 1)[0], 0.12)
    b.melodia(2, giro, 1, 0.5, b.guida, 0.14)
    ritmo_batteria(b, 16, "lento")
    b.esporta("citta")

    b = Brano(138, 16, "E", "armonico", 631)
    giro = [0, 0, 5, 5, 3, 3, 4, 4]
    for i, g in enumerate(giro * 2):
        for k in range(8):
            b.basso(i * 4 + k * 0.5, 0.35, b.grado(g + (4 if k in (3, 6) else 0), -1), 0.46)
        acc = b.accordo(g, 1)
        for k in range(16):
            b.arpeggio(i * 4 + k * 0.25, 0.25, acc[[0, 2, 1, 2][k % 4]], 0.07)
        b.campana(i * 4, 1.5, b.accordo(g, 1)[0], 0.13)  # ogni battuta un rintocco
        b.tappeto(i * 4, 4, b.accordo(g, 0), 0.24)
    b.melodia(2, giro, 1, 0.8, b.guida, 0.15)
    ritmo_batteria(b, 16, "boss")
    b.esporta("battitore")


if __name__ == "__main__":
    effetti()
    musica()
