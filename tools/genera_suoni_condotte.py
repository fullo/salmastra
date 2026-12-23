#!/usr/bin/env python3
"""Suoni e musica originali del livello 2 della città riemersa («Le Condotte»), con gli stessi mattoni di
tools/genera_suoni.py.

  musica_condotte.ogg   brano del livello: sol minore, passo da macchina lenta, gocce di campana
  musica_siluro.ogg     brano del boss: do frigio, serrato
  vapore_tubi, vapore_avviso, tubo_entra, tubo_spara, valvola, paratoia, siluro, risucchio, rutto (.wav)
    python3 tools/genera_suoni_condotte.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from genera_suoni import (Brano, SR, decadimento, dente, inviluppo, mescola, normalizza, passa_basso,  # noqa: E402
                          passa_basso_fisso, quadra, ritardo, ritmo_batteria, rumore, salva_wav, scivola,
                          seno, triangolo)


def effetti():
    E = {}
    n = lambda d: int(SR * d)  # noqa: E731
    E["vapore_tubi"] = passa_basso(rumore(1.1, 601), scivola(8000, 2500, 1.1)) * inviluppo(n(1.1), 0.04, 0.7)
    E["vapore_avviso"] = mescola(rumore(0.7, 602) * (0.4 + 0.6 * (quadra(23, 0.7) > 0)) * inviluppo(n(0.7), 0.4, 0.05) * 0.5,
                                 triangolo(scivola(180, 330, 0.7), 0.7) * inviluppo(n(0.7), 0.4, 0.05) * 0.4)
    E["tubo_entra"] = ritardo(mescola(seno(scivola(420, 90, 0.35), 0.35) * inviluppo(n(0.35), 0.01, 0.2),
                                      passa_basso_fisso(rumore(0.35, 603), 1500) * decadimento(n(0.35), 0.1)), 0.05, 0.4, 4)
    E["tubo_spara"] = mescola(seno(scivola(170, 45, 0.45), 0.45) * decadimento(n(0.45), 0.12) * 1.3,
                              passa_basso(rumore(0.45, 604), scivola(6000, 500, 0.45)) * decadimento(n(0.45), 0.09))
    E["valvola"] = mescola(quadra(scivola(520, 380, 0.09), 0.09, 0.3) * decadimento(n(0.09), 0.025) * 0.5,
                           rumore(0.09, 605) * decadimento(n(0.09), 0.012))
    denti = np.concatenate([rumore(0.06, 610 + k) * decadimento(n(0.06), 0.014) for k in range(7)])
    E["paratoia"] = mescola(denti, dente(scivola(70, 120, len(denti) / SR), len(denti) / SR)[:len(denti)] * 0.35)
    E["siluro"] = ritardo(mescola(dente(scivola(150, 62, 0.9), 0.9) * inviluppo(n(0.9), 0.08, 0.5) * 0.7,
                                  passa_basso_fisso(rumore(0.9, 606), 900) * inviluppo(n(0.9), 0.1, 0.5) * 0.7), 0.11, 0.35, 3)
    E["risucchio"] = mescola(passa_basso(rumore(2.2, 607), scivola(500, 4200, 2.2)) * inviluppo(n(2.2), 0.5, 0.25),
                             seno(scivola(70, 210, 2.2), 2.2) * inviluppo(n(2.2), 0.6, 0.25) * 0.35)
    ruvido = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 27 * np.arange(n(0.6)) / SR))
    E["rutto"] = mescola(dente(scivola(120, 70, 0.6), 0.6) * ruvido * inviluppo(n(0.6), 0.02, 0.3) * 0.8,
                         passa_basso_fisso(rumore(0.6, 608), 1800) * inviluppo(n(0.6), 0.02, 0.4) * 0.4)
    for nome, x in E.items():
        x = normalizza(x, 0.85)
        rms = np.sqrt(np.mean(x ** 2))
        if rms > 0.22:
            x = x * 0.22 / rms
        salva_wav(nome, x * inviluppo(len(x), 0.002, 0.01))
    print("effetti delle condotte:", len(E))


def musica():
    b = Brano(96, 16, "G", "minore", 611)
    giro = [0, 0, 5, 5, 3, 3, 6, 4]
    for i, g in enumerate(giro * 2):
        b.tappeto(i * 4, 4, b.accordo(g, -1), 0.34)
        for k in (0, 1, 2, 2.75, 3.25):  # il passo di una pompa: tre colpi e un doppio
            b.basso(i * 4 + k, 0.5, b.grado(g, -1), 0.42)
        acc = b.accordo(g, 2)
        for k, a in ((0.5, 0), (1.75, 2), (3.5, 1)):
            b.campana(i * 4 + k, 0.4, acc[a], 0.055)
    b.melodia(2, giro, 1, 0.5, b.guida, 0.14)
    ritmo_batteria(b, 16, "lento")
    b.esporta("condotte")

    b = Brano(140, 16, "C", "frigio", 621)
    giro = [0, 0, 1, 1, 0, 0, 6, 1]
    for i, g in enumerate(giro * 2):
        for k in range(8):
            b.basso(i * 4 + k * 0.5, 0.35, b.grado(g, -1 if k % 4 else -2), 0.46)
        acc = b.accordo(g, 1)
        for k in range(8):
            b.arpeggio(i * 4 + k * 0.5 + 0.25, 0.25, acc[(k * 2) % 3], 0.085)
        b.tappeto(i * 4, 4, b.accordo(g, 0), 0.24)
    b.melodia(2, giro, 1, 0.75, b.guida, 0.16)
    ritmo_batteria(b, 16, "boss")
    b.esporta("siluro")


if __name__ == "__main__":
    effetti()
    musica()
