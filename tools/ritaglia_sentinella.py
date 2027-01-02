"""Ritaglia la tavola della Sentinella di Sale (boss intermedio del livello 1).

Uso: python3 ritaglia_sentinella.py <tavola.jpg> <cartella assets/a_1_salina/mostri>

La tavola ha 10 file con un numero diverso di pose e colonne non regolari, quindi
le pose si trovano per gruppi di pixel e non con una griglia fissa. Le figure della
tavola guardano a destra: qui si specchiano, perché il gioco vuole i mostri rivolti
a sinistra. Ne escono due gruppi di animazioni, con scudo ("sentinella") e senza
("sentinella_senza_scudo"), e le voci si aggiungono ad animazioni.json.
"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd

# (gruppo, animazione, pose, fps, ciclo) per ogni fila della tavola
FILE = [
    [('sentinella', 'attesa', 4, 6, True)],
    [('sentinella', 'camminata', 6, 8, True)],
    [('sentinella', 'colpo_di_scudo', 5, 10, False)],
    [('sentinella', 'parata', 3, 10, False)],
    [('sentinella', 'scudo_strappato', 5, 8, False)],
    [('sentinella_senza_scudo', 'stordita', 4, 6, True)],
    [('sentinella_senza_scudo', 'camminata', 6, 9, True)],
    [('sentinella_senza_scudo', 'pugno_a_terra', 5, 10, False)],
    [('sentinella_senza_scudo', 'colpita', 2, 12, False)],
    [('sentinella_senza_scudo', 'distruzione', 8, 9, False)],
]
ALTEZZA = 124   # pixel della posa d'attesa (nel gioco lo sprite è disegnato a metà, il nodo a scala 2)
NCOL = 24


def chiave(a):
    r, g, b = [a[..., i].astype(int) for i in range(3)]
    sfondo = (g > 110) & (g - np.maximum(r, b) > 55)
    fg = nd.binary_opening(~sfondo, iterations=1)
    out = a.copy()
    mx = np.maximum(r, b)
    out[..., 1] = np.where(fg & (g > mx), mx, g).astype(np.uint8)
    return out, fg


def bande(fg, n):
    righe = fg.sum(1) > 2
    lab, _ = nd.label(nd.binary_closing(righe, iterations=6))
    sl = sorted([s[0] for s in nd.find_objects(lab)], key=lambda s: -(s.stop - s.start))[:n]
    return sorted((s.start, s.stop) for s in sl)


def colonne(fg_banda, n):
    """Divide una fila in n pose unendo gli intervalli di colonne più vicini."""
    col = fg_banda.sum(0) > 0
    lab, k = nd.label(col)
    iv = [(s[0].start, s[0].stop) for s in nd.find_objects(lab)]
    while len(iv) > n:
        gaps = [iv[i + 1][0] - iv[i][1] for i in range(len(iv) - 1)]
        i = int(np.argmin(gaps))
        iv[i:i + 2] = [(iv[i][0], iv[i + 1][1])]
    assert len(iv) == n, (len(iv), n)
    return iv


def run(tavola, dst):
    a = np.asarray(Image.open(tavola).convert('RGB'))
    rgb, fg = chiave(a)
    bs = bande(fg, len(FILE))
    pose = []  # (gruppo, anim, fps, ciclo, rgba, centro_x)
    for (y0, y1), fila in zip(bs, FILE):
        n = sum(p[2] for p in fila)
        iv = colonne(fg[y0:y1], n)
        k = 0
        for gruppo, anim, cnt, fps, ciclo in fila:
            for _ in range(cnt):
                x0, x1 = iv[k]; k += 1
                m = fg[y0:y1, x0:x1]
                # centro del corpo: colonne con più pixel pieni nella metà alta (testa e busto)
                alto = m[: m.shape[0] * 2 // 3].sum(0).astype(float)
                cx = x0 + (np.arange(len(alto)) * alto).sum() / max(1.0, alto.sum())
                rgba = np.dstack([rgb[y0:y1, x0:x1], (m * 255).astype(np.uint8)])
                pose.append(dict(gruppo=gruppo, anim=anim, fps=fps, ciclo=ciclo, img=rgba, x0=x0, cx=cx, y1=y1))
    # scala dalla prima posa d'attesa
    s = ALTEZZA / pose[0]['img'].shape[0]
    # tela comune: metà larghezza = massima distanza dal centro, piedi in basso
    sx = max(max(p['cx'] - p['x0'], p['x0'] + p['img'].shape[1] - p['cx']) for p in pose)
    hh = max(p['img'].shape[0] for p in pose)
    W = int(np.ceil(2 * sx * s)) + 2; H = int(np.ceil(hh * s)) + 1
    gruppi = {}
    for p in pose:
        im = Image.fromarray(p['img'], 'RGBA').convert('RGBa')
        w2 = max(1, round(im.width * s)); h2 = max(1, round(im.height * s))
        im = np.asarray(im.resize((w2, h2), Image.BOX).convert('RGBA')).copy()
        im[..., 3] = np.where(im[..., 3] >= 110, 255, 0)
        tela = np.zeros((H, W, 4), np.uint8)
        ox = int(round(W / 2 - (p['cx'] - p['x0']) * s)); oy = H - h2
        xa, xb = max(0, ox), min(W, ox + w2)
        tela[oy:, xa:xb] = im[:, xa - ox:xb - ox]
        tela = tela[:, ::-1]  # specchia: rivolta a sinistra
        gruppi.setdefault(p['gruppo'], {}).setdefault(p['anim'], dict(fps=p['fps'], loop=p['ciclo'], frames=[]))['frames'].append(tela)
    tutti = [f for g in gruppi.values() for d in g.values() for f in d['frames']]
    opachi = np.concatenate([f[f[..., 3] > 0][:, :3] for f in tutti])
    uniq = np.unique((opachi >> 3) << 3, axis=0).astype(np.uint8)
    pal = Image.fromarray(uniq.reshape(-1, 1, 3)).quantize(NCOL, method=Image.Quantize.MAXCOVERAGE, kmeans=2)
    man_path = dst / 'animazioni.json'
    man = json.loads(man_path.read_text())
    for gruppo, anims in gruppi.items():
        cdir = dst / gruppo; cdir.mkdir(parents=True, exist_ok=True)
        man[gruppo] = dict(frame_w=W, frame_h=H, pivot='bottom-center', animations={})
        for anim, d in anims.items():
            fr = []
            for f in d['frames']:
                q = np.asarray(Image.fromarray(f[..., :3]).quantize(palette=pal, dither=Image.Dither.NONE).convert('RGB'))
                g = np.dstack([q, f[..., 3]]); g[g[..., 3] == 0] = 0
                fr.append(g)
            Image.fromarray(np.concatenate(fr, axis=1), 'RGBA').save(cdir / f'{anim}.png')
            man[gruppo]['animations'][anim] = dict(file=f'{gruppo}/{anim}.png', frames=len(fr), fps=d['fps'], loop=d['loop'])
    man_path.write_text(json.dumps(man, indent=1, ensure_ascii=False))
    print(f'Sentinella: fotogramma {W}x{H}, scala {s:.3f}')


if __name__ == '__main__':
    run(Path(sys.argv[1]), Path(sys.argv[2]))
