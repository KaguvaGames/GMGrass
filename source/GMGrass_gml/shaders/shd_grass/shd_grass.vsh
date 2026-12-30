// A blade or a flower. Where it stands is in the vertex, all else comes from the part of the field it is in.
attribute vec3 in_Position;     // cell and place in it, and its rank: with the distance those of a high rank go first
attribute vec4 in_Colour;       // four dice
attribute vec2 in_TextureCoord; // how far up (above 1.5: a corner of the flower's head), and side
uniform vec4 u_vNode[81];       // height of the ground, how the grass lies (x, y), how short it is
uniform vec4 u_vDense[21];
uniform vec4 u_vPush[8];        // things in the grass, from the camera; w: size
uniform vec4 u_vTile;           // the part's corner from the camera, size of the smallest part, cells in a row
uniform vec4 u_vWorld;          // the part's corner in the world, smallest part's number (for dice)
uniform vec4 u_vBlade;          // height, width, crooked, wild
uniform vec4 u_vWind;           // where to, strength, time
uniform vec4 u_vGust;           // how far the gusts went, 1 / size, seed
uniform vec4 u_vFar;            // near distance, how many blades of this level stand for all, a pixel's angle, amount
uniform vec4 u_vFlower;         // is it a flower, size of the head, patches, 1 / their size
uniform vec4 u_vEye;            // the camera's height, right
uniform mat4 u_vLight;          // the shadow's camera
varying vec3 v_pos;
varying vec3 v_normal;
varying vec4 v_look;            // up the blade, dice, dice, side
varying vec4 v_root;            // place in the world, density, how light the wind makes it
varying vec4 v_shadow;          // place in the shadow map, flower's head

float dice(vec2 p)
{
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}
float soft(vec2 p)
{
    vec2 c = floor(p);
    vec2 f = p - c;
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(dice(c), dice(c + vec2(1.0, 0.0)), f.x), mix(dice(c + vec2(0.0, 1.0)), dice(c + vec2(1.0, 1.0)), f.x), f.y);
}
float dense(int k)
{
    int row = k / 4;
    int one = k - row * 4;
    vec4 d = u_vDense[row];
    if (one == 0) return d.x;
    if (one == 1) return d.y;
    if (one == 2) return d.z;
    return d.w;
}
void main()
{
    vec2 cell = floor(in_Position.xy);
    vec2 at = in_Position.xy - cell;
    vec2 number = mod(u_vWorld.zw + cell, 512.0);
    // each cell is moved and turned its own way: the pattern doesn't repeat
    float d1 = dice(number + 0.5 + u_vGust.w);
    float d2 = dice(number + 91.7 + u_vGust.w);
    at = fract(at + vec2(d1 * 7.31, d2 * 5.77));
    if (d1 > 0.5) at = at.yx;
    if (d2 > 0.5) at.x = 1.0 - at.x;
    if (fract(d1 * 8.0) > 0.5) at.y = 1.0 - at.y;
    vec2 local = (cell + at) * u_vTile.z;
    vec2 world = u_vWorld.xy + local;

    // the ground here
    vec2 g = (cell + at) / u_vTile.w * 8.0;
    vec2 gi = min(floor(g), 7.0);
    vec2 gf = g - gi;
    int k = int(gi.y) * 9 + int(gi.x);
    vec4 a = u_vNode[k];
    vec4 b = u_vNode[k + 1];
    vec4 c = u_vNode[k + 9];
    vec4 d = u_vNode[k + 10];
    vec4 node = mix(mix(a, b, gf.x), mix(c, d, gf.x), gf.y);
    float full = mix(mix(dense(k), dense(k + 1), gf.x), mix(dense(k + 9), dense(k + 10), gf.x), gf.y);
    float cell_size = u_vTile.w * u_vTile.z / 8.0;
    vec3 ground = normalize(vec3(mix(a.x - b.x, c.x - d.x, gf.y), mix(a.x - c.x, b.x - d.x, gf.x), cell_size));

    vec3 root = vec3(u_vTile.xy + local, node.x - u_vEye.x);
    float away = length(root);
    float up = min(in_TextureCoord.x, 1.0);
    float side = in_TextureCoord.y;
    float is_head = step(1.5, in_TextureCoord.x);

    // how many stand here: thinner with the distance, and those that go shrink first
    float few = min(1.0, u_vFar.y * min(1.0, u_vFar.x * u_vFar.x / (away * away + 0.0001))) * u_vFar.w;
    float stay = clamp((few - in_Position.z) / (few * 0.25 + 0.0001), 0.0, 1.0);
    float want = full;
    if (u_vFlower.x > 0.5) want = full * smoothstep(u_vFlower.z - 0.12, u_vFlower.z + 0.12, soft(world * u_vFlower.w + 40.0) * 0.8 + in_Colour.w * 0.2);
    stay *= clamp((want - in_Colour.y * 0.98 - 0.01) * 12.0, 0.0, 1.0);

    float tall = u_vBlade.x * (1.0 + (in_Colour.x - 0.5) * u_vBlade.w * 1.3 + (soft(world * 0.21) - 0.5) * u_vBlade.w * 0.9) * (0.5 + 0.5 * full) * stay;
    float cut = clamp(node.w, 0.0, 1.0);
    if (u_vFlower.x > 0.5) cut = smoothstep(0.5, 0.95, cut);
    float t = up * cut;

    // how it leans, as a sideways part for one part of height
    float turn = in_Colour.z * 6.2831853;
    vec2 face = vec2(cos(turn), sin(turn));
    vec2 bend = face * u_vBlade.z * (0.35 + in_Colour.w);
    vec2 gust_at = (world - u_vGust.xy) * u_vGust.z;
    float gust = soft(gust_at) * 0.65 + soft(gust_at * 2.7 + 9.0) * 0.35;
    float blow = u_vWind.z * (0.12 + 1.5 * gust * gust);
    float shake = sin(u_vWind.w * (5.0 + in_Colour.x * 4.0) + turn * 3.0 + world.x * 0.7) * 0.10 * blow;
    bend += u_vWind.xy * (blow + shake) + vec2(-u_vWind.y, u_vWind.x) * shake;
    float pressed = clamp(length(node.yz) / 3.0, 0.0, 1.0);
    bend = mix(bend, node.yz * (0.75 + 0.5 * in_Colour.x), min(1.0, pressed * 1.5));
    for (int i = 0; i < 8; i++)
    {
        vec4 q = u_vPush[i];
        vec2 off = root.xy - q.xy;
        float r = length(off);
        float p = clamp(1.0 - r / max(q.w, 0.0001), 0.0, 1.0) * step(0.0001, q.w) * clamp(1.5 - abs(root.z - q.z + q.w * 0.3) / max(q.w * 2.0, 0.0001), 0.0, 1.0);
        bend = mix(bend, off / (r + 0.001) * 3.2, smoothstep(0.0, 0.75, p));
    }
    float b1 = length(bend);
    vec2 way = bend / max(b1, 0.0001);
    float low = 1.0 / sqrt(1.0 + b1 * b1);      // cosine and sine of the angle at the tip
    float out_ = b1 * low;
    vec3 spine = vec3(way * out_ * t * t * (1.6 - 0.6 * t), t * (1.0 - (1.0 - low) * t)) * tall;
    vec3 along = normalize(vec3(way * out_ * t * (3.2 - 1.8 * t), 1.0 - 2.0 * (1.0 - low) * t + 0.0001));

    // across: its own side, turned a little to the camera so that it never is a line
    vec2 to = normalize(root.xy + 0.0001);
    vec2 across = vec2(-face.y, face.x);
    vec2 right = vec2(-to.y, to.x);
    across = normalize(mix(across * (dot(across, right) < 0.0 ? -1.0 : 1.0), right, 0.55));
    float thick = u_vBlade.y * (0.7 + 0.6 * in_Colour.w) * max(1.0, away / u_vFar.x) * (1.0 - t * t * (0.35 + 0.65 * t)) * step(0.001, stay);
    thick = max(thick, away * u_vFar.z * (1.0 - t) * 0.9 * step(0.001, stay));
    if (u_vFlower.x > 0.5) thick *= 0.55;
    vec3 p3 = root + spine + vec3(across, 0.0) * side * thick * 0.5;
    vec3 n = normalize(cross(vec3(across, 0.0), along));
    if (n.z < 0.0) n = -n;
    n = normalize(n + vec3(across, 0.0) * side * 0.7);
    if (is_head > 0.5)
    {
        // the head looks up and a little to the camera, and closes with the distance only by its size
        vec3 view = -normalize(root);
        vec3 look = normalize(vec3(0.0, 0.0, 0.75) + along * 0.5 + view * 0.9);
        vec3 rx = normalize(cross(look, vec3(face, 0.13)));
        vec3 ry = cross(look, rx);
        vec2 corner = vec2(in_TextureCoord.x - 3.0, side);
        float size = u_vFlower.y * (0.7 + 0.6 * in_Colour.w) * max(1.0, away / u_vFar.x * 0.6) * step(0.3, stay) * step(0.5, cut);
        p3 += (rx * corner.x + ry * corner.y) * size;
        n = look;
        v_look = vec4(corner.x, in_Colour.x, in_Colour.y, corner.y);
    }
    else v_look = vec4(t, in_Colour.x, in_Colour.w, side);
    v_pos = p3;
    v_normal = mix(n, ground, clamp(away / (u_vFar.x * 6.0), 0.0, 0.75) * (1.0 - is_head));
    v_root = vec4(world, full, pressed > 0.02 ? -pressed : clamp(b1 * 0.5, 0.0, 1.0));
    v_shadow = vec4((u_vLight * vec4(p3, 1.0)).xyz, is_head);
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * vec4(p3, 1.0);
}
