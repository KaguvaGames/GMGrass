// A flying saucer draws in the corn: six beams press the blades down, all in the direction they go.

function PageUfo() : PageScene() constructor {
    film_seconds = 10;
    shot_frames = 480;
    sky.sun = [-0.88, 0.40, 0.085];
    sky.sun_colour = [0.95, 0.52, 0.34];
    sky.horizon = [0.50, 0.34, 0.36];
    sky.zenith = [0.06, 0.10, 0.26];
    sky.clouds = 0.42;
    sky.stars = 0.55;
    frame.rays = 0.4; frame.size = 60;
    field = grass_create({ ground: function(x, y) { return demo_ground(x, y) * 0.5; }, near: 20, tile: 3, reach: 430 });
    with (field) {
        blade_height = 0.95; blade_width = 0.024; dry = 1.5; flowers = 0; wind = 0.5; wind_direction = 150; gust_size = 18; haze = 0.0016; recover_seconds = 900;
        colour_root = #3c3010; colour_tip = #c0a040; colour_dry = #d8b04c; wild = 0.35; shine = 0.5;
    }
    sky.to_grass(field);
    if (film) field.build_each_draw = 4000;
    field.sun_colour = [1.0, 0.66, 0.46];
    body = demo_model(demo_saucer);
    bulbs = demo_model(function(b) { for (var i = 0; i < 18; i++) demo_ball(b, dcos(i * 20) * 4.72, dsin(i * 20) * 4.72, -0.02, 0.17, 0.17, i mod 3 == 0 ? #ff8c50 : (i mod 3 == 1 ? #80ffd8 : #ffe090), 3, 0, 8, 2.2); });
    time_line = 0; spin = 0; spots = []; old = []; base = matrix_build_identity();
    pen = undefined; px = 0; py = 0; pz = 13; beams = 1; tilt_x = 0; tilt_y = 0;
    if (!film) {
        orbit = 120; high = 40; distance = 46;
        demo_button(1040, 660, 220, "Draw it again", method(self, function() { grass_clear_marks(field); time_line = 0; old = []; }));
    }
    /// where beam number i is at a moment; undefined: it is off
    static spot = function(i, m) {
        var a = i * 60, r, s, c;
        if (m < 3.6) { s = demo_smooth(-0.6, 3.6, m); return [dcos(a + 150 * s) * (3.4 + 9 * dsin(180 * s)), -dsin(a + 150 * s) * (3.4 + 9 * dsin(180 * s))]; }
        a += 150;
        if (m < 4.8) { s = demo_smooth(3.6, 4.8, m); r = lerp(3.4, 16, s); return [dcos(a - 45 * s) * r, -dsin(a - 45 * s) * r]; }
        a -= 45;
        if (m < 6.5) { s = (m - 4.8) / 1.7; return [dcos(a + 62 * s) * 16, -dsin(a + 62 * s) * 16]; }
        a += 62;
        if (m < 7.9) { s = (m - 6.5) / 1.4 * 370; c = 19.2; return [dcos(a) * c - dcos(a + s) * 3.2, -dsin(a) * c + dsin(a + s) * 3.2]; }
        return undefined;
    };
    static step = function(dt) {
        var i, k, p, q, n = 4, D = global.demo, before = time_line, m;
        t += dt;
        time_line += dt;
        sky.time += dt;
        spin += dt * 70;
        grass_update(field, dt);
        // where it hangs: it flies away when it is done
        m = film ? max(0, time_line - 8.5) : 0;
        px = dsin(t * 50) * 0.5 + 70 * m * m; py = dcos(t * 37) * 0.5 - 30 * m * m; pz = 13 + dsin(t * 80) * 0.35 + 26 * m * m;
        tilt_x = dsin(t * 50) * 3 + min(28, m * 60); tilt_y = dcos(t * 37) * 3 + min(14, m * 30);
        base = matrix_multiply(matrix_build(0, 0, 0, 0, 0, spin, 1, 1, 1), matrix_build(px, py, pz, tilt_y, tilt_x, 0, 1, 1, 1));
        spots = [];
        if (!film && time_line > 8.5 && D.held && !D.over_ui) {
            // the player's pen
            p = mouse_place();
            if (!is_undefined(p)) {
                if (!is_undefined(pen)) { k = point_distance(pen[0], pen[1], p[0], p[1]); q = min(k, 30 * dt) / max(k, 0.001); p = [lerp(pen[0], p[0], q), lerp(pen[1], p[1], q)]; grass_press(field, p[0], p[1], 1.1, 1, p[0] - pen[0], p[1] - pen[1]); }
                pen = p;
                array_push(spots, p);
            }
        }
        else {
            pen = undefined;
            for (i = 0; i < 6; i++) {
                q = spot(i, before);
                for (k = 1; k <= n; k++) {
                    p = spot(i, lerp(before, time_line, k / n));
                    if (is_undefined(p) || is_undefined(q)) continue;
                    grass_press(field, p[0], p[1], 1.15, 1, p[0] - q[0], p[1] - q[1]);
                    q = p;
                }
                if (!is_undefined(p)) array_push(spots, p);
            }
        }
        beams = lerp(beams, array_length(spots) > 0 ? 1 : 0, 1 - exp(-dt * 12));
        if (film) {
            k = demo_keys([[0, 13, -17, 1.5, 0, 0, 7.5, 62], [2.2, 20, -14, 2.4, 0, 0, 7.0, 60], [4.6, 24, -24, 16, 0, 0, 4, 54], [7.2, 8, -33, 36, 0, 0, 0, 52], [10.5, -10, -32, 36, 0, -1.5, 0, 54]], t);
            eye = [k[0], k[1], k[2]]; at = [k[3], k[4], k[5]]; fov = k[6];
        }
        else look_around(dt, time_line < 8.5 || D.over_ui);
        // its light on the corn
        var l = [[px, py, 15, #30443c]];
        for (i = 0; i < array_length(spots); i++) { array_push(l, [spots[i][0], spots[i][1], 4.2, #88c8a8]); array_push(l, [spots[i][0], spots[i][1], 1.9, #a0c0b0]); }
        // seen from above the eye gets used to the dark field
        k = film ? demo_smooth(2.5, 7.5, t) : clamp((eye[2] - 8) / 30, 0, 1);
        field.sun_colour = [1.0 + k * 1.1, 0.66 + k * 0.72, 0.46 + k * 0.42];
        field.sky_horizon = [sky.horizon[0] * (1 + k * 1.1), sky.horizon[1] * (1 + k * 1.1), sky.horizon[2] * (1 + k * 0.9)];
        field.sky_zenith = [sky.zenith[0] + k * 0.25, sky.zenith[1] + k * 0.25, sky.zenith[2] + k * 0.22];
        lamps.on_grass(field, 0, 0, 40, [92 + k * 22, 92 + k * 22, 100 + k * 14], l);
        shade_at = [0, 0, 0];
    };
    static solids = function(pass) {
        matrix_set(matrix_world, base);
        vertex_submit(body, pr_trianglelist, -1);
        vertex_submit(bulbs, pr_trianglelist, -1);
        matrix_set(matrix_world, matrix_build_identity());
    };
    static lights = function() {
        var i, p, a;
        lamps.halo(px, py, pz - 0.9, 5.5, #60ffc8, 0.30 * beams);
        for (i = 0; i < array_length(spots); i++) {
            p = spots[i];
            lamps.beam([px, py, pz - 0.8, 0.22, 0.75], [p[0], p[1], 0.3, 1.5, 0.28], #70ffcc);
            lamps.halo(p[0], p[1], 0.8, 2.6, #70ffcc, 0.30);
        }
        for (i = 0; i < 18; i++) {
            a = i * 20;
            p = matrix_transform_vertex(base, dcos(a) * 4.75, dsin(a) * 4.75, 0);
            lamps.halo(p[0], p[1], p[2], 0.8, i mod 3 == 0 ? #ff8c50 : (i mod 3 == 1 ? #80ffd8 : #ffe090), 0.25 + 0.35 * max(0, dsin(t * 400 + i * 120)));
        }
    };
    static gui = function() {
        if (film) return;
        demo_text(210, 24, time_line < 8.5 ? "grass_press with a direction: the blades lie the way each beam goes" : "Hold the button over the field: the beam is yours. The wheel comes closer", 17, #f4e8d0);
    };
    static clean = function() { vertex_delete_buffer(body); vertex_delete_buffer(bulbs); clean_scene(); };
}

/// The saucer: turned metal, with a glass dome.
function demo_saucer(b) {
    static rim = [[0, -0.95], [1.2, -0.92], [1.5, -0.70], [3.0, -0.52], [4.55, -0.12], [4.8, 0.05], [4.5, 0.20], [3.0, 0.62], [2.1, 0.95], [1.95, 1.06]];
    demo_patch(b, 72, 27, method({ rim: rim }, function(u, v) {
        var k = v * 9, i = min(8, floor(k)), r = lerp(rim[i][0], rim[i + 1][0], k - i), z = lerp(rim[i][1], rim[i + 1][1], k - i);
        return [dcos(u * 360) * r, dsin(u * 360) * r, z];
    }), function(u, v) {
        if (v < 0.11) return #c8fff0;
        return (floor(u * 36) mod 3 == 0) ? #8c98a8 : (v > 0.55 && v < 0.62 ? #58646c : #b4bcc8);
    }, 9, 0);
    demo_patch(b, 32, 10, function(u, v) { var e = v * 90; return [dcos(u * 360) * dcos(e) * 1.95, dsin(u * 360) * dcos(e) * 1.95, 1.04 + dsin(e) * 1.25]; }, #285c64, 9, 1);
}
