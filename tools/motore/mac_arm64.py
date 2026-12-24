#!/usr/bin/env python3
"""Ricava dal modello ufficiale per macOS (universale) quello per i soli Apple Silicon.
   python3 tools/motore/mac_arm64.py macos.zip uscita.zip
Fa quello che su un Mac farebbe `lipo -thin arm64`: copia la parte arm64 dell'eseguibile, senza toccarla.
La firma la rimette Godot durante l'esportazione."""
import struct
import sys
import zipfile

ARM64 = 0x0100000C


def parte_arm64(dati: bytes) -> bytes:
    magia, quante = struct.unpack(">II", dati[:8])
    assert magia == 0xCAFEBABE, "non è un eseguibile universale"
    for i in range(quante):
        tipo, _, inizio, lungo, _ = struct.unpack(">5I", dati[8 + i * 20:28 + i * 20])
        if tipo == ARM64:
            return dati[inizio:inizio + lungo]
    raise SystemExit("manca la parte arm64")


with zipfile.ZipFile(sys.argv[1]) as da, zipfile.ZipFile(sys.argv[2], "w", zipfile.ZIP_DEFLATED) as a:
    for voce in da.infolist():
        nome = voce.filename
        if "godot_macos_debug" in nome:
            continue
        dati = da.read(voce)
        if nome.endswith("godot_macos_release.universal"):
            voce.filename = nome.replace(".universal", ".arm64")
            dati = parte_arm64(dati)
        a.writestr(voce, dati, zipfile.ZIP_DEFLATED)
