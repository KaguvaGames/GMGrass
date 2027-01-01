// A flock of sheep eats its way through the high meadow: grass_cut under every mouth.

function PageSheep() : PageScene() constructor {
    film_seconds = 11;
    shot_frames = 420;
    sky.sun = [0.78, -0.46, 0.50];
    sky.sun_colour = [1.28, 1.14, 0.90];
    sky.horizon = [0.76, 0.87, 0.95];
    sky.zenith = [0.16, 0.42, 0.80];
    sky.clouds = 0.50;
    frame.rays = 0.3; frame.size = 46;
    field = grass_create({ ground: demo_ground, near: 14, reach: 430, seed: 5 });
    with (field) {
        blade_height = 0.80; blade_width = 0.021; flowers = 6; flower_height = 0.90; flower_size = 0.058; flower_patches = 0.42; flower_colours = [ #ffffff, #ffd028, #f070b0 ]; dry = 0.12; wind = 0.5;
        colour_root = #3c7420; colour_tip = #84bc3c; grow_seconds = 0;
    }
    sky.to_grass(field);
    if (film) field.build_each_draw = 4000;
    field.sun_colour = [2.3, 2.0, 1.5];
    trees = demo_model(demo_trees);
    parts = demo_sheep_parts();
    sheep = [];
    dice = new DemoDice(21);
    for (var i = 0; i < 17; i++) {
        // a wedge, the boldest in front; the last four are lambs
        var lamb = i > 12, row = lamb ? 0 : ceil(i / 2), side = (i & 1) * 2 - 1;
        array_push(sheep, { x: lamb ? -7.5 - (i - 13) * 1.5 : 1 - row * 0.85 + dice.roll(-0.2, 0.2), y: lamb ? (i - 14.5) * 2.2 : side * row * 1.02, a: dice.roll(0, 360), size: lamb ? 0.55 : dice.roll(0.93, 1.08), lamb: lamb, pace: dice.roll(0.94, 1.06), turn: 0, m: matrix_build_identity(), head: 0, step_: 0, dark: i == 4 });
    }
    start = -13; gone = 0; eaten = 0;
    if (!film) {
        distance = 13; high = 18; orbit = 20;
        demo_button(1040, 660, 220, "Fresh grass", method(self, function() { grass_clear_marks(field); eaten = 0; }));
    }
    static step = function(dt) {
        var i, s, a, px, py, d, h, g;
        t += dt;
        sky.time += dt;
        grass_update(field, dt);
        gone += dt * 2.1;
        for (i = 0; i < array_length(sheep); i++) {
            s = sheep[i];
            // a large round: 40 to the middle, so the way is nearly straight
            a = (start + gone + s.x) / 26 * 180 / pi;
            d = 26 + s.y;
            px = dsin(a) * d; py = 26 - dcos(a) * d;
            s.turn = -a + dsin(t * 60 * s.pace + s.a) * 5;
            s.step_ = frac(s.step_ + dt * (s.lamb ? 1.9 : 1.25) * s.pace);
            h = demo_ground(px, py);
            g = s.lamb ? max(0, dsin(t * 380 * s.pace + s.a)) * 0.34 : abs(dsin(s.step_ * 360)) * 0.03;
            s.head = s.lamb ? 10 : -34 + dsin(t * 420 * s.pace + s.a) * 5 + max(0, dsin(t * 55 + s.a * 3) - 0.75) * 190;
            if (film && !s.lamb && i < 7) s.head = lerp(4 + dsin(t * 90 + i * 70) * 5, s.head, demo_smooth(2.0 + i * 0.15, 2.9 + i * 0.15, t));
            s.m = matrix_build(px, py, h + g, 0, s.lamb ? dcos(t * 380 * s.pace + s.a) * 14 : dsin(s.step_ * 360) * 1.5, s.turn, s.size, s.size, s.size);
            if (s.lamb) grass_push(field, px, py, h + g, 0.5);
            else eaten += grass_cut(field, px + dcos(s.turn) * 0.95 * s.size, py - dsin(s.turn) * 0.95 * s.size, 0.80, 0.24);
            if (i == 0) { shade_at = [px - 2, py, h]; lead = [px, py, h, s.turn]; }
        }
        if (film) {
            var k = demo_keys([[0, 3.4, 30, 1.30, 0.1, 0.80, 50], [2.6, 4.2, -14, 1.35, 0, 0.75, 50], [6, 8.5, -58, 3.4, -2.0, 0.3, 50], [11, 14, -112, 6.5, -4.5, 0, 50]], t);
            a = lead[3] + k[1];
            eye = [lead[0] + dcos(a) * k[0], lead[1] - dsin(a) * k[0], 0];
            eye[2] = max(lead[2] + k[2], demo_ground(eye[0], eye[1]) + 0.7);
            at = [lead[0] + dcos(lead[3]) * k[3], lead[1] - dsin(lead[3]) * k[3], lead[2] + k[4]]; fov = k[5];
        }
        else { target = [lead[0] - dcos(lead[3]) * 2, lead[1] + dsin(lead[3]) * 2, lead[2] + 0.5]; look_around(dt); }
    };
    lead = [0, 0, 0, 0];
    static one = function(s, plain) {
        var i, a, p = s.dark ? parts.dark : parts.wool;
        matrix_set(matrix_world, s.m);
        vertex_submit(p, pr_trianglelist, -1);
        matrix_set(matrix_world, matrix_multiply(matrix_build(0.70, 0, 0.94, 0, s.head, 0, 1, 1, 1), s.m));
        vertex_submit(s.dark ? parts.cap_dark : parts.cap, pr_trianglelist, -1);
        if (!plain) return;
        vertex_submit(parts.face, pr_trianglelist, -1);
        for (i = 0; i < 4; i++) {
            a = dsin(s.step_ * 360 + (i == 0 || i == 3 ? 0 : 180)) * 24;
            matrix_set(matrix_world, matrix_multiply(matrix_build(i < 2 ? 0.34 : -0.36, (i & 1) * 0.32 - 0.16, 0.50, 0, a, 0, 1, 1, 1), s.m));
            vertex_submit(parts.leg, pr_trianglelist, -1);
        }
    };
    static solids = function(pass) {
        for (var i = 0; i < array_length(sheep); i++) one(sheep[i], true);
        matrix_set(matrix_world, matrix_build_identity());
        vertex_submit(trees, pr_trianglelist, -1);
    };
    static furry = function() {
        var i, k, layers = 12;
        for (k = 1; k < layers; k++) {
            frame.models(sky, field, eye, t, 0, k / (layers - 1));
            for (i = 0; i < array_length(sheep); i++) if (point_distance_3d(eye[0], eye[1], eye[2], sheep[i].m[12], sheep[i].m[13], sheep[i].m[14]) < 22 || (k & 1) == 0) one(sheep[i], false);
        }
        matrix_set(matrix_world, matrix_build_identity());
        shader_reset();
    };
    static gui = function() {
        demo_text(210, 24, "grass_cut under every mouth. Drag to look around", 17, #f0f4e0);
        demo_text(1256, 60, "Eaten: " + string_format(eaten, 1, 0), 24, #fff4c0, fa_right);
    };
    static clean = function() {
        var i, n = variable_struct_get_names(parts);
        for (i = 0; i < array_length(n); i++) vertex_delete_buffer(parts[$ n[i]]);
        vertex_delete_buffer(trees);
        clean_scene();
    };
}

/// A sheep that looks to +x: wool, a dark face, a leg that hangs from its joint.
function demo_sheep_parts() {
    static wool_ = function(b, colour, low) {
        demo_patch(b, 40, 26, function(u, v) {
            var a = u * 360, e = v * 180 - 90, c = dcos(e), k = 1 + 0.075 * (abs(dsin(a * 4)) * abs(dsin(e * 4 + 20)) - 0.4);
            return [dsin(e) * 0.66 * k - 0.02, dcos(a) * c * 0.40 * k, 0.80 + dsin(a) * c * 0.38 * k];
        }, method({ c1: colour, c2: low }, function(u, v) { return merge_colour(c1, c2, clamp(0.45 - dsin(u * 360) * 0.6, 0, 1) * 0.8); }), 1, 0.10);
        demo_ball(b, -0.66, 0, 0.84, 0.10, 0.13, colour, 1, 0, 10, 0.05);
    };
    static cap_ = function(b, colour) { demo_ball(b, 0.05, 0, 0.13, 0.115, 0.080, colour, 1, 0, 14, 0.05); demo_ball(b, -0.14, 0, -0.05, 0.19, 0.19, colour, 1, 0, 14, 0.07); };
    return {
        wool: demo_model(method({ f: wool_ }, function(b) { f(b, #aaa499, #9c8e7a); })),
        dark: demo_model(method({ f: wool_ }, function(b) { f(b, #5c4c44, #342a26); })),
        cap: demo_model(method({ f: cap_ }, function(b) { f(b, #aaa499); })),
        cap_dark: demo_model(method({ f: cap_ }, function(b) { f(b, #5c4c44); })),
        face: demo_model(function(b) {
            demo_loft(b, [[-0.05, 0.0, 0.02, 0.02], [0.0, 0.0, 0.115, 0.13], [0.14, 0.0, 0.118, 0.125], [0.27, -0.035, 0.088, 0.092], [0.37, -0.060, 0.072, 0.066], [0.42, -0.065, 0.02, 0.02]], function(v, up, side) { return v > 0.86 ? #6c5450 : #3c302e; }, 0, 18, 24, 0);
            for (var s = -1; s <= 1; s += 2) {
                demo_patch(b, 8, 8, method({ s: s }, function(u, v) { var a = u * 360, k = sin(pi * power(v, 0.7)); return [0.02 + dcos(a) * 0.05 * k, s * (0.10 + v * 0.22), 0.045 - v * 0.06 + dsin(a) * 0.022 * k]; }), #4c3c38, 0);
                demo_ball(b, 0.165, s * 0.106, 0.045, 0.036, 0.036, #f8f0dc, 0, 0, 10);
                demo_ball(b, 0.180, s * 0.124, 0.046, 0.025, 0.025, #080404, 0, 0, 8);
                demo_ball(b, 0.200, s * 0.138, 0.058, 0.008, 0.008, #ffffff, 3, 0, 6, 1);
                demo_ball(b, 0.405, s * 0.030, -0.045, 0.012, 0.010, #180c0c, 0, 0, 6);
            }
        }),
        leg: demo_model(function(b) {
            demo_pole(b, 0, 0, 0.06, 0, 0, -0.42, 0.058, 0.040, #3c302e, 0, 0, 9);
            demo_pole(b, 0.01, 0, -0.42, 0.015, 0, -0.50, 0.050, 0.056, #1c1614, 0, 0, 9);
        })
    };
}
