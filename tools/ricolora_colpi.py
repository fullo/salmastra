#!/usr/bin/env python3
"""Porta i colpi dei nemici dal blu-viola freddo al rubino, che sta nella tavolozza del tramonto.

Regola dei colori: i colpi di Nives sono ambra e ottone, quelli dei nemici rubino con il cuore
chiaro. Si può rilanciare: una volta spostate, le tinte sono fuori dall'intervallo che viene cambiato.
Va lanciato dopo ritaglia_mostri.py, ritaglia_porto.py e ritaglia_paguro.py.
"""
import numpy as np
from PIL import Image

FILE = [
    "a_1_salina/mostri/cannoniere/proiettile", "a_1_salina/mostri/cannoniere/impatto",
    "a_1_salina/mostri/effetti/cristallo_grande", "a_1_salina/mostri/effetti/cristallo_piccolo", "a_1_salina/mostri/effetti/dardo", "a_1_salina/mostri/effetti/scintilla",
    "a_4_faro/paguro/impatto_mortaio", "a_2_porto/scolopendra/scheggia", "a_2_porto/scolopendra/scoppio",
]
DA, A = (185.0, 288.0), (318.0, 338.0)  # intervallo di tinta in gradi: prima, dopo


def main():
    for nome in FILE:
        p = f"assets/{nome}.png"
        im = Image.open(p).convert("RGBA")
        alfa = im.getchannel("A")
        hsv = np.array(im.convert("RGB").convert("HSV")).astype(float)
        h = hsv[..., 0] * 360.0 / 255.0
        freddo = (h > DA[0]) & (h < DA[1])
        k = (h - DA[0]) / (DA[1] - DA[0])
        hsv[..., 0] = np.where(freddo, (A[0] + k * (A[1] - A[0])) * 255.0 / 360.0, hsv[..., 0])
        hsv[..., 2] = np.where(freddo, np.minimum(255, hsv[..., 2] * 1.05), hsv[..., 2])
        hsv[..., 1] = np.where(freddo, np.minimum(225, hsv[..., 1] * 1.45), hsv[..., 1])
        out = Image.fromarray(hsv.round().astype(np.uint8), "HSV").convert("RGB")
        out.putalpha(alfa)
        out.save(p)
        print(nome, int(freddo.sum()))


if __name__ == "__main__":
    main()
