#!/bin/sh
# Compilatore per il motore Linux: zig (pip install ziglang) che punta a glibc 2.28, come i modelli ufficiali di
# Godot. Col compilatore di una distribuzione recente il gioco non partirebbe su Ubuntu 22.04 o Debian 12.
# Va collegato con due nomi, clang e clang++; ZIG è il percorso di zig.
export ZIG_GLOBAL_CACHE_DIR="${ZIG_GLOBAL_CACHE_DIR:-/tmp/zig-cache}" ZIG_LOCAL_CACHE_DIR="${ZIG_LOCAL_CACHE_DIR:-/tmp/zig-cache}"
case "$0" in *++) modo=c++ ;; *) modo=cc ;; esac
exec "${ZIG:-zig}" $modo -target x86_64-linux-gnu.2.28 -fno-sanitize=all "$@"
