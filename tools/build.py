"""Assembles THE DUEL with 64tass.

Usage:  python tools/build.py [-D NAME=VALUE ...]

1. Assembles src/theduel.asm with NEWVER=0 and checks that the result is
   identical to the original program stored in TheDuel.D64.
2. Assembles the new version with NEWVER=1 into build/theduel.prg and creates
   the disk image build/TheDuel2.d64.
Extra -D options are passed to 64tass for the new version.

64tass.exe is expected in tools/64tass/. c1541 (from VICE) is looked up in the
folder named by the VICE_BIN environment variable.
"""
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from opcodes import read_prg_from_d64

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TASS = os.path.join(ROOT, "tools", "64tass", "64tass.exe")
C1541 = os.path.join(os.environ.get("VICE_BIN", r"D:\App\GTK3VICE-win64\bin"), "c1541.exe")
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
        sys.exit("ERROR: assembly failed")
    return open(out, "rb").read()


check = assemble(os.path.join(BUILD, "original_check.prg"), ["NEWVER=0"])
if check != read_prg_from_d64(os.path.join(ROOT, "TheDuel.D64"), "THE DUEL"):
    sys.exit("ERROR: with NEWVER=0 the result is NOT identical to the original")
print("OK: with NEWVER=0 the program is identical to the original (%d bytes)" % (len(check) - 2))

extra = [a for i, a in enumerate(sys.argv) if i and sys.argv[i - 1] == "-D"]
prg = os.path.join(BUILD, "theduel.prg")
new = assemble(prg, ["NEWVER=1"] + extra, os.path.join(BUILD, "theduel.lst"))
print("OK: new version %s, $0801-$%04X (%d bytes, %d disk blocks)"
      % (os.path.relpath(prg, ROOT), 0x0801 + len(new) - 3, len(new) - 2, (len(new) + 253) // 254))

d64 = os.path.join(BUILD, "TheDuel2.d64")
if os.path.exists(d64):
    os.remove(d64)
r = subprocess.run([C1541, "-format", "the duel,cl", "d64", d64, "-write", prg, "the duel"],
                   capture_output=True, text=True)
if r.returncode:
    sys.exit("ERROR c1541: " + r.stdout + r.stderr)
print("OK: disk image " + os.path.relpath(d64, ROOT))
