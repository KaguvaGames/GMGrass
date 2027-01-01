// The showcase: a fox runs through a meadow at sunset. Seen from above, its way was a flower.

function PageFox() : DemoPage() constructor {
    film_seconds = 27;
    shot_frames = 200;
    film = global.demo.film != "" || global.demo.testing;
    take = global.demo.film != "" ? global.demo.take : "";     // "near": the camera stays with the fox
    if (take != "") film_seconds = 10;
    t = 0;
    sky = new DemoSky();
    sky.sun = [0.86, 0.46, 0.17];
    sky.sun_colour = [1.18, 0.74, 0.40];
    sky.horizon = [0.93, 0.66, 0.42];
    sky.zenith = [0.22, 0.34, 0.58];
    sky.clouds = 0.46;
    field = grass_create({ ground: demo_ground, density: demo_meadow, near: 11, tile: 4, reach: 430 });
    with (field) {
        blade_height = 0.52; blade_width = 0.017; flowers = 1.6; dry = 0.42; wind = 0.55; wind_direction = 200;
        colour_root = #1c3412; colour_tip = #7ca038; colour_dry = #c8a850; haze = 0.0016; recover_seconds = 900; flower_height = 0.62;
        flower_patches = 0.5; flower_size = 0.042;
    }
    sky.to_grass(field);
    if (film) field.build_each_draw = 4000;
    field.sun_colour = [2.0, 1.22, 0.58];
    frame = new DemoFrame();
    fox = new DemoFox();
    hills = demo_model(demo_hills);
    trees = demo_model(demo_trees);
    bird = [demo_model(function(b) { demo_bird(b, 0); }), demo_model(function(b) { demo_bird(b, -1); }), demo_model(function(b) { demo_bird(b, 1); })];
    birds = [];
    dice = new DemoDice(9);
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_texcoord();
    mote_format = vertex_format_end();
    motes = vertex_create_buffer();
    vertex_begin(motes, mote_format);
    var q = [[-1, -1], [1, -1], [-1, 1], [-1, 1], [1, -1], [1, 1]], a, b, c, i;
    repeat (1400) { a = dice.roll(); b = dice.roll(); c = dice.roll(); for (i = 0; i < 6; i++) { vertex_position_3d(motes, a, b, c); vertex_texcoord(motes, q[i][0], q[i][1]); } }
    vertex_end(motes);
    vertex_freeze(motes);
    way = film ? 40 : 0;                // where on the flower the fox is, in degrees
    laps = 0; speed_now = 7.5; goal = undefined; free = false;
    eye = [0, 0, 5]; at = [0, 0, 0]; fov = 45; orbit = 150; high = 14; distance = 5.5; last_x = 0; last_y = 0; above = 0; above_to = 0;
    if (!film) {
        demo_button(1000, 660, 260, "See its way from above", method(self, function() { above_to = 1 - above_to; }), method(self, function() { return above_to == 1; }));
        demo_button(790, 660, 200, "Fresh grass", method(self, function() { grass_clear_marks(field); }));
    }
    /// five loops, round everywhere
    static flower = function(a) { return [7.9 * dcos(a) + 7.0 * dcos(4 * a), 7.9 * dsin(a) - 7.0 * dsin(4 * a)]; };
    static smooth = function(a, b, v) { v = clamp((v - a) / (b - a), 0, 1); return v * v * (3 - 2 * v); };
    static step = function(dt) {
        var p, q, d, D = global.demo, i, b;
        t += dt;
        grass_update(field, dt);
        // the fox
        p = flower(way);
        q = flower(way + 0.5);
        var one = point_distance(p[0], p[1], q[0], q[1]) / 0.5, done = film && way >= 400;
        speed_now = done ? max(0, speed_now - dt * 9) : 8.6;
        way += speed_now * dt / one;
        if (!film && way > 360) way -= 360;
        p = flower(way); q = flower(way + 0.5);
        d = point_direction(p[0], p[1], q[0], q[1]);
        fox.lean = lerp(fox.lean, clamp(angle_difference(d, fox.turn) / dt * speed_now * -0.006, -16, 16), 1 - exp(-dt * 6));
        fox.x = p[0]; fox.y = p[1]; fox.z = demo_ground(p[0], p[1]); fox.turn = d; fox.run = speed_now;
        fox.update(dt);
        grass_walk(field, fox.x, fox.y, fox.z + 0.3, 0.62, 0.95);
        // birds that it startles
        if (film ? (t > 4.6 && array_length(birds) == 0) : (frac(t / 14) < dt / 14 && t > 3)) {
            birds = [];
            q = flower(way + 24);
            repeat (34) array_push(birds, [q[0] + dice.roll(-3.5, 3.5), q[1] + dice.roll(-3.5, 3.5), demo_ground(q[0], q[1]) + dice.roll(0.2, 0.5), d + dice.roll(-55, 55), dice.roll(4.5, 7), dice.roll(2.2, 4.6), dice.roll(0, 1), dice.roll(0, 0.7)]);
        }
        for (i = array_length(birds) - 1; i >= 0; i--) {
            b = birds[i];
            if (b[7] > 0) { b[7] -= dt; continue; }
            b[3] += angle_difference(20 + dsin(t * 40 + i * 9) * 25, b[3]) * dt * 0.7;
            b[0] += dcos(b[3]) * b[4] * dt; b[1] -= dsin(b[3]) * b[4] * dt; b[2] += b[5] * dt;
            b[5] = lerp(b[5], 1.0, dt * 0.35); b[4] = min(12, b[4] + dt * 1.6);
            b[6] = frac(b[6] + dt * (b[5] > 1.6 ? 9 : 5.5));
        }
        // the camera
        if (film) {
            var k = take == "near" ? 0 : smooth(10.5, 17.5, t), side, r, h;
            side = fox.turn + lerp(lerp(38, -30, smooth(1, 5, t)), -150, smooth(5, 9.5, t));
            fox_way = is_undefined(goal) ? side : goal + angle_difference(side, goal) * (1 - exp(-dt * 2.4));
            goal = fox_way;
            r = lerp(3.6, 5.2, smooth(2, 8, t)); h = lerp(0.62, 1.35, smooth(3, 8, t));
            var ex = fox.x + dcos(goal) * r, ey = fox.y - dsin(goal) * r, ez = max(fox.z + h, demo_ground(ex, ey) + 0.55);
            // up, on the side away from the sun
            var a2 = 208 - (t - 14) * 1.6, tx = dcos(a2) * 27, ty = -dsin(a2) * 27, tz = 25;
            eye = [lerp(ex, tx, k), lerp(ey, ty, k), lerp(ez, tz, power(k, 1.3)) ];
            at = [lerp(fox.x + dcos(fox.turn) * 0.5, 1.5, k), lerp(fox.y - dsin(fox.turn) * 0.5, 0.5, k), lerp(fox.z + 0.78, 0, k)];
            fov = lerp(44, 52, k);
            // from high above more blades are needed
            field.near = lerp(11, 21, k);
            // and the eye gets used to the dark ground
            field.sun_colour = [2.0 + 1.5 * k, 1.22 + 1.0 * k, 0.58 + 0.42 * k];
        }
        else {
            if (D.held && !D.over_ui) { orbit -= (D.mx - last_x) * 0.25; high = clamp(high + (D.my - last_y) * 0.2, 4, 80); }
            last_x = D.mx; last_y = D.my;
            if (mouse_wheel_up()) distance *= 0.9;
            if (mouse_wheel_down()) distance *= 1.1;
            distance = clamp(distance, 2.5, 60);
            above = lerp(above, above_to, 1 - exp(-dt * 2));
            var e1 = [fox.x + dcos(orbit) * dcos(high) * distance, fox.y - dsin(orbit) * dcos(high) * distance, fox.z + 0.6 + dsin(high) * distance];
            e1[2] = max(e1[2], demo_ground(e1[0], e1[1]) + 0.5);
            eye = [lerp(e1[0], dcos(orbit) * 27, above), lerp(e1[1], -dsin(orbit) * 27, above), lerp(e1[2], 27, above)];
            at = [lerp(fox.x, 0, above), lerp(fox.y, 0, above), lerp(fox.z + 0.75, 0, above)];
        }
    };
    static draw_birds = function() {
        var i, b, m, f;
        for (i = 0; i < array_length(birds); i++) {
            b = birds[i];
            if (b[7] > 0) continue;
            m = matrix_build(b[0], b[1], b[2], 0, min(35, b[5] * 9), b[3], 1.5, 1.5, 1.5);
            f = dsin(b[6] * 360) * 58 + 8;
            matrix_set(matrix_world, m);
            vertex_submit(bird[0], pr_trianglelist, -1);
            matrix_set(matrix_world, matrix_multiply(matrix_build(0, 0, 0, -f, 0, 0, 1, 1, 1), m));
            vertex_submit(bird[1], pr_trianglelist, -1);
            matrix_set(matrix_world, matrix_multiply(matrix_build(0, 0, 0, f, 0, 0, 1, 1, 1), m));
            vertex_submit(bird[2], pr_trianglelist, -1);
        }
        matrix_set(matrix_world, matrix_build_identity());
    };
    static draw = function() {
        frame.cast(sky, field, fox.x + 4, fox.y + 2, fox.z, method(self, function() { fox.draw_plain(); vertex_submit(trees, pr_trianglelist, -1); }), t, fox.bend);
        frame.start(eye, at, fov);
        sky.draw(eye[0], eye[1], eye[2]);
        frame.models(sky, field, eye, t);
        vertex_submit(hills, pr_trianglelist, -1);
        vertex_submit(trees, pr_trianglelist, -1);
        draw_birds();
        shader_reset();
        fox.draw(frame, sky, field, eye);
        grass_draw_ground(field);
        grass_draw(field);
        // motes in the light
        gpu_set_zwriteenable(false);
        gpu_set_blendenable(true);
        gpu_set_blendmode(bm_add);
        shader_set(shd_demo_mote);
        shader_set_uniform_f(shader_get_uniform(shd_demo_mote, "u_vEye"), eye[0], eye[1], eye[2], 16);
        shader_set_uniform_f(shader_get_uniform(shd_demo_mote, "u_vDrift"), -t * 0.55, t * 0.2, t * 0.03, t);
        shader_set_uniform_f(shader_get_uniform(shd_demo_mote, "u_colour"), 1.3, 0.95, 0.50, 0.9);
        vertex_submit(motes, pr_trianglelist, -1);
        shader_reset();
        frame.finish(sky);
    };
    static gui = function() {
        var s = grass_statistics(field);
        demo_text(210, 24, "Drag to look around, wheel to come closer", 17, #f4e8d0);
        demo_text(24, 680, string(s.blades) + " blades of " + string_format(s.full / 1000000, 1, 0) + " million within reach", 17, #f4e8d0);
    };
    static clean = function() {
        var i, m = [hills, trees, motes, bird[0], bird[1], bird[2]];
        for (i = 0; i < 6; i++) vertex_delete_buffer(m[i]);
        vertex_format_delete(mote_format);
        fox.clean();
        frame.clean();
        grass_destroy(field);
        sky.clean();
    };
}

/// Thinner here and there.
function demo_meadow(x, y) {
    return clamp(0.62 + demo_noise(x * 0.12 + 11, y * 0.12 + 70) * 0.9 - 0.25 * demo_noise(x * 0.035 + 3, y * 0.035 + 5), 0, 1);
}
