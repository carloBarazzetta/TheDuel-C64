"""Table of the documented 6502 opcodes and D64 file extraction, shared by disasm.py and build.py."""

OPS = {}  # opcode -> (mnemonic, mode)


def _add(mn, modes):
    for mode, op in modes.items():
        OPS[op] = (mn, mode)


_add("ora", {"izx": 0x01, "zp": 0x05, "imm": 0x09, "abs": 0x0D, "izy": 0x11, "zpx": 0x15, "aby": 0x19, "abx": 0x1D})
_add("and", {"izx": 0x21, "zp": 0x25, "imm": 0x29, "abs": 0x2D, "izy": 0x31, "zpx": 0x35, "aby": 0x39, "abx": 0x3D})
_add("eor", {"izx": 0x41, "zp": 0x45, "imm": 0x49, "abs": 0x4D, "izy": 0x51, "zpx": 0x55, "aby": 0x59, "abx": 0x5D})
_add("adc", {"izx": 0x61, "zp": 0x65, "imm": 0x69, "abs": 0x6D, "izy": 0x71, "zpx": 0x75, "aby": 0x79, "abx": 0x7D})
_add("sta", {"izx": 0x81, "zp": 0x85, "abs": 0x8D, "izy": 0x91, "zpx": 0x95, "aby": 0x99, "abx": 0x9D})
_add("lda", {"izx": 0xA1, "zp": 0xA5, "imm": 0xA9, "abs": 0xAD, "izy": 0xB1, "zpx": 0xB5, "aby": 0xB9, "abx": 0xBD})
_add("cmp", {"izx": 0xC1, "zp": 0xC5, "imm": 0xC9, "abs": 0xCD, "izy": 0xD1, "zpx": 0xD5, "aby": 0xD9, "abx": 0xDD})
_add("sbc", {"izx": 0xE1, "zp": 0xE5, "imm": 0xE9, "abs": 0xED, "izy": 0xF1, "zpx": 0xF5, "aby": 0xF9, "abx": 0xFD})
_add("asl", {"zp": 0x06, "acc": 0x0A, "abs": 0x0E, "zpx": 0x16, "abx": 0x1E})
_add("rol", {"zp": 0x26, "acc": 0x2A, "abs": 0x2E, "zpx": 0x36, "abx": 0x3E})
_add("lsr", {"zp": 0x46, "acc": 0x4A, "abs": 0x4E, "zpx": 0x56, "abx": 0x5E})
_add("ror", {"zp": 0x66, "acc": 0x6A, "abs": 0x6E, "zpx": 0x76, "abx": 0x7E})
_add("stx", {"zp": 0x86, "abs": 0x8E, "zpy": 0x96})
_add("ldx", {"imm": 0xA2, "zp": 0xA6, "abs": 0xAE, "zpy": 0xB6, "aby": 0xBE})
_add("sty", {"zp": 0x84, "abs": 0x8C, "zpx": 0x94})
_add("ldy", {"imm": 0xA0, "zp": 0xA4, "abs": 0xAC, "zpx": 0xB4, "abx": 0xBC})
_add("dec", {"zp": 0xC6, "abs": 0xCE, "zpx": 0xD6, "abx": 0xDE})
_add("inc", {"zp": 0xE6, "abs": 0xEE, "zpx": 0xF6, "abx": 0xFE})
_add("bit", {"zp": 0x24, "abs": 0x2C})
_add("cpx", {"imm": 0xE0, "zp": 0xE4, "abs": 0xEC})
_add("cpy", {"imm": 0xC0, "zp": 0xC4, "abs": 0xCC})
_add("jmp", {"abs": 0x4C, "ind": 0x6C})
_add("jsr", {"abs": 0x20})
for _mn, _op in [("bpl", 0x10), ("bmi", 0x30), ("bvc", 0x50), ("bvs", 0x70),
                 ("bcc", 0x90), ("bcs", 0xB0), ("bne", 0xD0), ("beq", 0xF0)]:
    OPS[_op] = (_mn, "rel")
for _mn, _op in [("brk", 0x00), ("php", 0x08), ("clc", 0x18), ("plp", 0x28), ("sec", 0x38), ("rti", 0x40),
                 ("pha", 0x48), ("cli", 0x58), ("rts", 0x60), ("pla", 0x68), ("sei", 0x78), ("dey", 0x88),
                 ("txa", 0x8A), ("tya", 0x98), ("txs", 0x9A), ("tay", 0xA8), ("tax", 0xAA), ("clv", 0xB8),
                 ("tsx", 0xBA), ("iny", 0xC8), ("dex", 0xCA), ("cld", 0xD8), ("inx", 0xE8), ("nop", 0xEA),
                 ("sed", 0xF8)]:
    OPS[_op] = (_mn, "imp")

LEN = {"imp": 1, "acc": 1, "imm": 2, "zp": 2, "zpx": 2, "zpy": 2, "izx": 2, "izy": 2, "rel": 2,
       "abs": 3, "abx": 3, "aby": 3, "ind": 3}

# (mnemonic, mode) -> opcode
ENC = {v: k for k, v in OPS.items()}

SPT = [21] * 17 + [19] * 7 + [18] * 6 + [17] * 5  # sectors per track of a D64


def read_prg_from_d64(path, name):
    """Extracts a PRG file (with its 2 address bytes) from a D64 image."""
    d = open(path, "rb").read()

    def off(t, s):
        return (sum(SPT[:t - 1]) + s) * 256

    t, s = 18, 1
    while t:
        o = off(t, s)
        for i in range(8):
            e = d[o + i * 32:o + i * 32 + 32]
            if e[2] and e[5:21].rstrip(b"\xa0") == name.encode("ascii"):
                ft, fs, out = e[3], e[4], b""
                while ft:
                    p = off(ft, fs)
                    nt, ns = d[p], d[p + 1]
                    out += d[p + 2:p + 256] if nt else d[p + 2:p + ns + 1]
                    ft, fs = nt, ns
                return out
        t, s = d[o], d[o + 1]
    raise SystemExit("file %r not found in the D64" % name)
