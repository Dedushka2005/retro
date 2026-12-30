#!/bin/sh
# Сборка: second5.bin, second8.bin и вариант с выбором миллиона. Нужны sjasmplus и python3
set -e; cd "$(dirname "$0")"; A=${SJASMPLUS:-sjasmplus}
python3 tools/convert.py; cd src
$A --nologo --i8080 -DSTAGESEL=1 "$@" second.asm
mv second5.bin ../second5_stagesel.bin
$A --nologo --i8080 "$@" second.asm
$A --nologo --i8080 -DCOLOR8=1 "$@" second.asm
mv second5.bin second8.bin ..
