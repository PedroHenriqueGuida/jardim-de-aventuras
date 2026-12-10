#!/usr/bin/env bash
# Corta os trechos dos eventos do tema sonoro em arquivos pequenos
# (sons/eventos/<evento>.ogg). Tocar um trecho do MP3 inteiro obriga o Godot a
# procurar a posição dentro do arquivo (~0,1 s parado a cada som, e a tela
# trava junto); o trecho já cortado toca na hora.
# Rode de novo sempre que mudar inicio/fim em sons/tema_sonoro.json.
set -euo pipefail
cd "$(dirname "$0")/.."
python3 - <<'PY'
import json, os, subprocess
t = json.load(open("sons/tema_sonoro.json"))
src = t["arquivo"].replace("res://", "")
os.makedirs("sons/eventos", exist_ok=True)
for ev, c in t["eventos"].items():
    a, b = float(c["inicio"]), float(c["fim"])
    if b <= a:
        continue
    out = f"sons/eventos/{ev}.ogg"
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-ss", str(a), "-t", str(b - a), "-i", src, "-c:a", "libvorbis", "-q:a", "5", out], check=True)
    print(out)
PY
