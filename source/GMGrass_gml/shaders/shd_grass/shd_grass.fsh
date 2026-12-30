precision highp float;
varying vec3 v_pos;
varying vec3 v_normal;
varying vec4 v_look;
varying vec4 v_root;
varying vec4 v_shadow;
uniform vec3 u_root;
uniform vec3 u_tip;
uniform vec3 u_dry;
uniform vec4 u_look;        // dry, 1 / size of dry patches, light through blades, shine
uniform vec3 u_sun;
uniform vec3 u_sun_colour;
uniform vec3 u_horizon;
uniform vec3 u_zenith;
uniform vec4 u_haze;        // how fast, is there a tint, is there a shadow map, which way up it is
uniform vec4 u_tint;        // the tint's scale and start
uniform vec4 u_shade;       // the shadow map's texel, bias, strength
uniform vec3 u_petal[3];
uniform float u_far;         // where many blades become one picture
uniform sampler2D u_tint_map;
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
    float away = length(v_pos);
    vec3 look = v_pos / away;
    vec3 n = normalize(v_normal);
    float t = v_look.x;
    float lit = 1.0;
    if (u_haze.z > 0.5)
    {
        vec3 s = v_shadow.xyz;
        if (abs(s.x) < 0.99 && abs(s.y) < 0.99 && s.z < 1.0)
        {
            vec2 at = vec2(s.x * 0.5 + 0.5, s.y * 0.5 * u_haze.w + 0.5);
            float z = s.z - u_shade.y;
            float e = u_shade.x;
            lit = (lit_at(at + vec2(-0.7, -0.3) * e, z) + lit_at(at + vec2(0.3, -0.7) * e, z) + lit_at(at + vec2(0.7, 0.3) * e, z) + lit_at(at + vec2(-0.3, 0.7) * e, z)) * 0.25;
            lit = mix(1.0, lit, u_shade.z);
        }
    }
    vec3 sky = mix(u_horizon, u_zenith, 0.5) * 0.55;
    vec3 colour;
    float through = pow(max(dot(look, u_sun), 0.0), 3.0);
    if (v_shadow.w > 0.5)
    {
        // a flower's head: petals around a middle
        vec2 p = vec2(v_look.x, v_look.w);
        float r = length(p);
        float petals = 5.0 + floor(v_look.y * 3.99);
        float edge = 0.62 + 0.36 * abs(cos(atan(p.y, p.x) * petals * 0.5));
        if (r > edge) discard;
        vec3 paint = u_petal[0];
        if (v_look.z > 0.333) paint = u_petal[1];
        if (v_look.z > 0.667) paint = u_petal[2];
        paint *= 0.72 + 0.4 * r;
        float middle = 1.0 - smoothstep(0.20, 0.27, r);
        paint = mix(paint, vec3(0.85, 0.55, 0.10) * (0.6 + r * 2.0), middle);
        colour = paint * (sky * 1.2 + u_sun_colour * lit * (0.35 + 0.65 * max(dot(n, u_sun), 0.0) + 0.5 * through));
    }
    else
    {
        float patches = soft(v_root.xy * u_look.y) * 0.7 + soft(v_root.xy * u_look.y * 3.1 + 7.0) * 0.3;
        float dry = smoothstep(1.02 - u_look.x, 1.35 - u_look.x, patches + v_look.z * 0.35);
        vec3 tip = mix(u_tip * (0.78 + 0.44 * v_look.y), u_dry * (0.8 + 0.4 * v_look.y), dry);
        vec3 root = mix(u_root, u_dry * 0.35, dry * 0.6);
        if (u_haze.y > 0.5) { vec3 tint = texture2D(u_tint_map, v_root.xy * u_tint.xy + u_tint.zw).rgb * 2.0; tip *= tint; root *= tint; }
        float up = t * (0.4 + 0.6 * t);
        // far away one sees many blades at once: less dark between them
        float many = clamp(away / u_far - 0.3, 0.0, 1.0);
        vec3 paint = mix(mix(root, tip, up), mix(root, tip, 0.55), many * 0.6);
        // pressed blades lie flat and turn their bright side up
        float flat_ = max(-v_root.w, 0.0);
        paint = mix(paint, tip * 1.15, flat_ * 0.6);
        // deep in the grass it is dark
        float open = mix(mix(1.0, 0.30 + 0.70 * t, v_root.z), 0.85, max(many * 0.7, flat_ * 0.7));
        float sun = abs(dot(n, u_sun)) * 0.55 + 0.45 * max(dot(n, u_sun), 0.0);
        vec3 light = sky * open * (0.8 + 0.2 * n.z) + u_sun_colour * lit * (sun * open * 0.95 + 0.10 * open);
        colour = paint * light;
        // the sun shines through
        colour += tip * tip * u_sun_colour * (lit * u_look.z * (through * 1.25 + 0.10) * t * (0.35 + 0.65 * t));
        vec3 h = normalize(u_sun - look);
        colour += u_sun_colour * (lit * u_look.w * pow(max(dot(n, h), 0.0), 24.0) * t);
        // a gust turns the lighter side out
        colour *= 1.0 + 0.30 * max(v_root.w, 0.0) * t;
    }
    float fade = 1.0 - exp(-away * u_haze.x);
    float s2 = max(dot(look, u_sun), 0.0);
    colour = mix(colour, u_horizon + u_sun_colour * (pow(s2, 6.0) * 0.16 + pow(s2, 60.0) * 0.22), fade);
    gl_FragColor = vec4(colour, 1.0);
}
