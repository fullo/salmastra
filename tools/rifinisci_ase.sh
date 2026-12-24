#!/usr/bin/env bash
# Porta una striscia in LibreSprite: ne fa un .ase con un fotogramma per posa (da aprire e ritoccare a mano), toglie i
# pixel sporchi con tools/rifinisci.js e riscrive la striscia dal .ase.
#   LIBRESPRITE=/percorso/libresprite tools/rifinisci_ase.sh striscia.png FOTOGRAMMI uscita.ase
# Con SOLO_ESPORTA=1 non tocca il .ase: riscrive soltanto la striscia, dopo un ritocco a mano.
set -euo pipefail
striscia=$(realpath "$1"); n=$2; ase=$(realpath -m "$3")
qui=$(cd "$(dirname "$0")" && pwd)
lavoro=$(mktemp -d); trap 'rm -rf "$lavoro"' EXIT
export SDL_VIDEODRIVER=${SDL_VIDEODRIVER:-dummy} XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-$lavoro}
libre=${LIBRESPRITE:-libresprite}
if [ -z "${SOLO_ESPORTA:-}" ]; then
	mkdir -p "$(dirname "$ase")"
	python3 - "$striscia" "$n" "$lavoro" <<'PY'
import sys
from PIL import Image
im = Image.open(sys.argv[1]).convert("RGBA"); n = int(sys.argv[2]); w = im.width // n
for i in range(n):
    im.crop((i * w, 0, (i + 1) * w, im.height)).save(f"{sys.argv[3]}/p{i + 1:02d}.png")
PY
	"$libre" -b "$lavoro/p01.png" --save-as "$lavoro/d.ase" >/dev/null
	sed -e "s|@ASE@|$lavoro/d.ase|" -e "s|@N@|$n|" "$qui/rifinisci.js" > "$lavoro/r.js"
	"$libre" -b --script "$lavoro/r.js" | grep rifiniti
	cp "$lavoro/d.ase" "$ase"
fi
"$libre" -b "$ase" --sheet "$lavoro/s.png" --sheet-type horizontal >/dev/null
python3 - "$lavoro/s.png" "$striscia" "$n" <<'PY'
import sys
from PIL import Image
a, b = Image.open(sys.argv[1]).convert("RGBA"), Image.open(sys.argv[2])
assert a.size == b.size, (a.size, b.size)
a.save(sys.argv[2])
PY
