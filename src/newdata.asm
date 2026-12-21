; ============================================================================
; THE DUEL - new data, appended after the end of the original program ($3000).
;
; Splash picture in Koala Painter format: 2 address bytes, 8000 of bitmap,
; 1000 of screen matrix, 1000 of colours, 1 of background. At startup splash_install
; moves them to their places (see newcode.asm); after the move this area
; is reused: $3000 for the copy of the colours, $4000 upwards by the game.
;
; To change the picture just change SPLASH_FILE.
; ============================================================================

SPLASH_FILE     = "../The_Duel_Splash_ChatGPT_C64_green.kla"

koala_bitmap    .binary SPLASH_FILE, 2, 8000
koala_screen    .binary SPLASH_FILE, 8002, 1000
koala_color     .binary SPLASH_FILE, 9002, 1000
koala_bg        .binary SPLASH_FILE, 10002, 1

; Code and data of the rotating splash texts, to be copied to CREDITS_BASE.
                .include "credits.asm"
