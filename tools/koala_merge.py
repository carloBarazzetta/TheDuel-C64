"""Unisce due immagini Koala: tiene la prima e prende dalla seconda solo le
celle 4x8 che nell'immagine di partenza sono in buona parte verdi (i cactus).

Uso:  python tools/koala_merge.py base.kla verde.kla partenza.png uscita.kla
                                  [--preview anteprima.png] [--min 0.25]

Le due immagini Koala devono avere lo stesso colore di sfondo
(koala.py --bg N lo impone).
"""
import argparse

import numpy as np
from PIL import Image

from koala import PAL_RGB


def render(kla):
    """Koala -> immagine 320x200."""
    bmp, scr, col, bg = kla[2:8002], kla[8002:9002], kla[9002:10002], kla[10002]
    out = np.zeros((200, 160), dtype=int)
    for cell in range(1000):
        cols = [bg, scr[cell] >> 4, scr[cell] & 15, col[cell] & 15]
        y0, x0 = cell // 40 * 8, cell % 40 * 4
        for y in range(8):
            b = bmp[cell * 8 + y]
            for x in range(4):
                out[y0 + y, x0 + x] = cols[(b >> (6 - 2 * x)) & 3]
    return Image.fromarray(PAL_RGB[out].astype(np.uint8)).resize((320, 200), Image.NEAREST)


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("base")
    ap.add_argument("green")
    ap.add_argument("source")
    ap.add_argument("output")
    ap.add_argument("--preview")
    ap.add_argument("--min", type=float, default=0.15, help="quota minima di punti verdi nella cella")
    a = ap.parse_args()
    base = bytearray(open(a.base, "rb").read())
    green = open(a.green, "rb").read()
    assert len(base) == len(green) == 10003
    assert base[10002] == green[10002], "sfondi diversi: rifare la seconda con koala.py --bg"

    im = Image.open(a.source).convert("RGB")
    if im.size != (320, 200):
        im = im.resize((320, 200), Image.LANCZOS)
    rgb = np.asarray(im, dtype=np.float64)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    is_green = (g > r * 1.04) & (g > b * 1.08) & (g - np.minimum(r, b) > 10)
    pick = is_green.reshape(25, 8, 40, 8).mean(axis=(1, 3)) >= a.min
    # chiude i buchi: una cella tra due celle prese (a destra e sinistra, o sopra e sotto) si prende
    for _ in range(2):
        p = np.pad(pick, 1)
        pick = pick | (p[1:-1, :-2] & p[1:-1, 2:]) | (p[:-2, 1:-1] & p[2:, 1:-1])

    n = 0
    for cell in np.nonzero(pick.reshape(1000))[0]:
        base[2 + cell * 8:2 + cell * 8 + 8] = green[2 + cell * 8:2 + cell * 8 + 8]
        base[8002 + cell] = green[8002 + cell]
        base[9002 + cell] = green[9002 + cell]
        n += 1
    open(a.output, "wb").write(base)
    if a.preview:
        render(base).save(a.preview)
    print(f"OK: {a.output} ({n} celle prese dalla seconda immagine)")


if __name__ == "__main__":
    main()
