// The checks of the self-test. Each is [title, function].

function test_list() {
    return [
        ["wrong input", test_wrong],
        ["ground and density", test_ground],
        ["pressing", test_press],
        ["cutting", test_cut],
        ["time", test_time],
        ["maps from pictures", test_maps],
        ["what is drawn", test_drawn],
        ["density", test_density],
        ["pushing, cutting and wind in the picture", test_seen],
        ["ground in the picture", test_seen_ground],
        ["far and near", test_far],
        ["flowers and tint", test_flowers],
        ["shadows", test_shadows],
        ["state", test_state],
        ["speed", test_speed]
    ];
}

function test_wrong() {
    var bad = [undefined, "text", NaN, infinity, -5, {}, [], noone], i, f, v, r;
    for (i = 0; i < array_length(bad); i++) {
        v = bad[i];
        f = grass_create(v);
        test_ok(is_struct(f), "grass_create gives a field for settings " + string(i));
        f = grass_create({ ground: v, density: v, near: v, tile: v == -5 ? 4 : v, reach: v, seed: v, area: v });
        test_ok(is_struct(f), "and for wrong settings in it " + string(i));
        grass_destroy(f);
        f = grass_create();
        grass_update(f, v);
        grass_set_wind(f, v, v);
        grass_push(f, v, v, v, v);
        grass_press(f, v, v, v, v, v, v);
        grass_walk(f, v, v, v, is_numeric(v) ? v : 1, v);
        grass_set_shadow(f, v, v, v);
        r = grass_cut(f, v, v, v, v);
        test_ok(is_numeric(r) && !is_nan(r) && r >= 0, "cut " + string(i));
        r = grass_get(f, v, v);
        test_ok(is_struct(r) && !is_nan(r.height), "a place for wrong input " + string(i));
        test_ok(!is_nan(f.wind) && !is_nan(f.time) && !is_nan(f.wind_direction), "the wind stays a number " + string(i));
        grass_destroy(f);
        // functions that get no field at all do nothing
        grass_update(v, 1); grass_destroy(v); grass_set_wind(v, 0, 1); grass_refresh(v); grass_press(v, 0, 0, 1); grass_walk(v, 0, 0, 0, 1); grass_clear_marks(v); grass_set_shadow(v, -1);
        test_ok(grass_draw(v) == false && grass_draw_ground(v) == false && grass_push(v, 0, 0, 0, 1) == false && grass_cut(v, 0, 0, 1) == 0, "no field " + string(i));
        test_ok(grass_get(v, 0, 0).density == 0 && grass_statistics(v).blades == 0, "no field, no grass " + string(i));
        test_ok(is_undefined(grass_map_sprite(v, 0, 0, 0, 1, 1)), "no picture " + string(i));
    }
    f = grass_create();
    grass_destroy(f);
    grass_destroy(f);
    grass_update(f, 1);
    grass_press(f, 0, 0, 1);
    test_ok(grass_draw(f) == false && grass_cut(f, 0, 0, 1) == 0, "a destroyed field");
    f = grass_create({ density: function(px, py) { return "much"; }, ground: function(px, py) { return undefined; } });
    test_ok(grass_get(f, 1, 1).density == 0 && grass_get(f, 1, 1).ground == 0, "functions that return no number");
    grass_destroy(f);
}

function test_ground() {
    var f = grass_create({ ground: function(px, py) { return px * 0.1 + py * 0.2; }, density: function(px, py) { return px < 0 ? 0 : 3; }, area: [-50, -50, 50, 50] }), r;
    r = grass_get(f, 10, 5);
    test_near(r.ground, 2, 0.00001, "the ground's height");
    test_near(r.density, 1, 0, "density is at most 1");
    test_near(r.height, f.blade_height, 0.0001, "as high as asked");
    test_ok(grass_get(f, -1, 0).density == 0 && grass_get(f, -1, 0).height == 0, "no grass where density is 0");
    test_ok(grass_get(f, 51, 0).density == 0 && grass_get(f, 49, 0).density == 1, "none outside of the area");
    grass_destroy(f);
}

function test_press() {
    var f = grass_create(), r, i, a, b, text = "";
    f.recover_seconds = 10;
    test_ok(grass_get(f, 0, 0).pressed == 0, "nothing is pressed at first");
    grass_press(f, 1, 1, 1.5, 1);
    r = grass_get(f, 1.3, 1);
    test_ok(r.pressed > 0.7, "pressed in the middle: " + string(r.pressed));
    test_ok(r.height < f.blade_height * 0.7, "so it is lower");
    test_ok(grass_get(f, 4, 1).pressed == 0, "not beside it");
    // tiles are 4 wide: across their borders there is no step
    grass_press(f, 8, 8, 2, 0.8, 1, 0);
    for (i = 0; i < 9; i++) {
        a = grass_get(f, 7.9999, 6 + i * 0.5).pressed; b = grass_get(f, 8.0001, 6 + i * 0.5).pressed;
        test_near(a, b, 0.001, "no step from tile to tile in x");
        a = grass_get(f, 6 + i * 0.5, 7.9999).pressed; b = grass_get(f, 6 + i * 0.5, 8.0001).pressed;
        test_near(a, b, 0.001, "no step from tile to tile in y");
        text += string_format(grass_get(f, 6 + i * 0.5, 7).pressed, 1, 3) + " ";
    }
    test_sum("pressed", text);
    // negative places
    grass_press(f, -4, -4, 1, 1);
    test_near(grass_get(f, -4.0001, -4.3).pressed, grass_get(f, -3.9999, -4.3).pressed, 0.001, "nor at negative places");
    test_ok(grass_get(f, -4.3, -4.3).pressed > 0.3, "pressed there");
    // it stands up
    a = grass_get(f, 1.3, 1).pressed;
    repeat (120) grass_update(f, 1 / 60);
    b = grass_get(f, 1.3, 1).pressed;
    test_near(b, min(1, a) * exp(-2 * 3 / 10), 0.25, "after 2 of 10 seconds it stands up a little");
    test_ok(b < a, "it does stand up");
    repeat (240) grass_update(f, 0.1);
    test_near(grass_get(f, 1.3, 1).pressed, 0, 0.001, "after 26 seconds it stands");
    test_ok(array_length(f.__marked) == 0 && ds_map_size(f.__marks) == 0, "and the field has forgotten it: " + string(array_length(f.__marked)));
    // walking a long way costs no more and more memory
    for (i = 0; i < 1500; i++) { grass_update(f, 1 / 30); grass_walk(f, i * 0.3, 0, 0, 0.5); }
    test_ok(array_length(f.__marked) < 140, "a long walk is forgotten behind: " + string(array_length(f.__marked)) + " parts");
    grass_clear_marks(f);
    test_ok(grass_get(f, 449, 0).pressed == 0, "cleared");
    // 0: marks stay
    f.recover_seconds = 0;
    grass_press(f, 0, 0, 1, 0.5);
    a = grass_get(f, 0.25, 0.25).pressed;
    repeat (100) grass_update(f, 1);
    test_near(grass_get(f, 0.25, 0.25).pressed, a, 0.0001, "recover_seconds 0: it stays");
    grass_update(f, 0);
    repeat (8) test_ok(grass_push(f, 0, 0, 0, 1), "a push");
    test_ok(!grass_push(f, 0, 0, 0, 1), "but not a ninth");
    grass_update(f, 0);
    test_ok(grass_push(f, 0, 0, 0, 1), "the next step there is room again");
    grass_destroy(f);
}

function test_cut() {
    var f = grass_create({ density: function(px, py) { return px < 20 ? 1 : 0; } }), got, i;
    f.grow_seconds = 20;
    got = grass_cut(f, 0, 0, 3, 0);
    test_near(got, pi * 9, 5, "a circle of 3 gives its area");
    test_near(grass_get(f, 0.3, 0.3).cut, 0, 0.001, "cut to the ground");
    test_near(grass_get(f, 0.3, 0.3).height, 0, 0.001, "nothing stands");
    test_ok(grass_get(f, 5, 0).cut == 1, "not beside it");
    test_near(grass_cut(f, 0, 0, 3, 0), 0, 0.0001, "a second time there is nothing left");
    test_ok(grass_cut(f, 40, 0, 3, 0) == 0, "no grass, nothing to cut");
    repeat (300) grass_update(f, 1 / 30);
    test_near(grass_get(f, 0.3, 0.3).cut, 0.5, 0.06, "half of it is back after half of the time");
    grass_cut(f, 0, 0, 1, 0.8);
    test_near(grass_get(f, 0.3, 0.3).cut, 0.5, 0.06, "a higher cut doesn't make it grow");
    repeat (400) grass_update(f, 1 / 30);
    test_near(grass_get(f, 0.3, 0.3).cut, 1, 0, "all of it is back");
    f.grow_seconds = 0;
    got = 0;
    for (i = 0; i < 40; i++) got += grass_cut(f, i * 0.25 - 5, 6, 1, 0.2);
    test_near(got, (20 - 4 + pi + 3.75) * 0.8, 5, "mowing a row adds up");
    repeat (100) grass_update(f, 1);
    test_near(grass_get(f, 0, 6).cut, 0.2, 0.001, "grow_seconds 0: it stays short");
    grass_destroy(f);
}

function test_time() {
    var a = grass_create(), b = grass_create(), i;
    grass_set_wind(a, 90, 2); grass_set_wind(b, 90, 2);
    grass_press(a, 2, 2, 2); grass_press(b, 2, 2, 2);
    grass_cut(a, 4, 2, 1); grass_cut(b, 4, 2, 1);
    repeat (300) grass_update(a, 1 / 60);
    repeat (150) grass_update(b, 1 / 30);
    test_near(a.time, b.time, 0.0001, "60 and 30 steps a second: time");
    test_near(a.__gust_y, b.__gust_y, 0.0001, "gusts");
    test_ok(a.__gust_y < -1 && abs(a.__gust_x) < 0.001, "direction 90 blows to -y");
    for (i = 0; i < 10; i++) {
        test_near(grass_get(a, i * 0.5, 2).pressed, grass_get(b, i * 0.5, 2).pressed, 0.0001, "pressed");
        test_near(grass_get(a, i * 0.5, 2).cut, grass_get(b, i * 0.5, 2).cut, 0.0001, "cut");
    }
    grass_destroy(a); grass_destroy(b);
}

function test_maps() {
    var s = surface_create(4, 2), m, spr;
    surface_set_target(s);
    draw_clear(c_black);
    demo_flat_state();
    draw_set_colour(c_white);
    // the right half is white
    draw_primitive_begin(pr_trianglestrip);
    draw_vertex(2, 0); draw_vertex(4, 0); draw_vertex(2, 2); draw_vertex(4, 2);
    draw_primitive_end();
    gpu_pop_state();
    surface_reset_target();
    spr = sprite_create_from_surface(s, 0, 0, 4, 2, false, false, 0, 0);
    surface_free(s);
    m = grass_map_sprite(spr, 0, 0, 0, 40, 20, 5, 9);
    test_ok(is_callable(m), "a function");
    test_near(m(5, 5), 5, 0.001, "black is low");
    test_near(m(35, 5), 9, 0.001, "white is high");
    test_near(m(20, 10), 7, 0.001, "between them it is smooth");
    test_near(m(-100, 0), 5, 0.001, "outside: the edge");
    test_near(m(1000, 1000), 9, 0.001, "outside: the other edge");
    test_ok(is_undefined(grass_map_sprite(spr, 0, 0, 0, 0, 20)), "a picture without a size");
    var f = grass_create({ density: grass_map_sprite(spr, 0, 0, 0, 40, 20) });
    test_ok(grass_get(f, 5, 5).density == 0 && grass_get(f, 35, 5).density == 1, "as a density");
    grass_destroy(f);
    sprite_delete(spr);
}

/// A picture of a field: a white screen, the camera looks along +x or down. Returns the pixels as a buffer.
function test_shot(f, ex, ey, ez, tx, ty, tz, w = 160, h = 90, with_ground = false, fov = 50) {
    var s = surface_create(w, h), b = buffer_create(w * h * 4, buffer_fixed, 1);
    gpu_push_state();
    gpu_set_ztestenable(true);
    gpu_set_zwriteenable(true);
    surface_set_target(s);
    draw_clear_alpha(c_white, 1);
    demo_camera(ex, ey, ez, tx, ty, tz, fov, 3000);
    if (with_ground) grass_draw_ground(f);
    test_ok(grass_draw(f), "it draws");
    surface_reset_target();
    gpu_pop_state();
    demo_flat();
    if (test_web()) draw_flush();
    buffer_get_surface(b, s, 0);
    surface_free(s);
    return b;
}

/// How much of a picture isn't white, between two columns and two rows (parts of 1).
function test_cover(b, x1 = 0, y1 = 0, x2 = 1, y2 = 1, w = 160, h = 90) {
    var i, j, n = 0, c = 0, p;
    for (j = floor(y1 * h); j < y2 * h; j++) for (i = floor(x1 * w); i < x2 * w; i++) {
        p = (j * w + i) * 4;
        n++;
        if (buffer_peek(b, p, buffer_u8) + buffer_peek(b, p + 1, buffer_u8) + buffer_peek(b, p + 2, buffer_u8) < 720) c++;
    }
    return c / max(1, n);
}

/// How different two pictures are, 0 to 255.
function test_differ(a, b, n = 160 * 90 * 4) {
    var i, sum = 0;
    for (i = 0; i < n; i++) if ((i & 3) != 3) sum += abs(buffer_peek(a, i, buffer_u8) - buffer_peek(b, i, buffer_u8));
    return sum / (n * 0.75);
}

function test_drawn() {
    var f = grass_create({ near: 10 }), b, s;
    f.haze = 0; f.wind = 0;
    b = test_shot(f, 0, 0, 1.6, 10, 0, 0.6);
    s = grass_statistics(f);
    test_log("in the picture: " + string(s.blades) + " blades, " + string(s.triangles) + " triangles, " + string(s.tiles) + " tiles, of " + string_format(s.full, 1, 0));
    test_ok(s.blades > 10000 && s.blades < 300000, "a number of blades that makes sense");
    test_ok(s.tiles > 10 && s.tiles < 400, "a number of tiles that makes sense");
    test_near(test_cover(b, 0, 0.7, 1, 1), 1, 0.12, "grass fills the lower part");
    test_near(test_cover(b, 0, 0, 1, 0.2), 0, 0.0001, "and nothing the sky");
    buffer_delete(b);
    // as high as it says: seen from the side, 6 away, nothing is higher than the highest blade can be
    f.blade_height = 1; f.wild = 0; f.lean = 0;
    b = test_shot(f, 0, 0, 1, 10, 0, 1);
    test_near(test_cover(b, 0, 0, 1, 0.46), 0, 0.001, "blades of 1 don't reach over the eye at 1");
    test_ok(test_cover(b, 0, 0.55, 1, 1) > 0.9, "but nearly to it");
    buffer_delete(b);
    // looking away from the area
    grass_destroy(f);
    f = grass_create({ area: [-30, -30, -10, 30] });
    b = test_shot(f, 0, 0, 2, 10, 0, 1);
    test_near(test_cover(b), 0, 0, "nothing outside of the area");
    test_ok(grass_statistics(f).blades < 3000, "and nothing is sent for it");
    buffer_delete(b);
    b = test_shot(f, 0, 0, 2, -10, 0, 1);
    test_ok(test_cover(b, 0, 0.3, 1, 1) > 0.1, "it is behind");
    buffer_delete(b);
    grass_destroy(f);
}

function test_density() {
    var f, b, i, last = 0, c;
    for (i = 1; i <= 4; i++) {
        f = grass_create({ density: method({ d: i / 4 }, function(px, py) { return d; }) });
        f.wind = 0; f.haze = 0;
        b = test_shot(f, 0, 0, 7, 0.1, 0, 0);
        c = test_cover(b);
        test_ok(c > last + 0.03, "more density, more grass: " + string(c));
        last = c;
        buffer_delete(b);
        grass_destroy(f);
    }
    // half of the picture has none
    f = grass_create({ density: function(px, py) { return py < 0 ? 0 : 1; } });
    f.wind = 0; f.haze = 0;
    b = test_shot(f, -6, 0, 5, 0, 0, 0);
    // looking along +x with z up, +y is on the left or right: one side is empty
    var left = test_cover(b, 0, 0.3, 0.38, 1), right = test_cover(b, 0.62, 0.3, 1, 1);
    test_ok(min(left, right) < 0.03 && max(left, right) > 0.45, "a border: " + string(left) + " and " + string(right));
    buffer_delete(b);
    c = grass_statistics(f).blades;
    f.amount = 0.25;
    b = test_shot(f, -6, 0, 5, 0, 0, 0);
    test_near(grass_statistics(f).blades / c, 0.25, 0.05, "amount 0.25 is a quarter");
    buffer_delete(b);
    f.amount = 0;
    b = test_shot(f, -6, 0, 5, 0, 0, 0);
    test_near(test_cover(b), 0, 0, "amount 0 is nothing");
    buffer_delete(b);
    // the density function changed
    f.amount = 1;
    f.density = function(px, py) { return 0; };
    grass_refresh(f);
    b = test_shot(f, -6, 0, 5, 0, 0, 0);
    test_near(test_cover(b), 0, 0, "grass_refresh asks again");
    buffer_delete(b);
    grass_destroy(f);
}

function test_seen() {
    var f = grass_create(), a, b, c;
    f.haze = 0; f.wind = 0; f.recover_seconds = 0; f.grow_seconds = 0;
    a = test_shot(f, -4, 0, 3, 0, 0, 0);
    b = test_shot(f, -4, 0, 3, 0, 0, 0);
    test_near(test_differ(a, b), 0, 0, "the same picture twice");
    buffer_delete(b);
    // without wind time changes nothing
    grass_update(f, 5);
    b = test_shot(f, -4, 0, 3, 0, 0, 0);
    test_near(test_differ(a, b), 0, 0.001, "no wind, no movement");
    buffer_delete(b);
    grass_push(f, 0, 0, 0.3, 1.2);
    b = test_shot(f, -4, 0, 3, 0, 0, 0);
    c = test_differ(a, b);
    test_ok(c > 1.5, "something in the grass bends it: " + string(c));
    buffer_delete(b);
    grass_update(f, 0.1);
    b = test_shot(f, -4, 0, 3, 0, 0, 0);
    test_near(test_differ(a, b), 0, 0.001, "gone, all as before");
    buffer_delete(b);
    grass_push(f, 0, 0, 30, 1.2);
    b = test_shot(f, -4, 0, 3, 0, 0, 0);
    test_near(test_differ(a, b), 0, 0.001, "something high above doesn't");
    buffer_delete(b);
    grass_update(f, 0.1);
    grass_press(f, 0, 0, 1.5, 1);
    b = test_shot(f, -4, 0, 3, 0, 0, 0);
    c = test_differ(a, b);
    test_ok(c > 1.5, "pressed grass is seen: " + string(c));
    buffer_delete(b);
    grass_clear_marks(f);
    grass_cut(f, 0, 0, 1.5, 0);
    b = test_shot(f, 0, 0, 4, 0.1, 0, 0);
    test_near(test_cover(b, 0.4, 0.4, 0.6, 0.6), 0, 0.02, "cut to nothing is empty");
    buffer_delete(b);
    grass_clear_marks(f);
    b = test_shot(f, -4, 0, 3, 0, 0, 0);
    test_near(test_differ(a, b), 0, 0.001, "marks cleared, all as at first");
    buffer_delete(b);
    // wind
    grass_set_wind(f, 0, 1.5);
    b = test_shot(f, -4, 0, 3, 0, 0, 0);
    test_ok(test_differ(a, b) > 1.5, "wind bends it");
    grass_update(f, 0.4);
    c = test_shot(f, -4, 0, 3, 0, 0, 0);
    test_ok(test_differ(c, b) > 0.7, "and moves it");
    buffer_delete(a); buffer_delete(b); buffer_delete(c);
    grass_destroy(f);
}

function test_seen_ground() {
    var f = grass_create({ ground: function(px, py) { return sin(px * 0.1) * 3 + py * 0.1; } }), b;
    f.amount = 0; f.haze = 0;
    b = test_shot(f, 0, 0, 20, 0.1, 0, 0, 160, 90, true);
    test_near(test_cover(b), 1, 0, "the ground has no holes from above");
    buffer_delete(b);
    b = test_shot(f, 0, 0, 4, 60, 0, -10, 160, 90, true);
    test_near(test_cover(b, 0, 0.5, 1, 1), 1, os_type == os_ios ? 0.004 : 0.0005, "nor between near and far parts");     // the iOS simulator leaves out a triangle at the edge of the picture
    buffer_delete(b);
    // the same height as asked: a plate just above the ground hides it, one just below doesn't
    var s = surface_create(64, 64), px, i, up = 0, down = 0, z, c;
    gpu_push_state();
    gpu_set_ztestenable(true); gpu_set_zwriteenable(true); gpu_set_cullmode(cull_noculling);
    for (i = 0; i < 12; i++) {
        px = i * 2; z = f.ground(px, 0);
        surface_set_target(s);
        draw_clear(c_white);
        demo_camera(px - 0.01, 0, z + 5, px, 0, z, 6, 100);
        grass_draw_ground(f);
        shader_set(shd_test_plain);
        static plate = function(px, py, pz, colour) {
            draw_primitive_begin(pr_trianglestrip);
            matrix_set(matrix_world, matrix_build(px, py, pz, 0, 0, 0, 1, 1, 1));
            draw_vertex_colour(-0.1, -0.1, colour, 1); draw_vertex_colour(0.1, -0.1, colour, 1); draw_vertex_colour(-0.1, 0.1, colour, 1); draw_vertex_colour(0.1, 0.1, colour, 1);
            draw_primitive_end();
            matrix_set(matrix_world, matrix_build_identity());
        };
        plate(px, 0, z + ((i & 1) == 0 ? 0.03 : -0.03), #ff00ff);
        shader_reset();
        surface_reset_target();
        c = surface_getpixel(s, 32, 32);
        if ((i & 1) == 0) up += colour_get_red(c) > 200 && colour_get_green(c) < 60 ? 1 : 0;
        else down += colour_get_red(c) > 200 && colour_get_green(c) < 60 ? 0 : 1;
    }
    gpu_pop_state();
    demo_flat();
    surface_free(s);
    test_near(up, 6, 0, "3 cm over the ground is seen");
    test_near(down, 6, 0, "3 cm under it isn't");
    grass_destroy(f);
}

function test_far() {
    // the picture hardly changes when a part goes from one size to the next
    var f = grass_create({ near: 6, reach: 200 }), a, b, c, i, most = 0, usual = 0, d, px;
    f.haze = 0; f.wind = 0;
    a = test_shot(f, 0, 0, 3, 40, 0, 0, 160, 90, true);
    for (i = 1; i <= 12; i++) {
        b = test_shot(f, i * 0.02, 0, 3, 40 + i * 0.02, 0, 0, 160, 90, true);
        d = test_differ(a, b);
        most = max(most, d); usual += d / 12;
        buffer_delete(a);
        a = b;
    }
    test_ok(most < usual * 2.2 + 0.5, "steps of 2 cm: no jump: at most " + string(most) + ", usually " + string(usual));
    buffer_delete(a);
    // far from the world's middle, and on negative places, it is as well
    c = test_shot(f, 0, 0, 2, 10, 0, 0);
    px = test_cover(c, 0, 0.5, 1, 1);
    buffer_delete(c);
    c = test_shot(f, -48000, 64000, 2, -47990, 64000, 0);
    test_near(test_cover(c, 0, 0.5, 1, 1), px, 0.06, "48 km away it looks the same");
    buffer_delete(c);
    // new parts come over some pictures, all in the first one
    test_ok(grass_statistics(f).tiles > 5, "there are parts");
    f.reach = 20;
    c = test_shot(f, 0, 0, 2, 10, 0, 0);
    test_ok(grass_statistics(f).tiles < 60, "a short reach has few parts");
    buffer_delete(c);
    // straight down, and from below: no error
    c = test_shot(f, 0, 0, 5, 0.001, 0, -5);
    buffer_delete(c);
    c = test_shot(f, 0, 0, -5, 1, 0, 5);
    buffer_delete(c);
    grass_destroy(f);
}

function test_flowers() {
    var f = grass_create(), a, b, i, red = 0, p;
    f.haze = 0; f.wind = 0; f.amount = 0.3; f.flower_patches = 0; f.flower_size = 0.12; f.flower_colours = [c_red];
    a = test_shot(f, 0, 0, 5, 1, 0, 0);
    test_ok(grass_statistics(f).flowers == 0, "no flowers at first");
    f.flowers = 8;
    b = test_shot(f, 0, 0, 5, 1, 0, 0);
    test_ok(grass_statistics(f).flowers > 100, "flowers: " + string(grass_statistics(f).flowers));
    for (i = 0; i < 160 * 90; i++) if (buffer_peek(b, i * 4, buffer_u8) > buffer_peek(b, i * 4 + 1, buffer_u8) + 60) red++;
    test_ok(red > 150, "they are red: " + string(red) + " pixels");
    buffer_delete(b);
    f.flower_colours = [];
    b = test_shot(f, 0, 0, 5, 1, 0, 0);
    buffer_delete(b);
    f.flowers = 0;
    // a tint: twice blue
    var s = surface_create(8, 8), blue = 0, was = 0;
    surface_set_target(s);
    draw_clear(#0000ff);
    surface_reset_target();
    f.colours = [surface_get_texture(s), -50, -50, 50, 50];
    b = test_shot(f, 0, 0, 5, 1, 0, 0);
    for (i = 0; i < 160 * 90; i++) {
        p = i * 4;
        if (test_differ_pixel(b, p) < 720) { blue += buffer_peek(b, p, buffer_u8) + buffer_peek(b, p + 1, buffer_u8) < 60 ? 1 : 0; was++; }
    }
    test_ok(was > 1000 && blue / was > 0.9, "a blue picture leaves only blue: " + string(blue / max(1, was)));
    buffer_delete(a); buffer_delete(b);
    surface_free(s);
    grass_destroy(f);
}

function test_differ_pixel(b, p) { return buffer_peek(b, p, buffer_u8) + buffer_peek(b, p + 1, buffer_u8) + buffer_peek(b, p + 2, buffer_u8); }

function test_shadows() {
    var f = grass_create(), sky = new DemoSky(), frame = new DemoFrame(), a, b, i, lit = 0, dark = 0;
    static box = undefined;
    if (is_undefined(box)) box = demo_model(function(b) { demo_box(b, -1, -1, 3, 1, 1, 3.4, c_white); });
    f.haze = 0; f.wind = 0; f.sun = [0, 0.001, 1]; f.blade_height = 0.3;
    sky.sun = [0, 0.001, 1];
    a = test_shot(f, 0, 0, 8, 0.1, 0, 0, 160, 90, true);
    frame.cast(sky, f, 0, 0, 0, function() { static box2 = undefined; if (is_undefined(box2)) box2 = demo_model(function(b) { demo_box(b, -1, -1, 3, 1, 1, 3.4, c_white); }); vertex_submit(box2, pr_trianglelist, -1); }, 0);
    demo_flat();
    b = test_shot(f, 0, 0, 8, 0.1, 0, 0, 160, 90, true);
    // the box isn't drawn itself: only its shadow is in the middle
    var j, p, da = 0, db = 0, ea = 0, eb = 0;
    for (j = 40; j < 50; j++) for (i = 75; i < 85; i++) { p = (j * 160 + i) * 4; da += test_differ_pixel(a, p); db += test_differ_pixel(b, p); }
    for (j = 40; j < 50; j++) for (i = 5; i < 15; i++) { p = (j * 160 + i) * 4; ea += test_differ_pixel(a, p); eb += test_differ_pixel(b, p); }
    test_ok(db < da * 0.8, "in the shadow it is darker: " + string(db / da));
    test_near(eb / ea, 1, 0.03, "beside it is not");
    buffer_delete(b);
    grass_set_shadow(f, undefined);
    b = test_shot(f, 0, 0, 8, 0.1, 0, 0, 160, 90, true);
    test_near(test_differ(a, b), 0, 0.001, "no shadows again");
    buffer_delete(a); buffer_delete(b);
    frame.clean(); sky.clean(); grass_destroy(f);
}

function test_state() {
    var f = grass_create({ reach: 40 }), s = surface_create(64, 64), v, p, w;
    gpu_push_state();
    gpu_set_cullmode(cull_clockwise);
    gpu_set_blendenable(true);
    gpu_set_ztestenable(true);
    gpu_set_tex_repeat(true);
    surface_set_target(s);
    demo_camera(0, 0, 2, 5, 0, 0);
    w = matrix_build(1, 2, 3, 4, 5, 6, 1, 1, 1);
    matrix_set(matrix_world, w);
    v = matrix_get(matrix_view); p = matrix_get(matrix_projection);
    shader_set(shd_test_plain);
    grass_draw_ground(f);
    grass_draw(f);
    test_ok(shader_current() == shd_test_plain, "the shader is as before");
    shader_reset();
    test_ok(gpu_get_cullmode() == cull_clockwise && gpu_get_blendenable() && gpu_get_ztestenable() && gpu_get_tex_repeat(), "the state is as before");
    var a = matrix_get(matrix_view), b = matrix_get(matrix_projection), c = matrix_get(matrix_world), i, d = 0;
    for (i = 0; i < 16; i++) d += abs(a[i] - v[i]) + abs(b[i] - p[i]) + abs(c[i] - w[i]);
    test_near(d, 0, 0.0001, "the matrices are as before");
    surface_reset_target();
    gpu_pop_state();
    demo_flat();
    surface_free(s);
    // without a field anywhere near
    grass_destroy(f);
}

/// Time for what is drawn with the graphics card's work in it: a pixel is read back at the end.
function test_speed() {
    var f, i, k, t, n = 10, s, w = 1280, h = 720, c, sets = [["near 10", 10, 1, 0], ["near 10, 4 flowers", 10, 1, 4], ["near 6", 6, 1, 0], ["near 6, amount 0.5", 6, 0.5, 0]];
    f = grass_create({ ground: demo_ground });
    t = get_timer();
    repeat (2000) grass_get(f, 3, 4);
    test_log("speed: grass_get " + string_format((get_timer() - t) / 2000, 1, 1) + " us each");
    t = get_timer();
    for (i = 0; i < 500; i++) { grass_update(f, 1 / 60); grass_walk(f, i * 0.1, 0, 0, 0.5); }
    test_log("speed: grass_update and one grass_walk " + string_format((get_timer() - t) / 500, 1, 1) + " us each step");
    grass_destroy(f);
    s = surface_create(w, h);
    gpu_push_state();
    gpu_set_ztestenable(true);
    gpu_set_zwriteenable(true);
    for (k = 0; k < 4; k++) {
        f = grass_create({ ground: demo_ground, near: sets[k][1] });
        f.amount = sets[k][2]; f.flowers = sets[k][3];
        for (i = -3; i < n; i++) {
            if (i == -1) { surface_getpixel(s, 1, 1); t = get_timer(); }
            // without a graphics card one picture is enough
            if (i == 0) { surface_getpixel(s, 1, 1); n = get_timer() - t > 200000 ? 1 : 10; t = get_timer(); }
            grass_update(f, 1 / 60);
            surface_set_target(s);
            draw_clear(c_white);
            demo_camera(0, 0, 2.2, 10, 1, 0.8, 50, 3000);
            grass_draw_ground(f);
            grass_draw(f);
            surface_reset_target();
        }
        surface_getpixel(s, 1, 1);
        t = (get_timer() - t) / n / 1000;
        c = grass_statistics(f);
        test_log("speed: " + sets[k][0] + " at 1280 x 720: " + string_format(t, 1, 2) + " ms, " + string(c.blades) + " blades, " + string(c.flowers) + " flowers, " + string(c.triangles) + " triangles, " + string(c.tiles) + " parts, of " + string_format(c.full / 1000000, 1, 1) + " million blades");
        grass_destroy(f);
    }
    gpu_pop_state();
    demo_flat();
    surface_free(s);
    // the usual way: a vertex buffer filled again so that blades move
    vertex_format_begin(); vertex_format_add_position_3d(); vertex_format_add_colour();
    var format = vertex_format_end(), b = vertex_create_buffer();
    t = get_timer();
    vertex_begin(b, format);
    for (i = 0; i < 2000; i++) {
        c = dsin(i * 7 + 30) * 0.2;
        vertex_position_3d(b, i, 0, 0); vertex_colour(b, c_green, 1);
        vertex_position_3d(b, i + 0.02, 0, 0); vertex_colour(b, c_green, 1);
        vertex_position_3d(b, i + c, 0, 0.6); vertex_colour(b, c_lime, 1);
    }
    vertex_end(b);
    test_log("speed: plain GML, 2000 blades of one triangle filled again: " + string_format((get_timer() - t) / 1000, 1, 2) + " ms");
    vertex_delete_buffer(b);
    vertex_format_delete(format);
    test_ok(true, "measured");
}
