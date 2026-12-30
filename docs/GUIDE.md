# GMGrass: the guide

Everything is GML and shaders. There is nothing to install and nothing to build. [API.md](API.md) lists every function.

1. [The first field](#1-the-first-field)
2. [Ground and density](#2-ground-and-density)
3. [Things that touch it](#3-things-that-touch-it)
4. [Cutting](#4-cutting)
5. [The look](#5-the-look)
6. [Wind](#6-wind)
7. [Shadows of your models](#7-shadows-of-your-models)
8. [Speed](#8-speed)
9. [When something is wrong](#9-when-something-is-wrong)

## 1. The first field

```gml
// Create
field = grass_create();

// Step
grass_update(field, delta_time / 1000000);

// Draw: your 3D camera is set (a view and a projection), z is up, ztest and zwrite are on
draw_my_models();
grass_draw_ground(field);
grass_draw(field);

// Clean Up
grass_destroy(field);
```

This grass has no end: only what the camera sees is made and drawn. For a field with edges: `grass_create({ area: [x1, y1, x2, y2] })`.

**Units.** Lengths are metres: blades are 0.6 high and full detail reaches 10 far. When 32 of your units are a metre, give all lengths 32 times: `grass_create({ near: 320, tile: 128, reach: 12800 })`, then `blade_height`, `blade_width`, `flower_height`, `flower_size`, `dry_size`, `gust_size`, `flower_patch_size` and `wind_speed` times 32, and `haze` divided by 32.

**A camera**, if you have none yet:

```gml
// Draw. On Windows y must be turned the other way than on all other platforms
var up = (os_type == os_windows && os_browser == browser_not_a_browser) ? 1 : -1;
matrix_set(matrix_view, matrix_build_lookat(0, 0, 2, 10, 0, 1, 0, 0, 1));
matrix_set(matrix_projection, matrix_build_projection_perspective_fov(up * 55, up * 16 / 9, 0.1, 1000));
gpu_set_ztestenable(true);
gpu_set_zwriteenable(true);
```

## 2. Ground and density

Two functions of yours say how high the ground is, and how much grass stands there:

```gml
field = grass_create({
    ground: function(x, y) { return 3 * dsin(x * 2) * dcos(y * 2); },
    density: function(x, y) { return point_distance(x, y, 0, 0) < 5 ? 0 : 1; }     // a round clearing
});
```

They are asked once for each part of the field when it is seen for the first time, at 81 places. Between two places (half a metre in the smallest part) the ground is straight. When their answer changes, call `grass_refresh`, for the whole field or for a rectangle of it.

**From pictures.** `grass_map_sprite` makes such a function from a sprite: black is 0, white is 1.

```gml
density: grass_map_sprite(spr_where, 0, -50, -50, 50, 50),
ground: grass_map_sprite(spr_heights, 0, -50, -50, 50, 50, 0, 12)          // white is 12 high
```

**Colours from a picture:** `field.colours = [sprite_get_texture(spr_colours, 0), x1, y1, x2, y2];`. Grass is tinted with the picture's colours in that rectangle; white leaves it as it is. The sprite needs *Separate Texture Page*.

## 3. Things that touch it

```gml
// Step, after grass_update
grass_walk(field, x, y, z, 0.5);        // somebody walks: blades lean away, and a path stays
grass_push(field, ball.x, ball.y, ball.z, ball.radius);     // leans away only while it is there
grass_press(field, x, y, 3);            // an explosion, a landing: pressed flat once
```

- At most **8** things can push in one step (`grass_walk` counts as one). Choose those near the camera.
- Pressed grass stands up in `field.recover_seconds` (25). 0: it stays for ever.
- The path is kept in steps of an eighth of `tile` (half a metre). For narrower paths use a smaller `tile`; then more parts must be drawn.

`grass_get(field, x, y)` says what is there: `ground`, `density`, `pressed`, `cut` and `height`. Use it to hide somebody in high grass, or for the sound of steps.

## 4. Cutting

```gml
var got = grass_cut(field, x, y, 0.8, 0.2);     // down to a fifth
bag += got;                                     // 1 is one square metre of full height
```

It grows back in `field.grow_seconds` (60; 0: never). A second cut gives only what has grown.

## 5. The look

All of these are variables of the field and can be changed at any time.

| | | |
|---|---|---|
| `blade_height`, `blade_width` | 0.6, 0.02 | where the density is low, grass is lower too |
| `lean`, `wild` | 0.45, 0.6 | how crooked, and how different blades are |
| `colour_root`, `colour_tip`, `colour_dry` | | dry grass grows in patches |
| `dry`, `dry_size` | 0.35, 14 | how much of it, how large the patches are |
| `glow`, `shine` | 1, 0.35 | sun through the blades, light on them |
| `flowers` | 0 | flowers on each square metre, up to 16 |
| `flower_colours` | three | an array of up to 3 colours |
| `flower_height`, `flower_size`, `flower_patches`, `flower_patch_size` | 0.75, 0.045, 0.55, 9 | |
| `colour_soil` | | bare ground in `grass_draw_ground` |
| `sun`, `sun_colour`, `sky_horizon`, `sky_zenith`, `haze` | | give your scene's light: `sun` points to the sun, colours are arrays of 3 numbers |

**Your own ground:** leave `grass_draw_ground` out. Far away the blades get wider and fewer, so a ground with similar colours looks best.

## 6. Wind

`grass_set_wind(field, direction, strength)`: the direction it blows to, as everywhere in GameMaker (0 is +x, 90 is -y). 0 is still, 1 is fresh, 2 is a storm. Gusts are `gust_size` (22) long and run with `wind_speed` (5). A change of the direction turns all of it at once: change it slowly.

## 7. Shadows of your models

Grass takes a shadow map: a picture of your models' depth, seen from the sun, written as `shd_grass_depth` does.

```gml
// Draw, before the scene
surface_set_target(shadow);                                     // 2048 x 2048
draw_clear(c_white);
matrix_set(matrix_view, matrix_build_lookat(sun_x, sun_y, sun_z, x, y, z, 0, 0, 1));
matrix_set(matrix_projection, matrix_build_projection_ortho(30, up * 30, 1, 200));
var light = matrix_multiply(matrix_get(matrix_view), matrix_get(matrix_projection));
shader_set(shd_grass_depth);
draw_my_models();
shader_reset();
surface_reset_target();
grass_set_shadow(field, shadow, light);
```

`up` is the same as in the camera above. The demo does this in `DemoFrame.cast`. Blades throw no shadows themselves; they are darker near the ground.

## 8. Speed

`grass_statistics(field)` says what the last draw did. In this order:

1. **`near`**: up to here all blades stand. Half of it is about a quarter of the blades.
2. **`amount`**: 0.5 is half of all blades, everywhere.
3. **`flowers`** at 0 saves one more draw for each part.
4. **`reach`**: far parts are few and cheap. It helps least.

New parts are made while the camera moves, at most `build_each_draw` (24) for each picture. Slow `ground` and `density` functions are felt there. After a jump of the camera all are made at once.

## 9. When something is wrong

- **Nothing is seen:** z must be up, and the camera set before `grass_draw`. `grass_statistics(field).blades` tells whether anything was drawn.
- **It is upside down on one platform:** the camera's sign, see above.
- **Models shine through:** draw them first, with `gpu_set_zwriteenable(true)`.
- **A field on a steep cliff floats or sinks:** the ground is straight between its places. Take a smaller `tile`.
- **Blades are as tall as houses:** your units aren't metres, see chapter 1.
