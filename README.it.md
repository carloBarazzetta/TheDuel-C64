# The Duel

*[Read in English](README.md)* · **Sito web: [ethea.it/docs/theduelc64](https://ethea.it/docs/theduelc64/)** — la storia del gioco, istruzioni e download

Un duello western per **Commodore 64**, scritto nel 1985 da due fratelli, Carlo e Lorenzo Barazzetta (C&L), e rinnovato nel 2026 con una schermata iniziale, un avversario guidato dal computer e una nuova colonna sonora.

<p>
  <img src="screenshots/splash.png" width="384" alt="Schermata iniziale e menu del tipo di gioco">
  <img src="screenshots/game.png" width="384" alt="Il gioco">
</p>

## La storia

Abbiamo scritto The Duel in linguaggio macchina 6502 nel 1985, da ragazzi, su un Commodore 64. Il gioco fu poi concesso in licenza a un editore italiano, che lo pubblicò su cassetta in una versione rimaneggiata.

Un sorgente assembler non è mai esistito: il gioco lo abbiamo scritto a mano, direttamente in linguaggio macchina, in un editor fatto da noi. Quarant'anni dopo avevamo solo un'immagine disco. Questo progetto parte da quel disco, con la **nostra versione originale** del gioco. Il programma è stato disassemblato fino a riottenere un sorgente che, riassemblato, dà una copia identica byte per byte all'originale del 1985; le novità sono state aggiunte sopra quel sorgente.

## Le novità della versione 2026

- **Schermata iniziale** con un menu per scegliere il tipo di gioco.
- **Partita contro il computer**, con tre livelli di difficoltà: easy, medium e hard. L'originale si giocava solo in due, con due joystick.
- **Nuova colonna sonora** in stile spaghetti western: una melodia fischiata su basso e batteria.
- Una **demo**, computer contro computer, parte da sola dopo 30 secondi di menu.
- Il tasto **RESTORE** riporta al menu in qualsiasi momento.

Il gioco vero e proprio — grafica, regole e giocabilità — è quello del 1985, intatto.

## Come si gioca

Due pistoleri si affrontano in un campo con sei cactus; ogni tanto un carro attraversa il centro. Vince la partita chi arriva per primo a **9 punti**.

- Il giocatore di sinistra usa il joystick in **porta 1**. Nella partita a due il giocatore di destra usa il joystick in **porta 2**; contro il computer, il computer è il giocatore di destra.
- Si parte con la **pistola scarica**: ogni pressione del fuoco carica un colpo, fino a sei.
- Con la pistola carica, **tieni premuto il fuoco per mirare** (su e giù scelgono un tiro alto o basso) e **rilascialo per sparare**. Mentre miri non puoi muoverti, e puoi avere un solo proiettile in volo.
- Un colpo al **corpo** uccide l'avversario e vale un punto. Un colpo alle **gambe** lo ferisce: si muove a velocità dimezzata per il resto del round.
- I **cactus** fermano i proiettili, ma ognuno regge solo alcuni colpi prima di sparire. Anche il **carro** ferma i proiettili.
- Il giocatore colpito preme il fuoco per iniziare il round successivo.

Nel menu, muovi il joystick in porta 1 per scegliere `HUMAN - HUMAN`, `HUMAN - AI EASY`, `HUMAN - AI MEDIUM` o `HUMAN - AI HARD`, e premi il fuoco per partire.

## Come avviarlo

Serve un Commodore 64 o un emulatore come [VICE](https://vice-emu.sourceforge.io/). La nuova versione è fatta per macchine **PAL**.

- `TheDuel.D64` è il disco originale del 1985: `LOAD"THE DUEL",8` e poi `RUN`.
- La nuova versione si compila dal sorgente come `build/TheDuel2.d64` (vedi sotto) e si carica allo stesso modo.

## Compilare dal sorgente

Servono Python 3, l'assembler [64tass](https://sourceforge.net/projects/tass64/) (`64tass.exe` va messo in `tools/64tass/`) e `c1541` di VICE (la variabile d'ambiente `VICE_BIN` deve indicare la cartella che lo contiene).

```
python tools/build.py
```

Lo script assembla prima l'originale e controlla che sia identico al programma contenuto in `TheDuel.D64`, poi assembla la nuova versione in `build/theduel.prg` e crea l'immagine disco `build/TheDuel2.d64`.

### Cosa c'è nel repository

| Percorso | Contenuto |
| --- | --- |
| `TheDuel.D64` | L'immagine disco originale del 1985 |
| `src/theduel.asm` | Disassemblato dell'originale, con le modifiche della nuova versione nei blocchi `.if NEWVER` (generato da `tools/disasm.py`) |
| `src/newcode.asm` | Giocatore-computer, schermata iniziale e menu |
| `src/music.asm` | Nuova colonna sonora e relativo player |
| `src/credits.asm` | Scritte a rotazione della schermata iniziale |
| `The_Duel_Splash.kla` | Immagine iniziale in formato Koala Painter |
| `tools/` | Disassemblatore, script di compilazione e strumenti di conversione delle immagini |

I commenti del sorgente e i messaggi degli strumenti sono in inglese.

## Crediti

- Gioco originale (1985): Carlo e Lorenzo Barazzetta.
- Versione 2026: Carlo Barazzetta. Il disassemblato, il nuovo codice e la nuova musica sono stati realizzati con [Claude Code](https://claude.com/claude-code); l'immagine iniziale è stata generata con strumenti di IA e convertita nella grafica del C64.

## Licenza

Copyright 1985, 2026 Carlo e Lorenzo Barazzetta.

Distribuito con licenza [Apache 2.0](LICENSE).
