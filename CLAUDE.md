# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Cos'è questa cartella

Progetto di rinnovo di **The Duel**, gioco per Commodore 64 scritto nel 1985 da Carlo e Lorenzo Barazzetta (C&L). Il sorgente assembly originale non esiste più: si lavora sul disassemblato ricavato dall'immagine disco. Il repository è su GitHub, privato: `carloBarazzetta/TheDuel-C64`.

## Comandi

Python va invocato con il percorso completo (vedi istruzioni globali dell'utente).

- `python tools/disasm.py [--report]` — rigenera `src/theduel.asm` (sintassi 64tass) e `original/theduel.prg` da `TheDuel.D64`. Con `--report` elenca le zone trattate come dati.
- `python tools/build.py [-D NOME=VALORE]` — assembla con 64tass (`tools/64tass/64tass.exe`, versione 1.60). Prima con `NEWVER=0`, e verifica che il risultato sia identico byte per byte all'originale; poi con `NEWVER=1` produce la nuova versione `build/theduel.prg`, il listato `build/theduel.lst` e il disco `build/TheDuel2.d64`. Va eseguito dopo ogni modifica.
- `python tools/koala.py immagine.png uscita.kla [--preview anteprima.png] [--dither N] [--sat F] [--bright F] [--bg N]` — converte un'immagine in Koala multicolor scegliendo i colori per cella nello spazio Lab (servono Pillow e numpy). `python tools/koala_merge.py base.kla verde.kla partenza.png uscita.kla` tiene la prima immagine Koala e prende dalla seconda solo le celle che nell'immagine di partenza sono verdi. La splash in uso, `The_Duel_Splash_ChatGPT_C64_green.kla`, è `The_Duel_Splash_ChatGPT_C64_OK.kla` (che l'utente preferisce per volto e resto dell'immagine, ma aveva i cactus marroni) con le sole celle dei cactus prese da una conversione di `The_Duel_Splash_ChatGPT_smart_vivida.png` fatta con `koala.py --bright 1.3 --sat 1.2 --bg 8`. Una riconversione completa dell'immagine è stata provata e scartata dall'utente.
- Prova senza menu: `python tools/build.py -D AUTOMODE=3` fa partire subito la partita nella modalità indicata (1 easy, 2 medium, 3 hard). Ricordarsi di ricompilare senza l'opzione alla fine.
- Schermata automatica da VICE (apre la finestra dell'emulatore, la chiude da solo dopo N cicli):
  `x64sc.exe -default -warp +sound -autostartprgmode 1 -limitcycles 15000000 -exitscreenshot build/shot.png -autostart build/theduel.prg`

VICE è in `D:\App\GTK3VICE-win64\bin` (non sul PATH): `x64sc.exe` è l'emulatore C64, `c1541.exe` crea e modifica immagini D64. Gioco originale: `x64sc.exe -autostart TheDuel.D64`; nuova versione: `x64sc.exe -autostart build\TheDuel2.d64`.

64tass non distingue maiuscole e minuscole nei nomi: `AI_DIV` e `ai_div` sono lo stesso simbolo.

## Nuova versione

- `src/theduel.asm` contiene sia l'originale sia le modifiche, dentro blocchi `.if NEWVER … .else … .endif` generati dalla tabella `PATCHES` di `tools/disasm.py`. Ogni modifica occupa esattamente i byte che sostituisce, così il resto del codice non si sposta.
- `src/newcode.asm` (scritto a mano) è incluso nello spazio libero `$1A85`–`$1F3F`: lettura del joystick 2 vera o virtuale (`joy2_read`), giocatore-computer (`ai_think`, parametri dei tre livelli nelle tabelle `ai_*` in testa al file), installazione della splash e menu (`splash_install`, `splash_menu`). Le sue variabili non stanno in pagina zero, perché il gioco a ogni round riempie di 1 tutta la pagina zero da `$10` in su.
- `src/newdata.asm` (scritto a mano) accoda da `$3000` l'immagine Koala scelta con `SPLASH_FILE`. All'avvio viene spostata: bitmap a `$6000`, matrice a `$5C00`, colori copiati a `$3000`; gli sprite della scritta del menu stanno a `$5800`.
- `src/credits.asm` (scritto a mano, incluso in coda da `newdata.asm`) contiene le sei righe corte a rotazione sotto il titolo della splash (circa 3 secondi l'una, testo giallo, dissolvenza con le rampe `cred_ramp` per il testo e `cred_ramp_sh` per l'ombra). Nel file sta dopo l'immagine; `splash_install` lo copia a `$8100` (`CREDITS_BASE`), dove gira. Stesso aspetto della scritta del menu (4 sprite bianchi + 4 neri d'ombra, doppia grandezza) e stessi 8 sprite: `menu_frame`, chiamata una volta per quadro dai cicli del menu, li imposta per il menu a metà schermo (`label_cfg`) e per i crediti a fine quadro (`cred_cfg`). Dati degli sprite a `$5A00`; carattere proprio 5x7 (`tiny_font`, solo maiuscole, cifre e `& - ( ) .`), 4 caratteri per sprite, quindi **massimo 16 caratteri per riga** (`cred_texts`): con 8 sprite per riga di schermo non ci stanno righe più lunghe con l'ombra; scelta fatta dall'utente. Le righe di lunghezza dispari si centrano con `cred_xoffs` (mezzo carattere = 6 punti). La riga fissa `SELECT GAME TYPE` (ultima di `cred_texts`) è disegnata da `cred_init` nelle righe 0–6 degli sprite del menu; la scritta della modalità sta nelle righe 10–17 degli stessi sprite. Vale solo per PAL (aspetta la riga 280).
- Agganci nel gioco: ogni `LDA $DC00` diventa `JSR joy2_read`; il ciclo principale passa da `ai_hook`; avvio e fine partita vanno a `splash_menu`. Anche il tasto RESTORE (vettore NMI `$0318`) porta a `splash_menu`: è il modo per uscire da una partita non finita (nell'originale riavviava la partita).
- Il menu si usa solo col joystick in porta 1 (su/giù o sinistra/destra per scegliere, fuoco per partire): due giocatori, oppure contro il computer easy/medium/hard. Il computer è sempre il giocatore 2 (destra). Ai livelli medium e hard (`ai_careful`) prima di sparare controlla con `ai_blocked` che il colpo non finisca su un proprio cactus (caratteri `$60`–`$6B`/`$E0`–`$EB` nelle colonne 24–29 dello schermo): medium aspetta, hard si sposta (`ai_flank`) per tirare in diagonale.
- I crediti nascosti dell'originale (`credits_text`, `$1A20`) riportano l'indirizzo postale degli autori del 1985. **Va lasciato com'è anche nella nuova versione**: è una scelta dell'utente, che lo considera una prova in più della paternità del gioco.
- `src/music.asm` (scritto a mano) sostituisce il player originale in `$08F0`–`$0C5F`: brano originale in stile spaghetti western (l'utente vuole quel suono: fischio, batteria, basso; **non** lo stile del film "High Noon"). Voce 2 = fischio (triangolare acuta, strisciata iniziale, vibrato); voce 1 = basso profondo (ottava 1) e batteria alternati: nota lunga, colpo di rumore, due note corte; tabelle `ins_*`, `acc_pattern`, `bar_root` (la campana è stata provata e scartata dall'utente; la melodia del fischio è approvata); melodia in `mel_data`, una riga per battuta. La voce 3 non va usata: serve agli spari e ai numeri casuali. La musica suona anche nel menu. Nessuna citazione di temi esistenti (Morricone, Tiomkin): sono protetti.
- Controllo della musica senza ascoltarla: registrare l'audio con `x64sc.exe -default -sounddev wav -soundarg build/music.wav -autostartprgmode 1 -limitcycles 30000000 -autostart build/theduel.prg` e analizzare le frequenze del WAV con uno script Python. Il giudizio su come suona resta dell'utente.

`build/` e `tools/64tass/` non sono nel repository. Su una macchina nuova 64tass va scaricato da SourceForge (progetto `tass64`, versione 1.60.3243) e `64tass.exe` messo in `tools/64tass/`.

L'utente preferisce ascoltare lui stesso le modifiche alla musica: compilare e lanciare il gioco, senza registrazioni e analisi audio a ogni ritocco.

## Disassemblato

- `src/theduel.asm` è **generato**: non va modificato a mano. Nomi di routine, commenti, tabelle di salto e indirizzi simbolici si aggiungono nelle tabelle in testa a `tools/disasm.py` (`ENTRIES`, `CODE_NAMES` per le routine, `NAMES` per i dati, `ZP` per le variabili in pagina zero, `HW` per registri e celle di schermo, `JUMP_TABLES`, `SYM_BYTES`, `SYM_IMM`) e poi si rigenera.
- `disasm.py` separa codice e dati seguendo il flusso dagli ingressi noti; le tabelle lette con indirizzamento indicizzato fermano il flusso (nel gioco molte tabelle stanno subito dopo un branch sempre preso).
- Il sorgente riassembla identico ma **non è ancora rilocabile**: restano indirizzi scritti come costanti (operandi immediati, puntatori in pagina zero) non ancora resi simbolici. Finché non lo sono, le modifiche vanno fatte sul posto o nello spazio libero, senza spostare il codice esistente.

## Contenuto

- `TheDuel.D64` — immagine disco 1541 standard (35 tracce, 174848 byte), nome disco `SYSTEMS`. Contiene un solo file: `THE DUEL`, PRG di 41 blocchi.
- `The_Duel.png` — immagine della schermata di gioco (duello western a due giocatori: due pistoleri ai lati, cactus e carro al centro, punteggio in basso).
- `The_Duel_Splash_*.png`, `The_Duel_*_nearest.png`, `The_Duel_Pixel_Diether.png` — varianti di una schermata splash generate con IA (ChatGPT, Gemini) e relative conversioni verso la grafica C64 (320x200). Sono prove successive, non parte del gioco originale.
- `*_OK.png` / `*.kla` — le versioni finali convertite. I `.kla` sono in formato Koala Painter (multicolor, 10003 byte, indirizzo di caricamento `$6000`):
  - `The_Duel_Splash_ChatGPT_C64_OK.kla` ↔ `The_Duel_Splash_ChatGPT_C64_OK.png`
  - `The_Duel_Splash_Gemini_smart_c.kla` ↔ `The_Duel_Splash_Gemini_smart_C64_OK.png`
- `TheDuel.ico` — icona.

## Obiettivo

Il gioco originale **non ha una schermata splash**: aggiungerne una è uno degli obiettivi del lavoro in questa cartella, ed è il motivo per cui esistono le immagini generate con IA e i file `.kla`. I Koala caricano a `$6000`, fuori dall'area occupata dal gioco (`$0801`–`$2FFF`).

Secondo obiettivo: il gioco originale si gioca **solo in 2 giocatori con 2 joystick**. Va aggiunta una modalità **contro il computer** con 3 livelli di difficoltà: easy, medium, hard.

Terzo obiettivo: **sostituire completamente la colonna sonora** originale con una nuova musica (gli autori considerano quella del 1985 da rifare).

La versione finale sarà **distribuita gratuitamente**. Vincoli che ne derivano:

- Si parte dall'originale scritto dai due fratelli, **non** dalla versione commercializzata all'epoca da Systems Editoriale (rimaneggiata con la sintesi vocale "La voce"): niente codice o materiale proveniente da quella versione.
- Musica e grafica nuove devono essere originali: nessuna citazione riconoscibile di colonne sonore o immagini altrui.

## Struttura del programma (dentro il D64)

Il PRG è interamente in linguaggio macchina 6502: circa 3200 byte di codice e 7000 di dati (di cui 4096 di grafica).

- Caricamento a `$0801`, fine a `$2FFF` (10239 byte).
- Stub BASIC di una sola riga: `65535 SYS 8000` seguito dal testo `THE DUEL  BY C&L  1985.` (preceduto da caratteri DEL che nascondono la SYS nel LIST).
- Subito dopo lo stub c'è codice di inizializzazione (reset stack, schermo spento, azzeramento e impostazione dei registri SID da una tabella a `$0880`) che salta a `$0C60`.
- I testi di titolo e crediti sono intorno a `$1990`–`$1A80`; nella parte alta (`$2000`–`$2FFF`) ci sono dati grafici.

Punti rilevati dall'analisi del binario (utili per le due modifiche):

- **Ingresso**: la `SYS 8000` porta a `$1F40`, che copia a `$8000` una finta intestazione di cartuccia (`CBM80`) e fa un reset; il reset arriva così a `$1F60`, che imposta vettori IRQ/NMI, CIA e banco VIC, copia la grafica da `$2000`–`$2FFF` a `$4000`–`$4FFF` e salta a `$0840` → `$0C60` passando dal vettore NMI. Il tasto RESTORE riavvia quindi il gioco.
- **Macchina a stati dei giocatori**: il ciclo principale (`$1060` e `$1090`) usa il fotogramma dello sprite di ciascun giocatore (`$53F8` − `$28`, `$53FA` − `$34`) come indice in una tabella di salto (`$1078`/`$1088` e `$10B4`/`$10C4`), eseguita con `JMP ($0008)`.
- **Testi**: messaggio scorrevole del titolo a `$1990` (codici schermo); a `$1A10` c'è una routine che stampa i crediti, mai richiamata dal gioco.
- **Video**: banco VIC 1 (`$4000`–`$7FFF`, `$DD00` = `$96`), schermo a `$5000` (puntatori sprite a `$53F8`–`$53FF`).
- **Giocatore sinistro**: joystick in porta 1 letto con `LDA $DC01`, sprite 0–1, proiettile sprite 6. Routine principali da `$0ED0`.
- **Giocatore destro**: joystick in porta 2 letto con `LDA $DC00`, sprite 2–3, proiettile sprite 7. Routine principali da `$0F60`.
- I joystick sono letti direttamente in molti punti (circa 11 `LDA $DC00` e 13 `LDA $DC01`, tra `$0ED0` e `$1910`), non tramite una routine unica: per il giocatore-computer la via più semplice è sostituire ogni `LDA $DC00` con una `JSR` (stessi 3 byte) a una routine che restituisce in A il joystick vero oppure quello "virtuale" calcolato dall'IA.
- **Musica**: il player è la routine IRQ a `$08F0` (vettore `$0314` impostato a `$1F60` circa, uscita con `JMP $EA7E`), e con le sue tabelle occupa `$08F0`–`$0C5F`. Usa due voci:
  - voce 1: giro di 8 note in loop (frequenze in `$0918` basso / `$0920` alto), una nota ogni 10 interrupt, forma d'onda `$41`;
  - voce 2: melodia di 253 note lette all'indietro da tre tabelle parallele — durate `$0960`, frequenza bassa `$0A60`, frequenza alta `$0B60` — con controllo `$25`/`$24`;
  - contatori in pagina zero `$04`–`$07`, valori iniziali del SID copiati da `$0880` (29 byte) a `$D400`.
  - La voce 3 non è usata dalla musica: serve al gioco (vedi casualità), quindi una nuova musica deve restare sulle voci 1 e 2 oppure va verificato prima l'uso della voce 3.
- **Casualità**: il gioco usa già l'oscillatore 3 del SID (`$D41B`) come generatore casuale.
- **Spazio libero per nuovo codice**: `$1A85`–`$1F3F` (1211 byte a zero), più `$3000`–`$3FFF` dopo la fine del programma (da `$4000` c'è la memoria video del gioco).
- Il codice è pieno di `NOP` di riempimento e le routine sono allineate a indirizzi "tondi": c'è margine per piccole patch sul posto.

## Regole del gioco (ricavate dal codice)

- Si gioca al meglio dei 9 punti; i punteggi sono in `$02` (giocatore 1, sinistra) e `$03` (giocatore 2, destra). Ogni round finisce quando uno dei due viene ucciso.
- Lo **stato** di ogni giocatore coincide con il fotogramma del suo sprite (`$53F8` per G1, valori `$28`–`$2F`; `$53FA` per G2, valori `$34`–`$3B`): normale, mira dritta/alta/bassa, pistola scarica, caricamento, colpito, a terra.
- Si parte con la **pistola scarica**: ogni pressione del fuoco carica un colpo, fino a 6. Finiti i colpi si ricarica allo stesso modo.
- Con la pistola carica: tenendo premuto il fuoco si mira (su/giù scelgono la direzione, e non ci si muove), al rilascio parte il colpo. Un solo proiettile in volo per giocatore (sprite 6 per G1, sprite 7 per G2); con mira alta o bassa il proiettile si sposta anche in verticale.
- Colpo **al corpo**: l'avversario muore e chi ha sparato fa un punto. Colpo **alle gambe**: l'avversario è ferito, le gambe diventano rosse e il suo ritardo di movimento (`$10` per G1, `$11` per G2) raddoppia.
- I 6 **cactus** fermano i proiettili; ognuno regge alcuni colpi (contatori da `$0A`), cambia colore e poi sparisce. Il **carro** (sprite 4–5) sale ogni tanto lungo il centro e ferma i proiettili.
- Il giocatore a terra preme il fuoco per il round successivo; a 9 punti scorre il testo dei crediti e il fuoco riavvia la partita.

## Come lavorarci

- Il gioco si esegue montando `TheDuel.D64` in un emulatore C64 (es. VICE): `LOAD"THE DUEL",8` poi `RUN`. Nessun emulatore è configurato in questa cartella.
- Per ispezionare o estrarre il PRG dal D64 basta uno script Python (tracce 1–17 da 21 settori, 18–24 da 19, 25–30 da 18, 31–35 da 17; directory a traccia 18 settore 1; il file inizia a traccia 17 settore 0).
- `TheDuel.D64` è l'unica copia del gioco originale: non modificarlo sul posto, lavorare sempre su una copia.
