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
ai_hmask        .byte $ff       ; horizontal move of the computer ($fb left, $f7 right, $ff none)
ai_dodging      .byte 0         ; 1 = dodging a bullet
ai_rel          .byte 0         ; where the incoming bullet would hit, in pixels from the top of the sprite
ai_need         .byte 0

; Parameters per level: easy, medium, hard (times in decisions, about 13 ms each)
ai_reload       .byte 28, 14, 7         ; pause between loading one bullet and the next
ai_aimhold      .byte 45, 22, 8         ; aiming time before shooting
ai_pause        .byte 60, 25, 5         ; pause after the shot
ai_tol          .byte 26, 13, 7         ; how far off line it may be when it decides to shoot
ai_movemask     .byte $01, $00, $00     ; easy: moves only half of the time
ai_dodge        .byte 0, 1, 2           ; dodging: 0 = never, 1 = only when the bullet is close, 2 = always
ai_diag         .byte 0, 0, 1           ; 1 = also uses diagonal shots
ai_xmin         .byte $20, $16, $0c     ; how far forward it goes with a loaded gun (sprite X: $3a = back, $0c = front)
ai_careful      .byte 0, 1, 1           ; 1 = does not shoot if the bullet would hit one of its own cacti

; ---------------------------------------------------------------------------
; Player 2 joystick read: replaces every LDA $DC00 in the game.
; ---------------------------------------------------------------------------
joy2_read       lda game_mode
                bne +
                lda CIA1_PRA
                rts
+               lda ai_joy
                and ai_hmask            ; plus the horizontal move chosen by ai_horiz
                rts

; Called at every pass of the main loop, between the P1 state and the P2 state.
ai_hook
                .if SCROLLTEST          ; testing only: the end-of-match scroller runs from the start
                lda #9
                sta score_p1
                .endif
                .if DEMO
                jsr demo_think
                .endif
                lda game_mode
                beq +
                jsr ai_think
+               jmp main_p2

; ---------------------------------------------------------------------------
; The computer decides what to do and writes it to ai_joy.
; ---------------------------------------------------------------------------
ai_think        lda P2_STATE
                cmp #$3b
                bne +
                .if DEMO
                lda demo_joy
                .else
                lda CIA1_PRB            ; computer down: it is the human, with their fire button,
                .endif
                sta ai_joy              ; who starts the next round
                lda #$ff
                sta ai_hmask
                rts
+               lda P1_STATE
                cmp #$2e
                bcc +
                lda #$ff                ; opponent hit or down: the computer stops
                sta ai_joy
                sta ai_hmask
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
                jsr ai_horiz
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
                lda #-18                ; computer lower: by the time it reaches the cacti the
                ldy #3                  ; bullet has risen 0-20 pixels (it depends on how far forward it is)
                jsr ai_blocked
                bcs ai_ds_no
                lda #$ee                ; fire + up
                sec
                rts
+               lda #19                 ; computer higher: the bullet has dropped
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

; If a player 1 bullet is coming in at the computer's height, it moves away:
; up or down, whichever is shorter, unless the edge of the field leaves no room
; on that side. Returns with carry set if it is dodging.
ai_dodge_check  lda #0
                sta ai_dodging
                lda ai_dodge,x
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
+               jsr ai_bullet_y
                clc
                adc #6
                sec
                sbc VIC_SPR2_Y
                cmp #$32
                bcs ai_nododge          ; it passes above or below
                sta ai_rel
                cmp #$19
                bcc ad_down
                lda #$32                ; bullet on the lower half: up is shorter,
                sec                     ; it takes $32 - ai_rel pixels
                sbc ai_rel
                sta ai_need
                lda VIC_SPR2_Y
                sec
                sbc #$32                ; room above (the top limit is Y = $32)
                cmp ai_need
                bcs ad_go_up
                bcc ad_go_down
ad_down         lda #$ca                ; bullet on the upper half: down is shorter,
                sec                     ; it takes ai_rel + 1 pixels
                sbc VIC_SPR2_Y          ; room below (the bottom limit is Y = $ca)
                cmp ai_rel
                beq ad_go_up
                bcs ad_go_down
ad_go_up        lda #$fe
                bne +
ad_go_down      lda #$fd
+               sta ai_joy
                inc ai_dodging
                sec
                rts
ai_nododge      clc
                rts

; A = the Y the player 1 bullet will have when it reaches the computer. Only the
; level that shoots diagonally also follows diagonal bullets (1 pixel vertically
; every 4 horizontally); the others just take the current Y.
ai_bullet_y     lda ai_diag,x
                beq ab_plain
                lda b1_dy
                beq ab_plain
                lda VIC_SPR2_X          ; horizontal distance / 4 (the computer is past X = 256)
                sec
                sbc VIC_SPR6_X
                tay
                lda #0
                bcc +
                lda VIC_SPR_XMSB
                and #$40
                eor #$40                ; bullet still in the first 256 pixels: 256 / 4 more
+               sta ai_need
                tya
                lsr a
                lsr a
                clc
                adc ai_need
                sta ai_need
                lda b1_dy
                bmi +
                lda VIC_SPR6_Y
                clc
                adc ai_need
                rts
+               lda VIC_SPR6_Y
                sec
                sbc ai_need
                rts
ab_plain        lda VIC_SPR6_Y
                rts

; Horizontal move, added to ai_joy by joy2_read: with a loaded gun it advances
; towards the opponent (as far as the level allows), so the bullet has less way
; to go; while reloading or dodging it backs off.
ai_horiz        ldy #$ff
                lda ai_dodging
                bne ah_back
                lda P2_STATE
                cmp #$34
                beq ah_fwd
                cmp #$38
                beq ah_back
                cmp #$39
                beq ah_back
                bne ah_set
ah_fwd          lda ai_xmin,x
                cmp VIC_SPR2_X
                bcs ah_set
                ldy #$fb                ; left
                bne ah_set
ah_back         ldy #$f7                ; right (the game stops it at the edge)
ah_set          sty ai_hmask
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

; sprite X,Y: 0-3 the menu texts, 4-7 their shadow
menu_spr_pos    .byte 88, 206, 136, 206, 184, 206, 232, 206
                .byte 90, 208, 138, 208, 186, 208, 234, 208
