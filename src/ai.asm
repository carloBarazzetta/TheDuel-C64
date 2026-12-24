; ============================================================================
; THE DUEL - the computer player (2026).
;
; This file is included twice, each time inside a .block that first defines
; which player it drives: in newcode.asm for player 2 (the opponent in the
; games against the computer) and in credits.asm for player 1 (only in the
; demo). The constants are SIDE (1 or 2), OWN_/OPP_ STATE, BASE (first state
; value), X, Y, OWN_BULLET and OPP_BULLET (sprite bits), OPP_BUL_X/Y/DY and
; CACTUS_COL. The level tables (ai_reload and the others) and ai_random are
; shared and live in newcode.asm.
; ============================================================================

RISE_NEAR       = (SIDE == 2) ? 18 : 24 ; how much a diagonal bullet can rise before it is past its own cacti

ai_joy          .byte $ff       ; the computer's virtual joystick (same format as $dc00: bit at 0 = pressed)
ai_div          .byte 1
ai_timer        .byte 0         ; general countdown (in decisions)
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
ai_wander       .byte 0         ; > 0: wandering, in decisions left
ai_plan         .byte 0         ; 1 = it is setting up a diagonal shot
ai_wanderdir    .byte 0         ; direction of the wander ($fe up, $fd down)

; ---------------------------------------------------------------------------
; The computer decides what to do and writes it to ai_joy.
; ---------------------------------------------------------------------------
ai_think        lda OWN_STATE
                cmp #OWN_BASE+7
                bne +
                .if SIDE == 2
                jmp p2_down_joy         ; computer down: see credits.asm
                .else
                rts                     ; (the demo ends here)
                .endif
+               lda OPP_STATE
                cmp #OPP_BASE+6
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
+
                .if SIDE == 2
                ldx game_mode
                dex                     ; X = level 0-2, index into the tables
                .else
                ldx #DEMO_P1_LEVEL
                .endif
                jsr ai_delta
                jsr ai_dodge_check      ; carry set = dodging
                php
                jsr ai_horiz
                lda OWN_STATE
                cmp #OWN_BASE
                beq ai_normal
                cmp #OWN_BASE+4
                beq ai_empty
                cmp #OWN_BASE+5
                beq ai_loading
                cmp #OWN_BASE+6
                beq ai_done
                ; --- aiming (three states)
                lda VIC_SPR_ENA
                and #OWN_BULLET
                bne ai_move             ; own bullet in flight: it can only move
                lda ai_timer
                beq ai_fire_now
                lda OWN_STATE            ; holds fire and the chosen aim direction
                tay
                lda ai_aimjoy-(OWN_BASE+1),y
                sta ai_joy
ai_done         plp
                rts

ai_fire_now     jsr ai_newplan
                lda ai_pause,x          ; releases fire (ai_joy is already $ff): the shot goes off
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
                ora ai_wander
                bne ai_align
                lda ai_flank
                beq +
                jmp ai_flanking
+
                lda ai_plan
                bne ai_try_diag         ; diagonal plan: no straight shot
                lda ai_dmag
                cmp ai_tol,x
                bcs ai_try_diag
                lda #12                 ; in line: the straight shot starts 12-13 pixels below the sprite top
                ldy #13
                jsr ai_blocked
                bcc +
                jmp ai_start_flank
+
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
                ; Every now and then, at random, it wanders up or down for a while
                ; instead: it makes the computer less predictable, and two computers
                ; facing each other do not mirror one another.
ai_align        lda ai_wander
                beq +
                dec ai_wander
                lda ai_wanderdir
                bne aw_go
+               jsr ai_random
                and ai_wanderp,x
                bne aw_track
aw_new          jsr ai_newplan
                jsr ai_random
                and #$1f
                ora #$20                ; for 32-63 decisions (about half a second)
                sta ai_wander
                lsr a
                lda #$fe
                bcc +
                lda #$fd
+               sta ai_wanderdir
aw_track        lda ai_plan
                beq aw_line
                lda ai_dmag             ; diagonal plan: it wants to be ai_rise pixels above or
                sec                     ; below the opponent, on the side where it already is
                sbc ai_rise
                bcs aw_line             ; farther than that: towards the line, as usual
                lda OWN_Y               ; closer: away from the line, while there is room
                ldy ai_dneg
                bne +
                cmp #$ca
                bcs aw_noplan
                lda #$fd                ; down
                bne aw_go
+               cmp #$33
                bcc aw_noplan
                lda #$fe                ; up
                bne aw_go
aw_noplan       lda #0                  ; field edge: back to the straight shot
                sta ai_plan
aw_line         lda ai_dmag
                beq ai_rts2
                jsr ai_random
                and ai_movemask,x
                bne ai_rts2
                lda ai_dneg
                bne +
                lda #$fe                ; up
                bne aw_go
+               lda #$fd                ; down
aw_go           and ai_joy
                sta ai_joy
ai_rts2         rts

; Chooses, at random, whether the next shot will be straight or diagonal.
ai_newplan      lda #0
                sta ai_plan
                lda ai_diagplan,x
                beq +
                jsr ai_random
                and ai_diagplan,x
                bne +
                inc ai_plan
+               rts

; Straight line blocked by one of its own cacti: the level that can shoot diagonally
; moves towards the side of the field with more room, the others wander off.
ai_start_flank  lda ai_diag,x
                beq aw_new              ; (the others wander off, so as not to wait there for ever)
                lda #100
                sta ai_flank
                lda #$fd                ; down
                ldy OWN_Y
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
                jmp ai_press
+               lda ai_flankdir
                sta ai_joy
                rts

; Diagonal shot: possible if the vertical distance is about how much the bullet
; rises or falls on its way, and if it does not hit one of its own cacti.
; Returns carry set and in A the joystick value to press.
ai_diag_shot    lda ai_diagplan,x
                beq ai_ds_no
                lda ai_dmag
                sec
                sbc ai_rise
                bcc ai_ds_no
                cmp #14
                bcs ai_ds_no
                lda ai_dneg
                bne +
                lda #-RISE_NEAR                ; computer lower: by the time it reaches the cacti the
                ldy #3                  ; bullet has risen 0-20 pixels (it depends on how far forward it is)
                jsr ai_blocked
                bcs ai_ds_no
                lda #$ee                ; fire + up
                sec
                rts
+               lda #19                 ; computer higher: the bullet has dropped
                ldy #22+RISE_NEAR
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
                lda #<($5000+CACTUS_COL) ; game screen, first column of its own cacti
                sta cactus_ptr
                lda #>($5000+CACTUS_COL)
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
                adc OWN_Y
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
ai_delta        lda OWN_Y
                clc
                adc #3
                sec
                sbc OPP_Y
                ldy #0
                bcs +
                eor #$ff
                adc #1
                iny
+               sta ai_dmag
                sty ai_dneg
                .if SIDE == 2
                lda OWN_X               ; horizontal distance between the two, less 192
                sec
                sbc OPP_X
                .else
                lda OPP_X
                sec
                sbc OWN_X
                .endif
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
                and #OPP_BULLET
                beq ai_nododge
                lda ai_dodge,x
                cmp #2
                beq +
                lda VIC_SPR_XMSB        ; medium level: reacts only when the bullet
                and #OPP_BULLET         ; is already in its own half of the field
                cmp #(SIDE == 2) ? OPP_BULLET : 0
                bne ai_nododge
+               jsr ai_bullet_y
                clc
                adc #6
                sec
                sbc OWN_Y
                cmp #$32
                bcs ai_nododge          ; it passes above or below
                sta ai_rel
                cmp #$19
                bcc ad_down
                lda #$32                ; bullet on the lower half: up is shorter,
                sec                     ; it takes $32 - ai_rel pixels
                sbc ai_rel
                sta ai_need
                lda OWN_Y
                sec
                sbc #$32                ; room above (the top limit is Y = $32)
                cmp ai_need
                bcs ad_go_up
                bcc ad_go_down
ad_down         lda #$ca                ; bullet on the upper half: down is shorter,
                sec                     ; it takes ai_rel + 1 pixels
                sbc OWN_Y          ; room below (the bottom limit is Y = $ca)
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
                lda OPP_BUL_DY
                beq ab_plain
                .if SIDE == 2
                lda OWN_X               ; horizontal distance / 4 (player 2 is past X = 256)
                sec
                sbc OPP_BUL_X
                tay
                lda #0
                bcc +
                lda VIC_SPR_XMSB
                and #OPP_BULLET
                eor #OPP_BULLET         ; bullet still in the first 256 pixels: 256 / 4 more
+               sta ai_need
                .else
                lda OPP_BUL_X           ; (player 1 is in the first 256 pixels)
                sec
                sbc OWN_X
                tay
                lda #0
                bcc +
                lda VIC_SPR_XMSB
                and #OPP_BULLET         ; bullet still past X = 256: 256 / 4 more
                lsr a
+               sta ai_need
                .endif
                tya
                lsr a
                lsr a
                clc
                adc ai_need
                sta ai_need
                lda OPP_BUL_DY
                bmi +
                lda OPP_BUL_Y
                clc
                adc ai_need
                rts
+               lda OPP_BUL_Y
                sec
                sbc ai_need
                rts
ab_plain        lda OPP_BUL_Y
                rts

; Horizontal move, added to ai_joy by joy2_read: with a loaded gun it advances
; towards the opponent (as far as the level allows), so the bullet has less way
; to go; while reloading or dodging it backs off.
ai_horiz        ldy #$ff
                lda ai_dodging
                bne ah_back
                lda OWN_STATE
                cmp #OWN_BASE
                beq ah_fwd
                cmp #OWN_BASE+4
                beq ah_back
                cmp #OWN_BASE+5
                beq ah_back
                bne ah_set
ah_fwd
                .if SIDE == 2
                lda ai_xmin,x
                cmp OWN_X
                bcs ah_set
                ldy #$fb                ; left
                bne ah_set
ah_back         ldy #$f7                ; right (the game stops it at the edge)
                .else
                lda OWN_X
                cmp ai_xmax,x
                bcs ah_set
                ldy #$f7                ; right
                bne ah_set
ah_back         ldy #$fb                ; left
                .endif
ah_set          sty ai_hmask
                rts

