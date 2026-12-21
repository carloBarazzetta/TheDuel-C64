; ============================================================================
; THE DUEL  -  C&L (Carlo & Lorenzo Barazzetta), 1985  -  Commodore 64
;
; Disassemblato dell'originale, generato da tools/disasm.py a partire da
; TheDuel.D64. Sintassi 64tass. Riassemblato produce un file identico
; all'originale (verifica: tools/build.py).
;
; Con NEWVER=1 si assembla invece la nuova versione: i blocchi .if NEWVER
; contengono le modifiche (tabella PATCHES di tools/disasm.py) e includono
; il codice nuovo, scritto a mano in src/newcode.asm e src/newdata.asm.
;
; NON MODIFICARE A MANO: il file viene rigenerato. Nomi e commenti si
; aggiungono nelle tabelle di tools/disasm.py.
;
; Ogni riga riporta a destra l'indirizzo originale.
; Etichette: sub_ = richiamata con JSR, l_ = salto/branch, d_ = dati.
; ============================================================================

IRQ_VEC         = $0314
NMI_VEC         = $0318
AMMO1_DIGIT     = $53c1
SCORE1_DIGIT    = $53d2
SCORE2_DIGIT    = $53d5
AMMO2_DIGIT     = $53df
P1_STATE        = $53f8
P1_LEGS         = $53f9
P2_STATE        = $53fa
P2_LEGS         = $53fb
WAGON_FRAME_L   = $53fc
WAGON_FRAME_R   = $53fd
VIC_SPR0_X      = $d000
VIC_SPR0_Y      = $d001
VIC_SPR1_X      = $d002
VIC_SPR1_Y      = $d003
VIC_SPR2_X      = $d004
VIC_SPR2_Y      = $d005
VIC_SPR3_X      = $d006
VIC_SPR3_Y      = $d007
VIC_SPR4_Y      = $d009
VIC_SPR5_Y      = $d00b
VIC_SPR6_X      = $d00c
VIC_SPR6_Y      = $d00d
VIC_SPR7_X      = $d00e
VIC_SPR7_Y      = $d00f
VIC_SPR_XMSB    = $d010
VIC_CTRL1       = $d011
VIC_SPR_ENA     = $d015
VIC_IRQ_ENA     = $d01a
VIC_BG_COLL     = $d01f
VIC_SPR1_COL    = $d028
VIC_SPR3_COL    = $d02a
SID_V1_FREQ_LO  = $d400
SID_V1_FREQ_HI  = $d401
SID_V1_CTRL     = $d404
SID_V2_FREQ_LO  = $d407
SID_V2_FREQ_HI  = $d408
SID_V2_CTRL     = $d40b
SID_V3_FREQ_LO  = $d40e
SID_V3_FREQ_HI  = $d40f
SID_V3_CTRL     = $d412
SID_VOLUME      = $d418
SID_OSC3        = $d41b
CIA1_PRA        = $dc00
CIA1_PRB        = $dc01
CIA1_DDRA       = $dc02
CIA1_DDRB       = $dc03
CIA1_TA_LO      = $dc04
CIA1_TA_HI      = $dc05
CIA1_ICR        = $dc0d
CIA1_CRA        = $dc0e
CIA2_PRA        = $dd00
CIA2_DDRA       = $dd02
CIA2_ICR        = $dd0d
KERNAL_IRQ_EXIT = $ea7e
KERNAL_CHROUT   = $ffd2
CPU_NMI_VEC     = $fffa

; variabili in pagina zero
score_p1        = $02
score_p2        = $03
mus_v1_timer    = $04
mus_v1_pos      = $05
mus_v2_timer    = $06
mus_v2_pos      = $07
cactus_hp       = $0a
p1_delay        = $10
p2_delay        = $11
p1_anim_timer   = $12
p1_move_timer   = $13
p2_anim_timer   = $14
p2_move_timer   = $15
b1_x_timer      = $16
b1_y_timer      = $17
b1_dy           = $18
shot_snd_timer  = $19
b2_x_timer      = $1a
b2_y_timer      = $1b
b2_dy           = $1c
wagon_move_timer = $1d
wagon_anim_timer = $1e
cactus_idx      = $1f
cactus_ptr      = $20
p2_dying_timer  = $22
p1_dying_timer  = $23
p1_dead_wait_lo = $24
p1_dead_wait_hi = $25
p1_blink_timer  = $26
p1_blink        = $27
p2_dead_wait_lo = $28
p2_dead_wait_hi = $29
p2_blink_timer  = $2a
p2_blink        = $2b
scroll_hold     = $2c
scroll_timer    = $2d
scroll_pos      = $2e

                * = $0801

                .byte $33,$08,$ff,$ff,$9e,$20,$38,$30 ; 0801  3h... 80
                .byte $30,$30,$3a,$14,$14,$14,$14,$14 ; 0809  00:ttttt
                .byte $14,$14,$14,$14,$14,$14,$14,$14 ; 0811  tttttttt
                .byte $14,$14,$54,$48,$45,$20,$44,$55 ; 0819  ttTHE DU
                .byte $45,$4c,$20,$20,$42,$59,$20,$43 ; 0821  EL  BY C
                .byte $26,$4c,$20,$20,$31,$39,$38,$35 ; 0829  &L  1985
                .byte $2e,$00,$00,$00,$10,$1a,$00,$00 ; 0831  ....pz..
                .byte $00,$00,$00,$00,$00,$00,$00 ; 0839  .......

; avvio/riavvio del gioco (anche vettore NMI = tasto RESTORE)
game_init       ldx #$ff                       ; 0840
                txs                            ; 0842
                cld                            ; 0843
                lda #$00                       ; 0844
                sta VIC_CTRL1                  ; 0846
                sta SID_V1_CTRL                ; 0849
                sta SID_V2_CTRL                ; 084C
                sta SID_V3_CTRL                ; 084F
                sta score_p1                   ; 0852
                sta score_p2                   ; 0854
                sta mus_v1_pos                 ; 0856
                lda #$01                       ; 0858
                sta mus_v1_timer               ; 085A
                sta mus_v2_timer               ; 085C
                sta mus_v2_pos                 ; 085E
                .fill 16, $ea                  ; 0860  nop x16
                ldx #$1c                       ; 0870
l_0872          lda sid_init,x                 ; 0872
                sta SID_V1_FREQ_LO,x           ; 0875
                dex                            ; 0878
                bpl l_0872                     ; 0879
                nop                            ; 087B
                nop                            ; 087C
                jmp round_init                 ; 087D


; 29 valori iniziali dei registri SID
sid_init        .byte $00,$00,$00,$02,$00,$00,$40,$00 ; 0880  ...b..@.
                .byte $00,$00,$00,$00,$44,$b4,$00,$00 ; 0888  ....D...
                .byte $00,$00,$00,$00,$fa,$00,$90 ; 0890  .......
                .if NEWVER
                .byte $00
                .cerror * != $0898, "modifica di lunghezza sbagliata"
                .else
                .byte $82                      ; 0897  .
                .endif
d_0898          .byte $3f,$00,$00,$00,$00,$00,$00,$00 ; 0898  ?.......
                .byte $ea,$ea,$ea,$ea,$ea,$ea,$ea,$ea ; 08A0  ........
                .byte $ea,$ea,$ea,$ea,$ea,$ea,$ea,$ea ; 08A8  ........
                .byte $ea,$ea,$ea,$ea,$ea,$ea,$ea,$ea ; 08B0  ........
                .byte $ea,$ea,$ea,$ea,$ea,$ea,$ea,$ea ; 08B8  ........
                .byte $ea,$ea,$ea,$ea,$ea,$ea,$ea,$ea ; 08C0  ........
                .byte $ea,$ea,$ea,$ea,$ea,$ea,$ea,$ea ; 08C8  ........
                .byte $ea,$ea,$ea,$ea,$ea,$ea,$ea,$ea ; 08D0  ........
                .byte $ea,$ea,$ea,$ea,$ea,$ea,$ea,$ea ; 08D8  ........
                .byte $ea,$ea,$ea,$ea,$ea,$ea,$ea,$ea ; 08E0  ........
                .byte $ea,$ea,$ea,$ea,$ea,$ea,$ea,$ea ; 08E8  ........
                .if NEWVER
irq_music
                .include "music.asm"
                .cerror * > $0c60, "musica troppo lunga"
                .fill $0c60 - *, $ea
                .cerror * != $0c60, "modifica di lunghezza sbagliata"
                .else

; routine IRQ: player musicale
irq_music       dec mus_v1_timer               ; 08F0
                beq l_08f7                     ; 08F2
                jmp l_0950                     ; 08F4

l_08f7          lda #$0a                       ; 08F7
                sta mus_v1_timer               ; 08F9
                dec mus_v1_pos                 ; 08FB
                bpl l_0903                     ; 08FD
                lda #$07                       ; 08FF
                sta mus_v1_pos                 ; 0901
l_0903          ldx mus_v1_pos                 ; 0903
                lda mus_v1_lo,x                ; 0905
                sta SID_V1_FREQ_LO             ; 0908
                lda mus_v1_hi,x                ; 090B
                sta SID_V1_FREQ_HI             ; 090E
                lda #$41                       ; 0911
                sta SID_V1_CTRL                ; 0913
                bne l_0928                     ; 0916

; voce 1: frequenza bassa, 8 note
mus_v1_lo       .byte $4e,$8f,$4e,$c3,$8f,$30,$8f,$30 ; 0918  N.N..0.0

; voce 1: frequenza alta, 8 note
mus_v1_hi       .byte $0d,$0c,$0d,$10,$0c,$0b,$0c,$0b ; 0920  mlmplklk
l_0928          dec mus_v2_timer               ; 0928
                bne l_094d                     ; 092A
                dec mus_v2_pos                 ; 092C
                bne l_0934                     ; 092E
                lda #$fe                       ; 0930
                sta mus_v2_pos                 ; 0932
l_0934          ldx mus_v2_pos                 ; 0934
                dex                            ; 0936
                lda mus_v2_dur,x               ; 0937
                sta mus_v2_timer               ; 093A
                lda mus_v2_lo,x                ; 093C
                sta SID_V2_FREQ_LO             ; 093F
                lda mus_v2_hi,x                ; 0942
                sta SID_V2_FREQ_HI             ; 0945
                lda #$25                       ; 0948
l_094a          sta SID_V2_CTRL                ; 094A
l_094d          jmp KERNAL_IRQ_EXIT            ; 094D

l_0950          lda mus_v1_timer               ; 0950
                cmp #$03                       ; 0952
                bne l_094d                     ; 0954
                lda mus_v2_timer               ; 0956
                cmp #$01                       ; 0958
                bne l_094d                     ; 095A
                lda #$24                       ; 095C
                bne l_094a                     ; 095E

; voce 2: durate
mus_v2_dur      .byte $02,$02,$0c,$10,$10,$10,$02,$02 ; 0960  bblpppbb
                .byte $0c,$10,$10,$10,$03,$01,$01,$01 ; 0968  lpppcaaa
                .byte $02,$01,$01,$02,$01,$01,$02,$01 ; 0970  baabaaba
                .byte $01,$01,$01,$02,$01,$01,$01,$01 ; 0978  aaabaaaa
                .byte $02,$01,$01,$01,$01,$04,$06,$02 ; 0980  baaaadfb
                .byte $01,$01,$02,$02,$01,$01,$06,$02 ; 0988  aabbaafb
                .byte $01,$01,$02,$02,$01,$01,$06,$02 ; 0990  aabbaafb
                .byte $01,$01,$02,$02,$01,$01,$06,$06 ; 0998  aabbaaff
                .byte $03,$01,$01,$01,$02,$01,$01,$02 ; 09A0  caaabaab
                .byte $01,$01,$02,$01,$01,$01,$01,$02 ; 09A8  aabaaaab
                .byte $01,$01,$01,$01,$02,$01,$01,$01 ; 09B0  aaaabaaa
                .byte $01,$04,$06,$02,$01,$01,$02,$02 ; 09B8  adfbaabb
                .byte $01,$01,$06,$02,$01,$01,$02,$02 ; 09C0  aafbaabb
                .byte $01,$01,$06,$02,$01,$01,$02,$02 ; 09C8  aafbaabb
                .byte $01,$01,$06,$06,$03,$01,$01,$01 ; 09D0  aaffcaaa
                .byte $02,$01,$01,$02,$01,$01,$02,$03 ; 09D8  baabaabc
                .byte $01,$01,$01,$02,$01,$01,$02,$01 ; 09E0  aaabaaba
                .byte $01,$02,$01,$01,$02,$01,$01,$02 ; 09E8  abaabaab
                .byte $01,$01,$02,$01,$01,$02,$03,$01 ; 09F0  aabaabca
                .byte $01,$01,$02,$01,$01,$02,$01,$01 ; 09F8  aabaabaa
                .byte $02,$02,$01,$01,$01,$01,$02,$01 ; 0A00  bbaaaaba
                .byte $01,$02,$01,$01,$02,$02,$01,$01 ; 0A08  abaabbaa
                .byte $01,$01,$02,$01,$01,$02,$01,$01 ; 0A10  aabaabaa
                .byte $02,$03,$01,$01,$01,$02,$01,$01 ; 0A18  bcaaabaa
                .byte $02,$01,$01,$02,$03,$01,$01,$01 ; 0A20  baabcaaa
                .byte $02,$01,$01,$02,$01,$01,$02,$01 ; 0A28  baabaaba
                .byte $01,$02,$01,$01,$02,$01,$01,$02 ; 0A30  abaabaab
                .byte $01,$01,$02,$03,$01,$01,$01,$02 ; 0A38  aabcaaab
                .byte $01,$01,$02,$01,$01,$02,$02,$01 ; 0A40  aabaabba
                .byte $01,$01,$01,$02,$01,$01,$02,$01 ; 0A48  aaabaaba
                .byte $01,$02,$02,$01,$01,$01,$01,$02 ; 0A50  abbaaaab
                .byte $01,$01,$02,$01,$01,$02,$00,$00 ; 0A58  aabaab..

; voce 2: frequenza bassa
mus_v2_lo       .byte $77,$a7,$61,$e1,$f7,$30,$77,$a7 ; 0A60  .....0..
                .byte $61,$e1,$f7,$30,$d1,$60,$60,$60 ; 0A68  ...0....
                .byte $60,$60,$60,$60,$60,$60,$c3,$ef ; 0A70  ........
                .byte $4e,$ef,$c3,$c3,$ef,$4e,$ef,$c3 ; 0A78  N....N..
                .byte $c3,$ef,$4e,$ef,$c3,$df,$c1,$39 ; 0A80  ..N....9
                .byte $be,$39,$c1,$39,$be,$39,$be,$0f ; 0A88  .9.9.9.o
                .byte $0c,$0f,$be,$0f,$0c,$0f,$0c,$bf ; 0A90  lo.olol.
                .byte $83,$bf,$0c,$bf,$83,$bf,$83,$83 ; 0A98  ..l.....
                .byte $a2,$c1,$c1,$c1,$c1,$c1,$c1,$c1 ; 0AA0  ........
                .byte $c1,$c1,$87,$df,$9c,$df,$87,$87 ; 0AA8  ........
                .byte $df,$9c,$df,$87,$87,$df,$9c,$df ; 0AB0  ........
                .byte $87,$df,$c1,$39,$be,$39,$c1,$39 ; 0AB8  ...9.9.9
                .byte $be,$39,$be,$0f,$0c,$0f,$be,$0f ; 0AC0  .9.olo.o
                .byte $0c,$0f,$0c,$bf,$83,$bf,$0c,$bf ; 0AC8  lol...l.
                .byte $83,$bf,$83,$83,$ef,$60,$60,$60 ; 0AD0  ........
                .byte $60,$60,$60,$60,$60,$60,$60,$ef ; 0AD8  ........
                .byte $60,$60,$60,$60,$60,$60,$60,$60 ; 0AE0  ........
                .byte $60,$60,$df,$df,$df,$86,$86,$86 ; 0AE8  ........
                .byte $86,$86,$86,$86,$86,$86,$87,$df ; 0AF0  ........
                .byte $df,$df,$df,$df,$df,$df,$df,$df ; 0AF8  ........
                .byte $df,$87,$86,$87,$86,$86,$86,$86 ; 0B00  ........
                .byte $86,$86,$86,$86,$86,$df,$c1,$df ; 0B08  ........
                .byte $c1,$c1,$c1,$c1,$c1,$c1,$c1,$c1 ; 0B10  ........
                .byte $c1,$df,$c1,$c1,$c1,$c1,$c1,$c1 ; 0B18  ........
                .byte $c1,$c1,$c1,$c1,$df,$c1,$c1,$c1 ; 0B20  ........
                .byte $c1,$c1,$c1,$c1,$c1,$c1,$c1,$df ; 0B28  ........
                .byte $df,$df,$86,$86,$86,$86,$86,$86 ; 0B30  ........
                .byte $86,$86,$86,$87,$df,$df,$df,$df ; 0B38  ........
                .byte $df,$df,$df,$df,$df,$df,$87,$86 ; 0B40  ........
                .byte $87,$86,$86,$86,$86,$86,$86,$86 ; 0B48  ........
                .byte $86,$86,$df,$c1,$df,$c1,$c1,$c1 ; 0B50  ........
                .byte $c1,$c1,$c1,$c1,$c1,$c1,$00,$00 ; 0B58  ........

; voce 2: frequenza alta
mus_v2_hi       .byte $07,$06,$08,$08,$09,$0b,$07,$06 ; 0B60  gfhhikgf
                .byte $08,$08,$09,$0b,$13,$16,$16,$16 ; 0B68  hhiksvvv
                .byte $16,$16,$16,$16,$16,$16,$10,$0e ; 0B70  vvvvvvpn
                .byte $0d,$0e,$10,$10,$0e,$0d,$0e,$10 ; 0B78  mnppnmnp
                .byte $10,$0e,$0d,$0e,$10,$27,$2c,$35 ; 0B80  pnmnp',5
                .byte $3b,$35,$2c,$35,$3b,$35,$3b,$43 ; 0B88  ;5,5;5;C
                .byte $47,$43,$3b,$43,$47,$43,$47,$4f ; 0B90  GC;CGCGO
                .byte $59,$4f,$47,$4f,$59,$4f,$59,$59 ; 0B98  YOGOYOYY
                .byte $27,$2c,$2c,$2c,$2c,$2c,$2c,$2c ; 0BA0  ',,,,,,,
                .byte $2c,$2c,$21,$1d,$1a,$1d,$21,$21 ; 0BA8  ,,!.z.!!
                .byte $1d,$1a,$1d,$21,$21,$1d,$1a,$1d ; 0BB0  .z.!!.z.
                .byte $21,$27,$2c,$35,$3b,$35,$2c,$35 ; 0BB8  !',5;5,5
                .byte $3b,$35,$3b,$43,$47,$43,$3b,$43 ; 0BC0  ;5;CGC;C
                .byte $47,$43,$47,$4f,$59,$4f,$47,$4f ; 0BC8  GCGOYOGO
                .byte $59,$4f,$59,$59,$13,$16,$16,$16 ; 0BD0  YOYYsvvv
                .byte $16,$16,$16,$16,$16,$16,$16,$13 ; 0BD8  vvvvvvvs
                .byte $16,$16,$16,$16,$16,$16,$16,$16 ; 0BE0  vvvvvvvv
                .byte $16,$16,$27,$27,$27,$23,$23,$23 ; 0BE8  vv'''###
                .byte $23,$23,$23,$23,$23,$23,$21,$1d ; 0BF0  ######!.
                .byte $1d,$1d,$1d,$1d,$1d,$1d,$1d,$1d ; 0BF8  ........
                .byte $1d,$21,$23,$21,$23,$23,$23,$23 ; 0C00  .!#!####
                .byte $23,$23,$23,$23,$23,$27,$2c,$27 ; 0C08  #####','
                .byte $2c,$2c,$2c,$2c,$2c,$2c,$2c,$2c ; 0C10  ,,,,,,,,
                .byte $2c,$27,$2c,$2c,$2c,$2c,$2c,$2c ; 0C18  ,',,,,,,
                .byte $2c,$2c,$2c,$2c,$27,$2c,$2c,$2c ; 0C20  ,,,,',,,
                .byte $2c,$2c,$2c,$2c,$2c,$2c,$2c,$27 ; 0C28  ,,,,,,,'
                .byte $27,$27,$23,$23,$23,$23,$23,$23 ; 0C30  ''######
                .byte $23,$23,$23,$21,$1d,$1d,$1d,$1d ; 0C38  ###!....
                .byte $1d,$1d,$1d,$1d,$1d,$1d,$21,$23 ; 0C40  ......!#
                .byte $21,$23,$23,$23,$23,$23,$23,$23 ; 0C48  !#######
                .byte $23,$23,$27,$2c,$27,$2c,$2c,$2c ; 0C50  ##',',,,
                .byte $2c,$2c,$2c,$2c,$2c,$2c,$00,$00 ; 0C58  ,,,,,,..
                .endif

; inizio di un round: schermo spento, registri VIC, campo ridisegnato
round_init      nop                            ; 0C60
                .fill 15, $ea                  ; 0C61  nop x15
                lda #$00                       ; 0C70
                sta VIC_CTRL1                  ; 0C72
                lda d_0898                     ; 0C75
                ora #$80                       ; 0C78
                sta SID_VOLUME                 ; 0C7A
                .fill 3, $ea                   ; 0C7D  nop x3
                ldx #$2e                       ; 0C80
l_0c82          lda vic_init,x                 ; 0C82
                sta VIC_SPR0_X,x               ; 0C85
                dex                            ; 0C88
                bpl l_0c82                     ; 0C89
                nop                            ; 0C8B
                nop                            ; 0C8C
                jmp l_0cc0                     ; 0C8D


; 47 valori iniziali dei registri VIC ($d000-$d02e)
vic_init        .byte $2c,$82,$28,$94,$2c,$82,$30,$94 ; 0C90  ,.(.,.0.
                .byte $a0,$ff,$b8,$ff,$00,$00,$00,$00 ; 0C98  ........
                .byte $0c,$0b,$00,$00,$00,$3f,$18,$30 ; 0CA0  lk...?x0
                .byte $40,$00,$00,$f0,$3f,$00,$00,$00 ; 0CA8  @...?...
                .byte $00,$09,$00,$0d,$00,$00,$04,$0f ; 0CB0  .i.m..do
                .byte $0e,$07,$05,$01,$01,$01,$01,$00 ; 0CB8  ngeaaaa.
l_0cc0          lda #$00                       ; 0CC0
                sta $10                        ; 0CC2
                lda #$50                       ; 0CC4
                sta $11                        ; 0CC6
                lda #$20                       ; 0CC8
l_0cca          ldy #$00                       ; 0CCA
l_0ccc          sta ($10),y                    ; 0CCC
                iny                            ; 0CCE
                bne l_0ccc                     ; 0CCF
                inc $11                        ; 0CD1
                ldx $11                        ; 0CD3
                cpx #$54                       ; 0CD5
                bne l_0cca                     ; 0CD7
                .fill 3, $ea                   ; 0CD9  nop x3
                lda #$d8                       ; 0CDC
                sta $11                        ; 0CDE
                lda #$0d                       ; 0CE0
l_0ce2          ldy #$00                       ; 0CE2
l_0ce4          sta ($10),y                    ; 0CE4
                iny                            ; 0CE6
                bne l_0ce4                     ; 0CE7
                inc $11                        ; 0CE9
                ldx $11                        ; 0CEB
                cpx #$dc                       ; 0CED
                bne l_0ce2                     ; 0CEF
                .fill 5, $ea                   ; 0CF1  nop x5
                lda #$ff                       ; 0CF6
                sta SID_V3_FREQ_LO             ; 0CF8
                sta SID_V3_FREQ_HI             ; 0CFB
                lda #$81                       ; 0CFE
                sta SID_V3_CTRL                ; 0D00
                ldx #$3f                       ; 0D03
l_0d05          lda SID_OSC3                   ; 0D05
                sta $10                        ; 0D08
                lda SID_OSC3                   ; 0D0A
                and #$03                       ; 0D0D
                clc                            ; 0D0F
                adc #$50                       ; 0D10
                sta $11                        ; 0D12
                lda SID_OSC3                   ; 0D14
                and #$03                       ; 0D17
                clc                            ; 0D19
                adc #$6c                       ; 0D1A
                ldy #$00                       ; 0D1C
                sta ($10),y                    ; 0D1E
                dex                            ; 0D20
                bpl l_0d05                     ; 0D21
                .fill 5, $ea                   ; 0D23  nop x5
                ldx #$27                       ; 0D28
l_0d2a          lda #$20                       ; 0D2A
                sta $53c0,x                    ; 0D2C
                lda #$00                       ; 0D2F
                sta $dbc0,x                    ; 0D31
                dex                            ; 0D34
                bpl l_0d2a                     ; 0D35
                ldx #$11                       ; 0D37
                lda #$01                       ; 0D39
l_0d3b          sta $dbcb,x                    ; 0D3B
                dex                            ; 0D3E
                bpl l_0d3b                     ; 0D3F
                ldx #$05                       ; 0D41
l_0d43          lda txt_ready,x                ; 0D43
                sta $53d1,x                    ; 0D46
                dex                            ; 0D49
                bpl l_0d43                     ; 0D4A
                nop                            ; 0D4C
                nop                            ; 0D4D
                bmi l_0d56                     ; 0D4E

; scritta READY! mostrata durante la preparazione del campo
txt_ready       .byte $52,$05,$01,$04,$19,$21  ; 0D50  Ready!
l_0d56          .fill 5, $ea                   ; 0D56  nop x5
                ldx #$07                       ; 0D5B
l_0d5d          lda sprptr_init,x              ; 0D5D
                sta P1_STATE,x                 ; 0D60
                dex                            ; 0D63
                bpl l_0d5d                     ; 0D64
                bmi l_0d70                     ; 0D66

; fotogrammi iniziali degli 8 sprite
sprptr_init     .byte $2c,$30,$38,$3c,$20,$24,$33,$33 ; 0D68  ,08< $33
l_0d70          lda #$10                       ; 0D70
                sta $10                        ; 0D72
                lda #$50                       ; 0D74
                sta $11                        ; 0D76
l_0d78          lda SID_OSC3                   ; 0D78
                and #$03                       ; 0D7B
                clc                            ; 0D7D
                adc #$6c                       ; 0D7E
                ldy #$00                       ; 0D80
                sta ($10),y                    ; 0D82
                lda SID_OSC3                   ; 0D84
                and #$03                       ; 0D87
                clc                            ; 0D89
                adc #$6c                       ; 0D8A
                ldy #$07                       ; 0D8C
                sta ($10),y                    ; 0D8E
                lda #$28                       ; 0D90
                clc                            ; 0D92
                adc $10                        ; 0D93
                sta $10                        ; 0D95
                lda #$00                       ; 0D97
                adc $11                        ; 0D99
                sta $11                        ; 0D9B
                .fill 3, $ea                   ; 0D9D  nop x3
                lda $10                        ; 0DA0
                cmp #$d0                       ; 0DA2
                bne l_0d78                     ; 0DA4
                lda $11                        ; 0DA6
                cmp #$53                       ; 0DA8
                bne l_0d78                     ; 0DAA
                .fill 4, $ea                   ; 0DAC  nop x4
                ldx #$05                       ; 0DB0
l_0db2          lda cactus_pos_lo,x            ; 0DB2
                sta $10                        ; 0DB5
                lda cactus_pos_hi,x            ; 0DB7
                sta $11                        ; 0DBA
                txa                            ; 0DBC
                pha                            ; 0DBD
                lda SID_OSC3                   ; 0DBE
                and #$80                       ; 0DC1
                clc                            ; 0DC3
                adc #$60                       ; 0DC4
                sta $12                        ; 0DC6
                lda SID_OSC3                   ; 0DC8
                and #$03                       ; 0DCB
                clc                            ; 0DCD
                adc $10                        ; 0DCE
                sta $10                        ; 0DD0
                lda #$00                       ; 0DD2
                adc $11                        ; 0DD4
                sta $11                        ; 0DD6
                lda SID_OSC3                   ; 0DD8
                and #$03                       ; 0DDB
                tax                            ; 0DDD
l_0dde          dex                            ; 0DDE
                bmi l_0df1                     ; 0DDF
                lda #$28                       ; 0DE1
                clc                            ; 0DE3
                adc $10                        ; 0DE4
                sta $10                        ; 0DE6
                lda #$00                       ; 0DE8
                adc $11                        ; 0DEA
                sta $11                        ; 0DEC
                jmp l_0dde                     ; 0DEE

l_0df1          .fill 3, $ea                   ; 0DF1  nop x3
                ldx #$00                       ; 0DF4
l_0df6          ldy #$00                       ; 0DF6
l_0df8          sty $14                        ; 0DF8
                txa                            ; 0DFA
                asl a                          ; 0DFB
                clc                            ; 0DFC
                adc $12                        ; 0DFD
                adc $14                        ; 0DFF
                sta $14                        ; 0E01
                txa                            ; 0E03
                adc $14                        ; 0E04
                sta ($10),y                    ; 0E06
                iny                            ; 0E08
                cpy #$03                       ; 0E09
                bne l_0df8                     ; 0E0B
                .fill 3, $ea                   ; 0E0D  nop x3
                lda #$28                       ; 0E10
                clc                            ; 0E12
                adc $10                        ; 0E13
                sta $10                        ; 0E15
                lda #$00                       ; 0E17
                adc $11                        ; 0E19
                sta $11                        ; 0E1B
                .fill 3, $ea                   ; 0E1D  nop x3
                inx                            ; 0E20
                cpx #$04                       ; 0E21
                bne l_0df6                     ; 0E23
                .fill 3, $ea                   ; 0E25  nop x3
                pla                            ; 0E28
                tax                            ; 0E29
                dex                            ; 0E2A
                bmi l_0e3c                     ; 0E2B
                jmp l_0db2                     ; 0E2D


; posizione a schermo dei 6 cactus (byte bassi); stessa tabella usata per colpirli
cactus_pos_lo   .byte $32,$40,$72,$80,$b2,$c0  ; 0E30  2@....

; posizione a schermo dei 6 cactus (byte alti)
cactus_pos_hi   .byte $50,$50,$51,$51,$52,$52  ; 0E36  PPQQRR
l_0e3c          .fill 4, $ea                   ; 0E3C  nop x4
                lda #$00                       ; 0E40
                sta SID_V3_CTRL                ; 0E42
                lda d_0898                     ; 0E45
                and #$7f                       ; 0E48
                sta SID_VOLUME                 ; 0E4A
                .fill 3, $ea                   ; 0E4D  nop x3
                ldx #$05                       ; 0E50
                lda #$05                       ; 0E52
l_0e54          sta cactus_hp,x                ; 0E54
                dex                            ; 0E56
                bpl l_0e54                     ; 0E57
                ldx #$10                       ; 0E59
                lda #$01                       ; 0E5B
l_0e5d          sta $00,x                      ; 0E5D
                inx                            ; 0E5F
                bne l_0e5d                     ; 0E60
                .fill 4, $ea                   ; 0E62  nop x4
                ldy #$00                       ; 0E66
l_0e68          ldx #$00                       ; 0E68
l_0e6a          dex                            ; 0E6A
                bne l_0e6a                     ; 0E6B
                dey                            ; 0E6D
                bne l_0e68                     ; 0E6E
                lda VIC_CTRL1                  ; 0E70
                ora #$10                       ; 0E73
                sta VIC_CTRL1                  ; 0E75
                lda #$08                       ; 0E78
                sta $08                        ; 0E7A
l_0e7c          ldy #$00                       ; 0E7C
l_0e7e          ldx #$00                       ; 0E7E
l_0e80          dex                            ; 0E80
                bne l_0e80                     ; 0E81
                dey                            ; 0E83
                bne l_0e7e                     ; 0E84
                dec $08                        ; 0E86
                bne l_0e7c                     ; 0E88
                .fill 6, $ea                   ; 0E8A  nop x6
                ldx #$05                       ; 0E90
l_0e92          lda txt_to,x                   ; 0E92
                sta $53d1,x                    ; 0E95
                dex                            ; 0E98
                bpl l_0e92                     ; 0E99
                nop                            ; 0E9B
                bmi l_0ea4                     ; 0E9C

; scritta TO tra i due punteggi
txt_to          .byte $20,$20,$14,$0f,$20,$20  ; 0E9E    to  
l_0ea4          lda score_p1                   ; 0EA4
                clc                            ; 0EA6
                adc #$30                       ; 0EA7
                sta SCORE1_DIGIT               ; 0EA9
                lda score_p2                   ; 0EAC
                clc                            ; 0EAE
                adc #$30                       ; 0EAF
                sta SCORE2_DIGIT               ; 0EB1
                lda #$30                       ; 0EB4
                sta AMMO1_DIGIT                ; 0EB6
                sta AMMO2_DIGIT                ; 0EB9
                lda #$08                       ; 0EBC
                sta p1_delay                   ; 0EBE
                sta p2_delay                   ; 0EC0
                nop                            ; 0EC2
                nop                            ; 0EC3
                lda VIC_BG_COLL                ; 0EC4
                cli                            ; 0EC7

; breve attesa, poi un nuovo giro del ciclo principale
loop_delay      ldy #$f0                       ; 0EC8
l_0eca          dey                            ; 0ECA
                bne l_0eca                     ; 0ECB
                jmp main_loop                  ; 0ECD


; giocatore 1: movimento col joystick in porta 1 (rallentato da p1_delay) e animazione delle gambe
p1_move         lda CIA1_PRB                   ; 0ED0
                and #$0f                       ; 0ED3
                eor #$0f                       ; 0ED5
                bne l_0ede                     ; 0ED7
                lda #$01                       ; 0ED9
                sta p1_anim_timer              ; 0EDB
                rts                            ; 0EDD

l_0ede          .fill 5, $ea                   ; 0EDE  nop x5
                dec p1_anim_timer              ; 0EE3
                bne l_0ef3                     ; 0EE5
                lda #$50                       ; 0EE7
                sta p1_anim_timer              ; 0EE9
                lda P1_LEGS                    ; 0EEB
                eor #$01                       ; 0EEE
                sta P1_LEGS                    ; 0EF0
l_0ef3          dec p1_move_timer              ; 0EF3
                beq l_0ef8                     ; 0EF5
                rts                            ; 0EF7

l_0ef8          lda p1_delay                   ; 0EF8
                sta p1_move_timer              ; 0EFA
                lda CIA1_PRB                   ; 0EFC
                and #$01                       ; 0EFF
                bne l_0f14                     ; 0F01
                lda VIC_SPR0_Y                 ; 0F03
                cmp #$32                       ; 0F06
                beq l_0f14                     ; 0F08
                dec VIC_SPR0_Y                 ; 0F0A
                dec VIC_SPR1_Y                 ; 0F0D
                .fill 4, $ea                   ; 0F10  nop x4
l_0f14          lda CIA1_PRB                   ; 0F14
                and #$02                       ; 0F17
                bne l_0f28                     ; 0F19
                lda VIC_SPR0_Y                 ; 0F1B
                cmp #$ca                       ; 0F1E
                beq l_0f28                     ; 0F20
                inc VIC_SPR1_Y                 ; 0F22
                inc VIC_SPR0_Y                 ; 0F25
l_0f28          lda CIA1_PRB                   ; 0F28
                and #$04                       ; 0F2B
                bne l_0f3c                     ; 0F2D
                lda VIC_SPR0_X                 ; 0F2F
                cmp #$1e                       ; 0F32
                beq l_0f3c                     ; 0F34
                dec VIC_SPR0_X                 ; 0F36
                dec VIC_SPR1_X                 ; 0F39
l_0f3c          .fill 4, $ea                   ; 0F3C  nop x4
                lda CIA1_PRB                   ; 0F40
                and #$08                       ; 0F43
                bne l_0f54                     ; 0F45
                lda VIC_SPR0_X                 ; 0F47
                cmp #$4c                       ; 0F4A
                beq l_0f54                     ; 0F4C
                inc VIC_SPR0_X                 ; 0F4E
                inc VIC_SPR1_X                 ; 0F51
l_0f54          .fill 11, $ea                  ; 0F54  nop x11
                rts                            ; 0F5F

                .if NEWVER
p2_move
                jsr joy2_read
                .cerror * != $0f63, "modifica di lunghezza sbagliata"
                .else

; giocatore 2: movimento col joystick in porta 2 (rallentato da p2_delay) e animazione delle gambe
p2_move         lda CIA1_PRA                   ; 0F60
                .endif
                and #$0f                       ; 0F63
                eor #$0f                       ; 0F65
                bne l_0f6e                     ; 0F67
                lda #$01                       ; 0F69
                sta p2_anim_timer              ; 0F6B
                rts                            ; 0F6D

l_0f6e          .fill 5, $ea                   ; 0F6E  nop x5
                dec p2_anim_timer              ; 0F73
                bne l_0f83                     ; 0F75
                lda #$50                       ; 0F77
                sta p2_anim_timer              ; 0F79
                lda P2_LEGS                    ; 0F7B
                eor #$01                       ; 0F7E
                sta P2_LEGS                    ; 0F80
l_0f83          dec p2_move_timer              ; 0F83
                beq l_0f88                     ; 0F85
                rts                            ; 0F87

l_0f88          lda p2_delay                   ; 0F88
                sta p2_move_timer              ; 0F8A
                .if NEWVER
                jsr joy2_read
                .cerror * != $0f8f, "modifica di lunghezza sbagliata"
                .else
                lda CIA1_PRA                   ; 0F8C
                .endif
                and #$01                       ; 0F8F
                bne l_0fa0                     ; 0F91
                lda VIC_SPR2_Y                 ; 0F93
                cmp #$32                       ; 0F96
                beq l_0fa0                     ; 0F98
                dec VIC_SPR2_Y                 ; 0F9A
                dec VIC_SPR3_Y                 ; 0F9D
                .if NEWVER
l_0fa0
                jsr joy2_read
                .cerror * != $0fa3, "modifica di lunghezza sbagliata"
                .else
l_0fa0          lda CIA1_PRA                   ; 0FA0
                .endif
                and #$02                       ; 0FA3
                bne l_0fb4                     ; 0FA5
                lda VIC_SPR2_Y                 ; 0FA7
                cmp #$ca                       ; 0FAA
                beq l_0fb4                     ; 0FAC
                inc VIC_SPR3_Y                 ; 0FAE
                inc VIC_SPR2_Y                 ; 0FB1
l_0fb4          .fill 4, $ea                   ; 0FB4  nop x4
                .if NEWVER
                jsr joy2_read
                .cerror * != $0fbb, "modifica di lunghezza sbagliata"
                .else
                lda CIA1_PRA                   ; 0FB8
                .endif
                and #$04                       ; 0FBB
                bne l_0fcc                     ; 0FBD
                lda VIC_SPR2_X                 ; 0FBF
                cmp #$0c                       ; 0FC2
                beq l_0fcc                     ; 0FC4
                dec VIC_SPR2_X                 ; 0FC6
                dec VIC_SPR3_X                 ; 0FC9
l_0fcc          .fill 4, $ea                   ; 0FCC  nop x4
                .if NEWVER
                jsr joy2_read
                .cerror * != $0fd3, "modifica di lunghezza sbagliata"
                .else
                lda CIA1_PRA                   ; 0FD0
                .endif
                and #$08                       ; 0FD3
                bne l_0fe4                     ; 0FD5
                lda VIC_SPR2_X                 ; 0FD7
                cmp #$3a                       ; 0FDA
                beq l_0fe4                     ; 0FDC
                inc VIC_SPR2_X                 ; 0FDE
                inc VIC_SPR3_X                 ; 0FE1
l_0fe4          .fill 11, $ea                  ; 0FE4  nop x11
                rts                            ; 0FEF

                .byte $ea,$ea,$ea,$ea,$ea,$ea,$ea,$ea ; 0FF0  ........
                .byte $ea,$ea,$ea,$ea,$ea,$ea,$ea,$ea ; 0FF8  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 1000  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 1008  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 1010  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 1018  ........

; giocatore 1: sceglie il fotogramma di mira: dritto $29, in alto $2a, in basso $2b
p1_aim          lda CIA1_PRB                   ; 1020
                and #$01                       ; 1023
                bne l_102b                     ; 1025
                lda #$2a                       ; 1027
                bne l_1038                     ; 1029
l_102b          lda CIA1_PRB                   ; 102B
                and #$02                       ; 102E
                bne l_1036                     ; 1030
                lda #$2b                       ; 1032
                bne l_1038                     ; 1034
l_1036          lda #$29                       ; 1036
l_1038          sta P1_STATE                   ; 1038
                .fill 4, $ea                   ; 103B  nop x4
                rts                            ; 103F

                .if NEWVER
p2_aim
                jsr joy2_read
                .cerror * != $1043, "modifica di lunghezza sbagliata"
                .else

; giocatore 2: sceglie il fotogramma di mira: dritto $35, in alto $36, in basso $37
p2_aim          lda CIA1_PRA                   ; 1040
                .endif
                and #$01                       ; 1043
                bne l_104b                     ; 1045
                lda #$36                       ; 1047
                bne l_1058                     ; 1049
                .if NEWVER
l_104b
                jsr joy2_read
                .cerror * != $104e, "modifica di lunghezza sbagliata"
                .else
l_104b          lda CIA1_PRA                   ; 104B
                .endif
                and #$02                       ; 104E
                bne l_1056                     ; 1050
                lda #$37                       ; 1052
                bne l_1058                     ; 1054
l_1056          lda #$35                       ; 1056
l_1058          sta P2_STATE                   ; 1058
                .fill 4, $ea                   ; 105B  nop x4
                rts                            ; 105F


; ciclo principale: esegue lo stato del giocatore 1 (fotogramma sprite - $28)
main_loop       lda P1_STATE                   ; 1060
                sec                            ; 1063
                sbc #$28                       ; 1064
                tax                            ; 1066
                lda p1_state_lo,x              ; 1067
                sta $08                        ; 106A
                lda p1_state_hi,x              ; 106C
                sta $09                        ; 106F
                jsr jump_state                 ; 1071
                nop                            ; 1074
                .if NEWVER
                jmp ai_hook
                .cerror * != $1078, "modifica di lunghezza sbagliata"
                .else
                jmp main_p2                    ; 1075

                .endif

; giocatore 1: tabella di salto per fotogramma sprite (byte bassi)
p1_state_lo     .byte <p1_st_normal,<p1_st_aim_mid,<p1_st_aim_up,<p1_st_aim_down,<p1_st_empty,<p1_st_loading,<p1_st_dying,<p1_st_dead ; 1078  P....p.0
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 1080  ........

; giocatore 1: tabella di salto (byte alti)
p1_state_hi     .byte >p1_st_normal,>p1_st_aim_mid,>p1_st_aim_up,>p1_st_aim_down,>p1_st_empty,>p1_st_loading,>p1_st_dying,>p1_st_dead ; 1088  qqqqpqwx

; esegue lo stato del giocatore 2 (fotogramma sprite - $34)
main_p2         lda P2_STATE                   ; 1090
                sec                            ; 1093
                sbc #$34                       ; 1094
                tax                            ; 1096
                lda p2_state_lo,x              ; 1097
                sta $08                        ; 109A
                lda p2_state_hi,x              ; 109C
                sta $09                        ; 109F
                jsr jump_state                 ; 10A1
                nop                            ; 10A4
                jmp frame_update               ; 10A5

                .fill 4, $ea                   ; 10A8  nop di riempimento

jump_state      jmp ($0008)                    ; 10AC

                .byte $ea,$00,$00,$00,$00      ; 10AF  .....

; giocatore 2: tabella di salto per fotogramma sprite (byte bassi)
p2_state_lo     .byte <p2_st_normal,<p2_st_aim_mid,<p2_st_aim_up,<p2_st_aim_down,<p2_st_empty,<p2_st_loading,<p2_st_dying,<p2_st_dead ; 10B4  .....0..
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 10BC  ........

; giocatore 2: tabella di salto (byte alti)
p2_state_hi     .byte >p2_st_normal,>p2_st_aim_mid,>p2_st_aim_up,>p2_st_aim_down,>p2_st_empty,>p2_st_loading,>p2_st_dying,>p2_st_dead ; 10C4  qrrrpqwx
                .byte $00,$00,$00,$00          ; 10CC  ....

; G1 stato $2c, pistola scarica: si muove; ogni pressione del fuoco carica un colpo
p1_st_empty     jsr p1_move                    ; 10D0
                lda CIA1_PRB                   ; 10D3
                and #$10                       ; 10D6
                beq l_10db                     ; 10D8
                rts                            ; 10DA

l_10db          inc P1_STATE                   ; 10DB
                nop                            ; 10DE
                nop                            ; 10DF
                inc AMMO1_DIGIT                ; 10E0
                lda AMMO1_DIGIT                ; 10E3
                sec                            ; 10E6
                sbc #$30                       ; 10E7
                tax                            ; 10E9
                lda #$ec                       ; 10EA
                sta $53c2,x                    ; 10EC
                rts                            ; 10EF


; G2 stato $38, pistola scarica
p2_st_empty     jsr p2_move                    ; 10F0
                .if NEWVER
                jsr joy2_read
                .cerror * != $10f6, "modifica di lunghezza sbagliata"
                .else
                lda CIA1_PRA                   ; 10F3
                .endif
                and #$10                       ; 10F6
                beq l_10fb                     ; 10F8
                rts                            ; 10FA

l_10fb          inc P2_STATE                   ; 10FB
                nop                            ; 10FE
                nop                            ; 10FF
                inc AMMO2_DIGIT                ; 1100
                lda AMMO2_DIGIT                ; 1103
                sec                            ; 1106
                sbc #$30                       ; 1107
                tax                            ; 1109
                lda #$ec                       ; 110A
                sta $53e0,x                    ; 110C
                rts                            ; 110F


; G1 stato $2d: attende il rilascio del fuoco; con 6 colpi torna allo stato $28
p1_st_loading   jsr p1_move                    ; 1110
                lda CIA1_PRB                   ; 1113
                and #$10                       ; 1116
                bne l_111b                     ; 1118
                rts                            ; 111A

l_111b          dec P1_STATE                   ; 111B
                nop                            ; 111E
                nop                            ; 111F
                lda AMMO1_DIGIT                ; 1120
                cmp #$36                       ; 1123
                beq l_1128                     ; 1125
                rts                            ; 1127

l_1128          lda #$28                       ; 1128
                sta P1_STATE                   ; 112A
                nop                            ; 112D
                nop                            ; 112E
                rts                            ; 112F


; G2 stato $39: attende il rilascio del fuoco
p2_st_loading   jsr p2_move                    ; 1130
                .if NEWVER
                jsr joy2_read
                .cerror * != $1136, "modifica di lunghezza sbagliata"
                .else
                lda CIA1_PRA                   ; 1133
                .endif
                and #$10                       ; 1136
                bne l_113b                     ; 1138
                rts                            ; 113A

l_113b          dec P2_STATE                   ; 113B
                nop                            ; 113E
                nop                            ; 113F
                lda AMMO2_DIGIT                ; 1140
                cmp #$36                       ; 1143
                beq l_1148                     ; 1145
                rts                            ; 1147

l_1148          lda #$34                       ; 1148
                sta P2_STATE                   ; 114A
                nop                            ; 114D
                nop                            ; 114E
                rts                            ; 114F


; G1 stato $28, pistola carica: si muove; premendo il fuoco passa alla mira
p1_st_normal    jsr p1_move                    ; 1150
                lda CIA1_PRB                   ; 1153
                and #$10                       ; 1156
                beq l_115b                     ; 1158
                rts                            ; 115A

l_115b          nop                            ; 115B
                nop                            ; 115C
                jmp p1_aim                     ; 115D


; G2 stato $34, pistola carica
p2_st_normal    jsr p2_move                    ; 1160
                .if NEWVER
                jsr joy2_read
                .cerror * != $1166, "modifica di lunghezza sbagliata"
                .else
                lda CIA1_PRA                   ; 1163
                .endif
                and #$10                       ; 1166
                beq l_116b                     ; 1168
                rts                            ; 116A

l_116b          nop                            ; 116B
                nop                            ; 116C
                jmp p2_aim                     ; 116D


; G1 in mira: con proiettile in volo si muove soltanto; col fuoco premuto aggiorna la mira; al rilascio ritorna al chiamante, che spara
p1_aim_check    lda VIC_SPR_ENA                ; 1170
                and #$40                       ; 1173
                beq l_117d                     ; 1175
                nop                            ; 1177
                pla                            ; 1178
                pla                            ; 1179
                jmp p1_move                    ; 117A

l_117d          .fill 3, $ea                   ; 117D  nop x3
                lda CIA1_PRB                   ; 1180
                and #$10                       ; 1183
                bne l_118f                     ; 1185
                pla                            ; 1187
                pla                            ; 1188
                jsr p1_aim                     ; 1189
                .fill 3, $ea                   ; 118C  nop x3
l_118f          rts                            ; 118F


; G1 stato $29: mira dritta
p1_st_aim_mid   jsr p1_aim_check               ; 1190
                ldx #$00                       ; 1193
                jmp p1_shoot                   ; 1195


; G1 stato $2a: mira in alto
p1_st_aim_up    jsr p1_aim_check               ; 1198
                ldx #$04                       ; 119B
                jmp p1_shoot                   ; 119D


; G1 stato $2b: mira in basso
p1_st_aim_down  jsr p1_aim_check               ; 11A0
                ldx #$08                       ; 11A3
                jmp p1_shoot                   ; 11A5

                .fill 8, $ea                   ; 11A8  nop di riempimento

; G1 spara: X = 0/4/8 (dritto/alto/basso) indice in p1_shot_tab; attiva lo sprite 6 e il rumore
p1_shoot        lda #$00                       ; 11B0
                sta SID_V3_FREQ_LO             ; 11B2
                lda #$08                       ; 11B5
                sta SID_V3_FREQ_HI             ; 11B7
                lda #$81                       ; 11BA
                sta SID_V3_CTRL                ; 11BC
                nop                            ; 11BF
                lda VIC_SPR0_X                 ; 11C0
                clc                            ; 11C3
                adc p1_shot_tab,x              ; 11C4
                sta VIC_SPR6_X                 ; 11C7
                inx                            ; 11CA
                lda VIC_SPR0_Y                 ; 11CB
                clc                            ; 11CE
                adc p1_shot_tab,x              ; 11CF
                sta VIC_SPR6_Y                 ; 11D2
                .fill 3, $ea                   ; 11D5  nop x3
                lda VIC_SPR_XMSB               ; 11D8
                and #$bf                       ; 11DB
                sta VIC_SPR_XMSB               ; 11DD
                lda #$01                       ; 11E0
                sta b1_x_timer                 ; 11E2
                sta b1_y_timer                 ; 11E4
                inx                            ; 11E6
                lda p1_shot_tab,x              ; 11E7
                sta b1_dy                      ; 11EA
                lda #$20                       ; 11EC
                sta shot_snd_timer             ; 11EE
                lda VIC_SPR_ENA                ; 11F0
                ora #$40                       ; 11F3
                sta VIC_SPR_ENA                ; 11F5
                .fill 5, $ea                   ; 11F8  nop x5
                jmp p1_ammo_dec                ; 11FD


; G1, 4 byte per mira: scostamento X e Y del proiettile, passo verticale, inutilizzato
p1_shot_tab     .byte $19,$0c,$00,$00,$18,$02,$ff,$00 ; 1200  yl..xb..
                .byte $18,$13,$01,$00,$00,$00,$00,$00 ; 1208  xsa.....

; G1: toglie un colpo dal contatore e dalla fila di proiettili a schermo
p1_ammo_dec     dec AMMO1_DIGIT                ; 1210
                lda AMMO1_DIGIT                ; 1213
                sec                            ; 1216
                sbc #$30                       ; 1217
                tax                            ; 1219
                lda #$20                       ; 121A
                sta $53c3,x                    ; 121C
                rts                            ; 121F

                .fill 32, $ea                  ; 1220  nop di riempimento

; G2 in mira (come p1_aim_check)
p2_aim_check    lda VIC_SPR_ENA                ; 1240
                and #$80                       ; 1243
                beq l_124d                     ; 1245
                nop                            ; 1247
                pla                            ; 1248
                pla                            ; 1249
                jmp p2_move                    ; 124A

l_124d          .fill 3, $ea                   ; 124D  nop x3
                .if NEWVER
                jsr joy2_read
                .cerror * != $1253, "modifica di lunghezza sbagliata"
                .else
                lda CIA1_PRA                   ; 1250
                .endif
                and #$10                       ; 1253
                bne l_125f                     ; 1255
                pla                            ; 1257
                pla                            ; 1258
                jsr p2_aim                     ; 1259
                .fill 3, $ea                   ; 125C  nop x3
l_125f          rts                            ; 125F


; G2 stato $35: mira dritta
p2_st_aim_mid   jsr p2_aim_check               ; 1260
                ldx #$00                       ; 1263
                jmp p2_shoot                   ; 1265


; G2 stato $36: mira in alto
p2_st_aim_up    jsr p2_aim_check               ; 1268
                ldx #$04                       ; 126B
                jmp p2_shoot                   ; 126D


; G2 stato $37: mira in basso
p2_st_aim_down  jsr p2_aim_check               ; 1270
                ldx #$08                       ; 1273
                jmp p2_shoot                   ; 1275

                .fill 8, $ea                   ; 1278  nop di riempimento

; G2 spara: attiva lo sprite 7 e il rumore
p2_shoot        lda #$00                       ; 1280
                sta SID_V3_FREQ_LO             ; 1282
                lda #$10                       ; 1285
                sta SID_V3_FREQ_HI             ; 1287
                lda #$81                       ; 128A
                sta SID_V3_CTRL                ; 128C
                nop                            ; 128F
                lda VIC_SPR2_X                 ; 1290
                sec                            ; 1293
                sbc p2_shot_tab,x              ; 1294
                sta VIC_SPR7_X                 ; 1297
                inx                            ; 129A
                lda VIC_SPR2_Y                 ; 129B
                clc                            ; 129E
                adc p2_shot_tab,x              ; 129F
                sta VIC_SPR7_Y                 ; 12A2
                .fill 3, $ea                   ; 12A5  nop x3
                lda VIC_SPR_XMSB               ; 12A8
                ora #$80                       ; 12AB
                sta VIC_SPR_XMSB               ; 12AD
                lda #$01                       ; 12B0
                sta b2_x_timer                 ; 12B2
                sta b2_y_timer                 ; 12B4
                inx                            ; 12B6
                lda p2_shot_tab,x              ; 12B7
                sta b2_dy                      ; 12BA
                lda #$20                       ; 12BC
                sta shot_snd_timer             ; 12BE
                lda VIC_SPR_ENA                ; 12C0
                ora #$80                       ; 12C3
                sta VIC_SPR_ENA                ; 12C5
                .fill 5, $ea                   ; 12C8  nop x5
                jmp p2_ammo_dec                ; 12CD


; G2, 4 byte per mira: scostamento X e Y del proiettile, passo verticale, inutilizzato
p2_shot_tab     .byte $04,$0c,$00,$00,$03,$02,$ff,$00 ; 12D0  dl..cb..
                .byte $03,$13,$01,$00,$00,$00,$00,$00 ; 12D8  csa.....

; G2: toglie un colpo dal contatore e dalla fila a schermo
p2_ammo_dec     dec AMMO2_DIGIT                ; 12E0
                lda AMMO2_DIGIT                ; 12E3
                sec                            ; 12E6
                sbc #$30                       ; 12E7
                tax                            ; 12E9
                lda #$20                       ; 12EA
                sta $53e1,x                    ; 12EC
                rts                            ; 12EF

                .fill 16, $ea                  ; 12F0  nop di riempimento

; parte comune del ciclo: spegne il rumore dello sparo, muove proiettili e carro
frame_update    dec shot_snd_timer             ; 1300
                bne b1_update                  ; 1302
                lda #$80                       ; 1304
                sta SID_V3_CTRL                ; 1306
                .fill 7, $ea                   ; 1309  nop x7

; proiettile del giocatore 1 (sprite 6): avanza verso destra
b1_update       lda VIC_SPR_ENA                ; 1310
                and #$40                       ; 1313
                bne l_131a                     ; 1315
                jmp b2_update                  ; 1317

l_131a          dec b1_x_timer                 ; 131A
                bne l_1350                     ; 131C
                lda #$02                       ; 131E
                sta b1_x_timer                 ; 1320
                lda VIC_SPR6_X                 ; 1322
                cmp #$58                       ; 1325
                bne l_1333                     ; 1327
                lda VIC_SPR_XMSB               ; 1329
                and #$40                       ; 132C
                beq l_1333                     ; 132E
                jmp b1_out                     ; 1330

l_1333          .fill 5, $ea                   ; 1333  nop x5
                jsr b1_collide                 ; 1338
                inc VIC_SPR6_X                 ; 133B
                bne l_1348                     ; 133E
                lda VIC_SPR_XMSB               ; 1340
                ora #$40                       ; 1343
                sta VIC_SPR_XMSB               ; 1345
l_1348          .fill 8, $ea                   ; 1348  nop x8
l_1350          dec b1_y_timer                 ; 1350
                bne l_137d                     ; 1352
                lda #$08                       ; 1354
                sta b1_y_timer                 ; 1356
                .fill 4, $ea                   ; 1358  nop x4
                lda VIC_SPR6_Y                 ; 135C
                nop                            ; 135F
                cmp #$30                       ; 1360
                beq l_136b                     ; 1362
                cmp #$ee                       ; 1364
                beq l_136b                     ; 1366
                jmp l_1370                     ; 1368

l_136b          nop                            ; 136B
                nop                            ; 136C
                jmp b1_out                     ; 136D

l_1370          clc                            ; 1370
                adc b1_dy                      ; 1371
                sta VIC_SPR6_Y                 ; 1373
                .fill 7, $ea                   ; 1376  nop x7
l_137d          jmp b2_update                  ; 137D


; proiettile 1 uscito dal campo
b1_out          jsr b1_off                     ; 1380
                bne b2_update                  ; 1383

; spegne il proiettile 1; se il giocatore 1 e' vivo ne ripristina lo stato
b1_off          lda P1_STATE                   ; 1385
                cmp #$2e                       ; 1388
                bmi l_138f                     ; 138A
                jmp b1_disable                 ; 138C

l_138f          jmp p1_restore_state           ; 138F

                .fill 30, $ea                  ; 1392  nop di riempimento

; proiettile del giocatore 2 (sprite 7): avanza verso sinistra
b2_update       lda VIC_SPR_ENA                ; 13B0
                and #$80                       ; 13B3
                bne l_13ba                     ; 13B5
                jmp wagon_update               ; 13B7

l_13ba          dec b2_x_timer                 ; 13BA
                bne l_13f0                     ; 13BC
                lda #$02                       ; 13BE
                sta b2_x_timer                 ; 13C0
                lda VIC_SPR7_X                 ; 13C2
                cmp #$14                       ; 13C5
                bne l_13d3                     ; 13C7
                lda VIC_SPR_XMSB               ; 13C9
                and #$80                       ; 13CC
                bne l_13d3                     ; 13CE
                jmp b2_out                     ; 13D0

l_13d3          jsr b2_collide                 ; 13D3
                dec VIC_SPR7_X                 ; 13D6
                lda VIC_SPR7_X                 ; 13D9
                cmp #$ff                       ; 13DC
                bne l_13e8                     ; 13DE
                lda VIC_SPR_XMSB               ; 13E0
                and #$7f                       ; 13E3
                sta VIC_SPR_XMSB               ; 13E5
l_13e8          .fill 8, $ea                   ; 13E8  nop x8
l_13f0          dec b2_y_timer                 ; 13F0
                bne l_141d                     ; 13F2
                lda #$08                       ; 13F4
                sta b2_y_timer                 ; 13F6
                .fill 4, $ea                   ; 13F8  nop x4
                lda VIC_SPR7_Y                 ; 13FC
                nop                            ; 13FF
                cmp #$30                       ; 1400
                beq l_140b                     ; 1402
                cmp #$ee                       ; 1404
                beq l_140b                     ; 1406
                jmp l_1410                     ; 1408

l_140b          nop                            ; 140B
                nop                            ; 140C
                jmp b2_out                     ; 140D

l_1410          clc                            ; 1410
                adc b2_dy                      ; 1411
                sta VIC_SPR7_Y                 ; 1413
                .fill 7, $ea                   ; 1416  nop x7
l_141d          jmp wagon_update               ; 141D


; proiettile 2 uscito dal campo
b2_out          jsr b2_off                     ; 1420
                bne wagon_update               ; 1423

; spegne il proiettile 2; se il giocatore 2 e' vivo ne ripristina lo stato
b2_off          lda P2_STATE                   ; 1425
                cmp #$3a                       ; 1428
                bmi l_142f                     ; 142A
                jmp b2_disable                 ; 142C

l_142f          jmp p2_restore_state           ; 142F

                .fill 14, $ea                  ; 1432  nop di riempimento

; carro (sprite 4 e 5): sale lungo il centro del campo, con animazione delle ruote
wagon_update    lda VIC_SPR4_Y                 ; 1440
                beq wagon_random               ; 1443
                dec wagon_move_timer           ; 1445
                bne l_1458                     ; 1447
                lda #$14                       ; 1449
                sta wagon_move_timer           ; 144B
                .fill 3, $ea                   ; 144D  nop x3
                dec VIC_SPR4_Y                 ; 1450
                dec VIC_SPR5_Y                 ; 1453
                nop                            ; 1456
                nop                            ; 1457
l_1458          dec wagon_anim_timer           ; 1458
                bne l_1475                     ; 145A
                lda #$40                       ; 145C
                sta wagon_anim_timer           ; 145E
                inc WAGON_FRAME_L              ; 1460
                lda WAGON_FRAME_L              ; 1463
                and #$fb                       ; 1466
                sta WAGON_FRAME_L              ; 1468
                ora #$04                       ; 146B
                sta WAGON_FRAME_R              ; 146D
                .fill 5, $ea                   ; 1470  nop x5
l_1475          jmp l_14a0                     ; 1475


; carro fermo: parte in un momento casuale
wagon_random    lda SID_OSC3                   ; 1478
                bmi l_14a0                     ; 147B
                nop                            ; 147D
                cmp #$08                       ; 147E
                bpl l_14a0                     ; 1480
                lda SID_OSC3                   ; 1482
                bpl l_14a0                     ; 1485
                cmp #$f0                       ; 1487
                bmi l_14a0                     ; 1489
                .fill 5, $ea                   ; 148B  nop x5
                dec VIC_SPR4_Y                 ; 1490
                dec VIC_SPR5_Y                 ; 1493
                .fill 10, $ea                  ; 1496  nop x10
l_14a0          .fill 5, $ea                   ; 14A0  nop x5
                jmp scroll_update              ; 14A5


; collisioni del proiettile 1: cactus, carro, giocatore 2
b1_collide      jsr bullets_vs_cactus          ; 14A8
                jmp b1_vs_wagon                ; 14AB

                .byte $ea,$ea                  ; 14AE  ..

; collisioni del proiettile 2: cactus, carro, giocatore 1
b2_collide      jsr bullets_vs_cactus          ; 14B0
                jmp b2_vs_wagon                ; 14B3

                .fill 18, $ea                  ; 14B6  nop di riempimento

; legge la collisione sprite-sfondo: un proiettile che tocca un cactus si spegne e lo danneggia
bullets_vs_cactus lda VIC_BG_COLL                ; 14C8
                sta $09                        ; 14CB
                nop                            ; 14CD
                lda $09                        ; 14CE
                and #$40                       ; 14D0
                beq l_14da                     ; 14D2
                jsr b1_off                     ; 14D4
                jsr b1_find_cactus             ; 14D7
l_14da          nop                            ; 14DA
                lda $09                        ; 14DB
                and #$80                       ; 14DD
                beq l_14e7                     ; 14DF
                jsr b2_off                     ; 14E1
                jsr b2_find_cactus             ; 14E4
l_14e7          rts                            ; 14E7

                .fill 12, $ea                  ; 14E8  nop di riempimento

; trova il cactus (0-5) colpito dal proiettile 1 in base alla posizione
b1_find_cactus  lda VIC_SPR_XMSB               ; 14F4
                and #$40                       ; 14F7
                beq l_1501                     ; 14F9
l_14fb          lda #$01                       ; 14FB
                sta cactus_idx                 ; 14FD
                bne l_1510                     ; 14FF
l_1501          lda VIC_SPR6_X                 ; 1501
                cmp #$40                       ; 1504
                bmi l_14fb                     ; 1506
                .fill 4, $ea                   ; 1508  nop x4
                lda #$00                       ; 150C
                sta cactus_idx                 ; 150E
l_1510          lda VIC_SPR6_Y                 ; 1510
                bmi l_1520                     ; 1513
                cmp #$78                       ; 1515
                bpl l_1528                     ; 1517
                nop                            ; 1519
                nop                            ; 151A
                lda #$00                       ; 151B
l_151d          jmp l_1530                     ; 151D

l_1520          cmp #$b4                       ; 1520
                bmi l_1528                     ; 1522
                lda #$04                       ; 1524
                bne l_151d                     ; 1526
l_1528          .fill 6, $ea                   ; 1528  nop x6
                lda #$02                       ; 152E
l_1530          jmp cactus_damage              ; 1530

                .fill 5, $ea                   ; 1533  nop di riempimento

; toglie un punto al cactus: cambia colore, e a zero viene cancellato
cactus_damage   nop                            ; 1538
                nop                            ; 1539
                nop                            ; 153A
                clc                            ; 153B
                adc cactus_idx                 ; 153C
                sta cactus_idx                 ; 153E
                ldx cactus_idx                 ; 1540
                lda cactus_pos_lo,x            ; 1542
                sta cactus_ptr                 ; 1545
                lda cactus_pos_hi,x            ; 1547
                sta cactus_ptr+1               ; 154A
                dec cactus_hp,x                ; 154C
                bmi cactus_erase               ; 154E
                lda #$88                       ; 1550
                clc                            ; 1552
                adc cactus_ptr+1               ; 1553
                sta cactus_ptr+1               ; 1555
                nop                            ; 1557
                lda cactus_hp,x                ; 1558
                lsr a                          ; 155A
                tax                            ; 155B
                lda cactus_colors,x            ; 155C
                nop                            ; 155F
                ldx #$06                       ; 1560
l_1562          ldy #$05                       ; 1562
l_1564          sta (cactus_ptr),y             ; 1564
                dey                            ; 1566
                bpl l_1564                     ; 1567
                nop                            ; 1569
                nop                            ; 156A
                pha                            ; 156B
                lda #$28                       ; 156C
                clc                            ; 156E
                adc cactus_ptr                 ; 156F
                sta cactus_ptr                 ; 1571
                lda #$00                       ; 1573
                adc cactus_ptr+1               ; 1575
                sta cactus_ptr+1               ; 1577
                pla                            ; 1579
                dex                            ; 157A
                bpl l_1562                     ; 157B
                nop                            ; 157D
                nop                            ; 157E
                rts                            ; 157F


; colore del cactus secondo i punti rimasti
cactus_colors   .byte $09,$0f,$0d,$ea          ; 1580  iom.

; cancella dallo schermo il cactus distrutto
cactus_erase    ldx #$06                       ; 1584
l_1586          ldy #$05                       ; 1586
l_1588          lda (cactus_ptr),y             ; 1588
                bmi l_1598                     ; 158A
                .fill 4, $ea                   ; 158C  nop x4
                and #$0c                       ; 1590
                cmp #$0c                       ; 1592
                beq l_159c                     ; 1594
                nop                            ; 1596
                nop                            ; 1597
l_1598          lda #$20                       ; 1598
                sta (cactus_ptr),y             ; 159A
l_159c          nop                            ; 159C
                dey                            ; 159D
                bpl l_1588                     ; 159E
                lda #$28                       ; 15A0
                clc                            ; 15A2
                adc cactus_ptr                 ; 15A3
                sta cactus_ptr                 ; 15A5
                lda #$00                       ; 15A7
                adc cactus_ptr+1               ; 15A9
                sta cactus_ptr+1               ; 15AB
                dex                            ; 15AD
                bpl l_1586                     ; 15AE
                nop                            ; 15B0
                nop                            ; 15B1
                rts                            ; 15B2

                .fill 9, $ea                   ; 15B3  nop di riempimento

; trova il cactus (0-5) colpito dal proiettile 2 in base alla posizione
b2_find_cactus  lda VIC_SPR_XMSB               ; 15BC
                and #$80                       ; 15BF
                beq l_15c9                     ; 15C1
l_15c3          lda #$01                       ; 15C3
                sta cactus_idx                 ; 15C5
                bne l_15d8                     ; 15C7
l_15c9          lda VIC_SPR7_X                 ; 15C9
                cmp #$40                       ; 15CC
                bmi l_15c3                     ; 15CE
                .fill 4, $ea                   ; 15D0  nop x4
                lda #$00                       ; 15D4
                sta cactus_idx                 ; 15D6
l_15d8          lda VIC_SPR7_Y                 ; 15D8
                bmi l_15e8                     ; 15DB
                cmp #$78                       ; 15DD
                bpl l_15f0                     ; 15DF
                nop                            ; 15E1
                nop                            ; 15E2
                lda #$00                       ; 15E3
l_15e5          jmp l_15f8                     ; 15E5

l_15e8          cmp #$b4                       ; 15E8
                bmi l_15f0                     ; 15EA
                lda #$04                       ; 15EC
                bne l_15e5                     ; 15EE
l_15f0          .fill 6, $ea                   ; 15F0  nop x6
                lda #$02                       ; 15F6
l_15f8          jmp cactus_damage              ; 15F8

                .fill 37, $ea                  ; 15FB  nop di riempimento

; il proiettile 1 si ferma contro il carro, che accelera
b1_vs_wagon     lda VIC_SPR6_X                 ; 1620
                cmp #$b7                       ; 1623
                bne l_163d                     ; 1625
                lda VIC_SPR6_Y                 ; 1627
                sec                            ; 162A
                sbc VIC_SPR4_Y                 ; 162B
                bmi l_163d                     ; 162E
                cmp #$26                       ; 1630
                bpl l_163d                     ; 1632
                lda #$80                       ; 1634
                sta wagon_move_timer           ; 1636
                sta wagon_anim_timer           ; 1638
                jsr b1_off                     ; 163A
l_163d          jmp b1_vs_p2                   ; 163D


; il proiettile 2 si ferma contro il carro, che accelera
b2_vs_wagon     lda VIC_SPR7_X                 ; 1640
                cmp #$b7                       ; 1643
                bne l_165d                     ; 1645
                lda VIC_SPR7_Y                 ; 1647
                sec                            ; 164A
                sbc VIC_SPR4_Y                 ; 164B
                bmi l_165d                     ; 164E
                cmp #$26                       ; 1650
                bpl l_165d                     ; 1652
                lda #$80                       ; 1654
                sta wagon_move_timer           ; 1656
                sta wagon_anim_timer           ; 1658
                jsr b2_off                     ; 165A
l_165d          jmp b2_vs_p1                   ; 165D


; proiettile 1 contro giocatore 2: al corpo lo uccide, alle gambe lo ferisce (gambe rosse, velocita' dimezzata)
b1_vs_p2        lda P2_STATE                   ; 1660
                cmp #$3a                       ; 1663
                bpl l_16c0                     ; 1665
                lda VIC_SPR_XMSB               ; 1667
                and #$40                       ; 166A
                beq l_16c0                     ; 166C
                nop                            ; 166E
                nop                            ; 166F
                lda VIC_SPR6_X                 ; 1670
                sec                            ; 1673
                sbc VIC_SPR2_X                 ; 1674
                cmp #$10                       ; 1677
                beq l_1680                     ; 1679
                cmp #$11                       ; 167B
                bne l_16c0                     ; 167D
                nop                            ; 167F
l_1680          lda VIC_SPR6_Y                 ; 1680
                sec                            ; 1683
                sbc VIC_SPR2_Y                 ; 1684
                bmi l_16c0                     ; 1687
                cmp #$14                       ; 1689
                bpl l_16b0                     ; 168B
                .fill 5, $ea                   ; 168D  nop x5
                lda #$00                       ; 1692
                sta p2_dying_timer             ; 1694
                lda VIC_SPR2_X                 ; 1696
                clc                            ; 1699
                adc #$0e                       ; 169A
                sta VIC_SPR2_X                 ; 169C
                nop                            ; 169F
                lda #$3a                       ; 16A0
                sta P2_STATE                   ; 16A2
                jsr b1_off                     ; 16A5
                .fill 5, $ea                   ; 16A8  nop x5
                jmp l_16c0                     ; 16AD

l_16b0          cmp #$27                       ; 16B0
                bpl l_16c0                     ; 16B2
                nop                            ; 16B4
                nop                            ; 16B5
                lda #$0a                       ; 16B6
                sta VIC_SPR3_COL               ; 16B8
                asl p2_delay                   ; 16BB
                jsr b1_off                     ; 16BD
l_16c0          rts                            ; 16C0

                .fill 31, $ea                  ; 16C1  nop di riempimento

; proiettile 2 contro giocatore 1: al corpo lo uccide, alle gambe lo ferisce
b2_vs_p1        lda P1_STATE                   ; 16E0
                cmp #$2e                       ; 16E3
                bpl l_1740                     ; 16E5
                lda VIC_SPR_XMSB               ; 16E7
                and #$80                       ; 16EA
                bne l_1740                     ; 16EC
                nop                            ; 16EE
                nop                            ; 16EF
                lda VIC_SPR7_X                 ; 16F0
                sec                            ; 16F3
                sbc VIC_SPR0_X                 ; 16F4
                cmp #$06                       ; 16F7
                beq l_1700                     ; 16F9
                cmp #$05                       ; 16FB
                bne l_1740                     ; 16FD
                nop                            ; 16FF
l_1700          lda VIC_SPR7_Y                 ; 1700
                sec                            ; 1703
                sbc VIC_SPR0_Y                 ; 1704
                bmi l_1740                     ; 1707
                cmp #$14                       ; 1709
                bpl l_1730                     ; 170B
                .fill 5, $ea                   ; 170D  nop x5
                lda #$00                       ; 1712
                sta p1_dying_timer             ; 1714
                lda VIC_SPR0_X                 ; 1716
                sec                            ; 1719
                sbc #$0e                       ; 171A
                sta VIC_SPR0_X                 ; 171C
                nop                            ; 171F
                lda #$2e                       ; 1720
                sta P1_STATE                   ; 1722
                jsr b2_off                     ; 1725
                .fill 5, $ea                   ; 1728  nop x5
                jmp l_1740                     ; 172D

l_1730          cmp #$27                       ; 1730
                bpl l_1740                     ; 1732
                nop                            ; 1734
                nop                            ; 1735
                lda #$0a                       ; 1736
                sta VIC_SPR1_COL               ; 1738
                asl p1_delay                   ; 173B
                jsr b2_off                     ; 173D
l_1740          rts                            ; 1740

                .fill 31, $ea                  ; 1741  nop di riempimento

; G1 torna allo stato $28, o $2c se ha finito i colpi
p1_restore_state lda AMMO1_DIGIT                ; 1760
                cmp #$30                       ; 1763
                beq l_176b                     ; 1765
                lda #$28                       ; 1767
                bne l_176d                     ; 1769
l_176b          lda #$2c                       ; 176B
l_176d          sta P1_STATE                   ; 176D

b1_disable      lda VIC_SPR_ENA                ; 1770
                and #$bf                       ; 1773
                sta VIC_SPR_ENA                ; 1775
                lda #$ff                       ; 1778
                .fill 5, $ea                   ; 177A  nop x5
                rts                            ; 177F


; G2 torna allo stato $34, o $38 se ha finito i colpi
p2_restore_state lda AMMO2_DIGIT                ; 1780
                cmp #$30                       ; 1783
                beq l_178b                     ; 1785
                lda #$34                       ; 1787
                bne l_178d                     ; 1789
l_178b          lda #$38                       ; 178B
l_178d          sta P2_STATE                   ; 178D

b2_disable      lda VIC_SPR_ENA                ; 1790
                and #$7f                       ; 1793
                sta VIC_SPR_ENA                ; 1795
                lda #$ff                       ; 1798
                .fill 5, $ea                   ; 179A  nop x5
                rts                            ; 179F

                .fill 16, $ea                  ; 17A0  nop di riempimento

; G1 stato $2e, colpito: dopo una pausa cade a terra e il giocatore 2 fa un punto
p1_st_dying     dec p1_dying_timer             ; 17B0
                bne l_17ef                     ; 17B2
                lda VIC_SPR1_X                 ; 17B4
                clc                            ; 17B7
                adc #$08                       ; 17B8
                sta VIC_SPR1_X                 ; 17BA
                .fill 3, $ea                   ; 17BD  nop x3
                lda #$32                       ; 17C0
                sta P1_LEGS                    ; 17C2
                .fill 3, $ea                   ; 17C5  nop x3
                lda VIC_SPR1_Y                 ; 17C8
                sta VIC_SPR0_Y                 ; 17CB
                nop                            ; 17CE
                nop                            ; 17CF
                lda VIC_SPR1_X                 ; 17D0
                sec                            ; 17D3
                sbc #$18                       ; 17D4
                sta VIC_SPR0_X                 ; 17D6
                .fill 3, $ea                   ; 17D9  nop x3
                lda #$06                       ; 17DC
                sta p1_dead_wait_hi            ; 17DE
                lda #$2f                       ; 17E0
                sta P1_STATE                   ; 17E2
                inc score_p2                   ; 17E5
                lda score_p2                   ; 17E7
                clc                            ; 17E9
                adc #$30                       ; 17EA
                sta SCORE2_DIGIT               ; 17EC
l_17ef          rts                            ; 17EF


; G2 stato $3a, colpito: cade a terra e il giocatore 1 fa un punto
p2_st_dying     dec p2_dying_timer             ; 17F0
                bne l_182f                     ; 17F2
                lda VIC_SPR3_X                 ; 17F4
                sec                            ; 17F7
                sbc #$08                       ; 17F8
                sta VIC_SPR3_X                 ; 17FA
                .fill 3, $ea                   ; 17FD  nop x3
                lda #$3e                       ; 1800
                sta P2_LEGS                    ; 1802
                .fill 3, $ea                   ; 1805  nop x3
                lda VIC_SPR3_Y                 ; 1808
                sta VIC_SPR2_Y                 ; 180B
                nop                            ; 180E
                nop                            ; 180F
                lda VIC_SPR3_X                 ; 1810
                clc                            ; 1813
                adc #$18                       ; 1814
                sta VIC_SPR2_X                 ; 1816
                .fill 3, $ea                   ; 1819  nop x3
                lda #$06                       ; 181C
                sta p2_dead_wait_hi            ; 181E
                lda #$3b                       ; 1820
                sta P2_STATE                   ; 1822
                inc score_p1                   ; 1825
                lda score_p1                   ; 1827
                clc                            ; 1829
                adc #$30                       ; 182A
                sta SCORE1_DIGIT               ; 182C
l_182f          rts                            ; 182F


; G1 stato $2f, a terra: PRESS FIRE lampeggia; il fuoco avvia il round successivo
p1_st_dead      lda p1_dead_wait_lo            ; 1830
                bne l_1838                     ; 1832
                lda p1_dead_wait_hi            ; 1834
                beq l_1840                     ; 1836
l_1838          dec p1_dead_wait_lo            ; 1838
                bne l_183e                     ; 183A
                dec p1_dead_wait_hi            ; 183C
l_183e          nop                            ; 183E
                rts                            ; 183F

l_1840          dec p1_blink_timer             ; 1840
                bne l_1890                     ; 1842
                lda #$e0                       ; 1844
                sta p1_blink_timer             ; 1846
                nop                            ; 1848
                nop                            ; 1849
                lda p1_blink                   ; 184A
                eor #$01                       ; 184C
                sta p1_blink                   ; 184E
                .fill 7, $ea                   ; 1850  nop x7
                lda p1_blink                   ; 1857
                beq l_1870                     ; 1859
                .fill 5, $ea                   ; 185B  nop x5
                ldx #$09                       ; 1860
                lda #$20                       ; 1862
l_1864          sta $53c0,x                    ; 1864
                dex                            ; 1867
                bpl l_1864                     ; 1868
                .fill 4, $ea                   ; 186A  nop x4
                bmi l_188c                     ; 186E
l_1870          ldx #$09                       ; 1870
l_1872          lda txt_press_fire,x           ; 1872
                sta $53c0,x                    ; 1875
                dex                            ; 1878
                bpl l_1872                     ; 1879
                .fill 3, $ea                   ; 187B  nop x3
                bmi l_188c                     ; 187E

; scritta PRESS FIRE
txt_press_fire  .byte $50,$12,$05,$13,$13,$20,$06,$09 ; 1880  Press fi
                .byte $12,$05,$00,$00          ; 1888  re..
l_188c          .fill 4, $ea                   ; 188C  nop x4
l_1890          lda CIA1_PRB                   ; 1890
                and #$10                       ; 1893
                beq next_round                 ; 1895
                .fill 4, $ea                   ; 1897  nop x4
                lda #$00                       ; 189B
                sta scroll_hold                ; 189D
                rts                            ; 189F


; fuoco premuto dal giocatore a terra: nuovo round, o nuova partita se qualcuno e' a 9
next_round      pla                            ; 18A0
                pla                            ; 18A1
                nop                            ; 18A2
                nop                            ; 18A3
                lda #$09                       ; 18A4
                cmp score_p1                   ; 18A6
                beq l_18ae                     ; 18A8
                cmp score_p2                   ; 18AA
                bne l_18b1                     ; 18AC
                .if NEWVER
l_18ae
                jmp splash_menu
                .cerror * != $18b1, "modifica di lunghezza sbagliata"
                .else
l_18ae          jmp (CPU_NMI_VEC)              ; 18AE

                .endif
l_18b1          .fill 4, $ea                   ; 18B1  nop x4
                jmp round_init                 ; 18B5

                .fill 8, $ea                   ; 18B8  nop di riempimento

; G2 stato $3b, a terra: PRESS FIRE lampeggia
p2_st_dead      lda p2_dead_wait_lo            ; 18C0
                bne l_18c8                     ; 18C2
                lda p2_dead_wait_hi            ; 18C4
                beq l_18d0                     ; 18C6
l_18c8          dec p2_dead_wait_lo            ; 18C8
                bne l_18ce                     ; 18CA
                dec p2_dead_wait_hi            ; 18CC
l_18ce          nop                            ; 18CE
                rts                            ; 18CF

l_18d0          dec p2_blink_timer             ; 18D0
                bne l_1910                     ; 18D2
                lda #$e0                       ; 18D4
                sta p2_blink_timer             ; 18D6
                nop                            ; 18D8
                nop                            ; 18D9
                lda p2_blink                   ; 18DA
                eor #$01                       ; 18DC
                sta p2_blink                   ; 18DE
                .fill 7, $ea                   ; 18E0  nop x7
                lda p2_blink                   ; 18E7
                beq l_1900                     ; 18E9
                .fill 5, $ea                   ; 18EB  nop x5
                ldx #$09                       ; 18F0
                lda #$20                       ; 18F2
l_18f4          sta $53de,x                    ; 18F4
                dex                            ; 18F7
                bpl l_18f4                     ; 18F8
                .fill 4, $ea                   ; 18FA  nop x4
                bmi l_1910                     ; 18FE
l_1900          ldx #$09                       ; 1900
l_1902          lda txt_press_fire,x           ; 1902
                sta $53de,x                    ; 1905
                dex                            ; 1908
                bpl l_1902                     ; 1909
                .fill 5, $ea                   ; 190B  nop x5
                .if NEWVER
l_1910
                jsr joy2_read
                .cerror * != $1913, "modifica di lunghezza sbagliata"
                .else
l_1910          lda CIA1_PRA                   ; 1910
                .endif
                and #$10                       ; 1913
                beq l_191d                     ; 1915
                lda #$00                       ; 1917
                sta scroll_hold                ; 1919
                nop                            ; 191B
                rts                            ; 191C

l_191d          jmp next_round                 ; 191D

                .fill 16, $ea                  ; 1920  nop di riempimento

; a partita finita (un punteggio a 9) fa scorrere il testo sulla riga in basso
scroll_update   lda scroll_hold                ; 1930
                bne l_198d                     ; 1932
                lda #$09                       ; 1934
                cmp score_p1                   ; 1936
                beq l_1943                     ; 1938
                cmp score_p2                   ; 193A
                beq l_1943                     ; 193C
                nop                            ; 193E
                nop                            ; 193F
                jmp l_198d                     ; 1940

l_1943          nop                            ; 1943
                dec scroll_timer               ; 1944
                bne l_198d                     ; 1946
                lda #$50                       ; 1948
                sta scroll_timer               ; 194A
                .fill 4, $ea                   ; 194C  nop x4
                ldx #$00                       ; 1950
l_1952          lda $53cc,x                    ; 1952
                sta $53cb,x                    ; 1955
                inx                            ; 1958
                cpx #$11                       ; 1959
                bne l_1952                     ; 195B
                .fill 3, $ea                   ; 195D  nop x3
                inc scroll_pos                 ; 1960
                lda scroll_pos                 ; 1962
                and #$7f                       ; 1964
                cmp #$77                       ; 1966
                bne l_1972                     ; 1968
                lda score_p1                   ; 196A
                clc                            ; 196C
                adc #$30                       ; 196D
                nop                            ; 196F
                bne l_1984                     ; 1970
l_1972          cmp #$7a                       ; 1972
                bne l_1980                     ; 1974
                lda score_p2                   ; 1976
                clc                            ; 1978
                adc #$30                       ; 1979
                .fill 3, $ea                   ; 197B  nop x3
                bne l_1984                     ; 197E
l_1980          tax                            ; 1980
                lda scroll_text,x              ; 1981
l_1984          sta $53dc                      ; 1984
                .fill 6, $ea                   ; 1987  nop x6
l_198d          jmp loop_delay                 ; 198D


; testo scorrevole del titolo, in codici schermo
scroll_text     .byte $20,$20,$20,$20,$20,$43,$26,$4c ; 1990       C&L
                .byte $20,$10,$12,$05,$13,$05,$0e,$14 ; 1998   present
                .byte $13,$3a,$20,$54,$48,$45,$20,$44 ; 19A0  s: THE D
                .byte $55,$45,$4c,$20,$20,$17,$12,$09 ; 19A8  UEL  wri
                .byte $14,$14,$05,$0e,$20,$02,$19,$20 ; 19B0  tten by 
                .byte $43,$01,$12,$0c,$0f,$20,$26,$20 ; 19B8  Carlo & 
                .byte $4c,$0f,$12,$05,$0e,$1a,$0f,$20 ; 19C0  Lorenzo 
                .byte $20,$42,$01,$12,$01,$1a,$1a,$05 ; 19C8   Barazze
                .byte $14,$14,$01,$2e,$20,$20,$20,$20 ; 19D0  tta.    
                .byte $20,$20,$20,$20,$20,$20,$20,$20 ; 19D8          
                .byte $4d,$01,$04,$05,$20,$09,$0e,$20 ; 19E0  Made in 
                .byte $49,$14,$01,$0c,$19,$20,$20,$31 ; 19E8  Italy  1
                .byte $39,$38,$35,$2e,$20,$20,$20,$20 ; 19F0  985.    
                .byte $20,$20,$20,$20,$20,$20,$20,$20 ; 19F8          
                .byte $20,$20,$20,$20,$20,$20,$20,$20 ; 1A00          
                .byte $14,$0f,$20,$20,$20,$20,$20,$20 ; 1A08  to      

; stampa i crediti con CHROUT. Mai richiamata dal gioco (si lancia da BASIC con SYS 6672)
print_credits   ldx #$00                       ; 1A10
l_1a12          lda credits_text,x             ; 1A12
                jsr KERNAL_CHROUT              ; 1A15
                inx                            ; 1A18
                cpx #$65                       ; 1A19
                bne l_1a12                     ; 1A1B
                nop                            ; 1A1D
                nop                            ; 1A1E
                rts                            ; 1A1F


; testo dei crediti in PETSCII, $65 caratteri
credits_text    .byte $8d,$54,$48,$45,$20,$44,$55,$45 ; 1A20  .THE DUE
                .byte $4c,$8d,$57,$52,$49,$54,$54,$45 ; 1A28  L.WRITTE
                .byte $4e,$20,$42,$59,$8d,$43,$41,$52 ; 1A30  N BY.CAR
                .byte $4c,$4f,$20,$26,$20,$4c,$4f,$52 ; 1A38  LO & LOR
                .byte $45,$4e,$5a,$4f,$20,$20,$42,$41 ; 1A40  ENZO  BA
                .byte $52,$41,$5a,$5a,$45,$54,$54,$41 ; 1A48  RAZZETTA
                .byte $8d,$56,$49,$41,$20,$20,$53,$2e ; 1A50  .VIA  S.
                .byte $20,$43,$45,$43,$49,$4c,$49,$41 ; 1A58   CECILIA
                .byte $20,$20,$34,$8d,$32,$30,$30,$36 ; 1A60    4.2006
                .byte $31,$20,$20,$43,$41,$52,$55,$47 ; 1A68  1  CARUG
                .byte $41,$54,$45,$20,$20,$28,$4d,$49 ; 1A70  ATE  (MI
                .byte $29,$8d,$49,$54,$41,$4c,$59,$8d ; 1A78  ).ITALY.
                .byte $31,$39,$38,$35,$8d      ; 1A80  1985.
                .if NEWVER
free_area
                .include "newcode.asm"
                .cerror * > $1f40, "codice nuovo troppo lungo"
                .fill $1f40 - *, 0
                .cerror * != $1f40, "modifica di lunghezza sbagliata"
                .else

; spazio libero (zeri) nell'originale
free_area       .fill 1211, $00                ; 1A85  zeri
                .endif

; ingresso da BASIC: SYS 8000. Installa una finta cartuccia a $8000 e fa un reset
start           sei                            ; 1F40
                lda #$ef                       ; 1F41
                sta $00                        ; 1F43
                lda #$e7                       ; 1F45
                sta $01                        ; 1F47
                ldx #$08                       ; 1F49
l_1f4b          lda cart_header,x              ; 1F4B
                sta $8000,x                    ; 1F4E
                dex                            ; 1F51
                bpl l_1f4b                     ; 1F52
                jmp ($fffc)                    ; 1F54


; copiato a $8000: vettori reset/NMI + firma CBM80
cart_header     .byte <cold_start,>cold_start,<cold_start,>cold_start,$c3,$c2,$cd,$38 ; 1F57  .......8
                .byte $30                      ; 1F5F  0

; dopo il reset: imposta vettori, CIA, banco VIC e copia la grafica a $4000
cold_start      ldx #$05                       ; 1F60
l_1f62          lda vectors,x                  ; 1F62
                sta IRQ_VEC,x                  ; 1F65
                dex                            ; 1F68
                bpl l_1f62                     ; 1F69
                bmi l_1f73                     ; 1F6B

; vettori copiati in $0314: IRQ, BRK, NMI
vectors         .byte <irq_music,>irq_music,$e2,$fc,$e2,$fc ; 1F6D  .h....
l_1f73          lda #$00                       ; 1F73
                sta VIC_CTRL1                  ; 1F75
                sta VIC_IRQ_ENA                ; 1F78
                sta SID_V1_CTRL                ; 1F7B
                sta SID_V2_CTRL                ; 1F7E
                sta SID_V3_CTRL                ; 1F81
                sta CIA1_DDRB                  ; 1F84
                lda #$7f                       ; 1F87
                sta SID_VOLUME                 ; 1F89
                sta CIA1_ICR                   ; 1F8C
                sta CIA2_ICR                   ; 1F8F
                lda #$ff                       ; 1F92
                sta CIA1_PRA                   ; 1F94
                sta CIA1_PRB                   ; 1F97
                sta CIA1_DDRA                  ; 1F9A
                .fill 3, $ea                   ; 1F9D  nop x3
                lda #$10                       ; 1FA0
                sta CIA1_CRA                   ; 1FA2
                lda #$00                       ; 1FA5
                sta CIA1_TA_LO                 ; 1FA7
                lda #$3f                       ; 1FAA
                sta CIA1_TA_HI                 ; 1FAC
                lda #$01                       ; 1FAF
                sta CIA1_CRA                   ; 1FB1
                lda #$81                       ; 1FB4
                sta CIA1_ICR                   ; 1FB6
                lda #$3f                       ; 1FB9
                sta CIA2_DDRA                  ; 1FBB
                lda #$96                       ; 1FBE
                sta CIA2_PRA                   ; 1FC0
                .if NEWVER
                jsr splash_install
                .fill 10, $ea
                .cerror * != $1fd0, "modifica di lunghezza sbagliata"
                .else
                .fill 13, $ea                  ; 1FC3  nop x13
                .endif
                lda #$00                       ; 1FD0
                sta $10                        ; 1FD2
                sta $12                        ; 1FD4
                lda #$20                       ; 1FD6
                sta $11                        ; 1FD8
                lda #$40                       ; 1FDA
                sta $13                        ; 1FDC
                nop                            ; 1FDE
                nop                            ; 1FDF
l_1fe0          ldy #$00                       ; 1FE0
l_1fe2          lda ($10),y                    ; 1FE2
                sta ($12),y                    ; 1FE4
                dey                            ; 1FE6
                bne l_1fe2                     ; 1FE7
                inc $11                        ; 1FE9
                inc $13                        ; 1FEB
                lda $13                        ; 1FED
                cmp #$50                       ; 1FEF
                bne l_1fe0                     ; 1FF1
                .if NEWVER
                lda #<splash_menu
                .cerror * != $1ff5, "modifica di lunghezza sbagliata"
                .else
                lda #<game_init                ; 1FF3
                .endif
                sta NMI_VEC                    ; 1FF5
                .if NEWVER
                lda #>splash_menu
                .cerror * != $1ffa, "modifica di lunghezza sbagliata"
                .else
                lda #>game_init                ; 1FF8
                .endif
                sta $0319                      ; 1FFA
                .if NEWVER
                jmp splash_menu
                .cerror * != $2000, "modifica di lunghezza sbagliata"
                .else
                jmp (CPU_NMI_VEC)              ; 1FFD

                .endif

; 4096 byte di grafica (caratteri e sprite) copiati a $4000-$4FFF, banco VIC 1
gfx_data        .byte $3c,$66,$6e,$6e,$60,$62,$3c,$00 ; 2000  <.....<.
                .byte $00,$00,$3c,$06,$3e,$66,$3e,$00 ; 2008  ..<f>.>.
                .byte $00,$60,$60,$7c,$66,$66,$7c,$00 ; 2010  ........
                .byte $00,$00,$3c,$60,$60,$60,$3c,$00 ; 2018  ..<...<.
                .byte $00,$06,$06,$3e,$66,$66,$3e,$00 ; 2020  .ff>..>.
                .byte $00,$00,$3c,$66,$7e,$60,$3c,$00 ; 2028  ..<...<.
                .byte $00,$0e,$18,$3e,$18,$18,$18,$00 ; 2030  .nx>xxx.
                .byte $00,$00,$3e,$66,$66,$3e,$06,$7c ; 2038  ..>..>f.
                .byte $00,$60,$60,$7c,$66,$66,$66,$00 ; 2040  ........
                .byte $00,$18,$00,$38,$18,$18,$3c,$00 ; 2048  .x.8xx<.
                .byte $00,$06,$00,$06,$06,$06,$06,$3c ; 2050  .f.ffff<
                .byte $00,$60,$60,$6c,$78,$6c,$66,$00 ; 2058  ........
                .byte $00,$38,$18,$18,$18,$18,$3c,$00 ; 2060  .8xxxx<.
                .byte $00,$00,$66,$7f,$7f,$6b,$63,$00 ; 2068  ........
                .byte $00,$00,$7c,$66,$66,$66,$66,$00 ; 2070  ........
                .byte $00,$00,$3c,$66,$66,$66,$3c,$00 ; 2078  ..<...<.
                .byte $00,$00,$7c,$66,$66,$7c,$60,$60 ; 2080  ........
                .byte $00,$00,$3e,$66,$66,$3e,$06,$06 ; 2088  ..>..>ff
                .byte $00,$00,$7c,$66,$60,$60,$60,$00 ; 2090  ........
                .byte $00,$00,$3e,$60,$3c,$06,$7c,$00 ; 2098  ..>.<f..
                .byte $00,$18,$7e,$18,$18,$18,$0e,$00 ; 20A0  .x.xxxn.
                .byte $00,$00,$66,$66,$66,$66,$3e,$00 ; 20A8  ......>.
                .byte $00,$00,$66,$66,$66,$3c,$18,$00 ; 20B0  .....<x.
                .byte $00,$00,$63,$6b,$7f,$3e,$36,$00 ; 20B8  .....>6.
                .byte $00,$00,$66,$3c,$18,$3c,$66,$00 ; 20C0  ...<x<..
                .byte $00,$00,$66,$66,$66,$3e,$0c,$78 ; 20C8  .....>l.
                .byte $00,$00,$7e,$0c,$18,$30,$7e,$00 ; 20D0  ...lx0..
                .byte $3c,$30,$30,$30,$30,$30,$3c,$00 ; 20D8  <00000<.
                .byte $0c,$12,$30,$7c,$30,$62,$fc,$00 ; 20E0  lr0.0...
                .byte $3c,$0c,$0c,$0c,$0c,$0c,$3c,$00 ; 20E8  <lllll<.
                .byte $00,$18,$3c,$7e,$18,$18,$18,$18 ; 20F0  .x<.xxxx
                .byte $00,$10,$30,$7f,$7f,$30,$10,$00 ; 20F8  .p0..0p.
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2100  ........
                .byte $18,$18,$18,$18,$00,$00,$18,$00 ; 2108  xxxx..x.
                .byte $66,$66,$66,$00,$00,$00,$00,$00 ; 2110  ........
                .byte $66,$66,$ff,$66,$ff,$66,$66,$00 ; 2118  ........
                .byte $18,$3e,$60,$3c,$06,$7c,$18,$00 ; 2120  x>.<f.x.
                .byte $62,$66,$0c,$18,$30,$66,$46,$00 ; 2128  ..lx0.F.
                .byte $3c,$66,$3c,$38,$67,$66,$3f,$00 ; 2130  <.<8..?.
                .byte $06,$0c,$18,$00,$00,$00,$00,$00 ; 2138  flx.....
                .byte $0c,$18,$30,$30,$30,$18,$0c,$00 ; 2140  lx000xl.
                .byte $30,$18,$0c,$0c,$0c,$18,$30,$00 ; 2148  0xlllx0.
                .byte $00,$66,$3c,$ff,$3c,$66,$00,$00 ; 2150  ..<.<...
                .byte $00,$18,$18,$7e,$18,$18,$00,$00 ; 2158  .xx.xx..
                .byte $00,$00,$00,$00,$00,$18,$18,$30 ; 2160  .....xx0
                .byte $00,$00,$00,$7e,$00,$00,$00,$00 ; 2168  ........
                .byte $00,$00,$00,$00,$00,$18,$18,$00 ; 2170  .....xx.
                .byte $00,$03,$06,$0c,$18,$30,$60,$00 ; 2178  .cflx0..
                .byte $3c,$66,$6e,$76,$66,$66,$3c,$00 ; 2180  <.....<.
                .byte $18,$18,$38,$18,$18,$18,$7e,$00 ; 2188  xx8xxx..
                .byte $3c,$66,$06,$0c,$30,$60,$7e,$00 ; 2190  <.fl0...
                .byte $3c,$66,$06,$1c,$06,$66,$3c,$00 ; 2198  <.f.f.<.
                .byte $06,$0e,$1e,$66,$7f,$06,$06,$00 ; 21A0  fn...ff.
                .byte $7e,$60,$7c,$06,$06,$66,$3c,$00 ; 21A8  ...ff.<.
                .byte $3c,$66,$60,$7c,$66,$66,$3c,$00 ; 21B0  <.....<.
                .byte $7e,$66,$0c,$18,$18,$18,$18,$00 ; 21B8  ..lxxxx.
                .byte $3c,$66,$66,$3c,$66,$66,$3c,$00 ; 21C0  <..<..<.
                .byte $3c,$66,$66,$3e,$06,$66,$3c,$00 ; 21C8  <..>f.<.
                .byte $00,$00,$18,$00,$00,$18,$00,$00 ; 21D0  ..x..x..
                .byte $00,$00,$18,$00,$00,$18,$18,$30 ; 21D8  ..x..xx0
                .byte $0e,$18,$30,$60,$30,$18,$0e,$00 ; 21E0  nx0.0xn.
                .byte $00,$00,$7e,$00,$7e,$00,$00,$00 ; 21E8  ........
                .byte $70,$18,$0c,$06,$0c,$18,$70,$00 ; 21F0  .xlflx..
                .byte $3c,$66,$06,$0c,$18,$00,$18,$00 ; 21F8  <.flx.x.
                .byte $00,$00,$00,$ff,$ff,$00,$00,$00 ; 2200  ........
                .byte $18,$3c,$66,$7e,$66,$66,$66,$00 ; 2208  x<......
                .byte $7c,$66,$66,$7c,$66,$66,$7c,$00 ; 2210  ........
                .byte $3c,$66,$60,$60,$60,$66,$3c,$00 ; 2218  <.....<.
                .byte $78,$6c,$66,$66,$66,$6c,$78,$00 ; 2220  ........
                .byte $7e,$60,$60,$78,$60,$60,$7e,$00 ; 2228  ........
                .byte $7e,$60,$60,$78,$60,$60,$60,$00 ; 2230  ........
                .byte $3c,$66,$60,$6e,$66,$66,$3c,$00 ; 2238  <.....<.
                .byte $66,$66,$66,$7e,$66,$66,$66,$00 ; 2240  ........
                .byte $3c,$18,$18,$18,$18,$18,$3c,$00 ; 2248  <xxxxx<.
                .byte $1e,$0c,$0c,$0c,$0c,$6c,$38,$00 ; 2250  .llll.8.
                .byte $66,$6c,$78,$70,$78,$6c,$66,$00 ; 2258  ........
                .byte $60,$60,$60,$60,$60,$60,$7e,$00 ; 2260  ........
                .byte $63,$77,$7f,$6b,$63,$63,$63,$00 ; 2268  ........
                .byte $66,$76,$7e,$7e,$6e,$66,$66,$00 ; 2270  ........
                .byte $3c,$66,$66,$66,$66,$66,$3c,$00 ; 2278  <.....<.
                .byte $7c,$66,$66,$7c,$60,$60,$60,$00 ; 2280  ........
                .byte $3c,$66,$66,$66,$66,$3c,$0e,$00 ; 2288  <....<n.
                .byte $7c,$66,$66,$7c,$78,$6c,$66,$00 ; 2290  ........
                .byte $3c,$66,$60,$3c,$06,$66,$3c,$00 ; 2298  <..<f.<.
                .byte $7e,$18,$18,$18,$18,$18,$18,$00 ; 22A0  .xxxxxx.
                .byte $66,$66,$66,$66,$66,$66,$3c,$00 ; 22A8  ......<.
                .byte $66,$66,$66,$66,$66,$3c,$18,$00 ; 22B0  .....<x.
                .byte $63,$63,$63,$6b,$7f,$77,$63,$00 ; 22B8  ........
                .byte $66,$66,$3c,$18,$3c,$66,$66,$00 ; 22C0  ..<x<...
                .byte $66,$66,$66,$3c,$18,$18,$18,$00 ; 22C8  ...<xxx.
                .byte $7e,$06,$0c,$18,$30,$60,$7e,$00 ; 22D0  .flx0...
                .byte $18,$18,$18,$ff,$ff,$18,$18,$18 ; 22D8  xxx..xxx
                .byte $c0,$c0,$30,$30,$c0,$c0,$30,$30 ; 22E0  ..00..00
                .byte $18,$18,$18,$18,$18,$18,$18,$18 ; 22E8  xxxxxxxx
                .byte $33,$33,$cc,$cc,$33,$33,$cc,$cc ; 22F0  33..33..
                .byte $33,$99,$cc,$66,$33,$99,$cc,$66 ; 22F8  3...3...
                .byte $00,$00,$14,$1d,$1f,$17,$05,$07 ; 2300  ..t..weg
                .byte $14,$7d,$75,$fd,$7d,$f5,$dd,$fd ; 2308  t.......
                .byte $00,$00,$00,$00,$00,$00,$00,$05 ; 2310  .......e
                .byte $01,$00,$10,$74,$74,$74,$74,$50 ; 2318  a.p....P
                .byte $f5,$5d,$7d,$75,$7d,$77,$5d,$7f ; 2320  ........
                .byte $1d,$1d,$05,$1d,$1d,$75,$fd,$74 ; 2328  ..e.....
                .byte $74,$7d,$77,$5d,$1f,$1d,$05,$00 ; 2330  ......e.
                .byte $77,$fd,$df,$fd,$7d,$dd,$ff,$5d ; 2338  ........
                .byte $f4,$d0,$40,$00,$00,$00,$40,$40 ; 2340  ..@...@@
                .byte $00,$00,$00,$08,$88,$22,$08,$02 ; 2348  ...h."hb
                .byte $7f,$77,$7d,$9f,$6e,$fb,$ae,$aa ; 2350  ........
                .byte $d0,$50,$d0,$d0,$40,$88,$20,$80 ; 2358  .P..@. .
                .byte $00,$10,$54,$00,$00,$00,$00,$00 ; 2360  .pT.....
                .byte $00,$04,$15,$00,$00,$00,$00,$00 ; 2368  .du.....
                .byte $00,$00,$00,$00,$00,$10,$54,$00 ; 2370  .....pT.
                .byte $00,$00,$00,$00,$00,$04,$15,$00 ; 2378  .....du.
                .byte $00,$00,$00,$1f,$1f,$18,$18,$18 ; 2380  .....xxx
                .byte $18,$18,$18,$ff,$ff,$00,$00,$00 ; 2388  xxx.....
                .byte $00,$00,$00,$ff,$ff,$18,$18,$18 ; 2390  .....xxx
                .byte $18,$18,$18,$f8,$f8,$18,$18,$18 ; 2398  xxx..xxx
                .byte $c0,$c0,$c0,$c0,$c0,$c0,$c0,$c0 ; 23A0  ........
                .byte $e0,$e0,$e0,$e0,$e0,$e0,$e0,$e0 ; 23A8  ........
                .byte $07,$07,$07,$07,$07,$07,$07,$07 ; 23B0  gggggggg
                .byte $ff,$ff,$00,$00,$00,$00,$00,$00 ; 23B8  ........
                .byte $ff,$ff,$ff,$00,$00,$00,$00,$00 ; 23C0  ........
                .byte $00,$00,$00,$00,$00,$ff,$ff,$ff ; 23C8  ........
                .byte $01,$03,$06,$6c,$78,$70,$60,$00 ; 23D0  acf.....
                .byte $00,$00,$00,$00,$f0,$f0,$f0,$f0 ; 23D8  ........
                .byte $0f,$0f,$0f,$0f,$00,$00,$00,$00 ; 23E0  oooo....
                .byte $18,$18,$18,$f8,$f8,$00,$00,$00 ; 23E8  xxx.....
                .byte $f0,$f0,$f0,$f0,$00,$00,$00,$00 ; 23F0  ........
                .byte $f0,$f0,$f0,$f0,$0f,$0f,$0f,$0f ; 23F8  ....oooo
                .byte $c3,$99,$91,$91,$9f,$99,$c3,$ff ; 2400  ........
                .byte $ff,$ff,$c3,$f9,$c1,$99,$c1,$ff ; 2408  ........
                .byte $ff,$9f,$9f,$83,$99,$99,$83,$ff ; 2410  ........
                .byte $ff,$ff,$c3,$9f,$9f,$9f,$c3,$ff ; 2418  ........
                .byte $ff,$f9,$f9,$c1,$99,$99,$c1,$ff ; 2420  ........
                .byte $ff,$ff,$c3,$99,$81,$9f,$c3,$ff ; 2428  ........
                .byte $ff,$f1,$e7,$c1,$e7,$e7,$e7,$ff ; 2430  ........
                .byte $ff,$ff,$c1,$99,$99,$c1,$f9,$83 ; 2438  ........
                .byte $ff,$9f,$9f,$83,$99,$99,$99,$ff ; 2440  ........
                .byte $ff,$e7,$ff,$c7,$e7,$e7,$c3,$ff ; 2448  ........
                .byte $ff,$f9,$ff,$f9,$f9,$f9,$f9,$c3 ; 2450  ........
                .byte $ff,$9f,$9f,$93,$87,$93,$99,$ff ; 2458  ........
                .byte $ff,$c7,$e7,$e7,$e7,$e7,$c3,$ff ; 2460  ........
                .byte $ff,$ff,$99,$80,$80,$94,$9c,$ff ; 2468  ........
                .byte $ff,$ff,$83,$99,$99,$99,$99,$ff ; 2470  ........
                .byte $ff,$ff,$c3,$99,$99,$99,$c3,$ff ; 2478  ........
                .byte $ff,$ff,$83,$99,$99,$83,$9f,$9f ; 2480  ........
                .byte $ff,$ff,$c1,$99,$99,$c1,$f9,$f9 ; 2488  ........
                .byte $ff,$ff,$83,$99,$9f,$9f,$9f,$ff ; 2490  ........
                .byte $ff,$ff,$c1,$9f,$c3,$f9,$83,$ff ; 2498  ........
                .byte $ff,$e7,$81,$e7,$e7,$e7,$f1,$ff ; 24A0  ........
                .byte $ff,$ff,$99,$99,$99,$99,$c1,$ff ; 24A8  ........
                .byte $ff,$ff,$99,$99,$99,$c3,$e7,$ff ; 24B0  ........
                .byte $ff,$ff,$9c,$94,$80,$c1,$c9,$ff ; 24B8  ........
                .byte $ff,$ff,$99,$c3,$e7,$c3,$99,$ff ; 24C0  ........
                .byte $ff,$ff,$99,$99,$99,$c1,$f3,$87 ; 24C8  ........
                .byte $ff,$ff,$81,$f3,$e7,$cf,$81,$ff ; 24D0  ........
                .byte $c3,$cf,$cf,$cf,$cf,$cf,$c3,$ff ; 24D8  ........
                .byte $f3,$ed,$cf,$83,$cf,$9d,$03,$ff ; 24E0  ......c.
                .byte $c3,$f3,$f3,$f3,$f3,$f3,$c3,$ff ; 24E8  ........
                .byte $ff,$e7,$c3,$81,$e7,$e7,$e7,$e7 ; 24F0  ........
                .byte $ff,$ef,$cf,$80,$80,$cf,$ef,$ff ; 24F8  ........
                .byte $ff,$ff,$ff,$ff,$ff,$ff,$ff,$ff ; 2500  ........
                .byte $e7,$e7,$e7,$e7,$ff,$ff,$e7,$ff ; 2508  ........
                .byte $99,$99,$99,$ff,$ff,$ff,$ff,$ff ; 2510  ........
                .byte $99,$99,$00,$99,$00,$99,$99,$ff ; 2518  ........
                .byte $e7,$c1,$9f,$c3,$f9,$83,$e7,$ff ; 2520  ........
                .byte $9d,$99,$f3,$e7,$cf,$99,$b9,$ff ; 2528  ........
                .byte $c3,$99,$c3,$c7,$98,$99,$c0,$ff ; 2530  ........
                .byte $f9,$f3,$e7,$ff,$ff,$ff,$ff,$ff ; 2538  ........
                .byte $f3,$e7,$cf,$cf,$cf,$e7,$f3,$ff ; 2540  ........
                .byte $cf,$e7,$f3,$f3,$f3,$e7,$cf,$ff ; 2548  ........
                .byte $ff,$99,$c3,$00,$c3,$99,$ff,$ff ; 2550  ........
                .byte $ff,$e7,$e7,$81,$e7,$e7,$ff,$ff ; 2558  ........
                .byte $ff,$ff,$ff,$ff,$ff,$e7,$e7,$cf ; 2560  ........
                .byte $ff,$ff,$ff,$81,$ff,$ff,$ff,$ff ; 2568  ........
                .byte $ff,$ff,$ff,$ff,$ff,$e7,$e7,$ff ; 2570  ........
                .byte $ff,$fc,$f9,$f3,$e7,$cf,$9f,$ff ; 2578  ........
                .byte $c3,$99,$91,$89,$99,$99,$c3,$ff ; 2580  ........
                .byte $e7,$e7,$c7,$e7,$e7,$e7,$81,$ff ; 2588  ........
                .byte $c3,$99,$f9,$f3,$cf,$9f,$81,$ff ; 2590  ........
                .byte $c3,$99,$f9,$e3,$f9,$99,$c3,$ff ; 2598  ........
                .byte $f9,$f1,$e1,$99,$80,$f9,$f9,$ff ; 25A0  ........
                .byte $81,$9f,$83,$f9,$f9,$99,$c3,$ff ; 25A8  ........
                .byte $c3,$99,$9f,$83,$99,$99,$c3,$ff ; 25B0  ........
                .byte $81,$99,$f3,$e7,$e7,$e7,$e7,$ff ; 25B8  ........
                .byte $c3,$99,$99,$c3,$99,$99,$c3,$ff ; 25C0  ........
                .byte $c3,$99,$99,$c1,$f9,$99,$c3,$ff ; 25C8  ........
                .byte $ff,$ff,$e7,$ff,$ff,$e7,$ff,$ff ; 25D0  ........
                .byte $ff,$ff,$e7,$ff,$ff,$e7,$e7,$cf ; 25D8  ........
                .byte $f1,$e7,$cf,$9f,$cf,$e7,$f1,$ff ; 25E0  ........
                .byte $ff,$ff,$81,$ff,$81,$ff,$ff,$ff ; 25E8  ........
                .byte $8f,$e7,$f3,$f9,$f3,$e7,$8f,$ff ; 25F0  ........
                .byte $c3,$99,$f9,$f3,$e7,$ff,$e7,$ff ; 25F8  ........
                .byte $ff,$ff,$ff,$00,$00,$ff,$ff,$ff ; 2600  ........
                .byte $e7,$c3,$99,$81,$99,$99,$99,$ff ; 2608  ........
                .byte $83,$99,$99,$83,$99,$99,$83,$ff ; 2610  ........
                .byte $c3,$99,$9f,$9f,$9f,$99,$c3,$ff ; 2618  ........
                .byte $87,$93,$99,$99,$99,$93,$87,$ff ; 2620  ........
                .byte $81,$9f,$9f,$87,$9f,$9f,$81,$ff ; 2628  ........
                .byte $81,$9f,$9f,$87,$9f,$9f,$9f,$ff ; 2630  ........
                .byte $c3,$99,$9f,$91,$99,$99,$c3,$ff ; 2638  ........
                .byte $99,$99,$99,$81,$99,$99,$99,$ff ; 2640  ........
                .byte $c3,$e7,$e7,$e7,$e7,$e7,$c3,$ff ; 2648  ........
                .byte $e1,$f3,$f3,$f3,$f3,$93,$c7,$ff ; 2650  ........
                .byte $99,$93,$87,$8f,$87,$93,$99,$ff ; 2658  ........
                .byte $9f,$9f,$9f,$9f,$9f,$9f,$81,$ff ; 2660  ........
                .byte $9c,$88,$80,$94,$9c,$9c,$9c,$ff ; 2668  ........
                .byte $99,$89,$81,$81,$91,$99,$99,$ff ; 2670  ........
                .byte $c3,$99,$99,$99,$99,$99,$c3,$ff ; 2678  ........
                .byte $83,$99,$99,$83,$9f,$9f,$9f,$ff ; 2680  ........
                .byte $c3,$99,$99,$99,$99,$c3,$f1,$ff ; 2688  ........
                .byte $83,$99,$99,$83,$87,$93,$99,$ff ; 2690  ........
                .byte $c3,$99,$9f,$c3,$f9,$99,$c3,$ff ; 2698  ........
                .byte $81,$e7,$e7,$e7,$e7,$e7,$e7,$ff ; 26A0  ........
                .byte $99,$99,$99,$99,$99,$99,$c3,$ff ; 26A8  ........
                .byte $99,$99,$99,$99,$99,$c3,$e7,$ff ; 26B0  ........
                .byte $9c,$9c,$9c,$94,$80,$88,$9c,$ff ; 26B8  ........
                .byte $99,$99,$c3,$e7,$c3,$99,$99,$ff ; 26C0  ........
                .byte $99,$99,$99,$c3,$e7,$e7,$e7,$ff ; 26C8  ........
                .byte $81,$f9,$f3,$e7,$cf,$9f,$81,$ff ; 26D0  ........
                .byte $e7,$e7,$e7,$00,$00,$e7,$e7,$e7 ; 26D8  ........
                .byte $3f,$3f,$cf,$cf,$3f,$3f,$cf,$cf ; 26E0  ??..??..
                .byte $e7,$e7,$e7,$e7,$e7,$e7,$e7,$e7 ; 26E8  ........
                .byte $cc,$cc,$33,$33,$cc,$cc,$33,$33 ; 26F0  ..33..33
                .byte $cc,$66,$33,$99,$cc,$66,$33,$99 ; 26F8  ..3...3.
                .byte $00,$00,$00,$00,$00,$00,$00,$50 ; 2700  .......P
                .byte $14,$7d,$5d,$7f,$7d,$5f,$77,$7f ; 2708  t.......
                .byte $00,$00,$14,$74,$f4,$d4,$50,$d0 ; 2710  ..t...P.
                .byte $74,$74,$50,$74,$74,$5d,$7f,$1d ; 2718  ..P.....
                .byte $5f,$75,$7d,$5d,$7d,$dd,$75,$fd ; 2720  ........
                .byte $40,$00,$04,$1d,$1d,$1d,$1d,$05 ; 2728  @.d....e
                .byte $1f,$07,$01,$00,$00,$00,$01,$01 ; 2730  .ga...aa
                .byte $dd,$7f,$f7,$7f,$7d,$77,$ff,$75 ; 2738  ........
                .byte $1d,$7d,$dd,$75,$f4,$74,$50,$00 ; 2740  ......P.
                .byte $07,$05,$07,$07,$01,$22,$08,$02 ; 2748  gegga"hb
                .byte $fd,$dd,$7d,$f6,$b9,$ef,$ba,$aa ; 2750  ........
                .byte $00,$00,$00,$20,$22,$88,$20,$80 ; 2758  ... ". .
                .byte $18,$3c,$04,$3c,$3c,$3c,$04,$7e ; 2760  x<d<<<d.
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2768  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2770  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2778  ........
                .byte $ff,$ff,$ff,$e0,$e0,$e7,$e7,$e7 ; 2780  ........
                .byte $e7,$e7,$e7,$00,$00,$ff,$ff,$ff ; 2788  ........
                .byte $ff,$ff,$ff,$00,$00,$e7,$e7,$e7 ; 2790  ........
                .byte $e7,$e7,$e7,$07,$07,$e7,$e7,$e7 ; 2798  ...gg...
                .byte $3f,$3f,$3f,$3f,$3f,$3f,$3f,$3f ; 27A0  ????????
                .byte $1f,$1f,$1f,$1f,$1f,$1f,$1f,$1f ; 27A8  ........
                .byte $f8,$f8,$f8,$f8,$f8,$f8,$f8,$f8 ; 27B0  ........
                .byte $00,$00,$ff,$ff,$ff,$ff,$ff,$ff ; 27B8  ........
                .byte $00,$00,$00,$ff,$ff,$ff,$ff,$ff ; 27C0  ........
                .byte $ff,$ff,$ff,$ff,$ff,$00,$00,$00 ; 27C8  ........
                .byte $fe,$fc,$f9,$93,$87,$8f,$9f,$ff ; 27D0  ........
                .byte $ff,$ff,$ff,$ff,$0f,$0f,$0f,$0f ; 27D8  ....oooo
                .byte $f0,$f0,$f0,$f0,$ff,$ff,$ff,$ff ; 27E0  ........
                .byte $e7,$e7,$e7,$07,$07,$ff,$ff,$ff ; 27E8  ...gg...
                .byte $0f,$0f,$0f,$0f,$ff,$ff,$ff,$ff ; 27F0  oooo....
                .byte $0f,$0f,$0f,$0f,$f0,$f0,$f0,$f0 ; 27F8  oooo....
                .byte $00,$00,$55,$00,$05,$aa,$00,$5a ; 2800  ..U.e..Z
                .byte $aa,$01,$aa,$ba,$01,$ab,$ae,$06 ; 2808  .a..a..f
                .byte $aa,$e5,$06,$ae,$95,$06,$ab,$55 ; 2810  ..f..f.U
                .byte $06,$aa,$55,$01,$af,$55,$01,$aa ; 2818  f.Ua.Ua.
                .byte $55,$00,$6b,$95,$04,$6a,$a5,$04 ; 2820  U...d..d
                .byte $ff,$7f,$04,$3d,$df,$14,$0d,$5f ; 2828  ..d=.tm.
                .byte $55,$5d,$5f,$14,$0f,$7f,$04,$00 ; 2830  U..to.d.
                .byte $3c,$04,$00,$00,$04,$00,$00,$00 ; 2838  <d..d...
                .byte $00,$00,$55,$00,$05,$aa,$00,$5a ; 2840  ..U.e..Z
                .byte $aa,$01,$aa,$ba,$01,$ab,$ae,$06 ; 2848  .a..a..f
                .byte $aa,$e5,$06,$ae,$95,$06,$ab,$55 ; 2850  ..f..f.U
                .byte $06,$aa,$55,$01,$af,$55,$01,$aa ; 2858  f.Ua.Ua.
                .byte $55,$00,$6b,$95,$04,$6a,$a5,$04 ; 2860  U...d..d
                .byte $ff,$7f,$04,$3d,$df,$14,$0d,$5f ; 2868  ..d=.tm.
                .byte $55,$5d,$5f,$14,$0f,$7f,$08,$00 ; 2870  U..to.h.
                .byte $3c,$08,$00,$00,$08,$00,$00,$00 ; 2878  <h..h...
                .byte $00,$00,$55,$00,$05,$aa,$00,$5a ; 2880  ..U.e..Z
                .byte $aa,$01,$aa,$ba,$01,$ab,$ae,$06 ; 2888  .a..a..f
                .byte $aa,$e5,$06,$ae,$95,$06,$ab,$55 ; 2890  ..f..f.U
                .byte $06,$aa,$55,$01,$af,$55,$01,$aa ; 2898  f.Ua.Ua.
                .byte $55,$00,$6b,$95,$04,$6a,$a5,$04 ; 28A0  U...d..d
                .byte $ff,$7f,$04,$3d,$df,$18,$0d,$5f ; 28A8  ..d=.xm.
                .byte $59,$5d,$5f,$18,$0f,$7f,$04,$00 ; 28B0  Y..xo.d.
                .byte $3c,$04,$00,$00,$04,$00,$00,$00 ; 28B8  <d..d...
                .byte $00,$00,$55,$00,$05,$aa,$00,$5a ; 28C0  ..U.e..Z
                .byte $aa,$01,$aa,$ba,$01,$ab,$ae,$06 ; 28C8  .a..a..f
                .byte $aa,$e5,$06,$ae,$95,$06,$ab,$55 ; 28D0  ..f..f.U
                .byte $06,$aa,$55,$01,$af,$55,$01,$aa ; 28D8  f.Ua.Ua.
                .byte $55,$00,$6b,$95,$08,$6a,$a5,$08 ; 28E0  U...h..h
                .byte $ff,$7f,$08,$3d,$df,$14,$0d,$5f ; 28E8  ..h=.tm.
                .byte $55,$5d,$5f,$14,$0f,$7f,$04,$00 ; 28F0  U..to.d.
                .byte $3c,$04,$00,$00,$04,$00,$00,$00 ; 28F8  <d..d...
                .byte $55,$00,$00,$aa,$50,$00,$aa,$a5 ; 2900  U...P...
                .byte $00,$ae,$aa,$40,$ba,$ea,$40,$5b ; 2908  ...@..@.
                .byte $aa,$90,$56,$ba,$90,$55,$ea,$90 ; 2910  ..V..U..
                .byte $55,$aa,$90,$55,$fa,$40,$55,$aa ; 2918  U..U.@U.
                .byte $40,$56,$e9,$00,$5a,$a9,$10,$f5 ; 2920  @V..Z.p.
                .byte $ff,$10,$ff,$7c,$10,$fd,$d0,$14 ; 2928  .p..p..t
                .byte $f7,$f5,$55,$df,$f0,$14,$3c,$00 ; 2930  ..U..t<.
                .byte $10,$00,$00,$10,$00,$00,$10,$00 ; 2938  p..p..p.
                .byte $55,$00,$00,$aa,$50,$00,$aa,$a5 ; 2940  U...P...
                .byte $00,$ae,$aa,$40,$ba,$ea,$40,$5b ; 2948  ...@..@.
                .byte $aa,$90,$56,$ba,$90,$55,$ea,$90 ; 2950  ..V..U..
                .byte $55,$aa,$90,$55,$fa,$40,$55,$aa ; 2958  U..U.@U.
                .byte $40,$56,$e9,$00,$5a,$a9,$10,$f5 ; 2960  @V..Z.p.
                .byte $ff,$10,$ff,$7c,$10,$fd,$d0,$14 ; 2968  .p..p..t
                .byte $f7,$f5,$55,$df,$f0,$14,$3c,$00 ; 2970  ..U..t<.
                .byte $20,$00,$00,$20,$00,$00,$20,$00 ; 2978   .. .. .
                .byte $55,$00,$00,$aa,$50,$00,$aa,$a5 ; 2980  U...P...
                .byte $00,$ae,$aa,$40,$ba,$ea,$40,$5b ; 2988  ...@..@.
                .byte $aa,$90,$56,$ba,$90,$55,$ea,$90 ; 2990  ..V..U..
                .byte $55,$aa,$90,$55,$fa,$40,$55,$aa ; 2998  U..U.@U.
                .byte $40,$56,$e9,$00,$5a,$a9,$10,$f5 ; 29A0  @V..Z.p.
                .byte $ff,$10,$ff,$7c,$10,$fd,$d0,$24 ; 29A8  .p..p..$
                .byte $f7,$f5,$65,$df,$f0,$24,$3c,$00 ; 29B0  .....$<.
                .byte $10,$00,$00,$10,$00,$00,$10,$00 ; 29B8  p..p..p.
                .byte $55,$00,$00,$aa,$50,$00,$aa,$a5 ; 29C0  U...P...
                .byte $00,$ae,$aa,$40,$ba,$ea,$40,$5b ; 29C8  ...@..@.
                .byte $aa,$90,$56,$ba,$90,$55,$ea,$90 ; 29D0  ..V..U..
                .byte $55,$aa,$90,$55,$fa,$40,$55,$aa ; 29D8  U..U.@U.
                .byte $40,$56,$e9,$00,$5a,$a9,$20,$f5 ; 29E0  @V..Z. .
                .byte $ff,$20,$ff,$7c,$20,$fd,$d0,$14 ; 29E8  . .. ..t
                .byte $f7,$f5,$55,$df,$f0,$14,$3c,$00 ; 29F0  ..U..t<.
                .byte $10,$00,$00,$10,$00,$00,$10,$00 ; 29F8  p..p..p.
                .byte $00,$00,$00,$08,$80,$00,$0a,$80 ; 2A00  ...h..j.
                .byte $00,$8a,$88,$00,$aa,$a8,$00,$05 ; 2A08  .......e
                .byte $c0,$00,$07,$70,$00,$07,$f0,$00 ; 2A10  ..g..g..
                .byte $05,$c0,$00,$07,$c0,$00,$03,$20 ; 2A18  e..g..c 
                .byte $00,$2a,$80,$00,$29,$e0,$00,$25 ; 2A20  .*..)..%
                .byte $c0,$00,$15,$c0,$00,$5f,$c0,$00 ; 2A28  ..u.....
                .byte $5f,$c0,$00,$17,$c0,$00,$05,$d0 ; 2A30  ...w..e.
                .byte $00,$0d,$40,$00,$05,$c0,$00,$00 ; 2A38  .m@.e...
                .byte $00,$00,$00,$08,$80,$00,$0a,$80 ; 2A40  ...h..j.
                .byte $00,$8a,$88,$00,$aa,$a8,$00,$05 ; 2A48  .......e
                .byte $c0,$00,$07,$70,$00,$07,$f0,$00 ; 2A50  ..g..g..
                .byte $05,$c0,$00,$07,$c0,$00,$03,$20 ; 2A58  e..g..c 
                .byte $00,$2a,$80,$00,$29,$e1,$00,$2d ; 2A60  .*..)..-
                .byte $40,$55,$0d,$55,$d0,$0f,$d5,$c0 ; 2A68  @UmU.o..
                .byte $0f,$c0,$40,$0f,$c0,$40,$0f,$c0 ; 2A70  o.@o.@o.
                .byte $00,$0f,$40,$00,$05,$40,$00,$00 ; 2A78  .o@.e@..
                .byte $00,$00,$00,$08,$80,$00,$0a,$80 ; 2A80  ...h..j.
                .byte $00,$8a,$88,$00,$aa,$a8,$01,$05 ; 2A88  ......ae
                .byte $c0,$04,$07,$70,$10,$07,$f1,$50 ; 2A90  .dg.pg.P
                .byte $05,$c0,$c0,$07,$c1,$d0,$03,$25 ; 2A98  e..g..c%
                .byte $10,$2a,$94,$00,$29,$50,$00,$2d ; 2AA0  p*..)P.-
                .byte $40,$00,$0d,$c0,$00,$0f,$c0,$00 ; 2AA8  @.m..o..
                .byte $0f,$c0,$00,$0f,$c0,$00,$0f,$c0 ; 2AB0  o..o..o.
                .byte $00,$0f,$40,$00,$05,$40,$00,$00 ; 2AB8  .o@.e@..
                .byte $00,$00,$00,$08,$80,$00,$0a,$80 ; 2AC0  ...h..j.
                .byte $00,$8a,$88,$00,$aa,$a8,$00,$05 ; 2AC8  .......e
                .byte $c0,$00,$07,$70,$00,$07,$f0,$00 ; 2AD0  ..g..g..
                .byte $05,$c0,$00,$07,$c0,$00,$03,$20 ; 2AD8  e..g..c 
                .byte $00,$2a,$80,$00,$29,$e0,$00,$2d ; 2AE0  .*..)..-
                .byte $c0,$00,$0d,$40,$00,$0f,$50,$40 ; 2AE8  ..m@.oP@
                .byte $0f,$d4,$40,$0f,$c5,$10,$0f,$c1 ; 2AF0  o.@o.po.
                .byte $d4,$0f,$41,$c1,$05,$41,$00,$00 ; 2AF8  .oA.eA..
                .byte $00,$00,$00,$08,$80,$00,$0a,$80 ; 2B00  ...h..j.
                .byte $00,$8a,$88,$00,$aa,$a8,$00,$05 ; 2B08  .......e
                .byte $c0,$00,$07,$40,$00,$07,$f0,$00 ; 2B10  ..g@.g..
                .byte $05,$f0,$00,$07,$c0,$00,$03,$20 ; 2B18  e..g..c 
                .byte $00,$2a,$80,$00,$29,$e4,$00,$25 ; 2B20  .*..)..%
                .byte $c1,$00,$05,$d7,$40,$17,$d7,$40 ; 2B28  ..e.@w.@
                .byte $17,$c1,$10,$05,$71,$10,$05,$70 ; 2B30  w.pe.pe.
                .byte $10,$0f,$40,$10,$05,$40,$00,$00 ; 2B38  po@pe@..
                .byte $00,$00,$00,$08,$80,$00,$0a,$80 ; 2B40  ...h..j.
                .byte $00,$8a,$88,$00,$aa,$a8,$00,$05 ; 2B48  .......e
                .byte $c0,$00,$07,$40,$00,$07,$f0,$00 ; 2B50  ..g@.g..
                .byte $05,$f0,$00,$07,$c0,$00,$03,$20 ; 2B58  e..g..c 
                .byte $00,$2a,$80,$00,$29,$e4,$00,$2d ; 2B60  .*..)..-
                .byte $c1,$00,$0d,$57,$40,$0f,$55,$c0 ; 2B68  ..mW@oU.
                .byte $0f,$d5,$d0,$0f,$c0,$10,$0f,$c0 ; 2B70  o..o.po.
                .byte $10,$0f,$40,$10,$05,$40,$00,$00 ; 2B78  po@pe@..
                .byte $00,$00,$10,$00,$00,$10,$00,$00 ; 2B80  ..p..p..
                .byte $10,$00,$00,$10,$00,$00,$14,$00 ; 2B88  p..p..t.
                .byte $00,$1d,$00,$00,$5d,$00,$00,$44 ; 2B90  .......D
                .byte $00,$00,$04,$28,$00,$14,$08,$e2 ; 2B98  ..d(.th.
                .byte $14,$08,$c8,$50,$ab,$f8,$50,$a9 ; 2BA0  th.P..P.
                .byte $f9,$40,$2b,$fd,$70,$29,$db,$fc ; 2BA8  .@+..)..
                .byte $a9,$db,$fc,$a9,$5a,$ff,$08,$0a ; 2BB0  ....Z.hj
                .byte $3f,$08,$00,$3d,$28,$00,$15,$00 ; 2BB8  ?h.=(.u.
                .byte $00,$00,$00,$00,$00,$50,$00,$00 ; 2BC0  .....P..
                .byte $54,$2a,$80,$44,$80,$20,$44,$80 ; 2BC8  T*.D. D.
                .byte $20,$44,$2a,$80,$54,$00,$00,$50 ; 2BD0   D*.T..P
                .byte $00,$00,$00,$00,$00,$00,$28,$00 ; 2BD8  ......(.
                .byte $01,$08,$00,$04,$08,$00,$10,$2b ; 2BE0  ah.dh.p+
                .byte $08,$70,$2b,$20,$34,$ab,$ef,$dd ; 2BE8  h.+ 4...
                .byte $af,$e7,$dd,$af,$f5,$dd,$27,$65 ; 2BF0  ......'.
                .byte $5d,$27,$69,$5d,$a5,$6a,$fd,$00 ; 2BF8  .'......
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2C00  ........
                .byte $00,$00,$a4,$00,$00,$a4,$00,$00 ; 2C08  ........
                .byte $a4,$00,$00,$a8,$00,$00,$28,$00 ; 2C10  ......(.
                .byte $00,$20,$00,$00,$20,$00,$00,$28 ; 2C18  . .. ..(
                .byte $00,$00,$28,$00,$00,$20,$00,$00 ; 2C20  ..(.. ..
                .byte $54,$00,$00,$54,$00,$00,$10,$00 ; 2C28  T..T..p.
                .byte $00,$10,$00,$00,$10,$00,$01,$14 ; 2C30  .p..p.at
                .byte $00,$01,$55,$00,$00,$11,$40,$00 ; 2C38  .aU..q@.
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2C40  ........
                .byte $00,$00,$a4,$00,$00,$a4,$00,$00 ; 2C48  ........
                .byte $a4,$00,$00,$aa,$00,$00,$8a,$00 ; 2C50  ........
                .byte $00,$82,$80,$00,$82,$80,$00,$a0 ; 2C58  ........
                .byte $a0,$00,$a0,$a0,$06,$80,$80,$05 ; 2C60  ....f..e
                .byte $81,$50,$01,$41,$50,$45,$40,$40 ; 2C68  .PaAPE@@
                .byte $44,$00,$40,$14,$00,$40,$15,$04 ; 2C70  D.@t.@ud
                .byte $50,$01,$05,$54,$01,$40,$45,$00 ; 2C78  PaeTa@E.
                .byte $00,$00,$00,$54,$10,$50,$40,$54 ; 2C80  ...TpP@T
                .byte $54,$40,$44,$44,$54,$44,$44,$40 ; 2C88  T@DDTDD@
                .byte $54,$44,$40,$44,$54,$54,$44,$50 ; 2C90  TD@DTTDP
                .byte $00,$00,$00,$00,$00,$00,$08,$00 ; 2C98  ......h.
                .byte $00,$08,$00,$00,$2a,$00,$01,$2a ; 2CA0  .h..*.a*
                .byte $00,$01,$a2,$00,$01,$a5,$60,$45 ; 2CA8  .a..a..E
                .byte $a5,$60,$45,$a9,$aa,$54,$99,$6a ; 2CB0  ..E..T..
                .byte $55,$95,$50,$45,$a1,$14,$44,$00 ; 2CB8  U.PE.tD.
                .byte $e0,$00,$00,$e0,$00,$00,$00,$00 ; 2CC0  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2CC8  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2CD0  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2CD8  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2CE0  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2CE8  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2CF0  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2CF8  ........
                .byte $00,$00,$00,$00,$02,$20,$00,$02 ; 2D00  ....b .b
                .byte $a0,$00,$22,$a2,$00,$2a,$aa,$00 ; 2D08  .."..*..
                .byte $03,$50,$00,$0d,$d0,$00,$0f,$d0 ; 2D10  cP.m..o.
                .byte $00,$03,$50,$00,$03,$d0,$00,$08 ; 2D18  .cP.c..h
                .byte $c0,$00,$02,$a8,$00,$0b,$68,$00 ; 2D20  ..b..k..
                .byte $03,$58,$00,$03,$54,$00,$03,$f5 ; 2D28  cX.cT.c.
                .byte $00,$03,$f5,$00,$03,$d4,$00,$07 ; 2D30  .c..c..g
                .byte $50,$00,$01,$70,$00,$03,$50,$00 ; 2D38  P.a..cP.
                .byte $00,$00,$00,$00,$02,$20,$00,$02 ; 2D40  ....b .b
                .byte $a0,$00,$22,$a2,$00,$2a,$aa,$00 ; 2D48  .."..*..
                .byte $03,$50,$00,$0d,$d0,$00,$0f,$d0 ; 2D50  cP.m..o.
                .byte $00,$03,$50,$00,$03,$d0,$00,$08 ; 2D58  .cP.c..h
                .byte $c0,$00,$02,$a8,$00,$4b,$68,$55 ; 2D60  ..b..K.U
                .byte $01,$78,$07,$55,$70,$03,$57,$f0 ; 2D68  a.gU.cW.
                .byte $01,$03,$f0,$01,$03,$f0,$00,$03 ; 2D70  ac.ac..c
                .byte $f0,$00,$01,$f0,$00,$01,$50,$00 ; 2D78  ..a..aP.
                .byte $00,$00,$00,$00,$02,$20,$00,$02 ; 2D80  ....b .b
                .byte $a0,$00,$22,$a2,$40,$2a,$aa,$10 ; 2D88  ..".@*.p
                .byte $03,$50,$04,$0d,$d0,$05,$4f,$d0 ; 2D90  cPdm.eO.
                .byte $03,$03,$50,$07,$43,$d0,$04,$58 ; 2D98  ccPgC.dX
                .byte $c0,$00,$16,$a8,$00,$05,$68,$00 ; 2DA0  ..v..e..
                .byte $01,$78,$00,$03,$70,$00,$03,$f0 ; 2DA8  a..c..c.
                .byte $00,$03,$f0,$00,$03,$f0,$00,$03 ; 2DB0  .c..c..c
                .byte $f0,$00,$01,$f0,$00,$01,$50,$00 ; 2DB8  ..a..aP.
                .byte $00,$00,$00,$00,$02,$20,$00,$02 ; 2DC0  ....b .b
                .byte $a0,$00,$22,$a2,$00,$2a,$aa,$00 ; 2DC8  .."..*..
                .byte $03,$50,$00,$0d,$d0,$00,$0f,$d0 ; 2DD0  cP.m..o.
                .byte $00,$03,$50,$00,$03,$d0,$00,$08 ; 2DD8  .cP.c..h
                .byte $c0,$00,$02,$a8,$00,$0b,$68,$00 ; 2DE0  ..b..k..
                .byte $03,$78,$00,$01,$70,$01,$05,$f0 ; 2DE8  c..a.ae.
                .byte $01,$17,$f0,$04,$53,$f0,$17,$43 ; 2DF0  aw.dS.wC
                .byte $f0,$43,$41,$f0,$00,$41,$50,$00 ; 2DF8  .CA..AP.
                .byte $00,$00,$00,$00,$02,$20,$00,$02 ; 2E00  ....b .b
                .byte $a0,$00,$22,$a2,$00,$2a,$aa,$00 ; 2E08  .."..*..
                .byte $03,$50,$00,$01,$d0,$00,$0f,$d0 ; 2E10  cP.a..o.
                .byte $00,$0f,$50,$00,$03,$d0,$00,$08 ; 2E18  .oP.c..h
                .byte $c0,$00,$02,$a8,$00,$1b,$68,$00 ; 2E20  ..b.....
                .byte $43,$58,$01,$d7,$50,$01,$d7,$d4 ; 2E28  CXa.Pa..
                .byte $04,$43,$d4,$04,$4d,$50,$04,$0d ; 2E30  dC.dMPdm
                .byte $50,$04,$01,$f0,$00,$01,$50,$00 ; 2E38  Pda..aP.
                .byte $00,$00,$00,$00,$02,$20,$00,$02 ; 2E40  ....b .b
                .byte $a0,$00,$22,$a2,$00,$2a,$aa,$00 ; 2E48  .."..*..
                .byte $03,$50,$00,$01,$d0,$00,$0f,$d0 ; 2E50  cP.a..o.
                .byte $00,$0f,$50,$00,$03,$d0,$00,$08 ; 2E58  .oP.c..h
                .byte $c0,$00,$02,$a8,$00,$1b,$68,$00 ; 2E60  ..b.....
                .byte $43,$78,$01,$d5,$70,$03,$55,$f0 ; 2E68  C.a..cU.
                .byte $07,$57,$f0,$04,$03,$f0,$04,$03 ; 2E70  gW.dc.dc
                .byte $f0,$04,$01,$f0,$00,$01,$50,$00 ; 2E78  .da..aP.
                .byte $04,$00,$00,$04,$00,$00,$04,$00 ; 2E80  d..d..d.
                .byte $00,$04,$00,$00,$14,$00,$00,$74 ; 2E88  .d..t...
                .byte $00,$00,$75,$00,$00,$11,$00,$00 ; 2E90  .....q..
                .byte $10,$00,$00,$14,$00,$28,$14,$8b ; 2E98  p..t.(t.
                .byte $20,$05,$23,$20,$05,$2f,$ea,$01 ; 2EA0   e# e/.a
                .byte $6f,$6a,$0d,$7f,$e8,$3f,$e7,$68 ; 2EA8  ..m..?..
                .byte $3f,$e7,$6a,$ff,$a5,$6a,$fc,$a0 ; 2EB0  ?.......
                .byte $20,$7c,$00,$20,$54,$00,$28,$00 ; 2EB8   .. T.(.
                .byte $00,$00,$00,$14,$00,$00,$15,$00 ; 2EC0  ...t..u.
                .byte $00,$11,$02,$a8,$11,$08,$02,$11 ; 2EC8  .qb.qhbq
                .byte $08,$02,$15,$02,$a8,$14,$00,$00 ; 2ED0  hbub.t..
                .byte $00,$00,$00,$00,$00,$00,$40,$00 ; 2ED8  ......@.
                .byte $28,$10,$00,$20,$04,$00,$20,$0d ; 2EE0  (p. d. m
                .byte $20,$e8,$1c,$08,$e8,$77,$fb,$ea ; 2EE8   ..h....
                .byte $77,$db,$fa,$77,$5f,$fa,$75,$59 ; 2EF0  .......Y
                .byte $d8,$75,$69,$d8,$7f,$a9,$5a,$00 ; 2EF8  ......Z.
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2F00  ........
                .byte $00,$00,$1a,$00,$00,$1a,$00,$00 ; 2F08  ..z..z..
                .byte $1a,$00,$00,$2a,$00,$00,$28,$00 ; 2F10  z..*..(.
                .byte $00,$08,$00,$00,$08,$00,$00,$28 ; 2F18  .h..h..(
                .byte $00,$00,$28,$00,$00,$08,$00,$00 ; 2F20  ..(..h..
                .byte $15,$00,$00,$15,$00,$00,$04,$00 ; 2F28  u..u..d.
                .byte $00,$04,$00,$00,$04,$00,$00,$14 ; 2F30  .d..d..t
                .byte $40,$00,$55,$40,$01,$44,$00,$00 ; 2F38  @.U@aD..
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2F40  ........
                .byte $00,$00,$1a,$00,$00,$1a,$00,$00 ; 2F48  ..z..z..
                .byte $1a,$00,$00,$aa,$00,$00,$a2,$00 ; 2F50  z.......
                .byte $02,$82,$00,$02,$82,$00,$0a,$0a ; 2F58  b..b..jj
                .byte $00,$0a,$0a,$00,$02,$02,$90,$05 ; 2F60  .jj.bb.e
                .byte $42,$50,$05,$41,$40,$01,$01,$51 ; 2F68  BPeA@aaQ
                .byte $01,$00,$11,$01,$00,$14,$05,$10 ; 2F70  a.qa.tep
                .byte $54,$15,$50,$40,$51,$01,$40,$00 ; 2F78  TuP@Qa@.
                .byte $00,$00,$00,$14,$15,$04,$15,$10 ; 2F80  ...tudup
                .byte $15,$11,$10,$11,$11,$15,$11,$11 ; 2F88  uqpqquqq
                .byte $10,$15,$15,$10,$11,$14,$15,$11 ; 2F90  puupqtuq
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2F98  ........
                .byte $20,$00,$00,$20,$40,$00,$a8,$40 ; 2FA0   .. @..@
                .byte $00,$a8,$40,$00,$8a,$51,$09,$5a ; 2FA8  ..@..QiZ
                .byte $51,$09,$5a,$15,$aa,$6a,$55,$a9 ; 2FB0  QiZu..U.
                .byte $66,$51,$05,$56,$11,$14,$4a,$00 ; 2FB8  .QeVqtJ.
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2FC0  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2FC8  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2FD0  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2FD8  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2FE0  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2FE8  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2FF0  ........
                .byte $00,$00,$00,$00,$00,$00,$00,$00 ; 2FF8  ........

                .if NEWVER
                .include "newdata.asm"
                .endif
