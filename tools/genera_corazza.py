"""Ricava le animazioni della Corazza vuota senza scudo dalle ultime pose di
assets/mostri/corazza/scudo_strappato.png (dove lo scudo è già a terra) e aggiorna
assets/mostri/animazioni.json. Uso: python3 tools/genera_corazza.py"""
import json
import random
from pathlib import Path
from PIL import Image

RADICE = Path(__file__).resolve().parent.parent
CARTELLA = RADICE / "assets/mostri/corazza"
W, H = 80, 63

base = Image.open(CARTELLA / "scudo_strappato.png").convert("RGBA")
passo = base.crop((2 * W, 0, 3 * W, H))  # falcata
fermo = base.crop((3 * W, 0, 4 * W, H))  # in piedi
# nella falcata resta un frammento dello scudo a sinistra: si cancella
for x in range(0, 14):
    for y in range(H):
        passo.putpixel((x, y), (0, 0, 0, 0))


def sposta(img, dx=0, dy=0):
    out = Image.new("RGBA", (W, H))
    out.paste(img, (dx, dy), img)
    return out


def schiarisci_cristallo(img, k):
    """Il cristallo viola nel petto pulsa: schiarisce i pixel viola."""
    out = img.copy()
    px = out.load()
    for y in range(H):
        for x in range(W):
            r, g, b, a = px[x, y]
            if a and b > r + 20 and b > g + 30:
                px[x, y] = (min(255, r + k), min(255, g + k // 2), min(255, b + k), a)
    return out


def striscia(nome, fotogrammi):
    s = Image.new("RGBA", (W * len(fotogrammi), H))
    for i, f in enumerate(fotogrammi):
        s.paste(f, (i * W, 0))
    s.save(CARTELLA / f"{nome}.png")
    return len(fotogrammi)


def crollo(img, n=6, seme=7):
    """Il sale che teneva insieme l'armatura cede: i pezzi cadono e svaniscono."""
    rnd = random.Random(seme)
    src = img.load()
    pezzi = []
    for y in range(0, H, 3):
        for x in range(0, W, 3):
            if src[min(x + 1, W - 1), min(y + 1, H - 1)][3]:
                pezzi.append((x, y, rnd.uniform(-1.5, 1.5), rnd.uniform(-1.0, 0.5), rnd.uniform(0.0, 0.4)))
    out = []
    for k in range(n):
        t = k / (n - 1)
        f = Image.new("RGBA", (W, H))
        dst = f.load()
        for x, y, vx, vy, ritardo in pezzi:
            tt = max(0.0, t - ritardo)
            nx = int(x + vx * tt * 14)
            ny = int(y + (vy * tt * 10 + 40 * tt * tt))
            if tt > 0.75 and rnd.random() < tt:
                continue
            for dy in range(3):
                for dx in range(3):
                    sx, sy = x + dx, y + dy
                    if sx < W and sy < H and src[sx, sy][3]:
                        px, py = nx + dx, min(ny + dy, H - 1)
                        if 0 <= px < W and 0 <= py < H:
                            c = src[sx, sy]
                            luce = int(60 * (1 - t))
                            dst[px, py] = (min(255, c[0] + luce), min(255, c[1] + luce), min(255, c[2] + luce), c[3])
        out.append(f)
    return out


anim = {}
anim["senza_scudo_attesa"] = (striscia("senza_scudo_attesa", [fermo, sposta(fermo, 0, 1), schiarisci_cristallo(sposta(fermo, 0, 1), 50), fermo]), 6, True)
anim["senza_scudo_camminata"] = (striscia("senza_scudo_camminata", [fermo, passo, sposta(fermo, 0, 1), sposta(passo, 0, -1)]), 7, True)
anim["senza_scudo_pugno"] = (striscia("senza_scudo_pugno", [sposta(fermo, 3, 0), passo, sposta(passo, -5, 0), schiarisci_cristallo(sposta(passo, -8, 0), 70), sposta(passo, -4, 0)]), 12, False)
anim["senza_scudo_colpito"] = (striscia("senza_scudo_colpito", [schiarisci_cristallo(sposta(fermo, 2, 0), 120), sposta(fermo, 1, 0)]), 12, False)
anim["crollo"] = (striscia("crollo", crollo(fermo)), 10, False)

manifesto_p = RADICE / "assets/mostri/animazioni.json"
man = json.loads(manifesto_p.read_text())
for nome, (n, fps, ciclo) in anim.items():
    man["corazza"]["animations"][nome] = {"file": f"corazza/{nome}.png", "frames": n, "fps": fps, "loop": ciclo}
manifesto_p.write_text(json.dumps(man, indent=2, ensure_ascii=False))
print("ok", list(anim))
