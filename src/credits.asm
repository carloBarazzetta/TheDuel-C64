; ============================================================================
; THE DUEL - rotating splash texts (2026), included by newdata.asm.
;
; Six short lines appear in turn under the title, fading in and out.
; They look like the menu label (4 text sprites and 4 black shadow
; sprites, double size) and use the same 8 sprites: every frame
; menu_frame sets them up for the credits (top) and, once the raster has
; passed that area, for the menu (bottom).
; Own 5x7 pixel font in 6 pixel cells: 4 characters per sprite, 16 per
; line; doubled they become 12x14 pixel letters.
;
; In the file this block comes after the picture; splash_install copies it to
; CREDITS_BASE, where it runs.
; ============================================================================

CREDITS_BASE    = $8100         ; free RAM ($8000 only holds the fake cartridge header)
CRED_SPRITES    = $5a00         ; 4 sprites (pointers $68-$6b), used for both text and shadow
CRED_Y          = 91            ; just below the title
CRED_FADE       = 8             ; frames per fade step
CRED_HOLD       = 85            ; frames at full colour (about 150 frames = 3 seconds in all)
CRED_LINES      = 6
CAPTION_COLOR   = $03           ; SELECT GAME TYPE: cyan

credits_src
                .logical CREDITS_BASE

cred_phase      .byte 0         ; 0 = drawing (hidden), 1 = fading in, 2 = holding, 3 = fading out
cred_timer      .byte 0
cred_text       .byte 0         ; current line
cred_col        .byte 0         ; index into cred_ramp
cred_color      .byte 0         ; text colour
cred_shadow     .byte 0         ; shadow colour
cred_enable     .byte 0         ; sprites enabled in the credits area
cred_spr        .byte 0         ; sprite to draw
cred_row        .byte 0
cred_b0         .byte 0
cred_xoff       .byte 0         ; shift to the right of the current line
cred_dst        .byte >CRED_SPRITES     ; sprite page cred_draw draws into
cred_rowoff     .byte 0         ; offset inside the sprite of the first row cred_draw writes (3 bytes per row)

; fade colours: the text from the sky (light blue) to yellow, the shadow to black
cred_ramp       .byte $0e, $0c, $0f, $07
RAMP_LEN        = * - cred_ramp
cred_ramp_sh    .byte $0e, $04, $06, $00

; lines with an odd number of characters are shifted by half a character
cred_xoffs      .byte 6, 0, 6, 0, 0, 0

; ---------------------------------------------------------------------------
; One menu frame: waits for the raster at mid screen and sets up the sprites
; for the menu label, then waits for it at the bottom and sets them up for the credits.
; Preserves Y.
; ---------------------------------------------------------------------------
menu_frame      tya
                pha
-               lda $d011               ; raster lines 140-255
                bmi -
                lda $d012
                cmp #140
                bcc -
                jsr label_cfg
-               lda $d012               ; between SELECT GAME TYPE (green) and the mode label
                cmp #214                ; (white), which share the same sprites, the colour
                bcc -                   ; is changed: raster lines 221-225, interrupts off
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
-               lda $d011               ; raster lines from 280 on
                bpl -
                lda $d012
                cmp #24
                bcc -
                jsr cred_cfg
                jsr cred_step
                pla
                tay
                rts

; Sprites for the menu label: 4 for the text and 4 black for the shadow, double size.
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

; Sprites for the credits line: like the menu ones (same X), but under the title
; and with the fade colours.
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

; Clears the sprites, draws the fixed SELECT GAME TYPE line into the menu ones
; (above the mode label) and restarts from the first credits line.
cred_init       jsr demo_off
                lda #0
                tax
-               sta CRED_SPRITES,x
                sta LABEL_SPRITES,x
                inx
                bne -
                lda #>LABEL_SPRITES
                sta cred_dst
                lda #CRED_LINES         ; the line after the rotating ones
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

; Draws the label of the current mode into rows 10-16 of the menu sprites
; (rows 0-6 hold SELECT GAME TYPE). Preserves the state of the rotating credits.
draw_label      lda cred_text
                pha
                lda cred_spr
                pha
                lda #>LABEL_SPRITES
                sta cred_dst
                lda #30
                sta cred_rowoff
                lda game_mode
                clc
                adc #CRED_LINES+1
                sta cred_text
                lda #3
                sta cred_spr
-               jsr cred_draw
                dec cred_spr
                bpl -
                lda #>CRED_SPRITES
                sta cred_dst
                lda #0
                sta cred_rowoff
                pla
                sta cred_spr
                pla
                sta cred_text
                rts

; Restarts the tune from its first bar (called with interrupts off).
mus_reset
                .if !ORIGLOOK
                lda #0
                sta mus_bar
                sta mus_step
                sta mel_pos
                sta mel_bend
                sta vib_t
                sta vib_phase
                sta SID_V1_CTRL
                sta SID_V2_CTRL
                lda #1
                sta mus_tempo
                sta mel_dur
                .endif
                rts

; One step, once per frame.
cred_step       lda cred_phase
                bne cs_fade
                jsr cred_draw           ; phase 0: one sprite per frame, with the sprites off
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
                inc cred_col            ; phase 1: fading in
                ldx cred_col
                cpx #RAMP_LEN-1
                bne cs_setcol
                inc cred_phase
                lda #CRED_HOLD
                bne cs_col_t
cs_p2           inc cred_phase          ; phase 2 over: fade out
                bne cs_setcol
cs_p3           dec cred_col            ; phase 3: fading out
                bpl cs_setcol
                lda #0                  ; gone: move on to the next line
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

; Draws sprite cred_spr (4 characters) of line cred_text.
cred_draw       lda cred_spr            ; ($12) = page cred_dst + sprite * 64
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
                ora cred_rowoff
                sta $12
                lda cred_text           ; X = line * 16 + sprite * 4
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
cd_row          jsr cd_glyph            ; 4 characters of 6 pixels = 3 bytes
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

; A = row cred_row (6 bits) of character cred_texts,x. Preserves X.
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

; ---------------------------------------------------------------------------
; End-of-match scroller: replaces the part of scroll_update that fetched the
; next character from the original 128-character text. Returns in A the next
; screen code of scroll_long. The position is 16 bits: scroll_pos plus
; SCROLL_POS_HI, both set to 1 by the game at every round (it fills the zero
; page with 1), so the first character read is at position $0102.
; ---------------------------------------------------------------------------
SCROLL_POS_HI   = $2f           ; free zero page byte, next to scroll_pos

scroll_next     inc scroll_pos
                bne +
                inc SCROLL_POS_HI
+               lda scroll_pos
                clc
                adc #<(scroll_long - $0102)
                sta cactus_ptr          ; temporary pointer
                lda SCROLL_POS_HI
                adc #>(scroll_long - $0102)
                sta cactus_ptr+1
                ldy #0
                lda (cactus_ptr),y
                cmp #$ff
                bne +
                lda #1                  ; end of the text: start again
                sta scroll_pos
                sta SCROLL_POS_HI
                lda #$20
                rts
+               cmp #$fe
                bne +
                lda score_p1
                ora #$30
                rts
+               cmp #$fd
                bne +
                lda score_p2
                ora #$30
+               rts

; $fe = player 1 score, $fd = player 2 score, $ff = end
                .enc "screen"
scroll_long     .text "     C&L presents: THE DUEL - written by Carlo & Lorenzo Barazzetta"
                .text " - Made in Italy - Original game (c) 1985 - New A.I. version (c) 2026"
                .text " - made with Claude Code"
                .text "               ", $fe, "to", $fd, "            ", $ff
                .enc "none"

; The lines, 16 characters each, centred by hand.
                .enc "tiny"
                .cdef "  ", 0
                .cdef "AZ", 1
                .cdef "09", 27
                .cdef "&&", 37
                .cdef "--", 38
                .cdef "((", 39
                .cdef "))", 40
                .cdef "..", 41
                .cdef "<<", 42          ; "<>" = a dash with half a space on each side, in two cells
                .cdef ">>", 43
cred_texts      .text "CARLO & LORENZO "
                .text "   BARAZZETTA   "
                .text " ORIGINAL GAME  "
                .text "    (C) 1985    "
                .text "NEW A.I. VERSION"
                .text "    (C) 2026    "
                .text "SELECT GAME TYPE"       ; fixed line above the menu label
                .text "  HUMAN<>HUMAN  "       ; menu labels, one per game mode
                .text " HUMAN<>AI EASY "
                .text "HUMAN<>AI MEDIUM"
                .text " HUMAN<>AI HARD "
                .cerror * - cred_texts != (CRED_LINES + 1 + MODES) * 16, "credits lines must be 16 characters long"
                .enc "none"

; 5x7 font: 8 bytes per character (7 rows + 1 spare), pixels in bits 5-1.
glyph           .macro
                .byte (\1)<<1, (\2)<<1, (\3)<<1, (\4)<<1, (\5)<<1, (\6)<<1, (\7)<<1, 0
                .endmacro

tiny_font       #glyph %00000,%00000,%00000,%00000,%00000,%00000,%00000 ; space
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
                .byte 0, 0, 0, %000011, 0, 0, 0, 0                      ; left half of the dash
                .byte 0, 0, 0, %110000, 0, 0, 0, 0                      ; right half of the dash


; ---------------------------------------------------------------------------
; Demo: after DEMOWAIT frames of menu with the joystick at rest a match starts
; in which the computer drives both players. It goes back to the menu when
; one of the two is killed, or when fire is pressed on either joystick.
; ---------------------------------------------------------------------------
                .weak
DEMOWAIT        = 1500          ; frames of menu before the demo (30 seconds); -D DEMOWAIT=n for testing
                .endweak
DEMO_P1_LEVEL   = 1             ; levels in the demo, 0-2: player 1...
DEMO_P2_MODE    = 2             ; ...and player 2 as a game mode, 1-3
DEMO_END        = 4             ; pause on the killed player, in units of 256 passes of the main loop
DOWN_AUTO       = 10            ; computer down: it presses fire by itself after this many units (about 5 seconds)

demo_on         .byte 0         ; 1 = the demo is running
demo_mode       .byte 0         ; the menu choice, put back after the demo
menu_idle       .word DEMOWAIT
down_time       .word 0         ; how long a player has been down

; Player 1 joystick read: replaces every LDA $DC01 in the game.
joy1_read       lda demo_on
                bne +
                lda CIA1_PRB
                rts
+               lda p1ai.ai_joy
                and p1ai.ai_hmask
                rts

; Player 1 driven by the computer: the same code as player 2 (ai.asm).
p1ai            .block
SIDE            = 1
OWN_STATE       = P1_STATE
OWN_BASE        = $28
OPP_STATE       = P2_STATE
OPP_BASE        = $34
OWN_X           = VIC_SPR0_X
OWN_Y           = VIC_SPR0_Y
OPP_X           = VIC_SPR2_X
OPP_Y           = VIC_SPR2_Y
OWN_BULLET      = $40           ; sprite 6
OPP_BULLET      = $80           ; sprite 7
OPP_BUL_X       = VIC_SPR7_X
OPP_BUL_Y       = VIC_SPR7_Y
OPP_BUL_DY      = b2_dy
CACTUS_COL      = 10            ; its own cacti are in screen columns 10-15
                .include "ai.asm"
                .bend

; Called from the menu loops in place of joy_release and menu_frame.
menu_arm        lda #<DEMOWAIT
                sta menu_idle
                lda #>DEMOWAIT
                sta menu_idle+1
                jmp joy_release

menu_tick       jsr menu_frame
                lda menu_idle
                bne +
                dec menu_idle+1
+               dec menu_idle
                lda menu_idle
                ora menu_idle+1
                bne dh_rts
                lda game_mode           ; the demo starts
                sta demo_mode
                lda #DEMO_P2_MODE
                sta game_mode
                inc demo_on
                jmp menu_go

; Back in the menu (also with the RESTORE key): the demo is over.
demo_off        lda demo_on
                beq +
                lda #0
                sta demo_on
                lda demo_mode
                sta game_mode
+               rts

; Called at every pass of the main loop.
demo_hook       lda P2_STATE
                cmp #$3b
                beq dh_down
                lda P1_STATE
                cmp #$2f
                beq dh_down
                lda #0                  ; nobody is down
                sta down_time
                sta down_time+1
                beq +
dh_down         inc down_time
                bne +
                inc down_time+1
+               lda demo_on
                beq dh_rts
                lda CIA1_PRB            ; demo: fire on either joystick goes back to the menu
                and CIA1_PRA
                and #$10
                beq dh_exit
                lda down_time+1
                cmp #DEMO_END
                bcs dh_exit
                jmp p1ai.ai_think
dh_exit         jmp splash_menu
dh_rts          rts

; Player 2 driven by the computer is down: the human starts the next round with
; their fire button, or the computer does by itself after a while.
p2_down_joy     lda #$ff
                sta p2ai.ai_hmask
                lda down_time+1
                cmp #DOWN_AUTO
                lda #$ef
                bcs +
                lda CIA1_PRB
+               sta p2ai.ai_joy
                rts


; ---------------------------------------------------------------------------
; Shows the splash and lets the player pick the mode with the joystick in port 1:
; up/down (or left/right) change the choice, fire starts the match.
; ---------------------------------------------------------------------------
splash_menu     sei
                ldx #$ff
                txs
                .if ORIGLOOK            ; for captures only: no splash, no menu and the 1985 music;
                lda #1                  ; the computer plays both sides, one round after the other
                sta demo_on
                lda #DEMO_P2_MODE
                sta game_mode
                lda #0
                sta VIC_SPR_ENA
                jmp game_init
                .endif
                lda #0
                sta VIC_CTRL1
                sta VIC_SPR_ENA
                sta SID_V1_CTRL
                sta SID_V2_CTRL
                sta SID_V3_CTRL
                sta VIC_SPR_XMSB
                sta $d01b               ; sprites in front of the background
                sta $d01c               ; single colour sprites
                sta $d020
                #setptr SPLASH_COLORS, COLOR_RAM
                ldx #4
                jsr copy_pages
                lda splash_bg
                sta $d021
                lda #$78                ; matrix at $5c00, bitmap at $6000
                sta $d018
                lda #$18                ; multicolor
                sta $d016
                jsr label_cfg           ; menu label sprites (credits.asm)
                jsr cred_init           ; rotating texts under the title
                jsr mus_reset           ; the tune starts again from the top
                jsr draw_label
                lda #$00
                sta $d417               ; no filter
                lda #$0f
                sta SID_VOLUME
                cli                     ; the music (IRQ routine) plays in the menu too
                lda #$3b                ; screen on, bitmap mode
                sta VIC_CTRL1
                lda #$ff
                sta VIC_SPR_ENA
                .if AUTOMODE != 0
                lda #AUTOMODE
                sta game_mode
                jmp menu_start
                .endif
menu_wait       jsr menu_arm            ; joy_release, and the wait for the demo starts again
-               jsr menu_tick           ; one frame: menu and credits sprites; starts the demo after a while
                lda CIA1_PRB
                and #$1f
                cmp #$1f
                beq -
                tay
                and #$10
                beq menu_start
                tya
                and #$05                ; up or left: previous choice
                cmp #$05
                beq +
                dec game_mode
                dec game_mode
+               inc game_mode           ; down or right: next choice
                lda game_mode
                and #MODES-1
                sta game_mode
                jsr draw_label
                jmp menu_wait

menu_start      jsr joy_release
menu_go         sei
                lda #0
                sta VIC_SPR_ENA
                sta VIC_CTRL1
                jmp game_init

; Waits for joystick 1 to return to rest, with a debounce pause.
joy_release     jsr +
-               jsr menu_frame
                lda CIA1_PRB
                and #$1f
                cmp #$1f
                bne -
+               ldy #3                  ; three frames
-               jsr menu_frame
                dey
                bne -
                rts

; sprite X,Y: 0-3 the menu texts, 4-7 their shadow
menu_spr_pos    .byte 88, 206, 136, 206, 184, 206, 232, 206
                .byte 90, 208, 138, 208, 186, 208, 234, 208

                .here
CREDITS_SIZE    = * - credits_src
