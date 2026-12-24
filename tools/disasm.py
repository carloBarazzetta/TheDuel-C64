"""Disassembles THE DUEL from the original D64 into 64tass source.

Usage:  python tools/disasm.py [--report]

Follows the code flow from the known entry points (ENTRIES) to tell code from
data; everything that is not reached is emitted as data. Writes
src/theduel.asm and original/theduel.prg.
"""
import os
import sys

from opcodes import OPS, LEN, read_prg_from_d64

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
D64 = os.path.join(ROOT, "TheDuel.D64")
OUT = os.path.join(ROOT, "src", "theduel.asm")
PRG = os.path.join(ROOT, "original", "theduel.prg")

# Code entry points: (address, name, comment)
ENTRIES = [
    (0x1F40, "start", "entry from BASIC: SYS 8000. Installs a fake cartridge at $8000 and resets"),
    (0x1F60, "cold_start", "after the reset: sets vectors, CIA, VIC bank and copies the graphics to $4000"),
    (0x0840, "game_init", "game start/restart (also the NMI vector = RESTORE key)"),
    (0x08F0, "irq_music", "IRQ routine: music player"),
    (0x1A10, "print_credits", "prints the credits with CHROUT. Never called by the game (run from BASIC with SYS 6672)"),
]
# Extra entry points found by hand (code the flow does not reach)
EXTRA_ENTRIES = []

# Jump tables used with JMP ($0008): (low byte table, high byte table, entries)
JUMP_TABLES = [
    (0x1078, 0x1088, 8),
    (0x10B4, 0x10C4, 8),
]

# Bytes that are really half of an address: byte address -> ("<" or ">", target)
SYM_BYTES = {
    0x1F57: ("<", 0x1F60), 0x1F58: (">", 0x1F60),   # cartridge vector: reset
    0x1F59: ("<", 0x1F60), 0x1F5A: (">", 0x1F60),   # cartridge vector: NMI
    0x1F6D: ("<", 0x08F0), 0x1F6E: (">", 0x08F0),   # IRQ vector
}
# Immediate operands that are half of an address: instruction address -> ("<" or ">", target)
SYM_IMM = {
    0x1FF3: ("<", 0x0840), 0x1FF8: (">", 0x0840),   # NMI vector = game_init
}

# Data names from the analysis: address -> (name, comment)
NAMES = {
    0x0880: ("sid_init", "29 initial values of the SID registers"),
    0x0918: ("mus_v1_lo", "voice 1: frequency low byte, 8 notes"),
    0x0920: ("mus_v1_hi", "voice 1: frequency high byte, 8 notes"),
    0x0960: ("mus_v2_dur", "voice 2: durations"),
    0x0A60: ("mus_v2_lo", "voice 2: frequency low byte"),
    0x0B60: ("mus_v2_hi", "voice 2: frequency high byte"),
    0x1F6D: ("vectors", "vectors copied to $0314: IRQ, BRK, NMI"),
    0x1990: ("scroll_text", "scrolling title text, in screen codes"),
    0x1A20: ("credits_text", "credits text in PETSCII, $65 characters"),
    0x2000: ("gfx_data", "4096 bytes of graphics (characters and sprites) copied to $4000-$4FFF, VIC bank 1"),
    0x0C90: ("vic_init", "47 initial values of the VIC registers ($d000-$d02e)"),
    0x0D50: ("txt_ready", "READY! text shown while the playfield is being set up"),
    0x0D68: ("sprptr_init", "initial frames of the 8 sprites"),
    0x0E30: ("cactus_pos_lo", "screen position of the 6 cacti (low bytes); the same table is used when they are hit"),
    0x0E36: ("cactus_pos_hi", "screen position of the 6 cacti (high bytes)"),
    0x0E9E: ("txt_to", "TO text between the two scores"),
    0x1200: ("p1_shot_tab", "P1, 4 bytes per aim: bullet X and Y offset, vertical step, unused"),
    0x12D0: ("p2_shot_tab", "P2, 4 bytes per aim: bullet X and Y offset, vertical step, unused"),
    0x1580: ("cactus_colors", "cactus colour according to the hit points left"),
    0x1880: ("txt_press_fire", "PRESS FIRE text"),
    0x1A85: ("free_area", "free space (zeros) in the original"),
    0x1F57: ("cart_header", "copied to $8000: reset/NMI vectors + CBM80 signature"),
    0x1078: ("p1_state_lo", "player 1: jump table by sprite frame (low bytes)"),
    0x1088: ("p1_state_hi", "player 1: jump table (high bytes)"),
    0x10B4: ("p2_state_lo", "player 2: jump table by sprite frame (low bytes)"),
    0x10C4: ("p2_state_hi", "player 2: jump table (high bytes)"),
}

# Changes of the new version, active when assembling with NEWVER=1 (NEWVER=0
# gives the original): address -> (original bytes replaced, new lines).
# The new lines must take up exactly the same number of bytes.
JOY2_READS = [0x0F60, 0x0F8C, 0x0FA0, 0x0FB8, 0x0FD0, 0x1040, 0x104B, 0x10F3, 0x1133, 0x1163, 0x1250, 0x1910]
PATCHES = {a: (3, ["jsr joy2_read"]) for a in JOY2_READS}   # real joystick 2 or the computer's
# Player 1 joystick reads: the real joystick, or the computer in the demo that starts by
# itself from the menu.
JOY1_READS = [0x0ED0, 0x0EFC, 0x0F14, 0x0F28, 0x0F40, 0x1020, 0x102B, 0x10D3, 0x1113, 0x1153, 0x1180, 0x1890]
PATCHES.update({a: (3, ["jsr joy1_read"]) for a in JOY1_READS})
PATCHES.update({
    0x0897: (1, [".byte ORIGLOOK ? $82 : $00"]),                           # SID: no voice goes through the filter
    0x08F0: (0x0C60 - 0x08F0, ['.if ORIGLOOK',              # (the 1985 player and tune, see ORIGLOOK)
                               '.binary "../original/theduel.prg", $08f0 - $0801 + 2, $0c60 - $08f0',
                               '.else',
                               '.include "music.asm"',      # new soundtrack in place of the old player
                               '.cerror * > $0c60, "music too long"',
                               ".fill $0c60 - *, $ea",
                               '.endif']),
    0x1075: (3, ["jmp ai_hook"]),                           # at every loop pass: computer decisions
    0x18AE: (3, ["jmp splash_menu"]),                       # end of match: back to the menu
    0x18A4: (2, ["lda #WINSCORE"]),                         # points that end the match (9 unless overridden for testing)
    0x1934: (2, ["lda #WINSCORE"]),
    0x1960: (0x1984 - 0x1960, ["jsr scroll_next",          # end-of-match scroller: longer text (credits.asm)
                               ".fill $1984 - *, $ea"]),
    0x1A85: (0x1F40 - 0x1A85, ['.include "newcode.asm"',    # free space: new code
                               '.cerror * > $1f40, "new code too long"',
                               ".fill $1f40 - *, 0"]),
    0x1FC3: (13, ["jsr splash_install", ".fill 10, $ea"]),  # at startup: installs the splash data
    0x1FF3: (2, ["lda #<splash_menu"]),                     # RESTORE key: back to the menu
    0x1FF8: (2, ["lda #>splash_menu"]),
    0x1FFD: (3, ["jmp splash_menu"]),                     # at startup: splash and menu instead of the game
})
# Lines added after the end of the original program in the new version
TAIL = ['.include "newdata.asm"']

# Named routines and code locations: address -> (name, comment)
CODE_NAMES = {
    0x0C60: ("round_init", "start of a round: screen off, VIC registers, playfield redrawn"),
    0x0EC8: ("loop_delay", "short delay, then another pass of the main loop"),
    0x0ED0: ("p1_move", "player 1: movement with the joystick in port 1 (slowed down by p1_delay) and leg animation"),
    0x0F60: ("p2_move", "player 2: movement with the joystick in port 2 (slowed down by p2_delay) and leg animation"),
    0x1020: ("p1_aim", "player 1: picks the aiming frame: straight $29, up $2a, down $2b"),
    0x1040: ("p2_aim", "player 2: picks the aiming frame: straight $35, up $36, down $37"),
    0x1060: ("main_loop", "main loop: runs the state of player 1 (sprite frame - $28)"),
    0x1090: ("main_p2", "runs the state of player 2 (sprite frame - $34)"),
    0x10AC: ("jump_state", ""),
    0x1150: ("p1_st_normal", "P1 state $28, gun loaded: moves; pressing fire starts aiming"),
    0x1190: ("p1_st_aim_mid", "P1 state $29: aiming straight"),
    0x1198: ("p1_st_aim_up", "P1 state $2a: aiming up"),
    0x11A0: ("p1_st_aim_down", "P1 state $2b: aiming down"),
    0x10D0: ("p1_st_empty", "P1 state $2c, gun empty: moves; each fire press loads one bullet"),
    0x1110: ("p1_st_loading", "P1 state $2d: waits for fire to be released; with 6 bullets goes back to state $28"),
    0x17B0: ("p1_st_dying", "P1 state $2e, hit: after a pause falls down and player 2 scores a point"),
    0x1830: ("p1_st_dead", "P1 state $2f, down: PRESS FIRE blinks; fire starts the next round"),
    0x1170: ("p1_aim_check", "P1 aiming: with a bullet in flight it only moves; with fire held it updates the aim; on release it returns to the caller, which shoots"),
    0x11B0: ("p1_shoot", "P1 shoots: X = 0/4/8 (straight/up/down) index into p1_shot_tab; turns on sprite 6 and the noise"),
    0x1210: ("p1_ammo_dec", "P1: removes one bullet from the counter and from the row of bullets on screen"),
    0x1160: ("p2_st_normal", "P2 state $34, gun loaded"),
    0x1260: ("p2_st_aim_mid", "P2 state $35: aiming straight"),
    0x1268: ("p2_st_aim_up", "P2 state $36: aiming up"),
    0x1270: ("p2_st_aim_down", "P2 state $37: aiming down"),
    0x10F0: ("p2_st_empty", "P2 state $38, gun empty"),
    0x1130: ("p2_st_loading", "P2 state $39: waits for fire to be released"),
    0x17F0: ("p2_st_dying", "P2 state $3a, hit: falls down and player 1 scores a point"),
    0x18C0: ("p2_st_dead", "P2 state $3b, down: PRESS FIRE blinks"),
    0x1240: ("p2_aim_check", "P2 aiming (same as p1_aim_check)"),
    0x1280: ("p2_shoot", "P2 shoots: turns on sprite 7 and the noise"),
    0x12E0: ("p2_ammo_dec", "P2: removes one bullet from the counter and from the row on screen"),
    0x1300: ("frame_update", "common part of the loop: turns off the shot noise, moves bullets and wagon"),
    0x1310: ("b1_update", "player 1 bullet (sprite 6): moves right"),
    0x1380: ("b1_out", "bullet 1 left the playfield"),
    0x1385: ("b1_off", "turns off bullet 1; if player 1 is alive restores its state"),
    0x1760: ("p1_restore_state", "P1 goes back to state $28, or $2c if out of bullets"),
    0x1770: ("b1_disable", ""),
    0x13B0: ("b2_update", "player 2 bullet (sprite 7): moves left"),
    0x1420: ("b2_out", "bullet 2 left the playfield"),
    0x1425: ("b2_off", "turns off bullet 2; if player 2 is alive restores its state"),
    0x1780: ("p2_restore_state", "P2 goes back to state $34, or $38 if out of bullets"),
    0x1790: ("b2_disable", ""),
    0x1440: ("wagon_update", "wagon (sprites 4 and 5): moves up the middle of the playfield, with wheel animation"),
    0x1478: ("wagon_random", "wagon stopped: starts at a random moment"),
    0x14A8: ("b1_collide", "bullet 1 collisions: cacti, wagon, player 2"),
    0x14B0: ("b2_collide", "bullet 2 collisions: cacti, wagon, player 1"),
    0x14C8: ("bullets_vs_cactus", "reads the sprite-background collision: a bullet touching a cactus is turned off and damages it"),
    0x14F4: ("b1_find_cactus", "finds the cactus (0-5) hit by bullet 1 from its position"),
    0x15BC: ("b2_find_cactus", "finds the cactus (0-5) hit by bullet 2 from its position"),
    0x1538: ("cactus_damage", "takes one hit point from the cactus: it changes colour, and at zero it is erased"),
    0x1584: ("cactus_erase", "erases the destroyed cactus from the screen"),
    0x1620: ("b1_vs_wagon", "bullet 1 stops against the wagon, which speeds up"),
    0x1640: ("b2_vs_wagon", "bullet 2 stops against the wagon, which speeds up"),
    0x1660: ("b1_vs_p2", "bullet 1 against player 2: a body hit kills, a leg hit wounds (red legs, half speed)"),
    0x16E0: ("b2_vs_p1", "bullet 2 against player 1: a body hit kills, a leg hit wounds"),
    0x18A0: ("next_round", "fire pressed by the player who is down: new round, or new match if someone has 9 points"),
    0x1930: ("scroll_update", "when the match is over (a score of 9) scrolls the text on the bottom row"),
}

# Zero page variables: address -> name
ZP = {
    0x02: "score_p1", 0x03: "score_p2",
    0x04: "mus_v1_timer", 0x05: "mus_v1_pos", 0x06: "mus_v2_timer", 0x07: "mus_v2_pos",
    0x0A: "cactus_hp",
    0x10: "p1_delay", 0x11: "p2_delay",
    0x12: "p1_anim_timer", 0x13: "p1_move_timer", 0x14: "p2_anim_timer", 0x15: "p2_move_timer",
    0x16: "b1_x_timer", 0x17: "b1_y_timer", 0x18: "b1_dy", 0x19: "shot_snd_timer",
    0x1A: "b2_x_timer", 0x1B: "b2_y_timer", 0x1C: "b2_dy",
    0x1D: "wagon_move_timer", 0x1E: "wagon_anim_timer", 0x1F: "cactus_idx",
    0x20: "cactus_ptr",
    0x22: "p2_dying_timer", 0x23: "p1_dying_timer",
    0x24: "p1_dead_wait_lo", 0x25: "p1_dead_wait_hi", 0x26: "p1_blink_timer", 0x27: "p1_blink",
    0x28: "p2_dead_wait_lo", 0x29: "p2_dead_wait_hi", 0x2A: "p2_blink_timer", 0x2B: "p2_blink",
    0x2C: "scroll_hold", 0x2D: "scroll_timer", 0x2E: "scroll_pos",
}
# $10-$15 are used as scratch pointers/variables during initialisation:
# the names only apply to the game code inside this range.
ZP_SCOPED = set(range(0x10, 0x16))
ZP_SCOPE = (0x0EBC, 0x1A00)

HW = {
    0x53C1: "AMMO1_DIGIT", 0x53DF: "AMMO2_DIGIT", 0x53D2: "SCORE1_DIGIT", 0x53D5: "SCORE2_DIGIT",
    0x53F8: "P1_STATE", 0x53F9: "P1_LEGS", 0x53FA: "P2_STATE", 0x53FB: "P2_LEGS",
    0x53FC: "WAGON_FRAME_L", 0x53FD: "WAGON_FRAME_R",
    0xD011: "VIC_CTRL1", 0xD012: "VIC_RASTER", 0xD015: "VIC_SPR_ENA", 0xD016: "VIC_CTRL2",
    0xD017: "VIC_SPR_YEXP", 0xD018: "VIC_MEM", 0xD019: "VIC_IRQ", 0xD01A: "VIC_IRQ_ENA",
    0xD01B: "VIC_SPR_PRIO", 0xD01C: "VIC_SPR_MC", 0xD01D: "VIC_SPR_XEXP",
    0xD01E: "VIC_SPR_COLL", 0xD01F: "VIC_BG_COLL", 0xD010: "VIC_SPR_XMSB",
    0xD020: "VIC_BORDER", 0xD021: "VIC_BG0", 0xD022: "VIC_BG1", 0xD023: "VIC_BG2", 0xD024: "VIC_BG3",
    0xD025: "VIC_SPR_MC0", 0xD026: "VIC_SPR_MC1",
    0xD418: "SID_VOLUME", 0xD41B: "SID_OSC3", 0xD41C: "SID_ENV3",
    0xDC00: "CIA1_PRA", 0xDC01: "CIA1_PRB", 0xDC02: "CIA1_DDRA", 0xDC03: "CIA1_DDRB",
    0xDC04: "CIA1_TA_LO", 0xDC05: "CIA1_TA_HI", 0xDC0D: "CIA1_ICR", 0xDC0E: "CIA1_CRA",
    0xDD00: "CIA2_PRA", 0xDD02: "CIA2_DDRA", 0xDD0D: "CIA2_ICR",
    0x0314: "IRQ_VEC", 0x0318: "NMI_VEC",
    0xFFD2: "KERNAL_CHROUT", 0xEA7E: "KERNAL_IRQ_EXIT", 0xEA31: "KERNAL_IRQ", 0xFFFA: "CPU_NMI_VEC",
}
for _i in range(8):
    HW[0xD000 + _i * 2] = "VIC_SPR%d_X" % _i
    HW[0xD001 + _i * 2] = "VIC_SPR%d_Y" % _i
    HW[0xD027 + _i] = "VIC_SPR%d_COL" % _i
for _v in range(3):
    for _r, _n in enumerate(["FREQ_LO", "FREQ_HI", "PW_LO", "PW_HI", "CTRL", "AD", "SR"]):
        HW[0xD400 + _v * 7 + _r] = "SID_V%d_%s" % (_v + 1, _n)
HW.update({0xD415: "SID_FC_LO", 0xD416: "SID_FC_HI", 0xD417: "SID_RES_FILT"})

raw = read_prg_from_d64(D64, "THE DUEL")
BASE = raw[0] | raw[1] << 8
mem = raw[2:]
END = BASE + len(mem)  # exclusive


def inside(a):
    return BASE <= a < END


def byte(a):
    return mem[a - BASE]


# ---------------------------------------------------------------- tracing
code = {}        # instruction start address -> (mnemonic, mode, operand)
owner = {}       # address -> start of the instruction that contains it
refs = {}        # referenced internal address -> set of kinds ("jsr", "jmp", "br", "data")
problems = []
data_starts = set()   # starts of tables read with indexed addressing
READERS = ("lda", "ldx", "ldy", "cmp", "adc", "sbc", "ora", "and", "eor")

for lo, hi, n in JUMP_TABLES:
    data_starts.update((lo, hi))
    for i in range(n):
        t = byte(lo + i) | byte(hi + i) << 8
        SYM_BYTES[lo + i] = ("<", t)
        SYM_BYTES[hi + i] = (">", t)
        EXTRA_ENTRIES.append(t)
data_starts.update(a for a in NAMES)


def ref(a, kind):
    if inside(a):
        refs.setdefault(a, set()).add(kind)


def trace(start):
    todo = [start]
    while todo:
        pc = todo.pop()
        first = True
        while True:
            if not inside(pc) or pc in code:
                break
            if pc in data_starts and not first:
                break  # sequential flow runs into a table: the branch before it is always taken
            first = False
            if pc in owner:
                problems.append("flow enters the middle of an instruction at $%04X" % pc)
                break
            op = byte(pc)
            if op not in OPS:
                problems.append("undocumented opcode $%02X at $%04X" % (op, pc))
                break
            mn, mode = OPS[op]
            n = LEN[mode]
            if pc + n > END or any((pc + k) in owner for k in range(1, n)):
                problems.append("overlapping instruction at $%04X" % pc)
                break
            if n == 1:
                val = None
            elif n == 2:
                val = byte(pc + 1)
            else:
                val = byte(pc + 1) | byte(pc + 2) << 8
            if mode == "rel":
                val = pc + 2 + (val - 256 if val > 127 else val)
            code[pc] = (mn, mode, val)
            for k in range(n):
                owner[pc + k] = pc
            if mode == "rel":
                ref(val, "br")
                todo.append(val)
            elif mn == "jsr":
                ref(val, "jsr")
                todo.append(val)
            elif mn == "jmp" and mode == "abs":
                ref(val, "jmp")
                todo.append(val)
                break
            elif mode in ("abs", "abx", "aby", "ind"):
                ref(val, "data")
            if mn in ("rts", "rti", "brk") or mn == "jmp":
                break
            pc += n


while True:
    code.clear(); owner.clear(); refs.clear(); del problems[:]
    for a, _, _ in ENTRIES:
        trace(a)
    for a in EXTRA_ENTRIES + list(CODE_NAMES):
        trace(a)
    found = {v for (mn, mode, v) in code.values() if mode in ("abx", "aby") and mn in READERS and inside(v)}
    if found <= data_starts:
        break
    data_starts |= found
for t in list(SYM_BYTES.values()) + list(SYM_IMM.values()):
    ref(t[1], "data")
for a in data_starts:
    if a in owner:
        problems.append("table $%04X is read with an index but was decoded as code" % a)

# ---------------------------------------------------------------- labels
labels = {}
entry_names = {a: (n, c) for a, n, c in ENTRIES}
entry_names.update(NAMES)
entry_names.update(CODE_NAMES)
for a in sorted(set(refs) | set(entry_names) | set(EXTRA_ENTRIES) | data_starts):
    if a in owner and owner[a] != a:
        continue  # inside an instruction: label+offset is used
    if a in entry_names:
        labels[a] = entry_names[a][0]
    elif a in code:
        kinds = refs.get(a, set())
        labels[a] = ("sub_%04x" if "jsr" in kinds else "l_%04x") % a
    else:
        labels[a] = "d_%04x" % a
for a in list(refs):
    if a in owner and owner[a] != a:
        labels.setdefault(owner[a], "l_%04x" % owner[a])


def sym(a):
    """Symbolic expression for a 16-bit address."""
    if inside(a):
        if a in labels:
            return labels[a]
        if a in owner:
            return "%s+%d" % (labels[owner[a]], a - owner[a])
    if a in HW:
        return HW[a]
    return "$%04x" % a


FMT = {"imp": "", "acc": "a", "imm": "#$%02x", "zp": "$%02x", "zpx": "$%02x,x", "zpy": "$%02x,y",
       "izx": "($%02x,x)", "izy": "($%02x),y", "abs": "%s", "abx": "%s,x", "aby": "%s,y", "ind": "(%s)", "rel": "%s"}


used_zp = set()


def operand(pc, mn, mode, val):
    if mode in ("imp", "acc"):
        return FMT[mode]
    if mode in ("abs", "abx", "aby", "ind", "rel"):
        s = sym(val)
        if mode in ("abs", "abx", "aby") and val < 0x100:
            s = "@w " + s  # absolute address in zero page: force 16 bits
        return FMT[mode] % s
    if mode != "imm" and val in ZP and (val not in ZP_SCOPED or ZP_SCOPE[0] <= pc < ZP_SCOPE[1]):
        used_zp.add(val)
        return FMT[mode].replace("$%02x", "%s") % ZP[val]
    if val == 0x21 and mode == "zp":      # high byte of a 16-bit variable
        used_zp.add(val - 1)
        return "%s+1" % ZP[val - 1]
    return FMT[mode] % val


def symhalf(t):
    return t[0] + sym(t[1])


# ---------------------------------------------------------------- output
out = []
w = out.append


def line(addr, label, text, comment=""):
    c = "; %04X" % addr
    if comment:
        c += "  " + comment
    w("%-15s %-30s %s" % (label, text, c))


def petscii(bs):
    # 1-26 are the letters in screen code: shown in lower case
    return "".join(chr(b) if 32 <= b < 91 else chr(b + 96) if 1 <= b <= 26 else "." for b in bs)


breaks = set(PATCHES) | {a + n for a, (n, _) in PATCHES.items()}
patch_end = [None]


def mark(a):
    """Opens and closes the .if NEWVER blocks around the changed areas."""
    if a == patch_end[0]:
        w("                .endif")
        patch_end[0] = None
    if a in PATCHES:
        n, new = PATCHES[a]
        w("                .if NEWVER")
        if a in labels:
            w(labels[a])
        for t in new:
            w("                " + t)
        w("                .cerror * != $%04x, \"patch has the wrong length\"" % (a + n))
        w("                .else")
        patch_end[0] = a + n


def emit_data(a, b):
    """Emits the range [a, b) as data."""
    while a < b:
        mark(a)
        e = a + 1
        while e < b and e not in labels and e not in breaks:
            e += 1
        lab = labels.get(a, "")
        if a in entry_names and entry_names[a][1]:
            w("")
            w("; " + entry_names[a][1])
        chunk = mem[a - BASE:e - BASE]
        if len(chunk) >= 4 and len(set(chunk)) == 1 and not any((a + k) in SYM_BYTES for k in range(len(chunk))):
            note = {0xEA: "padding nops", 0x00: "zeros"}.get(chunk[0], "")
            line(a, lab, ".fill %d, $%02x" % (len(chunk), chunk[0]), note)
        else:
            for i in range(0, len(chunk), 8):
                part = chunk[i:i + 8]
                items = [symhalf(SYM_BYTES[a + i + k]) if (a + i + k) in SYM_BYTES else "$%02x" % x
                         for k, x in enumerate(part)]
                line(a + i, lab if i == 0 else "", ".byte " + ",".join(items), petscii(part))
        a = e


w("; " + "=" * 76)
w("; THE DUEL  -  C&L (Carlo & Lorenzo Barazzetta), 1985  -  Commodore 64")
w(";")
w("; Disassembly of the original, generated by tools/disasm.py from")
w("; TheDuel.D64. 64tass syntax. Reassembling it gives a file identical")
w("; to the original (checked by tools/build.py).")
w(";")
w("; With NEWVER=1 the new version is assembled instead: the .if NEWVER blocks")
w("; hold the changes (PATCHES table in tools/disasm.py) and include the new")
w("; hand-written code in src/newcode.asm and src/newdata.asm.")
w(";")
w("; DO NOT EDIT BY HAND: this file is regenerated. Names and comments are")
w("; added in the tables of tools/disasm.py.")
w(";")
w("; Each line shows the original address on the right.")
w("; Labels: sub_ = called with JSR, l_ = jump/branch target, d_ = data.")
w("; " + "=" * 76)
w("")
used_hw = set()
for a, (mn, mode, val) in code.items():
    if mode in ("abs", "abx", "aby", "ind") and not inside(val) and val in HW:
        used_hw.add(val)
for a in sorted(used_hw):
    w("%-15s = $%04x" % (HW[a], a))
w("")
w("                .weak")
w("ORIGLOOK        = 0             ; -D ORIGLOOK=1: the 1985 game playing by itself, for captures (see credits.asm)")
w("                .endweak")
w("")
w("; zero page variables")
ZP_MARK = len(out)
w("")
w("%-15s * = $%04x" % ("", BASE))
w("")

pc = BASE
while pc < END:
    if pc in code:
        mark(pc)
        mn, mode, val = code[pc]
        n = LEN[mode]
        if mn == "nop" and pc not in entry_names:
            # group runs of NOPs
            e = pc + 1
            while e < END and e in code and code[e][0] == "nop" and e not in labels and e not in breaks:
                e += 1
            if e - pc >= 3:
                line(pc, labels.get(pc, ""), ".fill %d, $ea" % (e - pc), "nop x%d" % (e - pc))
                pc = e
                continue
        if pc in entry_names:
            w("")
            if entry_names[pc][1]:
                w("; " + entry_names[pc][1])
        elif pc in labels and labels[pc].startswith("sub_"):
            w("")
        arg = "#" + symhalf(SYM_IMM[pc]) if pc in SYM_IMM else operand(pc, mn, mode, val)
        line(pc, labels.get(pc, ""), ("%s %s" % (mn, arg)).rstrip())
        if mn in ("rts", "rti", "jmp"):
            w("")
        pc += n
    else:
        e = pc
        while e < END and e not in code:
            e += 1
        emit_data(pc, e)
        pc = e

mark(END)
w("")
w("                .if NEWVER")
for t in TAIL:
    w("                " + t)
w("                .endif")

out[ZP_MARK:ZP_MARK] = ["%-15s = $%02x" % (ZP[a], a) for a in sorted(used_zp)]

os.makedirs(os.path.dirname(OUT), exist_ok=True)
os.makedirs(os.path.dirname(PRG), exist_ok=True)
open(OUT, "w", encoding="ascii", newline="\n").write("\n".join(out) + "\n")
open(PRG, "wb").write(raw)

ncode = len(owner)
print("program $%04X-$%04X (%d bytes): code %d bytes, data %d bytes, %d instructions, %d labels"
      % (BASE, END - 1, len(mem), ncode, len(mem) - ncode, len(code), len(labels)))
for p in problems:
    print("WARNING:", p)

if "--report" in sys.argv:
    # unreached areas that are not padding: possible data or hidden code
    pc = BASE
    while pc < END:
        if pc in owner:
            pc += 1
            continue
        e = pc
        while e < END and e not in owner:
            e += 1
        chunk = mem[pc - BASE:e - BASE]
        if len(set(chunk)) > 1:
            print("data $%04X-$%04X (%4d)  %s" % (pc, e - 1, e - pc, chunk[:24].hex(" ")))
        pc = e
