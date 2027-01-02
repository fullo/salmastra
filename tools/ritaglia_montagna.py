"""Ritaglia le tavole di Francesco per il bioma B (montagna): nemici comuni (Ariete di sale,
Riccio di pietra, Gracchio dei sassi), sostituendo gli sprite provvisori di
tools/genera_provvisori_montagna.py. Usa le stesse funzioni di tools/ritaglia_porto.py
(file in assets/b_1_montagna/originali, uscita in assets/b_1_montagna/nemici + animazioni.json).

Uso: python3 tools/ritaglia_montagna.py
"""
import importlib.util
import json
from pathlib import Path

RADICE = Path(__file__).resolve().parent.parent
_spec = importlib.util.spec_from_file_location("ritaglia_porto", RADICE / "tools/ritaglia_porto.py")
rp = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(rp)
rp.ORIG = RADICE / "assets/b_1_montagna/originali"
rp.OUT = RADICE / "assets/b_1_montagna/nemici"



def _fasce_a_griglia(fg, n):
    """Le tavole del bioma B sono a griglia regolare e le file sono vicine: si divide l'altezza in n
    fasce uguali e si stringe ognuna sulle figure che contiene."""
    H = fg.shape[0]
    out = []
    for i in range(n):
        y0, y1 = int(i * H / n), int((i + 1) * H / n)
        righe = (fg[y0:y1].sum(1) > 3).nonzero()[0]
        out.append((y0 + int(righe.min()), y0 + int(righe.max()) + 1))
    return out


rp.fasce = _fasce_a_griglia

NEMICI = {
    "ariete": dict(file="ariete-tavola.jpg", misura=("h", "cammina", 42), align="bottom", rows=[
        [("cammina", 6, 14, True)], [("preparazione", 6, 10, False)], [("carica", 6, 14, True)],
        [("stordito", 4, 6, True), ("colpito", 2, 12, False)], [("distruzione", 6, 12, False)]],
        gruppi=[["cammina", "preparazione", "carica", "stordito", "colpito", "distruzione"]]),
    "riccio": dict(file="riccio-tavola.jpg", misura=("w", "cammina", 36), align="bottom", rows=[
        [("cammina", 6, 10, True)], [("chiusura", 4, 12, False), ("palla", 2, 8, True)], [("rotola", 6, 16, True)],
        [("apertura", 4, 8, False), ("colpito", 2, 12, False)], [("distruzione", 6, 12, False)]],
        gruppi=[["cammina", "chiusura", "palla", "rotola", "apertura", "colpito", "distruzione"]]),
    "gracchio": dict(file="gracchio-tavola.jpg", misura=("w", "volo", 44), align="center", rows=[
        [("volo_sasso", 6, 10, True)], [("lascia", 4, 10, False), ("verso", 2, 6, False)], [("volo", 6, 10, True)],
        [("picchiata", 4, 10, True), ("colpito", 2, 12, False)],
        [("distruzione", 5, 12, False)]],
        gruppi=[["volo_sasso", "lascia", "verso", "volo", "picchiata", "colpito", "distruzione"]]),
}

# nell'ultima casella della tavola del gracchio ci sono i due sassi (intero e spaccato): si tolgono
# dalla tavola prima di dividerla e si ritagliano a parte
CASELLA_SASSI = (640, 756, 1150, 1344)  # y0, y1, x0, x1


def _prepara_gracchio():
    import numpy as np
    from PIL import Image
    a = np.asarray(Image.open(rp.ORIG / "gracchio-tavola.jpg").convert("RGB")).copy()
    y0, y1, x0, x1 = CASELLA_SASSI
    sassi = a[y0:y1, x0:x1].copy()
    a[y0:y1, x0:x1] = (0, 255, 0)
    tmp = Path("/tmp/gracchio-senza-sassi.png")
    Image.fromarray(a).save(tmp)
    return tmp, sassi


def _sassi(sassi, scala):
    import numpy as np
    from PIL import Image
    from scipy import ndimage as nd
    rgb, fg = rp.key(sassi)
    fg = nd.binary_opening(fg, iterations=2)
    lab, k = nd.label(fg)
    figure = sorted(nd.find_objects(lab), key=lambda s: s[1].start)
    figure = [s for s in figure if (s[0].stop - s[0].start) > 15][:2]
    lato = max(max(s[0].stop - s[0].start, s[1].stop - s[1].start) for s in figure) + 4
    fotogrammi = []
    for s in figure:
        big = np.zeros((lato, lato, 4), np.uint8)
        h, w = s[0].stop - s[0].start, s[1].stop - s[1].start
        oy, ox = (lato - h) // 2, (lato - w) // 2
        big[oy:oy + h, ox:ox + w, :3] = rgb[s]
        big[oy:oy + h, ox:ox + w, 3] = fg[s] * 255
        n = max(6, round(lato * scala))
        im = Image.fromarray(big, "RGBA").convert("RGBa").resize((n, n), Image.BOX).convert("RGBA")
        arr = np.asarray(im).copy()
        arr[..., 3] = np.where(arr[..., 3] >= 110, 255, 0)
        fotogrammi.append(arr)
    cart = rp.OUT / "sasso"
    cart.mkdir(exist_ok=True)
    n = fotogrammi[0].shape[0]
    Image.fromarray(fotogrammi[0], "RGBA").save(cart / "intero.png")
    Image.fromarray(np.concatenate([fotogrammi[0], fotogrammi[1]], axis=1), "RGBA").save(cart / "rotto.png")
    return {"pivot": "center", "frame_w": n, "frame_h": n, "animations": {
        "intero": {"file": "sasso/intero.png", "frames": 1, "fps": 1, "loop": True, "frame_w": n, "frame_h": n},
        "rotto": {"file": "sasso/rotto.png", "frames": 2, "fps": 8, "loop": False, "frame_w": n, "frame_h": n}}}


if __name__ == "__main__":
    mf = rp.OUT / "animazioni.json"
    manifest = json.loads(mf.read_text())
    tmp, sassi = _prepara_gracchio()
    NEMICI["gracchio"]["file"] = str(tmp)  # percorso assoluto: ORIG / assoluto = assoluto
    for nome, cfg in NEMICI.items():
        manifest[nome] = rp.ritaglia(nome, cfg)
    manifest["sasso"] = _sassi(sassi, 0.24)
    mf.write_text(json.dumps(manifest, indent=1, ensure_ascii=False))
