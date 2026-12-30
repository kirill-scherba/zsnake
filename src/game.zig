const std = @import("std");

pub const width = 24;
pub const height = 18;
pub const capacity = width * height;

pub const Point = struct {
    x: i32,
    y: i32,

    pub fn eql(a: Point, b: Point) bool {
        return a.x == b.x and a.y == b.y;
    }
};

pub const Direction = enum {
    up,
    down,
    left,
    right,

    fn opposite(a: Direction, b: Direction) bool {
        return switch (a) {
            .up => b == .down,
            .down => b == .up,
            .left => b == .right,
            .right => b == .left,
        };
    }

    fn advance(d: Direction, p: Point) Point {
        return switch (d) {
            .up => .{ .x = p.x, .y = p.y - 1 },
            .down => .{ .x = p.x, .y = p.y + 1 },
            .left => .{ .x = p.x - 1, .y = p.y },
            .right => .{ .x = p.x + 1, .y = p.y },
        };
    }
};

pub const State = enum { running, lost, won };

/// Fixed-size, allocation-free simulation; rendering and clocks live outside it.
pub const Game = struct {
    body: [capacity]Point = undefined,
    len: usize = 3,
    direction: Direction = .right,
    queued: ?Direction = null,
    food: ?Point = null,
    score: u32 = 0,
    state: State = .running,
    rng: u64,

    pub fn init(seed: u64) Game {
        var g: Game = .{ .rng = if (seed == 0) 1 else seed };
        g.body[0] = .{ .x = width / 2, .y = height / 2 };
        g.body[1] = .{ .x = width / 2 - 1, .y = height / 2 };
        g.body[2] = .{ .x = width / 2 - 2, .y = height / 2 };
        g.placeFood();
        return g;
    }

    /// Accept at most one legal turn per simulation tick.
    pub fn turn(g: *Game, d: Direction) void {
        if (g.state == .running and g.queued == null and d != g.direction and !g.direction.opposite(d)) g.queued = d;
    }

    pub fn occupied(g: *const Game, p: Point) bool {
        for (g.body[0..g.len]) |part| {
            if (part.eql(p)) return true;
        }
        return false;
    }

    fn random(g: *Game) u64 {
        // Xorshift64: deterministic across platforms and compiler versions.
        g.rng ^= g.rng << 13;
        g.rng ^= g.rng >> 7;
        g.rng ^= g.rng << 17;
        return g.rng;
    }

    /// Select a pseudo-random free cell in bounded time, even near a full board.
    fn placeFood(g: *Game) void {
        if (g.len == capacity) {
            g.food = null;
            g.state = .won;
            return;
        }
        var rank = g.random() % @as(u64, @intCast(capacity - g.len));
        for (0..height) |y| {
            for (0..width) |x| {
                const p: Point = .{ .x = @intCast(x), .y = @intCast(y) };
                if (g.occupied(p)) continue;
                if (rank == 0) {
                    g.food = p;
                    return;
                }
                rank -= 1;
            }
        }
        unreachable;
    }

    /// Advance exactly one cell. Entering the old tail is legal unless growing.
    pub fn step(g: *Game) void {
        if (g.state != .running) return;
        if (g.queued) |d| g.direction = d;
        g.queued = null;
        const next = g.direction.advance(g.body[0]);
        if (next.x < 0 or next.x >= width or next.y < 0 or next.y >= height) {
            g.state = .lost;
            return;
        }
        const eating = if (g.food) |f| f.eql(next) else false;
        const collision_len = if (eating) g.len else g.len - 1;
        for (g.body[0..collision_len]) |part| {
            if (part.eql(next)) {
                g.state = .lost;
                return;
            }
        }
        if (eating) g.len += 1;
        var i = g.len - 1;
        while (i > 0) : (i -= 1) g.body[i] = g.body[i - 1];
        g.body[0] = next;
        if (eating) {
            g.score += 10;
            g.placeFood();
        }
    }
};

test "initial food is outside the snake and replay is deterministic" {
    const a = Game.init(77);
    const b = Game.init(77);
    try std.testing.expect(a.food.?.eql(b.food.?));
    try std.testing.expect(!a.occupied(a.food.?));
    try std.testing.expectEqual(@as(usize, 3), a.len);
}

test "moves forward and ignores reverse and a second turn" {
    var g = Game.init(1);
    g.food = .{ .x = 0, .y = 0 };
    g.turn(.left);
    g.step();
    try std.testing.expect(g.body[0].eql(.{ .x = 13, .y = 9 }));
    g.turn(.up);
    g.turn(.left);
    g.step();
    try std.testing.expect(g.body[0].eql(.{ .x = 13, .y = 8 }));
}

test "food grows snake and increments score" {
    var g = Game.init(1);
    g.food = .{ .x = 13, .y = 9 };
    g.step();
    try std.testing.expectEqual(@as(usize, 4), g.len);
    try std.testing.expectEqual(@as(u32, 10), g.score);
    try std.testing.expect(!g.occupied(g.food.?));
}

test "wall collision freezes state" {
    var g = Game.init(1);
    g.food = .{ .x = 0, .y = 0 };
    for (0..width) |_| g.step();
    try std.testing.expectEqual(State.lost, g.state);
    const head = g.body[0];
    g.step();
    try std.testing.expect(head.eql(g.body[0]));
}

test "moving into departing tail is permitted" {
    var g = Game.init(1);
    g.len = 4;
    g.body[0..4].* = .{ .{ .x = 3, .y = 3 }, .{ .x = 3, .y = 4 }, .{ .x = 2, .y = 4 }, .{ .x = 2, .y = 3 } };
    g.direction = .up;
    g.food = .{ .x = 0, .y = 0 };
    g.turn(.left);
    g.step();
    try std.testing.expectEqual(State.running, g.state);
    try std.testing.expect(g.body[0].eql(.{ .x = 2, .y = 3 }));
}

test "collision with body is fatal" {
    var g = Game.init(1);
    g.len = 5;
    g.body[0..5].* = .{ .{ .x = 3, .y = 3 }, .{ .x = 3, .y = 4 }, .{ .x = 2, .y = 4 }, .{ .x = 2, .y = 3 }, .{ .x = 2, .y = 2 } };
    g.direction = .up;
    g.food = .{ .x = 0, .y = 0 };
    g.turn(.left);
    g.step();
    try std.testing.expectEqual(State.lost, g.state);
}

test "full board is a win" {
    var g = Game.init(1);
    g.len = capacity;
    g.placeFood();
    try std.testing.expectEqual(State.won, g.state);
    try std.testing.expect(g.food == null);
}

test "last free cell is selected and eating it completes the board" {
    var g = Game.init(77);
    const missing: Point = .{ .x = 0, .y = 0 };
    g.len = capacity - 1;
    g.body[0] = .{ .x = 1, .y = 0 };
    var i: usize = 1;
    for (0..height) |y| {
        for (0..width) |x| {
            const p: Point = .{ .x = @intCast(x), .y = @intCast(y) };
            if (p.eql(missing) or p.eql(g.body[0])) continue;
            g.body[i] = p;
            i += 1;
        }
    }
    try std.testing.expectEqual(g.len, i);
    g.direction = .left;
    g.placeFood();
    try std.testing.expect(g.food.?.eql(missing));
    g.step();
    try std.testing.expectEqual(State.won, g.state);
    try std.testing.expectEqual(@as(usize, capacity), g.len);
    try std.testing.expectEqual(@as(u32, 10), g.score);
}

test "same seed and turns replay identically across many games" {
    const turns = [_]Direction{ .up, .right, .down, .left };
    for (1..129) |seed| {
        var a = Game.init(@intCast(seed));
        var b = Game.init(@intCast(seed));
        for (0..200) |tick| {
            if (tick % 4 == 0) {
                const d = turns[(tick / 4 + seed) % turns.len];
                a.turn(d);
                b.turn(d);
            }
            a.step();
            b.step();
            try std.testing.expectEqual(a.state, b.state);
            try std.testing.expectEqual(a.score, b.score);
            try std.testing.expectEqual(a.len, b.len);
            try std.testing.expectEqualSlices(Point, a.body[0..a.len], b.body[0..b.len]);
            try std.testing.expectEqualDeep(a.food, b.food);
            if (a.state != .running) break;
            if (a.food) |f| try std.testing.expect(!a.occupied(f));
        }
    }
}
