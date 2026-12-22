; ============================================================================
; THE DUEL - new soundtrack (2026), included by theduel.asm in place of the
; original player ($08F0-$0C5F) when assembling with NEWVER=1.
;
; Original tune in "spaghetti western" style, 16 bars in D minor:
;   voice 2 = whistle: high triangle wave, attack "scooped" from below
;            and a wide vibrato that starts on held notes
;   voice 1 = accompaniment: one long deep bass note, one drum hit
;            (noise), two short bass notes
; Voice 3 is never touched: the game needs it for the shots and for the
; random numbers.
;
; The player is the IRQ routine (CIA timer, about 61 times per second).
; Time unit = one sixteenth note = TEMPO interrupts; one bar = 16 units.
; ============================================================================

TEMPO           = 10            ; interrupts per sixteenth note (10 = about 92 quarter notes per minute)
GATE_OFF_AT     = 2             ; interrupts before the next unit at which notes are gated off
VIB_DELAY       = 14            ; interrupts a note is held before the vibrato starts
BEND            = 4             ; length in interrupts of the whistle's initial scoop

; ---------------------------------------------------------------------------
irq_music_new   dec mus_tempo
                beq mus_unit
                lda mus_tempo
                cmp #GATE_OFF_AT
                bne +
                ldx mus_step            ; gates off the accompaniment note only if another one
                lda acc_pattern,x       ; follows right away: this keeps the bass sustained
                beq mus_gate2
                lda acc_ctrl
                and #$fe
                sta SID_V1_CTRL
mus_gate2       lda mel_dur
                cmp #1
                bne +
                lda #$10                ; last unit of the note: gates off the whistle too
                sta SID_V2_CTRL
+               jmp mus_fx

mus_unit        lda #TEMPO
                sta mus_tempo
                ; --- accompaniment: the rhythm pattern says which instrument plays
                ldx mus_bar
                lda bar_root,x
                sta acc_root
                ldx mus_step
                lda acc_pattern,x
                beq acc_done            ; 0 = let it ring
                tax                     ; X = instrument
                lda ins_noff,x
                bmi acc_noise
                clc
                adc acc_root            ; bass: chord note
                tay
                lda freq_lo-1,y
                sta SID_V1_FREQ_LO
                lda freq_hi-1,y
                sta SID_V1_FREQ_HI
                ldy ins_ctrl,x
                bne acc_env
acc_noise       lda #0                  ; drum: noise at a fixed pitch
                sta SID_V1_FREQ_LO
                lda ins_nfreq,x
                sta SID_V1_FREQ_HI
                ldy ins_ctrl,x
acc_env         lda #$00
                sta $d402               ; narrow pulse: "plucked" sound
                lda #$04
                sta $d403
                lda ins_ad,x
                sta $d405
                lda ins_sr,x
                sta $d406
                sty acc_ctrl
                sty SID_V1_CTRL
acc_done        inc mus_step
                lda mus_step
                and #15
                sta mus_step
                bne mus_melody
                inc mus_bar
                lda mus_bar
                and #15
                sta mus_bar
                ; --- melody
mus_melody      dec mel_dur
                bne mus_fx
                ldx mel_pos
                lda mel_data,x
                cmp #$ff
                bne +
                ldx #0                  ; end of the tune: start again
                lda mel_data
+               tay
                lda mel_data+1,x
                sta mel_dur
                inx
                inx
                stx mel_pos
                cpy #0
                bne +
                lda #$10                ; rest
                sta SID_V2_CTRL
                jmp mus_fx
+               lda freq_lo-1,y
                sta mel_flo
                lda freq_hi-1,y
                sta mel_fhi
                lda #$48
                sta $d40c               ; soft attack
                lda #$ca
                sta $d40d               ; high sustain, gentle release
                lda #BEND
                sta mel_bend
                lda #0
                sta vib_t
                sta vib_phase
                lda #$11
                sta SID_V2_CTRL         ; triangle wave
                ; --- whistle effects, at every interrupt
mus_fx          ldx mel_bend
                beq mus_vib
                dec mel_bend            ; scoop: starts about a semitone below and rises
                jsr mus_shift
                jmp mus_sub
mus_vib         lda vib_t
                cmp #VIB_DELAY
                bcs +
                inc vib_t
                bne mus_base
+               ldx vib_phase
                inx
                cpx #12
                bne +
                ldx #0
+               stx vib_phase
                lda vib_tab,x
                beq mus_base
                pha
                and #$7f
                tax
                dex
                jsr mus_shift
                pla
                bmi mus_sub
                lda mel_flo             ; note + offset
                clc
                adc mus_tmp
                sta SID_V2_FREQ_LO
                lda mel_fhi
                adc mus_tmp+1
                sta SID_V2_FREQ_HI
mus_exit        jmp KERNAL_IRQ_EXIT
mus_sub         lda mel_flo             ; note - offset
                sec
                sbc mus_tmp
                sta SID_V2_FREQ_LO
                lda mel_fhi
                sbc mus_tmp+1
                sta SID_V2_FREQ_HI
                jmp KERNAL_IRQ_EXIT
mus_base        lda mel_flo
                sta SID_V2_FREQ_LO
                lda mel_fhi
                sta SID_V2_FREQ_HI
                jmp KERNAL_IRQ_EXIT

; mus_tmp = frequency high byte times 2^X: each unit is about 0.4% of the note
mus_shift       lda #0
                sta mus_tmp+1
                lda mel_fhi
-               dex
                bmi +
                asl a
                rol mus_tmp+1
                jmp -
+               sta mus_tmp
                rts

; vibrato: 12 steps per cycle (about 5 per second). Bit 7 = below the note,
; value = depth (1 = 0.4%, 2 = 0.8%, 3 = 1.6%), 0 = exact note
vib_tab         .byte 0, 2, 3, 3, 2, 0, 0, $82, $83, $83, $82, 0

mus_tempo       .byte 1
mus_bar         .byte 0
mus_step        .byte 0
acc_root        .byte 0
acc_ctrl        .byte 0
mel_pos         .byte 0
mel_dur         .byte 1
mel_flo         .byte 0
mel_fhi         .byte 0
mel_bend        .byte 0
vib_t           .byte 0
vib_phase       .byte 0
mus_tmp         .word 0

; ---------------------------------------------------------------------------
; SID frequency table (PAL), from C1 to F7. Note n (1 = C1) -> freq[n-1].
; ---------------------------------------------------------------------------
NOTES           = 78
sid_freqs       = round(440.0 * 2.0 ** ((range(NOTES) - 45) / 12.0) * 16777216.0 / 985248.0)
freq_lo         .byte <sid_freqs
freq_hi         .byte >sid_freqs

; note names: octave 1 = 1 to 12, octave 2 = 13 to 24, ...
nR   = 0                        ; rest
nC1  = 1
nD1  = 3
nF1  = 6
nG1  = 8
nA1  = 10
nBb1 = 11
nD6  = 63
nF6  = 66
nG6  = 68
nA6  = 70
nBb6 = 71
nC7  = 73
nCs7 = 74
nD7  = 75
nE7  = 77
nF7  = 78

; ---------------------------------------------------------------------------
; Accompaniment instruments (voice 1). Index 0 is not used.
; ---------------------------------------------------------------------------
iBASS  = 1                      ; bass on the chord root
iFIFTH = 2                      ; bass on the fifth
iTICK  = 3                      ; dry tick (not used in the current pattern)
iDRUM  = 4                      ; drum hit

; The volume of a SID voice can only be set with the sustain level (high digit of ins_sr).
ins_ctrl        .byte 0, $41, $41, $81, $81         ; waveform + gate
ins_ad          .byte 0, $09, $09, $02, $07         ; attack/decay
ins_sr          .byte 0, $59, $59, $00, $05         ; sustain/release
ins_noff        .byte 0, 0, 7, $ff, $ff             ; semitones above the root ($ff = noise)
ins_nfreq       .byte 0, 0, 0, $50, $12             ; noise pitch

; Pattern of one bar (16 sixteenths): long bass (a quarter note), drum, two short basses;
; the second half is the same on the fifth. 0 = let the previous note ring.
acc_pattern     .byte iBASS, 0, 0, 0, iDRUM, 0, iBASS, iBASS
                .byte iFIFTH, 0, 0, 0, iDRUM, 0, iFIFTH, iFIFTH

; chord root of each of the 16 bars
;                     Dm    Dm    C     Dm    Dm    F     C     A
bar_root        .byte nD1,  nD1,  nC1,  nD1,  nD1,  nF1,  nC1,  nA1
;                     Dm    Dm    Bb    F     Gm    A     Dm    Dm
                .byte nD1,  nD1,  nBb1, nF1,  nG1,  nA1,  nD1,  nD1

; ---------------------------------------------------------------------------
; Melody: pairs of note, length in sixteenths. $ff = end (start again).
; Each line is one bar (16 sixteenths).
; ---------------------------------------------------------------------------
mel_data        .byte nA6, 8, nF6, 2, nG6, 2, nA6, 4
                .byte nD7, 12, nR, 4
                .byte nC7, 4, nBb6, 2, nA6, 2, nG6, 8
                .byte nA6, 12, nR, 4
                .byte nA6, 8, nF6, 2, nG6, 2, nA6, 4
                .byte nF7, 6, nE7, 2, nC7, 8
                .byte nE7, 4, nD7, 4, nC7, 4, nG6, 4
                .byte nE7, 6, nCs7, 2, nA6, 8
                .byte nD7, 8, nA6, 4, nF6, 4
                .byte nD6, 12, nR, 4
                .byte nD7, 4, nBb6, 4, nF6, 4, nBb6, 4
                .byte nC7, 12, nR, 4
                .byte nBb6, 4, nG6, 4, nD7, 4, nBb6, 4
                .byte nA6, 6, nCs7, 2, nE7, 8
                .byte nD7, 12, nA6, 4
                .byte nD6, 12, nR, 4
                .byte $ff
