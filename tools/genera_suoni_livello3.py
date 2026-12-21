#!/usr/bin/env python3
"""Suoni e musica originali del livello 3 (La flotta nella tempesta).

Usa gli stessi mattoni di tools/genera_suoni.py (oscillatori, rumore, inviluppi, semi fissi) e scrive
in assets/suoni/:
  musica_tempesta.ogg   brano del livello: si bemolle frigio, incalzante, con raffiche nel ritmo
  musica_manta.ogg      brano della Manta della tempesta
  raffica.wav, fanale.wav, medusa.wav, vela.wav, manta_grido.wav, manta_battito.wav,
  manta_tuffo.wav, sgretola.wav
    python3 tools/genera_suoni_livello3.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from genera_suoni import (SR, CARTELLA, Brano, decadimento, dente, inviluppo, mescola, normalizza,  # noqa: E402
                          passa_basso, passa_basso_fisso, quadra, ritardo, ritmo_batteria, rumore,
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


def raffiche(b, battute, seme):
    """Folate di rumore filtrato che entrano nel ritmo ogni due battute."""
    for bt in range(1, battute, 2):
        d = 2 * b.battito
        x = passa_basso(rumore(d, seme + bt), scivola(200, 1600, d, 0.6)) * inviluppo(int(SR * d), d * 0.6, d * 0.3)
        b.metti(bt * 4 + 2, x, 0.18)


def musica():
    # La flotta nella tempesta: si bemolle frigio, 136 bpm, basso ostinato e arpeggi che si rincorrono
    b = Brano(136, 16, "Bb", "frigio", 81)
    giro = [0, 0, 1, 1, 6, 6, 5, 4]
    for i, g in enumerate(giro * 2):
        acc = b.accordo(g, 1)
        for k in range(8):
            b.basso(i * 4 + k * 0.5, 0.45, b.grado(g, -1) + (12 if k in (2, 5) else 0), 0.42)
        for k in range(12):
            b.arpeggio(i * 4 + k / 3.0, 1 / 3.0, acc[k % 3] + (12 if k >= 6 else 0), 0.07)
        b.tappeto(i * 4, 4, b.accordo(g, 0), 0.22)
    b.melodia(2, giro, 1, 0.7, b.guida, 0.17)
    ritmo_batteria(b, 16, "corsa")
    raffiche(b, 16, 400)
    b.esporta("tempesta")

    # La Manta della tempesta: sol minore armonico, terzine pesanti
    b = Brano(150, 16, "G", "armonico", 91)
    giro = [0, 0, 5, 5, 1, 1, 4, 4]
    for i, g in enumerate(giro * 2):
        for k in range(12):
            b.basso(i * 4 + k / 3.0, 0.3, b.grado(g, -1) + (12 if k % 3 == 2 else 0), 0.42)
        b.tappeto(i * 4, 4, b.accordo(g, 0), 0.3)
        if i % 4 == 3:
            for k in range(6):
                b.campana(i * 4 + 2 + k / 3.0, 0.4, b.grado(g + k, 2), 0.06)
    b.melodia(2, giro, 1, 0.8, lambda p, d, m, v: b.guida(p, d, m, v, 0.5), 0.15)
    ritmo_batteria(b, 16, "boss")
    raffiche(b, 16, 500)
    b.esporta("manta")


if __name__ == "__main__":
    os.makedirs(CARTELLA, exist_ok=True)
    effetti()
    musica()
