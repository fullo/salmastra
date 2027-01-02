"""Ritaglia le tavole del Paguro della Lente (boss) e le aggiunge a animazioni.json.

Uso: python3 ritaglia_paguro.py <cartella tavole> assets/a_4_faro

Le tavole del boss non hanno una griglia regolare: per ogni fila sono indicati
il centro della prima colonna e il passo, oppure i riquadri espliciti.
La scala è unica per tavola: la posa di riferimento diventa alta H pixel.
"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd
sys.path.insert(0, str(Path(__file__).parent))
from ritaglia_mostri import key, bands, NCOL

H_BOSS = 190  # altezza del paguro con il guscio, Nives è alta circa 50

def grid(c0, p, n):
    return [(c0 + p * i - p / 2, c0 + p * i + p / 2) for i in range(n)]

SHEETS = {
 'fase1': dict(file='paguro-fase1.jpg', ref=(0, 0), h=H_BOSS, align='bottom', rows=[
     (grid(194, 388, 4), [('f1_attesa', 4, 6, True)]),
     (grid(194, 388, 6), [('f1_carica', 6, 12, False)]),
     (grid(194, 388, 4), [('f1_stordito', 4, 8, True)]),
     (grid(194, 388, 6), [('f1_mortai', 6, 10, False)]),
     (grid(194, 388, 5), [('f1_chela_radente', 5, 12, False)]),
     (grid(194, 388, 2), [('colpito', 2, 12, False)])]),
 'fase2': dict(file='paguro-fase2.jpg', ref=(0, 0), h=H_BOSS, align='bottom', rows=[
     (grid(212, 416, 4), [('f2_attesa', 4, 6, True)]),
     (grid(212, 416, 6), [('f2_pugno', 6, 12, False)]),
     (grid(212, 416, 3), [('f2_chela_piantata', 3, 8, False)]),
     (grid(212, 416, 5), [('f2_falene', 5, 10, False)])]),
 'fase3': dict(file='paguro-fase3.jpg', ref=(0, 0), h=H_BOSS, align='bottom', rows=[
     (grid(188, 386, 6), [('f3_guscio_rotto', 6, 10, False)]),
     (grid(170, 318, 6), [('f3_salita', 6, 10, True)]),
     (grid(159, 318, 7), [('f3_carica_raggio', 4, 10, False), ('f3_raggio', 3, 12, False)]),
     (grid(156, 320, 4), [('f3_aggrappato', 4, 6, True)]),
     (grid(165, 318, 8), [('f3_sconfitta', 8, 8, False)])]),
 'proiettili': dict(file='paguro-proiettili.jpg', scale=0.15, align='center', rows=[
     (grid(202, 357, 8), [('mortaio', 4, 14, True), ('impatto_mortaio', 4, 14, False)]),
     ([(0, 360), (360, 720), (720, 1080)] + grid(1257, 358, 5), [('ombra', 3, 1, False), ('sabbia', 5, 12, False)]),
     (grid(183, 357, 4), [('carica_lente', 4, 10, True)]),
     ([(0, 358), (358, 716), (716, 1074), (1090, 1445), (1460, 1775), (1800, 2160), (2190, 2490)],
      [('raggio_segmento', 3, 12, True), ('raggio_inizio', 1, 1, False), ('raggio_impatto', 3, 12, False)])]),
}

# nomi dei pezzi nell'ordine in cui compaiono (dall'alto, poi da sinistra)
PEZZI = ['guscio_chiuso', 'guscio_aperto', 'lente', 'lente_incrinata', 'testa', 'addome',
         'chela_ancora_alzata', 'chela_ancora_avanti', 'chela_ancora_a_terra', 'chela_piccola_aperta', 'chela_piccola_chiusa',
         'zampa_1_alta', 'zampa_2_alta', 'zampa_3_alta', 'zampa_4_alta', 'frammento_1', 'frammento_2',
         'zampa_1_bassa', 'zampa_2_bassa', 'zampa_3_bassa', 'zampa_4_bassa', 'frammento_3', 'frammento_4']

def palette_of(arrs):
    opaque = np.concatenate([a[a[..., 3] > 0][:, :3] for a in arrs])
    uniq = np.unique((opaque >> 3) << 3, axis=0).astype(np.uint8)
    return Image.fromarray(uniq.reshape(-1, 1, 3)).quantize(NCOL + 4, method=Image.Quantize.MAXCOVERAGE, kmeans=2)

def shrink(c, s):
    im = Image.fromarray(c, 'RGBA').convert('RGBa')
    W = max(1, round(c.shape[1] * s)); H = max(1, round(c.shape[0] * s))
    arr = np.asarray(im.resize((W, H), Image.BOX).convert('RGBA')).copy()
    arr[..., 3] = np.where(arr[..., 3] >= 110, 255, 0)
    return arr

def quant(arr, pal):
    q = np.asarray(Image.fromarray(arr[..., :3]).quantize(palette=pal, dither=Image.Dither.NONE).convert('RGB'))
    out = np.dstack([q, arr[..., 3]]); out[out[..., 3] == 0] = 0
    return out

def run(src, dst):
    cdir = dst / 'paguro'; cdir.mkdir(parents=True, exist_ok=True)
    man = json.loads((dst / 'animazioni.json').read_text()) if (dst / 'animazioni.json').exists() else {}
    boss = dict(animations={}, parts={})
    all_small = []
    for sname, cfg in SHEETS.items():
        a = np.asarray(Image.open(src / cfg['file']).convert('RGB'))
        rgb, fg = key(a)
        bs = bands(fg, len(cfg['rows']))
        bh = max(y1 - y0 for y0, y1 in bs) + 6
        cw = int(max(x1 - x0 for _, (boxes, _) in zip(bs, cfg['rows']) for x0, x1 in boxes))
        if 'scale' in cfg:
            s = cfg['scale']
        else:
            r, c = cfg['ref']; (y0, y1) = bs[r]; x0, x1 = cfg['rows'][r][0][c]
            ys, _ = np.nonzero(fg[y0:y1, max(0, int(x0)):int(x1)])
            s = cfg['h'] / (ys.max() - ys.min())
        frames = []
        for (y0, y1), (boxes, anims) in zip(bs, cfg['rows']):
            i = 0
            for anim, cnt, fps, loop in anims:
                for _ in range(cnt):
                    x0, x1 = boxes[i]; i += 1
                    x0 = max(0, int(x0)); x1 = min(a.shape[1], int(x1))
                    canvas = np.zeros((bh, cw, 4), np.uint8)
                    piece = rgb[y0 - 4:y1 + 2, x0:x1]; al = fg[y0 - 4:y1 + 2, x0:x1]
                    h, w = al.shape
                    oy = bh - h if cfg['align'] == 'bottom' else (bh - h) // 2
                    ox = (cw - w) // 2
                    canvas[oy:oy + h, ox:ox + w, :3] = piece
                    canvas[oy:oy + h, ox:ox + w, 3] = al * 255
                    frames.append((anim, fps, loop, canvas))
        u = np.stack([f[3][..., 3] for f in frames]).max(0) > 0
        ys, xs = np.nonzero(u)
        small = [(n, f, l, shrink(c[ys.min():ys.max() + 1, xs.min():xs.max() + 1], s)) for n, f, l, c in frames]
        all_small.append((sname, small))
        print(f'{sname}: scala {s:.3f}, fotogramma {small[0][3].shape[1]}x{small[0][3].shape[0]}')
    pal = palette_of([x[3] for _, sm in all_small for x in sm])
    for sname, small in all_small:
        anims = {}
        for n, fps, loop, arr in small:
            anims.setdefault(n, dict(fps=fps, loop=loop, frames=[]))['frames'].append(quant(arr, pal))
        for n, d in anims.items():
            Image.fromarray(np.concatenate(d['frames'], axis=1), 'RGBA').save(cdir / f'{n}.png')
            fh, fw = d['frames'][0].shape[:2]
            boss['animations'][n] = dict(file=f'paguro/{n}.png', frames=len(d['frames']), fps=d['fps'], loop=d['loop'],
                                         frame_w=fw, frame_h=fh, pivot='center' if sname == 'proiettili' else 'bottom-center')
    # tavola dei pezzi: un PNG per pezzo, alla stessa scala del riferimento
    a = np.asarray(Image.open(src / 'paguro-pezzi.jpg').convert('RGB'))
    rgb, fg = key(a)
    ref = np.asarray(Image.open(src / 'paguro-riferimento.jpg').convert('RGB'))
    _, rfg = key(ref)
    ys, _ = np.nonzero(rfg[:, : ref.shape[1] // 4])
    s = H_BOSS / (ys.max() - ys.min())
    lab, n = nd.label(nd.binary_dilation(fg, iterations=6))
    objs = [(o, i + 1) for i, o in enumerate(nd.find_objects(lab)) if (o[0].stop - o[0].start) * (o[1].stop - o[1].start) > 4000]
    # ordina per fila (a passi di circa 250 px) e poi da sinistra
    objs.sort(key=lambda t: ((t[0][0].start + t[0][0].stop) // 2 // 260, t[0][1].start))
    names = PEZZI if len(objs) == len(PEZZI) else [f'pezzo_{i+1:02d}' for i in range(len(objs))]
    pdir = cdir / 'pezzi'; pdir.mkdir(exist_ok=True)
    for (o, li), nm in zip(objs, names):
        m = (lab[o] == li) & fg[o]
        c = np.dstack([rgb[o], (m * 255).astype(np.uint8)])
        arr = quant(shrink(c, s), pal)
        Image.fromarray(arr, 'RGBA').save(pdir / f'{nm}.png')
        boss['parts'][nm] = dict(file=f'paguro/pezzi/{nm}.png', w=arr.shape[1], h=arr.shape[0],
                                 x=round(o[1].start * s), y=round(o[0].start * s))
    print(f'pezzi: {len(objs)} (attesi {len(PEZZI)}), scala {s:.3f}')
    man['paguro'] = boss
    (dst / 'animazioni.json').write_text(json.dumps(man, indent=1, ensure_ascii=False))

if __name__ == '__main__':
    run(Path(sys.argv[1]), Path(sys.argv[2]))
