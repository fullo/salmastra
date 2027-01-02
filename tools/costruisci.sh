#!/usr/bin/env bash
# Build finale di Salmastra per macOS (Apple Silicon), Windows e Linux, col peso ridotto al minimo senza perdita.
#   tools/costruisci.sh VERSIONE CARTELLA_DI_USCITA
# Lavora su una copia del progetto, dove alza la compressione WebP delle immagini (resta senza perdita: i pixel sono
# identici) senza far reimportare tutto a chi sviluppa.
# Motori su misura (facoltativi), senza 3D e senza i moduli che il gioco non usa: vedi docs/sviluppo/peso-e-build.md.
#   MOTORE_WINDOWS=... MOTORE_LINUX=... percorsi dei modelli di esportazione; se mancano si usano quelli ufficiali.
# Android (facoltativo): CHIAVE_ANDROID=... e PASSWORD_ANDROID=... la chiave di firma; vedi docs/sviluppo/android.md.
set -euo pipefail
versione=$1
uscita=$(realpath -m "$2")
progetto=$(cd "$(dirname "$0")/.." && pwd)
copia=${COPIA:-$(mktemp -d)}
mkdir -p "$uscita" "$copia"

tar -C "$progetto" --exclude=./.git --exclude=./.godot --exclude=originali --exclude=./tests --exclude=./docs \
	--exclude=./export -cf - . | tar -C "$copia" -xf -
cd "$copia"
modelli=${MODELLI:-$HOME/.local/share/godot/export_templates/4.7.stable}
python3 "$progetto/tools/motore/mac_arm64.py" "$modelli/macos.zip" "$copia/motore_mac.zip"
MOTORE_MAC=$copia/motore_mac.zip MOTORE_WINDOWS=${MOTORE_WINDOWS:-} MOTORE_LINUX=${MOTORE_LINUX:-} VERSIONE=$versione python3 - <<'PY'
import os, re
p = open("project.godot").read()
p = re.sub(r'config/version="[^"]*"', 'config/version="%s"' % os.environ["VERSIONE"], p)
assert "[rendering]\n" in p
p = p.replace("[rendering]\n", "[rendering]\n\ntextures/webp_compression/compression_method=6\n"
              "textures/webp_compression/lossless_compression_factor=90.0\n", 1)
open("project.godot", "w").write(p)
e = open("export_presets.cfg").read()
e = re.sub(r'(short_version|application/version)="[^"]*"', lambda m: '%s="%s"' % (m[1], os.environ["VERSIONE"]), e)
# Android vuole anche un numero intero che cresce a ogni versione: 0.9.0 -> 900
numeri = ([int(n) for n in os.environ["VERSIONE"].split(".")] + [0, 0])[:3]
e = re.sub(r'version/name="[^"]*"', 'version/name="%s"' % os.environ["VERSIONE"], e)
e = re.sub(r"version/code=\d+", "version/code=%d" % (numeri[0] * 10000 + numeri[1] * 100 + numeri[2]), e)
pezzi = re.split(r"(?=\[preset\.\d+\]\n)", e)
for i, t in enumerate(pezzi):
    for nome, motore in (("macOS", os.environ["MOTORE_MAC"]), ("Windows", os.environ["MOTORE_WINDOWS"]), ("Linux", os.environ["MOTORE_LINUX"])):
        if 'name="%s"' % nome in t and motore:
            t = re.sub(r"(\[preset\.\d+\.options\]\n)", lambda m: m[1] + '\ncustom_template/release="%s"\n' % motore, t)
            assert motore in t
    pezzi[i] = t
open("export_presets.cfg", "w").write("".join(pezzi))
PY
godot --headless --path . --import
mkdir -p export/macos export/windows export/linux export/android
sistemi="macOS Windows Linux"
if [ -n "${CHIAVE_ANDROID:-}" ]; then
	sistemi="$sistemi Android"
	export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$CHIAVE_ANDROID GODOT_ANDROID_KEYSTORE_RELEASE_USER=salmastra \
		GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$PASSWORD_ANDROID
fi
for p in ${SISTEMI:-$sistemi}; do
	godot --headless --path . --export-release "$p" &
done
wait
if [ -f export/android/Salmastra.apk ]; then
	mv export/android/Salmastra.apk "$uscita/salmastra_${versione}_android.apk"
	ls -l "$uscita/salmastra_${versione}_android.apk"
fi
[ -f export/macos/Salmastra.zip ] || exit 0  # con SISTEMI=Android si fa solo l'APK
rm -f "$uscita/salmastra_${versione}_"{macos,windows,linux}.zip
mv export/macos/Salmastra.zip "$uscita/salmastra_${versione}_macos.zip"
(cd export/windows && zip -9 -q "$uscita/salmastra_${versione}_windows.zip" Salmastra.exe)
(cd export/linux && zip -9 -q "$uscita/salmastra_${versione}_linux.zip" Salmastra.x86_64)
(cd assets/icona && zip -9 -q "$uscita/salmastra_${versione}_linux.zip" icona.png)
# le istruzioni per avviarlo, nello zip di ogni sistema (righe che finiscono alla Windows, le legge anche Blocco note)
for s in macos windows linux; do
	mkdir -p "$copia/leggimi/$s"
	sed "s/VERSIONE/$versione/g" "$progetto/tools/leggimi/$s.txt" > "$copia/leggimi/$s/readme.txt"
	[ $s = windows ] && sed -i 's/$/\r/' "$copia/leggimi/$s/readme.txt"
	(cd "$copia/leggimi/$s" && zip -9 -q "$uscita/salmastra_${versione}_$s.zip" readme.txt)
done
ls -l "$uscita/salmastra_${versione}_"*.zip export/windows export/linux
