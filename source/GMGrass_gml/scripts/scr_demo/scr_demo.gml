// The demo's pages, and what they share: a camera, a sky and a picture with glow and shadows.

#macro DEMO_LINE "Fields as far as you see. Grass that moves in the wind, bends under feet, is cut, and grows back."

function demo_pages() {
    return [
        { name: "fox", title: "The fox", make: function() { return new PageFox(); } },
        { name: "ufo", title: "A saucer draws in the corn", make: function() { return new PageUfo(); } },
        { name: "mill", title: "Ripe corn in the wind", make: function() { return new PageMill(); } },
        { name: "fireflies", title: "Fireflies at night", make: function() { return new PageFireflies(); } },
        { name: "sheep", title: "A hungry flock", make: function() { return new PageSheep(); } },
        { name: "field", title: "The seasons, the wind, and how many blades", make: function() { return new PageField(); } },
        { name: "touch", title: "Things that roll through it", make: function() { return new PageTouch(); } },
        { name: "mow", title: "Cut it, and it grows back", make: function() { return new PageMow(); } },
        { name: "maps", title: "Density and colours from pictures", make: function() { return new PageMaps(); } }
    ];
}

/// Sets a camera and remembers it.
function demo_camera(ex, ey, ez, tx, ty, tz, fov = 50, far = 6000, lean = 0) {
    // Direct3D and OpenGL draw into pictures the other way round
    var up = (os_type == os_windows && os_browser == browser_not_a_browser) ? 1 : -1;
    var d = point_direction(ex, ey, tx, ty);
    matrix_set(matrix_world, matrix_build_identity());
    matrix_set(matrix_view, matrix_build_lookat(ex, ey, ez, tx, ty, tz, dsin(d) * dsin(lean), dcos(d) * dsin(lean), dcos(lean)));
    matrix_set(matrix_projection, matrix_build_projection_perspective_fov(up * fov, up * DEMO_W / DEMO_H, 0.1, far));
}

/// The light of a scene: the sky's shader and the grass use the same numbers.
function DemoSky() constructor {
    sun = [0.5, 0.35, 0.55];
    sun_colour = [1.0, 0.95, 0.85];
    horizon = [0.72, 0.84, 0.93];
    zenith = [0.18, 0.42, 0.78];
    clouds = 0.5;
    dark = 0;
    flash = 0;
    stars = 0;
    moon = 0;                   // 1: the sun is a moon
    season = [0.8, 0.4, 0.1, 0];    // a colour for leaves and hills, and how much of it
    bare = 0;                   // how many leaves are gone
    snow = 0;
    time = 0;
    vertex_format_begin();
    vertex_format_add_position_3d();
    format = vertex_format_end();
    dome = vertex_create_buffer();
    vertex_begin(dome, format);
    static corner = function(a, b) { vertex_position_3d(dome, dcos(a) * dcos(b) * 100, dsin(a) * dcos(b) * 100, dsin(b) * 100); };
    static rows = [-12, -4, 0, 4, 9, 16, 26, 40, 60, 90];
    for (var j = 0; j < array_length(rows) - 1; j++) for (var i = 0; i < 360; i += 10) {
        corner(i, rows[j]); corner(i + 10, rows[j]); corner(i, rows[j + 1]);
        corner(i, rows[j + 1]); corner(i + 10, rows[j]); corner(i + 10, rows[j + 1]);
    }
    vertex_end(dome);
    vertex_freeze(dome);
    static draw = function(ex, ey, ez) {
        gpu_push_state();
        gpu_set_ztestenable(false);
        gpu_set_zwriteenable(false);
        gpu_set_cullmode(cull_noculling);
        gpu_set_blendenable(false);
        matrix_set(matrix_world, matrix_build(ex, ey, ez, 0, 0, 0, 1, 1, 1));
        shader_set(shd_demo_sky);
        var s = shd_demo_sky, k = 1 / sqrt(sun[0] * sun[0] + sun[1] * sun[1] + sun[2] * sun[2]);
        shader_set_uniform_f(shader_get_uniform(s, "u_sun"), sun[0] * k, sun[1] * k, sun[2] * k);
        shader_set_uniform_f(shader_get_uniform(s, "u_sun_colour"), sun_colour[0], sun_colour[1], sun_colour[2]);
        shader_set_uniform_f(shader_get_uniform(s, "u_horizon"), horizon[0], horizon[1], horizon[2]);
        shader_set_uniform_f(shader_get_uniform(s, "u_zenith"), zenith[0], zenith[1], zenith[2]);
        shader_set_uniform_f(shader_get_uniform(s, "u_sky"), time, clouds, dark, flash);
        shader_set_uniform_f(shader_get_uniform(s, "u_night"), stars, moon);
        vertex_submit(dome, pr_trianglelist, -1);
        shader_reset();
        matrix_set(matrix_world, matrix_build_identity());
        gpu_pop_state();
    };
    static to_grass = function(w) {
        w.sun = sun; w.sun_colour = sun_colour; w.sky_horizon = horizon; w.sky_zenith = zenith;
    };
    static clean = function() { vertex_delete_buffer(dome); vertex_format_delete(format); };
}

/// Draws a scene into a picture with the sun's shadows, then onto the screen with glow and rays.
function DemoFrame() constructor {
    view = -1; glow = [-1, -1]; shadow = -1; light = matrix_build_identity(); size = 34; rays = 0.8; glow_from = 0.80; glow_power = 0.5;
    sx = 0; sy = 0; seen = 0;
    static canvas = function(s, w, h) {
        if (surface_exists(s) && (surface_get_width(s) != w || surface_get_height(s) != h)) surface_free(s);
        return surface_exists(s) ? s : surface_create(w, h);
    };
    static up = function() { return (os_type == os_windows && os_browser == browser_not_a_browser) ? -1 : 1; };
    /// depth seen from the sun, around a place; draw_things() draws what throws shadows
    static cast = function(sky, field, tx, ty, tz, draw_things, time, bend = 0) {
        var s = sky.sun, k = 120 / sqrt(s[0] * s[0] + s[1] * s[1] + s[2] * s[2]);
        shadow = canvas(shadow, 2048, 2048);
        gpu_push_state();
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        gpu_set_blendenable(false);
        gpu_set_cullmode(cull_noculling);
        surface_set_target(shadow);
        draw_clear(c_white);
        matrix_set(matrix_world, matrix_build_identity());
        matrix_set(matrix_view, matrix_build_lookat(tx + s[0] * k, ty + s[1] * k, tz + s[2] * k, tx, ty, tz, 0, 0, 1));
        matrix_set(matrix_projection, matrix_build_projection_ortho(size, -up() * size, 1, 240));
        light = matrix_multiply(matrix_get(matrix_view), matrix_get(matrix_projection));
        shader_set(shd_demo_shadow);
        shader_set_uniform_f(shader_get_uniform(shd_demo_shadow, "u_vMove"), time, 1, bend, 0);
        draw_things();
        shader_reset();
        surface_reset_target();
        gpu_pop_state();
        if (field != undefined) grass_set_shadow(field, shadow, light, 0.85, 0.0012);
    };
    /// the shader for the demo's models
    static models = function(sky, field, eye, time, bend = 0, layer = 0) {
        static at = undefined;
        if (is_undefined(at)) {
            at = {};
            var names = ["u_eye", "u_sun", "u_sun_colour", "u_horizon", "u_zenith", "u_haze", "u_shade", "u_vMove", "u_vLight", "u_season", "u_weather"];
            for (var i = 0; i < array_length(names); i++) at[$ names[i]] = shader_get_uniform(shd_demo_model, names[i]);
        }
        var s = sky.sun, k = 1 / sqrt(s[0] * s[0] + s[1] * s[1] + s[2] * s[2]);
        shader_set(shd_demo_model);
        shader_set_uniform_f(at.u_eye, eye[0], eye[1], eye[2]);
        shader_set_uniform_f(at.u_sun, s[0] * k, s[1] * k, s[2] * k);
        shader_set_uniform_f_array(at.u_sun_colour, field.sun_colour);
        shader_set_uniform_f_array(at.u_horizon, sky.horizon);
        shader_set_uniform_f_array(at.u_zenith, sky.zenith);
        shader_set_uniform_f(at.u_haze, field.haze, layer, 0, 0);
        shader_set_uniform_f(at.u_shade, surface_exists(shadow) ? 1 : 0, 1 / 2048, up(), 0);
        shader_set_uniform_f(at.u_vMove, time, field.wind, bend, layer);
        shader_set_uniform_matrix_array(at.u_vLight, light);
        shader_set_uniform_f_array(at.u_season, sky.season);
        shader_set_uniform_f(at.u_weather, sky.bare, sky.snow);
        if (surface_exists(shadow)) texture_set_stage(shader_get_sampler_index(shd_demo_model, "u_shadow_map"), surface_get_texture(shadow));
        gpu_set_cullmode(cull_noculling);
        gpu_set_blendenable(false);
    };
    static start = function(eye, at, fov, lean = 0) {
        view = canvas(view, surface_get_width(application_surface), surface_get_height(application_surface));
        gpu_push_state();
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        surface_set_target(view);
        draw_clear(c_black);
        demo_camera(eye[0], eye[1], eye[2], at[0], at[1], at[2], fov, 6000, lean);
    };
    static finish = function(sky) {
        var w = surface_get_width(view), h = surface_get_height(view), v = matrix_get(matrix_view), p = matrix_get(matrix_projection), s = sky.sun, k = 1 / sqrt(s[0] * s[0] + s[1] * s[1] + s[2] * s[2]), i, S;
        sx = (s[0] * v[0] + s[1] * v[4] + s[2] * v[8]) * k; sy = (s[0] * v[1] + s[1] * v[5] + s[2] * v[9]) * k; seen = (s[0] * v[2] + s[1] * v[6] + s[2] * v[10]) * k;
        if (seen > 0.05) { sx = sx / seen * p[0] * 0.5 + 0.5; sy = sy / seen * p[5] * 0.5 * -up() * -1 + 0.5; }
        surface_reset_target();
        demo_flat();
        gpu_set_ztestenable(false);
        gpu_set_zwriteenable(false);
        gpu_set_blendenable(false);
        gpu_set_cullmode(cull_noculling);
        gpu_set_tex_filter(true);
        gpu_set_tex_repeat(false);
        for (i = 0; i < 2; i++) glow[i] = canvas(glow[i], w div 4, h div 4);
        for (i = 0; i < 2; i++) {
            surface_set_target(glow[i]);
            shader_set(shd_demo_glow);
            shader_set_uniform_f(shader_get_uniform(shd_demo_glow, "u_way"), i == 0 ? 5.2 / w : 0, i == 0 ? 0 : 5.2 / h, i == 0 ? glow_from : 0);
            draw_surface_stretched(i == 0 ? view : glow[0], 0, 0, w div 4, h div 4);
            shader_reset();
            surface_reset_target();
        }
        demo_flat();
        S = shd_demo_post;
        shader_set(S);
        texture_set_stage(shader_get_sampler_index(S, "u_glow"), surface_get_texture(glow[1]));
        shader_set_uniform_f(shader_get_uniform(S, "u_ray"), sx, sy, seen > 0.05 ? min(1, seen * 2) * rays : 0, glow_power);
        shader_set_uniform_f(shader_get_uniform(S, "u_grade"), 1.06, 1.10, 0.62, 0);
        draw_surface_stretched(view, 0, 0, DEMO_W, DEMO_H);
        shader_reset();
        gpu_pop_state();
    };
    static clean = function() {
        var i, m = [view, glow[0], glow[1], shadow];
        for (i = 0; i < 4; i++) if (surface_exists(m[i])) surface_free(m[i]);
    };
}
