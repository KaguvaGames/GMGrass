// GMGrass: fields of grass and flowers for 3D games, as large as you like. z is up.
// The ground and the density come from two functions of yours. Only what the camera sees is drawn, thinner and simpler with the distance.

#macro GRASS_NODES 9            // a tile of the field has 9 x 9 places with a height, a density, how the grass lies there and how short it is cut
#macro GRASS_CELL_BLADES 2048   // blades on the smallest tile when it is near

/// @func grass_create([settings])
/// @desc A new field. settings is a struct, each entry is optional: ground (a function(x, y) that returns the ground's height: 0 everywhere without
/// it), density (a function(x, y) that returns 0, no grass, to 1), near (10: up to this distance all blades are there), tile (4: the size of the smallest
/// part; its 2048 blades are 128 on each unit of ground), reach (400: no grass farther than this), area ([x1, y1, x2, y2]), seed (1).
/// @returns {struct} the field: give it to the other functions, and set its variables (colours and so on, see the guide) as you like
function grass_create(settings = {}) {
    return new __Grass(is_struct(settings) ? settings : {});
}

/// @func grass_destroy(field)
/// @desc Forgets the field and its marks. Call it in Clean Up.
function grass_destroy(field) {
    if (!is_instanceof(field, __Grass) || field.destroyed) return;
    field.destroyed = true;
    field.__forget_all();
}

/// @func grass_update(field, seconds)
/// @desc Moves the wind on, and lets pressed grass stand up and cut grass grow. Call it once each step, before grass_push and grass_walk.
function grass_update(field, seconds) {
    if (!is_instanceof(field, __Grass) || field.destroyed) return;
    seconds = __grass_number(seconds, 0, 0, 10);
    with (field) {
        time += seconds;
        __gust_x += dcos(wind_direction) * wind_speed * seconds;
        __gust_y -= dsin(wind_direction) * wind_speed * seconds;
        __pushes = [];
        __recover();
    }
}

/// @func grass_set_wind(field, direction, strength)
/// @desc Where the wind blows to, in degrees as everywhere in GameMaker (0 is +x, 90 is -y), and how strong: 0 still, 1 a fresh breeze, 2 a storm.
function grass_set_wind(field, direction, strength) {
    if (!is_instanceof(field, __Grass)) return;
    field.wind_direction = __grass_number(direction, field.wind_direction);
    field.wind = __grass_number(strength, field.wind, 0, 5);
}

/// @func grass_refresh(field, [x1], [y1], [x2], [y2])
/// @desc Asks your ground and density functions again, in this part or everywhere: call it when they changed. Marks stay.
function grass_refresh(field, x1 = -infinity, y1 = -infinity, x2 = infinity, y2 = infinity) {
    if (!is_instanceof(field, __Grass)) return;
    with (field) {
        __fresh = true;
        for (var l = 0; l < 3; l++) {
            var keys = ds_map_keys_to_array(__tiles[l]), i, t;
            for (i = 0; i < array_length(keys); i++) {
                t = __tiles[l][? keys[i]];
                if (t.x1 <= x2 && t.x1 + t.size >= x1 && t.y1 <= y2 && t.y1 + t.size >= y1) ds_map_delete(__tiles[l], keys[i]);
            }
        }
    }
}

// ---- Things that touch it --------------------------------------------------------------------------------------------

/// @func grass_push(field, x, y, z, radius)
/// @desc Something round stands in the grass now: blades lean away from it, and stand up when it is gone. Call it every step, after grass_update,
/// for at most 8 things: the nearest to the camera, for example.
/// @returns {bool} false when there are 8 already
function grass_push(field, x, y, z, radius) {
    if (!is_instanceof(field, __Grass) || array_length(field.__pushes) >= 8) return false;
    radius = __grass_number(radius, 0, 0);
    if (radius <= 0) return false;
    array_push(field.__pushes, [__grass_number(x, 0), __grass_number(y, 0), __grass_number(z, 0), radius]);
    return true;
}

/// @func grass_press(field, x, y, radius, [strength], [dx], [dy])
/// @desc Presses the grass down, 0 to 1. It lies along (dx, dy), or away from the middle, and stands up again in field.recover_seconds.
function grass_press(field, x, y, radius, strength = 1, dx = 0, dy = 0) {
    if (!is_instanceof(field, __Grass) || field.destroyed) return;
    x = __grass_number(x, 0); y = __grass_number(y, 0); radius = __grass_number(radius, 0, 0, 1000); strength = __grass_number(strength, 1, 0, 1);
    dx = __grass_number(dx, 0); dy = __grass_number(dy, 0);
    var len = sqrt(dx * dx + dy * dy);
    if (len > 0) { dx /= len; dy /= len; }
    if (radius > 0 && strength > 0) field.__mark(x, y, radius, strength, dx, dy, undefined);
}

/// @func grass_walk(field, x, y, z, radius, [strength])
/// @desc For somebody who walks here: grass_push, and a path that stays for a while where they came along. Call it every step, after grass_update.
function grass_walk(field, x, y, z, radius, strength = 0.8) {
    if (!is_instanceof(field, __Grass)) return;
    grass_push(field, x, y, z, radius * 1.5);
    grass_press(field, x, y, radius, strength);
}

/// @func grass_cut(field, x, y, radius, [height])
/// @desc Cuts the grass in a circle down to this part of its height, 0 to 1 (0.15). It grows back in field.grow_seconds (0: never).
/// @returns {real} how much was cut: 1 is the full height of one unit of ground, for a lawn mower's bag or a score
function grass_cut(field, x, y, radius, height = 0.15) {
    if (!is_instanceof(field, __Grass) || field.destroyed) return 0;
    x = __grass_number(x, 0); y = __grass_number(y, 0); radius = __grass_number(radius, 0, 0, 1000); height = __grass_number(height, 0.15, 0, 1);
    return radius > 0 ? field.__mark(x, y, radius, 0, 0, 0, height) : 0;
}

/// @func grass_clear_marks(field)
/// @desc All pressed and cut grass is as at first.
function grass_clear_marks(field) {
    if (!is_instanceof(field, __Grass)) return;
    with (field) {
        ds_map_clear(__marks);
        __marked = [];
        __changed++;
        // larger parts look now, not when it is their turn
        for (var l = 1; l < 3; l++) {
            var keys = ds_map_keys_to_array(__tiles[l]), i;
            for (i = 0; i < array_length(keys); i++) __tiles[l][? keys[i]].changed = -1;
        }
    }
}

// ---- Asking ----------------------------------------------------------------------------------------------------------

/// @func grass_get(field, x, y)
/// @desc The grass at this place: ground (its height), density (0 to 1), cut (1 full height), pressed (0 to 1) and height (how high it stands now).
/// @returns {struct}
function grass_get(field, x, y) {
    var r = { ground: 0, density: 0, cut: 1, pressed: 0, height: 0 };
    if (!is_instanceof(field, __Grass)) return r;
    x = __grass_number(x, 0); y = __grass_number(y, 0);
    with (field) {
        r.ground = __ground_at(x, y);
        r.density = __density_at(x, y);
        var i = floor(x / tile), j = floor(y / tile), m = __marks[? __key(i, j)], s = tile / 8, u, v, a, b, k, bx, by;
        if (!is_undefined(m)) {
            __age(m);
            u = (x - i * tile) / s; v = (y - j * tile) / s;
            a = min(floor(u), 7); b = min(floor(v), 7);
            u -= a; v -= b;
            k = (b * 9 + a) * 3;
            r.cut = lerp(lerp(m.a[k + 2], m.a[k + 5], u), lerp(m.a[k + 29], m.a[k + 32], u), v);
            bx = lerp(lerp(m.a[k], m.a[k + 3], u), lerp(m.a[k + 27], m.a[k + 30], u), v);
            by = lerp(lerp(m.a[k + 1], m.a[k + 4], u), lerp(m.a[k + 28], m.a[k + 31], u), v);
            r.pressed = clamp(sqrt(bx * bx + by * by) / 3, 0, 1);
        }
        r.height = r.density > 0 ? blade_height * (0.5 + 0.5 * r.density) * r.cut * dcos(r.pressed * 72) : 0;
    }
    return r;
}

/// @func grass_statistics(field)
/// @desc What the last grass_draw did: blades (drawn), triangles, tiles, flowers, and full (how many blades there would be within reach without thinning).
/// @returns {struct}
function grass_statistics(field) {
    if (!is_instanceof(field, __Grass)) return { blades: 0, triangles: 0, tiles: 0, flowers: 0, full: 0 };
    return field.__counts;
}

/// @func grass_map_sprite(sprite, subimg, x1, y1, x2, y2, [low], [high])
/// @desc Makes a function(x, y) from a picture, for the settings ground and density, and for your own use: black gives low (0), white gives high (1), smooth between
/// its pixels. The picture covers the ground from (x1, y1) to (x2, y2). It is read once: call it in a Create event, not in a loop.
/// @returns {function} undefined when there is no such sprite
function grass_map_sprite(sprite, subimg, x1, y1, x2, y2, low = 0, high = 1) {
    if (is_undefined(sprite) || !is_handle(sprite) && !is_real(sprite) || !sprite_exists(sprite) || !(x2 != x1) || !(y2 != y1)) return undefined;
    var w = sprite_get_width(sprite), h = sprite_get_height(sprite), s = surface_create(w, h), b = buffer_create(w * h * 4, buffer_fixed, 1), i, list = array_create(w * h);
    var old = [matrix_get(matrix_view), matrix_get(matrix_projection), matrix_get(matrix_world)];
    surface_set_target(s);
    draw_clear(c_black);
    matrix_set(matrix_world, matrix_build_identity());
    draw_sprite_ext(sprite, subimg, sprite_get_xoffset(sprite), sprite_get_yoffset(sprite), 1, 1, 0, c_white, 1);
    surface_reset_target();
    matrix_set(matrix_view, old[0]); matrix_set(matrix_projection, old[1]); matrix_set(matrix_world, old[2]);
    buffer_get_surface(b, s, 0);
    for (i = 0; i < w * h; i++) list[i] = low + (high - low) * buffer_peek(b, i * 4, buffer_u8) / 255;
    buffer_delete(b);
    surface_free(s);
    return method({ list: list, w: w, h: h, x1: x1, y1: y1, kx: w / (x2 - x1), ky: h / (y2 - y1) }, function(px, py) {
        var u = clamp((px - x1) * kx - 0.5, 0, w - 1), v = clamp((py - y1) * ky - 0.5, 0, h - 1), i = min(floor(u), max(0, w - 2)), j = min(floor(v), max(0, h - 2)), k = j * w + i, r = min(1, w - 1), d = min(1, h - 1) * w;
        return lerp(lerp(list[k], list[k + r], u - i), lerp(list[k + d], list[k + d + r], u - i), v - j);
    });
}

// ---- Inside ----------------------------------------------------------------------------------------------------------

/// @ignore a number that can be trusted
function __grass_number(v, other_value, low = undefined, high = undefined) {
    if (!is_numeric(v) || is_nan(v) || is_infinity(v)) return other_value;
    if (!is_undefined(low) && v < low) return low;
    if (!is_undefined(high) && v > high) return high;
    return v;
}

/// @ignore whether this is a function of the game: a small number is only the index of one of GameMaker's own
function __grass_callable(f) {
    return is_callable(f) && (!is_real(f) || f >= 100000);
}

/// @ignore
function __Grass(settings) constructor {
    static take = function(s, name, other_value, low = undefined, high = undefined) {
        return variable_struct_exists(s, name) ? __grass_number(variable_struct_get(s, name), other_value, low, high) : other_value;
    };
    static take_function = function(s, name) {
        if (!variable_struct_exists(s, name)) return undefined;
        var f = variable_struct_get(s, name);
        return __grass_callable(f) ? f : undefined;
    };
    destroyed = false;
    ground = take_function(settings, "ground");
    density = take_function(settings, "density");
    near = take(settings, "near", 10, 0.001);
    tile = take(settings, "tile", 4, 0.001);
    reach = take(settings, "reach", 400, 0.01);
    seed = take(settings, "seed", 1, 0, 1000000);
    area = undefined;
    if (variable_struct_exists(settings, "area") && is_array(settings.area) && array_length(settings.area) == 4) area = settings.area;
    // the look: all of these can be changed at any time
    amount = 1;                         // fewer blades for slow machines: 0 to 1
    blade_height = 0.6;
    blade_width = 0.02;
    lean = 0.45;                        // how crooked the blades are by themselves
    wild = 0.6;                         // how different they are from each other
    colour_root = #24401a;
    colour_tip = #8cb440;
    colour_dry = #c8b058;               // patches of dry grass
    dry = 0.35;                         // how much of them, 0 to 1
    dry_size = 14;
    colour_soil = #6a5438;
    colours = undefined;                // a sprite's texture over the field that tints it: [texture, x1, y1, x2, y2]
    glow = 1;                           // sun that shines through the blades
    shine = 0.35;
    flowers = 0;                        // flowers on each unit of ground, at most 16
    flower_height = 0.75;
    flower_size = 0.045;
    flower_colours = [ #f8f4e8, #f0c030, #c060d0 ];
    flower_patches = 0.55;              // 0 everywhere, 1 only in a few places
    flower_patch_size = 9;
    sun = [0.5, 0.35, 0.55];            // the direction to the sun
    sun_colour = [1.0, 0.95, 0.85];
    sky_horizon = [0.72, 0.82, 0.90];
    sky_zenith = [0.22, 0.42, 0.72];
    haze = 0.0010;
    shadow = undefined;                 // a shadow map, see grass_set_shadow
    // wind
    wind = 0.6;
    wind_direction = 20;
    wind_speed = 5;                     // how fast gusts run
    gust_size = 22;
    // marks
    recover_seconds = 25;
    grow_seconds = 60;
    // inside
    time = 0;
    __gust_x = 0; __gust_y = 0;
    __pushes = [];
    __tiles = [ds_map_create(), ds_map_create(), ds_map_create()];      // parts of the field that were seen lately, for each level
    __marks = ds_map_create();          // pressed and cut grass, for each smallest part
    __marked = [];
    __turn = 0;
    __changed = 0;
    __stamp = 1;                        // each change of a part gets its own number
    __frame = 0;
    __built = 0;
    __fresh = true;                     // the next draw makes all parts at once
    __last = undefined;
    build_each_draw = 24;               // new parts in one draw while the camera moves; the first draw, and the one after a jump, make all
    __counts = { blades: 0, triangles: 0, tiles: 0, flowers: 0, full: 0 };

    static __key = function(i, j) { return (i + 1048576) * 2097152 + (j + 1048576); };
    static __ground_at = function(x, y) { return is_undefined(ground) ? 0 : __grass_number(ground(x, y), 0); };
    static __density_at = function(x, y) {
        if (!is_undefined(area) && (x < area[0] || y < area[1] || x > area[2] || y > area[3])) return 0;
        return is_undefined(density) ? 1 : __grass_number(density(x, y), 0, 0, 1);
    };
    static __forget_all = function() {
        for (var l = 0; l < 3; l++) ds_map_destroy(__tiles[l]);
        ds_map_destroy(__marks);
        __marked = [];
    };

    /// a part of the field: its places are ready for the shader. Level 0, 1, 2: 1, 4, 16 times the smallest size
    static __tile = function(l, i, j) {
        var t = __tiles[l][? __key(i, j)];
        if (!is_undefined(t)) return t;
        var size = tile * (1 << (2 * l)), s = size / 8, a = array_create(324, 0), d = array_create(84, 0), n, m, k = 0, z, q, low = infinity, high = -infinity, most = 0, ox = i * size, oy = j * size;
        for (m = 0; m < 9; m++) for (n = 0; n < 9; n++) {
            z = __ground_at(ox + n * s, oy + m * s);
            q = __density_at(ox + n * s, oy + m * s);
            a[k * 4] = z; a[k * 4 + 3] = 1;
            d[k] = q;
            low = min(low, z); high = max(high, z); most = max(most, q);
            k++;
        }
        t = { x1: ox, y1: oy, i: i, j: j, level: l, size: size, a: a, d: d, low: low, high: high, most: most, seen: 0, changed: -1 };
        __tiles[l][? __key(i, j)] = t;
        __built++;
        return t;
    };

    /// puts the marks into a part's places
    static __take_marks = function(t) {
        var a = t.a, k, m, n, c;
        if (t.level == 0) {
            m = __marks[? __key(t.i, t.j)];
            if (is_undefined(m)) {
                if (t.changed > 0) for (k = 0; k < 81; k++) { a[k * 4 + 1] = 0; a[k * 4 + 2] = 0; a[k * 4 + 3] = 1; }
                t.changed = -1;
                return;
            }
            if (t.changed == m.changed) return;
            c = m.a;
            for (k = 0; k < 81; k++) { a[k * 4 + 1] = c[k * 3]; a[k * 4 + 2] = c[k * 3 + 1]; a[k * 4 + 3] = c[k * 3 + 2]; }
            t.changed = m.changed;
            return;
        }
        // larger parts: what lies around each place, looked up now and then
        if (t.changed == __changed || (__frame + t.i * 7 + t.j * 3) mod 20 != 0 && t.changed >= 0) return;
        t.changed = __changed;
        if (array_length(__marked) == 0) { for (k = 0; k < 81; k++) { a[k * 4 + 1] = 0; a[k * 4 + 2] = 0; a[k * 4 + 3] = 1; } return; }
        var many = 1 << (2 * t.level), step = many / 8, bx, by, cc, total, gi, gj, p, q, w, s = tile / 8;
        for (n = 0; n < 9; n++) for (m = 0; m < 9; m++) {
            // four samples around this place
            bx = 0; by = 0; cc = 0; total = 0;
            for (q = 0; q < 4; q++) {
                p = (m + ((q & 1) - 0.5) * 0.5) * step; w = (n + ((q >> 1) - 0.5) * 0.5) * step;
                gi = floor(p); gj = floor(w);
                c = __marks[? __key(t.i * many + gi, t.j * many + gj)];
                total++;
                if (is_undefined(c)) { cc += 1; continue; }
                k = (clamp(round((w - gj) * 8), 0, 8) * 9 + clamp(round((p - gi) * 8), 0, 8)) * 3;
                bx += c.a[k]; by += c.a[k + 1]; cc += c.a[k + 2];
            }
            k = (n * 9 + m) * 4;
            a[k + 1] = bx / total; a[k + 2] = by / total; a[k + 3] = cc / total;
        }
    };

    /// presses (cut undefined) or cuts a circle. Returns how much was cut
    static __mark = function(px, py, r, strength, dx, dy, cut) {
        var s = tile / 8, i1 = floor((px - r) / tile), i2 = floor((px + r) / tile), j1 = floor((py - r) / tile), j2 = floor((py + r) / tile), i, j, key, m, a, n1, n2, m1, m2, n, o, k, x0, y0, d, w, bx, by, len, sum = 0, was, soft = max(s * 0.75, r * 0.35);
        // a circle smaller than the places' distance still marks the nearest ones
        var rr = max(r, s * 0.75);
        i1 = floor((px - rr) / tile); i2 = floor((px + rr) / tile); j1 = floor((py - rr) / tile); j2 = floor((py + rr) / tile);
        if ((i2 - i1 + 1) * (j2 - j1 + 1) > 4096) return 0;
        // places on a border belong to both neighbours
        if (px - rr <= i1 * tile + 0.0001) i1--;
        if (py - rr <= j1 * tile + 0.0001) j1--;
        for (j = j1; j <= j2; j++) for (i = i1; i <= i2; i++) {
            key = __key(i, j);
            m = __marks[? key];
            x0 = i * tile; y0 = j * tile;
            n1 = max(0, ceil((px - rr - x0) / s)); n2 = min(8, floor((px + rr - x0) / s));
            m1 = max(0, ceil((py - rr - y0) / s)); m2 = min(8, floor((py + rr - y0) / s));
            if (n1 > n2 || m1 > m2) continue;
            if (is_undefined(m)) {
                m = { i: i, j: j, key: key, a: array_create(243, 0), time: time, changed: 1 };
                for (k = 2; k < 243; k += 3) m.a[k] = 1;
                __marks[? key] = m;
                array_push(__marked, m);
            }
            else __age(m);
            a = m.a;
            for (o = m1; o <= m2; o++) for (n = n1; n <= n2; n++) {
                bx = x0 + n * s - px; by = y0 + o * s - py;
                d = sqrt(bx * bx + by * by);
                if (d > rr) continue;
                k = (o * 9 + n) * 3;
                w = clamp((rr - d) / soft, 0, 1);
                if (is_undefined(cut)) {
                    if (dx != 0 || dy != 0) { bx = dx; by = dy; }
                    else if (d > 0.0001) { bx /= d; by /= d; }
                    else { bx = 1; by = 0; }
                    // it only gets lower: turn it to the new side as far as it is pressed more than before
                    was = sqrt(a[k] * a[k] + a[k + 1] * a[k + 1]);
                    len = strength * w * 3;
                    if (len > was * 0.98) {
                        w = was > 0.001 ? 0.35 : 1;
                        bx = lerp(a[k] / max(was, 0.001), bx, w); by = lerp(a[k + 1] / max(was, 0.001), by, w);
                        d = max(0.0001, sqrt(bx * bx + by * by));
                        a[k] = bx / d * max(len, was); a[k + 1] = by / d * max(len, was);
                    }
                }
                else {
                    was = a[k + 2];
                    len = min(was, lerp(1, cut, clamp(w * 2, 0, 1)));
                    a[k + 2] = len;
                    // border places are in more than one part: count them once
                    if (n < 8 && o < 8 && was > len) sum += (was - len) * __density_at(x0 + n * s, y0 + o * s);
                }
            }
            m.changed = ++__stamp;
        }
        __changed++;
        return sum * s * s;
    };

    /// the time that went by since this part was looked at last
    static __age = function(m) {
        var dt = time - m.time, a = m.a, k, f, g, rest = 0;
        if (dt <= 0) return 0;
        m.time = time;
        f = recover_seconds > 0 ? exp(-dt * 3 / recover_seconds) : 1;
        g = grow_seconds > 0 ? dt / grow_seconds : 0;
        for (k = 0; k < 243; k += 3) {
            a[k] *= f; a[k + 1] *= f; a[k + 2] = min(1, a[k + 2] + g);
            rest = max(rest, abs(a[k]), abs(a[k + 1]), (1 - a[k + 2]) * 3);
        }
        m.changed = ++__stamp;
        return rest;
    };

    /// some of the marked parts each step, one after the other
    static __recover = function() {
        var n = array_length(__marked), i, m;
        if (n == 0) return;
        repeat (min(n, max(4, ceil(n / 15)))) {
            if (__turn >= array_length(__marked)) __turn = 0;
            if (array_length(__marked) == 0) break;
            m = __marked[__turn];
            if (time > m.time && __age(m) < 0.02) {
                ds_map_delete(__marks, m.key);
                array_delete(__marked, __turn, 1);
                __changed++;
            }
            else __turn++;
        }
        if (__turn == 0) __changed++;
    };
}
