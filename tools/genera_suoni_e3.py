#!/usr/bin/env python3
"""Suoni e musica originali del livello 3 della città riemersa («Il Cantiere»), con gli stessi mattoni di
tools/genera_suoni.py.

  musica_cantiere.ogg   brano del livello: do dorico, un passo di macchina e martelli lontani
  musica_gru.ogg        brano della Gru: fa diesis armonico, incalzante
  magnete, catena, gru (.wav)
    python3 tools/genera_suoni_e3.py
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
    # un ronzio che sale e lo schiocco della sfera che si attacca
    E["magnete"] = mescola(quadra(scivola(70, 190, 0.45), 0.45, 0.4) * inviluppo(n(0.45), 0.15, 0.1) * 0.4,
                           np.concatenate([np.zeros(n(0.3)), seno(720, 0.25) * decadimento(n(0.25), 0.05) + rumore(0.25, 601) * decadimento(n(0.25), 0.012)]))
    # anelli che battono uno dopo l'altro
    rng = np.random.default_rng(602)
    c = np.zeros(n(0.6))
    for k in range(13):
        i = int(k * 0.043 * SR)
        d = min(n(0.07), len(c) - i)
        f = rng.uniform(1500, 2900)
        c[i:i + d] += (seno(f, 0.071)[:d] + seno(f * 1.51, 0.071)[:d] * 0.5) * decadimento(d, 0.014) * rng.uniform(0.5, 1.0)
    E["catena_gru"] = c
    # il grido della gru: uccello e sirena insieme
    E["gru"] = ritardo(mescola(dente(scivola(310, 640, 0.75), 0.75) * inviluppo(n(0.75), 0.05, 0.3) * 0.5,
                               quadra(scivola(622, 1270, 0.75), 0.75, 0.3) * inviluppo(n(0.75), 0.08, 0.35) * 0.25,
                               passa_basso(rumore(0.75, 603), scivola(5000, 900, 0.75)) * inviluppo(n(0.75), 0.02, 0.4) * 0.3), 0.11, 0.35, 3)
    for nome, x in E.items():
        x = normalizza(passa_basso_fisso(x, 9000), 0.85)
        rms = np.sqrt(np.mean(x ** 2))
        if rms > 0.22:
            x = x * 0.22 / rms
        salva_wav(nome, x * inviluppo(len(x), 0.002, 0.01))
    print("effetti del cantiere:", len(E))


def musica():
    b = Brano(104, 16, "C", "dorico", 611)
    giro = [0, 0, 3, 0, 6, 6, 4, 0]
    for i, g in enumerate(giro * 2):
        b.tappeto(i * 4, 4, b.accordo(g, -1), 0.32)
        for k, v in ((0, 0.46), (1, 0.3), (1.5, 0.36), (2, 0.42), (3, 0.3), (3.5, 0.36)):  # il passo della macchina
            b.basso(i * 4 + k, 0.4, b.grado(g, -1), v)
        acc = b.accordo(g, 2)
        for k in ((1, 3) if i % 2 else (1, 2.5, 3)):  # martelli
            b.campana(i * 4 + k, 0.2, acc[(i + int(k)) % 3], 0.08)
    b.melodia(2, giro, 1, 0.6, b.campana, 0.16)
    ritmo_batteria(b, 16, "lento")
    b.esporta("cantiere")

    b = Brano(146, 16, "F#", "armonico", 621)
    giro = [0, 0, 5, 4, 0, 0, 3, 4]
    for i, g in enumerate(giro * 2):
        b.tappeto(i * 4, 4, b.accordo(g, -1), 0.3)
        for k in (0, 0.5, 1.5, 2, 2.5, 3.5):
            b.basso(i * 4 + k, 0.4, b.grado(g, -1), 0.45)
        if i % 2:
            acc = b.accordo(g, 1)
            for k in range(8):
                b.campana(i * 4 + k * 0.5, 0.25, acc[k % 3], 0.06)
    b.melodia(2, giro, 1, 0.75, b.campana, 0.18)
    ritmo_batteria(b, 16, "corsa")
    b.esporta("gru")


if __name__ == "__main__":
    effetti()
    musica()
