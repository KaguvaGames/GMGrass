// What the scenes share: a camera's way, beams and halos, light on the grass at night, and a page that draws all of it.

/// A camera's way through keys: [time, number, number...]. Smooth, without stops.
function demo_keys(keys, time) {
    var k = 0, n = array_length(keys), r = [], i, a, b, c, d, s, m1, m2;
    while (k < n - 2 && keys[k + 1][0] <= time) k++;
    a = keys[max(0, k - 1)]; b = keys[k]; c = keys[k + 1]; d = keys[min(n - 1, k + 2)];
    s = clamp((time - b[0]) / (c[0] - b[0]), 0, 1);
    for (i = 1; i < array_length(b); i++) {
        m1 = (c[i] - a[i]) / max(0.01, c[0] - a[0]) * (c[0] - b[0]);
        m2 = (d[i] - b[i]) / max(0.01, d[0] - b[0]) * (c[0] - b[0]);
        r[i - 1] = (2 * s * s * s - 3 * s * s + 1) * b[i] + (s * s * s - 2 * s * s + s) * m1 + (3 * s * s - 2 * s * s * s) * c[i] + (s * s * s - s * s) * m2;
    }
    return r;
}

function demo_smooth(a, b, v) { v = clamp((v - a) / (b - a), 0, 1); return v * v * (3 - 2 * v); }

/// Light in the air, and a small picture that lights the grass: GMGrass takes it as the field's colours.
function DemoLights() constructor {
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_colour();
    vertex_format_add_texcoord();
    format = vertex_format_end();
    made = vertex_create_buffer();
    map = -1; v = undefined; many = 0;
    static corner = [[-1, -1], [1, -1], [-1, 1], [-1, 1], [1, -1], [1, 1]];
    static start = function() { v = matrix_get(matrix_view); many = 0; vertex_begin(made, format); };
    /// a round glow
    static halo = function(hx, hy, hz, size, colour, strength) {
        for (var k = 0; k < 6; k++) {
            var q = corner[k];
            vertex_position_3d(made, hx + (v[0] * q[0] + v[1] * q[1]) * size, hy + (v[4] * q[0] + v[5] * q[1]) * size, hz + (v[8] * q[0] + v[9] * q[1]) * size);
            vertex_colour(made, colour, clamp(strength, 0, 1));
            vertex_texcoord(made, q[0], q[1]);
        }
        many++;
    };
    /// a beam from a to b: [x, y, z, half width, strength]
    static beam = function(a, b, colour) {
        var ex = -(v[12] * v[0] + v[13] * v[1] + v[14] * v[2]), ey = -(v[12] * v[4] + v[13] * v[5] + v[14] * v[6]), ez = -(v[12] * v[8] + v[13] * v[9] + v[14] * v[10]);
        var i, k, e, r, n = 12, dx = b[0] - a[0], dy = b[1] - a[1], dz = b[2] - a[2], lx = (a[0] + b[0]) / 2 - ex, ly = (a[1] + b[1]) / 2 - ey, lz = (a[2] + b[2]) / 2 - ez;
        var sx = dy * lz - dz * ly, sy = dz * lx - dx * lz, sz = dx * ly - dy * lx, l = 1 / max(0.0001, sqrt(sx * sx + sy * sy + sz * sz));
        static order = [0, 1, 2, 2, 1, 3];
        // in pieces, and in two halves: a piece that gets wider would bend the light
        for (i = 0; i < n; i++) for (k = 0; k < 12; k++) {
            r = (i + (order[k mod 6] >> 1)) / n;
            e = (order[k mod 6] & 1) - (k div 6);
            var w = lerp(a[3], b[3], r) * l * e;
            vertex_position_3d(made, a[0] + dx * r + sx * w, a[1] + dy * r + sy * w, a[2] + dz * r + sz * w);
            vertex_colour(made, colour, clamp(lerp(a[4], b[4], r), 0, 1));
            vertex_texcoord(made, e, 0);
        }
        many++;
    };
    static finish = function() {
        vertex_end(made);
        if (many == 0) return;
        gpu_push_state();
        gpu_set_zwriteenable(false);
        gpu_set_blendenable(true);
        gpu_set_cullmode(cull_noculling);
        gpu_set_blendmode_ext_sepalpha(bm_one, bm_one, bm_zero, bm_one);
        shader_set(shd_demo_light);
        vertex_submit(made, pr_trianglelist, -1);
        shader_reset();
        gpu_pop_state();
    };
    /// Lights the grass around a place: base (128 changes nothing), and spots [x, y, radius, colour]. Call it before the scene is drawn.
    static on_grass = function(field, cx, cy, half, base, spots) {
        if (!surface_exists(map)) map = surface_create(512, 512);
        var i, s, k = 256 / half;
        surface_set_target(map);
        draw_clear(make_colour_rgb(base[0], base[1], base[2]));
        gpu_push_state();
        gpu_set_ztestenable(false); gpu_set_zwriteenable(false); gpu_set_blendenable(true); gpu_set_cullmode(cull_noculling);
        gpu_set_blendmode(bm_add);
        draw_set_circle_precision(24);
        for (i = 0; i < array_length(spots); i++) {
            s = spots[i];
            draw_circle_colour(256 + (s[0] - cx) * k, 256 + (s[1] - cy) * k, s[2] * k, s[3], c_black, false);
        }
        gpu_set_blendmode(bm_normal);
        gpu_pop_state();
        surface_reset_target();
        field.colours = [surface_get_texture(map), cx - half, cy - half, cx + half, cy + half];
    };
    static clean = function() { vertex_delete_buffer(made); vertex_format_delete(format); if (surface_exists(map)) surface_free(map); };
}

/// A page with a field, a sky and a free camera: eye, at, fov, lean. solids(pass) draws the models, lights() what shines.
function PageScene() : DemoPage() constructor {
    t = 0;
    film = global.demo.film != "" || global.demo.testing;
    take = global.demo.take;
    sky = new DemoSky();
    frame = new DemoFrame();
    lamps = new DemoLights();
    field = undefined;
    eye = [0, -10, 3]; at = [0, 0, 1]; fov = 48; lean = 0;
    shade_at = [0, 0, 0];
    motes = -1; mote_colour = [1, 1, 1, 0]; mote_drift = [-0.55, 0.2, 0.03];
    hills = demo_model(demo_hills);
    orbit = 200; high = 14; distance = 16; last_x = 0; last_y = 0; target = [0, 0, 1];
    static make_motes = function(number) {
        var dice = new DemoDice(9), q = [[-1, -1], [1, -1], [-1, 1], [-1, 1], [1, -1], [1, 1]], a, b, c, i;
        vertex_format_begin();
        vertex_format_add_position_3d();
        vertex_format_add_texcoord();
        mote_format = vertex_format_end();
        motes = vertex_create_buffer();
        vertex_begin(motes, mote_format);
        repeat (number) { a = dice.roll(); b = dice.roll(); c = dice.roll(); for (i = 0; i < 6; i++) { vertex_position_3d(motes, a, b, c); vertex_texcoord(motes, q[i][0], q[i][1]); } }
        vertex_end(motes);
        vertex_freeze(motes);
    };
    /// the player's camera: drag and wheel around the target
    static look_around = function(dt, drag = true) {
        var D = global.demo;
        if (drag && D.held && !D.over_ui && !D.pressed) { orbit -= (D.mx - last_x) * 0.25; high = clamp(high + (D.my - last_y) * 0.2, 3, 85); }
        last_x = D.mx; last_y = D.my;
        if (mouse_wheel_up()) distance *= 0.9;
        if (mouse_wheel_down()) distance *= 1.1;
        distance = clamp(distance, 3, 90);
        eye = [target[0] + dcos(orbit) * dcos(high) * distance, target[1] - dsin(orbit) * dcos(high) * distance, target[2] + dsin(high) * distance];
        eye[2] = max(eye[2], demo_ground(eye[0], eye[1]) + 0.5);
        at = target;
    };
    /// where the mouse's ray meets the ground
    static mouse_place = function() {
        var D = global.demo, fx = at[0] - eye[0], fy = at[1] - eye[1], fz = at[2] - eye[2], k = 1 / sqrt(fx * fx + fy * fy + fz * fz), q = dtan(fov / 2), a = (D.mx / DEMO_W * 2 - 1) * q * DEMO_W / DEMO_H, b = (1 - D.my / DEMO_H * 2) * q, rx, ry, ax, ay, az, d = 0.5, i, px, py;
        fx *= k; fy *= k; fz *= k;
        k = 1 / max(0.001, sqrt(fx * fx + fy * fy));
        rx = -fy * k; ry = fx * k;
        ax = fx - rx * a - fx * fz * k * b; ay = fy - ry * a - fy * fz * k * b; az = fz + b / k;
        for (i = 0; i < 160; i++) {
            px = eye[0] + ax * d; py = eye[1] + ay * d;
            if (eye[2] + az * d < demo_ground(px, py)) return [px, py];
            d += max(0.05, d * 0.03);
        }
        return undefined;
    };
    static solids = function(pass) { };
    static furry = function() { };
    static lights = function() { };
    static draw = function() {
        frame.cast(sky, field, shade_at[0], shade_at[1], shade_at[2], method(self, function() { solids("shadow"); }), t);
        frame.start(eye, at, fov, lean);
        sky.draw(eye[0], eye[1], eye[2]);
        frame.models(sky, field, eye, t);
        vertex_submit(hills, pr_trianglelist, -1);
        solids("");
        shader_reset();
        furry();
        grass_draw_ground(field);
        grass_draw(field);
        if (motes != -1) {
            gpu_set_zwriteenable(false);
            gpu_set_blendenable(true);
            gpu_set_blendmode(bm_add);
            shader_set(shd_demo_mote);
            shader_set_uniform_f(shader_get_uniform(shd_demo_mote, "u_vEye"), eye[0], eye[1], eye[2], 16);
            shader_set_uniform_f(shader_get_uniform(shd_demo_mote, "u_vDrift"), t * mote_drift[0], t * mote_drift[1], t * mote_drift[2], t);
            shader_set_uniform_f(shader_get_uniform(shd_demo_mote, "u_colour"), mote_colour[0], mote_colour[1], mote_colour[2], mote_colour[3]);
            vertex_submit(motes, pr_trianglelist, -1);
            shader_reset();
            gpu_set_blendmode(bm_normal);
        }
        lamps.start();
        lights();
        lamps.finish();
        frame.finish(sky);
    };
    static clean_scene = function() {
        vertex_delete_buffer(hills);
        if (motes != -1) { vertex_delete_buffer(motes); vertex_format_delete(mote_format); }
        lamps.clean();
        frame.clean();
        sky.clean();
        grass_destroy(field);
    };
    static clean = function() { clean_scene(); };
}
