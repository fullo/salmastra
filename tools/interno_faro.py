"""Interno del faro: dalla GIF di Francesco (un ciclo di 3 secondi) alle tavole con cui la polvere attraversa tutto lo
schermo da sinistra a destra e i cristalli pulsano (shaders/interno_faro.gdshader).

Uso: python3 tools/interno_faro.py. Poi: godot --headless --path . --import
Scrive in assets/a_4_faro/interno_faro/:
- fermo.png: la sala del primo fotogramma, senza polvere e coi cristalli accesi
- spento.png: solo i cristalli, com'erano nell'ultimo fotogramma (spenti)
- polvere.png: la nuvola di polvere dell'ultimo fotogramma e una sua variante, su una striscia di 1440 pixel
"""
import numpy as np
from PIL import Image
from scipy import ndimage as nd

from cieli_mossi import RADICE
from cielo_salina import fotogramma

FUORI = RADICE / "a_4_faro/interno_faro"
LARGA = 1440
NUVOLA = (130, 115, 435, 212)  # dove sta la polvere nell'ultimo fotogramma
FINESTRA = (181, 191)  # colonne delle finestre dentro il riquadro: lì la polvere non si legge e si ricava dai lati


def main():
    gif = Image.open(RADICE / "a_4_faro/originali/interno_faro.gif")
    a = fotogramma(gif, 0)
    z = np.mean([fotogramma(gif, i) for i in range(gif.n_frames - 3, gif.n_frames)], axis=0)
    h, w, _ = a.shape
    d = nd.gaussian_filter(z - a, (1.5, 1.5, 0))

    # cristalli: dove il viola si spegne (il verde cresce più del blu)
    m = np.clip((d[..., 1] - d[..., 2] - 9) / 12.0, 0, 1)
    x0, y0, x1, y1 = NUVOLA
    lab, n = nd.label(m > 0.3)
    m *= nd.binary_dilation((nd.sum(m > 0, lab, range(n + 1))[lab] > 25) & (lab > 0), iterations=4)
    m = nd.gaussian_filter(m, 1)
    Image.fromarray(np.dstack([np.where(m[..., None] > 0.004, z, 0), m * 255]).clip(0, 255).astype(np.uint8)).save(FUORI / "spento.png", optimize=True)
    Image.fromarray(a.astype(np.uint8)).save(FUORI / "fermo.png", optimize=True)

    # polvere: quanto la sala schiarisce, senza cristalli né finestre
    buona = (m[y0:y1, x0:x1] < 0.05).astype(float)
    buona[:, FINESTRA[0] - 2:FINESTRA[1] + 6] = 0
    buona[:, 45:65] *= 0.15
    k = (z - a).mean(-1)[y0:y1, x0:x1]
    s = (3, 4)
    densa = nd.gaussian_filter(k * buona, s) / (nd.gaussian_filter(buona, s) + 1e-3)
    largo = nd.gaussian_filter(k * buona, (4, 14)) / (nd.gaussian_filter(buona, (4, 14)) + 1e-6)
    fiducia = np.clip(nd.gaussian_filter(buona, s) * 2, 0, 1)
    densa = densa * fiducia + largo * (1 - fiducia)
    yy, xx = np.mgrid[:y1 - y0, :x1 - x0]
    orlo = np.clip(np.minimum(np.minimum(xx, x1 - x0 - 1 - xx) / 30.0, np.minimum(yy, y1 - y0 - 1 - yy) / 14.0), 0, 1)
    densa = np.clip((densa - 4) / 26.0, 0, 1) * orlo
    striscia = np.zeros((h, LARGA))
    striscia[y0:y1, 1130:1130 + x1 - x0] = densa
    altra = nd.zoom(densa[:, ::-1], (0.8, 1.15), order=1)
    striscia[y0 + 30:y0 + 30 + altra.shape[0], 410:410 + altra.shape[1]] = altra * 0.85
    luce = np.array([214.0, 176.0, 148.0])
    fuori = np.dstack([np.broadcast_to(luce, (h, LARGA, 3)), np.round(striscia * 12) / 12 * 120])
    Image.fromarray(fuori.clip(0, 255).astype(np.uint8)).save(FUORI / "polvere.png", optimize=True)


if __name__ == "__main__":
    main()
