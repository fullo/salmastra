#!/usr/bin/env python3
"""Suoni e musica originali del bioma D (il deserto di vetro), con i mattoni di tools/genera_suoni.py.

  musica_deserto.ogg       brano dei livelli: re dorico, passo ondeggiante, campane come vetro
  musica_formicaleone.ogg  brano dei boss intermedi: fa diesis minore armonico, serrato
  folgore, folgorite, vetro_rotto, locusta, geco, lingua, formicaleone_morso, formicaleone_sabbia (.wav)
    python3 tools/genera_suoni_deserto.py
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
    scoppi = np.repeat(np.random.default_rng(501).random(n(0.22) // 180 + 1), 180)[:n(0.22)]
    E["folgore"] = mescola(rumore(0.22, 502) * (scoppi > 0.45) * decadimento(n(0.22), 0.07),
                           dente(scivola(1500, 190, 0.22), 0.22) * decadimento(n(0.22), 0.06) * 0.6)
    E["folgorite"] = mescola(dente(scivola(90, 720, 0.7), 0.7) * inviluppo(n(0.7), 0.2, 0.3) * 0.5,
                             sum(seno(f, 0.7) * decadimento(n(0.7), 0.3) * v for f, v in ((880, 0.6), (1320, 0.4), (2217, 0.25))))
    schegge = np.zeros(n(0.5))
    caso = np.random.default_rng(503)
    for _ in range(16):
        i, f = int(caso.uniform(0, 0.28) ** 1.4 * SR), caso.uniform(2200, 6200)
        d = seno(f, 0.16) * decadimento(n(0.16), 0.035) * caso.uniform(0.3, 1.0)
        schegge[i:i + len(d)] += d[:len(schegge) - i]
    E["vetro_rotto"] = mescola(schegge, rumore(0.5, 504) * decadimento(n(0.5), 0.03) * 0.8)
    E["locusta"] = np.concatenate([quadra(1900 + 260 * (k % 2), 0.018, 0.35) * inviluppo(n(0.018), 0.003, 0.008) for k in range(14)])
    E["geco"] = np.concatenate([triangolo(scivola(700, 1250, 0.07), 0.07) * inviluppo(n(0.07), 0.005, 0.03) * v for v in (0.7, 0.0, 1.0)])
    E["lingua"] = mescola(seno(scivola(260, 1100, 0.14), 0.14) * inviluppo(n(0.14), 0.005, 0.06),
                          rumore(0.14, 505) * decadimento(n(0.14), 0.03) * 0.4)
    E["formicaleone_morso"] = mescola(passa_basso_fisso(rumore(0.3, 506), 3800) * decadimento(n(0.3), 0.035) * 1.2,
                                      quadra(scivola(320, 70, 0.3), 0.3, 0.4) * decadimento(n(0.3), 0.07) * 0.6)
    E["formicaleone_sabbia"] = passa_basso(rumore(0.55, 507), scivola(700, 3600, 0.55)) * inviluppo(n(0.55), 0.12, 0.3)
    for nome, x in E.items():
        x = normalizza(x, 0.85)
        rms = np.sqrt(np.mean(x ** 2))
        if rms > 0.22:
            x = x * 0.22 / rms
        salva_wav(nome, x * inviluppo(len(x), 0.002, 0.01))
    print("effetti del deserto:", len(E))


def musica():
    b = Brano(104, 16, "D", "dorico", 511)
    giro = [0, 0, 6, 3, 0, 4, 6, 0]
    for i, g in enumerate(giro * 2):
        b.tappeto(i * 4, 4, b.accordo(g, 0), 0.32)
        for k in (0, 0.75, 1.5, 2.5, 3):  # passo ondeggiante, come sulle dune
            b.basso(i * 4 + k, 0.6, b.grado(g + (4 if k == 2.5 else 0), -1), 0.42)
        acc = b.accordo(g, 2)
        for k in range(8):
            b.campana(i * 4 + k * 0.5, 0.5, acc[[0, 1, 2, 1, 0, 2, 1, 2][k]], 0.045 if k % 2 else 0.075)
    b.melodia(2, giro, 1, 0.6, b.guida, 0.15)
    ritmo_batteria(b, 16, "lento")
    b.esporta("deserto")

    b = Brano(146, 16, "F#", "armonico", 521)
    giro = [0, 0, 3, 3, 5, 5, 4, 4]
    for i, g in enumerate(giro * 2):
        for k in range(8):
            b.basso(i * 4 + k * 0.5, 0.35, b.grado(g + (1 if k in (3, 7) else 0), -1), 0.46)
        acc = b.accordo(g, 1)
        for k in range(16):
            b.arpeggio(i * 4 + k * 0.25, 0.25, acc[[2, 1, 0, 1, 2, 0][k % 6]], 0.075)
        b.tappeto(i * 4, 4, b.accordo(g, 0), 0.24)
    b.melodia(2, giro, 1, 0.8, b.guida, 0.15)
    ritmo_batteria(b, 16, "boss")
    b.esporta("formicaleone")


if __name__ == "__main__":
    effetti()
    musica()
