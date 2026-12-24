#!/usr/bin/env python3
"""Compone le pose di tiro che mancano nelle tavole e misura dove sta la bocca del fucile.

Le tavole di Francesco hanno le cinque mire da ferma e la corsa che spara in orizzontale, ma non
la corsa con mira in diagonale, il tiro in aria e il tiro da accovacciata. Qui si uniscono il busto
di una mira e le gambe (con il mantello) di un'altra posa, all'altezza della cintura:
  mira (su-avanti)      gambe di "spara", busto proteso del salto
  aria                  2 gambe del salto (in salita, in caduta) x 5 mire (avanti, su-avanti, su, giu-avanti, giu)
  accovacciata          ginocchio a terra della "raccolta", busto con mira avanti
Poi scrive in animazioni.json, per ogni fotogramma di tiro, "bocche": [x, y] in pixel dal punto
fra i piedi (x avanti, y in alto). Il gioco fa nascere lì i colpi.

Va lanciato per ultimo: ritaglia_sprite.py, ritaglia_pose.py, componi_pose.py.
"""
import json
import numpy as np
from PIL import Image
import ritaglia_sprite as rs

OUT = rs.OUT
# cintura (x, y) nei fotogrammi alla misura originale
CINTURA_MIRA = [(42, 69), (45, 69), (47, 97), (47, 69)]
CINTURA_CORSA = [  # nell'ordine della tavola
    (60, 63), (64, 63), (63, 63), (64, 63), (63, 62), (68, 63), (65, 62), (62, 63)]
CINTURA_SALTO = {1: (58, 67), 2: (60, 63)}
CINTURA_GINOCCHIO = (52, 62)
# punta del fucile nelle mire, alla misura originale
PUNTA_MIRA = [(106, 47), (99, 21), (67, 1), (103, 93)]


def busto(mira, k):
    """Il busto di una mira, senza il mantello e senza le gambe."""
    a = np.array(mira).copy()
    cx, cy = CINTURA_MIRA[k]
    yy, xx = np.mgrid[:a.shape[0], :a.shape[1]]
    tieni = (yy <= cy + 2) & (xx >= cx - 24)
    if k == 2:  # il braccio sinistro pende lungo il fianco
        tieni |= (xx >= cx - 38) & (xx < cx - 14) & (yy <= cy + 14)
    if k == 3:  # il fucile scende sotto la cintura
        tieni |= (xx - cx >= 14) & (yy < 97) & (yy - cy < (xx - cx - 14) * 0.9 + 14)
    a[~tieni] = 0
    return a


# Il busto proteso che mira in su-avanti, uno solo per la corsa, il salto e la posa da ferma: la prima posa del salto,
# ridotta alla misura del gioco e ridisegnata a mano, pixel per pixel, in LibreSprite. Si ritocca nel file, non qui.
BUSTO_SU = f"{OUT}/originali/busto-su.png"
CINTURA_BUSTO, PUNTA_BUSTO = (28, 31), (56, 5)  # pixel del disegno: fibbia della cintura e bocca del fucile
COLORE_MANTELLO = (0x5E, 0x46, 0x34)  # l'attacco del mantello, che va dietro a quello della posa
CINTURA_SPARA = (62, 69)  # la terza posa di "spara", senza vampata
NIENTE = (np.zeros((4, 4, 4), np.uint8), (2, 2), (2, 2))  # un busto vuoto, dove poi va quello ridisegnato


def posa_busto(im, x, y):
    """Posa il busto ridisegnato con la cintura nel punto (x, y) dell'immagine. Ritorna la bocca del fucile."""
    b = np.array(Image.open(BUSTO_SU).convert("RGBA"))
    ox, oy = int(np.floor(x)) - CINTURA_BUSTO[0], int(np.floor(y)) - CINTURA_BUSTO[1]
    a = np.array(im)
    for v, u in zip(*np.nonzero(b[..., 3])):
        py, px = v + oy, u + ox
        if 0 <= py < a.shape[0] and 0 <= px < a.shape[1] and (a[py, px, 3] == 0 or tuple(b[v, u, :3]) != COLORE_MANTELLO):
            a[py, px] = b[v, u]
    im.paste(Image.fromarray(a))
    return PUNTA_BUSTO[0] + ox + 0.5, PUNTA_BUSTO[1] + oy + 0.5


def busto_nella_striscia(nome, i, man):
    """Nel fotogramma i, montato con NIENTE, la "bocca" indica la cintura: ci mette il busto e la bocca vera."""
    d = man[nome]
    w, h = d["larghezza"], d["altezza"]
    st = Image.open(f"{OUT}/{nome}.png").convert("RGBA")
    f = st.crop((i * w, 0, (i + 1) * w, h))
    x, y = d["bocche"][i]
    px, py = posa_busto(f, w / 2 + x, h - y)
    st.paste(f, (i * w, 0))
    st.save(f"{OUT}/{nome}.png")
    d["bocche"][i] = [round(px - w / 2, 1), round(h - py, 1)]


def mira_su(posa, s, man):
    """Da ferma: il busto proteso sulle gambe divaricate di chi spara, al posto della mira diagonale diritta."""
    tela, cx, cintura, piedi = posa
    d = man["mira"]
    st = Image.open(f"{OUT}/mira.png").convert("RGBA")
    w, h, n = d["larghezza"], d["altezza"], d["fotogrammi"]
    x0, y0, x1, _ = tela.getbbox()
    lati = max(cx - x0, x1 - cx, 68) + 2
    disegno = rs.scala(tela.crop((cx - lati, y0 - 2, cx + lati, piedi)), s)
    largo = max(w, disegno.width + disegno.width % 2)
    nuova = Image.new("RGBA", (largo * n, h))
    for i in range(n):
        if i != 1:
            nuova.paste(st.crop((i * w, 0, (i + 1) * w, h)), (i * largo + (largo - w) // 2, 0))
    nuova.alpha_composite(disegno, (largo + (largo - disegno.width) // 2, h - disegno.height))
    nuova.save(f"{OUT}/mira.png")
    d["larghezza"] = largo
    return [round((cintura[0] - cx) * s, 1), round((piedi - cintura[1]) * s, 1)]


def busto_giu(mira):
    """Mira dritta in basso: il fucile della mira diagonale, ruotato intorno alla mano."""
    a = busto(mira, 3)
    yy, xx = np.mgrid[:a.shape[0], :a.shape[1]]
    ax, ay = 57.0, 57.0
    d = np.array([103 - ax, 94 - ay])
    lung = np.hypot(*d)
    d /= lung
    t = (xx - ax) * d[0] + (yy - ay) * d[1]
    n = (xx - ax) * -d[1] + (yy - ay) * d[0]
    canna = (t > 1) & (n > -9) & (n < 13)
    fucile = a.copy()
    fucile[~canna] = 0
    a[canna] = 0
    grande = Image.new("RGBA", (200, 200))
    grande.paste(Image.fromarray(fucile), (40, 40))
    gradi = 90 - np.degrees(np.arctan2(d[1], d[0]))
    giro = grande.rotate(-gradi, Image.BICUBIC, center=(40 + ax, 40 + ay))
    base = Image.new("RGBA", (200, 200))
    base.paste(Image.fromarray(a), (40, 40))
    base.alpha_composite(giro)
    punta = (40 + ax, 40 + ay + lung)
    return np.array(base), (40 + CINTURA_MIRA[3][0], 40 + CINTURA_MIRA[3][1]), punta


def unisci(gambe, cint_g, alto, cint_a, punta, mantello=22, ginocchio=False):
    """Sotto la cintura le gambe (e dietro il loro mantello), sopra il busto. Ritorna immagine, asse x, punta."""
    g = np.array(gambe).copy()
    yy, xx = np.mgrid[:g.shape[0], :g.shape[1]]
    gx, gy = cint_g
    g[~((yy >= gy) | ((xx < gx - mantello) & (yy > gy - 24)))] = 0
    if not ginocchio:
        g[(xx > gx + 17) & (yy < gy + 9)] = 0  # avanzi del fucile della posa di partenza
    L = 320
    tela = Image.new("RGBA", (L, L))
    ox, oy = 150 - gx, 150 - gy
    tela.alpha_composite(Image.fromarray(g), (ox, oy))
    bx, by = 150 - cint_a[0], 150 - cint_a[1]
    tela.alpha_composite(Image.fromarray(alto), (bx, by))
    # via le briciole staccate (scintille delle pose vicine)
    t = np.array(tela)
    et, _ = rs.ndimage.label(t[..., 3] > 0, np.ones((3, 3)))
    t[et != np.bincount(et[et > 0]).argmax()] = 0
    tela = Image.fromarray(t)
    return tela, 150, (punta[0] + bx, punta[1] + by), oy + g.shape[0]


def striscia(nome, pezzi, s, man, fps, ciclo):
    """pezzi: (tela, asse x, punta, y dei piedi). Allinea l'asse al centro e i piedi in basso."""
    lati, alti = 0, 0
    for tela, cx, punta, piedi in pezzi:
        x0, y0, x1, _ = tela.getbbox()
        lati = max(lati, cx - x0, x1 - cx)
        alti = max(alti, piedi - y0)
    lati, alti = lati + 2, alti + 2
    fr, bocche = [], []
    for tela, cx, punta, piedi in pezzi:
        f = tela.crop((cx - lati, piedi - alti, cx + lati, piedi))
        fr.append(rs.scala(f, s))
        bocche.append([round((punta[0] - cx) * s, 1), round((piedi - punta[1]) * s, 1)])
    w, h = fr[0].size
    st = Image.new("RGBA", (w * len(fr), h))
    for i, f in enumerate(fr):
        st.paste(f, (i * w, 0))
    st.save(f"{OUT}/{nome}.png")
    man[nome] = {"fotogrammi": len(fr), "larghezza": w, "altezza": h, "fps": fps, "ciclo": ciclo, "sfera": False, "bocche": bocche}


def misura_bocche(nome, man, su=()):
    """Bocca del fucile nelle strisce già pronte: la punta della figura, oppure l'inizio della vampata."""
    d = man[nome]
    st = np.array(Image.open(f"{OUT}/{nome}.png").convert("RGBA")).astype(int)
    w, h = d["larghezza"], d["altezza"]
    bocche = []
    for i in range(d["fotogrammi"]):
        f = st[:, i * w:(i + 1) * w]
        pieno = f[..., 3] > 0
        if i in su:
            y = int(np.nonzero(pieno.any(1))[0][0])
            x = float(np.mean(np.nonzero(pieno[y + 1])[0]))
        else:
            vampa = pieno & (f[..., 0] > 235) & (f[..., 1] > 150)
            vampa[:, :w // 2 + 14] = False
            if vampa.sum() > 12:
                col = np.nonzero(vampa.sum(0) >= 3)[0]
                x = float(col[0])
                y = float(np.median(np.nonzero(vampa[:, col[0]:col[0] + 4].any(1))[0]))
            else:
                # la punta: la colonna più avanzata con almeno tre pixel (il fumo è più rado)
                et, _ = rs.ndimage.label(pieno, np.ones((3, 3)))
                corpo = et == np.bincount(et[et > 0]).argmax()
                x = float(np.nonzero(corpo.any(0))[0][-1])
                y = float(np.mean(np.nonzero(corpo[:, int(x) - 1])[0]))
        bocche.append([round(x - w / 2, 1), round(h - y, 1)])
    d["bocche"] = bocche


def main():
    F = rs.leggi_tavole()
    man = json.load(open(f"{OUT}/animazioni.json"))
    s = rs.ALTEZZA_IN_PIEDI / 132.0  # Nives in piedi è alta 132 pixel nella tavola delle mire
    mire = F["mira"][0]
    alti = [(busto(mire[k], k), CINTURA_MIRA[k], PUNTA_MIRA[k]) for k in range(4)]
    alti.append(busto_giu(mire[3]))
    alti[1] = NIENTE
    cintura_mira = mira_su(unisci(F["spara"][0][2], CINTURA_SPARA, *alti[1]), s, man)
    man["corsa_su"]["bocche"] = []  # la monta rimonta_passi.py, con le gambe della corsa
    salto = F["salto"][0]
    striscia("aria", [unisci(salto[g], CINTURA_SALTO[g], *alti[k]) for g in (1, 2) for k in range(5)], s, man, 1, False)
    for i in (1, 6):
        busto_nella_striscia("aria", i, man)
    ginocchio = np.array(F["raccolta"][0][0]).copy()
    ginocchio[:82, 92:] = 0  # la canna del fucile della vecchia posa
    ginocchio[:, 99:] = 0
    # il busto si abbassa di otto pixel dentro le gambe: la posa è più raccolta
    alto, (cx, cy), punta = alti[0]
    striscia("accovacciata", [unisci(ginocchio, CINTURA_GINOCCHIO, alto, (cx, cy - 8), punta, mantello=24, ginocchio=True)], s, man, 1, False)
    misura_bocche("mira", man, su=(2,))
    man["mira"]["bocche"][1] = cintura_mira
    busto_nella_striscia("mira", 1, man)
    misura_bocche("spara", man)
    misura_bocche("corsa_spara", man)
    json.dump(man, open(f"{OUT}/animazioni.json", "w"), indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main()
