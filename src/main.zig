const core = @import("game.zig");
const c = if (@import("builtin").os.tag == .windows) @import("raylib_bindings_windows.zig") else @import("raylib_bindings.zig");
extern "c" fn getenv([*:0]const u8) ?[*:0]const u8;

const cell = 28;
const board_x = 28;
const board_y = 108;
const screen_w = 960;
const screen_h = 680;
const bg = color(12, 19, 28);
const panel = color(21, 33, 45);
const grid_a = color(24, 39, 48);
const grid_b = color(27, 44, 53);
const green = color(80, 228, 163);
const light = color(226, 239, 239);
const muted = color(132, 160, 173);
const amber = color(255, 176, 89);

fn color(r: u8, g: u8, b: u8) c.Color {
    return .{ .r = r, .g = g, .b = b, .a = 255 };
}

fn text(s: [*:0]const u8, x: i32, y: i32, size: i32, tint: c.Color) void {
    c.DrawText(s, x, y, size, tint);
}

fn tile(p: core.Point, tint: c.Color, inset: i32) void {
    c.DrawRectangleRounded(.{
        .x = @floatFromInt(board_x + p.x * cell + inset),
        .y = @floatFromInt(board_y + p.y * cell + inset),
        .width = @floatFromInt(cell - 2 * inset),
        .height = @floatFromInt(cell - 2 * inset),
    }, 0.30, 5, tint);
}

fn input(g: *core.Game) void {
    if (c.IsKeyPressed(c.KEY_UP) or c.IsKeyPressed(c.KEY_W)) g.turn(.up);
    if (c.IsKeyPressed(c.KEY_DOWN) or c.IsKeyPressed(c.KEY_S)) g.turn(.down);
    if (c.IsKeyPressed(c.KEY_LEFT) or c.IsKeyPressed(c.KEY_A)) g.turn(.left);
    if (c.IsKeyPressed(c.KEY_RIGHT) or c.IsKeyPressed(c.KEY_D)) g.turn(.right);
}

fn render(g: *const core.Game, paused: bool, best: u32) void {
    c.BeginDrawing();
    defer c.EndDrawing();
    c.ClearBackground(bg);
    text("zsnake", 28, 22, 42, green);
    text("A ZIG + RAYLIB STUDY", 30, 72, 15, muted);
    c.DrawRectangle(board_x - 2, board_y - 2, core.width * cell + 4, core.height * cell + 4, color(49, 80, 89));
    for (0..core.height) |y| {
        for (0..core.width) |x| {
            c.DrawRectangle(board_x + @as(i32, @intCast(x)) * cell, board_y + @as(i32, @intCast(y)) * cell, cell - 1, cell - 1, if ((x + y) % 2 == 0) grid_a else grid_b);
        }
    }
    if (g.food) |f| {
        c.DrawCircle(board_x + f.x * cell + cell / 2, board_y + f.y * cell + cell / 2, 9, amber);
        c.DrawCircle(board_x + f.x * cell + cell / 2 - 2, board_y + f.y * cell + cell / 2 - 3, 3, light);
    }
    for (g.body[0..g.len], 0..) |p, i| {
        tile(p, if (i == 0) green else color(37, 162, 119), 2);
    }
    const head = g.body[0];
    const hx = board_x + head.x * cell + cell / 2;
    const hy = board_y + head.y * cell + cell / 2;
    const dx: i32 = switch (g.direction) {
        .right => 5,
        .left => -5,
        else => 0,
    };
    const dy: i32 = switch (g.direction) {
        .down => 5,
        .up => -5,
        else => 0,
    };
    if (dx != 0) {
        c.DrawCircle(hx + dx, hy - 4, 2.5, bg);
        c.DrawCircle(hx + dx, hy + 4, 2.5, bg);
    } else {
        c.DrawCircle(hx - 4, hy + dy, 2.5, bg);
        c.DrawCircle(hx + 4, hy + dy, 2.5, bg);
    }
    c.DrawRectangleRounded(.{ .x = 726, .y = 108, .width = 206, .height = 504 }, 0.08, 8, panel);
    text("SCORE", 748, 135, 16, muted);
    text(c.TextFormat("%u", g.score), 746, 157, 48, green);
    text("SESSION BEST", 748, 220, 16, muted);
    text(c.TextFormat("%u", best), 748, 245, 28, light);
    text("LENGTH", 748, 293, 16, muted);
    text(c.TextFormat("%u / %u", @as(c_uint, @intCast(g.len)), @as(c_uint, core.capacity)), 748, 317, 23, light);
    c.DrawLine(748, 360, 908, 360, color(49, 68, 80));
    text("CONTROLS", 748, 384, 16, muted);
    text("WASD / arrows", 748, 413, 17, light);
    text("P   Pause", 748, 446, 17, light);
    text("R   Restart", 748, 477, 17, light);
    text("Esc   Quit", 748, 508, 17, light);
    text("10 points per spark", 748, 566, 15, amber);
    text("Deterministic core  |  Native Zig", 30, 635, 18, muted);
    if (paused or g.state != .running) {
        c.DrawRectangle(board_x, board_y, core.width * cell, core.height * cell, c.Fade(bg, 0.80));
        const title: [*:0]const u8 = if (g.state == .won) "BOARD CLEARED" else if (g.state == .lost) "RUN ENDED" else "PAUSED";
        const detail: [*:0]const u8 = if (g.state != .running) "Press R to play again" else "Press P to resume";
        text(title, board_x + @divTrunc(core.width * cell - c.MeasureText(title, 40), 2), 300, 40, green);
        text(detail, board_x + @divTrunc(core.width * cell - c.MeasureText(detail, 20), 2), 354, 20, light);
    }
}

/// Scripted state shared by GUI smoke and the display-free image preview.
fn demoGame() core.Game {
    var g = core.Game.init(20261230);
    g.food = .{ .x = 13, .y = 9 };
    g.step();
    g.food = .{ .x = 14, .y = 9 };
    g.step();
    g.turn(.up);
    g.step();
    g.step();
    g.food = .{ .x = 17, .y = 4 };
    return g;
}

/// CPU-only raylib Image API. No window, OpenGL context or X server needed.
/// This draws a board preview, not a screenshot of the interactive window.
fn preview() bool {
    const g = demoGame();
    var img = c.GenImageColor(core.width * cell, core.height * cell, bg);
    defer c.UnloadImage(img);
    for (0..core.height) |y| {
        for (0..core.width) |x| {
            c.ImageDrawRectangle(&img, @as(i32, @intCast(x)) * cell, @as(i32, @intCast(y)) * cell, cell - 1, cell - 1, if ((x + y) % 2 == 0) grid_a else grid_b);
        }
    }
    for (g.body[0..g.len], 0..) |p, i| {
        c.ImageDrawRectangle(&img, p.x * cell + 2, p.y * cell + 2, cell - 4, cell - 4, if (i == 0) green else color(37, 162, 119));
    }
    if (g.food) |f| c.ImageDrawCircle(&img, f.x * cell + cell / 2, f.y * cell + cell / 2, 9, amber);
    const head = g.body[0];
    c.ImageDrawCircle(&img, head.x * cell + cell / 2 - 4, head.y * cell + cell / 2 - 5, 2, bg);
    c.ImageDrawCircle(&img, head.x * cell + cell / 2 + 4, head.y * cell + cell / 2 - 5, 2, bg);
    return c.ExportImage(img, "docs/assets/board-preview.png");
}

pub fn main() void {
    if (getenv("ZSNAKE_PREVIEW") != null) {
        if (!preview()) @panic("could not export board preview");
        return;
    }
    c.SetConfigFlags(c.FLAG_MSAA_4X_HINT);
    c.InitWindow(screen_w, screen_h, "zsnake | Zig + raylib");
    defer c.CloseWindow();
    c.SetTargetFPS(60);
    var seed: u64 = 20261230;
    var g = core.Game.init(seed);
    var best: u32 = 0;
    var paused = false;
    var elapsed: f32 = 0;
    // CI can exercise the real renderer and exit without human input.
    if (getenv("ZSNAKE_SMOKE") != null) {
        g = demoGame();
        render(&g, false, g.score);
        render(&g, false, g.score);
        c.TakeScreenshot("gameplay.png");
        return;
    }
    while (!c.WindowShouldClose()) {
        if (c.IsKeyPressed(c.KEY_R)) {
            seed +%= 1;
            g = core.Game.init(seed);
            paused = false;
            elapsed = 0;
        }
        if (c.IsKeyPressed(c.KEY_P) and g.state == .running) paused = !paused;
        if (!paused and g.state == .running) {
            input(&g);
            elapsed += @min(c.GetFrameTime(), 0.25);
            // Increase pace with score while keeping input and rendering independent.
            const interval = @max(0.055, 0.15 - @as(f32, @floatFromInt(g.score)) * 0.0007);
            while (elapsed >= interval and g.state == .running) {
                elapsed -= interval;
                g.step();
                best = @max(best, g.score);
            }
        }
        render(&g, paused, best);
    }
}
