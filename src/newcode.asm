; ============================================================================
; THE DUEL - new code (2026), included by theduel.asm in the free space
; $1A85-$1F3F when assembling with NEWVER=1.
;
;   - splash screen with the game mode menu (joystick in port 1)
;   - player 2 driven by the computer, with three difficulty levels
;
; The variables live here and not in zero page, because at every round the game
; fills the whole zero page from $10 upwards with 1.
; ============================================================================

SPLASH_BITMAP   = $6000         ; VIC bank 1: splash bitmap
SPLASH_SCREEN   = $5c00         ; VIC bank 1: splash screen matrix
SPLASH_COLORS   = $3000         ; copy of the colours (moved to $d800 each time the splash is shown)
LABEL_SPRITES   = $5800         ; 4 sprites with the menu label (pointers $60-$63)
COLOR_RAM       = $d800

MODES           = 4             ; 0 = two players, 1-3 = against the computer

                .weak
AUTOMODE        = 0             ; for testing only: -D AUTOMODE=n skips the menu and starts in mode n
SCROLLTEST      = 0             ; for testing only: -D SCROLLTEST=1 shows the end-of-match scroller right away
WINSCORE        = 9             ; points needed to win the match (-D WINSCORE=1 to test the end of the match)
                .endweak
AI_EVERY          = 8             ; the computer decides once every AI_EVERY passes of the main loop

game_mode       .byte 0         ; mode chosen in the menu
installed       .byte 0         ; 1 = splash data already installed
splash_bg       .byte 0         ; splash background colour
ai_rnd          .byte $a7       ; random generator

; Parameters per level: easy, medium, hard (times in decisions, about 13 ms each)
ai_reload       .byte 28, 14, 7         ; pause between loading one bullet and the next
ai_aimhold      .byte 45, 22, 8         ; aiming time before shooting
ai_pause        .byte 60, 25, 5         ; pause after the shot
ai_tol          .byte 26, 13, 7         ; how far off line it may be when it decides to shoot
ai_movemask     .byte $01, $00, $00     ; easy: moves only half of the time
ai_wanderp      .byte $ff, $ff, $7f     ; how often it wanders at random: once every (mask + 1) decisions
ai_diagplan     .byte 0, $03, $01       ; diagonal plan: 0 = never, else it is chosen once every (mask + 1) times
ai_dodge        .byte 0, 1, 2           ; dodging: 0 = never, 1 = only when the bullet is close, 2 = always
ai_diag         .byte 0, 0, 1           ; 1 = also uses diagonal shots
ai_xmax         .byte $38, $42, $4c     ; the same for player 1 in the demo ($1e = back, $4c = front)
ai_xmin         .byte $20, $16, $0c     ; how far forward it goes with a loaded gun (sprite X: $3a = back, $0c = front)
ai_careful      .byte 0, 1, 1           ; 1 = does not shoot if the bullet would hit one of its own cacti

; ---------------------------------------------------------------------------
; Player 2 joystick read: replaces every LDA $DC00 in the game.
; ---------------------------------------------------------------------------
joy2_read       lda game_mode
                bne +
                lda CIA1_PRA
                rts
+               lda p2ai.ai_joy
                and p2ai.ai_hmask       ; plus the horizontal move chosen by ai_horiz
                rts

; Called at every pass of the main loop, between the P1 state and the P2 state.
ai_hook
                .if SCROLLTEST          ; testing only: the end-of-match scroller runs from the start
                lda #9
                sta score_p1
                .endif
                jsr demo_hook           ; demo and other checks (credits.asm)
                lda game_mode
                beq +
                jsr p2ai.ai_think
+               jmp main_p2

; ---------------------------------------------------------------------------
; The computer player for player 2 (right). The same code, with other
; constants, is assembled a second time in credits.asm for player 1, who is
; driven by the computer only in the demo.
; ---------------------------------------------------------------------------
p2ai            .block
SIDE            = 2
OWN_STATE       = P2_STATE
OWN_BASE        = $34
OPP_STATE       = P1_STATE
OPP_BASE        = $28
OWN_X           = VIC_SPR2_X
OWN_Y           = VIC_SPR2_Y
OPP_X           = VIC_SPR0_X
OPP_Y           = VIC_SPR0_Y
OWN_BULLET      = $80           ; sprite 7
OPP_BULLET      = $40           ; sprite 6
OPP_BUL_X       = VIC_SPR6_X
OPP_BUL_Y       = VIC_SPR6_Y
OPP_BUL_DY      = b1_dy
CACTUS_COL      = 24            ; its own cacti are in screen columns 24-29
                .include "ai.asm"
                .bend

; Random number in A (preserves X and Y).
ai_random       lda ai_rnd
                asl a
                bcc +
                eor #$1d
+               eor $d012
                bne +
                lda #$a7
+               sta ai_rnd
                rts

; ---------------------------------------------------------------------------
; Copies X pages from ($10) to ($12).
; ---------------------------------------------------------------------------
copy_pages      ldy #0
-               lda ($10),y
                sta ($12),y
                iny
                bne -
                inc $11
                inc $13
                dex
                bne -
                rts

setptr          .macro src, dst
                lda #<\src
                sta $10
                lda #>\src
                sta $11
                lda #<\dst
                sta $12
                lda #>\dst
                sta $13
                .endmacro

; ---------------------------------------------------------------------------
; Called once at startup, before the game copies its graphics to $4000:
; moves the splash bitmap, matrix and colours from the file to their places.
; ---------------------------------------------------------------------------
splash_install  lda installed
                bne +
                inc installed
                #setptr credits_src, CREDITS_BASE       ; first: in the file this block reaches past $5c00,
                ldx #>(CREDITS_SIZE + 255)              ; where the splash matrix is about to be copied
                jsr copy_pages
                #setptr koala_bitmap, SPLASH_BITMAP
                ldx #32
                jsr copy_pages
                #setptr koala_screen, SPLASH_SCREEN
                ldx #4
                jsr copy_pages
                #setptr koala_color, SPLASH_COLORS
                ldx #4
                jsr copy_pages
                lda koala_bg
                sta splash_bg
+               rts

; The splash menu (splash_menu) is in credits.asm, in the block that runs at $8100.
