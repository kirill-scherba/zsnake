# Architecture

## Separation of concerns

The game simulation owns the board (24 × 18), snake body (a fixed-capacity array), direction, queued turn, optional food, score, state and deterministic PRNG. It does not import raylib, use the wall clock, allocate heap memory, or depend on a display.

The raylib frontend samples keyboard input at frame rate, accumulates elapsed time and advances the simulation at its own fixed-per-score tick interval. The renderer reads state, never changes it. One turn is accepted per tick; reversal is rejected. When a snake does not grow, its previous tail cell is available on the next step.

Food selection walks free cells and picks one via a seeded xorshift64 generator, so placement terminates even when there is only one free tile. The score rises by ten on each food pickup. On a full board, food becomes null and the state changes to won. Session best is kept in memory only.

## C interop

raylib 5.5 is compiled as a static C library using CMake. The Zig build generates binding declarations from the public header via `zig translate-c` instead of maintaining handwritten declarations. This also accommodates the server's Zig 0.17.1, which rejected the former `@cImport` builtin. The Makefile links the native binary against the required X11, OpenGL and libc libraries.

## Test strategy

`make test` exercises initialization, seed reproducibility, reversal prevention, movement, eating and growth, collision with a wall, entering a departing tail, self-collision, and full-board win. Tests run without a GUI.

`make smoke` uses Xvfb and software OpenGL to run the real graphics frontend. A scripted game state is rendered and its screenshot saved. This is a startup/render test, not a complete interactive UI test. Human play-testing still matters.

`make preview` exports a board image via raylib CPU Image API without creating a graphics context. This is separate from the real window smoke test and uses the same deterministic scripted state. It was successfully run on the headless server.

## Scope

Linux desktop, Windows x86-64 and macOS arm64/x86_64 are configured build targets; Windows and macOS graphical play-testing remains manual. No persisted scores, audio, multiplayer, mobile, or WebAssembly build yet. We deliberately keep the experiment compact and avoid bringing in a game engine.
