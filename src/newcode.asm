; ============================================================================
; THE DUEL - codice nuovo (2026), incluso da theduel.asm nello spazio libero
; $1A85-$1F3F quando si assembla con NEWVER=1.
;
;   - schermata splash con menu di scelta della modalita' (joystick in porta 1)
;   - giocatore 2 guidato dal computer, con tre livelli di difficolta'
;
; Le variabili stanno qui e non in pagina zero, perche' il gioco a ogni round
; riempie di 1 tutta la pagina zero da $10 in su.
; ============================================================================

SPLASH_BITMAP   = $6000         ; banco VIC 1: bitmap della splash
SPLASH_SCREEN   = $5c00         ; banco VIC 1: matrice video della splash
SPLASH_COLORS   = $3000         ; copia dei colori (da portare in $d800 a ogni visualizzazione)
LABEL_SPRITES   = $5800         ; 4 sprite con la scritta del menu (puntatori $60-$63)
COLOR_RAM       = $d800

MODES           = 4             ; 0 = due giocatori, 1-3 = contro il computer

                .weak
AUTOMODE        = 0             ; solo per le prove: -D AUTOMODE=n salta il menu e parte in modalita' n
                .endweak
AI_EVERY          = 8             ; il computer decide una volta ogni AI_EVERY giri del ciclo principale

game_mode       .byte 0         ; modalita' scelta nel menu
installed       .byte 0         ; 1 = dati della splash gia' sistemati
splash_bg       .byte 0         ; colore di sfondo della splash
ai_joy          .byte $ff       ; joystick virtuale del computer (stesso formato di $dc00: bit a 0 = premuto)
ai_div          .byte 1
ai_timer        .byte 0         ; conto alla rovescia generico (in decisioni)
ai_rnd          .byte $a7       ; generatore casuale
ai_dmag         .byte 0         ; distanza verticale dalla linea di tiro (valore assoluto)
ai_dneg         .byte 0         ; 0 = il computer e' piu' in basso del bersaglio, 1 = piu' in alto
ai_rise         .byte 0         ; quanto sale/scende un colpo in diagonale prima di arrivare al bersaglio
ai_flank        .byte 0         ; > 0: linea di tiro chiusa da un proprio cactus, si sposta per un colpo in diagonale
ai_flankdir     .byte 0         ; direzione dello spostamento ($fe su, $fd giu')
ai_rowcur       .byte 0
ai_rowend       .byte 0
lbl_idx         .byte 0
chr_i           .byte 0

; Parametri per livello: easy, medium, hard (tempi in decisioni, circa 13 ms l'una)
ai_reload       .byte 28, 14, 7         ; pausa tra un colpo caricato e il successivo
ai_aimhold      .byte 45, 22, 8         ; tempo di mira prima di sparare
ai_pause        .byte 60, 25, 5         ; pausa dopo lo sparo
ai_tol          .byte 26, 13, 7         ; quanto puo' essere fuori linea quando decide di sparare
ai_movemask     .byte $01, $00, $00     ; easy: si muove solo meta' delle volte
ai_dodge        .byte 0, 1, 2           ; schivata: 0 = mai, 1 = solo col proiettile vicino, 2 = sempre
ai_diag         .byte 0, 0, 1           ; 1 = usa anche i colpi in diagonale
ai_careful      .byte 0, 1, 1           ; 1 = non spara se il colpo finirebbe su un proprio cactus

; ---------------------------------------------------------------------------
; Lettura del joystick del giocatore 2: sostituisce ogni LDA $DC00 del gioco.
; ---------------------------------------------------------------------------
joy2_read       lda game_mode
                bne +
                lda CIA1_PRA
                rts
+               lda ai_joy
                rts

; Chiamata a ogni giro del ciclo principale, tra lo stato di G1 e quello di G2.
ai_hook         lda game_mode
                beq +
                jsr ai_think
+               jmp main_p2

; ---------------------------------------------------------------------------
; Il computer decide cosa fare e lo scrive in ai_joy.
; ---------------------------------------------------------------------------
ai_think        lda P2_STATE
                cmp #$3b
                bne +
                lda CIA1_PRB            ; computer a terra: e' l'umano, col suo fuoco,
                sta ai_joy              ; ad avviare il round successivo
                rts
+               lda P1_STATE
                cmp #$2e
                bcc +
                lda #$ff                ; avversario colpito o a terra: il computer si ferma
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
                dex                     ; X = livello 0-2, indice nelle tabelle
                jsr ai_delta
                jsr ai_dodge_check      ; carry a 1 = sta schivando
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
                ; --- $35-$37: in mira
                lda VIC_SPR_ENA
                bmi ai_move             ; proprio proiettile in volo: puo' solo muoversi
                lda ai_timer
                beq ai_fire_now
                lda P2_STATE            ; tiene premuto il fuoco e la direzione di mira scelta
                tay
                lda ai_aimjoy-$35,y
                sta ai_joy
ai_done         plp
                rts

ai_fire_now     lda ai_pause,x          ; rilascia il fuoco (ai_joy e' gia' $ff): parte il colpo
                sta ai_timer
                plp
                rts

ai_loading      lda ai_reload,x         ; fuoco rilasciato, poi una pausa
                sta ai_timer
                bne ai_move

ai_empty        lda ai_timer
                bne ai_move
                lda #$ef                ; preme il fuoco: carica un colpo
                sta ai_joy
                bne ai_move

ai_normal       plp
                bcs ai_rts              ; schivando non mira
                lda ai_timer
                bne ai_align
                lda ai_flank
                bne ai_flanking
                lda ai_dmag
                cmp ai_tol,x
                bcs ai_try_diag
                lda #12                 ; in linea: il colpo dritto parte 12-13 pixel sotto lo sprite
                ldy #13
                jsr ai_blocked
                bcs ai_start_flank
                lda #$ef                ; fuoco, mira dritta
ai_press        sta ai_joy
                lda ai_aimhold,x
                sta ai_timer
ai_rts          rts

ai_try_diag     jsr ai_diag_shot
                bcs ai_press
                bcc ai_align

ai_move         plp
                bcs ai_rts2
                ; --- si sposta in verticale verso la linea di tiro
ai_align        lda ai_dmag
                beq ai_rts2
                jsr ai_random
                and ai_movemask,x
                bne ai_rts2
                lda ai_dneg
                bne +
                lda #$fe                ; su
                bne ++
+               lda #$fd                ; giu'
+               and ai_joy
                sta ai_joy
ai_rts2         rts

; Linea dritta chiusa da un proprio cactus: il livello che sa tirare in diagonale
; si sposta verso la parte di campo con piu' spazio, gli altri aspettano.
ai_start_flank  lda ai_diag,x
                beq ai_rts
                lda #100
                sta ai_flank
                lda #$fd                ; giu'
                ldy VIC_SPR2_Y
                cpy #$90
                bcc +
                lda #$fe                ; su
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

; Colpo in diagonale: possibile se la distanza verticale e' circa quanto il colpo
; sale o scende nel tragitto, e se non finisce su un proprio cactus.
; Ritorna carry a 1 e in A il joystick da premere.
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
                lda #-18                ; computer piu' in basso: all'altezza dei cactus
                ldy #-5                 ; il colpo e' salito di 7-20 pixel
                jsr ai_blocked
                bcs ai_ds_no
                lda #$ee                ; fuoco + su
                sec
                rts
+               lda #27                 ; computer piu' in alto: il colpo e' sceso
                ldy #40
                jsr ai_blocked
                bcs ai_ds_no
                lda #$ed                ; fuoco + giu'
                sec
                rts
ai_ds_no        clc
                rts

; Guarda se un colpo del computer finirebbe su uno dei propri cactus (colonne 24-29
; dello schermo). A e Y = prima e ultima riga di pixel del colpo quando passa di li',
; relative alla Y dello sprite del computer. Ritorna carry a 1 se c'e' un cactus.
; Conserva X. Usa cactus_ptr come puntatore temporaneo.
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
                lda #<($5000+24)       ; schermo del gioco, colonna 24
                sta cactus_ptr
                lda #>($5000+24)
                sta cactus_ptr+1
-               dey
                bmi ai_blk_row
                jsr ai_blk_next
                jmp -
ai_blk_row      ldy #5
-               lda (cactus_ptr),y
                and #$7f                ; i cactus sono i caratteri $60-$6b e $e0-$eb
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

; Da scostamento rispetto allo sprite del computer a riga di schermo (0-24).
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

ai_aimjoy       .byte $ef, $ee, $ed     ; fuoco tenuto con mira dritta, alta, bassa

; Distanza verticale tra la linea di tiro del computer e il corpo del giocatore 1.
; Calcola anche ai_rise per i colpi in diagonale (1 pixel in verticale ogni 4 in orizzontale).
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

; Se un proiettile del giocatore 1 sta arrivando all'altezza del computer, si sposta.
; Ritorna con carry a 1 se sta schivando.
ai_dodge_check  lda ai_dodge,x
                beq ai_nododge
                lda VIC_SPR_ENA
                and #$40
                beq ai_nododge
                lda ai_dodge,x
                cmp #2
                beq +
                lda VIC_SPR_XMSB        ; livello medio: reagisce solo quando il proiettile
                and #$40                ; e' gia' nella meta' destra del campo
                beq ai_nododge
+               lda VIC_SPR6_Y
                clc
                adc #6
                sec
                sbc VIC_SPR2_Y
                cmp #$32
                bcs ai_nododge          ; passa sopra o sotto
                cmp #$19
                bcc +
                lda #$fe                ; proiettile sulla meta' bassa: su
                bne ++
+               lda #$fd                ; proiettile sulla meta' alta: giu'
+               sta ai_joy
                sec
                rts
ai_nododge      clc
                rts

; Numero casuale in A (conserva X e Y).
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
; Copia X pagine da ($10) a ($12).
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
; Chiamata una volta all'avvio, prima che il gioco copi la sua grafica a $4000:
; porta bitmap, matrice e colori della splash dal file alle loro sedi.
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
+               rts

; ---------------------------------------------------------------------------
; Mostra la splash e fa scegliere la modalita' col joystick in porta 1:
; su/giu' (o sinistra/destra) cambiano la scelta, il fuoco avvia la partita.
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
                sta $d01b               ; sprite davanti allo sfondo
                sta $d01c               ; sprite monocromatici
                sta $d020
                #setptr SPLASH_COLORS, COLOR_RAM
                ldx #4
                jsr copy_pages
                lda splash_bg
                sta $d021
                lda #$78                ; matrice a $5c00, bitmap a $6000
                sta $d018
                lda #$18                ; multicolor
                sta $d016
                ldx #15
-               lda menu_spr_pos,x
                sta VIC_SPR0_X,x
                dex
                bpl -
                ldx #3
-               txa
                ora #(LABEL_SPRITES & $3fff) / 64
                sta SPLASH_SCREEN+$3f8,x
                sta SPLASH_SCREEN+$3fc,x
                lda #1                  ; scritta bianca...
                sta $d027,x
                lda #0                  ; ...con ombra nera
                sta $d02b,x
                dex
                bpl -
                lda #$ff
                sta $d017               ; sprite a doppia altezza
                sta $d01d               ; e doppia larghezza
                jsr draw_label
                lda #$00
                sta $d417               ; nessun filtro
                lda #$0f
                sta SID_VOLUME
                cli                     ; la musica (routine IRQ) suona anche nel menu
                lda #$3b                ; schermo acceso, modo bitmap
                sta VIC_CTRL1
                lda #$ff
                sta VIC_SPR_ENA
                .if AUTOMODE != 0
                lda #AUTOMODE
                sta game_mode
                jmp menu_start
                .endif
menu_wait       jsr joy_release
-               lda CIA1_PRB
                and #$1f
                cmp #$1f
                beq -
                tay
                and #$10
                beq menu_start
                tya
                and #$05                ; su o sinistra: scelta precedente
                cmp #$05
                beq +
                dec game_mode
                dec game_mode
+               inc game_mode           ; giu' o destra: scelta successiva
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

; Attende che il joystick 1 torni a riposo, con una pausa contro i rimbalzi.
joy_release     jsr +
-               lda CIA1_PRB
                and #$1f
                cmp #$1f
                bne -
+               ldy #$28
-               ldx #0
-               dex
                bne -
                dey
                bne --
                rts

; Disegna negli sprite la scritta della modalita' corrente, usando i caratteri del gioco.
draw_label      lda #0
                tax
-               sta LABEL_SPRITES,x
                inx
                bne -
                sta chr_i
                lda game_mode           ; indice = modalita' * 12
                asl a
                asl a
                sta lbl_idx
                asl a
                adc lbl_idx
                sta lbl_idx
-               ldx lbl_idx
                lda menu_labels,x
                sta $10                 ; ($10) = gfx_data + carattere * 8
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

; posizione nei 4 sprite di ciascuno dei 12 caratteri della scritta (3 per sprite)
menu_chr_off    .byte 0, 1, 2, 64, 65, 66, 128, 129, 130, 192, 193, 194

; X,Y degli sprite: 0-3 la scritta, 4-7 la sua ombra
menu_spr_pos    .byte 88, 226, 136, 226, 184, 226, 232, 226
                .byte 90, 228, 138, 228, 186, 228, 234, 228

                .enc "screen"
menu_labels     .text "TWO  PLAYERS"
                .text " CPU:  EASY "
                .text "CPU:  MEDIUM"
                .text " CPU:  HARD "
                .enc "none"
