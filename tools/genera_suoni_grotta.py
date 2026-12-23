#!/usr/bin/env python3
"""Suoni e musica originali del bioma C (la grotta), con gli stessi mattoni di tools/genera_suoni.py.

  musica_grotta.ogg     brano dei livelli: la dorico, passo d'ascolto, campane che si rispondono
  musica_opilione.ogg   brano dei boss intermedi: mi armonico, bassi a grandi passi
  eco, cristallo, nottola, grillo, opilione_passo, opilione_lancia (.wav)
    python3 tools/genera_suoni_grotta.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from genera_suoni import (SR, Brano, decadimento, dente, inviluppo, mescola, normalizza, passa_basso,  # noqa: E402
                          passa_basso_fisso, quadra, ritardo, ritmo_batteria, rumore, salva_wav, scivola,
                          seno, triangolo)


def effetti():
    E = {}
    n = lambda d: int(SR * d)  # noqa: E731
    E["eco"] = ritardo(mescola(seno(scivola(330, 660, 0.22), 0.22) * inviluppo(n(0.22), 0.01, 0.15),
                               triangolo(scivola(165, 330, 0.22), 0.22) * inviluppo(n(0.22), 0.01, 0.15) * 0.6), 0.09, 0.4, 3)
    E["cristallo"] = sum(seno(f, 1.4) * decadimento(n(1.4), t) * v for f, t, v in
                         ((1046, 0.5, 1.0), (1572, 0.35, 0.5), (2637, 0.2, 0.35), (3951, 0.1, 0.2)))
    E["nottola"] = np.concatenate([quadra(scivola(2400, 3300, 0.05), 0.05, 0.3) * inviluppo(n(0.05), 0.005, 0.03) * v
                                   for v in (0.6, 0.0, 0.9, 0.5)])
    E["grillo"] = np.concatenate([triangolo(3100 + 200 * (k % 2), 0.03) * inviluppo(n(0.03), 0.004, 0.015) for k in range(9)])
    E["opilione_passo"] = mescola(passa_basso_fisso(rumore(0.18, 401), 1800) * decadimento(n(0.18), 0.03),
                                  seno(scivola(210, 90, 0.18), 0.18) * decadimento(n(0.18), 0.05) * 0.7)
    E["opilione_lancia"] = mescola(passa_basso(rumore(0.5, 402), scivola(6000, 400, 0.5)) * decadimento(n(0.5), 0.09) * 1.3,
                                   seno(scivola(160, 45, 0.5), 0.5) * decadimento(n(0.5), 0.14),
                                   seno(2100, 0.5) * decadimento(n(0.5), 0.07) * 0.3)
    for nome, x in E.items():
        x = normalizza(x, 0.85)
        rms = np.sqrt(np.mean(x ** 2))
        if rms > 0.22:
            x = x * 0.22 / rms
        salva_wav(nome, x * inviluppo(len(x), 0.002, 0.01))
    print("effetti della grotta:", len(E))


def musica():
    b = Brano(92, 16, "A", "dorico", 401)
    giro = [0, 0, 3, 3, 6, 6, 4, 0]
    for i, g in enumerate(giro * 2):
        b.tappeto(i * 4, 4, b.accordo(g, -1), 0.4)
        for k in (0, 1.5, 3):
            b.basso(i * 4 + k, 0.9, b.grado(g, -1), 0.42)
        acc = b.accordo(g, 2)
        for k, v in ((0.5, 0.09), (1.25, 0.06), (2.0, 0.035)):  # una goccia e le sue due eco
            b.campana(i * 4 + k, 0.5, acc[i % 3], v)
    b.melodia(2, giro, 1, 0.55, b.campana, 0.17)
    ritmo_batteria(b, 16, "lento")
    b.esporta("grotta")

    b = Brano(138, 16, "E", "armonico", 411)
    giro = [0, 0, 5, 5, 3, 3, 4, 4]
    for i, g in enumerate(giro * 2):
        for k in range(8):  # otto passi, come le otto zampe
            b.basso(i * 4 + k * 0.5, 0.4, b.grado(g + (4 if k % 4 == 3 else 0), -1), 0.45)
        acc = b.accordo(g, 1)
        for k in range(16):
            b.arpeggio(i * 4 + k * 0.25, 0.25, acc[[0, 2, 1, 2][k % 4]], 0.08)
        b.tappeto(i * 4, 4, b.accordo(g, 0), 0.25)
    b.melodia(2, giro, 1, 0.75, b.guida, 0.15)
    ritmo_batteria(b, 16, "boss")
    b.esporta("opilione")


if __name__ == "__main__":
    effetti()
    musica()
