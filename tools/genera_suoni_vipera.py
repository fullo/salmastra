#!/usr/bin/env python3
"""Suoni originali della Vipera Cornuta, con gli stessi mattoni di tools/genera_suoni.py:
sonaglio (la coda che vibra) e sibilo (.wav).
  python3 tools/genera_suoni_vipera.py
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from genera_suoni import SR, inviluppo, mescola, normalizza, passa_basso, rumore, salva_wav, scivola, seno  # noqa: E402


def main():
    d = 0.9
    n = int(SR * d)
    t = np.arange(n) / SR
    # il sonaglio: colpetti di rumore secco che accelerano, con un'ombra di vetro
    fase = np.cumsum(18 + 16 * t / d) / SR
    colpi = np.exp(-(fase % 1.0) * 7.0)
    sonaglio = (rumore(d, 501)[:n] - passa_basso(rumore(d, 501), np.full(n, 2500.0))[:n]) * colpi + 0.12 * seno(4100, d)[:n] * colpi
    d2 = 1.1
    m = int(SR * d2)
    r = rumore(d2, 502)[:m]
    sibilo = mescola(r - passa_basso(r, scivola(3500, 1800, d2)[:m]), passa_basso(r, scivola(900, 300, d2)[:m]) * 0.5)
    for nome, x, attacco, coda in (("sonaglio", sonaglio, 0.05, 0.25), ("sibilo", sibilo, 0.12, 0.5)):
        x = normalizza(x, 0.6)
        salva_wav(nome, x * inviluppo(len(x), attacco, coda))


if __name__ == "__main__":
    main()
