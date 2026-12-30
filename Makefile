ZIG ?= zig
RAYLIB_TAG := 5.5
RAYLIB_DIR := .deps/raylib
RAYLIB_BUILD := .deps/raylib-build
RAYLIB_LIB := $(RAYLIB_BUILD)/raylib/libraylib.a
BIN := zig-out/bin/zsnake
LIBS := -lc -lGL -lX11 -lXrandr -lXi -lXcursor -lXinerama -ldl -lpthread -lrt -lm

# Native macOS builds use the installed Xcode SDK instead of X11.
ifeq ($(shell uname -s),Darwin)
MAC_SDK := $(shell xcrun --sdk macosx --show-sdk-path)
MAC_ARCH := $(if $(filter arm64,$(shell uname -m)),aarch64,x86_64)
MAC_MIN := 13.0
NATIVE_TARGET := -target $(MAC_ARCH)-macos.$(MAC_MIN)
NATIVE_FLAGS := $(NATIVE_TARGET) --sysroot "$(MAC_SDK)"
NATIVE_CMAKE_FLAGS := -DCMAKE_OSX_DEPLOYMENT_TARGET=$(MAC_MIN) -DCMAKE_OSX_SYSROOT="$(MAC_SDK)"
# Zig prefixes absolute library/framework paths with --sysroot itself.
LIBS := -lc -lobjc -L/usr/lib -F/System/Library/Frameworks -framework Cocoa -framework IOKit -framework CoreVideo -framework OpenGL -framework CoreAudio -framework AudioToolbox -framework CoreFoundation -framework CoreGraphics -framework QuartzCore
endif

.PHONY: all build test run preview smoke clean
all: build
build: $(BIN)

$(RAYLIB_DIR)/src/raylib.h:
	mkdir -p .deps
	git clone --depth 1 --branch $(RAYLIB_TAG) https://github.com/raysan5/raylib.git $(RAYLIB_DIR)

$(RAYLIB_LIB): $(RAYLIB_DIR)/src/raylib.h
	cmake -S $(RAYLIB_DIR) -B $(RAYLIB_BUILD) $(NATIVE_CMAKE_FLAGS) -DBUILD_EXAMPLES=OFF -DBUILD_SHARED_LIBS=OFF -DPLATFORM=Desktop -DCMAKE_BUILD_TYPE=Release
	cmake --build $(RAYLIB_BUILD) --parallel 2

src/raylib_bindings.zig: $(RAYLIB_DIR)/src/raylib.h
	$(ZIG) translate-c $(NATIVE_FLAGS) -lc -I$(RAYLIB_DIR)/src $(RAYLIB_DIR)/src/raylib.h > $@.tmp
	mv $@.tmp $@

$(BIN): Makefile src/main.zig src/game.zig src/raylib_bindings.zig $(RAYLIB_LIB)
	mkdir -p zig-out/bin
	$(ZIG) build-exe $(NATIVE_FLAGS) -O ReleaseSafe $(RAYLIB_LIB) $(LIBS) -femit-bin=$(BIN) --dep raylib -Mroot=src/main.zig $(NATIVE_TARGET) -O ReleaseSafe -Mraylib=src/raylib_bindings.zig

test:
	$(ZIG) test src/game.zig

run: build
	./$(BIN)

preview: build
	mkdir -p docs/assets
	ZSNAKE_PREVIEW=1 ./$(BIN)
	test -s docs/assets/board-preview.png

smoke: build
	rm -f gameplay.png
	LIBGL_ALWAYS_SOFTWARE=1 ZSNAKE_SMOKE=1 xvfb-run -a ./$(BIN)
	test -s gameplay.png
	mkdir -p docs/assets
	mv gameplay.png docs/assets/gameplay.png

clean:
	rm -rf zig-out .zig-cache src/raylib_bindings.zig src/raylib_bindings.zig.tmp src/raylib_bindings_windows.zig src/raylib_bindings_windows.zig.tmp

# Cross-compile the Windows version from Linux with MinGW and Zig.
MINGW_PREFIX ?= x86_64-w64-mingw32
WIN_RAYLIB_BUILD := .deps/raylib-windows
WIN_RAYLIB_LIB := $(WIN_RAYLIB_BUILD)/raylib/libraylib.a
WIN_BIN := zig-out/bin/zsnake.exe

.PHONY: windows
windows: $(WIN_BIN)

$(WIN_RAYLIB_LIB): $(RAYLIB_DIR)/src/raylib.h
	cmake -S $(RAYLIB_DIR) -B $(WIN_RAYLIB_BUILD) -DCMAKE_SYSTEM_NAME=Windows -DCMAKE_C_COMPILER=$(MINGW_PREFIX)-gcc -DCMAKE_CXX_COMPILER=$(MINGW_PREFIX)-g++ -DCMAKE_RC_COMPILER=$(MINGW_PREFIX)-windres -DBUILD_EXAMPLES=OFF -DBUILD_SHARED_LIBS=OFF -DPLATFORM=Desktop -DCMAKE_BUILD_TYPE=Release
	cmake --build $(WIN_RAYLIB_BUILD) --parallel 2

src/raylib_bindings_windows.zig: $(RAYLIB_DIR)/src/raylib.h
	$(ZIG) translate-c -target x86_64-windows-gnu -lc -I$(RAYLIB_DIR)/src $(RAYLIB_DIR)/src/raylib.h > $@.tmp
	mv $@.tmp $@

$(WIN_BIN): Makefile src/main.zig src/game.zig src/raylib_bindings_windows.zig $(WIN_RAYLIB_LIB)
	mkdir -p zig-out/bin
	$(ZIG) build-exe -target x86_64-windows-gnu --subsystem windows -O ReleaseSafe $(WIN_RAYLIB_LIB) -lc -lopengl32 -lgdi32 -lwinmm -luser32 -lshell32 -lole32 -ladvapi32 -femit-bin=$(WIN_BIN) --dep raylib -Mroot=src/main.zig -target x86_64-windows-gnu -O ReleaseSafe -Mraylib=src/raylib_bindings_windows.zig
