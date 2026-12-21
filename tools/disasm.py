"""Disassembla THE DUEL dal D64 originale in sorgente 64tass.

Uso:  python tools/disasm.py [--report]

Segue il flusso del codice a partire dagli ingressi noti (ENTRIES) per
distinguere codice e dati; tutto cio' che non viene raggiunto e' emesso come
dati. Scrive src/theduel.asm e original/theduel.prg.
"""
import os
import sys

from opcodes import OPS, LEN, read_prg_from_d64

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
D64 = os.path.join(ROOT, "TheDuel.D64")
OUT = os.path.join(ROOT, "src", "theduel.asm")
PRG = os.path.join(ROOT, "original", "theduel.prg")

# Ingressi del codice: (indirizzo, nome, commento)
ENTRIES = [
    (0x1F40, "start", "ingresso da BASIC: SYS 8000. Installa una finta cartuccia a $8000 e fa un reset"),
    (0x1F60, "cold_start", "dopo il reset: imposta vettori, CIA, banco VIC e copia la grafica a $4000"),
    (0x0840, "game_init", "avvio/riavvio del gioco (anche vettore NMI = tasto RESTORE)"),
    (0x08F0, "irq_music", "routine IRQ: player musicale"),
    (0x1A10, "print_credits", "stampa i crediti con CHROUT. Mai richiamata dal gioco (si lancia da BASIC con SYS 6672)"),
]
# Ingressi aggiuntivi trovati a mano (codice non raggiunto dal flusso)
EXTRA_ENTRIES = []

# Tabelle di salto usate con JMP ($0008): (tabella byte bassi, tabella byte alti, voci)
JUMP_TABLES = [
    (0x1078, 0x1088, 8),
    (0x10B4, 0x10C4, 8),
]

# Byte che in realta' sono meta' di un indirizzo: indirizzo del byte -> ("<" o ">", destinazione)
SYM_BYTES = {
    0x1F57: ("<", 0x1F60), 0x1F58: (">", 0x1F60),   # vettore cartuccia: reset
    0x1F59: ("<", 0x1F60), 0x1F5A: (">", 0x1F60),   # vettore cartuccia: NMI
    0x1F6D: ("<", 0x08F0), 0x1F6E: (">", 0x08F0),   # vettore IRQ
}
# Operandi immediati che sono meta' di un indirizzo: indirizzo dell'istruzione -> ("<" o ">", destinazione)
SYM_IMM = {
    0x1FF3: ("<", 0x0840), 0x1FF8: (">", 0x0840),   # vettore NMI = game_init
}

# Nomi dati dall'analisi: indirizzo -> (nome, commento)
NAMES = {
    0x0880: ("sid_init", "29 valori iniziali dei registri SID"),
    0x0918: ("mus_v1_lo", "voce 1: frequenza bassa, 8 note"),
    0x0920: ("mus_v1_hi", "voce 1: frequenza alta, 8 note"),
    0x0960: ("mus_v2_dur", "voce 2: durate"),
    0x0A60: ("mus_v2_lo", "voce 2: frequenza bassa"),
    0x0B60: ("mus_v2_hi", "voce 2: frequenza alta"),
    0x1F6D: ("vectors", "vettori copiati in $0314: IRQ, BRK, NMI"),
    0x1990: ("scroll_text", "testo scorrevole del titolo, in codici schermo"),
    0x1A20: ("credits_text", "testo dei crediti in PETSCII, $65 caratteri"),
    0x2000: ("gfx_data", "4096 byte di grafica (caratteri e sprite) copiati a $4000-$4FFF, banco VIC 1"),
    0x0C90: ("vic_init", "47 valori iniziali dei registri VIC ($d000-$d02e)"),
    0x0D50: ("txt_ready", "scritta READY! mostrata durante la preparazione del campo"),
    0x0D68: ("sprptr_init", "fotogrammi iniziali degli 8 sprite"),
    0x0E30: ("cactus_pos_lo", "posizione a schermo dei 6 cactus (byte bassi); stessa tabella usata per colpirli"),
    0x0E36: ("cactus_pos_hi", "posizione a schermo dei 6 cactus (byte alti)"),
    0x0E9E: ("txt_to", "scritta TO tra i due punteggi"),
    0x1200: ("p1_shot_tab", "G1, 4 byte per mira: scostamento X e Y del proiettile, passo verticale, inutilizzato"),
    0x12D0: ("p2_shot_tab", "G2, 4 byte per mira: scostamento X e Y del proiettile, passo verticale, inutilizzato"),
    0x1580: ("cactus_colors", "colore del cactus secondo i punti rimasti"),
    0x1880: ("txt_press_fire", "scritta PRESS FIRE"),
    0x1A85: ("free_area", "spazio libero (zeri) nell'originale"),
    0x1F57: ("cart_header", "copiato a $8000: vettori reset/NMI + firma CBM80"),
    0x1078: ("p1_state_lo", "giocatore 1: tabella di salto per fotogramma sprite (byte bassi)"),
    0x1088: ("p1_state_hi", "giocatore 1: tabella di salto (byte alti)"),
    0x10B4: ("p2_state_lo", "giocatore 2: tabella di salto per fotogramma sprite (byte bassi)"),
    0x10C4: ("p2_state_hi", "giocatore 2: tabella di salto (byte alti)"),
}

# Modifiche della nuova versione, attive assemblando con NEWVER=1 (con NEWVER=0 si
# ottiene l'originale): indirizzo -> (byte originali sostituiti, righe nuove).
# Le righe nuove devono occupare esattamente gli stessi byte.
JOY2_READS = [0x0F60, 0x0F8C, 0x0FA0, 0x0FB8, 0x0FD0, 0x1040, 0x104B, 0x10F3, 0x1133, 0x1163, 0x1250, 0x1910]
PATCHES = {a: (3, ["jsr joy2_read"]) for a in JOY2_READS}   # joystick 2 vero oppure del computer
PATCHES.update({
    0x0897: (1, [".byte $00"]),                             # SID: nessuna voce passa dal filtro
    0x08F0: (0x0C60 - 0x08F0, ['.include "music.asm"',      # nuova colonna sonora al posto del vecchio player
                               '.cerror * > $0c60, "musica troppo lunga"',
                               ".fill $0c60 - *, $ea"]),
    0x1075: (3, ["jmp ai_hook"]),                           # a ogni giro del ciclo: decisioni del computer
    0x18AE: (3, ["jmp splash_menu"]),                       # fine partita: si torna al menu
    0x1A85: (0x1F40 - 0x1A85, ['.include "newcode.asm"',    # spazio libero: codice nuovo
                               '.cerror * > $1f40, "codice nuovo troppo lungo"',
                               ".fill $1f40 - *, 0"]),
    0x1FC3: (13, ["jsr splash_install", ".fill 10, $ea"]),  # all'avvio: sistema i dati della splash
    0x1FF3: (2, ["lda #<splash_menu"]),                     # tasto RESTORE: si torna al menu
    0x1FF8: (2, ["lda #>splash_menu"]),
    0x1FFD: (3, ["jmp splash_menu"]),                     # all'avvio: splash e menu invece del gioco
})
# Righe aggiunte dopo la fine del programma originale nella nuova versione
TAIL = ['.include "newdata.asm"']

# Routine e punti del codice con un nome: indirizzo -> (nome, commento)
CODE_NAMES = {
    0x0C60: ("round_init", "inizio di un round: schermo spento, registri VIC, campo ridisegnato"),
    0x0EC8: ("loop_delay", "breve attesa, poi un nuovo giro del ciclo principale"),
    0x0ED0: ("p1_move", "giocatore 1: movimento col joystick in porta 1 (rallentato da p1_delay) e animazione delle gambe"),
    0x0F60: ("p2_move", "giocatore 2: movimento col joystick in porta 2 (rallentato da p2_delay) e animazione delle gambe"),
    0x1020: ("p1_aim", "giocatore 1: sceglie il fotogramma di mira: dritto $29, in alto $2a, in basso $2b"),
    0x1040: ("p2_aim", "giocatore 2: sceglie il fotogramma di mira: dritto $35, in alto $36, in basso $37"),
    0x1060: ("main_loop", "ciclo principale: esegue lo stato del giocatore 1 (fotogramma sprite - $28)"),
    0x1090: ("main_p2", "esegue lo stato del giocatore 2 (fotogramma sprite - $34)"),
    0x10AC: ("jump_state", ""),
    0x1150: ("p1_st_normal", "G1 stato $28, pistola carica: si muove; premendo il fuoco passa alla mira"),
    0x1190: ("p1_st_aim_mid", "G1 stato $29: mira dritta"),
    0x1198: ("p1_st_aim_up", "G1 stato $2a: mira in alto"),
    0x11A0: ("p1_st_aim_down", "G1 stato $2b: mira in basso"),
    0x10D0: ("p1_st_empty", "G1 stato $2c, pistola scarica: si muove; ogni pressione del fuoco carica un colpo"),
    0x1110: ("p1_st_loading", "G1 stato $2d: attende il rilascio del fuoco; con 6 colpi torna allo stato $28"),
    0x17B0: ("p1_st_dying", "G1 stato $2e, colpito: dopo una pausa cade a terra e il giocatore 2 fa un punto"),
    0x1830: ("p1_st_dead", "G1 stato $2f, a terra: PRESS FIRE lampeggia; il fuoco avvia il round successivo"),
    0x1170: ("p1_aim_check", "G1 in mira: con proiettile in volo si muove soltanto; col fuoco premuto aggiorna la mira; al rilascio ritorna al chiamante, che spara"),
    0x11B0: ("p1_shoot", "G1 spara: X = 0/4/8 (dritto/alto/basso) indice in p1_shot_tab; attiva lo sprite 6 e il rumore"),
    0x1210: ("p1_ammo_dec", "G1: toglie un colpo dal contatore e dalla fila di proiettili a schermo"),
    0x1160: ("p2_st_normal", "G2 stato $34, pistola carica"),
    0x1260: ("p2_st_aim_mid", "G2 stato $35: mira dritta"),
    0x1268: ("p2_st_aim_up", "G2 stato $36: mira in alto"),
    0x1270: ("p2_st_aim_down", "G2 stato $37: mira in basso"),
    0x10F0: ("p2_st_empty", "G2 stato $38, pistola scarica"),
    0x1130: ("p2_st_loading", "G2 stato $39: attende il rilascio del fuoco"),
    0x17F0: ("p2_st_dying", "G2 stato $3a, colpito: cade a terra e il giocatore 1 fa un punto"),
    0x18C0: ("p2_st_dead", "G2 stato $3b, a terra: PRESS FIRE lampeggia"),
    0x1240: ("p2_aim_check", "G2 in mira (come p1_aim_check)"),
    0x1280: ("p2_shoot", "G2 spara: attiva lo sprite 7 e il rumore"),
    0x12E0: ("p2_ammo_dec", "G2: toglie un colpo dal contatore e dalla fila a schermo"),
    0x1300: ("frame_update", "parte comune del ciclo: spegne il rumore dello sparo, muove proiettili e carro"),
    0x1310: ("b1_update", "proiettile del giocatore 1 (sprite 6): avanza verso destra"),
    0x1380: ("b1_out", "proiettile 1 uscito dal campo"),
    0x1385: ("b1_off", "spegne il proiettile 1; se il giocatore 1 e' vivo ne ripristina lo stato"),
    0x1760: ("p1_restore_state", "G1 torna allo stato $28, o $2c se ha finito i colpi"),
    0x1770: ("b1_disable", ""),
    0x13B0: ("b2_update", "proiettile del giocatore 2 (sprite 7): avanza verso sinistra"),
    0x1420: ("b2_out", "proiettile 2 uscito dal campo"),
    0x1425: ("b2_off", "spegne il proiettile 2; se il giocatore 2 e' vivo ne ripristina lo stato"),
    0x1780: ("p2_restore_state", "G2 torna allo stato $34, o $38 se ha finito i colpi"),
    0x1790: ("b2_disable", ""),
    0x1440: ("wagon_update", "carro (sprite 4 e 5): sale lungo il centro del campo, con animazione delle ruote"),
    0x1478: ("wagon_random", "carro fermo: parte in un momento casuale"),
    0x14A8: ("b1_collide", "collisioni del proiettile 1: cactus, carro, giocatore 2"),
    0x14B0: ("b2_collide", "collisioni del proiettile 2: cactus, carro, giocatore 1"),
    0x14C8: ("bullets_vs_cactus", "legge la collisione sprite-sfondo: un proiettile che tocca un cactus si spegne e lo danneggia"),
    0x14F4: ("b1_find_cactus", "trova il cactus (0-5) colpito dal proiettile 1 in base alla posizione"),
    0x15BC: ("b2_find_cactus", "trova il cactus (0-5) colpito dal proiettile 2 in base alla posizione"),
    0x1538: ("cactus_damage", "toglie un punto al cactus: cambia colore, e a zero viene cancellato"),
    0x1584: ("cactus_erase", "cancella dallo schermo il cactus distrutto"),
    0x1620: ("b1_vs_wagon", "il proiettile 1 si ferma contro il carro, che accelera"),
    0x1640: ("b2_vs_wagon", "il proiettile 2 si ferma contro il carro, che accelera"),
    0x1660: ("b1_vs_p2", "proiettile 1 contro giocatore 2: al corpo lo uccide, alle gambe lo ferisce (gambe rosse, velocita' dimezzata)"),
    0x16E0: ("b2_vs_p1", "proiettile 2 contro giocatore 1: al corpo lo uccide, alle gambe lo ferisce"),
    0x18A0: ("next_round", "fuoco premuto dal giocatore a terra: nuovo round, o nuova partita se qualcuno e' a 9"),
    0x1930: ("scroll_update", "a partita finita (un punteggio a 9) fa scorrere il testo sulla riga in basso"),
}

# Variabili in pagina zero: indirizzo -> nome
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
# $10-$15 durante l'inizializzazione sono usati come puntatori/variabili di comodo:
# i nomi valgono solo nel codice di gioco compreso in questo intervallo.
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
END = BASE + len(mem)  # esclusivo


def inside(a):
    return BASE <= a < END


def byte(a):
    return mem[a - BASE]


# ---------------------------------------------------------------- tracciamento
code = {}        # indirizzo di inizio istruzione -> (mn, modo, operando)
owner = {}       # indirizzo -> inizio dell'istruzione che lo contiene
refs = {}        # indirizzo interno referenziato -> insieme di tipi ("jsr", "jmp", "br", "data")
problems = []
data_starts = set()   # inizi di tabelle lette con indirizzamento indicizzato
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
                break  # il flusso sequenziale arriva su una tabella: il branch precedente e' sempre preso
            first = False
            if pc in owner:
                problems.append("flusso entra a meta' istruzione a $%04X" % pc)
                break
            op = byte(pc)
            if op not in OPS:
                problems.append("opcode non documentato $%02X a $%04X" % (op, pc))
                break
            mn, mode = OPS[op]
            n = LEN[mode]
            if pc + n > END or any((pc + k) in owner for k in range(1, n)):
                problems.append("istruzione sovrapposta a $%04X" % pc)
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
        problems.append("tabella $%04X letta con indice ma decodificata come codice" % a)

# ---------------------------------------------------------------- etichette
labels = {}
entry_names = {a: (n, c) for a, n, c in ENTRIES}
entry_names.update(NAMES)
entry_names.update(CODE_NAMES)
for a in sorted(set(refs) | set(entry_names) | set(EXTRA_ENTRIES) | data_starts):
    if a in owner and owner[a] != a:
        continue  # dentro un'istruzione: si usa etichetta+offset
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
    """Espressione simbolica per un indirizzo a 16 bit."""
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
            s = "@w " + s  # indirizzo assoluto in pagina zero: forza i 16 bit
        return FMT[mode] % s
    if mode != "imm" and val in ZP and (val not in ZP_SCOPED or ZP_SCOPE[0] <= pc < ZP_SCOPE[1]):
        used_zp.add(val)
        return FMT[mode].replace("$%02x", "%s") % ZP[val]
    if val == 0x21 and mode == "zp":      # byte alto di una variabile a 16 bit
        used_zp.add(val - 1)
        return "%s+1" % ZP[val - 1]
    return FMT[mode] % val


def symhalf(t):
    return t[0] + sym(t[1])


# ---------------------------------------------------------------- emissione
out = []
w = out.append


def line(addr, label, text, comment=""):
    c = "; %04X" % addr
    if comment:
        c += "  " + comment
    w("%-15s %-30s %s" % (label, text, c))


def petscii(bs):
    # 1-26 sono le lettere in codice schermo: mostrate in minuscolo
    return "".join(chr(b) if 32 <= b < 91 else chr(b + 96) if 1 <= b <= 26 else "." for b in bs)


breaks = set(PATCHES) | {a + n for a, (n, _) in PATCHES.items()}
patch_end = [None]


def mark(a):
    """Apre e chiude i blocchi .if NEWVER attorno alle zone modificate."""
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
        w("                .cerror * != $%04x, \"modifica di lunghezza sbagliata\"" % (a + n))
        w("                .else")
        patch_end[0] = a + n


def emit_data(a, b):
    """Emette come dati l'intervallo [a, b)."""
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
            note = {0xEA: "nop di riempimento", 0x00: "zeri"}.get(chunk[0], "")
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
w("; Disassemblato dell'originale, generato da tools/disasm.py a partire da")
w("; TheDuel.D64. Sintassi 64tass. Riassemblato produce un file identico")
w("; all'originale (verifica: tools/build.py).")
w(";")
w("; Con NEWVER=1 si assembla invece la nuova versione: i blocchi .if NEWVER")
w("; contengono le modifiche (tabella PATCHES di tools/disasm.py) e includono")
w("; il codice nuovo, scritto a mano in src/newcode.asm e src/newdata.asm.")
w(";")
w("; NON MODIFICARE A MANO: il file viene rigenerato. Nomi e commenti si")
w("; aggiungono nelle tabelle di tools/disasm.py.")
w(";")
w("; Ogni riga riporta a destra l'indirizzo originale.")
w("; Etichette: sub_ = richiamata con JSR, l_ = salto/branch, d_ = dati.")
w("; " + "=" * 76)
w("")
used_hw = set()
for a, (mn, mode, val) in code.items():
    if mode in ("abs", "abx", "aby", "ind") and not inside(val) and val in HW:
        used_hw.add(val)
for a in sorted(used_hw):
    w("%-15s = $%04x" % (HW[a], a))
w("")
w("; variabili in pagina zero")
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
            # raggruppa le sequenze di NOP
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
print("programma $%04X-$%04X (%d byte): codice %d byte, dati %d byte, %d istruzioni, %d etichette"
      % (BASE, END - 1, len(mem), ncode, len(mem) - ncode, len(code), len(labels)))
for p in problems:
    print("ATTENZIONE:", p)

if "--report" in sys.argv:
    # zone non raggiunte che non sono riempimento: possibili dati o codice nascosto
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
            print("dati $%04X-$%04X (%4d)  %s" % (pc, e - 1, e - pc, chunk[:24].hex(" ")))
        pc = e
