"""Converte un'immagine in formato Koala Painter (multicolor C64, 160x200).

Uso:  python tools/koala.py immagine.png uscita.kla [--preview anteprima.png]
                            [--dither N] [--sat F] [--bright F] [--bg N]

Per ogni cella di 4x8 punti sceglie i 3 colori (piu' lo sfondo comune) che
danno l'errore minore, misurato nello spazio CIE Lab, cosi' le tinte restano
quelle giuste (il verde resta verde). Il retino e' ordinato (matrice di Bayer),
applicato alla luminosita'.

Servono Pillow e numpy.
"""
import argparse
import itertools

import numpy as np
from PIL import Image, ImageEnhance

# Tavolozza "Colodore" (quella usata da VICE)
PALETTE = [
    0x000000, 0xFFFFFF, 0x813338, 0x75CEC8, 0x8E3C97, 0x56AC4D, 0x2E2C9B, 0xEDF171,
    0x8E5029, 0x553800, 0xC46C71, 0x4A4A4A, 0x7B7B7B, 0xA9FF9F, 0x706DEB, 0xB2B2B2,
]
PAL_RGB = np.array([[(c >> 16) & 255, (c >> 8) & 255, c & 255] for c in PALETTE], dtype=np.float64)

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], dtype=np.float64)


def to_lab(rgb):
    """sRGB (0-255) -> CIE Lab."""
    c = rgb / 255.0
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    m = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = c @ m.T / np.array([0.95047, 1.0, 1.08883])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16.0 / 116.0)
    return np.stack([116.0 * f[..., 1] - 16.0, 500.0 * (f[..., 0] - f[..., 1]),
                     200.0 * (f[..., 1] - f[..., 2])], axis=-1)


def convert(path, dither, sat, forced_bg, bright=1.0):
    im = Image.open(path).convert("RGB")
    if im.size != (320, 200):
        im = im.resize((320, 200), Image.LANCZOS)
    if sat != 1.0:
        im = ImageEnhance.Color(im).enhance(sat)
    if bright != 1.0:
        im = ImageEnhance.Brightness(im).enhance(bright)
    rgb = np.asarray(im, dtype=np.float64)
    rgb = (rgb[:, 0::2] + rgb[:, 1::2]) / 2.0              # 160x200: punti larghi il doppio
    lab = to_lab(rgb)
    lab[..., 0] += (np.tile(BAYER, (50, 40)) / 16.0 - 0.5 + 1 / 32.0) * dither
    pal = to_lab(PAL_RGB)

    # dist[cella, punto, colore]
    cells = lab.reshape(25, 8, 40, 4, 3).transpose(0, 2, 1, 3, 4).reshape(1000, 32, 3)
    dist = ((cells[:, :, None, :] - pal[None, None, :, :]) ** 2).sum(-1)

    best = None
    for bg in ([forced_bg] if forced_bg is not None else range(16)):
        others = [c for c in range(16) if c != bg]
        err = np.full(1000, np.inf)
        pick = np.zeros((1000, 3), dtype=int)
        for a, b in itertools.combinations(others, 2):
            m2 = np.minimum(np.minimum(dist[:, :, bg], dist[:, :, a]), dist[:, :, b])
            for c in others:
                if c <= b:
                    continue
                e = np.minimum(m2, dist[:, :, c]).sum(1)
                better = e < err
                err[better] = e[better]
                pick[better] = (a, b, c)
        total = err.sum()
        if best is None or total < best[0]:
            best = (total, bg, pick)
    _, bg, pick = best

    cols = np.concatenate([np.full((1000, 1), bg), pick], axis=1)          # 4 colori per cella
    d4 = np.take_along_axis(dist, cols[:, None, :].repeat(32, 1), axis=2)  # [cella, punto, 4]
    idx = d4.argmin(2).reshape(1000, 8, 4)                                 # coppia di bit per punto
    bitmap = (idx[:, :, 0] << 6) | (idx[:, :, 1] << 4) | (idx[:, :, 2] << 2) | idx[:, :, 3]
    screen = (pick[:, 0] << 4) | pick[:, 1]
    color = pick[:, 2]
    kla = bytes([0x00, 0x60]) + bytes(bitmap.astype(np.uint8).reshape(-1)) \
        + bytes(screen.astype(np.uint8)) + bytes(color.astype(np.uint8)) + bytes([bg])

    shown = np.take_along_axis(cols, idx.reshape(1000, 32), axis=1)        # colore di ogni punto
    shown = shown.reshape(25, 40, 8, 4).transpose(0, 2, 1, 3).reshape(200, 160)
    preview = Image.fromarray(PAL_RGB[shown].astype(np.uint8)).resize((320, 200), Image.NEAREST)
    return kla, preview, bg


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("image")
    ap.add_argument("output")
    ap.add_argument("--preview")
    ap.add_argument("--dither", type=float, default=14.0, help="forza del retino (0 = nessuno)")
    ap.add_argument("--sat", type=float, default=1.0, help="saturazione dell'immagine prima della conversione")
    ap.add_argument("--bright", type=float, default=1.0, help="luminosita' dell'immagine prima della conversione")
    ap.add_argument("--bg", type=int, help="colore di sfondo imposto (0-15)")
    a = ap.parse_args()
    kla, preview, bg = convert(a.image, a.dither, a.sat, a.bg, a.bright)
    assert len(kla) == 10003
    with open(a.output, "wb") as f:
        f.write(kla)
    if a.preview:
        preview.save(a.preview)
    print(f"OK: {a.output} (sfondo {bg})")


if __name__ == "__main__":
    main()
