"""Icone delle armi e dei premi, disegnate a mano libera ad alta misura e ridotte coi bordi morbidi delle tavole.

Uso: python3 tools/disegna_icone.py. Poi: godot --headless --path . --import
Scrive assets/icone/<nome>.png, 24 x 24: le sette armi in una cornice di bronzo, gli altri premi senza cornice.
Palla della Valanga, onda dell'Eco e sfera della Calamita sono quelle degli sprite del gioco.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

RADICE = Path(__file__).resolve().parent.parent / "assets"
L, K = 24, 16  # misura finale e ingrandimento del disegno
BORDO = (41, 20, 26)
FONDO = (58, 34, 54)
BRONZO, ORO, BRUNO = (176, 112, 58), (240, 190, 112), (104, 60, 40)


def tela():
    return Image.new("RGBA", (L * K, L * K), (0, 0, 0, 0))


def p(*punti):
    return [(x * K, y * K) for x, y in punti]


def poligono(im, punti, colore):
    ImageDraw.Draw(im).polygon(p(*punti), fill=colore + (255,))


def ellisse(im, x, y, rx, ry, colore, alfa=255):
    s = tela()
    ImageDraw.Draw(s).ellipse(p((x - rx, y - ry), (x + rx, y + ry)), fill=colore + (alfa,))
    im.alpha_composite(s)


def linea(im, punti, colore, spessa):
    d = ImageDraw.Draw(im)
    d.line(p(*punti), fill=colore + (255,), width=int(spessa * K), joint="curve")
    for x, y in punti:
        r = spessa / 2
        d.ellipse(p((x - r, y - r), (x + r, y + r)), fill=colore + (255,))


def contorno(im, quanto=1.0):
    """Un bordo scuro attorno a ciò che è già disegnato."""
    a = im.getchannel("A").resize((L * 4, L * 4), Image.BOX).filter(ImageFilter.MaxFilter(int(quanto * 4) * 2 + 1))
    sotto = Image.new("RGBA", im.size, BORDO + (0,))
    sotto.putalpha(a.resize(im.size, Image.BILINEAR))
    sotto.alpha_composite(im)
    return sotto


def riduci(im, lato=L):
    a = np.asarray(im.resize((lato, lato), Image.BOX)).astype(float)
    # i colori restano sfumati, il profilo è netto come negli sprite
    a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def esagono(r, x=12.0, y=12.0):
    return [(x + r * np.cos(np.pi / 6 + i * np.pi / 3), y + r * np.sin(np.pi / 6 + i * np.pi / 3)) for i in range(6)]


def cornice():
    im = tela()
    poligono(im, esagono(12.0), BORDO)
    # sei facce di metallo, più chiare verso la luce in alto a sinistra
    fuori, dentro = esagono(11.0), esagono(8.7)
    for i in range(6):
        j = (i + 1) % 6
        a = np.pi / 3 * (i + 1)
        k = 0.5 + 0.5 * np.cos(a - np.radians(235))
        c = tuple(int(BRUNO[n] + (ORO[n] - BRUNO[n]) * k ** 1.3) for n in range(3))
        poligono(im, [fuori[i], fuori[j], dentro[j], dentro[i]], c)
    poligono(im, esagono(8.9), BORDO)
    poligono(im, esagono(8.1), FONDO)
    ellisse(im, 12, 12, 6.0, 6.0, (92, 54, 76), 120)
    return im


def sprite(percorso, x0, x1, misura):
    """Un pezzo di uno sprite del gioco, ritagliato e portato a `misura` pixel."""
    im = Image.open(RADICE / percorso).convert("RGBA").crop((x0, 0, x1, 10 ** 4))
    im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 60 else 0).getbbox())
    k = misura / max(im.size)
    return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS if k < 1 else Image.NEAREST)


def scheggia(im, x, y, angolo, lunga, larga):
    c, s = np.cos(angolo), np.sin(angolo)
    f = lambda u, v: (x + u * c - v * s, y + u * s + v * c)
    poligono(im, [f(lunga, 0), f(0, larga), f(-lunga * 0.45, 0), f(0, -larga)], (224, 104, 44))
    poligono(im, [f(lunga, 0), f(0, -larga), f(-lunga * 0.45, 0)], (255, 176, 92))
    linea(im, [f(lunga * 0.55, 0), f(-lunga * 0.1, 0)], (255, 240, 200), larga * 0.45)


def rosa(im):
    s = tela()
    for a in (-0.72, 0.72, 0.0):
        g = a - np.pi / 4
        scheggia(s, 7.6 + 5.6 * np.cos(g), 16.4 + 5.6 * np.sin(g), g, 5.4, 1.5)
    return contorno(s, 0.7)


def fascio(im):
    s = tela()
    poligono(s, [(13, 9.6), (20.4, 6.2), (20.4, 17.4), (13, 14)], (214, 134, 58))
    poligono(s, [(13, 10.8), (20.4, 9.4), (20.4, 14.2), (13, 12.8)], (255, 222, 140))
    t = tela()
    ellisse(t, 9.6, 6.6, 2.0, 1.8, BRONZO)
    ellisse(t, 9.6, 6.6, 1.0, 0.9, FONDO)
    poligono(t, [(6.2, 9.0), (9.6, 6.6), (13, 9.0)], ORO)
    poligono(t, [(6.8, 9), (12.4, 9), (12.4, 15), (6.8, 15)], (255, 206, 104))
    ellisse(t, 9.6, 12, 1.7, 2.4, (255, 250, 220))
    poligono(t, [(6.2, 15), (13, 15), (13, 17), (6.2, 17)], BRONZO)
    s.alpha_composite(contorno(t, 0.7))
    return s


def dischi(im):
    s = tela()
    for i in range(10):
        a = i * np.pi / 5
        linea(s, [(12 + 4.4 * np.cos(a), 12 + 4.4 * np.sin(a)), (12 + 6.0 * np.cos(a + 0.22), 12 + 6.0 * np.sin(a + 0.22))], (206, 128, 58), 1.7)
    ellisse(s, 12, 12, 5.2, 5.2, (206, 128, 58))
    ellisse(s, 11.4, 11.3, 4.2, 4.2, (240, 178, 96))
    ellisse(s, 12, 12, 2.7, 2.7, (150, 84, 44))
    ellisse(s, 12, 12, 1.4, 1.4, BORDO)
    linea(s, [(8.4, 10.4), (10.2, 8.4)], (255, 240, 200), 0.9)
    return contorno(s, 0.6)


def folgore(im):
    s = tela()
    zig = [(14.6, 5.2), (8.0, 12.6), (11.6, 12.8), (9.0, 19.0), (16.4, 10.8), (12.7, 10.7)]
    poligono(s, zig, (246, 172, 64))
    poligono(s, [(14.0, 6.6), (9.6, 12.0), (12.8, 12.1), (10.6, 16.6), (15.0, 11.4), (11.6, 11.4)], (255, 246, 206))
    return contorno(s, 0.6)


def con_cornice(nome):
    fondo = cornice()
    disegni = {"rosa": rosa, "fascio": fascio, "dischi": dischi, "folgore": folgore}
    if nome in disegni:
        s = disegni[nome](fondo)
        maschera = tela()
        poligono(maschera, esagono(8.6), (255, 255, 255))
        s.putalpha(ImageChops.multiply(s.getchannel("A"), maschera.getchannel("A")))
        fondo.alpha_composite(s)
        return riduci(fondo)
    im = riduci(fondo)
    pezzo = {"valanga": ("b_1_montagna/oggetti/valanga_1.png", 0, 15, 12), "eco": ("c_1_grotta/oggetti/eco.png", 64, 96, 13),
        "calamita": ("e_1_citta/oggetti/calamita.png", 5, 40, 13)}[nome]
    s = sprite(*pezzo)
    im.alpha_composite(s, ((L - s.width) // 2, (L - s.height) // 2))
    return im


# --- Gli altri premi ---------------------------------------------------------------------------

def energia():
    s = tela()  # borraccia
    poligono(s, [(9.8, 3.6), (14.2, 3.6), (14.2, 7), (9.8, 7)], (150, 96, 62))
    ellisse(s, 12, 13.6, 6.0, 7.2, (92, 128, 176))
    ellisse(s, 11.2, 12.8, 4.7, 5.8, (140, 186, 224))
    ellisse(s, 9.8, 10.8, 1.5, 2.6, (226, 242, 250))
    linea(s, [(6.6, 15.6), (17.4, 15.6)], (150, 96, 62), 1.6)
    return s


def lampo():
    s = tela()
    for i in range(8):
        a = i * np.pi / 4
        linea(s, [(12 + 7 * np.cos(a), 12 + 7 * np.sin(a)), (12 + 9.6 * np.cos(a), 12 + 9.6 * np.sin(a))], (255, 214, 128), 1.3)
    ellisse(s, 12, 12, 6.4, 6.4, BRONZO)
    ellisse(s, 12, 12, 5.0, 5.0, (255, 226, 150))
    ellisse(s, 11.4, 11.4, 3.2, 3.2, (255, 250, 226))
    return s


def vita():
    s = tela()  # scaglia della corazza
    poligono(s, [(4.4, 5), (12, 3), (19.6, 5), (18.2, 14), (12, 21), (5.8, 14)], (190, 116, 48))
    poligono(s, [(4.4, 5), (12, 3), (12, 21), (5.8, 14)], (246, 184, 88))
    poligono(s, [(7, 7), (12, 5.6), (12, 15.6), (8, 12.4)], (255, 224, 146))
    linea(s, [(12, 4), (12, 19.6)], (136, 78, 40), 0.9)
    return s


def punti():
    s = tela()  # cristallo di sale
    for x, y, w, h, c in ((7, 13, 2.6, 7, 0), (17, 14, 2.4, 6, 0), (12, 4, 3.7, 16.6, 1)):
        chiaro, medio, scuro = ((222, 198, 255), (178, 136, 236), (116, 78, 176))
        poligono(s, [(x, y), (x + w, y + w), (x + w * 0.8, y + h), (x - w * 0.8, y + h), (x - w, y + w)], medio)
        poligono(s, [(x, y), (x - w, y + w), (x - w * 0.8, y + h), (x - w * 0.1, y + h)], chiaro)
        poligono(s, [(x + w * 0.45, y + w * 0.6), (x + w, y + w), (x + w * 0.8, y + h), (x + w * 0.4, y + h)], scuro)
    return s


def lente():
    s = tela()
    poligono(s, [(4, 5), (16, 3), (21, 16), (10, 21)], (120, 156, 190))
    poligono(s, [(5.4, 6), (15, 4.4), (17, 9.6), (8, 14)], (206, 234, 246))
    poligono(s, [(8, 14), (17, 9.6), (19.6, 15.6), (10.6, 19.6)], (158, 198, 222))
    linea(s, [(7.4, 8.2), (12.6, 6.6)], (255, 255, 255), 1.2)
    return s


def lanterna():
    s = tela()  # ampolla d'olio
    poligono(s, [(10, 3), (14, 3), (14, 9), (10, 9)], (206, 178, 140))
    ellisse(s, 12, 14.2, 6.6, 6.4, (196, 110, 44))
    ellisse(s, 11.2, 13.4, 5.2, 5.0, (246, 170, 74))
    ellisse(s, 9.6, 11.8, 1.5, 2.2, (255, 236, 184))
    poligono(s, [(9.4, 2.4), (14.6, 2.4), (14.6, 4.4), (9.4, 4.4)], (134, 82, 52))
    return s


def mine():
    s = tela()
    linea(s, [(12, 7), (13.4, 4.4), (15.4, 3.6)], (190, 150, 108), 1.2)
    ellisse(s, 12, 14, 6.6, 6.4, (176, 92, 50))
    ellisse(s, 11.2, 13.2, 5.0, 4.8, (224, 136, 76))
    for x, y in ((9, 12), (12.6, 11.4), (10.8, 15.4), (14.6, 15)):
        linea(s, [(x - 1.6, y), (x, y + 1.5), (x + 1.6, y)], (134, 68, 44), 0.8)
    ellisse(s, 16.2, 3.4, 1.7, 1.7, (255, 232, 140))
    return s


# --- L'interfaccia in alto ----------------------------------------------------------------------

def fascia():
    """La fascia in alto, 640 x 30: prugna scuro che si schiarisce appena, chiusa da un listello di bronzo coi chiodi."""
    a = np.zeros((30, 640, 4), np.uint8)
    for y in range(26):
        k = y / 25
        a[y] = (int(30 + 16 * k), int(12 + 8 * k), int(28 + 14 * k), 200)
    for y, c in ((26, BORDO), (27, ORO), (28, BRUNO), (29, BORDO)):
        a[y] = c + (255,)
    for x in range(16, 640, 32):
        a[26:29, x - 1:x + 2] = BRONZO + (255,)
        a[26, x - 1:x + 1] = (255, 226, 160, 255)
        a[28, x:x + 2] = BRUNO + (255,)
    return Image.fromarray(a, "RGBA")


def cornice_barra(w, h):
    """Cornice di bronzo per una barra di w x h pixel: due pixel per lato, con gli angoli smussati."""
    a = np.zeros((h + 4, w + 4, 4), np.uint8)
    a[:] = BORDO + (255,)
    a[1:-1, 1:-1] = BRONZO + (255,)
    a[1, 1:-1] = ORO + (255,)
    a[-2, 1:-1] = BRUNO + (255,)
    a[2:-2, 2:-2] = 0
    for y in (0, -1):
        for x in (0, -1):
            a[y, x] = 0
    return Image.fromarray(a, "RGBA")


def spento(im):
    a = np.asarray(im).astype(float)
    g = a[..., :3].mean(-1, keepdims=True)
    a[..., :3] = g * (0.42, 0.34, 0.42) + 14
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA")


if __name__ == "__main__":
    dove = RADICE / "icone"
    dove.mkdir(exist_ok=True)
    for n in ("rosa", "fascio", "dischi", "valanga", "eco", "folgore", "calamita"):
        con_cornice(n).save(dove / f"{n}.png")
    for f in (energia, lampo, vita, punti, lente, lanterna, mine):
        riduci(contorno(f(), 1.0)).save(dove / f"{f.__name__}.png")
    for f in (vita, lente, lampo):
        piccola = riduci(contorno(f(), 1.6), 11)
        piccola.save(dove / f"{f.__name__}_piccola.png")
        spento(piccola).save(dove / f"{f.__name__}_spenta.png")
    fascia().save(dove / "fascia.png")
    for n, w, h in (("energia", 60, 7), ("lanterna", 60, 4), ("boss", 300, 6)):
        cornice_barra(w, h).save(dove / f"barra_{n}.png")
