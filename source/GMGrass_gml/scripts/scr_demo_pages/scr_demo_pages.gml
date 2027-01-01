// One small page for each part: a field to change, things that touch it, cutting, and maps from pictures.

/// A camera that turns around a place: drag, and the wheel comes closer. The film and the self-test turn it slowly.
function DemoOrbit(_x, _y, _z, _turn, _tilt, _far) constructor {
    x = _x; y = _y; z = _z; turn = _turn; tilt = _tilt; far = _far; lx = 0; ly = 0; ex = 0; ey = 0; ez = 0; idle = 0;
    static step = function(dt, use_drag = true) {
        var D = global.demo;
        if (use_drag && D.held && !D.over_ui && !D.pressed) {
            turn += (D.mx - lx) * 0.25; tilt = clamp(tilt + (D.my - ly) * 0.2, 3, 85);
            idle = 0;
        }
        else { idle += dt; if (idle > 3 || D.testing || D.film != "") turn += dt * 3; }
        lx = D.mx; ly = D.my;
        if (mouse_wheel_up()) far *= 0.9;
        if (mouse_wheel_down()) far *= 1.1;
        ex = x + dcos(turn) * dcos(tilt) * far; ey = y - dsin(turn) * dcos(tilt) * far; ez = z + dsin(tilt) * far;
    };
    static set = function() { demo_camera(ex, ey, ez, x, y, z, 50); };
    /// where the mouse's ray goes
    static ray = function() {
        var D = global.demo, fx = x - ex, fy = y - ey, fz = z - ez, k = 1 / sqrt(fx * fx + fy * fy + fz * fz), rx, ry, ux, uy, uz, t = dtan(25), a = (D.mx / DEMO_W * 2 - 1) * t * DEMO_W / DEMO_H, b = (1 - D.my / DEMO_H * 2) * t;
        fx *= k; fy *= k; fz *= k;
        k = 1 / sqrt(fx * fx + fy * fy);
        rx = -fy * k; ry = fx * k;
        ux = -ry * fz; uy = rx * fz; uz = ry * fx - rx * fy;
        uz = sqrt(fx * fx + fy * fy);
        ux = -fx * fz * k; uy = -fy * fz * k;
        return [fx - rx * a + ux * b, fy - ry * a + uy * b, fz + uz * b];
    };
}

/// A page with a field, a sky and a camera that turns.
function PageMeadow() : DemoPage() constructor {
    t = 0;
    sky = new DemoSky();
    sky.sun = [0.55, 0.5, 0.42];
    sky.sun_colour = [1.35, 1.2, 0.92];
    sky.horizon = [0.76, 0.86, 0.94];
    sky.zenith = [0.20, 0.44, 0.80];
    frame = new DemoFrame();
    frame.rays = 0.3;
    field = undefined;
    cam = new DemoOrbit(0, 0, 0.5, 215, 14, 14);
    hills = demo_model(demo_hills);
    static things = function() { };
    static ground_at = function(px, py) { return demo_ground(px, py); };
    static draw = function() {
        var e = [cam.ex, cam.ey, max(cam.ez, ground_at(cam.ex, cam.ey) + 0.4)];
        frame.cast(sky, field, cam.x, cam.y, cam.z, method(self, things), t);
        frame.start(e, [cam.x, cam.y, cam.z], 50);
        sky.draw(e[0], e[1], e[2]);
        frame.models(sky, field, e, t);
        vertex_submit(hills, pr_trianglelist, -1);
        things();
        shader_reset();
        grass_draw_ground(field);
        grass_draw(field);
        frame.finish(sky);
    };
    /// where the mouse's ray meets the ground
    static mouse_place = function() {
        var r = cam.ray(), k, d = 0.5, px, py;
        for (k = 0; k < 160; k++) {
            px = cam.ex + r[0] * d; py = cam.ey + r[1] * d;
            if (cam.ez + r[2] * d < ground_at(px, py)) return [px, py];
            d += max(0.05, d * 0.03);
        }
        return undefined;
    };
    static numbers = function() {
        var s = grass_statistics(field);
        demo_text(24, 692, string(s.blades) + " blades, " + string(s.flowers) + " flowers, " + string(s.triangles) + " triangles", 16, #f0f4e0);
    };
    static gui = function() { numbers(); };
    static clean = function() { vertex_delete_buffer(hills); frame.clean(); sky.clean(); grass_destroy(field); };
}

/// The field itself: how strong the wind is, how many blades, and the year from spring to winter.
function PageField() : PageScene() constructor {
    film_seconds = 12;
    shot_frames = 300;
    sky.sun = [0.35, 0.72, 0.46];
    sky.zenith = [0.18, 0.42, 0.80];
    frame.rays = 0.35; frame.size = 64;
    field = grass_create({ ground: demo_ground, density: demo_meadow, near: 15, reach: 430 });
    field.blade_width = 0.019; field.flower_size = 0.060; field.flower_patches = 0.35;
    field.flower_colours = [ #ffffff, #ffd020, #e860b0 ];
    if (film) field.build_each_draw = 4000;
    tree = demo_model(function(b) { demo_tree(b, 0, 0, demo_ground(0, 0), 12, 31, #4c8424, 13000, 0.74, 16); });
    // what falls: leaves, and snow
    leaf = demo_model(function(b) { demo_patch(b, 7, 1, function(u, v) { return [dcos(u * 360) * v * 0.13, dsin(u * 360) * v * 0.085, 0.02 * sqr(dcos(u * 360)) * v]; }, #e06814, 0); });
    flake = demo_model(function(b) { demo_ball(b, 0, 0, 0, 0.028, 0.028, c_white, 3, 0, 6, 1.1); });
    falling = [];
    dice = new DemoDice(12);
    repeat (420) array_push(falling, [dice.roll(-15, 15), dice.roll(-15, 15), dice.roll(0, 11), dice.roll(0.7, 1.4), dice.roll(0, 360), dice.roll()]);
    trees = demo_model(demo_trees);
    year = 0; height = 1;
    make_motes(1400);
    target = [0, 0, 3.6]; distance = 17; orbit = 250; high = 6; wind_wanted = 0.7;
    if (!film) {
        demo_slider(40, 620, 260, "Wind", 0, 2, 0.7, method(self, function(v) { wind_wanted = v; }));
        demo_slider(340, 620, 260, "How many blades", 0.05, 1, 1, method(self, function(v) { field.amount = v; }));
        demo_slider(640, 620, 260, "From spring to winter", 0, 3, 0, method(self, function(v) { year = v; }));
        demo_slider(940, 620, 260, "Height", 0.2, 2, 1, method(self, function(v) { height = v; }));
    }
    /// 0 spring, 1 summer, 2 autumn, 3 winter: every part of the look goes from one to the next
    static of_year = function(list) {
        var i = min(2, floor(year)), f = demo_smooth(0, 1, year - i), a = list[i], b = list[i + 1], k, r;
        if (!is_array(a)) return lerp(a, b, f);
        r = [];
        for (k = 0; k < array_length(a); k++) r[k] = lerp(a[k], b[k], f);
        return r;
    };
    static paint_of_year = function(list) { var i = min(2, floor(year)); return merge_colour(list[i], list[i + 1], demo_smooth(0, 1, year - i)); };
    static step = function(dt) {
        t += dt;
        sky.time += dt * 2;
        grass_update(field, dt);
        if (film) year = clamp((t - 0.8) / 3.1, 0, 3);
        var s = of_year([1, 1, 1, 0]), n;
        sky.sun_colour = of_year([[1.30, 1.20, 1.0], [1.38, 1.18, 0.86], [1.42, 0.98, 0.58], [0.78, 0.80, 0.88]]);
        sky.horizon = of_year([[0.74, 0.88, 0.96], [0.78, 0.86, 0.90], [0.94, 0.78, 0.60], [0.58, 0.67, 0.80]]);
        sky.zenith = of_year([[0.18, 0.46, 0.84], [0.14, 0.40, 0.82], [0.28, 0.38, 0.64], [0.28, 0.40, 0.60]]);
        sky.clouds = of_year([0.46, 0.40, 0.56, 0.74]);
        sky.season = of_year([[1.15, 0.36, 0.66, 0.92], [0.35, 0.60, 0.16, 0.0], [1.0, 0.40, 0.06, 0.95], [0.75, 0.42, 0.20, 0.9]]);
        sky.bare = of_year([0.0, 0, 0.10, 1.05]);
        sky.snow = of_year([0, 0, 0, 1]);
        sky.to_grass(field);
        field.sun_colour = of_year([[2.2, 2.05, 1.6], [2.3, 2.0, 1.4], [2.3, 1.65, 1.0], [1.15, 1.18, 1.3]]);
        field.wind = wind_wanted * of_year([0.9, 0.8, 1.7, 0.6]);
        field.blade_height = height * of_year([0.46, 0.78, 0.70, 0.30]);
        field.flower_height = height * of_year([0.60, 0.88, 0.5, 0.18]);
        field.flowers = of_year([9, 4, 0.0, 0]);
        field.dry = of_year([0.0, 0.32, 1.1, 0.0]);
        field.colour_tip = paint_of_year([ #8ccc3c, #84b038, #c0a040, #e8f0fc ]);
        field.colour_root = paint_of_year([ #1c4818, #20441a, #443414, #90a4c0 ]);
        field.colour_dry = paint_of_year([ #b8c060, #d0b858, #d89838, #e8ecf8 ]);
        field.colour_soil = paint_of_year([ #6a5438, #6a5438, #74502c, #e4ecf8 ]);
        // petals, leaves and snow in the air
        mote_colour = of_year([[1.3, 0.85, 1.05, 0.5], [1.1, 1.0, 0.6, 0.15], [1.5, 0.7, 0.15, 0.9], [0.9, 0.95, 1.05, 1.1]]);
        mote_drift = [-0.9, 0.35, of_year([-0.25, 0.02, -0.5, -1.1])];
        shade_at = [0, 0, demo_ground(0, 0)];
        if (film) {
            n = 262 - t * 9;
            eye = [dcos(n) * (17 - t * 0.35), -dsin(n) * (17 - t * 0.35), 0];
            eye[2] = demo_ground(eye[0], eye[1]) + 1.25 + t * 0.06;
            at = [0, 0, 4.3]; fov = 52;
        }
        else look_around(dt);
    };
    static solids = function(pass) { 
        vertex_submit(tree, pr_trianglelist, -1);
        vertex_submit(trees, pr_trianglelist, -1);
        if (pass != "" || year < 1.4) return;
        var i, p, z, autumn = clamp((year - 1.4) * 3, 0, 1) * clamp((2.9 - year) * 2.5, 0, 1), winter = clamp((year - 2.3) * 1.6, 0, 1), s;
        for (i = 0; i < 420; i++) {
            p = falling[i];
            s = i < 130;
            if (p[5] > (s ? autumn : winter)) continue;
            z = 11 - (11 - p[2] + t * p[3] * (s ? 1.5 : 1.9)) mod 11;
            matrix_set(matrix_world, matrix_build(p[0] * (s ? 0.55 : 1) + dsin(t * 90 + p[4]) * 0.6 + (11 - z) * 0.25, p[1] * (s ? 0.55 : 1) + dcos(t * 70 + p[4]) * 0.5, demo_ground(p[0], p[1]) + z, s ? t * 200 * p[3] + p[4] : 0, s ? t * 150 + p[4] : 0, p[4], 1, 1, 1));
            vertex_submit(s ? leaf : flake, pr_trianglelist, -1);
        }
        matrix_set(matrix_world, matrix_build_identity());
    };
    static gui = function() {
        var s = grass_statistics(field);
        demo_text(24, 692, string(s.blades) + " blades, " + string(s.flowers) + " flowers, " + string(s.triangles) + " triangles", 16, #f0f4e0);
    };
    static clean = function() { vertex_delete_buffer(tree); vertex_delete_buffer(trees); vertex_delete_buffer(leaf); vertex_delete_buffer(flake); clean_scene(); };
}

/// Balls: grass_walk for each of them.
function PageTouch() : PageMeadow() constructor {
    field = grass_create({ ground: demo_ground, near: 13 });
    sky.to_grass(field);
    field.sun_colour = [2.3, 2.0, 1.5];
    field.blade_height = 0.75; field.recover_seconds = 12; field.flowers = 6; field.flower_height = 0.85; field.flower_size = 0.056; field.flower_patches = 0.3; field.dry = 0.12;
    cam = new DemoOrbit(0, 0, 0.6, 70, 13, 12);
    ball = demo_model(function(b) { demo_patch(b, 24, 16, function(u, v) { var a = u * 360, e = v * 180 - 90; return [dcos(a) * dcos(e), dsin(a) * dcos(e), dsin(e)]; }, function(u, v) { return floor(u * 6) mod 2 == 0 ? #e84830 : #f8f0e0; }); });
    balls = [];
    for (var i = 0; i < 5; i++) array_push(balls, { x: dcos(i * 72) * 5, y: dsin(i * 72) * 5, z: 0, vx: dcos(i * 72 + 110) * 5, vy: dsin(i * 72 + 110) * 5, r: 0.45 + i * 0.13, m: matrix_build_identity() });
    static things = function() {
        for (var i = 0; i < array_length(balls); i++) {
            var b = balls[i];
            matrix_set(matrix_world, matrix_multiply(b.m, matrix_build(b.x, b.y, b.z, 0, 0, 0, b.r, b.r, b.r)));
            vertex_submit(ball, pr_trianglelist, -1);
        }
        matrix_set(matrix_world, matrix_build_identity());
    };
    static step = function(dt) {
        var i, b, k, d, D = global.demo, p, s;
        t += dt;
        cam.step(dt);
        grass_update(field, dt);
        if (D.pressed && !D.over_ui) {
            p = mouse_place();
            // all of them roll to where you press
            if (!is_undefined(p)) for (i = 0; i < 5; i++) { b = balls[i]; d = max(1, point_distance(b.x, b.y, p[0], p[1])); b.vx = (p[0] - b.x) / d * 9; b.vy = (p[1] - b.y) / d * 9; }
        }
        for (i = 0; i < 5; i++) {
            b = balls[i];
            // downhill, back to the middle, and around it
            b.vx += ((demo_ground(b.x - 0.3, b.y) - demo_ground(b.x + 0.3, b.y)) * 12 - b.x * 0.5) * dt;
            b.vy += ((demo_ground(b.x, b.y - 0.3) - demo_ground(b.x, b.y + 0.3)) * 12 - b.y * 0.5) * dt;
            s = sqrt(b.vx * b.vx + b.vy * b.vy);
            if (s > 7) { b.vx *= 1 - dt; b.vy *= 1 - dt; }
            if (s < 3 && s > 0.01) { b.vx *= 1 + dt; b.vy *= 1 + dt; }
            b.x += b.vx * dt; b.y += b.vy * dt; b.z = demo_ground(b.x, b.y) + b.r * 0.95;
            // it rolls around the axis across its way
            k = s * dt / b.r * 180 / pi;
            d = point_direction(0, 0, b.vx, b.vy);
            b.m = matrix_multiply(matrix_multiply(matrix_multiply(b.m, matrix_build(0, 0, 0, 0, 0, -d, 1, 1, 1)), matrix_build(0, 0, 0, 0, -k, 0, 1, 1, 1)), matrix_build(0, 0, 0, 0, 0, d, 1, 1, 1));
            grass_walk(field, b.x, b.y, b.z, b.r * 1.15, 0.9);
        }
    };
    static gui = function() { demo_text(210, 24, "Press on the grass: the balls come. It stands up again in 12 seconds", 17, #f0f4e0); numbers(); };
    static clean = function() { vertex_delete_buffer(ball); vertex_delete_buffer(hills); frame.clean(); sky.clean(); grass_destroy(field); };
}

/// A small mower: grass_cut returns how much it got.
function PageMow() : PageMeadow() constructor {
    field = grass_create({ ground: demo_ground, near: 14, seed: 3 });
    sky.to_grass(field);
    field.sun_colour = [2.3, 2.0, 1.5];
    field.blade_height = 0.7; field.grow_seconds = 45; field.flowers = 2.5; field.flower_height = 0.75;
    cam = new DemoOrbit(0, 0, 0.3, 230, 32, 16);
    mower = demo_model(function(b) {
        demo_loft(b, [[-0.75, 0.42, 0.02, 0.02], [-0.72, 0.42, 0.46, 0.14], [-0.2, 0.46, 0.55, 0.22], [0.35, 0.42, 0.52, 0.18], [0.72, 0.36, 0.36, 0.08], [0.76, 0.36, 0.02, 0.02]], function(v, up, side) { return up > 0.1 ? #e8382c : #303438; }, 0, 24, 20, 0);
        for (var i = -1; i <= 1; i += 2) for (var j = 0; j < 2; j++) {
            var px = j == 0 ? -0.45 : 0.45, r = j == 0 ? 0.30 : 0.20;
            demo_pole(b, px, i * 0.50, r, px, i * 0.68, r, r, r, #202224, 0, 0, 16);
            demo_pole(b, px, i * 0.685, r, px, i * 0.69, r, r * 0.55, 0.01, #d0d4d8, 0, 0, 12);
        }
        demo_ball(b, 0.62, 0.2, 0.44, 0.06, 0.05, #fff4c0, 3, 0, 8);
        demo_ball(b, 0.62, -0.2, 0.44, 0.06, 0.05, #fff4c0, 3, 0, 8);
    });
    mx = -6; my = -6; turn = -45; goal = undefined; bag = 0; clips = []; dice = new DemoDice(3); row = 0;
    demo_button(1040, 660, 220, "Let all grow back", method(self, function() { grass_clear_marks(field); bag = 0; }));
    static things = function() {
        var g = darctan(demo_ground(mx + dcos(turn) * 0.5, my - dsin(turn) * 0.5) - demo_ground(mx - dcos(turn) * 0.5, my + dsin(turn) * 0.5));
        matrix_set(matrix_world, matrix_build(mx, my, demo_ground(mx, my), 0, g, turn, 1, 1, 1));
        vertex_submit(mower, pr_trianglelist, -1);
        matrix_set(matrix_world, matrix_build_identity());
    };
    static step = function(dt) {
        var D = global.demo, p, d;
        t += dt;
        cam.step(dt);
        grass_update(field, dt);
        if (D.pressed && !D.over_ui) goal = mouse_place();
        // rows, by itself, until you press somewhere
        if (is_undefined(goal)) { p = [(row div 2 + row) mod 2 == 0 ? -7 : 7, -7 + (row div 2) * 1.3]; p[0] = ((row + 1) div 2) mod 2 == 0 ? -7 : 7; }
        else p = goal;
        d = point_distance(mx, my, p[0], p[1]);
        if (d < 0.7) { if (is_undefined(goal)) row = (row + 1) mod 22; }
        else {
            turn += clamp(angle_difference(point_direction(mx, my, p[0], p[1]), turn), -260 * dt, 260 * dt);
            mx += dcos(turn) * 6 * dt; my -= dsin(turn) * 6 * dt;
        }
        bag += grass_cut(field, mx + dcos(turn) * 0.2, my - dsin(turn) * 0.2, 0.9, 0.16);
    };
    static gui = function() {
        demo_text(210, 24, "Press where it shall mow. In 45 seconds the grass is back", 17, #f0f4e0);
        demo_text(1256, 60, "In the bag: " + string_format(bag, 1, 1), 24, #fff4c0, fa_right);
        numbers();
    };
    static clean = function() { vertex_delete_buffer(mower); vertex_delete_buffer(hills); frame.clean(); sky.clean(); grass_destroy(field); };
}

/// Where grass stands, and its colours, from two pictures: here they are painted in code, yours can be sprites from any program.
function PageMaps() : PageMeadow() constructor {
    var s = surface_create(256, 256), i, a, r;
    demo_flat_state();
    // density: a labyrinth of round ways
    surface_set_target(s);
    draw_clear(c_white);
    draw_set_colour(c_black);
    for (i = 1; i < 6; i++) { draw_ring(128, 128, i * 20, 7, i * 67); }
    draw_circle(128, 128, 12, false);
    surface_reset_target();
    where = sprite_create_from_surface(s, 0, 0, 256, 256, false, false, 0, 0);
    // colours: grey changes nothing
    surface_set_target(s);
    draw_clear(#808080);
    for (i = 0; i < 6; i++) for (a = 0; a < 360; a += 3) {
        r = i * 20 + 13;
        draw_set_colour(make_colour_hsv((i * 42 + a / 360 * 40) mod 255, 170, 235));
        draw_circle(128 + dcos(a) * r, 128 - dsin(a) * r, 7, false);
    }
    draw_set_colour(c_white);
    surface_reset_target();
    colours = sprite_create_from_surface(s, 0, 0, 256, 256, false, false, 0, 0);
    surface_free(s);
    gpu_pop_state();
    flat = function(px, py) { return demo_ground(px, py) * 0.3; };
    ground_at = flat;
    field = grass_create({ ground: flat, density: grass_map_sprite(where, 0, -16, -16, 16, 16), near: 15, area: [-16, -16, 16, 16], tile: 2.6 });
    sky.to_grass(field);
    field.sun_colour = [2.3, 2.0, 1.5];
    field.dry = 0; field.blade_height = 0.8; field.colour_tip = #90a850; field.colour_soil = #b09468;
    around = grass_create({ ground: flat, density: function(px, py) { return abs(px) < 16 && abs(py) < 16 ? 0 : 1; }, near: 9 });
    sky.to_grass(around);
    around.sun_colour = [2.3, 2.0, 1.5];
    around.blade_height = 0.12; around.dry = 0.1;
    cam = new DemoOrbit(0, 0, 0, 240, 42, 27);
    static draw_ring = function(cx, cy, r, w, open) {
        for (var a = 0; a < 320; a += 2) draw_circle(cx + dcos(a + open) * r, cy - dsin(a + open) * r, w / 2, false);
    };
    static step = function(dt) { t += dt; cam.step(dt); grass_update(field, dt); grass_update(around, dt); };
    static draw = function() {
        field.colours = [sprite_get_texture(colours, 0), -16, -16, 16, 16];
        var e = [cam.ex, cam.ey, cam.ez];
        frame.start(e, [cam.x, cam.y, cam.z], 50);
        sky.draw(e[0], e[1], e[2]);
        frame.models(sky, field, e, t);
        vertex_submit(hills, pr_trianglelist, -1);
        shader_reset();
        grass_draw_ground(around);
        grass_draw(around);
        gpu_set_zfunc(cmpfunc_lessequal);
        grass_draw_ground(field);
        grass_draw(field);
        frame.finish(sky);
    };
    static gui = function() {
        demo_text(210, 24, "Black: a way. Colours: twice the picture", 17, #f0f4e0);
        demo_panel(1080, 60, 1270, 470);
        draw_sprite_stretched(where, 0, 1090, 70, 170, 170);
        draw_sprite_stretched(colours, 0, 1090, 290, 170, 170);
        demo_text(1175, 242, "density", 16, c_white, fa_center);
        demo_text(1175, 266, "colours", 16, c_white, fa_center);
        numbers();
    };
    static clean = function() { sprite_delete(where); sprite_delete(colours); grass_destroy(around); vertex_delete_buffer(hills); frame.clean(); sky.clean(); grass_destroy(field); };
}

/// Flat drawing that nothing else changes, until gpu_pop_state.
function demo_flat_state() {
    gpu_push_state();
    gpu_set_ztestenable(false);
    gpu_set_zwriteenable(false);
    gpu_set_blendenable(true);
    gpu_set_blendmode(bm_normal);
    gpu_set_cullmode(cull_noculling);
}
