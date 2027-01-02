#!/usr/bin/env python3
"""Icona di Salmastra, ricavata dai disegni originali: Nives dal riferimento (o la forma raccolta) davanti al cielo
al tramonto del primo bioma. Nessuna parte è ridisegnata: solo scontorno, ingrandimento morbido e cornice.

    python3 tools/crea_icona.py [elmo|raccolta] [cartella]

Scrive icona.png (finestra, Linux), icona_mac.png (col margine che macOS vuole attorno), icona.ico (Windows) e, per
Android, icona_android.png (vecchi telefoni) con icona_android_fondo.png e icona_android_davanti.png (icona adattiva).
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RADICE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
L = 1024
# tavola, ritaglio (x0, y0, x1, y1), larghezza nell'icona, posizione dell'angolo in alto a sinistra
SOGGETTI = {
    "elmo": ("assets/nives/originali/riferimento-personaggio.jpg", (545, 115, 775, 330), 1210, (-142, 48)),
    "raccolta": ("assets/nives/originali/tavola-raccolta.jpg", (686, 238, 808, 358), 900, (62, 70)),
}
# per le misure più piccole: la parte del quadro da tenere
VICINO = {"elmo": (290, 170, 970, 850), "raccolta": (40, 60, 984, 1004)}


def scontorna(im):
    """Toglie il verde: opaco dove il verde non prevale, senza alone sui bordi."""
    a = np.asarray(im.convert("RGB")).astype(float)
    fondo = np.median(a[:6].reshape(-1, 3), axis=0)
    # quanto il verde supera la media di rosso e blu, rispetto al fondo; le gemme verdi stanno dentro la figura
    eccesso = a[..., 1] - (a[..., 0] + a[..., 2]) / 2
    pieno = fondo[1] - (fondo[0] + fondo[2]) / 2
    lontano = np.abs(a - fondo).sum(axis=2)
    alfa = np.clip(1.15 - 1.3 * eccesso / pieno, 0, 1)
    alfa[lontano > 150] = 1
    colore = (a - fondo * (1 - alfa[..., None])) / np.maximum(alfa[..., None], 0.05)
    colore[..., 1] = np.where(alfa < 1, np.minimum(colore[..., 1], (colore[..., 0] + colore[..., 2]) / 2 + 8), colore[..., 1])
    # il contorno è bruno, non verdastro: vicino al bordo il verde non supera i tre quarti del rosso
    trasparente = Image.fromarray(((alfa < 0.5) * 255).astype("uint8")).filter(ImageFilter.MaxFilter(9))
    bordo = (np.asarray(trasparente) > 0) & (colore[..., 0] < 130)
    colore[..., 1] = np.where(bordo, np.minimum(colore[..., 1], colore[..., 0] * 0.75), colore[..., 1])
    return Image.fromarray(np.dstack([colore.clip(0, 255), alfa * 255]).astype("uint8"), "RGBA")


def ingrandisci(im, larghezza):
    """Ingrandimento morbido, coi colori già pesati dalla trasparenza."""
    misura = (larghezza, round(im.height * larghezza / im.width))
    return im.convert("RGBa").resize(misura, Image.LANCZOS).convert("RGBA")


def quadro(soggetto):
    tavola, ritaglio, larghezza, dove = SOGGETTI[soggetto]
    cielo = Image.open(os.path.join(RADICE, "assets/a_1_salina/fondali/originali/cielo.jpg")).convert("RGB")
    s = cielo.height / 122
    lato = 112 * s
    cx = 215 * s  # a sinistra del sole, che dietro la figura si leggerebbe come una macchia
    x0 = round(cx - lato * 0.5)
    q = cielo.crop((x0, round(10 * s), round(x0 + lato), round(10 * s + lato))).resize((L, L), Image.LANCZOS).convert("RGBA")
    figura = ingrandisci(scontorna(Image.open(os.path.join(RADICE, tavola)).crop(ritaglio)), larghezza)
    strato = Image.new("RGBA", (L, L))
    strato.paste(figura, dove)
    # ombra prugna dietro la figura: la stacca dal cielo anche a 16 pixel
    ombra = Image.new("RGBA", (L, L), (46, 22, 40, 255))
    ombra.putalpha(strato.getchannel("A").filter(ImageFilter.GaussianBlur(22)).point(lambda v: int(v * 0.75)))
    q.alpha_composite(ombra)
    q.alpha_composite(strato)
    return q


def cornice(q, lato, raggio):
    """Ritaglia il quadro con gli angoli tondi e un filo scuro sul bordo; lato = misura dentro la tela da 1024."""
    q = q.resize((lato, lato), Image.LANCZOS)
    m = Image.new("L", (lato * 2, lato * 2))
    ImageDraw.Draw(m).rounded_rectangle((0, 0, lato * 2 - 1, lato * 2 - 1), raggio * 2, fill=255)
    filo = Image.new("RGBA", (lato * 2, lato * 2))
    ImageDraw.Draw(filo).rounded_rectangle((0, 0, lato * 2 - 1, lato * 2 - 1), raggio * 2, outline=(52, 28, 38, 255), width=lato // 32)
    q.alpha_composite(filo.resize((lato, lato), Image.LANCZOS))
    q.putalpha(m.resize((lato, lato), Image.LANCZOS))
    tela = Image.new("RGBA", (L, L))
    tela.paste(q, ((L - lato) // 2,) * 2)
    return tela


def main():
    soggetto = sys.argv[1] if len(sys.argv) > 1 else "elmo"
    uscita = sys.argv[2] if len(sys.argv) > 2 else os.path.join(RADICE, "assets/icona")
    os.makedirs(uscita, exist_ok=True)
    q = quadro(soggetto)
    piena = cornice(q, L, 190)
    piena.resize((256, 256), Image.LANCZOS).save(os.path.join(uscita, "icona.png"))
    cornice(q, 824, 185).save(os.path.join(uscita, "icona_mac.png"))
    piena.resize((192, 192), Image.LANCZOS).save(os.path.join(uscita, "icona_android.png"))
    # icona adattiva: il telefono ritaglia la forma che vuole nei 288 pixel centrali; attorno, il cielo sfuma
    fondo = q.resize((432, 432), Image.LANCZOS).filter(ImageFilter.GaussianBlur(24))
    fondo.paste(q.resize((292, 292), Image.LANCZOS), (70, 70))
    fondo.convert("RGB").save(os.path.join(uscita, "icona_android_fondo.png"))
    Image.new("RGBA", (432, 432)).save(os.path.join(uscita, "icona_android_davanti.png"))
    # a 16 e 24 pixel l'icona intera si impasta: si stringe sul volto, così la visiera resta leggibile
    vicina = cornice(q.crop(VICINO[soggetto]).resize((L, L), Image.LANCZOS), L, 150)
    misure = [(vicina if n < 32 else piena).resize((n, n), Image.LANCZOS) for n in (16, 24, 32, 48, 64, 128, 256)]
    misure[-1].save(os.path.join(uscita, "icona.ico"), sizes=[m.size for m in misure], append_images=misure[:-1])


if __name__ == "__main__":
    main()
