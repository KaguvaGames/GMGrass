// Night: a fox runs through the meadow, and the fireflies that slept in the grass rise behind it. Each one lights the blades around it.

function PageFireflies() : PageScene() constructor {
    film_seconds = 11;
    shot_frames = 420;
    sky.sun = [0.30, 0.86, 0.36];
    sky.sun_colour = [0.34, 0.42, 0.60];
    sky.horizon = [0.13, 0.22, 0.34];
    sky.zenith = [0.025, 0.05, 0.14];
    sky.clouds = 0.36;
    sky.stars = 2.2;
    sky.moon = 1;
    frame.rays = 0.25; frame.glow_power = 0.8;
    field = grass_create({ ground: demo_ground, density: demo_meadow, near: 13, reach: 430 });
    with (field) {
        blade_height = 0.62; flowers = 2; flower_height = 0.74; flower_colours = [ #f8f8ff, #f8f8ff, #b0b8ff ]; dry = 0.1; wind = 0.35; haze = 0.0035; recover_seconds = 30;
        colour_root = #10281c; colour_tip = #5c9c4c; glow = 1.4;
    }
    sky.to_grass(field);
    if (film) field.build_each_draw = 4000;
    field.sun_colour = [0.62, 0.80, 1.15];
    fox = new DemoFox();
    trees = demo_model(demo_trees);
    flies = [];
    dice = new DemoDice(77);
    way = 0; goal = undefined; turn = 0; loop = 15;
    for (var i = 0; i < 800; i++) {
        var a = dice.roll(0, 360), r = i < 680 ? loop + dice.roll(-1, 1) * dice.roll(0, 5) : sqrt(dice.roll()) * 30;
        array_push(flies, { hx: dcos(a) * r, hy: -dsin(a) * r, x: 0, y: 0, z: 0, awake: i < 680 ? 0 : 0.5, lazy: i >= 680, up: dice.roll(0.5, 3.4), a: dice.roll(0, 360), b: dice.roll(40, 110), c: dice.roll(0.5, 1.7), glow: 0, ground: demo_ground(dcos(a) * r, -dsin(a) * r) });
    }
    fox.x = loop; fox.y = 0; fox.z = demo_ground(loop, 0);
    if (!film) { distance = 7; high = 12; orbit = 60; }
    static step = function(dt) {
        var i, f, d, D = global.demo, p, q, l = [], k, g;
        t += dt;
        sky.time += dt * 0.5;
        grass_update(field, dt);
        // round and round, or to where you press
        if (!film && D.held && !D.over_ui) { p = mouse_place(); if (!is_undefined(p) && point_distance(p[0], p[1], 0, 0) < 34) goal = p; }
        if (!is_undefined(goal)) {
            if (point_distance(fox.x, fox.y, goal[0], goal[1]) < 1.5) { goal = undefined; way = point_direction(0, 0, fox.x, fox.y); }
        }
        way = point_direction(0, 0, fox.x, fox.y);
        // along the circle, and a little inwards when it is too far out
        q = is_undefined(goal) ? way + 90 + clamp((point_distance(0, 0, fox.x, fox.y) - loop) * 18, -60, 60) : point_direction(fox.x, fox.y, goal[0], goal[1]);
        turn += clamp(angle_difference(q, turn), -200 * dt, 200 * dt);
        if (t < 0.03) turn = 90;
        fox.run = 7.2; fox.turn = turn;
        fox.x += dcos(turn) * fox.run * dt; fox.y -= dsin(turn) * fox.run * dt; fox.z = demo_ground(fox.x, fox.y);
        fox.update(dt);
        grass_walk(field, fox.x, fox.y, fox.z + 0.3, 0.6, 0.9);
        for (i = 0; i < array_length(flies); i++) {
            f = flies[i];
            d = point_distance(f.hx, f.hy, fox.x, fox.y);
            if (d < 3.3 && !f.lazy) f.awake = min(1, f.awake + dt * 5);
            else if (!f.lazy) f.awake = max(0, f.awake - dt / 9);
            k = f.lazy ? 0.5 : power(f.awake, 0.6);
            g = (1 - f.awake) * 9;
            // up, and around in small circles
            f.x = f.hx + dsin(t * f.b + f.a) * 0.9 * k; f.y = f.hy + dcos(t * f.b * 0.8 + f.a) * 0.9 * k;
            f.z = lerp(f.z, f.ground + 0.25 + f.up * k * (f.lazy ? 0.5 : min(1, g * 0.35 + 0.3)) + dsin(t * f.b * 1.3 + f.a) * 0.15, 1 - exp(-dt * 2.2));
            f.glow = f.awake * (0.55 + 0.45 * dsin(t * 130 * f.c + f.a));
            if (f.glow > 0.05) { k = f.glow / (1 + (f.z - f.ground) * 0.5); array_push(l, [f.x, f.y, 1.5, make_colour_rgb(150 * k, 170 * k, 50 * k)]); }
        }
        lamps.on_grass(field, fox.x, fox.y, 30, [96, 100, 112], l);
        shade_at = [fox.x, fox.y, fox.z];
        if (film) {
            k = demo_keys([[0, 5.2, 24, 1.1, 0.6], [3.5, 5.0, -24, 1.0, 0.5], [7, 6.5, 180 - 205, 1.9, -1.0], [11, 9.5, 180 - 222, 3.6, -3.5]], t);
            // beside it, a little ahead, and then behind, where the lights are
            p = turn + lerp(42, 138, demo_smooth(0.5, 8.5, t));
            eye = [fox.x + dcos(p) * k[0], fox.y - dsin(p) * k[0], 0];
            eye[2] = max(fox.z + k[2], demo_ground(eye[0], eye[1]) + 0.75);
            at = [fox.x + dcos(turn) * k[3], fox.y - dsin(turn) * k[3], fox.z + 0.95];
            fov = 50;
        }
        else { target = [fox.x, fox.y, fox.z + 0.8]; look_around(dt, false); orbit += dt * 6; }
    };
    static solids = function(pass) {
        if (pass == "shadow") fox.draw_plain();
        vertex_submit(trees, pr_trianglelist, -1);
    };
    static furry = function() { fox.draw(frame, sky, field, eye); };
    static lights = function() {
        for (var i = 0; i < array_length(flies); i++) {
            var f = flies[i];
            if (f.glow < 0.03) continue;
            lamps.halo(f.x, f.y, f.z, 0.20, #d8ff60, f.glow * 0.45);
            lamps.halo(f.x, f.y, f.z, 0.055, #ffffb0, f.glow);
        }
    };
    static gui = function() {
        demo_text(210, 24, "Press on the meadow: the fox goes there, and wakes the fireflies", 17, #d0e0f4);
        demo_text(24, 692, "Their light on the grass is a small picture that field.colours takes", 16, #d0e0f4);
    };
    static clean = function() { vertex_delete_buffer(trees); fox.clean(); clean_scene(); };
}
