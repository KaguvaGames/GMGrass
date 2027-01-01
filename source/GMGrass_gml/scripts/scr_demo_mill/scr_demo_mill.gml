// Ripe corn and poppies in a strong wind, and a windmill that turns with it.

function PageMill() : PageScene() constructor {
    film_seconds = 11;
    shot_frames = 300;
    sky.sun = [-0.62, 0.52, 0.36];
    sky.sun_colour = [1.30, 1.08, 0.78];
    sky.horizon = [0.80, 0.87, 0.94];
    sky.zenith = [0.13, 0.38, 0.78];
    sky.clouds = 0.52;
    frame.rays = 0.45; frame.size = 70;
    field = grass_create({ ground: demo_ground, near: 15, reach: 430 });
    with (field) {
        blade_height = 0.92; blade_width = 0.021; dry = 1.45; colour_root = #4c3c14; colour_tip = #c8a83c; colour_dry = #e4b850; lean = 0.3; wild = 0.35; glow = 1.1;
        flowers = 9; flower_height = 1.0; flower_size = 0.068; flower_patches = 0.52; flower_patch_size = 7; flower_colours = [ #e8280c, #f03414, #4c6cf0 ]; haze = 0.0012;
        wind = 1.7; wind_speed = 11; gust_size = 15; wind_direction = 335;
    }
    sky.to_grass(field);
    if (film) field.build_each_draw = 4000;
    field.sun_colour = [2.3, 1.85, 1.25];
    tower = demo_model(demo_mill_tower);
    sails = demo_model(demo_mill_sails);
    trees = demo_model(demo_trees);
    bird = [demo_model(function(b) { demo_bird(b, 0); }), demo_model(function(b) { demo_bird(b, -1); }), demo_model(function(b) { demo_bird(b, 1); })];
    mx = 22; my = -4; mz = demo_ground(22, -4); turned = 20;
    if (!film) {
        target = [12, -2, 2]; distance = 26; orbit = 190; high = 8;
        demo_slider(40, 640, 260, "Wind", 0, 2, 1.7, method(self, function(v) { field.wind = v; }));
        demo_slider(340, 640, 260, "Where it blows to", 0, 360, 335, method(self, function(v) { field.wind_direction = v; }));
        demo_slider(640, 640, 260, "How long the gusts are", 5, 40, 15, method(self, function(v) { field.gust_size = v; }));
    }
    static step = function(dt) {
        t += dt;
        sky.time += dt * 3;
        grass_update(field, dt);
        turned += dt * 58 * field.wind / 1.7;
        shade_at = [mx - 8, my, mz];
        if (film) {
            var k = demo_keys([[0, -24, -12, 0.7, 14, -3, 3.8, 60], [3.5, -5, -9, 0.8, 21, -4, 5.0, 60], [7, 4, -11, 1.3, 22, -3, 6.6, 60], [11, 9, -19, 3.4, 22, -3, 6.2, 58]], t);
            eye = [k[0], k[1], k[2] + demo_ground(k[0], k[1]) + 0.55];
            at = [k[3], k[4], k[5] + mz]; fov = k[6];
        }
        else look_around(dt);
    };
    static solids = function(pass) {
        var top = matrix_build(mx, my, mz + 9.6, 0, 0, 24, 1, 1, 1), i, m, f, a;
        matrix_set(matrix_world, matrix_build(mx, my, mz, 0, 0, 24, 1, 1, 1));
        vertex_submit(tower, pr_trianglelist, -1);
        matrix_set(matrix_world, matrix_multiply(matrix_build(-2.45, 0, 0, turned, 0, 0, 1, 1, 1), top));
        vertex_submit(sails, pr_trianglelist, -1);
        if (pass == "") for (i = 0; i < 16; i++) {
            // swallows with the wind
            a = t * 9 + i * 3.1;
            m = matrix_build(-26 + (i * 7.3) mod 24 + t * 5.0, 14 - (i * 5.1) mod 22 - t * 1.6, 4.6 + (i * 1.7) mod 4 + dsin(t * 90 + i * 50) * 0.5, 0, dsin(t * 90 + i * 50) * 10, 14, 1.7, 1.7, 1.7);
            f = dsin(t * 1300 + i * 77) * 42 + 8;
            matrix_set(matrix_world, m); vertex_submit(bird[0], pr_trianglelist, -1);
            matrix_set(matrix_world, matrix_multiply(matrix_build(0, 0, 0, -f, 0, 0, 1, 1, 1), m)); vertex_submit(bird[1], pr_trianglelist, -1);
            matrix_set(matrix_world, matrix_multiply(matrix_build(0, 0, 0, f, 0, 0, 1, 1, 1), m)); vertex_submit(bird[2], pr_trianglelist, -1);
        }
        matrix_set(matrix_world, matrix_build_identity());
        vertex_submit(trees, pr_trianglelist, -1);
    };
    static gui = function() {
        var s = grass_statistics(field);
        demo_text(210, 24, "Drag to look around, wheel to come closer", 17, #fff4d8);
        demo_text(24, 692, string(s.blades) + " blades, " + string(s.flowers) + " flowers", 16, #fff4d8);
    };
    static clean = function() { var i, m = [tower, sails, trees, bird[0], bird[1], bird[2]]; for (i = 0; i < 6; i++) vertex_delete_buffer(m[i]); clean_scene(); };
}

/// The mill looks to -x.
function demo_mill_tower(b) {
    var i, a, k;
    // a stone foot, a white tower with eight sides, a gallery, a wooden cap
    demo_patch(b, 8, 1, function(u, v) { var a = u * 360 + 22.5, r = 3.3 - v * 0.1; return [dcos(a) * r, dsin(a) * r, v * 1.5 - 0.5]; }, #8c8074, 7);
    demo_patch(b, 48, 12, function(u, v) { var a = u * 360, e = ((a + 22.5) mod 45) - 22.5, r = lerp(3.0, 1.95, power(v, 0.85)) * lerp(1, dcos(22.5) / dcos(e), 0.8); return [dcos(a) * r, dsin(a) * r, 1 + v * 7.7]; }, function(u, v) { return merge_colour(#fbf6ea, #d8ccb8, demo_noise(u * 24, v * 9) * 0.5); }, 0);
    demo_patch(b, 24, 1, function(u, v) { return [dcos(u * 360) * (2.6 + v * 1.2), dsin(u * 360) * (2.6 + v * 1.2), 3.3]; }, #7c5838, 7);
    for (i = 0; i < 16; i++) {
        a = i * 22.5; k = a + 22.5;
        demo_pole(b, dcos(a) * 3.7, dsin(a) * 3.7, 3.3, dcos(a) * 3.7, dsin(a) * 3.7, 4.2, 0.045, 0.045, #f0e8d8, 0, 0, 5);
        demo_pole(b, dcos(a) * 3.7, dsin(a) * 3.7, 4.2, dcos(k) * 3.7, dsin(k) * 3.7, 4.2, 0.045, 0.045, #f0e8d8, 0, 0, 5);
        demo_pole(b, dcos(a) * 2.7, dsin(a) * 2.7, 2.1, dcos(a) * 3.6, dsin(a) * 3.6, 3.28, 0.06, 0.06, #7c5838, 7, 0, 5);
    }
    // windows and a door, to the front and the sides
    for (i = 0; i < 4; i++) {
        a = 180 + (i mod 2 == 0 ? 35 : -35);
        k = i < 2 ? 5.4 : 7.2;
        var r = lerp(3.0, 1.95, (k - 1) / 7.7) + 0.02, c = dcos(a), s = dsin(a);
        demo_patch(b, 1, 1, method({ c: c, s: s, r: r, z: k }, function(u, v) { return [c * (r + 0.06 - v * 0.12) - s * (u - 0.5) * 0.85, s * (r + 0.06 - v * 0.12) + c * (u - 0.5) * 0.85, z + (v - 0.5) * 1.15]; }), #3c6c54, 0);
        demo_patch(b, 1, 1, method({ c: c, s: s, r: r, z: k }, function(u, v) { return [c * (r + 0.10 - v * 0.10) - s * (u - 0.5) * 0.6, s * (r + 0.10 - v * 0.10) + c * (u - 0.5) * 0.6, z + (v - 0.5) * 0.9]; }), #283848, 9, 1);
    }
    demo_patch(b, 1, 1, function(u, v) { return [-3.12 + v * 0.2, (u - 0.5) * 1.3, 0.9 + v * 2.1]; }, #3c6c54, 7);
    demo_patch(b, 32, 12, function(u, v) { var a = u * 360, e = v * 90, k = power(dcos(e), 0.8); return [dcos(a) * 2.35 * k, dsin(a) * 2.15 * k, 8.6 + dsin(e) * 2.0]; }, function(u, v) { return (floor(v * 12) & 1) == 0 ? #6c4428 : #5c3820; }, 7);
    demo_pole(b, -1.4, 0, 9.6, -2.6, 0, 9.6, 0.22, 0.17, #4c3424, 7, 0, 10);
}

/// Four sails in the plane x = 0: a spar, a lattice and white cloth.
function demo_mill_sails(b) {
    for (var i = 0; i < 4; i++) {
        var c = dcos(i * 90), s = dsin(i * 90), k, r;
        demo_pole(b, 0, 0, 0, 0, c * 7.6, s * 7.6, 0.11, 0.06, #5c4028, 7, 0, 7);
        for (k = 0; k < 13; k++) { r = 1.5 + k * 0.5; demo_pole(b, 0.02, c * r + s * 0.35, s * r - c * 0.35, -0.16, c * r - s * 1.5, s * r + c * 1.5, 0.025, 0.025, #6c5034, 0, 0, 4); }
        demo_pole(b, -0.16, c * 1.5 - s * 1.5, s * 1.5 + c * 1.5, -0.16, c * 7.5 - s * 1.5, s * 7.5 + c * 1.5, 0.03, 0.03, #6c5034, 0, 0, 4);
        demo_patch(b, 12, 4, method({ c: c, s: s }, function(u, v) { var r = 1.5 + u * 6.0, w = 0.05 + v * 1.4, d = -0.05 - v * 0.14 + sin(v * pi) * 0.10; return [d, c * r - s * w, s * r + c * w]; }), function(u, v) { return (floor(u * 12) & 1) == 0 ? #fcf4e4 : #f0e4cc; }, 0);
    }
    demo_ball(b, -0.1, 0, 0, 0.30, 0.30, #b83020, 0, 0, 12);
}
