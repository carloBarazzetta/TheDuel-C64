; ============================================================================
; THE DUEL - dati nuovi, accodati dopo la fine del programma originale ($3000).
;
; Immagine splash in formato Koala Painter: 2 byte di indirizzo, 8000 di bitmap,
; 1000 di matrice video, 1000 di colori, 1 di sfondo. All'avvio splash_install
; li sposta nelle loro sedi (vedi newcode.asm); dopo lo spostamento questa zona
; viene riusata: $3000 per la copia dei colori, $4000 in su dal gioco.
;
; Per cambiare immagine basta cambiare SPLASH_FILE.
; ============================================================================

SPLASH_FILE     = "../The_Duel_Splash_ChatGPT_C64_green.kla"

koala_bitmap    .binary SPLASH_FILE, 2, 8000
koala_screen    .binary SPLASH_FILE, 8002, 1000
koala_color     .binary SPLASH_FILE, 9002, 1000
koala_bg        .binary SPLASH_FILE, 10002, 1

; Codice e dati delle scritte a rotazione della splash, da copiare a CREDITS_BASE.
                .include "credits.asm"
