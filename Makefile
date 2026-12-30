ZIG ?= zig
RAYLIB_TAG := 5.5
RAYLIB_DIR := .deps/raylib
RAYLIB_BUILD := .deps/raylib-build
RAYLIB_LIB := $(RAYLIB_BUILD)/raylib/libraylib.a
BIN := zig-out/bin/zsnake
LIBS := -lc -lGL -lX11 -lXrandr -lXi -lXcursor -lXinerama -ldl -lpthread -lrt -lm

.PHONY: all build test run preview smoke clean
all: build
build: $(BIN)

$(RAYLIB_DIR)/src/raylib.h:
	mkdir -p .deps
	git clone --depth 1 --branch $(RAYLIB_TAG) https://github.com/raysan5/raylib.git $(RAYLIB_DIR)

$(RAYLIB_LIB): $(RAYLIB_DIR)/src/raylib.h
	cmake -S $(RAYLIB_DIR) -B $(RAYLIB_BUILD) -DBUILD_EXAMPLES=OFF -DBUILD_SHARED_LIBS=OFF -DPLATFORM=Desktop -DCMAKE_BUILD_TYPE=Release
	cmake --build $(RAYLIB_BUILD) --parallel 2

src/raylib_bindings.zig: $(RAYLIB_DIR)/src/raylib.h
	$(ZIG) translate-c -lc -I$(RAYLIB_DIR)/src $(RAYLIB_DIR)/src/raylib.h > $@.tmp
	mv $@.tmp $@

$(BIN): src/main.zig src/game.zig src/raylib_bindings.zig $(RAYLIB_LIB)
	mkdir -p zig-out/bin
	$(ZIG) build-exe src/main.zig -O ReleaseSafe -I$(RAYLIB_DIR)/src $(RAYLIB_LIB) $(LIBS) -femit-bin=$(BIN)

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
	rm -rf zig-out .zig-cache src/raylib_bindings.zig src/raylib_bindings.zig.tmp
