"""Pose di camminata nuove, montate con le zampe già disegnate nelle tavole.

Uso: python3 tools/rimonta_passi.py [specie ...]     (dopo gli strumenti che ritagliano le tavole)

Le tavole danno poche pose, o pose in cui le zampe quasi non si muovono. Qui, alla misura della tavola (circa il doppio
del gioco), si staccano coscia, stinco e piede di ogni zampa seguendo il contorno disegnato, si muovono con le regole di
un passo vero (il piede a terra arretra a velocità costante, poi si alza e torna avanti) e solo alla fine si riduce il
tutto alla misura del gioco, coi colori della striscia che c'era: nessun fotogramma già piccolo viene ruotato.
La rifinitura dei pixel isolati e il file .ase si fanno con LibreSprite: tools/rifinisci_ase.sh.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

RADICE = Path(__file__).resolve().parent.parent
A = RADICE / "assets"
K = 3  # quanto è più fitta la tela di montaggio rispetto alla tavola


def cella(tavola, x, y, w, h, bordo=False):
    """Un riquadro della tavola senza il verde, anche se esce dai bordi. `bordo`: toglie anche il verde oliva dal contorno."""
    a = np.asarray(Image.open(tavola).convert("RGB")).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    fg = nd.binary_opening(~((g > 110) & (g - np.maximum(r, b) > 55)))
    a[..., 1] = np.where(g > np.maximum(r, b), np.maximum(r, b), g)
    if bordo:
        orlo = fg & ~nd.binary_erosion(fg, iterations=2)
        a[..., 1] = np.where(orlo, np.minimum(a[..., 1], np.maximum(0.74 * r, b)), a[..., 1])
    t = np.dstack([a, fg * 255]).astype(np.uint8)
    t[~fg] = 0
    return np.asarray(Image.fromarray(t).crop((x, y, x + w, y + h))).copy()


def maschera(forma, poligono):
    im = Image.new("1", (forma[1], forma[0]))
    ImageDraw.Draw(im).polygon([tuple(p) for p in poligono], fill=1)
    return np.asarray(im)


def stacca(c, poligono):
    p = c.copy()
    p[~maschera(c.shape, poligono)] = 0
    return p


def riempi(c, prima, sagoma):
    """Copre i buchi lasciati da una zampa davanti al corpo, dentro la sua sagoma, col colore del corpo più vicino."""
    dentro = maschera(c.shape, sagoma)
    buco = dentro & (c[..., 3] == 0) & (prima[..., 3] > 0)
    fonte = dentro & (c[..., 3] > 0) & (c[..., :3].sum(-1) > 230)
    _, (iy, ix) = nd.distance_transform_edt(~fonte, return_indices=True)
    c[buco] = c[iy[buco], ix[buco]]


def senza_resti(c, minimo=700):
    """Via i fili di contorno rimasti dove si sono tolte le zampe."""
    et, n = nd.label(c[..., 3] > 0)
    c[np.isin(et, [i + 1 for i, q in enumerate(nd.sum(et > 0, et, range(1, n + 1))) if q < minimo])] = 0


def scurisci(p, k):
    q = p.copy()
    q[..., :3] = (p[..., :3] * np.array(k)).astype(np.uint8)
    return q


def posa(tela, pezzo, da, a):
    """Disegna il pezzo portando il segmento `da` (due punti della tavola) sul segmento `a`; può allungarsi, non ingrossarsi."""
    (p, q), (p2, q2) = np.array(da, float), np.array(a, float)
    u, v = q - p, q2 - p2
    lu, lv = np.hypot(*u), np.hypot(*v)
    eu, ev = u / lu, v / lv
    R1 = np.array([[eu[0], -eu[1]], [eu[1], eu[0]]])
    R2 = np.array([[ev[0], -ev[1]], [ev[1], ev[0]]])
    inv = R1 @ np.diag([lu / lv, 1.0]) @ R2.T / K  # dalla tela alla tavola
    t = p - inv @ (p2 * K)
    im = Image.fromarray(pezzo).transform(tela.size, Image.AFFINE, (*inv[0], t[0], *inv[1], t[1]), Image.NEAREST)
    tela.alpha_composite(im)


def sposta(tela, pezzo, dx, dy):
    posa(tela, pezzo, ((0, 0), (10, 0)), ((dx, dy), (10 + dx, dy)))


def ginocchio(anca, piede, l1, l2, verso):
    """Dove sta il ginocchio, dati anca, caviglia e lunghezze; `verso` sceglie da che parte piega."""
    a, b = np.array(anca, float), np.array(piede, float)
    d = np.hypot(*(b - a))
    d = min(max(d, abs(l1 - l2) + 0.5), l1 + l2 - 0.5)
    e = (b - a) / np.hypot(*(b - a))
    x = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
    y = math.sqrt(max(l1 * l1 - x * x, 0.0))
    return a + e * x + verso * y * np.array([-e[1], e[0]])


def passo(fase, ampiezza, alzata, appoggio=0.6):
    """Spostamento del piede rispetto al riposo. La creatura guarda a sinistra: a terra il piede va verso destra."""
    f = fase % 1.0
    if f < appoggio:
        return -ampiezza + 2 * ampiezza * f / appoggio, 0.0
    t = (f - appoggio) / (1 - appoggio)
    return ampiezza * math.cos(math.pi * t), -alzata * math.sin(math.pi * t)


class Zampa:
    """Coscia (anca-ginocchio), stinco (ginocchio-caviglia) e piede, che resta quasi parallelo al suolo."""

    def __init__(self, c, coscia, stinco, piede, punti, fase, ampiezza, alzata, verso, scuro=None, anca=None, riposo=None, piega=0.0):
        self.pezzi = [stacca(c, q) for q in (coscia, stinco, piede)]
        if scuro is not None:
            self.pezzi = [scurisci(p, scuro) for p in self.pezzi]
        self.punti = [np.array(p, float) for p in punti]  # anca, ginocchio, caviglia
        self.fase, self.ampiezza, self.alzata, self.verso = fase, ampiezza, alzata, verso
        # dove attaccarla e dove poggia, se la stessa zampa serve in un altro punto del corpo
        self.anca = self.punti[0] if anca is None else np.array(anca, float)
        self.riposo = self.punti[2] if riposo is None else np.array(riposo, float)
        self.piega = piega
        self.piede_da = self.punti[2]  # la caviglia nel disegno del piede, se viene da un'altra gamba
        self.l1 = np.hypot(*(self.punti[1] - self.punti[0]))
        self.l2 = np.hypot(*(self.punti[2] - self.punti[1]))

    def disegna(self, tela, t, corpo):
        h, k, a = self.punti
        dx, dy = passo(t + self.fase, self.ampiezza, self.alzata)
        h2 = self.anca + corpo
        a2 = self.riposo + (dx, dy)
        k2 = ginocchio(h2, a2, self.l1, self.l2, self.verso)
        # il piede, sollevato, punta un poco in giù
        ang = self.piega * (-dy / self.alzata if self.alzata else 0.0)
        e = np.array([math.cos(ang), math.sin(ang)]) * 10
        posa(tela, self.pezzi[2], (self.piede_da, self.piede_da + (10, 0)), (a2, a2 + e))
        posa(tela, self.pezzi[1], (k, a), (k2, a2))
        posa(tela, self.pezzi[0], (h, k), (h2, k2))


def riduci(tela, W, H, tavolozza):
    im = np.asarray(tela.convert("RGBa").resize((W, H), Image.BOX).convert("RGBA")).copy()
    pieno = im[..., 3] >= 115
    # colore più vicino fra quelli della striscia esistente
    px = im[pieno][:, :3].astype(int)
    if len(px):
        d = ((px[:, None] - tavolozza[None].astype(int)) ** 2 * np.array([3, 4, 2])).sum(-1)
        im[pieno, :3] = tavolozza[d.argmin(1)]
    et, n = nd.label(pieno, np.ones((3, 3)))
    pieno &= ~np.isin(et, [i + 1 for i, q in enumerate(nd.sum(pieno, et, range(1, n + 1))) if q < 8])
    im[..., 3] = pieno * 255
    im[~pieno] = 0
    return im


def tavolozza_di(striscia):
    a = np.asarray(Image.open(striscia).convert("RGBA"))
    return np.unique(a[a[..., 3] > 0][:, :3], axis=0)


def mantide():
    f = "/mnt/project-files/salmastra/bioma-d/livello3/originali/mantide-momenti.jpg"
    c = cella(f, 5, 31, 482, 362)
    # davanti, vicina
    vd = dict(coscia=[(228, 249), (236, 245), (252, 252), (258, 256), (269, 256), (269, 266), (262, 274), (250, 270), (236, 262), (228, 256)],
              stinco=[(228, 247), (241, 247), (242, 256), (236, 300), (235, 322), (219, 322), (224, 290), (226, 262)],
              piede=[(218, 318), (236, 318), (234, 332), (226, 344), (216, 356), (196, 356), (196, 338), (212, 334)])
    # dietro, vicina
    vp = dict(coscia=[(296, 259), (304, 254), (335, 229), (341, 225), (351, 227), (351, 236), (343, 239), (312, 272), (300, 273), (294, 268)],
              stinco=[(339, 229), (352, 229), (360, 250), (381, 306), (381, 313), (366, 314), (355, 280), (342, 240)],
              piede=[(366, 309), (381, 308), (396, 327), (422, 328), (422, 343), (388, 340), (374, 326)])
    # davanti, lontana: la sua coscia è in parte nascosta
    ld = dict(coscia=[(186, 241), (198, 243), (232, 247), (232, 258), (205, 254), (188, 252)],
              stinco=[(178, 246), (189, 240), (190, 252), (174, 306), (172, 310), (160, 308), (166, 285)],
              piede=[(158, 303), (173, 305), (164, 322), (153, 332), (126, 336), (126, 322), (150, 322)])
    lp = [(300, 270), (316, 270), (322, 302), (330, 314), (342, 316), (342, 324), (318, 324), (308, 302)]
    corpo = c.copy()
    lama = maschera(c.shape, [(180, 228), (200, 230), (222, 262), (222, 270), (212, 268), (188, 250)])  # punta della falce
    lama = lama & (c[..., 2] > 0.62 * c[..., 0])
    for q in list(vd.values()) + list(vp.values()) + list(ld.values()) + [lp]:
        corpo[maschera(c.shape, q) & ~lama] = 0
    senza_lama = c.copy()
    senza_lama[lama] = 0
    riempi(senza_lama, c, ld["coscia"])
    # ventre e ala, che la zampa di dietro copriva
    riempi(corpo, c, [(290, 232), (330, 226), (420, 226), (414, 252), (396, 270), (364, 279), (330, 279), (306, 270), (296, 262)])
    senza_resti(corpo)
    A_ = 22
    zd = Zampa(c, **vd, punti=[(263, 264), (234, 250), (227, 320)], fase=0.0, ampiezza=A_, alzata=20, verso=1, piega=-0.35)
    zp = Zampa(c, **vp, punti=[(300, 266), (345, 230), (373, 311)], fase=0.5, ampiezza=A_, alzata=18, verso=-1, piega=0.35)
    zl = Zampa(senza_lama, **ld, punti=[(236, 251), (185, 246), (166, 307)], fase=0.5, ampiezza=18, alzata=18, verso=1, piega=-0.35)
    pezzo_lp = stacca(c, lp)
    fr = []
    n = 8
    for i in range(n):
        t = i / n
        su = np.array([0.0, 1.6 * math.cos(4 * math.pi * t)])
        tela = Image.new("RGBA", (c.shape[1] * K, c.shape[0] * K))
        dx, dy = passo(t, 14, 9)
        posa(tela, pezzo_lp, ((306, 262), (315, 302)), ((306 + su[0], 262 + su[1]), (315 + dx, 302 + dy)))
        zl.disegna(tela, t, su)
        sposta(tela, corpo, *su)
        zp.disegna(tela, t, su)
        zd.disegna(tela, t, su)
        fr.append(tela)
    return fr, A / "d3/mantide/cammina.png", 241, 181


def scorpione():
    c = cella(A / "vetro2/originali/scorpione-momenti.jpg", 50, 57, 436, 340)
    z1 = dict(coscia=[(262, 250), (274, 247), (287, 250), (288, 262), (276, 264), (262, 268), (250, 264)],
              stinco=[(270, 256), (280, 249), (287, 251), (296, 280), (296, 295), (292, 324), (279, 324), (280, 296), (276, 276)],
              piede=[(278, 318), (293, 318), (298, 330), (296, 334), (285, 334), (277, 322)])
    z2 = dict(coscia=[(276, 246), (298, 235), (310, 236), (311, 247), (300, 250), (288, 257), (278, 256)],
              stinco=[(299, 243), (307, 236), (315, 240), (337, 268), (338, 290), (342, 304), (329, 307), (324, 276), (312, 262)],
              piede=[(328, 300), (342, 300), (353, 309), (353, 316), (344, 316), (330, 309)])
    z3 = dict(coscia=[(302, 231), (328, 216), (342, 219), (342, 231), (330, 233), (308, 242), (300, 240)],
              stinco=[(331, 228), (337, 218), (347, 224), (368, 246), (369, 266), (373, 280), (361, 286), (355, 258), (345, 246)],
              piede=[(360, 278), (373, 278), (388, 286), (387, 293), (376, 292), (362, 286)])
    lontana = [(127, 246), (142, 252), (136, 278), (128, 292), (108, 293), (108, 282), (122, 280)]
    corpo = c.copy()
    for q in list(z1.values()) + list(z2.values()) + list(z3.values()) + [lontana]:
        corpo[maschera(c.shape, q)] = 0
    riempi(corpo, c, [(246, 240), (270, 236), (300, 224), (316, 214), (322, 222), (306, 236), (290, 246), (276, 252), (250, 258)])
    senza_resti(corpo)
    zampe = [Zampa(c, **z3, punti=[(304, 236), (335, 223), (366, 282)], fase=0.0, ampiezza=18, alzata=14, verso=-1, piega=0.3),
             Zampa(c, **z2, punti=[(278, 251), (305, 241), (335, 304)], fase=0.5, ampiezza=18, alzata=14, verso=-1, piega=0.3),
             Zampa(c, **z1, punti=[(256, 259), (279, 255), (286, 321)], fase=0.0, ampiezza=18, alzata=14, verso=-1, piega=0.3)]
    pl = stacca(c, lontana)
    fr, n = [], 8
    for i in range(n):
        t = i / n
        su = np.array([0.0, 1.8 * math.cos(4 * math.pi * t)])
        tela = Image.new("RGBA", (c.shape[1] * K, c.shape[0] * K))
        dx, dy = passo(t + 0.5, 11, 7)
        posa(tela, pl, ((134, 246), (128, 282)), ((134, 246 + su[1]), (128 + dx, 282 + dy)))
        sposta(tela, corpo, *su)
        for z in zampe:
            z.disegna(tela, t, su)
        fr.append(tela)
    return fr, A / "vetro2/scorpione/cammina.png", 240, 187


NIVES_SCALA = 60 / 108  # come in ritaglia_pose.py: 60 pixel in piedi
BUIO = (0.74, 0.68, 0.76)  # la gamba dall'altra parte del corpo


def due_gambe(c, togli, vicina, lontana, bacino, n=8, scossa=1.6):
    """Chi cammina su due gambe: le gambe stanno dietro a corpo, gonnellino e scudo."""
    corpo = c.copy()
    for q in togli:
        corpo[maschera(c.shape, q)] = 0
    senza_resti(corpo, 150)
    fondo = scurisci(stacca(c, bacino), (0.5, 0.45, 0.55))  # l'ombra fra le due cosce
    fr = []
    for i in range(n):
        t = i / n
        su = np.array([0.0, scossa * (1 + math.cos(4 * math.pi * t))])
        tela = Image.new("RGBA", (c.shape[1] * K, c.shape[0] * K))
        lontana.disegna(tela, t, su)
        sposta(tela, fondo, *su)
        vicina.disegna(tela, t, su)
        sposta(tela, corpo, *su)
        fr.append(tela)
    return fr


def corazza():
    c = cella(A / "mostri/originali/corazza-tavola-A.jpg", 71, 183, 150, 122)
    gamba = dict(coscia=[(86, 76), (104, 82), (108, 92), (106, 99), (96, 99), (87, 90)],
                 stinco=[(95, 93), (101, 90), (107, 92), (110, 98), (113, 104), (116, 113), (103, 115), (100, 107), (95, 101)],
                 piede=[(101, 111), (117, 111), (119, 122), (101, 122)])
    punti = [(94, 78), (101, 96), (109, 113)]
    davanti = dict(gamba, piede=[(47, 117), (50, 113), (56, 109), (70, 112), (71, 121), (47, 121)])
    v = Zampa(c, **gamba, punti=punti, fase=0.0, ampiezza=16, alzata=8, verso=1, anca=(92, 79), riposo=(92, 113), piega=-0.3)
    l = Zampa(c, **davanti, punti=punti, fase=0.5, ampiezza=16, alzata=8, verso=1, scuro=BUIO, anca=(74, 79), riposo=(76, 113), piega=-0.3)
    l.piede_da = np.array((63.0, 112.0))
    togli = [[(86, 82), (92, 78), (96, 84), (107, 87), (112, 98), (122, 122), (98, 122), (86, 92)],
             [(61, 86), (66, 80), (73, 78), (74, 90), (72, 122), (46, 122), (46, 109), (58, 105), (61, 98)]]
    return due_gambe(c, togli, v, l, [(66, 78), (100, 78), (104, 88), (88, 92), (66, 90)], scossa=1.0), A / "mostri/corazza/camminata.png", 80, 63


def sentinella():
    c = np.zeros((210, 244, 4), np.uint8)
    q = cella(A / "mostri/originali/sentinella-tavola.jpg", 428, 247, 244, 210)[:, ::-1]
    c[:] = q
    gamba = dict(coscia=[(126, 134), (137, 142), (152, 148), (150, 158), (138, 168), (118, 160), (118, 152)],
                 stinco=[(116, 153), (124, 150), (131, 151), (136, 160), (139, 172), (138, 192), (120, 192), (121, 172), (116, 164)],
                 piede=[(103, 189), (138, 189), (139, 210), (103, 210)])
    punti = [(140, 139), (126, 161), (130, 190)]
    v = Zampa(c, **gamba, punti=punti, fase=0.0, ampiezza=22, alzata=12, verso=1, anca=(143, 140), riposo=(140, 190), piega=-0.3)
    l = Zampa(c, **gamba, punti=punti, fase=0.5, ampiezza=22, alzata=12, verso=1, scuro=BUIO, anca=(127, 140), riposo=(126, 190), piega=-0.3)
    togli = [[(128, 133), (136, 142), (157, 149), (162, 156), (190, 180), (186, 209), (100, 209), (105, 185), (113, 156), (116, 148), (122, 148)]]
    return due_gambe(c, togli, v, l, [(118, 128), (140, 128), (154, 146), (146, 158), (120, 156)], scossa=1.5), A / "mostri/sentinella/camminata.png", 155, 133


def corazza_senza_scudo():
    c = cella("/mnt/project-files/salmastra/mostri/corazza-tavola-B.jpg", 338, 337, 296, 292)
    gamba = dict(coscia=[(150, 190), (172, 208), (190, 210), (176, 228), (172, 240), (150, 240), (138, 225), (142, 212)],
                 stinco=[(136, 222), (150, 215), (164, 223), (164, 238), (175, 238), (175, 255), (171, 272), (155, 270), (136, 270), (136, 242)],
                 piede=[(121, 284), (121, 274), (132, 267), (154, 265), (171, 268), (171, 291), (125, 291)])
    punti = [(160, 200), (150, 229), (154, 268)]
    v = Zampa(c, **gamba, punti=punti, fase=0.0, ampiezza=25, alzata=14, verso=1, anca=(155, 204), riposo=(154, 268), piega=-0.3)
    l = Zampa(c, **gamba, punti=punti, fase=0.5, ampiezza=25, alzata=14, verso=1, scuro=BUIO, anca=(120, 204), riposo=(126, 267), piega=-0.3)
    togli = [[(102, 210), (112, 195), (120, 196), (124, 219), (139, 219), (149, 192), (160, 190), (173, 209), (200, 211), (240, 250), (240, 292), (100, 292)]]
    return due_gambe(c, togli, v, l, [(104, 190), (190, 190), (190, 212), (170, 226), (115, 222)], scossa=1.8), \
        A / "mostri/corazza_senza_scudo/camminata.png", 71, 70


def sentinella_senza_scudo():
    c = cella(A / "mostri/originali/sentinella-tavola.jpg", 205, 1415, 244, 210)[:, ::-1].copy()
    gamba = dict(coscia=[(113, 148), (125, 134), (127, 146), (139, 149), (138, 158), (125, 172), (103, 160), (103, 153)],
                 stinco=[(100, 153), (110, 150), (118, 154), (120, 163), (124, 172), (119, 194), (100, 194), (101, 165)],
                 piede=[(82, 194), (90, 190), (100, 188), (119, 191), (117, 210), (82, 210)])
    punti = [(128, 142), (110, 161), (112, 191)]
    v = Zampa(c, **gamba, punti=punti, fase=0.0, ampiezza=22, alzata=12, verso=1, anca=(129, 141), riposo=(125, 191), piega=-0.3)
    l = Zampa(c, **gamba, punti=punti, fase=0.5, ampiezza=22, alzata=12, verso=1, scuro=BUIO, anca=(113, 141), riposo=(111, 191), piega=-0.3)
    togli = [[(95, 146), (102, 148), (109, 147), (124, 128), (128, 132), (131, 146), (150, 149), (165, 185), (165, 210), (80, 210), (80, 185)]]
    return due_gambe(c, togli, v, l, [(98, 126), (128, 126), (148, 146), (136, 158), (102, 152)], scossa=1.5), \
        A / "mostri/sentinella_senza_scudo/camminata.png", 155, 133


def gargolla():
    """Quattro zampe corte e un passo pesante: una sola zampa in aria per volta. Ogni zampa è un pezzo solo."""
    c = cella(A / "citta/originali/gargolla-tavola.jpg", 1393, 686, 372, 251)
    zampe = [  # contorno, spalla, dove poggia, riposo, fase, davanti al corpo
        ([(200, 205), (230, 205), (230, 232), (212, 251), (189, 251), (195, 232), (201, 222)], (214, 208), (205, 246), (212, 246), 0.5, False),
        ([(100, 200), (125, 198), (128, 214), (106, 222), (104, 251), (73, 251), (73, 222), (86, 206)], (112, 205), (90, 246), (112, 246), 0.75, False),
        ([(240, 200), (285, 200), (291, 230), (294, 251), (255, 251), (257, 240), (268, 233), (262, 222), (246, 214)], (266, 208), (276, 246), (270, 246), 0.0, True),
        ([(163, 186), (196, 186), (199, 206), (192, 225), (192, 251), (139, 251), (141, 240), (160, 232), (166, 212)], (180, 192), (168, 246), (170, 246), 0.25, True)]
    corpo = c.copy()
    for z in zampe:
        corpo[maschera(c.shape, z[0])] = 0
    corpo[maschera(c.shape, [(60, 214), (300, 214), (300, 251), (60, 251)])] = 0
    riempi(corpo, c, [(92, 180), (290, 180), (288, 204), (270, 214), (110, 212)])
    senza_resti(corpo)
    fr, n = [], 8
    for i in range(n):
        t = i / n
        su = np.array([0.0, 1.5 * (1 + math.cos(4 * math.pi * t))])
        tela = Image.new("RGBA", (c.shape[1] * K, c.shape[0] * K))
        for davanti in (False, True):
            if davanti:
                sposta(tela, corpo, *su)
            for q, spalla, piede, riposo, fase, primo in zampe:
                if primo == davanti:
                    dx, dy = passo(t + fase, 26, 13, 0.7)
                    posa(tela, stacca(c, q), (spalla, piede), (np.array(spalla) + su, (riposo[0] + dx, riposo[1] + dy)))
        fr.append(tela)
    return fr, A / "citta/nemici/gargolla/cammina.png", 86, 58


# Corsa di Nives, un ciclo in 12 pose: caviglia rispetto all'anca (x in avanti, y in giù) e inclinazione del piede in gradi.
CORSA_BUSTO = [-1.5, -1, -1.3, -2.2, -3.2, -4]  # quanto scende l'anca; si ripete a ogni passo
# Piede a terra: arretra a velocità costante e alla fine si stacca dal tallone. La gamba è quasi distesa: con l'anca più
# bassa le ginocchia restano piegate e sembra che corra seduta.
CORSA = [(x, 31 - b - t, g) for x, b, t, g in zip((12, 5.5, -1, -7.5, -14), CORSA_BUSTO, (0, 0, 0, 1, 3), (8, 24, 28, 44, 66))]
# Piede in aria: angoli di coscia e stinco dalla verticale. La coscia non supera i 45 gradi, altrimenti sembra una marcia
# a ginocchia alte.
CORSA += [(15.6 * math.sin(math.radians(c)) + 19.9 * math.sin(math.radians(s)),
           15.6 * math.cos(math.radians(c)) + 19.9 * math.cos(math.radians(s)), g)
          for c, s, g in ((-20, -66, 88), (-10, -82, 98), (12, -82, 90), (32, -64, 68), (44, -32, 38), (45, -8, 14), (39, 5, 4))]


BOCCHE = {}  # animazione -> bocca del fucile in ogni posa, in pixel dal punto fra i piedi


# I disegni della corsa, a pixel, ritoccati a mano in LibreSprite: busto (1 posa), gamba vicina (12), mantello (6).
# Le basi le fa strati_corsa(); i ritocchi stanno solo in questi file.
DISEGNI = A / "nives/originali"
# la gamba lontana è la stessa, un tono più scura per ogni colore della tavolozza dei ritocchi
PIU_SCURO = {0xdfae64: 0xbf8241, 0xbf8241: 0x9c6030, 0x9c6030: 0x7a4426, 0x7a4426: 0x4a2a1e, 0x4a2a1e: 0x35231c,
             0x61545f: 0x3f3642, 0x4a404c: 0x332b38, 0x332b38: 0x2a2229}
W_CORSA, H_CORSA = 66, 60


def giu(i):
    """Di quanti pixel interi scende il busto nella posa i."""
    return round((CORSA_BUSTO[i % 6] + 1) * NIVES_SCALA)


def disegni(nome):
    a = np.asarray(Image.open(DISEGNI / f"{nome}.png").convert("RGBA"))
    return [a[:, x:x + W_CORSA].copy() for x in range(0, a.shape[1], W_CORSA)]


def sopra(tela, d, y=0, dx=0):
    """Posa un disegno, spostato a pixel interi. Il colore del mantello dietro la schiena riempie solo i vuoti."""
    import componi_pose as cp
    for v, u in zip(*np.nonzero(d[..., 3])):
        if 0 <= v + y < H_CORSA and 0 <= u + dx < W_CORSA and (
                tela[v + y, u + dx, 3] == 0 or tuple(int(c) for c in d[v, u, :3]) != cp.COLORE_MANTELLO):
            tela[v + y, u + dx] = d[v, u]


def corsa_nives(nome):
    """Il busto è un disegno solo, posato a pixel interi, così non cambia da una posa all'altra; le due gambe sono lo
    stesso disegno a mezzo ciclo di distanza: se differiscono anche di poco sembra che zoppichi."""
    import componi_pose as cp
    busto, gambe, manto = disegni("corsa-busto")[0], disegni("corsa-gambe"), disegni("corsa-manto")
    lontane = []
    for g in gambe:
        c = (g[..., 0].astype(int) << 16) | (g[..., 1].astype(int) << 8) | g[..., 2]
        s = g.copy()
        for da, a in PIU_SCURO.items():
            s[c == da, :3] = (a >> 16, (a >> 8) & 255, a & 255)
        lontane.append(s)
    if nome == "corsa_su":
        busto[:33] = 0  # resta la falda; il busto che mira in alto è busto-su.png
    fr, BOCCHE[nome] = [], []
    for i in range(12):
        t = np.zeros((H_CORSA, W_CORSA, 4), np.uint8)
        sopra(t, lontane[(i + 6) % 12], 0, 1)
        sopra(t, manto[i % 6], giu(i))
        sopra(t, gambe[i])
        sopra(t, busto, giu(i))
        x, y = 61.5, 24.5 + giu(i)
        if nome == "corsa_su":
            im = Image.fromarray(t)
            x, y = cp.posa_busto(im, 32, 33 + giu(i))
            t = np.asarray(im).copy()
        BOCCHE[nome].append([round(x - W_CORSA / 2, 1), round(H_CORSA - y, 1)])
        fr.append(chiudi_fessure(t))
    if nome == "corsa_spara":
        lato = (98 - W_CORSA) // 2
        fr = con_vampata([np.pad(f, ((0, 0), (lato, lato), (0, 0))) for f in fr], 98, H_CORSA)
    return fr, A / f"nives/{nome}.png", fr[0].shape[1], H_CORSA


def chiudi_fessure(f):
    """Riempie col vicino più scuro i buchi di due o tre pixel fra cintura e coscia, che in corsa lampeggerebbero."""
    et, n = nd.label(f[..., 3] == 0)
    for k in range(1, n + 1):
        buco = et == k
        if buco.sum() <= 3:
            vicini = f[nd.binary_dilation(buco) & (f[..., 3] > 0)]
            f[buco] = vicini[np.argmin(vicini[:, :3].astype(int).sum(1))]
    return f


def strati_corsa(cartella):
    """Le basi dei disegni della corsa, staccate dalla tavola, mosse e ridotte: da qui è partito il ritocco a mano.
    Serve solo se si cambia la falcata: riscrive i disegni non ritoccati nella cartella indicata."""
    s, W, H = NIVES_SCALA, W_CORSA, H_CORSA
    c = cella(DISEGNI / "nives-pose-intermedie.png", 265, 18, 120, 115, bordo=True)
    pezzi = [stacca(c, q) for q in (
        [(48, 66), (62, 64), (66, 76), (66, 84), (60, 86), (52, 80), (45, 76)],
        [(59, 81), (66, 76), (71, 80), (71, 88), (75, 100), (69, 104), (62, 92), (58, 87)],
        [(68, 98), (74, 99), (82, 95), (86, 98), (83, 103), (72, 110), (66, 104)])]
    anca, gin, cav = np.array((56.0, 69.0)), np.array((66.0, 81.0)), np.array((72.0, 100.0))
    l1, l2 = np.hypot(*(gin - (55, 70))), np.hypot(*(cav - gin))
    pezzo_manto = stacca(c, [(0, 42), (39, 36), (40, 73), (30, 73), (0, 68)])
    corpo = c.copy()
    for q in ([(0, 75), (38, 74), (48, 74), (54, 69), (57, 63), (64, 62), (68, 72), (90, 90), (90, 115), (0, 115)],
              [(0, 42), (33, 36), (33, 73), (0, 73)]):
        corpo[maschera(c.shape, q)] = 0
    senza_resti(corpo, 150)
    y1 = 69 + 31 + 7.5
    x0 = 79 - 11.5 / s - W / 2 / s

    def tela():
        return Image.new("RGBA", (c.shape[1] * K, c.shape[0] * K))

    def ridotto(t):
        q = (x0 * K, (y1 - H / s) * K, (x0 + W / s) * K, y1 * K)
        t = t.transform((round(W / s * K), round(H / s * K)), Image.EXTENT, q, Image.NEAREST)
        a = np.asarray(t.convert("RGBa").resize((W, H), Image.BOX).convert("RGBA")).copy()
        a[a[..., 3] < 115] = 0
        a[a[..., 3] > 0, 3] = 255
        return a

    t = tela()
    sposta(t, corpo, 0, -1)
    fogli = {"corsa-busto": [ridotto(t)], "corsa-gambe": [], "corsa-manto": []}
    for i in range(12):
        t = tela()
        x, y, g = CORSA[i]
        h = anca + (0, giu(i) / s - 1)
        a = anca + (x, y + CORSA_BUSTO[i % 6])
        r, g = ginocchio(h, a, l1, l2, -1), math.radians(g)
        posa(t, pezzi[2], (cav, cav + (10, 0)), (a, a + np.array([math.cos(g), math.sin(g)]) * 10))
        posa(t, pezzi[1], (gin, cav), (r, a))
        posa(t, pezzi[0], ((55, 70), gin), (h, r))
        fogli["corsa-gambe"].append(ridotto(t))
    for i in range(6):
        t = tela()
        onda = math.radians(5) * math.sin(2 * math.pi * (i / 6 + 0.1))
        largo = 1 + 0.05 * math.cos(2 * math.pi * i / 6)
        perno = np.array((40.0, 46.0))
        e = np.array([-math.cos(onda), math.sin(onda)]) * 36 * largo
        posa(t, pezzo_manto, (perno, perno - (36, 0)), (perno - (0, 1), perno - (0, 1) + e))
        fogli["corsa-manto"].append(ridotto(t))
    for n, f in fogli.items():
        Image.fromarray(np.concatenate(f, 1)).save(Path(cartella) / f"{n}.png")


def vampate():
    """Le vampate disegnate nella corsa che spara della tavola, ciascuna col suo attacco alla bocca del fucile."""
    import componi_pose as cp
    s = cp.rs.ALTEZZA_IN_PIEDI / 132
    out = []
    for f in cp.rs.leggi_tavole()["corsa_spara"][0]:
        a = np.array(cp.rs.scala(f, s)).astype(int)
        v = (a[..., 3] > 0) & (a[..., 0] > 200) & (a[..., 1] > 95)
        v[:, :a.shape[1] - 17] = False
        et, n = nd.label(nd.binary_dilation(v))
        if not n:
            continue
        ys, xs = np.nonzero(v & (et == 1 + int(np.argmax(nd.sum(v, et, range(1, n + 1))))))
        r = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1].astype(np.uint8)
        r[~v[ys.min():ys.max() + 1, xs.min():xs.max() + 1]] = 0
        out.append((r, int(round(np.median(ys[xs <= xs.min() + 2]) - ys.min()))))
    return out


def con_vampata(fr, W, H):
    v = vampate()
    for i, f in enumerate(fr):
        r, attacco = v[i % len(v)]
        x, y = BOCCHE["corsa_spara"][i]
        t = Image.fromarray(f)
        t.alpha_composite(Image.fromarray(r), (int(round(W / 2 + x)), int(round(H - y - attacco))))
        fr[i] = np.asarray(t).copy()
    return fr


SPECIE = {f.__name__: f for f in (mantide, scorpione, corazza, corazza_senza_scudo, sentinella, sentinella_senza_scudo, gargolla)}
FPS_NIVES = {"corsa": 18, "corsa_salita": 16, "corsa_spara": 18, "corsa_su": 18}
SPECIE.update({n: (lambda n=n: corsa_nives(n)) for n in FPS_NIVES})


def registra(file, nome, n, W, H):
    """Aggiorna il numero di fotogrammi nel manifesto della striscia (la Mantide lo ricava dalla larghezza)."""
    for man in (file.parent / "animazioni.json", file.parent.parent / "animazioni.json"):
        if not man.exists():
            continue
        testo = man.read_text()
        d = json.loads(testo)
        if nome in FPS_NIVES:
            d[nome].update(fotogrammi=n, larghezza=W, altezza=H, fps=FPS_NIVES[nome])
            if "bocche" in d[nome]:
                d[nome]["bocche"] = BOCCHE[nome]
        else:
            d[file.parent.name]["animations"][file.stem]["frames"] = n
        man.write_text(json.dumps(d, indent=1, ensure_ascii=False) + ("\n" if testo.endswith("\n") else ""))
        return


def main(nomi, uscita=None):
    for nome in nomi or SPECIE:
        tele, file, W, H = SPECIE[nome]()
        tav = tavolozza_di(file)
        if nome == "gargolla":  # pietra grigia: i pochi beige della striscia macchierebbero il corpo
            tav = tav[tav[:, 0].astype(int) - tav[:, 2] < 25]
        fr = tele if nome in FPS_NIVES else [riduci(t, W, H, tav) for t in tele]
        dove = Path(uscita) / f"{nome}.png" if uscita else file
        Image.fromarray(np.concatenate(fr, 1)).save(dove)
        if not uscita:
            registra(file, nome, len(fr), W, H)
        print(nome, len(fr), W, H, "colori", len(tav), "->", dove)


if __name__ == "__main__":
    arg = sys.argv[1:]
    fuori = arg.pop(0)[2:] if arg and arg[0].startswith("-o") else None
    if arg == ["strati_corsa"]:
        strati_corsa(fuori or ".")
    else:
        main(arg, fuori)
