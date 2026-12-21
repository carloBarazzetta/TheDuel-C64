; ============================================================================
; THE DUEL - nuova colonna sonora (2026), inclusa da theduel.asm al posto del
; player originale ($08F0-$0C5F) quando si assembla con NEWVER=1.
;
; Brano originale in stile "spaghetti western", 16 battute in re minore:
;   voce 2 = fischio: onda triangolare acuta, attacco "strisciato" dal basso
;            e vibrato ampio che parte sulle note tenute
;   voce 1 = accompagnamento che alterna tre strumenti: basso pizzicato,
;            colpi di batteria (rumore) al galoppo, campana a inizio frase
; La voce 3 non viene mai toccata: serve al gioco per gli spari e per i
; numeri casuali.
;
; Il player e' la routine IRQ (timer CIA, circa 61 volte al secondo).
; Unita' di tempo = una semicroma = TEMPO interrupt; una battuta = 16 unita'.
; ============================================================================

TEMPO           = 8             ; interrupt per semicroma (8 = circa 114 semiminime al minuto)
GATE_OFF_AT     = 2             ; interrupt prima dell'unita' successiva in cui si chiudono le note
VIB_DELAY       = 14            ; interrupt di nota tenuta prima che parta il vibrato
BEND            = 4             ; durata in interrupt della "strisciata" iniziale del fischio

; ---------------------------------------------------------------------------
irq_music_new   dec mus_tempo
                beq mus_unit
                lda mus_tempo
                cmp #GATE_OFF_AT
                bne +
                lda acc_ctrl            ; chiude la nota dell'accompagnamento
                and #$fe
                sta SID_V1_CTRL
                lda mel_dur
                cmp #1
                bne +
                lda #$10                ; ultima unita' della nota: chiude anche il fischio
                sta SID_V2_CTRL
+               jmp mus_fx

mus_unit        lda #TEMPO
                sta mus_tempo
                ; --- accompagnamento: lo schema della battuta dice quale strumento suona
                ldx mus_bar
                lda bar_root,x
                sta acc_root
                lda bar_pat,x
                clc
                adc mus_step
                tax
                lda acc_patterns,x
                beq acc_done            ; 0 = lascia risuonare
                tax                     ; X = strumento
                lda ins_noff,x
                bmi acc_noise
                clc
                adc acc_root            ; strumento intonato: nota dell'accordo
                tay
                lda freq_lo-1,y
                sta SID_V1_FREQ_LO
                lda freq_hi-1,y
                sta SID_V1_FREQ_HI
                bne acc_env
acc_noise       lda #0                  ; batteria: rumore ad altezza fissa
                sta SID_V1_FREQ_LO
                lda ins_nfreq,x
                sta SID_V1_FREQ_HI
acc_env         lda #$00
                sta $d402               ; impulso stretto: suono "pizzicato"
                lda #$04
                sta $d403
                lda ins_ad,x
                sta $d405
                lda ins_sr,x
                sta $d406
                lda ins_ctrl,x
                sta acc_ctrl
                sta SID_V1_CTRL
acc_done        inc mus_step
                lda mus_step
                and #15
                sta mus_step
                bne mus_melody
                inc mus_bar
                lda mus_bar
                and #15
                sta mus_bar
                ; --- melodia
mus_melody      dec mel_dur
                bne mus_fx
                ldx mel_pos
                lda mel_data,x
                cmp #$ff
                bne +
                ldx #0                  ; fine del brano: da capo
                lda mel_data
+               tay
                lda mel_data+1,x
                sta mel_dur
                inx
                inx
                stx mel_pos
                cpy #0
                bne +
                lda #$10                ; pausa
                sta SID_V2_CTRL
                bne mus_exit
+               lda freq_lo-1,y
                sta mel_flo
                lda freq_hi-1,y
                sta mel_fhi
                lda #$48
                sta $d40c               ; attacco morbido
                lda #$ca
                sta $d40d               ; sustain alto, rilascio dolce
                lda #BEND
                sta mel_bend
                lda #0
                sta vib_t
                sta vib_phase
                lda #$11
                sta SID_V2_CTRL         ; onda triangolare
                ; --- effetti del fischio, a ogni interrupt
mus_fx          ldx mel_bend
                beq mus_vib
                dec mel_bend            ; strisciata: parte circa un semitono sotto e sale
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
                lda mel_flo             ; nota + scostamento
                clc
                adc mus_tmp
                sta SID_V2_FREQ_LO
                lda mel_fhi
                adc mus_tmp+1
                sta SID_V2_FREQ_HI
mus_exit        jmp KERNAL_IRQ_EXIT
mus_sub         lda mel_flo             ; nota - scostamento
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

; mus_tmp = byte alto della frequenza moltiplicato per 2^X: ogni unita' vale circa lo 0,4% della nota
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

; vibrato: 12 passi per oscillazione (circa 5 al secondo). Bit 7 = sotto la nota,
; valore = ampiezza (1 = 0,4%, 2 = 0,8%, 3 = 1,6%), 0 = nota esatta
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
; Tabella delle frequenze SID (PAL), da do2 a fa7. Nota n (1 = do2) -> freq[n-1].
; ---------------------------------------------------------------------------
NOTES           = 66
sid_freqs       = round(440.0 * 2.0 ** ((range(NOTES) - 33) / 12.0) * 16777216.0 / 985248.0)
freq_lo         .byte <sid_freqs
freq_hi         .byte >sid_freqs

; nomi delle note: ottava 2 = da 1 a 12, ottava 3 = da 13 a 24, ...
nR   = 0                        ; pausa
nC2  = 1
nD2  = 3
nF2  = 6
nG2  = 8
nA2  = 10
nBb2 = 11
nD6  = 51
nF6  = 54
nG6  = 56
nA6  = 58
nBb6 = 59
nC7  = 61
nCs7 = 62
nD7  = 63
nE7  = 65
nF7  = 66

; ---------------------------------------------------------------------------
; Strumenti dell'accompagnamento (voce 1). Indice 0 non usato.
; ---------------------------------------------------------------------------
iBASS  = 1                      ; basso pizzicato sulla fondamentale dell'accordo
iFIFTH = 2                      ; basso sulla quinta
iTICK  = 3                      ; colpetto secco (zoccoli)
iDRUM  = 4                      ; colpo di tamburo
iBELL  = 5                      ; campana, sulla quinta tre ottave e mezzo sopra

ins_ctrl        .byte 0, $41, $41, $81, $81, $11    ; forma d'onda + gate
ins_ad          .byte 0, $0a, $0a, $02, $07, $0b    ; attacco/decadimento
ins_sr          .byte 0, $08, $08, $00, $05, $0b    ; sustain/rilascio
ins_noff        .byte 0, 0, 7, $ff, $ff, 43         ; semitoni sopra la fondamentale ($ff = rumore)
ins_nfreq       .byte 0, 0, 0, $50, $12, 0          ; altezza del rumore

; Schemi ritmici di una battuta (16 semicrome), al galoppo
acc_patterns
pat_gallop      .byte iBASS, 0, iTICK, iTICK, iDRUM, 0, iTICK, iTICK
                .byte iFIFTH, 0, iTICK, iTICK, iDRUM, 0, iTICK, iTICK
pat_bell        .byte iBELL, 0, 0, 0, iDRUM, 0, iTICK, iTICK
                .byte iBASS, 0, iTICK, iTICK, iDRUM, 0, iTICK, iTICK

pG = pat_gallop - acc_patterns
pB = pat_bell - acc_patterns

; per ciascuna delle 16 battute: fondamentale dell'accordo e schema ritmico
;                     Rem   Rem   Do    Rem   Rem   Fa    Do    La
bar_root        .byte nD2,  nD2,  nC2,  nD2,  nD2,  nF2,  nC2,  nA2
;                     Rem   Rem   Sib   Fa    Solm  La    Rem   Rem
                .byte nD2,  nD2,  nBb2, nF2,  nG2,  nA2,  nD2,  nD2
bar_pat         .byte pB, pG, pG, pG, pB, pG, pG, pG
                .byte pB, pG, pG, pG, pB, pG, pB, pG

; ---------------------------------------------------------------------------
; Melodia: coppie nota, durata in semicrome. $ff = fine (si ricomincia).
; Ogni riga e' una battuta (16 semicrome).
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
