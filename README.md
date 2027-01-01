# GMGrass

Fields of grass and flowers for 3D games in GameMaker, as far as the camera sees. They move in the wind, bend under feet, are cut, and grow back. Every function starts with `grass_`.

![A fox runs through a meadow at sunset](docs/pictures/fox.jpg)

[The film](docs/fox.mp4) (20 seconds): a fox runs through the grass at sunset and leaves a path, then walks among fireflies at night. All of it is drawn by GameMaker; the fox, the trees and the birds are made in GML.

- **No end:** 64 million blades within reach in the demo's field. Only what the camera sees is made and drawn.
- **No jumps:** near blades are full, far ones fewer and wider, and those that go shrink away.
- **Answers to touch:** blades lean away from things, and paths stay for a while.
- **Cut it:** with a mower or a sword. `grass_cut` says how much it was, and it grows back.
- **Your ground, your density:** two functions of yours, or two pictures.
- **Looks alive:** gusts, sun through the blades, dry patches, flowers, shadows of your models.
- **Only GML and shaders:** nothing to install, no extension files, all platforms. It works with GameMaker's own 3D: vertex buffers and a camera.

```gml
// Create
field = grass_create({
    ground: function(x, y) { return 3 * dsin(x * 2) * dcos(y * 2); },
    density: grass_map_sprite(spr_where_grass_grows, 0, -100, -100, 100, 100)
});

// Step
grass_update(field, delta_time / 1000000);
grass_walk(field, player.x, player.y, player.z, 0.5);

// Draw, with your 3D camera set
grass_draw_ground(field);
grass_draw(field);
```

[The guide](docs/GUIDE.md) shows everything step by step. [API.md](docs/API.md) lists the functions.

| | |
|---|---|
| ![The path of the fox from above](docs/pictures/path.jpg) | ![A field with a tree](docs/pictures/field.jpg) |
| ![Balls roll through the grass](docs/pictures/touch.jpg) | ![Density and colours from two pictures](docs/pictures/maps.jpg) |

## Before and now

| | The usual ways in GameMaker | With GMGrass |
|---|---|---|
| Blades that move | a buffer that GML fills again: 1.0 ms for only 2,000 blades on a Mac mini M1 | in the shader: 124,000 blades in 7 ms, graphics card included |
| Large fields | a frozen buffer for the whole map, in memory and drawn all the time | one small mesh for every part; far parts have fewer blades |
| Someone walks through | not at all, or one point for the whole shader | 8 things at once, and paths that stay |
| Cutting | other models, or a mask of your own | `grass_cut` |

## When to use it

**A good choice for** meadows, lawns, reeds and fields in 3D games, stealth in high grass, mowing and farming games.

**Better with something else:**

- **2D games:** sprites are enough.
- **A few bushes:** use models.
- **Very steep ground:** blades always grow upwards.
- **Very weak graphics chips:** see the times below, and lower `near`.

## Speed

One picture of 1280 x 720 with grass and its ground on hills, without your models, until the graphics card is done. Within the reach of 400 lie 64 million blades; so many of them are drawn:

| | `near` 10: 124,000 blades, 289,000 triangles | `near` 6: 62,000 blades | `near` 6, `amount` 0.5: 31,000 blades |
|---|---:|---:|---:|
| Mac mini, Apple M1 | 7 ms | 4.6 ms | 4 ms |
| Windows PC, Intel HD 630 (built into a processor of 2017) | 14 ms | 10 ms | 7.7 ms |
| iPhone 13 | 11.3 ms | 6.3 ms | 5.4 ms |
| Pixel 9 | 12.7 ms | 6.3 ms | 4.6 ms |

`grass_update` with one `grass_walk` takes 0.3 ms on the Mac mini and on both phones, and 0.5 ms on the Windows PC.

- The phones drew 1280 x 720 too, for one short test. Their own screens have more pixels, and a phone that gets warm is slower. Start with `near` 5 and `amount` 0.5, and look.
- In a browser (Edge on a laptop with an Intel Iris Xe that was busy with other work, so only roughly): about 50 ms with `near` 10, 15 ms with `near` 6, 10 ms with `amount` 0.5 too. GML is much slower there, and most of the demo's large pages ran at 4 to 20 pictures a second: use a smaller `near` in browsers. Without a graphics card a browser is far too slow for this.
- Games compiled with YYC were not measured. They run GML faster.

## Results of the tests

The demo tests itself: wrong input, paths and cuts at the right places and for the right time, the same at 30 and 60 steps a second, and the drawn pixels: borders of the density, the ground's height, no jump when the camera moves by centimetres, the same 48 km away from the middle. A checksum shows that marks are the same everywhere.

| Where | Result |
|---|---|
| Windows PC, Intel HD 630 | 256 of 256 checks pass |
| macOS, Mac mini M1 | 260 of 260 checks pass |
| Linux, Ubuntu 24.04 in a virtual machine | 260 of 260 checks pass |
| HTML5, Microsoft Edge on a laptop, Intel Iris Xe | 260 of 260 checks pass |
| Android 15 emulator, arm64 | 256 of 256 checks pass |
| iOS simulator | 256 of 256 checks pass. The simulator leaves out one triangle of the ground at the edge of the picture, no other platform does; the check allows it there |
| Pixel 9, a real phone | 256 of 256 checks pass |
| iPhone 13, a real phone | 256 of 256 checks pass |

**Never tried:** Firefox, Safari and Chrome, dedicated graphics cards, and games compiled with YYC.

## Install

Copy these into your project: the scripts `GMGrass` and `GMGrass_draw`, and the shaders `shd_grass`, `shd_grass_ground` and `shd_grass_depth`. GameMaker 2024.14.

The demo is [source/GMGrass_gml/GMGrass.yyp](source/GMGrass_gml/GMGrass.yyp).

## Limits

- **z is up.** Blades grow upwards, also on slopes.
- **8 things** can push at the same time. Paths and cuts have no such limit, but their detail is half a metre (`tile` / 8).
- **Blades throw no shadows,** on nothing. They take shadows from your shadow map.
- **Seen exactly from above** blades are thin: the ground's colour does most of the work.
- **The ground is straight between its places,** half a metre in the nearest parts and more in far ones. Your own ground model should be as coarse, or a little lower.
- **HTML5** needs WebGL, which GameMaker uses by default.

## Other extensions

YoYo Games has no grass extension. There are grass shaders on the GameMaker Marketplace and itch.io, mostly for 2D or for one patch; we know of none with levels of detail, paths and cutting, but one may exist.

## Support

GMGrass is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

[LICENSE](LICENSE): free, with the line "Uses GMGrass by Kaguva" in your credits. The demo's font is Noto Sans (SIL Open Font License): [LICENSE-THIRD-PARTY.txt](LICENSE-THIRD-PARTY.txt).
