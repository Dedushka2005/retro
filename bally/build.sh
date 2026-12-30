#!/bin/sh
# Сборка обеих версий. Нужен sjasmplus в PATH (или SJASMPLUS=путь)
set -e; cd "$(dirname "$0")"; A=${SJASMPLUS:-sjasmplus}
python3 tools/convert.py; cd src
$A --nologo --i8080 "$@" bally.asm
$A --nologo --i8080 -DCOLOR8=1 "$@" bally.asm
mv bally5.bin bally8.bin ..
