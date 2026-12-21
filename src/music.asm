; ============================================================================
; THE DUEL - nuova colonna sonora (2026), inclusa da theduel.asm al posto del
; player originale ($08F0-$0C5F) quando si assembla con NEWVER=1.
;
; Brano originale in stile "spaghetti western", 16 battute in re minore:
;   voce 2 = fischio: onda triangolare acuta, attacco "strisciato" dal basso
;            e vibrato ampio che parte sulle note tenute
;   voce 1 = accompagnamento: basso profondo tenuto per mezza battuta; ogni
;            nota parte con un colpo di batteria (un attimo di rumore)
; La voce 3 non viene mai toccata: serve al gioco per gli spari e per i
; numeri casuali.
;
; Il player e' la routine IRQ (timer CIA, circa 61 volte al secondo).
; Unita' di tempo = una semicroma = TEMPO interrupt; una battuta = 16 unita'.
; ============================================================================

TEMPO           = 8             ; interrupt per semicroma (8 = circa 114 semiminime al minuto)
GATE_OFF_AT     = 2             ; interrupt prima dell'unita' successiva in cui si chiudono le note
VIB_DELAY       = 14            ; interrupt di nota tenuta prima che parta il vibrato
KICK            = 2             ; durata in interrupt del colpo di batteria in testa alle note del basso
BEND            = 4             ; durata in interrupt della "strisciata" iniziale del fischio

; ---------------------------------------------------------------------------
irq_music_new   dec mus_tempo
                beq mus_unit
                lda mus_tempo
                cmp #GATE_OFF_AT
                bne +
                ldx mus_step            ; chiude la nota dell'accompagnamento solo se subito dopo
                lda acc_pattern,x       ; ne arriva un'altra: cosi' il basso resta tenuto
                beq mus_gate2
                lda acc_ctrl
                and #$fe
                sta SID_V1_CTRL
mus_gate2       lda mel_dur
                cmp #1
                bne +
                lda #$10                ; ultima unita' della nota: chiude anche il fischio
                sta SID_V2_CTRL
+               jmp mus_fx

mus_unit        lda #TEMPO
                sta mus_tempo
                ; --- accompagnamento: lo schema ritmico dice quale strumento suona
                ldx mus_bar
                lda bar_root,x
                sta acc_root
                ldx mus_step
                lda acc_pattern,x
                beq acc_done            ; 0 = lascia risuonare
                tax                     ; X = strumento
                lda ins_noff,x
                bmi acc_noise
                clc
                adc acc_root            ; basso: nota dell'accordo, suonata dopo il colpo iniziale
                tay
                lda freq_lo-1,y
                sta acc_flo
                lda freq_hi-1,y
                sta acc_fhi
                lda #KICK
                sta acc_kick
                lda #0
                sta SID_V1_FREQ_LO
                lda #KICK_FREQ
                sta SID_V1_FREQ_HI
                ldy #$81                ; il colpo: rumore
                bne acc_env
acc_noise       lda #0                  ; batteria: rumore ad altezza fissa
                sta SID_V1_FREQ_LO
                lda ins_nfreq,x
                sta SID_V1_FREQ_HI
                ldy ins_ctrl,x
acc_env         lda #$00
                sta $d402               ; impulso stretto: suono "pizzicato"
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
                jmp mus_fx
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
mus_fx          lda acc_kick
                beq +
                dec acc_kick
                bne +
                lda acc_flo             ; finito il colpo: parte la nota del basso
                sta SID_V1_FREQ_LO      ; (stesso inviluppo, cambia solo la forma d'onda)
                lda acc_fhi
                sta SID_V1_FREQ_HI
                lda #$41
                sta acc_ctrl
                sta SID_V1_CTRL
+               ldx mel_bend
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
acc_flo         .byte 0
acc_fhi         .byte 0
acc_kick        .byte 0
mel_pos         .byte 0
mel_dur         .byte 1
mel_flo         .byte 0
mel_fhi         .byte 0
mel_bend        .byte 0
vib_t           .byte 0
vib_phase       .byte 0
mus_tmp         .word 0

; ---------------------------------------------------------------------------
; Tabella delle frequenze SID (PAL), da do1 a fa7. Nota n (1 = do1) -> freq[n-1].
; ---------------------------------------------------------------------------
NOTES           = 78
sid_freqs       = round(440.0 * 2.0 ** ((range(NOTES) - 45) / 12.0) * 16777216.0 / 985248.0)
freq_lo         .byte <sid_freqs
freq_hi         .byte >sid_freqs

; nomi delle note: ottava 1 = da 1 a 12, ottava 2 = da 13 a 24, ...
nR   = 0                        ; pausa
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
; Strumenti dell'accompagnamento (voce 1). Indice 0 non usato.
; ---------------------------------------------------------------------------
iBASS  = 1                      ; basso sulla fondamentale dell'accordo
iFIFTH = 2                      ; basso sulla quinta
iTICK  = 3                      ; colpetto secco (non usato nello schema attuale)
iDRUM  = 4                      ; colpo di tamburo (non usato nello schema attuale)

KICK_FREQ       = $10           ; altezza del rumore del colpo in testa al basso

; Il volume di una voce SID si regola solo col livello di sustain (cifra alta di ins_sr):
; il basso scende in fretta dal picco iniziale a un livello basso e ci resta.
ins_ctrl        .byte 0, $41, $41, $81, $81         ; forma d'onda + gate
ins_ad          .byte 0, $06, $06, $02, $07         ; attacco/decadimento
ins_sr          .byte 0, $49, $49, $00, $05         ; sustain/rilascio
ins_noff        .byte 0, 0, 7, $ff, $ff             ; semitoni sopra la fondamentale ($ff = rumore)
ins_nfreq       .byte 0, 0, 0, $50, $12             ; altezza del rumore

; Schema di una battuta (16 semicrome): fondamentale per mezza battuta, poi la quinta.
; 0 = lascia risuonare la nota precedente.
acc_pattern     .byte iBASS, 0, 0, 0, 0, 0, 0, 0
                .byte iFIFTH, 0, 0, 0, 0, 0, 0, 0

; fondamentale dell'accordo di ciascuna delle 16 battute
;                     Rem   Rem   Do    Rem   Rem   Fa    Do    La
bar_root        .byte nD1,  nD1,  nC1,  nD1,  nD1,  nF1,  nC1,  nA1
;                     Rem   Rem   Sib   Fa    Solm  La    Rem   Rem
                .byte nD1,  nD1,  nBb1, nF1,  nG1,  nA1,  nD1,  nD1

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
