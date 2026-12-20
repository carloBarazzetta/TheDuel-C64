; ============================================================================
; THE DUEL - nuova colonna sonora (2026), inclusa da theduel.asm al posto del
; player originale ($08F0-$0C5F) quando si assembla con NEWVER=1.
;
; Brano originale in stile ballata western, 32 battute in sol maggiore:
;   voce 2 = melodia "fischiata" (onda triangolare con vibrato ritardato)
;   voce 1 = accompagnamento pizzicato basso/accordo, a passo di cavallo
; La voce 3 non viene mai toccata: serve al gioco per gli spari e per i
; numeri casuali.
;
; Il player e' la routine IRQ (timer CIA, circa 61 volte al secondo).
; Unita' di tempo = una croma = TEMPO interrupt.
; ============================================================================

TEMPO           = 18            ; interrupt per croma (18 = circa 102 semiminime al minuto)
GATE_OFF_AT     = 4             ; interrupt prima della croma successiva in cui si chiude la nota
VIB_DELAY       = 16            ; interrupt di nota ferma prima che parta il vibrato
BARS            = 32

; ---------------------------------------------------------------------------
irq_music_new   dec mus_tempo
                beq mus_unit
                lda mus_tempo
                cmp #GATE_OFF_AT
                bne +
                lda #$40                ; chiude la nota dell'accompagnamento
                sta SID_V1_CTRL
                lda mel_dur
                cmp #1
                bne +
                lda #$10                ; ultima croma della nota: chiude anche il fischio
                sta SID_V2_CTRL
+               jmp mus_vibrato

mus_unit        lda #TEMPO
                sta mus_tempo
                ; --- accompagnamento: una nota per croma, dallo schema dell'accordo della battuta
                ldx mus_bar
                lda mus_chords,x
                clc
                adc mus_step
                tax
                ldy mus_patterns,x
                lda freq_lo-1,y
                sta SID_V1_FREQ_LO
                lda freq_hi-1,y
                sta SID_V1_FREQ_HI
                lda #$00
                sta $d402               ; ampiezza dell'impulso
                sta $d406               ; sustain 0: suono pizzicato
                lda #$08
                sta $d403
                lda #$09
                sta $d405               ; attacco immediato, decadimento medio
                lda #$41
                sta SID_V1_CTRL
                inc mus_step
                lda mus_step
                cmp #8
                bne mus_melody
                lda #0
                sta mus_step
                inc mus_bar
                lda mus_bar
                cmp #BARS
                bne mus_melody
                lda #0
                sta mus_bar
                ; --- melodia
mus_melody      dec mel_dur
                bne mus_vibrato
mel_fetch       ldx mel_pos
                lda mel_data,x
                cmp #$ff
                bne +
                lda #0                  ; fine del brano: da capo
                sta mel_pos
                lda #>(mel_data+1)
                sta mel_dur_op+2
                lda #>mel_data
                sta mel_fetch+5
                bne mel_fetch
+               tay
mel_dur_op      lda mel_data+1,x
                sta mel_dur
                inx
                inx
                stx mel_pos
                bne +
                inc mel_fetch+5         ; pagina successiva dei dati della melodia
                inc mel_dur_op+2
+               cpy #0
                bne +
                lda #$10                ; pausa
                sta SID_V2_CTRL
                bne mus_exit
+               lda freq_lo-1,y
                sta mel_flo
                sta SID_V2_FREQ_LO
                lda freq_hi-1,y
                sta mel_fhi
                sta SID_V2_FREQ_HI
                lda #$58
                sta $d40c               ; attacco morbido
                lda #$c9
                sta $d40d               ; sustain alto, rilascio dolce
                lda #$11
                sta SID_V2_CTRL         ; onda triangolare
                lda #0
                sta vib_t
                sta vib_phase
mus_exit        jmp KERNAL_IRQ_EXIT

                ; --- vibrato del fischio: parte dopo VIB_DELAY, circa 5 oscillazioni al secondo
mus_vibrato     lda vib_t
                cmp #VIB_DELAY
                bcs +
                inc vib_t
                bne mus_exit
+               ldx vib_phase
                inx
                cpx #12
                bne +
                ldx #0
+               stx vib_phase
                lda vib_tab,x
                bmi vib_down
                cmp #2                  ; carry = profondita' doppia
                lda mel_fhi
                bcc +
                asl a
+               ldy vib_tab,x
                bne +
                lda #0
+               clc
                adc mel_flo
                sta SID_V2_FREQ_LO
                lda mel_fhi
                adc #0
                sta SID_V2_FREQ_HI
                jmp KERNAL_IRQ_EXIT
vib_down        cmp #$ff                ; carry = profondita' singola
                lda mel_fhi
                bcs +
                asl a
+               sta vib_tmp
                lda mel_flo
                sec
                sbc vib_tmp
                sta SID_V2_FREQ_LO
                lda mel_fhi
                sbc #0
                sta SID_V2_FREQ_HI
                jmp KERNAL_IRQ_EXIT

; scostamento del vibrato in multipli del byte alto della frequenza (circa 0,4% l'uno)
vib_tab         .char 0, 1, 2, 2, 1, 0, 0, -1, -2, -2, -1, 0

mus_tempo       .byte 1
mus_bar         .byte 0
mus_step        .byte 0
mel_pos         .byte 0
mel_dur         .byte 1
mel_flo         .byte 0
mel_fhi         .byte 0
vib_t           .byte 0
vib_phase       .byte 0
vib_tmp         .byte 0

; ---------------------------------------------------------------------------
; Tabella delle frequenze SID (PAL), da do2 a mi6. Nota n (1 = do2) -> freq[n-1].
; ---------------------------------------------------------------------------
NOTES           = 53
sid_freqs       = round(440.0 * 2.0 ** ((range(NOTES) - 33) / 12.0) * 16777216.0 / 985248.0)
freq_lo         .byte <sid_freqs
freq_hi         .byte >sid_freqs

; nomi delle note: ottava 2 = da 1 a 12, ottava 3 = da 13 a 24, ...
nR   = 0                        ; pausa
nE2  = 5
nG2  = 8
nA2  = 10
nB2  = 12
nC3  = 13
nD3  = 15
nE3  = 17
nG3  = 20
nA3  = 22
nB3  = 24
nC4  = 25
nD4  = 27
nE4  = 29
nFs4 = 31
nD5  = 39
nE5  = 41
nFs5 = 43
nG5  = 44
nA5  = 46
nB5  = 48
nC6  = 49
nD6  = 51
nE6  = 53

; ---------------------------------------------------------------------------
; Accompagnamento: per ogni accordo, le 8 crome della battuta
; (basso, accordo, quinta bassa, accordo, ...).
; ---------------------------------------------------------------------------
mus_patterns
pat_g           .byte nG2, nB3, nD3, nB3, nG2, nD4, nD3, nB3
pat_c           .byte nC3, nE4, nG2, nE4, nC3, nC4, nG2, nE4
pat_d           .byte nD3, nFs4, nA2, nFs4, nD3, nA3, nA2, nFs4
pat_em          .byte nE2, nG3, nB2, nG3, nE2, nB3, nB2, nG3
pat_am          .byte nA2, nC4, nE3, nC4, nA2, nE4, nE3, nC4

cG  = pat_g - mus_patterns
cC  = pat_c - mus_patterns
cD  = pat_d - mus_patterns
cEm = pat_em - mus_patterns
cAm = pat_am - mus_patterns

; accordo di ciascuna delle 32 battute
mus_chords      .byte cG, cG, cC, cG, cG, cEm, cD, cD       ; A
                .byte cG, cG, cC, cG, cEm, cD, cG, cG       ; A'
                .byte cC, cC, cG, cG, cAm, cAm, cD, cD      ; B
                .byte cG, cG, cC, cG, cEm, cD, cG, cG       ; A'

; ---------------------------------------------------------------------------
; Melodia: coppie nota, durata in crome. $ff = fine (si ricomincia).
; Ogni riga e' una battuta (8 crome).
; ---------------------------------------------------------------------------
theme           .macro
                .byte nD5, 2, nG5, 2, nB5, 4
                .byte nA5, 2, nG5, 2, nD5, 4
                .byte nE5, 2, nG5, 2, nC6, 4
                .byte nB5, 6, nR, 2
                .endmacro

ending          .macro
                .byte nG5, 2, nB5, 2, nE6, 3, nD6, 1
                .byte nD6, 4, nA5, 2, nFs5, 2
                .byte nA5, 2, nG5, 6
                .endmacro

mel_data        #theme                                      ; A
                .byte nD6, 3, nB5, 1, nG5, 4
                .byte nE5, 2, nG5, 2, nB5, 4
                .byte nA5, 4, nFs5, 2, nE5, 2
                .byte nD5, 6, nR, 2
                #theme                                      ; A'
                #ending
                .byte nR, 4, nD5, 2, nG5, 2
                .byte nE6, 4, nC6, 2, nG5, 2                ; B
                .byte nA5, 2, nG5, 2, nE5, 4
                .byte nD6, 4, nB5, 2, nG5, 2
                .byte nD5, 6, nR, 2
                .byte nC6, 4, nA5, 2, nE5, 2
                .byte nA5, 2, nC6, 2, nE6, 4
                .byte nD6, 2, nC6, 2, nA5, 2, nFs5, 2
                .byte nA5, 6, nR, 2
                #theme                                      ; A'
                #ending
                .byte nR, 8
                .byte $ff
