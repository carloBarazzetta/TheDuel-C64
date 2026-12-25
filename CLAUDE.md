# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this folder is

Renewal project for **The Duel**, a Commodore 64 game written in 1985 by Carlo and Lorenzo Barazzetta (C&L). An assembly source **never existed** (do not write that it was lost): the authors, who had learned on the Amico 2000, hand-assembled the game and typed the bytes into an editor of their own, and drew the sprites on squared paper. So work is done on the disassembly obtained from the disk image. The repository is on GitHub: `carloBarazzetta/TheDuel-C64` (private while in progress, to be made public once finished). The user works in Italian; everything in the repository (source comments, tool messages, documentation) is in English.

## Commands

Python must be invoked with its full path (see the user's global instructions).

- `python tools/disasm.py [--report]` — regenerates `src/theduel.asm` (64tass syntax) and `original/theduel.prg` from `TheDuel.D64`. With `--report` it lists the areas treated as data.
- `python tools/build.py [-D NAME=VALUE]` — assembles with 64tass (`tools/64tass/64tass.exe`, version 1.60). First with `NEWVER=0`, checking that the result is byte-for-byte identical to the original; then with `NEWVER=1` it produces the new version `build/theduel.prg`, the listing `build/theduel.lst` and the disk image `build/TheDuel2.d64`. Run it after every change. It fails on the disk step if VICE still has `build/TheDuel2.d64` open: the user must close VICE first.
- `python tools/koala.py picture.png output.kla [--preview preview.png] [--dither N] [--sat F] [--bright F] [--bg N]` — converts a picture to multicolor Koala, picking the colours per cell in Lab space (requires Pillow and numpy). `python tools/koala_merge.py base.kla green.kla source.png output.kla` keeps the first Koala picture and takes from the second only the cells that are green in the source picture. The splash in use, `The_Duel_Splash.kla`, is the earlier conversion kept locally in `TestImages/` (the `..._C64_OK.kla` file) (which the user prefers for the face and the rest of the picture, but which had brown cacti) with only the cactus cells taken from a conversion of `The_Duel_Splash_source.png` made with `koala.py --bright 1.3 --sat 1.2 --bg 8`. A full reconversion of the picture was tried and rejected by the user.
- Testing without the menu: `python tools/build.py -D AUTOMODE=3` starts the match right away in the given mode (1 easy, 2 medium, 3 hard). Remember to rebuild without the option afterwards.
- Demo for captures: `python tools/build.py -D DEMOWAIT=150` makes the demo start after 3 seconds of menu instead of 30. Rebuild without the option afterwards.
- `python tools/capture.py program.prg output.gif --skip N --frames N [--every N] [--crop] [--keep N:file.png]` — starts the program in VICE and, through the remote monitor (port 6510, breakpoint on the music interrupt `$08F0` as a 60 Hz clock), takes a sequence of screenshots and builds an animated GIF. No warp mode (frames would repeat); monitor numbers are hex. Used for the pictures of the web site, which is a separate VitePress project in `D:\ETHEA\DocEthea\VitePress\TheDuelC64` (it also holds copies of the two disk images: copy `build/TheDuel2.d64` there again as `docs/public/TheDuel-2026.D64` after changing the game).
- Videos with sound (made for the user's Batocera bartop, as game previews): `capture.py ... --png-dir folder --wav file.wav` records pictures and sound **in the same run** (two runs play two different matches) and writes `frames.txt` with the real duration of every frame, because the music interrupt is not a steady clock (it stops for about 3 seconds while a round is set up); the WAV starts about 3 seconds after the start of the machine. Then ffmpeg (the one inside the Python package `imageio_ffmpeg`): `-f concat -i folder/frames.txt -ss OFFSET -i file.wav ... -vf fps=30`, H.264 baseline 384x272 and AAC mono like the other previews there. `python tools/build.py -D ORIGLOOK=1` builds, for captures only, the 1985 game playing by itself: no splash, 1985 music, the computer on both sides. The bartop is reached over SSH, never through its network share (over Wi-Fi it hangs when it has to send data): notes and tools (`batocera_ssh.py`, `batocera_upload.py`) are in `D:\Downloads\Retrogaming` (see its `CLAUDE.md`); the files installed there are kept in `build/batocera/`.
- Automatic screenshot from VICE (opens the emulator window and closes it by itself after N cycles):
  `x64sc.exe -default -warp +sound -autostartprgmode 1 -limitcycles 15000000 -exitscreenshot build/shot.png -autostart build/theduel.prg`

VICE is in `D:\App\GTK3VICE-win64\bin` (not on the PATH; `tools/build.py` reads the folder from the `VICE_BIN` environment variable, with that path as default): `x64sc.exe` is the C64 emulator, `c1541.exe` creates and edits D64 images. Original game: `x64sc.exe -autostart TheDuel.D64`; new version: `x64sc.exe -autostart build\TheDuel2.d64` (or `run.cmd`). In VICE the RESTORE key is F12 with the Italian keymap.

64tass symbol names are case-insensitive: `AI_DIV` and `ai_div` are the same symbol.

## New version

- `src/theduel.asm` holds both the original and the changes, inside `.if NEWVER … .else … .endif` blocks generated from the `PATCHES` table in `tools/disasm.py`. Each change takes up exactly the bytes it replaces, so the rest of the code does not move.
- `src/newcode.asm` (hand-written) is included in the free space `$1A85`–`$1F3F`: real or virtual joystick 2 read (`joy2_read`), computer player (`ai_think`, parameters of the three levels in the `ai_*` tables at the top of the file), splash installation and menu (`splash_install`, `splash_menu`). Its variables are not in zero page, because at every round the game fills the whole zero page from `$10` upwards with 1.
- `src/newdata.asm` (hand-written) appends from `$3000` the Koala picture chosen with `SPLASH_FILE`. At startup it is moved: bitmap to `$6000`, matrix to `$5C00`, colours copied to `$3000`; the menu label sprites are at `$5800`.
- `src/credits.asm` (hand-written, included at the end by `newdata.asm`) holds the six short lines that rotate under the splash title (about 3 seconds each, yellow text, fading with the colour ramps `cred_ramp` for the text and `cred_ramp_sh` for the shadow). In the file it comes after the picture; `splash_install` copies it to `$8100` (`CREDITS_BASE`), where it runs. Same look as the menu label (4 text sprites + 4 black shadow sprites, double size) and the same 8 sprites: `menu_frame`, called once per frame by the menu loops, sets them up for the menu at mid screen (`label_cfg`) and for the credits at the end of the frame (`cred_cfg`). Sprite data at `$5A00`; own 5x7 font (`tiny_font`, upper case, digits and `& - ( ) .` only), 4 characters per sprite, so **at most 16 characters per line** (`cred_texts`): with 8 sprites per raster line longer lines with a shadow do not fit; this was the user's choice. Odd-length lines are centred with `cred_xoffs` (half a character = 6 pixels). The fixed line `SELECT GAME TYPE` (in `cred_texts` after the rotating lines; colour `CAPTION_COLOR`, the user has been trying several) is drawn by `cred_init` into rows 0–6 of the menu sprites; the mode label (`HUMAN - HUMAN`, `HUMAN - AI EASY/MEDIUM/HARD`, the last four lines of `cred_texts`, same thin font, drawn by `draw_label`) is in rows 10–16 of the same sprites, and `menu_frame` switches the sprite colour between the two. `<>` in those texts is a two-cell dash that stands for ` - `, needed to fit `HUMAN - AI MEDIUM` in 16 characters. In the file this block reaches past `$5C00`, where the splash matrix gets copied: `splash_install` therefore copies this block to `$8100` **first** (copying it last garbled the menu sprites once). The end-of-match scroller (`scroll_next`, text `scroll_long`, `$fe`/`$fd` = the two scores, `$ff` = end) also lives here: it replaces the original 128-character text through the patch at `$1960`; `-D SCROLLTEST=1` makes it run from the start of a match for testing. PAL only (it waits for raster line 280).
- `src/ai.asm` (hand-written) is the computer player. It is included **twice**, each time inside a `.block` that defines the side with constants (`SIDE`, `OWN_*`, `OPP_*`, `CACTUS_COL`): `p2ai` in `newcode.asm` for player 2, `p1ai` in `credits.asm` (at `$8100`) for player 1, who is driven by the computer only in the demo. Its variables are per block (`p2ai.ai_joy`...); the level tables and `ai_random` are shared in `newcode.asm`. The free space `$1A85`–`$1F3F` is limited: the splash menu code (`splash_menu`) was moved to the `$8100` block in `credits.asm` to make room, and new code should go there too.
- Demo (in `credits.asm`): `menu_tick` counts `DEMOWAIT` frames of idle menu, then starts a match with `demo_on` = 1, both players driven by the computer at medium level (`DEMO_P1_LEVEL`, `DEMO_P2_MODE`; hard against hard never ends). `demo_hook`, called at every pass of the main loop, goes back to `splash_menu` when a player is down or fire is pressed on either port; `demo_off` (from `cred_init`) restores the menu choice. Every `LDA $DC01` is `JSR joy1_read`. When the computer is down in a normal game, `p2_down_joy` lets the human press fire, and presses it by itself after about 5 seconds (`DOWN_AUTO`). Asked by the user.
- Random wandering (`ai_wander`, rate per level in `ai_wanderp`): every now and then the computer moves up or down at random for about half a second, and the levels that do not shoot diagonally wander off when their line of fire is blocked by their own cactus. Asked by the user: two computers mirrored each other and could stand still for ever, and the hard level only reacted to the opponent.
- Diagonal plan (`ai_plan`, chance per level in `ai_diagplan`: never for easy, 1 in 4 for medium, 1 in 2 for hard; chosen again after every shot and every wander): instead of lining up, the computer moves away from the opponent's line, on the side where it already is, until a diagonal shot is possible; it gives up at the field edge. Asked by the user, who saw that the computer never used diagonal shots.
- Hooks in the game: every `LDA $DC00` becomes `JSR joy2_read`; the main loop goes through `ai_hook`; startup and end of match go to `splash_menu`. The RESTORE key (NMI vector `$0318`) also leads to `splash_menu`: it is the way to leave an unfinished match (in the original it restarted the match).
- The menu is used only with the joystick in port 1 (up/down or left/right to choose, fire to start): two players, or against the computer easy/medium/hard. The computer is always player 2 (right). At the medium and hard levels (`ai_careful`), before shooting it checks with `ai_blocked` that the bullet would not hit one of its own cacti (characters `$60`–`$6B`/`$E0`–`$EB` in screen columns 24–29): medium waits, hard moves (`ai_flank`) to shoot diagonally. The computer also moves horizontally (`ai_horiz`, mask `ai_hmask` applied in `joy2_read`; player 2 can move between sprite X `$0C` and `$3A`, Y `$32` and `$CA`): with a loaded gun it advances as far as `ai_xmin` allows for the level, while reloading or dodging it backs off. When dodging (`ai_dodge_check`) it goes up or down, whichever is shorter, unless the field edge leaves no room on that side; the hard level also predicts where a diagonal bullet will arrive (`ai_bullet_y`). These were requested by the user after play-testing: the computer used to get trapped at the bottom edge.
- The authors' names were always shown by the game: the 1985 end-of-match scroller reads `C&L PRESENTS: THE DUEL WRITTEN BY CARLO & LORENZO BARAZZETTA. MADE IN ITALY 1985.`, and the user cares about the "Made in Italy". Do not describe the credits as hidden or never shown in texts for the public.
- The second credits text of the original (`credits_text`, `$1A20`; from the analysis, its print routine is not called) contain the authors' 1985 postal address. **It must be left as it is in the new version too**: this is the user's choice, who regards it as further proof of authorship.
- `src/music.asm` (hand-written) replaces the original player at `$08F0`–`$0C5F`: an original tune in spaghetti western style (the user wants that sound: whistle, drum, bass; **not** the style of the film "High Noon"). Voice 2 = whistle (high triangle wave, initial scoop, vibrato); voice 1 = deep bass (octave 1) and drum alternating: long note, noise hit, two short notes; tables `ins_*`, `acc_pattern`, `bar_root` (a bell was tried and rejected by the user); melody in `mel_data`, one line per bar. The user has approved melody, accompaniment and tempo (`TEMPO = 10`). Voice 3 must not be used: the game needs it for the shots and the random numbers. The music also plays in the menu. No quotes of existing themes (Morricone, Tiomkin): they are protected.
- Checking the music without listening to it: record the audio with `x64sc.exe -default -sounddev wav -soundarg build/music.wav -autostartprgmode 1 -limitcycles 30000000 -autostart build/theduel.prg` and analyse the frequencies of the WAV with a Python script. How it sounds is for the user to judge.

`build/` and `tools/64tass/` are not in the repository. On a new machine 64tass must be downloaded from SourceForge (project `tass64`, version 1.60.3243) and `64tass.exe` placed in `tools/64tass/`.

The user prefers to listen to music changes himself: build and launch the game, without audio recordings and analysis at every tweak.

## Disassembly

- `src/theduel.asm` is **generated**: do not edit it by hand. Routine names, comments, jump tables and symbolic addresses are added in the tables at the top of `tools/disasm.py` (`ENTRIES`, `CODE_NAMES` for routines, `NAMES` for data, `ZP` for zero page variables, `HW` for registers and screen cells, `JUMP_TABLES`, `SYM_BYTES`, `SYM_IMM`), then the file is regenerated.
- `disasm.py` separates code and data by following the flow from the known entry points; tables read with indexed addressing stop the flow (in the game many tables come right after an always-taken branch).
- The source reassembles identically but **is not relocatable yet**: some addresses are still written as constants (immediate operands, zero page pointers) and have not been made symbolic. Until they are, changes must be made in place or in the free space, without moving the existing code.

## Contents

- `TheDuel.D64` — standard 1541 disk image (35 tracks, 174848 bytes), disk name `SYSTEMS`. It holds a single file: `THE DUEL`, a 41-block PRG.
- `The_Duel_Splash.kla` — the splash picture used by the build, in Koala Painter format (multicolor, 10003 bytes, load address `$6000`).
- `The_Duel_Splash_source.png` — the AI-generated picture (320x200) the splash was converted from.
- `TestImages/` — **not in the repository** (git-ignored, local only): all the other splash attempts and conversions, the earlier `.kla` files and a picture of the game screen. The user does not want the names of the AI tools used for the pictures to appear in the repository's file names.
- `screenshots/` — screenshots used by the READMEs (`splash.png`, `game.png`), captured from VICE with `-exitscreenshot`.
- `README.md` (English) and `README.it.md` (Italian) — keep the two in step when changing either. `LICENSE` — Apache 2.0, chosen by the user.
- `TheDuel.ico` — icon.

## Goals

The original game **has no splash screen**: adding one is one of the goals of this work, and the reason the AI-generated pictures and the `.kla` files exist. Koala files load at `$6000`, outside the area used by the game (`$0801`–`$2FFF`).

Second goal: the original game is **two players with two joysticks only**. A mode **against the computer** is added, with 3 difficulty levels: easy, medium, hard.

Third goal: **replace the original soundtrack completely** with new music (the authors consider the 1985 one in need of a redo).

The final version will be **distributed for free**. Constraints that follow:

- The starting point is the original written by the two brothers, **not** the version sold at the time by Systems Editoriale (reworked with the "La voce" speech synthesis): no code or material from that version.
- New music and graphics must be original: no recognisable quotes of other people's soundtracks or pictures.

## Program structure (inside the D64)

The PRG is entirely 6502 machine code: about 3200 bytes of code and 7000 of data (4096 of which are graphics).

- Loads at `$0801`, ends at `$2FFF` (10239 bytes).
- One-line BASIC stub: `65535 SYS 8000` followed by the text `THE DUEL  BY C&L  1985.` (preceded by DEL characters that hide the SYS in LIST).
- Right after the stub there is initialisation code (stack reset, screen off, SID registers cleared and set from a table at `$0880`) that jumps to `$0C60`.
- Title and credits texts are around `$1990`–`$1A80`; the upper part (`$2000`–`$2FFF`) holds graphics data.

Findings from the analysis of the binary:

- **Entry**: `SYS 8000` leads to `$1F40`, which copies a fake cartridge header (`CBM80`) to `$8000` and resets; the reset thus reaches `$1F60`, which sets the IRQ/NMI vectors, CIA and VIC bank, copies the graphics from `$2000`–`$2FFF` to `$4000`–`$4FFF` and jumps to `$0840` → `$0C60` through the NMI vector. In the original the RESTORE key therefore restarts the game.
- **Player state machine**: the main loop (`$1060` and `$1090`) uses the sprite frame of each player (`$53F8` − `$28`, `$53FA` − `$34`) as an index into a jump table (`$1078`/`$1088` and `$10B4`/`$10C4`), executed with `JMP ($0008)`.
- **Texts**: scrolling title message at `$1990` (screen codes); at `$1A10` there is a routine that prints the credits, never called by the game.
- **Video**: VIC bank 1 (`$4000`–`$7FFF`, `$DD00` = `$96`), screen at `$5000` (sprite pointers at `$53F8`–`$53FF`).
- **Left player**: joystick in port 1 read with `LDA $DC01`, sprites 0–1, bullet sprite 6. Main routines from `$0ED0`.
- **Right player**: joystick in port 2 read with `LDA $DC00`, sprites 2–3, bullet sprite 7. Main routines from `$0F60`.
- The joysticks are read directly in many places (12 `LDA $DC00` and about 13 `LDA $DC01`, between `$0ED0` and `$1910`), not through a single routine: for the computer player every `LDA $DC00` is replaced by a `JSR` (same 3 bytes) to a routine that returns in A either the real joystick or the "virtual" one computed by the AI.
- **Original music**: the player is the IRQ routine at `$08F0` (vector `$0314` set around `$1F60`, exit with `JMP $EA7E`), and with its tables it takes up `$08F0`–`$0C5F`. It uses two voices:
  - voice 1: looping 8-note pattern (frequencies at `$0918` low / `$0920` high), one note every 10 interrupts, waveform `$41`;
  - voice 2: 253-note melody read backwards from three parallel tables — durations `$0960`, frequency low `$0A60`, frequency high `$0B60` — with control `$25`/`$24`;
  - counters in zero page `$04`–`$07`, initial SID values copied from `$0880` (29 bytes) to `$D400`.
  - Voice 3 is not used by the music: the game needs it (see randomness), so any new music must stay on voices 1 and 2.
- **Randomness**: the game uses SID oscillator 3 (`$D41B`) as its random generator.
- **Free space for new code**: `$1A85`–`$1F3F` (1211 zero bytes), plus memory after the end of the program (from `$4000` there is the game's video memory; `$8100` upwards is free RAM).
- The code is full of padding `NOP`s and the routines are aligned to "round" addresses: there is room for small in-place patches.

## Game rules (derived from the code)

- A match is played to 9 points; the scores are in `$02` (player 1, left) and `$03` (player 2, right). Each round ends when one of the two is killed.
- The **state** of each player is the frame of their sprite (`$53F8` for P1, values `$28`–`$2F`; `$53FA` for P2, values `$34`–`$3B`): normal, aiming straight/up/down, gun empty, loading, hit, down.
- You start with an **empty gun**: each fire press loads one bullet, up to 6. When the bullets run out you reload the same way.
- With a loaded gun: holding fire aims (up/down choose the direction, and you do not move), releasing it shoots. Only one bullet in flight per player (sprite 6 for P1, sprite 7 for P2); when aiming up or down the bullet also moves vertically.
- **Body** hit: the opponent dies and the shooter scores a point. **Leg** hit: the opponent is wounded, the legs turn red and their movement delay (`$10` for P1, `$11` for P2) doubles.
- The 6 **cacti** stop bullets; each one takes a few hits (counters from `$0A`), changes colour and then disappears. The **wagon** (sprites 4–5) moves up the middle every now and then and stops bullets.
- The player who is down presses fire for the next round; at 9 points the credits text scrolls and fire restarts the match.

## Working on it

- To inspect or extract the PRG from the D64 a Python script is enough (tracks 1–17 have 21 sectors, 18–24 have 19, 25–30 have 18, 31–35 have 17; directory at track 18 sector 1; the file starts at track 17 sector 0). `tools/opcodes.py` has `read_prg_from_d64`.
- `TheDuel.D64` is the only copy of the original game: never modify it in place, always work on a copy.
