"""Prepara i fondali generati da Francesco (assets/fondali/originali) per il gioco:
toglie il magenta e l'alone rosa sui bordi, riduce alla misura del gioco, limita la tavolozza
e rende ogni striscia ripetibile in orizzontale (dissolvenza sul punto di giunzione).
La GIF dell'interno del faro diventa fotogrammi PNG; quella del cielo la prepara tools/cielo_salina.py.
Uso: python3 tools/prepara_fondali.py"""
from pathlib import Path
import numpy as np
from PIL import Image

RADICE = Path(__file__).resolve().parent.parent
ORIG = RADICE / "assets/fondali/originali"
OUT = RADICE / "assets/fondali"

# nome: (altezza finale in pixel, colori della tavolozza, scurisci, giunzione in pixel)
STRISCE = {
    "mese_e_faro": (360, 40, 1.0, 60),
    "scheletri": (360, 48, 1.0, 60),
    "relitti": (300, 64, 1.0, 60),
    "primo_piano": (170, 40, 0.72, 50),
}


def togli_magenta(img: Image.Image) -> Image.Image:
    a = np.asarray(img.convert("RGB")).astype(np.int16)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    magenta = np.minimum(r, b) - g  # quanto il pixel tende al magenta
    alfa = np.where((r > 205) & (b > 205) & (g < 110), 0, 255).astype(np.uint8)
    # alone: pixel rosati vicino al bordo trasparente -> tolgo la tinta (verde verso la media di r e b)
    vicino = np.zeros_like(alfa, dtype=bool)
    for dy in (-2, -1, 0, 1, 2):
        for dx in (-2, -1, 0, 1, 2):
            vicino |= np.roll(np.roll(alfa == 0, dy, 0), dx, 1)
    alone = vicino & (alfa > 0) & (magenta > 15)
    alfa[alone & (magenta > 45)] = 0
    resto = alone & (magenta <= 45)
    a[..., 0][resto] = np.minimum(r, g + 40)[resto]
    a[..., 2][resto] = np.minimum(b, g + 30)[resto]
    out = np.dstack([np.clip(a, 0, 255).astype(np.uint8), alfa])
    return Image.fromarray(out, "RGBA")


def riduci(img: Image.Image, altezza: int) -> Image.Image:
    w = round(img.width * altezza / img.height)
    rgb = img.convert("RGB").resize((w, altezza), Image.LANCZOS)
    alfa = img.getchannel("A").resize((w, altezza), Image.LANCZOS) if img.mode == "RGBA" else None
    if alfa is not None:
        alfa = alfa.point(lambda v: 255 if v > 140 else 0)
        rgb.putalpha(alfa)
    return rgb


def tavolozza(img: Image.Image, colori: int, scuro: float) -> Image.Image:
    alfa = img.getchannel("A") if img.mode == "RGBA" else None
    rgb = img.convert("RGB")
    if scuro != 1.0:
        rgb = rgb.point(lambda v: int(v * scuro))
    q = rgb.quantize(colors=colori, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    if alfa is not None:
        q.putalpha(alfa)
    return q


def ripetibile(img: Image.Image, k: int) -> Image.Image:
    """Dissolvenza tra l'inizio e la fine: l'immagine si ripete senza giuntura."""
    a = np.asarray(img).astype(np.float32)
    w = a.shape[1]
    lung = w - k
    out = a[:, :lung].copy()
    for x in range(k):
        t = x / k
        out[:, x] = a[:, x] * t + a[:, lung + x] * (1 - t)
    if out.shape[2] == 4:
        out[..., 3] = np.where(out[..., 3] > 127, 255, 0)
    return Image.fromarray(out.astype(np.uint8), img.mode)


for nome, (h, colori, scuro, k) in STRISCE.items():
    img = togli_magenta(Image.open(ORIG / f"{nome}.jpg"))
    img = riduci(img, h)
    img = ripetibile(img, k)
    img = tavolozza(img, colori, scuro)
    img.save(OUT / f"{nome}.png")
    print(nome, img.size)

for nome in ("interno_faro",):  # il cielo lo prepara tools/cielo_salina.py
    gif = Image.open(ORIG / f"{nome}.gif")
    cartella = OUT / nome
    cartella.mkdir(exist_ok=True)
    for i in range(gif.n_frames):
        gif.seek(i)
        f = gif.convert("RGB").quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
        f.save(cartella / f"{i:02d}.png")
    print(nome, gif.n_frames, "fotogrammi", gif.size)

# Terrazza del faro (pianerottolo prima della Sentinella): un panorama unico, non ripetuto,
# alto quanto lo schermo. La GIF è una panoramica della stessa immagine: nel gioco lo
# scorrimento lo dà la telecamera, quindi basta l'immagine ferma.
pan = Image.open(ORIG / "terrazza.jpg").convert("RGB")
pan = pan.resize((round(pan.width * 360 / pan.height), 360), Image.BOX)
pan = pan.quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
pan.save(OUT / "terrazza.png")
print("terrazza", pan.size)
