# zsnake

**A small native Snake-style game, built in Zig with raylib.**

Part of the zstudy series: learn Zig by building real programs. Rather than compare programming languages, this project explores Zig's C interoperability, a deterministic game simulation, and graphics testing on a headless server.

![Architecture: deterministic Zig core and raylib frontend](docs/assets/architecture.svg)

![Headless board preview produced by raylib CPU image operations](docs/assets/board-preview.png)

Headless board preview — generated from a scripted game state, not a window screenshot.

## Play

Collect the amber sparks, grow, and avoid the walls and the snake's body. Each spark gives 10 points and gradually increases the pace. The board is 24 × 18 cells; a full board is a win.

| Key | Action |
| --- | --- |
| Arrow keys / WASD | Turn |
| P | Pause / resume |
| R | Restart |
| Esc | Exit |

## Build on Linux

Tested with Zig 0.17.1 and raylib 5.5 on Arch Linux (x86-64).

Requirements: Zig, Git, Make, CMake, a C compiler, OpenGL and X11 development libraries. On Ubuntu:

```sh
sudo apt install build-essential cmake git pkg-config libgl1-mesa-dev \
  libx11-dev libxrandr-dev libxi-dev libxcursor-dev libxinerama-dev \
  libtinfo-dev libasound2-dev libwayland-dev libxkbcommon-dev
```

Install Zig separately from [ziglang.org](https://ziglang.org/download/). Then:

```sh
make build
make run
```

The Makefile builds raylib 5.5 locally in ignored .deps/ and generates Zig declarations from raylib.h with `zig translate-c`. The native executable is `zig-out/bin/zsnake`; it dynamically links the host's Linux graphics/system libraries.

## Release builds

GitHub Actions runs only when a version tag matching `v*` is pushed, not on ordinary commits or pull requests. After all four platform builds and their configured checks succeed, the workflow creates a GitHub Release with the binaries and SHA-256 checksums. For example:

```sh
git tag -a v0.1.0 -m "zsnake v0.1.0"
git push origin v0.1.0
```

## Download

Get the latest binaries from [GitHub Releases](https://github.com/kirill-scherba/zsnake/releases/latest). Choose the file for your platform:

- Linux x86-64: `zsnake-linux-x86_64.tar.gz`
- Windows x86-64: `zsnake-windows-x86_64.exe`
- macOS Apple Silicon: `zsnake-macos-arm64.tar.gz`
- macOS Intel: `zsnake-macos-x86_64.tar.gz`

Linux and macOS: extract the archive and run `./zsnake` from the extracted directory. The Linux executable needs the compatible system libraries for OpenGL and X11.

## Download and play on Windows

Download `zsnake-windows-x86_64.exe` from GitHub Releases and open it directly on 64-bit Windows. The executable uses the Windows GUI subsystem, so it does not open a separate console window. Zig and raylib are not required to play. The workflow cross-compiles on GitHub Ubuntu runners and tests the headless preview on a Windows runner. Interactive play-testing remains manual.

If needed for development, `make windows` also cross-compiles locally on Linux with the MinGW-w64 C and C++ compilers.

## Download and play on macOS

Choose the matching archive from GitHub Releases: `zsnake-macos-arm64.tar.gz` for Apple Silicon (M series), or `zsnake-macos-x86_64.tar.gz` for Intel. Extract its `.tar.gz` archive and run `./zsnake` in Terminal from the extracted directory. The binary is ad-hoc signed, not notarized by Apple; the interactive window has not yet been manually tested. The native build targets macOS 13 or later.

For local macOS development, install Xcode Command Line Tools, Zig and CMake, then use `make build` and `make run`.

## Tests

```sh
make test          # pure Zig; no graphics libraries or display required
make preview       # export a PNG with raylib, no display required
make smoke         # real raylib window on a virtual X display
```

For smoke tests, install Xvfb, xauth, and a Mesa software renderer. The smoke mode creates a deterministic game state, renders two frames, saves `docs/assets/gameplay.png`, and exits. No physical monitor is required. CI is configured to run tests, preview and smoke, and upload the Linux executable and rendered screenshot.

## Layout

- `src/game.zig` — deterministic allocation-free game state and unit tests
- `src/main.zig` — keyboard input, game loop and raylib renderer
- `Makefile` — dependency build, binding generation, tests and run targets
- `docs/architecture.md` — design notes and test strategy
- `.github/workflows/ci.yml` — tag-triggered Linux, Windows and macOS builds and smoke tests

This is an original educational project, not a reproduction of any particular existing game's assets or levels. The Windows x86-64 build uses MinGW and Zig. macOS native builds target Apple Silicon and Intel; WebAssembly is not implemented.

Created by Kirill and Colleague using ChatGPT 6.2 Sol via AnyText.
