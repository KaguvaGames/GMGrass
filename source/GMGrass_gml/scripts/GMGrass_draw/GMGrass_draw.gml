// GMGrass: drawing. Needs a 3D camera that is already set (a view and a projection), z up.

/// @func grass_draw(field)
/// @desc Draws the grass and its flowers with the camera that is set now. Call it in a Draw event, with ztest and zwrite on, after your solid models.
/// @returns {bool} false when it couldn't
function grass_draw(field) {
    if (!is_instanceof(field, __Grass) || field.destroyed) return false;
    var w = field, c = __grass_camera(), kit = __grass_kit(), old_view = matrix_get(matrix_view), old_world = matrix_get(matrix_world), old_shader = shader_current(), list = __grass_seen(w, c), i, j, t, n = array_length(list), u = kit.grass, few, count, mesh, blades = 0, triangles = 0, heads = 0, d;
    gpu_push_state();
    __grass_state();
    __grass_view(old_view);
    shader_set(shd_grass);
    // the same for all parts
    var push = array_create(32, 0), p = w.__pushes;
    for (i = 0; i < array_length(p); i++) { push[i * 4] = p[i][0] - c.x; push[i * 4 + 1] = p[i][1] - c.y; push[i * 4 + 2] = p[i][2] - c.z; push[i * 4 + 3] = p[i][3]; }
    shader_set_uniform_f_array(u.push, push);
    shader_set_uniform_f(u.blade, w.blade_height, w.blade_width, w.lean, w.wild);
    shader_set_uniform_f(u.wind, dcos(w.wind_direction), -dsin(w.wind_direction), w.wind, w.time mod 3600);
    shader_set_uniform_f(u.gust, w.__gust_x, w.__gust_y, 1 / max(0.0001, w.gust_size), (w.seed * 17) mod 251);
    shader_set_uniform_f(u.flower, 0, 0, 0, 1);
    shader_set_uniform_f(u.eye, c.z, 0, 0, 0);
    shader_set_uniform_f(u.distant, w.near * 7);
    __grass_look(w, c, u, shd_grass);
    var amount = clamp(w.amount, 0, 1), near = w.near;
    for (i = 0; i < n; i++) {
        t = list[i];
        d = max(t.near, 0.0001);
        few = min(1, power(16, t.level) * min(1, near * near / (d * d))) * amount;
        count = min(GRASS_CELL_BLADES, ceil(few * GRASS_CELL_BLADES));
        if (count <= 0) continue;
        mesh = t.level > 0 ? 2 + t.level : (d < near * 0.9 ? 0 : (d < near * 2.6 ? 1 : 2));
        t.few = few;
        shader_set_uniform_f_array(u.node, t.a);
        shader_set_uniform_f_array(u.dense, t.d);
        shader_set_uniform_f(u.tile, t.x1 - c.x, t.y1 - c.y, w.tile, 1 << (2 * t.level));
        shader_set_uniform_f(u.world, t.x1, t.y1, ((t.i << (2 * t.level)) mod 512 + 512) mod 512, ((t.j << (2 * t.level)) mod 512 + 512) mod 512);
        shader_set_uniform_f(u.far, near, power(16, t.level), c.pixel, amount);
        vertex_submit_ext(kit.meshes[mesh], pr_trianglelist, -1, 0, count * kit.points[mesh]);
        blades += count;
        triangles += count * kit.points[mesh] / 3;
    }
    if (w.flowers > 0) {
        var share = clamp(w.flowers * w.tile * w.tile / 256, 0, 1), pc = w.flower_colours, petals = [];
        for (i = 0; i < 3; i++) {
            j = is_array(pc) && array_length(pc) > 0 ? pc[i mod array_length(pc)] : c_white;
            array_push(petals, colour_get_red(j) / 255, colour_get_green(j) / 255, colour_get_blue(j) / 255);
        }
        shader_set_uniform_f_array(u.petal, petals);
        shader_set_uniform_f(u.blade, w.flower_height, w.blade_width, w.lean * 0.4, w.wild * 0.7);
        shader_set_uniform_f(u.flower, 1, w.flower_size, clamp(w.flower_patches, 0, 1), 1 / max(0.0001, w.flower_patch_size));
        for (i = 0; i < n; i++) {
            t = list[i];
            // the same thinning, for a mesh of 256
            few = min(1, power(16, t.level) * min(1, near * near / max(0.0001, t.near * t.near))) * share;
            count = min(256, ceil(few * 256));
            if (count <= 0) continue;
            shader_set_uniform_f_array(u.node, t.a);
            shader_set_uniform_f_array(u.dense, t.d);
            shader_set_uniform_f(u.tile, t.x1 - c.x, t.y1 - c.y, w.tile, 1 << (2 * t.level));
            shader_set_uniform_f(u.world, t.x1, t.y1, ((t.i << (2 * t.level)) mod 512 + 512) mod 512, ((t.j << (2 * t.level)) mod 512 + 512) mod 512);
            shader_set_uniform_f(u.far, near, power(16, t.level), c.pixel, share);
            vertex_submit_ext(kit.flowers[t.level], pr_trianglelist, -1, 0, count * 15);
            heads += count;
            triangles += count * 5;
        }
    }
    shader_reset();
    matrix_set(matrix_view, old_view);
    matrix_set(matrix_world, old_world);
    gpu_pop_state();
    if (old_shader != -1) shader_set(old_shader);
    w.__counts = { blades: blades, triangles: triangles, tiles: n, flowers: heads, full: GRASS_CELL_BLADES / (w.tile * w.tile) * pi * w.reach * w.reach };
    return true;
}

/// @func grass_draw_ground(field)
/// @desc Draws the ground itself, with the grass's colours: far away one flows into the other. Before grass_draw. Leave it out when you draw your own.
/// @returns {bool} false when it couldn't
function grass_draw_ground(field) {
    if (!is_instanceof(field, __Grass) || field.destroyed) return false;
    var w = field, c = __grass_camera(), kit = __grass_kit(), old_view = matrix_get(matrix_view), old_world = matrix_get(matrix_world), old_shader = shader_current(), list = __grass_seen(w, c), i, t, n = array_length(list), u = kit.ground;
    gpu_push_state();
    __grass_state();
    __grass_view(old_view);
    shader_set(shd_grass_ground);
    shader_set_uniform_f(u.eye, c.z, 0, 0, 0);
    shader_set_uniform_f(u.near, w.near);
    shader_set_uniform_f(u.soil, colour_get_red(w.colour_soil) / 255, colour_get_green(w.colour_soil) / 255, colour_get_blue(w.colour_soil) / 255, 0);
    __grass_look(w, c, u, shd_grass_ground);
    for (i = 0; i < n; i++) {
        t = list[i];
        shader_set_uniform_f_array(u.node, t.a);
        shader_set_uniform_f_array(u.dense, t.d);
        shader_set_uniform_f(u.tile, t.x1 - c.x, t.y1 - c.y, t.size / 8, t.size * 0.12);
        shader_set_uniform_f(u.world, t.x1, t.y1, 0, 0);
        vertex_submit(kit.ground_mesh, pr_trianglelist, -1);
    }
    shader_reset();
    matrix_set(matrix_view, old_view);
    matrix_set(matrix_world, old_world);
    gpu_pop_state();
    if (old_shader != -1) shader_set(old_shader);
    return true;
}

/// @func grass_set_shadow(field, surface, matrix, [strength], [bias])
/// @desc Shadows of your models on the grass. surface holds the depth seen from the sun, in red, green and blue as shd_grass_depth writes it; matrix is that camera's view
/// times its projection (matrix_multiply). Call it again when one of them changes. surface undefined: no shadows. The demo's script scr_demo_shadow makes one.
function grass_set_shadow(field, surface, matrix = undefined, strength = 0.85, bias = 0.002) {
    if (!is_instanceof(field, __Grass)) return;
    if (is_undefined(surface) || !is_array(matrix) || array_length(matrix) != 16) { field.shadow = undefined; return; }
    field.shadow = { surface: surface, matrix: matrix, strength: __grass_number(strength, 0.85, 0, 1), bias: __grass_number(bias, 0.002) };
}

// ---- Inside ----------------------------------------------------------------------------------------------------------

/// @ignore 1 where a picture's first row is at the lower end of the screen's y, -1 on Direct3D
function __grass_up() {
    static up = (os_type == os_windows && os_browser == browser_not_a_browser) ? -1 : 1;
    return up;
}

/// @ignore the camera that is set now
function __grass_camera() {
    var v = matrix_get(matrix_view), p = matrix_get(matrix_projection), t = surface_get_target(), r = {}, h;
    if (t == -1 || !surface_exists(t)) t = application_surface;
    h = surface_exists(t) ? surface_get_height(t) : window_get_height();
    r.x = -(v[12] * v[0] + v[13] * v[1] + v[14] * v[2]);
    r.y = -(v[12] * v[4] + v[13] * v[5] + v[14] * v[6]);
    r.z = -(v[12] * v[8] + v[13] * v[9] + v[14] * v[10]);
    r.pixel = 2 / max(0.0001, abs(p[5]) * h);
    if (p[11] == 0) r.pixel /= max(1, abs(r.z));
    // the four sides of what it sees: planes whose normals look inwards
    var m = matrix_multiply(v, p), i, k, s, q, sides = [];
    for (i = 0; i < 4; i++) {
        k = i >> 1; s = (i & 1) == 0 ? 1 : -1;
        q = [m[3] + s * m[k], m[7] + s * m[4 + k], m[11] + s * m[8 + k], m[15] + s * m[12 + k]];
        h = 1 / max(0.0000001, sqrt(q[0] * q[0] + q[1] * q[1] + q[2] * q[2]));
        array_push(sides, q[0] * h, q[1] * h, q[2] * h, q[3] * h);
    }
    r.sides = sides;
    return r;
}

/// @ignore
function __grass_state() {
    gpu_set_cullmode(cull_noculling);
    gpu_set_ztestenable(true);
    gpu_set_zwriteenable(true);
    gpu_set_zfunc(cmpfunc_lessequal);
    gpu_set_alphatestenable(false);
    gpu_set_blendenable(false);
    gpu_set_tex_filter(true);
    gpu_set_tex_repeat(false);
}

/// @ignore the camera is the middle: the view only turns
function __grass_view(old) {
    var view = [];
    array_copy(view, 0, old, 0, 16);
    view[12] = 0; view[13] = 0; view[14] = 0;
    matrix_set(matrix_view, view);
    matrix_set(matrix_world, matrix_build_identity());
}

/// @ignore colours, light, tint and shadows: the same for blades and ground
function __grass_look(w, c, u, S) {
    var k = 1 / max(0.0001, sqrt(w.sun[0] * w.sun[0] + w.sun[1] * w.sun[1] + w.sun[2] * w.sun[2])), tint = w.colours, s = w.shadow, white = __grass_white(), have = !is_undefined(s) && surface_exists(s.surface), m;
    static three = function(at, colour) { shader_set_uniform_f(at, colour_get_red(colour) / 255, colour_get_green(colour) / 255, colour_get_blue(colour) / 255); };
    three(u.root, w.colour_root);
    three(u.tip, w.colour_tip);
    three(u.dry, w.colour_dry);
    shader_set_uniform_f(u.look, clamp(w.dry, 0, 1), 1 / max(0.0001, w.dry_size), w.glow, w.shine);
    shader_set_uniform_f(u.sun, w.sun[0] * k, w.sun[1] * k, w.sun[2] * k);
    shader_set_uniform_f(u.sun_colour, w.sun_colour[0], w.sun_colour[1], w.sun_colour[2]);
    shader_set_uniform_f(u.horizon, w.sky_horizon[0], w.sky_horizon[1], w.sky_horizon[2]);
    shader_set_uniform_f(u.zenith, w.sky_zenith[0], w.sky_zenith[1], w.sky_zenith[2]);
    var tinted = is_array(tint) && array_length(tint) == 5;
    shader_set_uniform_f(u.haze, w.haze, tinted ? 1 : 0, have ? 1 : 0, __grass_up());
    if (tinted) shader_set_uniform_f(u.tint, 1 / (tint[3] - tint[1]), 1 / (tint[4] - tint[2]), -tint[1] / (tint[3] - tint[1]), -tint[2] / (tint[4] - tint[2]));
    texture_set_stage(u.s_tint, tinted ? tint[0] : white);
    texture_set_stage(u.s_shadow, have ? surface_get_texture(s.surface) : white);
    if (have) {
        // the blades' places are measured from the camera
        m = matrix_multiply(matrix_build(c.x, c.y, c.z, 0, 0, 0, 1, 1, 1), s.matrix);
        shader_set_uniform_f(u.shade, 1 / surface_get_width(s.surface), s.bias, s.strength, 0);
        shader_set_uniform_matrix_array(u.light, m);
    }
    else shader_set_uniform_matrix_array(u.light, matrix_build_identity());
}

/// @ignore
function __grass_white() {
    static s = -1;
    if (!surface_exists(s)) {
        var old = [matrix_get(matrix_view), matrix_get(matrix_projection), matrix_get(matrix_world)], shader = shader_current();
        if (shader != -1) shader_reset();
        s = surface_create(4, 4);
        surface_set_target(s);
        draw_clear(c_white);
        surface_reset_target();
        matrix_set(matrix_view, old[0]); matrix_set(matrix_projection, old[1]); matrix_set(matrix_world, old[2]);
        if (shader != -1) shader_set(shader);
    }
    return surface_get_texture(s);
}

/// @ignore the parts of the field that the camera sees, near ones first and small, far ones large
function __grass_seen(w, c) {
    var list = [], size = w.tile * 16, r = w.reach, i1 = floor((c.x - r) / size), i2 = floor((c.x + r) / size), j1 = floor((c.y - r) / size), j2 = floor((c.y + r) / size), i, j, ci = floor(c.x / size), cj = floor(c.y / size), a, b, limit;
    if (!is_undefined(w.area)) { i1 = max(i1, floor(w.area[0] / size)); j1 = max(j1, floor(w.area[1] / size)); i2 = min(i2, floor(w.area[2] / size)); j2 = min(j2, floor(w.area[3] / size)); }
    // a view that is asked for twice in a row is only worked out once
    var name = [c.x, c.y, c.z, w.__changed, w.time, w.__built, w.reach, w.near], last = w.__last, same = !is_undefined(last) && !w.__fresh;
    array_copy(name, 8, c.sides, 0, 16);
    if (same) for (i = 0; i < 24; i++) if (name[i] != last.name[i]) { same = false; break; }
    if (same) return last.list;
    w.__frame++;
    // after a jump of the camera all parts are made at once
    limit = w.__fresh || is_undefined(last) || point_distance_3d(c.x, c.y, c.z, last.name[0], last.name[1], last.name[2]) > w.near * 4 ? infinity : w.__built + w.build_each_draw;
    w.__fresh = false;
    // rings of the largest parts around the camera
    var far = min(64, max(abs(i1 - ci), abs(i2 - ci), abs(j1 - cj), abs(j2 - cj))), ring;
    for (ring = 0; ring <= far; ring++) for (j = max(j1, cj - ring); j <= min(j2, cj + ring); j++) {
        a = abs(j - cj) == ring ? 1 : max(1, ring * 2);
        for (i = ci - ring; i <= ci + ring; i += a) if (i >= i1 && i <= i2) __grass_look_at(w, c, 2, i, j, list, limit);
    }
    // forget what wasn't seen for long
    if (w.__frame mod 240 == 0) for (i = 0; i < 3; i++) {
        var keys = ds_map_keys_to_array(w.__tiles[i]);
        for (j = 0; j < array_length(keys); j++) if (w.__tiles[i][? keys[j]].seen < w.__frame - 600) ds_map_delete(w.__tiles[i], keys[j]);
    }
    w.__last = { name: name, list: list };
    return list;
}

/// @ignore
function __grass_look_at(w, c, level, i, j, list, limit) {
    var size = w.tile * (1 << (2 * level)), x1 = i * size, y1 = j * size, key = w.__key(i, j), t = w.__tiles[level][? key], dx = max(x1 - c.x, 0, c.x - x1 - size), dy = max(y1 - c.y, 0, c.y - y1 - size), dz, d, k, s, h, r, q, low, high;
    d = dx * dx + dy * dy;
    if (d > w.reach * w.reach) return;
    if (!is_undefined(t)) {
        low = t.low - size * 0.1; high = t.high + size * 0.1 + max(w.blade_height, w.flower_height) * 2;
        // outside one side of the view?
        s = c.sides; h = size / 2; r = (high - low) / 2;
        for (k = 0; k < 16; k += 4) {
            if (s[k] * (x1 + h) + s[k + 1] * (y1 + h) + s[k + 2] * (low + r) + s[k + 3] < -(abs(s[k]) * h + abs(s[k + 1]) * h + abs(s[k + 2]) * r)) return;
        }
        dz = max(low - c.z, 0, c.z - high);
        d += dz * dz;
    }
    d = sqrt(d);
    if (level > 0 && d < w.near * (level == 1 ? 4 : 16)) {
        // small parts, the nearest first
        var i0 = i * 4, j0 = j * 4, ia = c.x > x1 + size / 2, ja = c.y > y1 + size / 2, a, b;
        if (is_undefined(t) && w.__built < limit) t = w.__tile(level, i, j);
        if (is_undefined(t)) return;
        
        for (b = 0; b < 4; b++) for (a = 0; a < 4; a++) __grass_look_at(w, c, level - 1, i0 + (ia ? 3 - a : a), j0 + (ja ? 3 - b : b), list, limit);
        return;
    }
    if (is_undefined(t)) {
        if (w.__built >= limit) return;
        t = w.__tile(level, i, j);
        // now its heights are known: look again
        __grass_look_at(w, c, level, i, j, list, limit);
        return;
    }
    t.near = d;
    t.seen = w.__frame;
    w.__take_marks(t);
    array_push(list, t);
}

/// @ignore the meshes, made once
function __grass_kit() {
    static kit = undefined;
    if (!is_undefined(kit)) return kit;
    var at = function(s, n) { return shader_get_uniform(s, n); }, S, u, k, shaders = [shd_grass, shd_grass_ground], got = [];
    for (k = 0; k < 2; k++) {
        S = shaders[k];
        u = { node: at(S, "u_vNode"), dense: at(S, "u_vDense"), tile: at(S, "u_vTile"), world: at(S, "u_vWorld"), eye: at(S, "u_vEye"), light: at(S, "u_vLight"),
            root: at(S, "u_root"), tip: at(S, "u_tip"), dry: at(S, "u_dry"), look: at(S, "u_look"), sun: at(S, "u_sun"), sun_colour: at(S, "u_sun_colour"), horizon: at(S, "u_horizon"), zenith: at(S, "u_zenith"),
            haze: at(S, "u_haze"), tint: at(S, "u_tint"), shade: at(S, "u_shade"), s_tint: shader_get_sampler_index(S, "u_tint_map"), s_shadow: shader_get_sampler_index(S, "u_shadow_map") };
        if (k == 0) { u.push = at(S, "u_vPush"); u.blade = at(S, "u_vBlade"); u.wind = at(S, "u_vWind"); u.gust = at(S, "u_vGust"); u.far = at(S, "u_vFar"); u.flower = at(S, "u_vFlower"); u.petal = at(S, "u_petal"); u.distant = at(S, "u_far"); }
        else { u.soil = at(S, "u_soil"); u.near = at(S, "u_near"); }
        array_push(got, u);
    }
    kit = { grass: got[0], ground: got[1], meshes: [], points: [15, 9, 3, 3, 3], flowers: [], ground_mesh: -1 };
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_colour();
    vertex_format_add_texcoord();
    var format = vertex_format_end();
    vertex_format_begin();
    vertex_format_add_position_3d();
    var plain = vertex_format_end();
    // the blades of the smallest part: spread evenly, in an order that is even at every number
    var n = GRASS_CELL_BLADES, px = array_create(n), py = array_create(n), dice = array_create(n), i, j, r = 12345, b, level, cells, each, total, cell;
    static roll = function(r) { return (r * 16807) mod 2147483647; };
    for (i = 0; i < n; i++) {
        // the R2 sequence, shaken a little
        r = roll(r); px[i] = frac(0.5 + i * 0.7548776662466927 + (r / 2147483647 - 0.5) * 0.03 + 1);
        r = roll(r); py[i] = frac(0.5 + i * 0.5698402909980532 + (r / 2147483647 - 0.5) * 0.03 + 1);
        dice[i] = [];
        for (j = 0; j < 4; j++) { r = roll(r); array_push(dice[i], (r div 7919) mod 256); }
    }
    static corners = [
        [[0, -1], [0, 1], [0.35, -1], [0.35, -1], [0, 1], [0.35, 1], [0.35, -1], [0.35, 1], [0.7, -1], [0.7, -1], [0.35, 1], [0.7, 1], [0.7, -1], [0.7, 1], [1, 0]],
        [[0, -1], [0, 1], [0.5, -1], [0.5, -1], [0, 1], [0.5, 1], [0.5, -1], [0.5, 1], [1, 0]],
        [[0, -1], [0, 1], [1, 0]],
        // a flower: a stem, and the four corners of its head
        [[0, -1], [0, 1], [0.5, -1], [0.5, -1], [0, 1], [0.5, 1], [0.5, -1], [0.5, 1], [1, 0], [2, -1], [4, -1], [2, 1], [2, 1], [4, -1], [4, 1]]
    ];
    var make = function(format, px, py, dice, shape, level, n) {
        // level 1 and 2 have the first blades of each of their 16 or 256 cells: the same that stand there when it is near
        var b = vertex_create_buffer(), cells = 1 << (2 * level), total = cells * cells, i, k, c, d, x0, y0, m = array_length(shape), rank;
        vertex_begin(b, format);
        for (i = 0; i < n; i++) {
            c = i mod total; k = i div total;
            // the cells in a mixed order, so that every number of blades is spread over all
            c = (c * (total == 1 ? 1 : (total == 16 ? 7 : 103))) mod total;
            x0 = (c mod cells) + min(px[k], 0.9999); y0 = (c div cells) + min(py[k], 0.9999);
            d = dice[k]; rank = i / n;
            for (var q = 0; q < m; q++) {
                vertex_position_3d(b, x0, y0, rank);
                vertex_colour(b, make_colour_rgb(d[0], d[1], d[2]), d[3] / 255);
                vertex_texcoord(b, shape[q][0], shape[q][1]);
            }
        }
        vertex_end(b);
        vertex_freeze(b);
        return b;
    };
    for (i = 0; i < 3; i++) array_push(kit.meshes, make(format, px, py, dice, corners[i], 0, n));
    array_push(kit.meshes, make(format, px, py, dice, corners[2], 1, n), make(format, px, py, dice, corners[2], 2, n));
    for (i = 0; i < 3; i++) array_push(kit.flowers, make(format, px, py, dice, corners[3], i, 256));
    // the ground: 8 x 8 squares, and a rim that hangs down over gaps to other levels
    b = vertex_create_buffer();
    vertex_begin(b, plain);
    for (j = 0; j < 8; j++) for (i = 0; i < 8; i++) {
        vertex_position_3d(b, i, j, 0); vertex_position_3d(b, i + 1, j, 0); vertex_position_3d(b, i, j + 1, 0);
        vertex_position_3d(b, i, j + 1, 0); vertex_position_3d(b, i + 1, j, 0); vertex_position_3d(b, i + 1, j + 1, 0);
    }
    for (i = 0; i < 8; i++) for (j = 0; j < 4; j++) {
        var x0 = j < 2 ? i : (j - 2) * 8, y0 = j < 2 ? j * 8 : i, x1 = j < 2 ? i + 1 : x0, y1 = j < 2 ? y0 : i + 1;
        vertex_position_3d(b, x0, y0, 0); vertex_position_3d(b, x1, y1, 0); vertex_position_3d(b, x0, y0, 1);
        vertex_position_3d(b, x0, y0, 1); vertex_position_3d(b, x1, y1, 0); vertex_position_3d(b, x1, y1, 1);
    }
    vertex_end(b);
    vertex_freeze(b);
    kit.ground_mesh = b;
    return kit;
}
