"""Cielo della Salina: dalla GIF di Francesco (un ciclo di 3 secondi che ripartiva di colpo) alle tavole con cui il
gioco muove le nuvole senza mai ricominciare (shaders/cielo_salina.gdshader).

Uso: python3 tools/cielo_salina.py. Poi: godot --headless --path . --import
Scrive in assets/a_1_salina/fondali/cielo/:
- sgombro.png: il cielo col sole intero, senza nuvole
- nuvole.png: le strisce lontane del primo fotogramma (si ripetono ogni 640 pixel)
- cumuli.png: le nuvole gonfie degli ultimi fotogrammi (si ripetono ogni 1280 pixel)
  In queste due l'alfa non è l'opacità: dice quanto un pixel è interno alla nuvola (basso sul bordo). Il gioco toglie
  e rimette i pixel piu esterni, così le nuvole si sfilacciano e si rigonfiano.
- davanti.png: rosso = la terra, davanti alle nuvole; verde = le stelle
"""
import numpy as np
from PIL import Image
from scipy import ndimage as nd

from cieli_mossi import RADICE, dietro

FUORI = RADICE / "a_1_salina/fondali/cielo"
SOLE = (494, 261, 59)
ALONE = 150  # raggio del bagliore
TERRA = 332


def fotogramma(gif, i):
    gif.seek(i)
    f = gif.convert("RGB").quantize(colors=64, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    return np.asarray(f.convert("RGB")).astype(float)


def interno(m):
    """Da 0,15 sul bordo a 1 dentro la nuvola, con un po' di grana perché il bordo non si ritiri come un righello."""
    largo = np.tile(m, (1, 3))
    d = nd.distance_transform_edt(np.pad(largo, 1))[1:-1, 1:-1]
    grana = nd.gaussian_filter(np.random.default_rng(7).normal(size=m.shape), (0.8, 2.5), mode="wrap")
    v = np.clip(0.15 + d[:, m.shape[1]:2 * m.shape[1]] / 7.0 + grana * 0.5, 0.12, 1.0)
    return np.where(m, v, 0.0)


def pulisci(m, minimo):
    lab, n = nd.label(m, np.ones((3, 3)))
    return m & (nd.sum(m, lab, range(n + 1))[lab] >= minimo)


def salva(rgb, alfa, nome):
    fuori = np.dstack([rgb, alfa * 255.0])
    fuori[alfa == 0] = 0
    Image.fromarray(fuori.clip(0, 255).astype(np.uint8)).save(FUORI / nome, optimize=True)


def chiudi(m, forma, bordo):
    return nd.binary_closing(np.pad(m, 8, mode=bordo), forma)[8:-8, 8:-8]


def scarti(a, fondo, lato=5, modo="nearest"):
    d = a - fondo
    return np.abs(np.dstack([nd.uniform_filter(d[..., c], lato, mode=modo) for c in range(3)])).max(-1), d


def main():
    gif = Image.open(RADICE / "a_1_salina/fondali/originali/cielo.gif")
    a, z = fotogramma(gif, 0), fotogramma(gif, gif.n_frames - 1)
    h, w, _ = a.shape
    yy, xx = np.mgrid[:h, :w]
    sx, sy, sr = SOLE
    dist = np.hypot(xx - sx, yy - sy)

    # il cielo senza nuvole: prima lontano dal sole, poi bagliore e disco
    libero = (yy < TERRA) & (dist > ALONE)
    fondo = dietro(a, libero)
    for _ in range(5):
        fondo = dietro(a, libero & (np.abs(a - fondo).max(-1) < 14))
    # il bagliore: a ogni distanza dal centro quanto il cielo schiarisce (mediana, così le nuvole non contano), più
    # forte in alto, dove il cielo è scuro
    def bagliore(dove):
        v = np.zeros((ALONE + 1, 3))
        for q in range(sr + 2, ALONE):
            v[q] = np.median((a - fondo)[(dist.astype(int) == q) & dove], axis=0)
        v[:sr + 2] = v[sr + 2]
        sfuma = np.clip((ALONE - np.arange(ALONE + 1)) / 30.0, 0, 1)[:, None]
        return (nd.gaussian_filter1d(v, 3, axis=0, mode="nearest") * sfuma)[np.minimum(dist, ALONE).astype(int)]
    su = np.clip((sy - 5 - yy) / 50.0, 0, 1)[..., None]
    fondo = fondo + bagliore((yy < sy - 40) & (np.abs(xx - sx) < 110)) * su + bagliore((yy > sy - 5) & (yy < TERRA)) * (1 - su)
    disco = dist < sr
    chiaro = np.median(a[(dist < sr * 0.8) & (yy < sy - sr * 0.45)], axis=0)
    fondo[disco] = chiaro
    terra = yy >= TERRA
    scura = a.mean(-1) < 90
    davanti = terra & scura

    # dove il primo fotogramma ha nuvole (le prove si fanno sull'immagine ripetuta: il bordo destro continua nel sinistro)
    morbido, d = scarti(a, fondo, modo="wrap")
    m = (morbido > 7) & (np.abs(d).max(-1) > 5) & ~davanti & (yy < 305) & ~disco
    m &= ~((np.abs(xx - sx) < 78) & (yy > sy - 112) & (yy < sy - sr + 20) & (d[..., 0] > -12))  # il bagliore sopra il sole
    m = pulisci(chiudi(m, np.ones((3, 5)), "wrap") & ~davanti, 60)

    # il cielo sgombro tiene la retinatura della tavola; sotto le nuvole la si riprende dalla stessa riga, un po' più in là
    sporco = nd.binary_dilation(m, np.ones((7, 31))) & ~davanti & ~disco
    # anche le code sottili, troppo piccole per essere nuvole: di riga in riga, ciò che resta scostato dal cielo
    coda = np.abs(np.dstack([nd.uniform_filter1d(d[..., q], 9, axis=1, mode="wrap") for q in range(3)])).max(-1) > 9
    coda &= ~((np.abs(xx - sx) < 90) & (yy > sy - 92) & (yy < sy))
    sporco |= nd.binary_dilation(coda, np.ones((1, 9))) & ~davanti & ~disco & (yy > 90)
    sgombro = np.where(davanti[..., None] | ~sporco[..., None], a, fondo)
    resta = sporco.copy()
    for k in sorted(range(-300, 301, 6), key=abs):
        x = (xx + k) % w
        buona = resta & ~sporco[yy, x] & (dist > sr + 2) & (np.abs(x - sx) > 95)
        sgombro[buona] = (a[yy, x] - fondo[yy, x] + fondo)[buona]
        resta &= ~buona
    # l'orlo del disco: il colore che il bagliore ha poco più in fuori, sullo stesso raggio
    orlo = (dist >= sr) & (dist <= sr + 5)
    fuori = (sr + 6.5) / np.maximum(dist, 1)
    sgombro[orlo] = sgombro[(sy + (yy - sy) * fuori).round().astype(int).clip(0, h - 1), (sx + (xx - sx) * fuori).round().astype(int).clip(0, w - 1)][orlo]
    sgombro[disco] = chiaro

    # strisce lontane: quelle tagliate dal sole si tolgono, e al loro posto si ripetono intere quelle più a sinistra
    rgb = a.copy()
    lab, n = nd.label(np.hstack([m, m]), np.ones((3, 3)))
    intere = np.zeros((h, w), bool)
    copie = []
    for q, (r, c) in enumerate(nd.find_objects(lab), 1):
        if c.start >= w:
            continue
        g, x = np.nonzero(lab == q)
        x = x % w
        if r.stop > sy - sr and ((x > sx - sr - 8) & (x < sx + sr + 8)).any():
            continue
        if r.stop < 90 or (c.stop > w - 2 and r.start > 225):  # fuori vista; velo che sul bordo resterebbe mozzo
            continue
        intere[g, x] = True
        if r.start > sy - sr and c.start > 60 and c.stop < 300:
            copie.append((g, x))
    for g, x in copie:
        if not intere[g, x + 245].any():
            intere[g, x + 245] = True
            rgb[g, x + 245] = a[g, x]
    salva(rgb, interno(intere), "nuvole.png")

    # cumuli: ciò che l'ultimo fotogramma ha in più del cielo sgombro
    morbido, d = scarti(z, fondo, 3)
    piu = (morbido > 9) & (d[..., 1] > 3)
    def ritaglia(x0, y0, x1, y1):
        q = nd.binary_fill_holes(chiudi(piu[y0:y1, x0:x1], np.ones((3, 3)), "edge"))
        lab, n = nd.label(q)
        q = lab == 1 + np.argmax(nd.sum(q, lab, range(1, n + 1)))  # solo la nuvola, non le strisce accanto
        return z[y0:y1, x0:x1], q
    alta, q_alta = ritaglia(0, 105, 152, 147)
    media, q_media = ritaglia(150, 158, 420, 210)
    # la nuvola alta nella GIF è tagliata dal bordo: il fianco che manca è il rovescio di quello destro, più corto,
    # preso da dove la nuvola ha la stessa altezza che ha sul taglio
    alto = q_alta.sum(0)
    da = 50 + np.argmin(np.abs(alto[50:110] - alto[0]))
    idx = np.linspace(alta.shape[1] - 1, da, int((alta.shape[1] - da) * 0.8)).astype(int)
    alta = np.concatenate([alta[:, idx], alta], 1)
    q_alta = np.concatenate([q_alta[:, idx], q_alta], 1)
    L = 1280
    c_rgb, c_m = np.zeros((h, L, 3)), np.zeros((h, L), bool)

    def metti(img, q, x, y, scala=1.0, rovescio=False):
        if rovescio:
            img, q = img[:, ::-1], q[:, ::-1]
        ny, nx = (np.arange(int(n * scala)) / scala for n in q.shape)
        img, q = img[ny.astype(int)][:, nx.astype(int)], q[ny.astype(int)][:, nx.astype(int)]
        r, c = np.nonzero(q)
        c_rgb[r + y, (c + x) % L] = img[r, c]
        c_m[r + y, (c + x) % L] = True

    metti(media, q_media, 150, 158)
    metti(alta, q_alta, 470, 105)
    metti(media, q_media, 800, 170, 0.62, True)
    metti(alta, q_alta, 1010, 118, 0.7, True)
    salva(c_rgb, interno(c_m), "cumuli.png")

    # stelle: i puntini chiari in alto
    luce = z.mean(-1)
    st = (luce - nd.median_filter(luce, 7) > 9) & (yy < 125) & ~nd.binary_dilation(piu & (morbido > 9) & (yy > 100), iterations=2)
    lab, n = nd.label(st, np.ones((3, 3)))
    st &= (nd.sum(st, lab, range(n + 1))[lab] <= 9)
    Image.fromarray(np.dstack([davanti, st, np.zeros_like(st)]).astype(np.uint8) * 255).save(FUORI / "davanti.png", optimize=True)
    Image.fromarray(sgombro.clip(0, 255).astype(np.uint8)).save(FUORI / "sgombro.png", optimize=True)


if __name__ == "__main__":
    main()
