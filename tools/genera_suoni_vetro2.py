#!/usr/bin/env python3
"""Suoni e musica originali del livello 2 del deserto di vetro («Il Bosco dei Fulmini»), con gli stessi
mattoni di tools/genera_suoni.py.

  musica_temporale.ogg   brano del livello: re frigio, tamburi lontani e una melodia tesa
  tuono, crepitio, vetro_fuso, aculei, scorpione (.wav)
    python3 tools/genera_suoni_vetro2.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from genera_suoni import (SR, Brano, decadimento, dente, inviluppo, mescola, normalizza, passa_basso,  # noqa: E402
                          passa_basso_fisso, quadra, ritardo, ritmo_batteria, rumore, salva_wav, scivola,
                          seno)


def effetti():
    E = {}
    n = lambda d: int(SR * d)  # noqa: E731
    # schiocco secco e coda che rotola
    E["tuono"] = mescola(rumore(1.3, 501) * decadimento(n(1.3), 0.035) * 1.4,
                         passa_basso(rumore(1.3, 502), scivola(3500, 120, 1.3)) * decadimento(n(1.3), 0.3) * 1.5,
                         seno(scivola(120, 35, 1.3), 1.3) * decadimento(n(1.3), 0.25) * 0.8)
    # scariche brevi e irregolari: il preavviso
    rng = np.random.default_rng(503)
    c = np.zeros(n(0.8))
    for k in range(22):
        i = int(rng.uniform(0, 0.75) ** 0.7 * SR * 0.95)
        d = min(n(0.02), len(c) - i)
        if d > 10:
            c[i:i + d] += quadra(rng.uniform(900, 3200), 0.021, 0.3)[:d] * decadimento(d, 0.005) * (0.4 + 0.6 * i / len(c))
    E["crepitio"] = mescola(c, dente(scivola(90, 180, 0.8), 0.8) * inviluppo(n(0.8), 0.3, 0.2) * 0.12)
    E["vetro_fuso"] = mescola(passa_basso(rumore(0.7, 504), scivola(7000, 700, 0.7)) * decadimento(n(0.7), 0.16),
                              sum(seno(f, 0.7) * inviluppo(n(0.7), 0.12, 0.4) * v for f, v in ((1318, 0.3), (1975, 0.2), (2637, 0.1))))
    E["aculei"] = np.concatenate([rumore(0.05, 505 + k) * decadimento(n(0.05), 0.012) for k in range(3)])
    E["scorpione"] = ritardo(mescola(dente(scivola(520, 140, 0.6), 0.6) * inviluppo(n(0.6), 0.02, 0.35) * 0.6,
                                     passa_basso_fisso(rumore(0.6, 509), 5000) * inviluppo(n(0.6), 0.05, 0.4) * 0.5), 0.08, 0.3, 3)
    for nome, x in E.items():
        x = normalizza(x, 0.85)
        rms = np.sqrt(np.mean(x ** 2))
        if rms > 0.22:
            x = x * 0.22 / rms
        salva_wav(nome, x * inviluppo(len(x), 0.002, 0.01))
    print("effetti del bosco dei fulmini:", len(E))


def musica():
    b = Brano(112, 16, "D", "frigio", 511)
    giro = [0, 0, 1, 0, 5, 5, 1, 0]
    for i, g in enumerate(giro * 2):
        b.tappeto(i * 4, 4, b.accordo(g, -1), 0.34)
        for k in (0, 0.75, 1.5, 2.5, 3):
            b.basso(i * 4 + k, 0.6, b.grado(g, -1), 0.4)
        acc = b.accordo(g, 1)
        if i % 2:
            for k in range(4):
                b.campana(i * 4 + k + 0.5, 0.4, acc[(i + k) % 3], 0.06)
    b.melodia(2, giro, 1, 0.6, b.campana, 0.17)
    ritmo_batteria(b, 16, "lento")
    b.esporta("temporale")


if __name__ == "__main__":
    effetti()
    musica()
