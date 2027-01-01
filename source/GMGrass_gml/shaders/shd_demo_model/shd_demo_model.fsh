// The demo's models. Kinds: 0 painted, 1 fur, 3 gives light, 4 far hills, 5 leaves, 7 bark and stone, 9 metal (number 1: dark glass).
precision highp float;
varying vec3 v_world;
varying vec3 v_normal;
varying vec4 v_colour;
varying vec2 v_kind;
varying vec3 v_shadow;
varying vec3 v_local;
varying vec2 v_leaf;
uniform vec3 u_eye;
uniform vec3 u_sun;
uniform vec3 u_sun_colour;
uniform vec3 u_horizon;
uniform vec3 u_zenith;
uniform vec4 u_haze;        // the air's haze, which layer of fur
uniform vec4 u_shade;       // is there a shadow picture, one texel, which way up it is
uniform vec4 u_season;      // a colour for leaves and hills, and how much of it
uniform vec2 u_weather;     // leaves that are gone, snow
uniform sampler2D u_shadow_map;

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
float lit_at(vec2 at, float z)
{
    vec4 c = texture2D(u_shadow_map, at);
    return step(z, dot(c.rgb, vec3(1.0, 1.0 / 255.0, 1.0 / 65025.0)));
}
void main()
{
    vec3 n = normalize(v_normal);
    vec3 to = v_world - u_eye;
    float away = length(to);
    vec3 look = to / away;
    float kind = floor(v_kind.x + 0.5);
    vec3 paint = v_colour.rgb;
    if ((kind == 0.0 || kind == 7.0 || kind == 9.0) && dot(n, look) > 0.0) n = -n;
    float shine = 0.10;
    float thin = 0.0;
    float lit = 1.0;
    if (u_shade.x > 0.5)
    {
        vec3 s = v_shadow;
        if (abs(s.x) < 0.98 && abs(s.y) < 0.98 && s.z < 1.0)
        {
            vec2 at = vec2(s.x * 0.5 + 0.5, s.y * 0.5 * u_shade.z + 0.5);
            float t = u_shade.y;
            float z = s.z - 0.0016;
            lit = (lit_at(at + vec2(-0.7, -0.3) * t, z) + lit_at(at + vec2(0.3, -0.7) * t, z) + lit_at(at + vec2(0.7, 0.3) * t, z) + lit_at(at + vec2(-0.3, 0.7) * t, z)) * 0.25;
        }
    }
    if (kind == 1.0)
    {
        float layer = u_haze.y;
        if (layer > 0.01)
        {
            // hairs: a fine net of dots around the body, thinner to their ends
            vec3 q = v_local * 150.0;
            vec3 a = abs(n);
            vec2 cell = vec2(q.x * 0.55, q.y + q.z);
            float hair = dice(floor(cell) + 3.0) ;
            vec2 f = fract(cell) - 0.5;
            if (hair < layer * 0.92 || dot(f, f) > 0.30 * (1.0 - layer * 0.6)) discard;
        }
        paint *= 0.62 + 0.50 * layer + 0.10 * soft(v_local.xz * 14.0);
        lit = mix(lit, 1.0, 0.15);
        thin = 0.25 + 0.35 * layer;
        shine = 0.05;
    }
    if (kind == 5.0)
    {
        if (dot(v_leaf, v_leaf) > 1.0) discard;
        if (dice(floor(v_colour.rg * 255.0 + 0.5)) < u_weather.x) discard;
        paint = mix(paint, u_season.rgb * (0.25 + 1.5 * dot(paint, vec3(0.3, 0.6, 0.1))) * (0.75 + 0.5 * dice(floor(v_colour.gb * 255.0 + 0.5))), u_season.a);
        if (dot(n, look) > 0.0) n = mix(n, -n, 0.35);
        thin = 0.8;
        lit = mix(lit, 1.0, 0.25);
        shine = 0.05;
    }
    if (kind == 7.0) paint *= 0.55 + 0.7 * soft(vec2(v_local.x * 7.0 + v_local.y * 9.0, v_local.z * 1.3));
    if (kind == 4.0)
    {
        float grain = soft(v_world.xy * 0.02) * 0.6 + soft(v_world.xy * 0.09) * 0.4;
        paint *= 0.70 + 0.55 * grain;
        paint = mix(paint, u_season.rgb * (0.4 + 0.5 * grain), u_season.a * 0.6);
    }
    if (kind != 3.0) paint = mix(paint, vec3(0.86, 0.91, 1.0), u_weather.y * smoothstep(0.15, 0.7, n.z));
    float sun = max(dot(n, u_sun), 0.0);
    float behind = pow(max(dot(look, u_sun), 0.0), 2.0) * thin;
    vec3 around = mix(u_horizon * 0.65, u_zenith, n.z * 0.5 + 0.5) * (0.60 + 0.20 * n.z);
    // fur gets the meadow's light from below
    if (kind == 1.0) around = mix(around, vec3(0.52, 0.46, 0.34), 0.6 - 0.3 * n.z);
    vec3 light = around + u_sun_colour * (sun + behind) * lit;
    vec3 colour = paint * light;
    float rim = pow(1.0 - abs(dot(n, look)), 3.0);
    if (kind == 1.0) colour += (paint * 0.6 + 0.10) * u_sun_colour * rim * lit * (0.15 + 1.5 * max(dot(look, u_sun), 0.0));
    vec3 h = normalize(u_sun - look);
    colour += u_sun_colour * pow(max(dot(n, h), 0.0), 40.0) * shine * lit;
    if (kind == 9.0)
    {
        vec3 back = reflect(look, n);
        vec3 seen = mix(u_horizon, u_zenith, clamp(back.z * 1.6, 0.0, 1.0));
        seen = mix(seen, u_horizon * 0.25, smoothstep(0.05, -0.25, back.z));
        float edge = pow(1.0 - abs(dot(n, look)), 3.0);
        colour = mix(colour * 0.55 + paint * seen * 0.9, seen, v_kind.y > 0.5 ? 0.25 + 0.6 * edge : 0.12 + 0.4 * edge);
        colour += u_sun_colour * pow(max(dot(back, u_sun), 0.0), 60.0) * lit;
    }
    if (kind == 3.0) colour = v_colour.rgb * v_kind.y;
    float fade = 1.0 - exp(-away * u_haze.x);
    float s2 = max(dot(look, u_sun), 0.0);
    colour = mix(colour, u_horizon + u_sun_colour * (pow(s2, 6.0) * 0.16 + pow(s2, 60.0) * 0.22), fade);
    gl_FragColor = vec4(colour, 1.0);
}
