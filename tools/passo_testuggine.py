"""La camminata della Testuggine della Frana, montata dalla posa in piedi (ultimo fotogramma del risveglio).

Uso: python3 tools/passo_testuggine.py     (dopo tools/prepara_montagna.py)

Le zampe sono colonne tozze: invece di ruotarle, che alla misura del gioco le impasterebbe, ogni riga di pixel scorre di lato
quanto serve (l'attacco resta fermo, il piede fa tutto il passo) e per alzare il piede si tolgono righe a metà zampa.
Nessun pixel viene sfumato e i colori restano quelli della tavola. Scrive testuggine/cammina.png e la sua voce nel manifesto.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

from rimonta_passi import maschera, passo, scurisci

DOVE = Path(__file__).resolve().parent.parent / "assets/b_1_montagna/testuggine"
W, H, N = 146, 121, 8
AMPIEZZA, ALZATA, APPOGGIO = 11, 6, 0.6  # strada in un ciclo: 2 * 11 / 0,6 = 37 pixel (scripts/passo.gd)
PIEDE = 8  # righe del piede, che scorrono insieme

# contorno, riga dell'attacco, riga della pianta, fase. Passo lento a quattro tempi: posteriore, anteriore dello stesso lato, poi l'altro
ZAMPE = {
    "dietro_vicina": ([(109, 91), (114, 86), (120, 82), (125, 82), (126, 92), (135, 104), (135, 116), (110, 116), (113, 108), (109, 100)], 84, 115, 0.0),
    "davanti_vicina": ([(60, 90), (63, 83), (68, 79), (76, 79), (80, 86), (81, 100), (84, 102), (85, 118), (85, 120), (60, 120), (60, 110), (63, 108), (60, 100)], 80, 119, 0.25),
    "davanti_lontana": ([(24, 85), (31, 85), (38, 92), (39, 97), (36, 99), (35, 115), (9, 115), (9, 110), (14, 100), (18, 88)], 85, 114, 0.75),
}


def fila(pezzo, alto, basso, dx, su, giu):
    """La zampa col piede spostato di `dx` e alzato di `su`; l'attacco segue il corpo, sceso di `giu`."""
    fuori = np.zeros_like(pezzo)
    y0, y1 = alto + giu, basso - su
    meta0, meta1 = alto, basso - PIEDE
    for y in range(y0, y1 + 1):
        if y > y1 - PIEDE:
            fonte, q = y + su, 1.0
        else:
            q = (y - y0) / max(y1 - PIEDE - y0, 1)
            fonte = round(meta0 + q * (meta1 - meta0))
        s = round(dx * q)
        riga = pezzo[fonte]
        xs = np.nonzero(riga[:, 3])[0]
        xs = xs[(xs + s >= 0) & (xs + s < W)]
        fuori[y, xs + s] = riga[xs]
    return fuori


def sopra(tela, pezzo, dy=0):
    p = np.roll(pezzo, dy, 0)
    m = p[..., 3] > 0
    tela[m] = p[m]


def main():
    c = np.asarray(Image.open(DOVE / "risveglio.png").convert("RGBA").crop((W * 4, 0, W * 5, H))).copy()
    c[c[..., 3] < 128] = 0
    corpo = c.copy()
    pezzi = {}
    for nome, (bordo, *_ ) in ZAMPE.items():
        m = maschera(c.shape, bordo)
        pezzi[nome] = np.where(m[..., None], c, 0).astype(np.uint8)
        corpo[m] = 0
    corpo[102:, 82:97] = 0  # il moncone della posteriore lontana
    # il ventre dietro le zampe vicine: si prolungano le righe che si vedono ai lati
    davanti = maschera(c.shape, ZAMPE["davanti_vicina"][0])
    for y in range(78, 102):
        for x in np.nonzero(davanti[y])[0]:
            corpo[y, x] = corpo[y, 58 - (x % 4) if x < 71 else 86 + (x % 4)] if y < 101 else c[101, 58]
    dietro = maschera(c.shape, ZAMPE["dietro_vicina"][0])
    for y in range(82, 97):
        for x in np.nonzero(dietro[y])[0]:
            if x < 122 - max(y - 88, 0) * 1.4:
                corpo[y, x] = c[89, 105]
    # la posteriore lontana è quella vicina in ombra, più in alto e mezza nascosta dal ventre
    lontana = np.roll(scurisci(pezzi["dietro_vicina"], (0.6, 0.55, 0.68)), (-4, -22), (0, 1))
    fr = []
    for i in range(N):
        t = i / N
        giu = 1 if i % 4 in (1, 2) else 0
        tela = np.zeros_like(c)

        def zampa(nome, pezzo, alto, basso, fase):
            dx, dy = passo(t + fase, AMPIEZZA, ALZATA, APPOGGIO)
            sopra(tela, fila(pezzo, alto, basso, dx, round(-dy), giu))

        zampa("dietro_lontana", lontana, 80, 111, 0.5)
        zampa("davanti_lontana", pezzi["davanti_lontana"], *ZAMPE["davanti_lontana"][1:])
        sopra(tela, corpo, giu)
        for nome in ("dietro_vicina", "davanti_vicina"):
            zampa(nome, pezzi[nome], *ZAMPE[nome][1:])
        fr.append(tela)
    Image.fromarray(np.concatenate(fr, 1)).save(DOVE / "cammina.png")
    man = DOVE / "animazioni.json"
    d = json.loads(man.read_text())
    d["testuggine"]["animations"]["cammina"] = {"file": "testuggine/cammina.png", "frames": N, "fps": 18, "loop": True, "frame_w": W, "frame_h": H}
    man.write_text(json.dumps(d, indent=1))


if __name__ == "__main__":
    main()
