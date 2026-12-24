# Ping Pong — x86 Assembly

**Live demo:** [https://fahadjavaid114.github.io/PingPong-x86-Assembly/](https://fahadjavaid114.github.io/PingPong-x86-Assembly/)

A two-player retro Pong game originally developed for the Computer Organization and Assembly Language (COAL) course by **Fahad Javaid and M. Saad**. It is implemented in NASM-style 16-bit x86 assembly, targets DOS as a flat `.COM` executable, and renders the game directly to VGA-compatible text video memory.

## Features

- Two local players, each controlling a three-cell paddle.
- Diagonal ball movement with top/bottom wall reflection and paddle collisions.
- First player to score three points wins.
- Visible player scores, pause/resume controls, and a final winner screen.
- BIOS keyboard/timing services, DOS program termination, and direct memory-mapped text rendering.

## Controls

| Action | Key |
| --- | --- |
| Player 2, left paddle up/down | W / S |
| Player 1, right paddle up/down | Up / Down arrows |
| Pause or resume | Space |
| Quit | Escape |

After a player wins, the result remains visible until a key is pressed.

## Browser edition

The static browser edition runs the **same 16-bit assembly source** in DOSBox through the [js-dos emulators API](https://js-dos.com/emulators.html). The JavaScript wrapper displays the emulator's VGA framebuffer and sends the original keyboard events. It is not a rewritten JavaScript game. Both players share a keyboard or the on-screen controls. No audio or network play is included.

Build and serve it locally with NASM 2.16+ and Python 3:

```sh
python web/build_bundle.py
python -m http.server 8080 --directory web
```

Open `http://localhost:8080/`, click **Start game**, then focus the screen. Press Escape or click Quit to end the session. Restart begins a new match. The generated `web/pong.jsdos` archive contains only the compiled PONG.COM and a DOSBox configuration. For GitHub Pages, publish the three website files and generated bundle on a static branch; source remains on `main`.

The pinned external emulator dependency is version 8.5.3, loaded from jsDelivr; its [upstream source and GPL-2.0 license](https://github.com/js-dos/emulators) remain available. The browser wrapper requires the emulator's JavaScript evaluation mechanism for Emscripten-generated code; its Content Security Policy restricts the allowed script and connection origins, and the main external script is integrity-checked. No music, third-party game files, account, personal data, or persistent session storage is used.

## Local run setup

Clone the repository (or download its ZIP and open the extracted folder):

```sh
git clone https://github.com/fahadjavaid114/PingPong-x86-Assembly.git
cd PingPong-x86-Assembly
```

You need NASM and a DOS environment or emulator such as DOSBox. This is not a native contemporary Windows executable.

From the repository root, build with a contemporary NASM installation:

```sh
make
```

Or assemble directly:

```sh
nasm -f bin -o pong.com src/pong.asm
```

Open DOSBox, mount the directory containing the generated `PONG.COM`, then run the game. For example, if the working binary is in a folder named build:

```text
mount c /absolute/path/to/build
c:
pong.com
```

Substitute your actual path. A Windows DOSBox path may look like `mount c C:\path\to\build`.

## Implementation

The game uses an 80×25 text screen at segment `B800h`. Each text cell occupies two bytes (character and color). The ball and paddles are represented by byte offsets into that screen.

- `int 16h` reads keyboard scan codes.
- `int 15h` supplies the BIOS delay.
- `int 10h` selects text mode.
- `int 21h` terminates the DOS process.

The recovered implementation has been maintained to use explicit signed horizontal/vertical motion for collisions and safe interior paddle bounds. Score updates and movement are computed independently of rendered colors.

## Deterministic guest self-test

```sh
make selftest
```

Alternatively:

```sh
nasm -DSELF_TEST=1 -f bin -o selftest.com src/pong.asm
```

Run the resulting `SELFTEST.COM` in a separate writable DOSBox-mounted test directory. The test exercises the original game's maintained initialization and movement routines directly, then writes `RESULT.TXT` with PASS or FAIL and exits.

**Verified:** NASM 0.98.38 inside DOSBox 0.74 assembled both game and test binaries successfully. The deterministic guest test returned PASS for initialization, wall reflections, paddle hits, missed-ball scoring, paddle movement boundaries, and pause/resume state. The normal game binary assembled successfully; a complete interactive two-player match was not tested.

## Files

```
src/pong.asm       Main 8086 assembly game
tests/selftest.inc Deterministic guest test routines
Makefile           Game/self-test build targets
```

The original source was recovered from the standalone assembly file accompanying the course submission. Its private student identifiers were removed before the first repository commit. Subsequent commits record current recovery, correctness and testing work rather than presenting an invented historical coursework timeline. Original submission documents, recordings, executables, and third-party emulator/assembler binaries are not included.
