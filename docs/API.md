# GMGrass API

Written by `tools/make_api_docs.py` from the comments in the scripts; edit those, not this file. [The guide](GUIDE.md) shows how they work together.

Parameters in [brackets] can be left out. Wrong input never stops the game: the function does nothing, or returns 0, false or undefined.

## The field

### grass_create

`grass_create([settings])`

A new field. settings is a struct, each entry is optional: ground (a function(x, y) that returns the ground's height: 0 everywhere without it), density (a function(x, y) that returns 0, no grass, to 1), near (10: up to this distance all blades are there), tile (4: the size of the smallest part; its 2048 blades are 128 on each unit of ground), reach (400: no grass farther than this), area ([x1, y1, x2, y2]), seed (1).

Returns `struct` the field: give it to the other functions, and set its variables (colours and so on, see the guide) as you like

### grass_destroy

`grass_destroy(field)`

Forgets the field and its marks. Call it in Clean Up.

### grass_update

`grass_update(field, seconds)`

Moves the wind on, and lets pressed grass stand up and cut grass grow. Call it once each step, before grass_push and grass_walk.

### grass_set_wind

`grass_set_wind(field, direction, strength)`

Where the wind blows to, in degrees as everywhere in GameMaker (0 is +x, 90 is -y), and how strong: 0 still, 1 a fresh breeze, 2 a storm.

### grass_refresh

`grass_refresh(field, [x1], [y1], [x2], [y2])`

Asks your ground and density functions again, in this part or everywhere: call it when they changed. Marks stay.

## Things that touch it

### grass_push

`grass_push(field, x, y, z, radius)`

Something round stands in the grass now: blades lean away from it, and stand up when it is gone. Call it every step, after grass_update, for at most 8 things: the nearest to the camera, for example.

Returns `bool` false when there are 8 already

### grass_press

`grass_press(field, x, y, radius, [strength], [dx], [dy])`

Presses the grass down, 0 to 1. It lies along (dx, dy), or away from the middle, and stands up again in field.recover_seconds.

### grass_walk

`grass_walk(field, x, y, z, radius, [strength])`

For somebody who walks here: grass_push, and a path that stays for a while where they came along. Call it every step, after grass_update.

### grass_cut

`grass_cut(field, x, y, radius, [height])`

Cuts the grass in a circle down to this part of its height, 0 to 1 (0.15). It grows back in field.grow_seconds (0: never).

Returns `real` how much was cut: 1 is the full height of one unit of ground, for a lawn mower's bag or a score

### grass_clear_marks

`grass_clear_marks(field)`

All pressed and cut grass is as at first.

## Asking

### grass_get

`grass_get(field, x, y)`

The grass at this place: ground (its height), density (0 to 1), cut (1 full height), pressed (0 to 1) and height (how high it stands now).

Returns `struct`

### grass_statistics

`grass_statistics(field)`

What the last grass_draw did: blades (drawn), triangles, tiles, flowers, and full (how many blades there would be within reach without thinning).

Returns `struct`

### grass_map_sprite

`grass_map_sprite(sprite, subimg, x1, y1, x2, y2, [low], [high])`

Makes a function(x, y) from a picture, for the settings ground and density, and for your own use: black gives low (0), white gives high (1), smooth between its pixels. The picture covers the ground from (x1, y1) to (x2, y2). It is read once: call it in a Create event, not in a loop.

Returns `function` undefined when there is no such sprite

## Drawing

### grass_draw

`grass_draw(field)`

Draws the grass and its flowers with the camera that is set now. Call it in a Draw event, with ztest and zwrite on, after your solid models.

Returns `bool` false when it couldn't

### grass_draw_ground

`grass_draw_ground(field)`

Draws the ground itself, with the grass's colours: far away one flows into the other. Before grass_draw. Leave it out when you draw your own.

Returns `bool` false when it couldn't

### grass_set_shadow

`grass_set_shadow(field, surface, matrix, [strength], [bias])`

Shadows of your models on the grass. surface holds the depth seen from the sun, in red, green and blue as shd_grass_depth writes it; matrix is that camera's view times its projection (matrix_multiply). Call it again when one of them changes. surface undefined: no shadows. The demo's script scr_demo_shadow makes one.

## Inside
