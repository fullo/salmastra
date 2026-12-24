"""Ritaglia le tavole dei mostri di Salmastra in strisce di animazione pronte per Godot.

Uso: python3 ritaglia_mostri.py <cartella tavole> <cartella uscita>

Per ogni tavola: toglie lo sfondo verde, divide la griglia in celle, mantiene la
posizione di ogni fotogramma nella sua cella (così la linea di base non balla),
riduce alla misura del gioco e porta i colori a una tavolozza di 20 per creatura.
"""
import json, sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd

# c0 = centro della prima colonna, p = passo tra colonne (pixel della tavola)
# h = altezza nel gioco della posa di riferimento (prima fila), align = base o centro
SHEETS = {
 'scarabeo':   dict(file='scarabeo-tavola.jpg', c0=150, p=149, h=24, align='bottom', specchia=[('camminata', i) for i in range(1, 6)], rows=[
     [('attesa',4,6,True)], [('camminata',6,10,True)],
     [('chiusura',3,12,False),('parata',2,12,False)],
     [('colpito',2,12,False),('ribaltato',4,8,True)], [('distruzione',6,12,False)]]),
 'falena':     dict(file='falena-tavola.jpg', c0=146, p=149, h=32, align='center', rows=[
     [('volo',6,12,True)], [('attratta',4,8,True)], [('picchiata',4,12,False)],
     [('colpita',2,12,False)], [('scoppio',6,12,False)]]),
 'cannoniere': dict(file='cannoniere-tavola.jpg', c0=113, p=160, h=40, align='bottom', rows=[
     [('attesa',4,6,True)], [('mira',5,1,False)], [('raffica',6,12,False)],
     [('proiettile',4,12,True),('impatto',3,12,False)],
     [('colpito',2,12,False),('distruzione',6,12,False)]]),
 'verme':      dict(file='verme-tavola.jpg', c0=149, p=149.4, h=80, ref_row=1, ref_col=5, cut_bottom=9, align='bottom', rows=[
     [('preavviso',4,8,False)], [('uscita',6,12,False)], [('morso',5,12,False)],
     [('rientro',4,10,False),('colpito',2,12,False)], [('distruzione',6,12,False)]]),
 'rondine':    dict(file='rondini-tavola.jpg', c0=140, p=170.6, h=16, measure='w', align='center', rows=[
     [('volo',6,14,True)], [('virata',4,8,True)], [('picchiata',4,12,False)],
     [('distruzione',5,12,False)]]),
 'corazza':    dict(file='corazza-tavola-A.jpg', c0=146, p=150, h=64, align='bottom', rows=[
     [('attesa',4,6,True)], [('camminata',6,8,True)], [('parata',3,10,False)],
     [('colpo_di_scudo',6,12,False)], [('scudo_strappato',4,10,False)]]),
 'effetti':    dict(file='effetti-comuni.jpg', c0=72, p=143.5, scale=0.35, align='center', rows=[
     [('lampo',3,20,False),('polvere',5,14,False)], [('cristallo_piccolo',8,16,False)],
     [('cristallo_grande',8,16,False)], [('crosta_di_sale',8,12,False)],
     [('dardo',4,14,True),('scintilla',4,16,False)], [('sabbia',5,12,False),('onda',3,10,False)]]),
}

NCOL = 20  # colori per creatura

def key(a):
    r, g, b = [a[..., i].astype(int) for i in range(3)]
    bg = (g > 110) & (g - np.maximum(r, b) > 55)
    fg = nd.binary_opening(~bg, iterations=1)
    out = a.copy()
    mx = np.maximum(r, b)
    spill = fg & (g > mx)
    out[..., 1] = np.where(spill, mx, g).astype(np.uint8)  # toglie il riflesso verde ai bordi
    return out, fg

def bands(fg, n):
    rows = fg.sum(1) > 2
    lab, k = nd.label(nd.binary_closing(rows, iterations=4))
    sl = sorted([s[0] for s in nd.find_objects(lab)], key=lambda s: -(s.stop - s.start))[:n]
    return sorted([(s.start, s.stop) for s in sl])

def run(src, dst):
    dst.mkdir(parents=True, exist_ok=True)
    manifest = {}
    for name, cfg in SHEETS.items():
        a = np.asarray(Image.open(src / cfg['file']).convert('RGB'))
        rgb, fg = key(a)
        bs = bands(fg, len(cfg['rows']))
        cut = cfg.get('cut_bottom', 0)
        # misura la posa di riferimento per la scala
        if 'scale' in cfg:
            s = cfg['scale']
        else:
            y0, y1 = bs[cfg.get('ref_row', 0)]
            cc = cfg['c0'] + cfg['p'] * cfg.get('ref_col', 0)
            x0 = int(cc - cfg['p'] / 2); x1 = int(cc + cfg['p'] / 2)
            m = fg[y0:y1 - cut, max(0, x0):x1]
            ys, xs = np.nonzero(m)
            size = (xs.max() - xs.min()) if cfg.get('measure') == 'w' else (ys.max() - ys.min())
            s = cfg['h'] / size
        bh = max(y1 - y0 for y0, y1 in bs)
        cw = int(cfg['p'])
        frames = []  # (anim, img grande RGBA allineata)
        for (y0, y1), row in zip(bs, cfg['rows']):
            col = 0
            for anim, cnt, fps, loop in row:
                for i in range(cnt):
                    cx = cfg['c0'] + cfg['p'] * col; col += 1
                    x0 = int(round(cx - cw / 2))
                    canvas = np.zeros((bh, cw, 4), np.uint8)
                    yy0 = y0 - 4; yy1 = y1 + 2 - cut
                    sx0, sx1 = max(0, x0), min(a.shape[1], x0 + cw)
                    piece = rgb[yy0:yy1, sx0:sx1]
                    alpha = (fg[yy0:yy1, sx0:sx1] * 255).astype(np.uint8)
                    h = piece.shape[0]
                    oy = bh - h if cfg['align'] == 'bottom' else (bh - h) // 2
                    oy = max(0, oy); h = min(h, bh - oy)
                    canvas[oy:oy + h, sx0 - x0:sx0 - x0 + piece.shape[1], :3] = piece[:h]
                    canvas[oy:oy + h, sx0 - x0:sx0 - x0 + piece.shape[1], 3] = alpha[:h]
                    if (anim, i) in cfg.get('specchia', ()):  # disegnata rivolta a destra: il gioco vuole tutto a sinistra
                        canvas = canvas[:, ::-1].copy()
                    frames.append((anim, fps, loop, canvas))
        # riquadro comune a tutti i fotogrammi, così l'allineamento resta
        al = np.stack([f[3][..., 3] for f in frames]).max(0) > 0
        ys, xs = np.nonzero(al)
        by0, by1, bx0, bx1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        W = max(1, round((bx1 - bx0) * s)); H = max(1, round((by1 - by0) * s))
        small = []
        for anim, fps, loop, c in frames:
            im = Image.fromarray(c[by0:by1, bx0:bx1], 'RGBA').convert('RGBa')
            im = im.resize((W, H), Image.BOX).convert('RGBA')
            arr = np.asarray(im).copy()
            arr[..., 3] = np.where(arr[..., 3] >= 110, 255, 0)
            small.append((anim, fps, loop, arr))
        # tavolozza di 20 colori comune a tutta la creatura
        opaque = np.concatenate([f[3][f[3][..., 3] > 0][:, :3] for f in small])
        # colori distinti (a 5 bit) pesati allo stesso modo: così bronzo e viola non spariscono sotto il bianco
        uniq = np.unique((opaque >> 3) << 3, axis=0).astype(np.uint8)
        pal_img = Image.fromarray(uniq.reshape(-1, 1, 3)).quantize(NCOL, method=Image.Quantize.MAXCOVERAGE, kmeans=2)
        out = {}
        for anim, fps, loop, arr in small:
            q = np.asarray(Image.fromarray(arr[..., :3]).quantize(palette=pal_img, dither=Image.Dither.NONE).convert('RGB'))
            arr = np.dstack([q, arr[..., 3]])
            arr[arr[..., 3] == 0] = 0
            out.setdefault(anim, dict(fps=fps, loop=loop, frames=[]))['frames'].append(arr)
        cdir = dst / name; cdir.mkdir(exist_ok=True)
        manifest[name] = dict(frame_w=W, frame_h=H, pivot='bottom-center' if cfg['align'] == 'bottom' else 'center', animations={})
        for anim, d in out.items():
            strip = np.concatenate(d['frames'], axis=1)
            Image.fromarray(strip, 'RGBA').save(cdir / f'{anim}.png')
            manifest[name]['animations'][anim] = dict(file=f'{name}/{anim}.png', frames=len(d['frames']), fps=d['fps'], loop=d['loop'])
        print(f'{name}: fotogramma {W}x{H}, scala {s:.3f}, animazioni {len(out)}')
    (dst / 'animazioni.json').write_text(json.dumps(manifest, indent=1, ensure_ascii=False))
    return manifest

if __name__ == '__main__':
    run(Path(sys.argv[1]), Path(sys.argv[2]))
