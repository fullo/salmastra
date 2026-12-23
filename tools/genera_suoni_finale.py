#!/usr/bin/env python3
"""Suoni e musica originali della scena finale, con i mattoni di tools/genera_suoni.py.

  musica_finale.ogg  accompagna il viaggio dell'acqua (67 s, non si ripete): gli stessi accordi del titolo,
                     che lì sono in re dorico, qui passano in re maggiore
  musica_coda.ogg    titoli di coda, in ciclo
  draga_battito, draga_strappo, draga_schianto, finestra, goccia, mano_acqua, rivolo_continuo (.wav)
    python3 tools/genera_suoni_finale.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from genera_suoni import (SR, Brano, decadimento, inviluppo, mescola, normalizza, passa_basso,  # noqa: E402
                          passa_basso_fisso, quadra, ritardo, ritmo_batteria, rumore, salva_wav, scivola, seno)


def effetti():
    E = {}
    n = lambda d: int(SR * d)  # noqa: E731
    E["draga_battito"] = mescola(seno(scivola(74, 34, 0.6), 0.6) * decadimento(n(0.6), 0.17),
                                 passa_basso_fisso(rumore(0.5, 701), 420) * decadimento(n(0.5), 0.09) * 1.8)
    E["draga_strappo"] = mescola(
        sum(seno(scivola(f, f * 0.8, 0.8), 0.8) * v for f, v in ((310, 0.5), (437, 0.35), (689, 0.2)))
        * (0.6 + 0.4 * np.sign(seno(27, 0.8))) * inviluppo(n(0.8), 0.03, 0.5),
        passa_basso_fisso(rumore(0.7, 702), 2600) * decadimento(n(0.7), 0.14))
    E["draga_schianto"] = mescola(
        seno(scivola(62, 24, 1.8), 1.8) * decadimento(n(1.8), 0.5) * 1.3,
        passa_basso(rumore(1.8, 703), scivola(3200, 160, 1.8)) * decadimento(n(1.8), 0.42) * 1.8,
        sum(seno(f, 1.8) * decadimento(n(1.8), 0.5) * v for f, v in ((147, 0.4), (233, 0.3), (391, 0.16))))
    E["finestra"] = mescola(quadra(scivola(900, 160, 0.05), 0.05, 0.3) * decadimento(n(0.05), 0.012),
                            seno(scivola(190, 60, 0.35), 0.35) * decadimento(n(0.35), 0.09) * 0.7)
    d = 0.16
    E["goccia"] = ritardo(seno(scivola(620, 1500, d, 1.8), d) * decadimento(n(d), 0.04), 0.13, 0.38, 6)
    bolle = np.zeros(n(1.0))
    caso = np.random.default_rng(704)
    for _ in range(16):
        i, f = int(caso.uniform(0, 0.7) * SR), caso.uniform(420, 1100)
        b = seno(scivola(f, f * 1.8, 0.09), 0.09) * decadimento(n(0.09), 0.025) * caso.uniform(0.3, 0.9)
        bolle[i:i + len(b)] += b[:len(bolle) - i]
    E["mano_acqua"] = mescola(bolle, passa_basso_fisso(rumore(1.0, 705), 1500) * inviluppo(n(1.0), 0.08, 0.8) * 0.7)
    # rivolo in ciclo: fruscio e bollicine; la coda rientra all'inizio
    d, coda = 5.0, 0.5
    r = passa_basso_fisso(rumore(d + coda, 706), 1900) * 0.5
    for _ in range(190):
        i, f = int(caso.uniform(0, d) * SR), caso.uniform(380, 1300)
        b = seno(scivola(f, f * 1.6, 0.07), 0.07) * decadimento(n(0.07), 0.02) * caso.uniform(0.05, 0.3)
        r[i:i + len(b)] += b
    k = np.linspace(0, 1, n(coda))
    r[:n(coda)] = r[:n(coda)] * np.sqrt(k) + r[n(d):n(d) + n(coda)] * np.sqrt(1 - k)
    for nome, x in E.items():
        x = normalizza(x, 0.85)
        salva_wav(nome, x * inviluppo(len(x), 0.002, 0.02))
    salva_wav("rivolo_continuo", normalizza(r[:n(d)], 0.45))
    print("effetti del finale:", len(E) + 1)


def canta(b, inizio, frase, strumento, vol, ottava=1):
    """Una frase scritta a mano: (grado o None, durata in battiti)."""
    p = inizio
    for g, dur in frase:
        if g is not None:
            strumento(p, dur * 0.96, b.grado(g, ottava), vol)
        p += dur


# il tema: sale piano, come l'acqua
TEMA = [(0, 2), (1, 1), (2, 1), (4, 3), (2, 1), (5, 2), (4, 1), (2, 1), (1, 3), (None, 1),
        (3, 2), (4, 1), (5, 1), (7, 3), (5, 1), (4, 2), (6, 1), (8, 1), (7, 4)]


def musica():
    # 20 battute a 72 = 66,7 s: 7 di viaggio (città, deserto, grotta, montagna), 7 di Salina, poi si posa
    b = Brano(72, 22, "D", "maggiore", 711)
    giro = [0, 0, 5, 5, 3, 3, 4, 4]
    for i in range(20):
        g = giro[i % 8] if i < 16 else [3, 4, 0, 0][i - 16]
        forza = min(1.0, 0.45 + i * 0.05) if i < 14 else 0.75
        ultimo = i == 19
        b.tappeto(i * 4, 5.5 if ultimo else 4.2, b.accordo(g, 0), 0.42 * forza)
        if i >= 2:
            b.basso(i * 4, 4 if ultimo else 3, b.grado(g, -1), 0.4 * forza)
            if i >= 7 and not ultimo:
                b.basso(i * 4 + 3, 0.9, b.grado(g + 4, -1), 0.3 * forza)
        if not ultimo:
            acc = b.accordo(g, 1)
            for k in range(8):  # gocce, che diventano un corso d'acqua
                if i >= 4 or k in ((0, 3), (0, 3, 6), (0, 2, 3, 6), (0, 2, 3, 5, 6))[i]:
                    b.campana(i * 4 + k * 0.5, 0.6, acc[[0, 1, 2, 1, 2, 0, 1, 2][k]] + (12 if k in (3, 6) else 0), 0.075 * (0.7 + forza * 0.4))
    canta(b, 4, TEMA[:10], b.campana, 0.2)
    canta(b, 28, TEMA, b.guida, 0.13)  # dalla Salina il tema è intero
    canta(b, 28, TEMA, b.campana, 0.12, 2)
    canta(b, 64, [(5, 2), (4, 2), (3, 1), (2, 1), (1, 2), (0, 6)], b.campana, 0.22)
    for i in range(8, 14):
        b.cassa(i * 4, 0.4)
        b.cassa(i * 4 + 2.5, 0.25)
        for k in range(4):
            b.charleston(i * 4 + k, 0.035)
    b.esporta("finale")

    b = Brano(100, 24, "D", "maggiore", 721)
    giro = [0, 4, 5, 3, 0, 4, 3, 4]
    for i, g in enumerate(giro * 3):
        b.tappeto(i * 4, 4, b.accordo(g, 0), 0.3)
        for k, piu in ((0, 0), (1.5, 0), (2, 4), (3, 0)):
            b.basso(i * 4 + k, 0.8, b.grado(g + piu, -1), 0.42)
        acc = b.accordo(g, 1)
        for k in range(8):
            b.campana(i * 4 + k * 0.5, 0.5, acc[[0, 2, 1, 2, 0, 2, 1, 2][k]] + 12, 0.05)
    canta(b, 0, TEMA, b.guida, 0.15)
    canta(b, 32, [(2, 1), (4, 1), (7, 2), (6, 1.5), (4, 0.5), (1, 2), (2, 1), (4, 1), (5, 2), (5, 0.5), (4, 0.5), (3, 1), (2, 1), (1, 1),
                  (2, 1), (4, 1), (7, 2), (8, 1.5), (6, 0.5), (4, 2), (5, 1), (3, 1), (5, 1), (7, 1), (6, 2), (4, 2)], b.guida, 0.15)
    canta(b, 64, TEMA, b.campana, 0.24)
    ritmo_batteria(b, 16, "marcia")
    ritmo_batteria(b, 24, "lento")
    b.esporta("coda")


if __name__ == "__main__":
    effetti()
    musica()
