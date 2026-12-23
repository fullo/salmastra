#!/usr/bin/env python3
"""Suoni originali del livello 3 (La flotta nella tempesta).

Usa gli stessi mattoni di tools/genera_suoni.py (oscillatori, rumore, inviluppi, semi fissi) e scrive
in assets/suoni/:
  raffica.wav, fanale.wav, medusa.wav, vela.wav, manta_grido.wav, manta_battito.wav,
  manta_tuffo.wav, sgretola.wav
    python3 tools/genera_suoni_livello3.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from genera_suoni import (SR, CARTELLA, decadimento, dente, inviluppo, mescola, normalizza,  # noqa: E402
                          passa_basso, passa_basso_fisso, quadra, ritardo, rumore,
                          salva_wav, scivola, seno, t_, triangolo)


def effetti():
    E = {}
    n = int(SR * 1.2)
    E["raffica"] = passa_basso(rumore(1.2, 301), scivola(300, 2400, 1.2, 0.5)) * inviluppo(n, 0.25, 0.6) * 2.6
    E["fanale"] = mescola(
        ritardo(np.concatenate([triangolo(f, 0.12) * decadimento(int(SR * 0.12), 0.08) * 0.5 for f in (784, 988, 1175, 1568)]), 0.09, 0.35, 3),
        passa_basso_fisso(rumore(0.3, 302), 3000) * decadimento(int(SR * 0.3), 0.05) * 0.4)
    E["medusa"] = mescola(
        passa_basso(rumore(0.5, 303), scivola(5000, 300, 0.5)) * decadimento(int(SR * 0.5), 0.12) * 1.6,
        seno(scivola(600, 120, 0.3), 0.3) * decadimento(int(SR * 0.3), 0.08) * 0.6)
    E["vela"] = mescola(
        passa_basso_fisso(rumore(0.35, 304), 2200) * inviluppo(int(SR * 0.35), 0.01, 0.2) * 1.4,
        quadra(scivola(200, 90, 0.2), 0.2, 0.3) * decadimento(int(SR * 0.2), 0.05) * 0.2)
    vib = 1 + 0.12 * np.sin(2 * np.pi * 5 * t_(1.6))
    E["manta_grido"] = mescola(
        passa_basso(dente(scivola(220, 140, 1.6) * vib, 1.6) + 0.6 * triangolo(scivola(330, 200, 1.6) * vib, 1.6), 1400) * inviluppo(int(SR * 1.6), 0.2, 0.6) * 0.8,
        passa_basso(rumore(1.6, 305), 700) * inviluppo(int(SR * 1.6), 0.3, 0.6) * 1.2)
    E["manta_battito"] = mescola(
        seno(scivola(90, 45, 0.45), 0.45) * decadimento(int(SR * 0.45), 0.15) * 1.0,
        passa_basso(rumore(0.45, 306), scivola(1800, 300, 0.45)) * decadimento(int(SR * 0.45), 0.12) * 1.4)
    E["manta_tuffo"] = passa_basso(rumore(0.9, 307), scivola(400, 3500, 0.9, 1.5)) * inviluppo(int(SR * 0.9), 0.5, 0.2) * 2.2
    E["sgretola"] = mescola(*[
        np.concatenate([np.zeros(int(SR * 0.11 * k)), passa_basso_fisso(rumore(0.3, 310 + k), 1200 + 200 * k) * decadimento(int(SR * 0.3), 0.08)])
        for k in range(10)])
    for nome, x in E.items():
        x = normalizza(x, 0.85)
        rms = np.sqrt(np.mean(x ** 2))
        if rms > 0.22:
            x *= 0.22 / rms
        salva_wav(nome, x * inviluppo(len(x), 0.002, 0.01))
    print("effetti del livello 3:", len(E))


if __name__ == "__main__":
    os.makedirs(CARTELLA, exist_ok=True)
    effetti()
