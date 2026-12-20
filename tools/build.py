"""Assembla THE DUEL con 64tass.

Uso:  python tools/build.py [-D NOME=VALORE ...]

1. Assembla src/theduel.asm con NEWVER=0 e controlla che sia identico al
   programma originale contenuto in TheDuel.D64.
2. Assembla con NEWVER=1 la nuova versione in build/theduel.prg e crea il
   disco build/TheDuel2.d64.
Le opzioni -D in piu' vengono passate a 64tass per la nuova versione.
"""
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from opcodes import read_prg_from_d64

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TASS = os.path.join(ROOT, "tools", "64tass", "64tass.exe")
C1541 = r"D:\App\GTK3VICE-win64\bin\c1541.exe"
SRC = os.path.join(ROOT, "src", "theduel.asm")
BUILD = os.path.join(ROOT, "build")
os.makedirs(BUILD, exist_ok=True)


def assemble(out, defines, listing=None):
    cmd = [TASS, "--cbm-prg", "-a", "-q", "-o", out]
    for d in defines:
        cmd += ["-D", d]
    if listing:
        cmd += ["-L", listing, "--labels", os.path.splitext(listing)[0] + ".lbl"]
    r = subprocess.run(cmd + [SRC], capture_output=True, text=True)
    if r.returncode or r.stderr.strip():
        print(r.stdout + r.stderr)
    if r.returncode:
        sys.exit("ERRORE: assemblaggio fallito")
    return open(out, "rb").read()


check = assemble(os.path.join(BUILD, "original_check.prg"), ["NEWVER=0"])
if check != read_prg_from_d64(os.path.join(ROOT, "TheDuel.D64"), "THE DUEL"):
    sys.exit("ERRORE: con NEWVER=0 il risultato NON e' identico all'originale")
print("OK: con NEWVER=0 il programma e' identico all'originale (%d byte)" % (len(check) - 2))

extra = [a for i, a in enumerate(sys.argv) if i and sys.argv[i - 1] == "-D"]
prg = os.path.join(BUILD, "theduel.prg")
new = assemble(prg, ["NEWVER=1"] + extra, os.path.join(BUILD, "theduel.lst"))
print("OK: nuova versione %s, $0801-$%04X (%d byte, %d blocchi su disco)"
      % (os.path.relpath(prg, ROOT), 0x0801 + len(new) - 3, len(new) - 2, (len(new) + 253) // 254))

d64 = os.path.join(BUILD, "TheDuel2.d64")
if os.path.exists(d64):
    os.remove(d64)
r = subprocess.run([C1541, "-format", "the duel,cl", "d64", d64, "-write", prg, "the duel"],
                   capture_output=True, text=True)
if r.returncode:
    sys.exit("ERRORE c1541: " + r.stdout + r.stderr)
print("OK: disco " + os.path.relpath(d64, ROOT))
