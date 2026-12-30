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

/// The field itself: how strong the wind is, how many blades, from spring to autumn.
function PageField() : PageMeadow() constructor {
    field = grass_create({ ground: demo_ground, density: demo_meadow, near: 11, reach: 430 });
    sky.to_grass(field);
    field.sun_colour = [2.3, 2.0, 1.5];
    trees = demo_model(demo_trees);
    field.flowers = 3;
    field.blade_height = 0.65;
    cam = new DemoOrbit(0, 0, 1.2, 250, 9, 13);
    demo_slider(40, 600, 260, "Wind", 0, 2, 0.6, method(self, function(v) { field.wind = v; }));
    demo_slider(340, 600, 260, "How many blades", 0.05, 1, 1, method(self, function(v) { field.amount = v; }));
    demo_slider(640, 600, 260, "From spring to autumn", 0, 1, 0.3, method(self, function(v) { field.dry = v * 1.1; field.flowers = 3.5 * (1 - v); }));
    demo_slider(940, 600, 260, "Height", 0.15, 1.6, 0.65, method(self, function(v) { field.blade_height = v; field.flower_height = v * 1.15; }));
    static things = function() { vertex_submit(trees, pr_trianglelist, -1); };
    static step = function(dt) { t += dt; cam.step(dt); grass_update(field, dt); };
    static clean = function() { vertex_delete_buffer(trees); vertex_delete_buffer(hills); frame.clean(); sky.clean(); grass_destroy(field); };
}

/// Balls: grass_walk for each of them.
function PageTouch() : PageMeadow() constructor {
    field = grass_create({ ground: demo_ground, near: 13 });
    sky.to_grass(field);
    field.sun_colour = [2.3, 2.0, 1.5];
    field.blade_height = 0.75; field.recover_seconds = 12; field.flowers = 2; field.flower_height = 0.85;
    cam = new DemoOrbit(0, 0, 0.6, 215, 24, 15);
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
            b.m = matrix_multiply(matrix_multiply(matrix_multiply(b.m, matrix_build(0, 0, 0, 0, 0, d, 1, 1, 1)), matrix_build(0, 0, 0, 0, k, 0, 1, 1, 1)), matrix_build(0, 0, 0, 0, 0, -d, 1, 1, 1));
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
        matrix_set(matrix_world, matrix_build(mx, my, demo_ground(mx, my), 0, -g, -turn, 1, 1, 1));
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
