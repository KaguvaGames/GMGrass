// Models for the demo, all made here in code: a fox, trees, birds, hills. Position, normal, colour, and what it is made of (see shd_demo_model).

/// A smooth surface from a function f(u, v) that returns [x, y, z], u and v from 0 to 1. paint(u, v) returns a colour, or is a colour.
function demo_patch(b, nu, nv, f, paint, kind = 0, number = 0, flip = false) {
    var i, j, k, p = [], n = [], c = [], u, v, a, q, r, e = 0.02, ax, ay, az, bx, by, bz, nx, ny, nz, l, order = [0, 1, 2, 2, 1, 3];
    for (j = 0; j <= nv; j++) for (i = 0; i <= nu; i++) {
        u = i / nu; v = j / nv;
        a = f(u, v);
        // at a pole the point itself gives no direction: look a little beside it
        var u1 = clamp(u, e, 1 - e), v1 = clamp(v, e, 1 - e);
        q = f(u1 - e, v1); r = f(u1 + e, v1);
        ax = r[0] - q[0]; ay = r[1] - q[1]; az = r[2] - q[2];
        q = f(u1, v1 - e); r = f(u1, v1 + e);
        bx = r[0] - q[0]; by = r[1] - q[1]; bz = r[2] - q[2];
        nx = ay * bz - az * by; ny = az * bx - ax * bz; nz = ax * by - ay * bx;
        l = sqrt(nx * nx + ny * ny + nz * nz);
        l = l * 1000000 > 0.001 ? (flip ? -1 : 1) / l : 0;
        array_push(p, a);
        array_push(n, [nx * l, ny * l, nz * l]);
        array_push(c, is_real(paint) ? paint : paint(u, v));
    }
    for (j = 0; j < nv; j++) for (i = 0; i < nu; i++) for (k = 0; k < 6; k++) {
        q = j * (nu + 1) + i + (order[k] & 1) + (order[k] >> 1) * (nu + 1);
        a = p[q]; r = n[q];
        vertex_position_3d(b, a[0], a[1], a[2]);
        vertex_normal(b, r[0], r[1], r[2]);
        vertex_colour(b, c[q], 1);
        vertex_texcoord(b, kind, array_length(a) > 3 ? a[3] : number);
    }
}

/// A round pole from one point to another.
function demo_pole(b, x1, y1, z1, x2, y2, z2, r1, r2, paint, kind = 0, number = 0, sides = 8) {
    var dx = x2 - x1, dy = y2 - y1, dz = z2 - z1, l = sqrt(dx * dx + dy * dy + dz * dz);
    dx /= l; dy /= l; dz /= l;
    var ax = abs(dz) < 0.9 ? -dy : 0, ay = abs(dz) < 0.9 ? dx : -dz, az = abs(dz) < 0.9 ? 0 : dy, q = sqrt(ax * ax + ay * ay + az * az);
    ax /= q; ay /= q; az /= q;
    demo_patch(b, sides, 1, method({ x1: x1, y1: y1, z1: z1, ax: ax, ay: ay, az: az, bx: dy * az - dz * ay, by: dz * ax - dx * az, bz: dx * ay - dy * ax, dx: dx * l, dy: dy * l, dz: dz * l, r1: r1, r2: r2 }, function(u, v) {
        var c = dcos(u * 360), s = dsin(u * 360), r = lerp(r1, r2, v);
        return [x1 + dx * v + (ax * c + bx * s) * r, y1 + dy * v + (ay * c + by * s) * r, z1 + dz * v + (az * c + bz * s) * r];
    }), paint, kind, number);
}

/// A box, turned by nothing.
function demo_box(b, x1, y1, z1, x2, y2, z2, colour, kind = 0, number = 0) {
    static sides = [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]];
    static ends = [[-1, -1], [1, -1], [-1, 1], [-1, 1], [1, -1], [1, 1]];
    var i, k, s, e, px, py, pz, mx = (x1 + x2) / 2, my = (y1 + y2) / 2, mz = (z1 + z2) / 2, hx = (x2 - x1) / 2, hy = (y2 - y1) / 2, hz = (z2 - z1) / 2;
    for (i = 0; i < 6; i++) {
        s = sides[i];
        for (k = 0; k < 6; k++) {
            e = ends[k];
            if (s[0] != 0) { px = s[0]; py = e[0]; pz = e[1]; }
            else if (s[1] != 0) { px = e[0]; py = s[1]; pz = e[1]; }
            else { px = e[0]; py = e[1]; pz = s[2]; }
            vertex_position_3d(b, mx + px * hx, my + py * hy, mz + pz * hz);
            vertex_normal(b, s[0], s[1], s[2]);
            vertex_colour(b, colour, 1);
            vertex_texcoord(b, kind, kind == 1 ? (my + py * hy) * 4 + (mz + pz * hz) * 4 * abs(s[1]) : number);
        }
    }
}

/// Soft noise that is the same everywhere.
function demo_noise(x, y) {
    static dice = function(i, j) {
        var h = ((i * 374761 + j * 668265) mod 1000003 + 1000003) mod 1000003;
        h = (h * h + 7919) mod 1000003;
        h = (h * h + 104729) mod 1000003;
        return h / 1000003;
    };
    var i = floor(x), j = floor(y), u = x - i, v = y - j;
    u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v);
    return lerp(lerp(dice(i, j), dice(i + 1, j), u), lerp(dice(i, j + 1), dice(i + 1, j + 1), u), v);
}

/// A list of numbers that look random, the same each time.
function DemoDice(_seed) constructor {
    seed = _seed;
    static roll = function(low = 0, high = 1) { seed = (seed * 16807) mod 2147483647; return low + (high - low) * seed / 2147483647; };
}

function demo_ball(b, x, y, z, r, rz, colour, kind = 0, rough = 0, sides = 8, number = 0) {
    demo_patch(b, sides, max(4, sides div 2), method({ x: x, y: y, z: z, r: r, rz: rz, rough: rough }, function(u, v) {
        var a = u * 360, e = v * 180 - 90, c = dcos(e), k = 1 + (demo_noise(x * 3 + dcos(a) * c * 2 + 90, y * 3 + dsin(a) * c * 2 + dsin(e) * 2 + 90) - 0.5) * rough;
        return [x + dcos(a) * c * r * k, y + dsin(a) * c * r * k, z + dsin(e) * rz * k];
    }), colour, kind, number);
}

/// Runs build(buffer) and returns the finished buffer.
function demo_model(build) {
    static format = undefined;
    if (is_undefined(format)) {
        vertex_format_begin();
        vertex_format_add_position_3d();
        vertex_format_add_normal();
        vertex_format_add_colour();
        vertex_format_add_texcoord();
        format = vertex_format_end();
    }
    var b = vertex_create_buffer();
    vertex_begin(b, format);
    build(b);
    vertex_end(b);
    vertex_freeze(b);
    return b;
}

/// The ground of the meadow: soft hills, flatter in the middle.
function demo_ground(x, y) {
    var r = sqrt(x * x + y * y), k = clamp((r - 18) / 90, 0, 1);
    k = k * k * (3 - 2 * k);
    return (demo_noise(x * 0.055 + 40, y * 0.055 + 40) - 0.5) * 1.1 + ((demo_noise(x * 0.0125 + 7, y * 0.0125 + 90) - 0.45) * 17 + (demo_noise(x * 0.004 + 50, y * 0.004 + 20) - 0.4) * 30) * k;
}

/// Hills behind the field.
function demo_hills(b) {
    demo_patch(b, 120, 14, function(u, v) {
        var a = u * 360, r = 380 * power(9, v), px = dcos(a) * r, py = dsin(a) * r, k = clamp((r - 420) / 500, 0, 1);
        return [px, py, demo_ground(px, py) * (1 - k) - 3 * (1 - k) + k * (20 + 190 * power(demo_noise(px * 0.0014 + 60, py * 0.0014 + 60), 1.6) * min(1.4, r / 1500) + 30 * demo_noise(px * 0.006, py * 0.006 + 80))];
    }, function(u, v) { return merge_colour(#5c7430, #30502c, min(1, v * 2)); }, 4);
}

/// A body along x from rings [x, height of its middle, half width, half height]; paint(along 0 to 1, up -1 to 1, ring's side) returns a colour. fur is how long its hair is.
function demo_loft(b, rings, paint, fur, sides = 20, steps = 28, kind = 1) {
    demo_patch(b, sides, steps, method({ rings: rings }, function(u, v) {
        var n = array_length(rings) - 1, t = clamp(v, 0, 1) * n, i = min(floor(t), n - 1), s = t - i, a = rings[max(0, i - 1)], p = rings[i], q = rings[i + 1], d = rings[min(n, i + 2)], r = [], k;
        for (k = 0; k < 4; k++) r[k] = 0.5 * (2 * p[k] + (q[k] - a[k]) * s + (2 * a[k] - 5 * p[k] + 4 * q[k] - d[k]) * s * s + (3 * p[k] - a[k] - 3 * q[k] + d[k]) * s * s * s);
        return [r[0], dcos(u * 360) * max(0, r[2]), r[1] + dsin(u * 360) * max(0, r[3])];
    }), is_real(paint) ? paint : method({ paint: paint }, function(u, v) { return paint(v, dsin(u * 360), dcos(u * 360)); }), kind, fur, true);
}

#macro FOX_RED #d8641c
#macro FOX_DARK #2c1a14
#macro FOX_WHITE #f4ead8

/// The parts of a fox; it looks to +x and stands on z = 0. Where they are joined is in DemoFox.
function demo_fox_parts() {
    return {
        body: demo_model(function(b) {
            demo_loft(b, [[-0.52, 0.02, 0.01, 0.01], [-0.50, 0.02, 0.10, 0.12], [-0.38, 0.02, 0.155, 0.17], [-0.18, 0.015, 0.145, 0.155], [0.05, 0.0, 0.15, 0.165], [0.26, 0.0, 0.165, 0.20], [0.40, 0.04, 0.15, 0.195], [0.50, 0.11, 0.125, 0.16], [0.59, 0.20, 0.105, 0.125], [0.63, 0.23, 0.02, 0.03]],
                function(v, up, side) { return up < -0.45 - 0.2 * v + 0.05 * sin(v * 40) ? (v > 0.35 ? FOX_WHITE : #e8b080) : merge_colour(FOX_RED, #a8420e, clamp(up, 0, 1) * 0.55); }, 0.055, 26, 44);
        }),
        head: demo_model(function(b) {
            demo_loft(b, [[-0.13, 0.0, 0.01, 0.01], [-0.11, 0.0, 0.085, 0.08], [-0.03, 0.01, 0.125, 0.105], [0.06, 0.0, 0.115, 0.095], [0.115, -0.020, 0.078, 0.070], [0.165, -0.042, 0.046, 0.044], [0.21, -0.052, 0.033, 0.031], [0.238, -0.052, 0.008, 0.008]],
                function(v, up, side) {
                    if (v > 0.965) return FOX_DARK;
                    if (up < 0.05 + 0.25 * sin(v * pi) - 0.1 * abs(side)) return FOX_WHITE;
                    return FOX_RED;
                }, 0.022, 26, 34);
            var s;
            for (s = -1; s <= 1; s += 2) {
                // cheeks
                demo_patch(b, 12, 8, method({ s: s }, function(u, v) { var a = u * 360, k = sin(pi * power(v, 0.6)); return [0.075 - v * 0.21, s * (0.068 + v * 0.062) + dcos(a) * 0.034 * k, -0.030 - v * 0.055 + dsin(a) * 0.056 * k]; }), function(u, v) { return dsin(u * 360) > 0.55 ? FOX_RED : FOX_WHITE; }, 1, 0.022, s > 0);
                // ears: a cone cut in half, dark behind
                demo_patch(b, 10, 6, method({ s: s }, function(u, v) { var a = u * 360, k = (1 - v) * (0.75 + 0.5 * v); return [-0.055 + dcos(a) * 0.028 * k - v * 0.02, s * (0.075 + v * 0.022) + dsin(a) * 0.052 * k, 0.065 + v * 0.155]; }), function(u, v) { return v > 0.55 ? FOX_DARK : FOX_RED; }, 1, 0.012, true);
                demo_patch(b, 6, 4, method({ s: s }, function(u, v) { var k = (1 - v) * (0.75 + 0.5 * v); return [-0.022 - v * 0.035, s * (0.075 + v * 0.022) + (u - 0.5) * 0.070 * k, 0.075 + v * 0.115]; }), #f0d0b8, 0);
                // eyes, and the light in them
                demo_ball(b, 0.090, s * 0.074, 0.026, 0.021, 0.021, #100804, 0, 0, 10);
                demo_ball(b, 0.103, s * 0.084, 0.036, 0.0065, 0.0065, #ffffff, 3, 0, 6);
            }
            demo_ball(b, 0.238, 0, -0.044, 0.019, 0.016, #140c0a, 0, 0, 10);
        }),
        tail: demo_model(function(b) {
            demo_loft(b, [[0.02, 0, 0.02, 0.02], [-0.02, 0, 0.045, 0.045], [-0.16, 0, 0.075, 0.075], [-0.34, 0, 0.115, 0.115], [-0.52, 0, 0.115, 0.115], [-0.66, 0, 0.07, 0.07], [-0.75, 0, 0.01, 0.01]],
                function(v, up, side) { return v > 0.74 + 0.03 * sin(side * 9) ? FOX_WHITE : merge_colour(FOX_RED, #a8420e, clamp(up, 0, 1) * 0.5); }, 0.10, 18, 30);
        }),
        thigh: demo_model(function(b) {
            // hangs down from its joint
            demo_patch(b, 14, 10, function(u, v) { var a = u * 360, k = sin(pi * (0.12 + 0.80 * v)); return [dcos(a) * (0.095 * (1 - v) + 0.035) * k * 1.25, dsin(a) * (0.055 * (1 - v) + 0.032) * k * 1.2, 0.06 - v * 0.36]; }, function(u, v) { return merge_colour(FOX_RED, #a84818, v); }, 1, 0.03);
        }),
        shin: demo_model(function(b) {
            demo_patch(b, 12, 8, function(u, v) { var a = u * 360, k = v > 0.94 ? 0.6 : 1; return [dcos(a) * lerp(0.036, 0.024, v) * k, dsin(a) * lerp(0.034, 0.023, v) * k, 0.02 - v * 0.31]; }, function(u, v) { return v < 0.2 ? #a84818 : FOX_DARK; }, 1, 0.012);
            demo_patch(b, 10, 6, function(u, v) { var a = u * 360, e = v * 180 - 90; return [0.025 + dcos(a) * dcos(e) * 0.052, dsin(a) * dcos(e) * 0.034, -0.295 + dsin(e) * 0.026]; }, FOX_DARK, 1, 0.012);
        })
    };
}

/// A fox: where it is, where it looks to, how fast it runs. update(dt), then draw(frame).
function DemoFox() constructor {
    parts = demo_fox_parts();
    x = 0; y = 0; z = 0; turn = 0; run = 0; phase = 0; lean = 0; bend = 0; tilt = 0; size = 1.35; t = 0; look = 0;
    base = matrix_build_identity();
    static update = function(dt) {
        t += dt;
        phase = frac(phase + dt * (run < 0.1 ? 0 : 1.15 + run * 0.155) / size * 1.2);
        var k = clamp(run / 7, 0, 1), a = phase * 360;
        bend = (dsin(a + 30) * 0.20 - 0.04) * k;
        var hop = max(0, dsin(a - 40)) * 0.11 * k;
        tilt = dsin(a + 100) * 6 * k;
        var g = demo_ground(x + dcos(turn) * 0.5, y - dsin(turn) * 0.5) - demo_ground(x - dcos(turn) * 0.5, y + dsin(turn) * 0.5);
        base = matrix_multiply(matrix_multiply(matrix_build(0, 0, 0, lean, 0, 0, 1, 1, 1), matrix_build(0, 0, 0.56 + hop - 0.05 * k, 0, darctan(g) - tilt, 0, 1, 1, 1)), matrix_build(x, y, z, 0, 0, turn, size, size, size));
    };
    static limb = function(part_, m) { matrix_set(matrix_world, matrix_multiply(m, base)); vertex_submit(part_, pr_trianglelist, -1); };
    static joint = function(px, py, pz, pitch) { return matrix_build(px, py, pz + bend * px * px, 0, pitch, 0, 1, 1, 1); };
    static legs = function() {
        var i, a, k = clamp(run / 7, 0, 1), hip, knee, side, m;
        for (i = 0; i < 4; i++) {
            side = (i & 1) == 0 ? 1 : -1;
            // hind legs push together, the front ones land one after the other
            a = phase * 360 + (i < 2 ? 0 : 165) + side * (i < 2 ? 14 : 24);
            hip = dsin(a) * 46 * k + (i < 2 ? 6 : 0) * k;
            knee = max(0, dsin(a + 105)) * 78 * k + 4;
            // positive pitch swings the leg forward
            m = matrix_multiply(matrix_build(0, 0, 0, 0, -hip, 0, i < 2 ? 1.15 : 0.95, 1, 1), joint(i < 2 ? -0.36 : 0.32, side * 0.095, i < 2 ? 0.0 : -0.02, 0));
            limb(parts.thigh, m);
            limb(parts.shin, matrix_multiply(matrix_multiply(matrix_build(0, 0, 0, 0, i < 2 ? knee * 0.9 : knee, 0, 1, 1, 1), matrix_build(0, 0, -0.27, 0, 0, 0, 1, 1, 1)), m));
        }
    };
    static rest = function() {
        matrix_set(matrix_world, base);
        vertex_submit(parts.body, pr_trianglelist, -1);
        // the head stays level
        limb(parts.head, matrix_multiply(matrix_build(0, 0, 0, 0, tilt * 0.9 + 6, look, 1.28, 1.28, 1.28), joint(0.68, 0, 0.29, 0)));
    };
    static tail = function() {
        limb(parts.tail, matrix_multiply(matrix_build(0, 0, 0, 0, dsin(phase * 360 - 50) * 16 * clamp(run / 7, 0, 1) - 8, dsin(t * 130) * 8 - lean * 1.2, 1, 1, 1), joint(-0.47, 0, 0.06, 0)));
    };
    /// for shadows: one layer, any shader
    static draw_plain = function() {
        legs(); rest(); tail();
        matrix_set(matrix_world, matrix_build_identity());
    };
    static draw = function(frame, sky, field, eye) {
        var layers = 14, i;
        for (i = 0; i < layers; i++) {
            frame.models(sky, field, eye, t, bend, i / (layers - 1));
            rest();
            legs();
            // the bend is the body's, not the tail's
            frame.models(sky, field, eye, t, 0, i / (layers - 1));
            tail();
        }
        matrix_set(matrix_world, matrix_build_identity());
        shader_reset();
    };
    static clean = function() {
        var n = ["body", "head", "tail", "thigh", "shin"];
        for (var i = 0; i < 5; i++) vertex_delete_buffer(parts[$ n[i]]);
    };
}

/// A broad tree: a trunk, branches, and thousands of leaves whose light is that of the whole crown.
function demo_tree(b, x, y, z, tall, seed, green, leaves = 2600, fine = 1, twigs = 0) {
    var D = new DemoDice(seed), i, j, a, r, puffs = [], px, py, pz, c, k, n, e, tx, ty, tz, ux, uy, uz, l, s;
    demo_pole(b, x, y, z - 0.4, x + D.roll(-0.3, 0.3), y, z + tall * 0.42, tall * 0.055, tall * 0.036, #5c4430, 7, 0, 10);
    for (i = 0; i < 11; i++) {
        a = i * 137.5 + D.roll(0, 40); r = tall * D.roll(0.12, 0.34) * (i > 8 ? 0.4 : 1);
        px = x + dcos(a) * r; py = y + dsin(a) * r; pz = z + tall * (i > 8 ? D.roll(0.78, 0.86) : D.roll(0.50, 0.76));
        array_push(puffs, [px, py, pz, tall * D.roll(0.15, 0.23)]);
        demo_pole(b, x, y, z + tall * 0.36, px, py, pz, tall * 0.022, tall * 0.008, #5c4430, 7, 0, 6);
    }
    // twigs, seen when the leaves are gone
    for (i = 0; i < 11 * twigs; i++) {
        c = puffs[i mod 11]; a = D.roll(0, 360); e = D.roll(-15, 85); r = c[3] * D.roll(0.8, 1.15);
        // from somewhere along the branch
        k = D.roll(0.45, 1);
        px = lerp(x, c[0], k); py = lerp(y, c[1], k); pz = lerp(z + tall * 0.36, c[2], k);
        tx = c[0] + dcos(a) * dcos(e) * r * 0.55; ty = c[1] + dsin(a) * dcos(e) * r * 0.55; tz = c[2] + dsin(e) * r * 0.5;
        demo_pole(b, px, py, pz, tx, ty, tz, tall * 0.0060, tall * 0.0036, #5c4430, 7, 0, 5);
        for (j = -1; j <= 1; j++) { a += j * 24 + D.roll(-8, 8); k = e + D.roll(-10, 30); demo_pole(b, tx, ty, tz, tx + dcos(a) * dcos(k) * r * 0.5, ty + dsin(a) * dcos(k) * r * 0.5, tz + dsin(k) * r * 0.45, tall * 0.0036, tall * 0.0010, #5c4430, 7, 0, 4); }
    }
    static q = [0, 1, 2, 2, 1, 3];
    for (i = 0; i < leaves; i++) {
        c = puffs[i mod array_length(puffs)];
        // on a ball around this branch's end
        a = D.roll(0, 360); e = darcsin(D.roll(-0.75, 1)); r = c[3] * D.roll(0.72, 1.06);
        px = c[0] + dcos(a) * dcos(e) * r; py = c[1] + dsin(a) * dcos(e) * r; pz = c[2] + dsin(e) * r * 0.8;
        tx = px - x; ty = py - y; tz = pz - z - tall * 0.5;
        l = sqrt(tx * tx + ty * ty + tz * tz);
        tx = tx / l * 0.6 + dcos(a) * dcos(e) * 0.7; ty = ty / l * 0.6 + dsin(a) * dcos(e) * 0.7; tz = tz / l * 0.6 + dsin(e) * 0.7;
        s = tall * D.roll(0.016, 0.030) * fine;
        a = D.roll(0, 360); e = D.roll(-50, 50);
        ux = dcos(a) * dcos(e) * s; uy = dsin(a) * dcos(e) * s; uz = dsin(e) * s;
        var wx = -dsin(a) * s * 0.7, wy = dcos(a) * s * 0.7, wz = D.roll(-0.6, 0.6) * s;
        k = merge_colour(green, #a8b040, clamp(D.roll(-0.3, 0.7), 0, 1));
        k = merge_colour(k, #182810, clamp(0.55 - (pz - z) / tall * 0.6, 0, 1));
        for (j = 0; j < 6; j++) {
            n = q[j];
            vertex_position_3d(b, px + ux * ((n & 1) * 2 - 1) + wx * ((n >> 1) * 2 - 1), py + uy * ((n & 1) * 2 - 1) + wy * ((n >> 1) * 2 - 1), pz + uz * ((n & 1) * 2 - 1) + wz * ((n >> 1) * 2 - 1));
            vertex_normal(b, tx, ty, tz);
            vertex_colour(b, k, 1);
            vertex_texcoord(b, 5, n);
        }
    }
}

/// Trees around the meadow.
function demo_trees(b) {
    var D = new DemoDice(404), i, a, r, px, py;
    static single = [[-34, 30, 13], [66, -8, 12], [30, -50, 14], [-62, -20, 12]];
    for (i = 0; i < 4; i++) demo_tree(b, single[i][0], single[i][1], demo_ground(single[i][0], single[i][1]), single[i][2], 11 + i * 7, #4c7424, 5200);
    for (i = 0; i < 46; i++) {
        a = D.roll(0, 360); r = D.roll(105, 330);
        px = dcos(a) * r; py = dsin(a) * r;
        // the way of the evening light stays free
        if (r < 190 && (px * 0.88 + py * 0.47) > r * 0.85) continue;
        // small woods
        if (demo_noise(px * 0.02 + 30, py * 0.02 + 60) < 0.42) continue;
        demo_tree(b, px, py, demo_ground(px, py), D.roll(9, 15), 100 + i, merge_colour(#4c7424, #2c5424, D.roll()), 900);
    }
}

/// A small bird: a body, and two wings that are drawn apart. side: 0 the body, -1 and 1 the wings
function demo_bird(b, side) {
    if (side == 0) {
        demo_loft(b, [[-0.16, 0, 0.005, 0.005], [-0.10, 0, 0.022, 0.012], [-0.02, 0, 0.038, 0.036], [0.06, 0.005, 0.034, 0.034], [0.11, 0.015, 0.022, 0.022], [0.15, 0.012, 0.004, 0.004]], #40302a, 0, 8, 10, 0);
        return;
    }
    demo_patch(b, 3, 4, method({ side: side }, function(u, v) { return [0.05 - u * 0.10 * (1 - v * 0.6) - v * 0.03, side * (0.02 + v * 0.22), 0.01 * sin(v * pi)]; }), #58443a, 0);
}
