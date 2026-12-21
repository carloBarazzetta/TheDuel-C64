; ============================================================================
; THE DUEL - scritte a rotazione della splash (2026), incluso da newdata.asm.
;
; Sotto il titolo compaiono a turno sei righe corte, con dissolvenza in entrata
; e in uscita. Hanno lo stesso aspetto della scritta del menu (4 sprite bianchi
; e 4 neri d'ombra, a doppia grandezza) e usano gli stessi 8 sprite: a ogni
; quadro menu_frame li imposta per i crediti (in alto) e, passata quella zona
; dello schermo, per il menu (in basso).
; Carattere proprio di 5x7 punti in celle da 6: 4 caratteri per sprite, 16 per
; riga; raddoppiati diventano lettere da 12x14 punti.
;
; Nel file questo blocco sta in coda all'immagine; splash_install lo copia a
; CREDITS_BASE, dove viene eseguito.
; ============================================================================

CREDITS_BASE    = $8100         ; RAM libera (a $8000 c'e' solo la finta intestazione di cartuccia)
CRED_SPRITES    = $5a00         ; 4 sprite (puntatori $68-$6b), usati sia per il testo sia per l'ombra
CRED_Y          = 91            ; subito sotto il titolo
CRED_FADE       = 8             ; quadri per ogni passo di dissolvenza
CRED_HOLD       = 85            ; quadri a colore pieno (in tutto circa 150 quadri = 3 secondi)
CRED_LINES      = 6
CAPTION_COLOR   = $0e           ; SELECT GAME TYPE: azzurro

credits_src
                .logical CREDITS_BASE

cred_phase      .byte 0         ; 0 = disegna (nascosta), 1 = entra, 2 = ferma, 3 = esce
cred_timer      .byte 0
cred_text       .byte 0         ; riga corrente
cred_col        .byte 0         ; indice in cred_ramp
cred_color      .byte 0         ; colore del testo
cred_shadow     .byte 0         ; colore dell'ombra
cred_enable     .byte 0         ; sprite accesi nella zona dei crediti
cred_spr        .byte 0         ; sprite da disegnare
cred_row        .byte 0
cred_b0         .byte 0
cred_xoff       .byte 0         ; spostamento a destra della riga corrente
cred_dst        .byte >CRED_SPRITES     ; pagina degli sprite in cui disegna cred_draw

; colori della dissolvenza: il testo dal cielo (azzurro) al giallo, l'ombra al nero
cred_ramp       .byte $0e, $0c, $0f, $07
RAMP_LEN        = * - cred_ramp
cred_ramp_sh    .byte $0e, $04, $06, $00

; le righe con un numero dispari di caratteri vanno spostate di mezzo carattere
cred_xoffs      .byte 6, 0, 6, 0, 0, 0

; ---------------------------------------------------------------------------
; Un quadro del menu: aspetta il pennello a meta' schermo e prepara gli sprite
; per la scritta del menu, poi lo aspetta in fondo e li prepara per i crediti.
; Conserva Y.
; ---------------------------------------------------------------------------
menu_frame      tya
                pha
-               lda $d011               ; righe 140-255
                bmi -
                lda $d012
                cmp #140
                bcc -
                jsr label_cfg
-               lda $d012               ; tra SELECT GAME TYPE (azzurra) e la scritta della
                cmp #214                ; modalita' (bianca), che stanno negli stessi sprite,
                bcc -                   ; si cambia colore: righe 221-225, a interrupt fermi
                sei
-               lda $d012
                cmp #221
                bcc -
                lda #1
                sta $d027
                sta $d028
                sta $d029
                sta $d02a
                cli
-               lda $d011               ; righe da 280 in poi
                bpl -
                lda $d012
                cmp #24
                bcc -
                jsr cred_cfg
                jsr cred_step
                pla
                tay
                rts

; Sprite per la scritta del menu: 4 bianchi e 4 neri d'ombra, a doppia grandezza.
label_cfg       ldx #15
-               lda menu_spr_pos,x
                sta $d000,x
                dex
                bpl -
                ldx #3
-               txa
                ora #(LABEL_SPRITES & $3fff) / 64
                sta SPLASH_SCREEN+$3f8,x
                sta SPLASH_SCREEN+$3fc,x
                lda #CAPTION_COLOR
                sta $d027,x
                lda #0
                sta $d02b,x
                dex
                bpl -
                lda #0
                sta $d010
                lda #$ff
                sta $d017
                sta $d01d
                sta $d015
                rts

; Sprite per la riga dei crediti: come quelli del menu (stesse X), ma sotto il titolo
; e con i colori della dissolvenza.
cred_cfg        ldx #3
-               txa
                asl a
                tay
                lda menu_spr_pos,y
                clc
                adc cred_xoff
                sta $d000,y
                lda menu_spr_pos+8,y
                clc
                adc cred_xoff
                sta $d008,y
                lda #CRED_Y
                sta $d001,y
                lda #CRED_Y+2
                sta $d009,y
                txa
                ora #(CRED_SPRITES & $3fff) / 64
                sta SPLASH_SCREEN+$3f8,x
                sta SPLASH_SCREEN+$3fc,x
                lda cred_color
                sta $d027,x
                lda cred_shadow
                sta $d02b,x
                dex
                bpl -
                lda #0
                sta $d010
                lda #$ff
                sta $d017
                sta $d01d
                lda cred_enable
                sta $d015
                rts

; Azzera gli sprite, disegna in quelli del menu la riga fissa SELECT GAME TYPE
; (sopra la scritta della modalita') e riparte dalla prima riga dei crediti.
cred_init       lda #0
                tax
-               sta CRED_SPRITES,x
                sta LABEL_SPRITES,x
                inx
                bne -
                lda #>LABEL_SPRITES
                sta cred_dst
                lda #CRED_LINES         ; la riga dopo quelle a rotazione
                sta cred_text
                lda #3
                sta cred_spr
-               jsr cred_draw
                dec cred_spr
                bpl -
                lda #>CRED_SPRITES
                sta cred_dst
                lda #0
                sta cred_phase
                sta cred_text
                sta cred_spr
                sta cred_enable
                rts

; Un passo, una volta per quadro.
cred_step       lda cred_phase
                bne cs_fade
                jsr cred_draw           ; fase 0: uno sprite per quadro, a sprite spenti
                inc cred_spr
                lda cred_spr
                cmp #4
                bne cs_rts
                ldx cred_text
                lda cred_xoffs,x
                sta cred_xoff
                lda #$ff
                sta cred_enable
                lda #1
                sta cred_phase
                lda #0
                sta cred_col
                beq cs_setcol
cs_fade         dec cred_timer
                bne cs_rts
                cmp #2
                beq cs_p2
                bcs cs_p3
                inc cred_col            ; fase 1: entra
                ldx cred_col
                cpx #RAMP_LEN-1
                bne cs_setcol
                inc cred_phase
                lda #CRED_HOLD
                bne cs_col_t
cs_p2           inc cred_phase          ; fase 2 finita: esce
                bne cs_setcol
cs_p3           dec cred_col            ; fase 3: esce
                bpl cs_setcol
                lda #0                  ; sparita: si passa alla riga successiva
                sta cred_phase
                sta cred_spr
                sta cred_enable
                ldx cred_text
                inx
                cpx #CRED_LINES
                bne +
                ldx #0
+               stx cred_text
cs_rts          rts
cs_setcol       lda #CRED_FADE
cs_col_t        sta cred_timer
                ldx cred_col
                lda cred_ramp,x
                sta cred_color
                lda cred_ramp_sh,x
                sta cred_shadow
                rts

; Disegna lo sprite cred_spr (4 caratteri) della riga cred_text.
cred_draw       lda cred_spr            ; ($12) = pagina cred_dst + sprite * 64
                lsr a
                lsr a
                clc
                adc cred_dst
                sta $13
                lda cred_spr
                and #3
                lsr a
                ror a
                ror a
                sta $12
                lda cred_text           ; X = riga * 16 + sprite * 4
                asl a
                asl a
                asl a
                asl a
                sta cred_b0
                lda cred_spr
                asl a
                asl a
                adc cred_b0
                tax
                lda #0
                sta cred_row
cd_row          jsr cd_glyph            ; 4 caratteri da 6 punti = 3 byte
                asl a
                asl a
                sta cred_b0
                inx
                jsr cd_glyph
                pha
                lsr a
                lsr a
                lsr a
                lsr a
                ora cred_b0
                ldy #0
                sta ($12),y
                pla
                asl a
                asl a
                asl a
                asl a
                sta cred_b0
                inx
                jsr cd_glyph
                pha
                lsr a
                lsr a
                ora cred_b0
                ldy #1
                sta ($12),y
                pla
                lsr a
                ror a
                ror a
                and #$c0
                sta cred_b0
                inx
                jsr cd_glyph
                ora cred_b0
                ldy #2
                sta ($12),y
                dex
                dex
                dex
                lda $12
                clc
                adc #3
                sta $12
                inc cred_row
                lda cred_row
                cmp #7
                bne cd_row
                rts

; A = riga cred_row (6 bit) del carattere cred_texts,x. Conserva X.
cd_glyph        lda cred_texts,x
                ldy #0
                sty $11
                asl a
                asl a
                asl a
                rol $11
                adc #<tiny_font
                sta $10
                lda $11
                adc #>tiny_font
                sta $11
                ldy cred_row
                lda ($10),y
                rts

; Le righe, 16 caratteri l'una, centrate a mano.
                .enc "tiny"
                .cdef "  ", 0
                .cdef "AZ", 1
                .cdef "09", 27
                .cdef "&&", 37
                .cdef "--", 38
                .cdef "((", 39
                .cdef "))", 40
                .cdef "..", 41
cred_texts      .text "CARLO & LORENZO "
                .text "   BARAZZETTA   "
                .text " ORIGINAL GAME  "
                .text "    (C) 1985    "
                .text "NEW A.I. VERSION"
                .text "    (C) 2026    "
                .text "SELECT GAME TYPE"       ; riga fissa sopra la scritta del menu
                .cerror * - cred_texts != (CRED_LINES + 1) * 16, "le righe dei crediti devono essere di 16 caratteri"
                .enc "none"

; Carattere 5x7: 8 byte per carattere (7 righe + 1 libero), punti nei bit 5-1.
glyph           .macro
                .byte (\1)<<1, (\2)<<1, (\3)<<1, (\4)<<1, (\5)<<1, (\6)<<1, (\7)<<1, 0
                .endmacro

tiny_font       #glyph %00000,%00000,%00000,%00000,%00000,%00000,%00000 ; spazio
                #glyph %01110,%10001,%10001,%11111,%10001,%10001,%10001 ; A
                #glyph %11110,%10001,%10001,%11110,%10001,%10001,%11110 ; B
                #glyph %01110,%10001,%10000,%10000,%10000,%10001,%01110 ; C
                #glyph %11110,%10001,%10001,%10001,%10001,%10001,%11110 ; D
                #glyph %11111,%10000,%10000,%11110,%10000,%10000,%11111 ; E
                #glyph %11111,%10000,%10000,%11110,%10000,%10000,%10000 ; F
                #glyph %01110,%10001,%10000,%10111,%10001,%10001,%01111 ; G
                #glyph %10001,%10001,%10001,%11111,%10001,%10001,%10001 ; H
                #glyph %01110,%00100,%00100,%00100,%00100,%00100,%01110 ; I
                #glyph %00111,%00010,%00010,%00010,%00010,%10010,%01100 ; J
                #glyph %10001,%10010,%10100,%11000,%10100,%10010,%10001 ; K
                #glyph %10000,%10000,%10000,%10000,%10000,%10000,%11111 ; L
                #glyph %10001,%11011,%10101,%10101,%10001,%10001,%10001 ; M
                #glyph %10001,%11001,%10101,%10011,%10001,%10001,%10001 ; N
                #glyph %01110,%10001,%10001,%10001,%10001,%10001,%01110 ; O
                #glyph %11110,%10001,%10001,%11110,%10000,%10000,%10000 ; P
                #glyph %01110,%10001,%10001,%10001,%10101,%10010,%01101 ; Q
                #glyph %11110,%10001,%10001,%11110,%10100,%10010,%10001 ; R
                #glyph %01111,%10000,%10000,%01110,%00001,%00001,%11110 ; S
                #glyph %11111,%00100,%00100,%00100,%00100,%00100,%00100 ; T
                #glyph %10001,%10001,%10001,%10001,%10001,%10001,%01110 ; U
                #glyph %10001,%10001,%10001,%10001,%10001,%01010,%00100 ; V
                #glyph %10001,%10001,%10001,%10101,%10101,%11011,%10001 ; W
                #glyph %10001,%10001,%01010,%00100,%01010,%10001,%10001 ; X
                #glyph %10001,%10001,%01010,%00100,%00100,%00100,%00100 ; Y
                #glyph %11111,%00001,%00010,%00100,%01000,%10000,%11111 ; Z
                #glyph %01110,%10001,%10011,%10101,%11001,%10001,%01110 ; 0
                #glyph %00100,%01100,%00100,%00100,%00100,%00100,%01110 ; 1
                #glyph %01110,%10001,%00001,%00010,%00100,%01000,%11111 ; 2
                #glyph %11110,%00001,%00001,%01110,%00001,%00001,%11110 ; 3
                #glyph %00010,%00110,%01010,%10010,%11111,%00010,%00010 ; 4
                #glyph %11111,%10000,%11110,%00001,%00001,%10001,%01110 ; 5
                #glyph %00110,%01000,%10000,%11110,%10001,%10001,%01110 ; 6
                #glyph %11111,%00001,%00010,%00100,%01000,%01000,%01000 ; 7
                #glyph %01110,%10001,%10001,%01110,%10001,%10001,%01110 ; 8
                #glyph %01110,%10001,%10001,%01111,%00001,%00010,%01100 ; 9
                #glyph %01100,%10010,%10100,%01000,%10101,%10010,%01101 ; &
                #glyph %00000,%00000,%00000,%11111,%00000,%00000,%00000 ; -
                #glyph %00010,%00100,%01000,%01000,%01000,%00100,%00010 ; (
                #glyph %01000,%00100,%00010,%00010,%00010,%00100,%01000 ; )
                #glyph %00000,%00000,%00000,%00000,%00000,%01100,%01100 ; .

                .here
CREDITS_SIZE    = * - credits_src
