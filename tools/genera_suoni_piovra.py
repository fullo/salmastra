#!/usr/bin/env python3
"""Suoni e musica originali dello stage finale, con gli stessi mattoni di tools/genera_suoni.py.
  python3 tools/genera_suoni_piovra.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from genera_suoni import (SR, Brano, decadimento, dente, inviluppo, mescola, normalizza, passa_basso, passa_basso_fisso,  # noqa: E402
                          quadra, ritmo_batteria, rumore, salva_wav, scivola, seno, t_)


def n(s):
    return int(SR * s)


def metallo(durata, base, tau, seme):
    """Un colpo su una lamiera: parziali non armonici che si spengono a tempi diversi."""
    parti = [seno(base * r, durata) * decadimento(n(durata), tau / (1 + 0.4 * i)) * 0.5 / (1 + 0.5 * i)
             for i, r in enumerate((1.0, 1.47, 2.09, 2.56, 3.39, 4.18))]
    return mescola(*parti, passa_basso_fisso(rumore(0.08, seme), 4000) * decadimento(n(0.08), 0.02))


def effetti():
    E = {}
    # il battito della draga: due tonfi sordi e un soffio, come un cuore di ferro
    colpo = seno(scivola(74, 34, 0.35), 0.35) * decadimento(n(0.35), 0.11)
    E["battito_draga"] = mescola(colpo, np.concatenate([np.zeros(n(0.24)), colpo * 0.7]),
                                 np.concatenate([np.zeros(n(0.3)), passa_basso_fisso(rumore(0.5, 601), 700) * inviluppo(n(0.5), 0.1, 0.35) * 0.35]))
    E["ferraglia_piovra"] = mescola(metallo(0.9, 170, 0.25, 602), np.concatenate([np.zeros(n(0.07)), metallo(0.7, 263, 0.16, 603) * 0.7]),
                             seno(scivola(90, 32, 0.6), 0.6) * decadimento(n(0.6), 0.2))
    E["lamiera"] = metallo(0.3, 420, 0.07, 604)
    E["sega"] = mescola(dente(310 * (1 + 0.05 * np.sin(2 * np.pi * 31 * t_(1.1))), 1.1) * 0.25,
                        (rumore(1.1, 605) - passa_basso_fisso(rumore(1.1, 605), 2600)) * 0.5) * inviluppo(n(1.1), 0.08, 0.4)
    E["catena"] = mescola(*[np.concatenate([np.zeros(n(0.055 * k)), metallo(0.16, 700 + 90 * (k % 3), 0.03, 610 + k) * 0.6]) for k in range(7)])
    E["sfiato"] = passa_basso(rumore(0.8, 620), scivola(6000, 900, 0.8)) * inviluppo(n(0.8), 0.02, 0.6)
    E["pistone"] = mescola(metallo(0.8, 120, 0.3, 621), passa_basso(rumore(0.6, 622), scivola(5000, 600, 0.6)) * inviluppo(n(0.6), 0.01, 0.5) * 0.7,
                           seno(scivola(140, 40, 0.4), 0.4) * decadimento(n(0.4), 0.12) * 1.2)
    E["passo_ferro"] = mescola(metallo(0.25, 210, 0.05, 623), seno(scivola(100, 50, 0.15), 0.15) * decadimento(n(0.15), 0.05))
    E["sputo"] = mescola(seno(scivola(220, 90, 0.3), 0.3) * decadimento(n(0.3), 0.1), passa_basso(rumore(0.3, 624), scivola(1800, 300, 0.3)) * decadimento(n(0.3), 0.09))
    E["fiamma"] = passa_basso(rumore(0.7, 625), scivola(400, 2600, 0.7, 0.4)) * inviluppo(n(0.7), 0.04, 0.5)
    # la voce della Piovra: un gemito basso che esce da una testa di ferro
    vib = 1 + 0.05 * np.sin(2 * np.pi * 5 * t_(1.6))
    voce = passa_basso_fisso(dente(scivola(88, 47, 1.6) * vib, 1.6) + 0.6 * quadra(scivola(131, 72, 1.6) * vib, 1.6, 0.3), 650)
    E["piovra"] = mescola(voce * inviluppo(n(1.6), 0.12, 0.7), metallo(1.5, 95, 0.5, 626) * 0.4)
    for nome, x in E.items():
        x = normalizza(x, 0.85)
        rms = np.sqrt(np.mean(x ** 2))
        if rms > 0.22:
            x = x * 0.22 / rms
        salva_wav(nome, x * inviluppo(len(x), 0.002, 0.02))
    print("effetti:", len(E))


def musica():
    # Ultimo scontro: do diesis frigio, un ostinato da macchina che non si ferma mai
    b = Brano(152, 16, "C#", "frigio", 631)
    giro = [0, 0, 1, 0, 5, 5, 1, 6]
    for i, g in enumerate(giro * 2):
        for k in range(8):
            salto = 12 if k in (3, 6) else (7 if k == 5 else 0)
            b.basso(i * 4 + k * 0.5, 0.4, b.grado(g, -1) + salto, 0.45)
        b.tappeto(i * 4, 4, b.accordo(g, 0), 0.32 if i < 8 else 0.42)
        if i >= 8:
            for k in range(4):
                b.campana(i * 4 + k + 0.5, 0.5, b.accordo(g, 1)[k % 3], 0.05)
    b.melodia(2, giro, 1, 0.8, lambda p, d, m, v: b.guida(p, d, m, v, 0.35), 0.16)
    ritmo_batteria(b, 16, "boss")
    b.esporta("piovra")


if __name__ == "__main__":
    effetti()
    musica()
