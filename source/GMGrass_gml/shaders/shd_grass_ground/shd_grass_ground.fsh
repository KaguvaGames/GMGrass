precision highp float;
varying vec3 v_pos;
varying vec3 v_normal;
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
uniform vec4 u_soil;        // soil, and how high the grass is for the eye far away
uniform float u_near;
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
    float patches = soft(v_root.xy * u_look.y) * 0.7 + soft(v_root.xy * u_look.y * 3.1 + 7.0) * 0.3;
    float dry = smoothstep(1.02 - u_look.x, 1.35 - u_look.x, patches + 0.17);
    float grain = soft(v_root.xy * 9.0) * 0.6 + soft(v_root.xy * 31.0) * 0.4;
    vec3 tip = mix(u_tip, u_dry, dry);
    vec3 root = mix(u_root, u_dry * 0.35, dry * 0.6);
    // near, one looks between the blades to the dark ground; far away the blades close over it
    float close_ = clamp(away / (u_near * 7.0), 0.0, 1.0);
    vec3 grass = mix(root * 0.55, mix(root, tip, 0.50), close_ * v_root.w);
    if (u_haze.y > 0.5) grass *= texture2D(u_tint_map, v_root.xy * u_tint.xy + u_tint.zw).rgb * 2.0;
    // where grass is pressed its bright side is up
    float flat_ = clamp(v_shadow.w, 0.0, 1.0);
    grass = mix(grass, tip * 0.95, flat_ * 0.75);
    vec3 soil = u_soil.rgb * (0.7 + 0.5 * grain);
    grass = mix(grass, mix(soil, tip, 0.45), (1.0 - v_root.w) * 0.6);
    vec3 paint = mix(soil, grass * (0.85 + 0.3 * grain), smoothstep(0.0, 0.45, v_root.z + (grain - 0.5) * 0.2));
    vec3 sky = mix(u_horizon, u_zenith, 0.5) * 0.55;
    float through = pow(max(dot(look, u_sun), 0.0), 3.0) * close_ * v_root.z;
    vec3 colour = paint * (sky + u_sun_colour * lit * (max(dot(n, u_sun), 0.0) * 0.85 + 0.42 * v_root.z * max(close_, max(0.55, flat_))));
    colour += tip * tip * u_sun_colour * (lit * u_look.z * through * 0.55);
    float fade = 1.0 - exp(-away * u_haze.x);
    float s2 = max(dot(look, u_sun), 0.0);
    colour = mix(colour, u_horizon + u_sun_colour * (pow(s2, 6.0) * 0.16 + pow(s2, 60.0) * 0.22), fade);
    gl_FragColor = vec4(colour, 1.0);
}
