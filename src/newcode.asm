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
                .endweak
AI_EVERY          = 8             ; the computer decides once every AI_EVERY passes of the main loop

game_mode       .byte 0         ; mode chosen in the menu
installed       .byte 0         ; 1 = splash data already installed
splash_bg       .byte 0         ; splash background colour
ai_joy          .byte $ff       ; the computer's virtual joystick (same format as $dc00: bit at 0 = pressed)
ai_div          .byte 1
ai_timer        .byte 0         ; general countdown (in decisions)
ai_rnd          .byte $a7       ; random generator
ai_dmag         .byte 0         ; vertical distance from the line of fire (absolute value)
ai_dneg         .byte 0         ; 0 = the computer is lower than the target, 1 = higher
ai_rise         .byte 0         ; how much a diagonal shot rises/falls before reaching the target
ai_flank        .byte 0         ; > 0: line of fire blocked by one of its own cacti, moving to set up a diagonal shot
ai_flankdir     .byte 0         ; direction of that move ($fe up, $fd down)
ai_rowcur       .byte 0
ai_rowend       .byte 0
lbl_idx         .byte 0
chr_i           .byte 0

; Parameters per level: easy, medium, hard (times in decisions, about 13 ms each)
ai_reload       .byte 28, 14, 7         ; pause between loading one bullet and the next
ai_aimhold      .byte 45, 22, 8         ; aiming time before shooting
ai_pause        .byte 60, 25, 5         ; pause after the shot
ai_tol          .byte 26, 13, 7         ; how far off line it may be when it decides to shoot
ai_movemask     .byte $01, $00, $00     ; easy: moves only half of the time
ai_dodge        .byte 0, 1, 2           ; dodging: 0 = never, 1 = only when the bullet is close, 2 = always
ai_diag         .byte 0, 0, 1           ; 1 = also uses diagonal shots
ai_careful      .byte 0, 1, 1           ; 1 = does not shoot if the bullet would hit one of its own cacti

; ---------------------------------------------------------------------------
; Player 2 joystick read: replaces every LDA $DC00 in the game.
; ---------------------------------------------------------------------------
joy2_read       lda game_mode
                bne +
                lda CIA1_PRA
                rts
+               lda ai_joy
                rts

; Called at every pass of the main loop, between the P1 state and the P2 state.
ai_hook         lda game_mode
                beq +
                jsr ai_think
+               jmp main_p2

; ---------------------------------------------------------------------------
; The computer decides what to do and writes it to ai_joy.
; ---------------------------------------------------------------------------
ai_think        lda P2_STATE
                cmp #$3b
                bne +
                lda CIA1_PRB            ; computer down: it is the human, with their fire button,
                sta ai_joy              ; who starts the next round
                rts
+               lda P1_STATE
                cmp #$2e
                bcc +
                lda #$ff                ; opponent hit or down: the computer stops
                sta ai_joy
                rts
+               dec ai_div
                beq +
                rts
+               lda #AI_EVERY
                sta ai_div
                lda #$ff
                sta ai_joy
                lda ai_timer
                beq +
                dec ai_timer
+               ldx game_mode
                dex                     ; X = level 0-2, index into the tables
                jsr ai_delta
                jsr ai_dodge_check      ; carry set = dodging
                php
                lda P2_STATE
                cmp #$34
                beq ai_normal
                cmp #$38
                beq ai_empty
                cmp #$39
                beq ai_loading
                cmp #$3a
                beq ai_done
                ; --- $35-$37: aiming
                lda VIC_SPR_ENA
                bmi ai_move             ; own bullet in flight: it can only move
                lda ai_timer
                beq ai_fire_now
                lda P2_STATE            ; holds fire and the chosen aim direction
                tay
                lda ai_aimjoy-$35,y
                sta ai_joy
ai_done         plp
                rts

ai_fire_now     lda ai_pause,x          ; releases fire (ai_joy is already $ff): the shot goes off
                sta ai_timer
                plp
                rts

ai_loading      lda ai_reload,x         ; fire released, then a pause
                sta ai_timer
                bne ai_move

ai_empty        lda ai_timer
                bne ai_move
                lda #$ef                ; presses fire: loads one bullet
                sta ai_joy
                bne ai_move

ai_normal       plp
                bcs ai_rts              ; no aiming while dodging
                lda ai_timer
                bne ai_align
                lda ai_flank
                bne ai_flanking
                lda ai_dmag
                cmp ai_tol,x
                bcs ai_try_diag
                lda #12                 ; in line: the straight shot starts 12-13 pixels below the sprite top
                ldy #13
                jsr ai_blocked
                bcs ai_start_flank
                lda #$ef                ; fire, aiming straight
ai_press        sta ai_joy
                lda ai_aimhold,x
                sta ai_timer
ai_rts          rts

ai_try_diag     jsr ai_diag_shot
                bcs ai_press
                bcc ai_align

ai_move         plp
                bcs ai_rts2
                ; --- moves vertically towards the line of fire
ai_align        lda ai_dmag
                beq ai_rts2
                jsr ai_random
                and ai_movemask,x
                bne ai_rts2
                lda ai_dneg
                bne +
                lda #$fe                ; up
                bne ++
+               lda #$fd                ; down
+               and ai_joy
                sta ai_joy
ai_rts2         rts

; Straight line blocked by one of its own cacti: the level that can shoot diagonally
; moves towards the side of the field with more room, the others wait.
ai_start_flank  lda ai_diag,x
                beq ai_rts
                lda #100
                sta ai_flank
                lda #$fd                ; down
                ldy VIC_SPR2_Y
                cpy #$90
                bcc +
                lda #$fe                ; up
+               sta ai_flankdir
                rts

ai_flanking     dec ai_flank
                jsr ai_diag_shot
                bcc +
                ldy #0
                sty ai_flank
                beq ai_press
+               lda ai_flankdir
                sta ai_joy
                rts

; Diagonal shot: possible if the vertical distance is about how much the bullet
; rises or falls on its way, and if it does not hit one of its own cacti.
; Returns carry set and in A the joystick value to press.
ai_diag_shot    lda ai_diag,x
                beq ai_ds_no
                lda ai_dmag
                sec
                sbc ai_rise
                bcc ai_ds_no
                cmp #14
                bcs ai_ds_no
                lda ai_dneg
                bne +
                lda #-18                ; computer lower: by the time it reaches the cacti
                ldy #-5                 ; the bullet has risen 7-20 pixels
                jsr ai_blocked
                bcs ai_ds_no
                lda #$ee                ; fire + up
                sec
                rts
+               lda #27                 ; computer higher: the bullet has dropped
                ldy #40
                jsr ai_blocked
                bcs ai_ds_no
                lda #$ed                ; fire + down
                sec
                rts
ai_ds_no        clc
                rts

; Checks whether a computer shot would hit one of its own cacti (screen columns
; 24-29). A and Y = first and last pixel row of the bullet when it passes there,
; relative to the Y of the computer's sprite. Returns carry set if a cactus is there.
; Preserves X. Uses cactus_ptr as a temporary pointer.
ai_blocked      pha
                lda ai_careful,x
                bne +
                pla
                clc
                rts
+               tya
                jsr ai_row
                sta ai_rowend
                pla
                jsr ai_row
                sta ai_rowcur
                tay
                lda #<($5000+24)       ; game screen, column 24
                sta cactus_ptr
                lda #>($5000+24)
                sta cactus_ptr+1
-               dey
                bmi ai_blk_row
                jsr ai_blk_next
                jmp -
ai_blk_row      ldy #5
-               lda (cactus_ptr),y
                and #$7f                ; cacti are characters $60-$6b and $e0-$eb
                cmp #$60
                bcc +
                cmp #$6c
                bcc ai_blk_yes
+               dey
                bpl -
                lda ai_rowcur
                cmp ai_rowend
                bcs ai_blk_no
                inc ai_rowcur
                jsr ai_blk_next
                jmp ai_blk_row
ai_blk_no       clc
                rts
ai_blk_yes      sec
                rts

ai_blk_next     lda cactus_ptr
                clc
                adc #40
                sta cactus_ptr
                bcc +
                inc cactus_ptr+1
+               rts

; From an offset relative to the computer's sprite to a screen row (0-24).
ai_row          clc
                adc VIC_SPR2_Y
                sec
                sbc #50
                bcs +
                lda #0
+               lsr a
                lsr a
                lsr a
                rts

ai_aimjoy       .byte $ef, $ee, $ed     ; fire held while aiming straight, up, down

; Vertical distance between the computer's line of fire and player 1's body.
; Also computes ai_rise for diagonal shots (1 pixel vertically every 4 horizontally).
ai_delta        lda VIC_SPR2_Y
                clc
                adc #3
                sec
                sbc VIC_SPR0_Y
                ldy #0
                bcs +
                eor #$ff
                adc #1
                iny
+               sta ai_dmag
                sty ai_dneg
                lda VIC_SPR2_X
                sec
                sbc VIC_SPR0_X
                clc
                adc #64
                lsr a
                lsr a
                clc
                adc #47
                sta ai_rise
                rts

; If a player 1 bullet is coming in at the computer's height, it moves away.
; Returns with carry set if it is dodging.
ai_dodge_check  lda ai_dodge,x
                beq ai_nododge
                lda VIC_SPR_ENA
                and #$40
                beq ai_nododge
                lda ai_dodge,x
                cmp #2
                beq +
                lda VIC_SPR_XMSB        ; medium level: reacts only when the bullet
                and #$40                ; is already in the right half of the field
                beq ai_nododge
+               lda VIC_SPR6_Y
                clc
                adc #6
                sec
                sbc VIC_SPR2_Y
                cmp #$32
                bcs ai_nododge          ; it passes above or below
                cmp #$19
                bcc +
                lda #$fe                ; bullet on the lower half: up
                bne ++
+               lda #$fd                ; bullet on the upper half: down
+               sta ai_joy
                sec
                rts
ai_nododge      clc
                rts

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
                #setptr credits_src, CREDITS_BASE
                ldx #>(CREDITS_SIZE + 255)
                jsr copy_pages
+               rts

; ---------------------------------------------------------------------------
; Shows the splash and lets the player pick the mode with the joystick in port 1:
; up/down (or left/right) change the choice, fire starts the match.
; ---------------------------------------------------------------------------
splash_menu     sei
                ldx #$ff
                txs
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
menu_wait       jsr joy_release
-               jsr menu_frame          ; one frame: menu and credits sprites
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
                sei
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

; Draws the label of the current mode into the sprites, using the game's characters.
draw_label      lda #0                  ; (cred_init clears the sprites; here all 12 characters are rewritten)
                sta chr_i
                lda game_mode           ; index = mode * 12
                asl a
                asl a
                sta lbl_idx
                asl a
                adc lbl_idx
                sta lbl_idx
-               ldx lbl_idx
                lda menu_labels,x
                sta $10                 ; ($10) = gfx_data + character * 8
                lda #0
                sta $11
                asl $10
                rol $11
                asl $10
                rol $11
                asl $10
                rol $11
                lda $11
                clc
                adc #>gfx_data
                sta $11
                ldx chr_i
                lda menu_chr_off,x
                tax
                ldy #0
-               lda ($10),y
                sta LABEL_SPRITES,x
                inx
                inx
                inx
                iny
                cpy #8
                bne -
                inc lbl_idx
                inc chr_i
                lda chr_i
                cmp #12
                bne --
                rts

; position in the 4 sprites of each of the 12 label characters (3 per sprite),
; from sprite row 10 down: rows 0-6 belong to SELECT GAME TYPE
menu_chr_off    .byte 30, 31, 32, 94, 95, 96, 158, 159, 160, 222, 223, 224

; sprite X,Y: 0-3 the label, 4-7 its shadow
menu_spr_pos    .byte 88, 206, 136, 206, 184, 206, 232, 206
                .byte 90, 208, 138, 208, 186, 208, 234, 208

                .enc "screen"
menu_labels     .text "TWO  PLAYERS"
                .text " CPU:  EASY "
                .text "CPU:  MEDIUM"
                .text " CPU:  HARD "
                .enc "none"
